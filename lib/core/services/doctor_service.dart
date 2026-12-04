
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/doctor_profile_model.dart';

class DoctorService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  DoctorService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _members(
    String clinicId,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('members');
  }

  CollectionReference<Map<String, dynamic>> _doctors(
    String clinicId,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('doctors');
  }

  DocumentReference<Map<String, dynamic>> _user(String uid) {
    return _firestore.collection('users').doc(uid);
  }

  // ------------------------------------------------------------
  // AUTHENTICATION AND AUTHORIZATION
  // ------------------------------------------------------------

  String get _currentUid {
    final uid = _auth.currentUser?.uid;

    if (uid == null || uid.isEmpty) {
      throw Exception('Please sign in to continue.');
    }

    return uid;
  }

  Future<Map<String, dynamic>> _getActiveMembership(
    String clinicId,
    String uid,
  ) async {
    final snapshot = await _members(clinicId).doc(uid).get();

    if (!snapshot.exists) {
      throw Exception('Clinic membership not found.');
    }

    final data = snapshot.data()!;

    if (data['isActive'] != true) {
      throw Exception('Your clinic membership is inactive.');
    }

    return data;
  }

  bool _isManager(Map<String, dynamic> membership) {
    final role = membership['role']
        ?.toString()
        .trim()
        .toLowerCase();

    return role == 'owner' || role == 'admin';
  }

  Future<void> _ensureManager(String clinicId) async {
    final membership = await _getActiveMembership(
      clinicId,
      _currentUid,
    );

    if (!_isManager(membership)) {
      throw Exception(
        'Only clinic owners and admins can manage doctor profiles.',
      );
    }
  }

  Future<void> _ensureDoctorOrManager(
    String clinicId,
    String targetUid,
  ) async {
    final currentUid = _currentUid;

    final currentMembership = await _getActiveMembership(
      clinicId,
      currentUid,
    );

    if (_isManager(currentMembership)) return;

    if (currentUid == targetUid) {
      final role = currentMembership['role']
          ?.toString()
          .trim()
          .toLowerCase();

      if (role == 'doctor') return;
    }

    throw Exception(
      'You do not have permission to manage this doctor profile.',
    );
  }

  // ------------------------------------------------------------
  // DOCTOR DIRECTORY
  // ------------------------------------------------------------

  /// Watches existing doctor memberships and their profiles.
  ///
  /// Doctors come from the existing members collection.
  /// Owners appear only when they have a doctor profile.
  Stream<List<DoctorDirectoryEntry>> watchDoctors({
    required String clinicId,
  }) {
    return _members(clinicId).snapshots().asyncMap((snapshot) async {
      final entries = <DoctorDirectoryEntry>[];

      for (final memberDocument in snapshot.docs) {
        final membership = memberDocument.data();

        if (membership['isActive'] != true) continue;

        final uid = membership['userId']?.toString().isNotEmpty == true
            ? membership['userId'].toString()
            : memberDocument.id;

        final role = membership['role']
            ?.toString()
            .trim()
            .toLowerCase();

        final isDoctor = role == 'doctor';
        final isOwner = role == 'owner';

        if (!isDoctor && !isOwner) continue;

        final profileSnapshot = await _doctors(clinicId).doc(uid).get();

        // Keep the clinic owner visible even before their professional
        // profile is created. The Doctors screen lets the owner add it.

        final userSnapshot = await _user(uid).get();
        final userData = userSnapshot.data() ?? {};

        final profile = profileSnapshot.exists
            ? DoctorProfileModel.fromMap(profileSnapshot.data()!)
            : null;

        entries.add(
          DoctorDirectoryEntry(
            userId: uid,
            role: role ?? '',
            name: _firstNonEmpty([
              userData['displayName'],
              userData['name'],
              userData['fullName'],
            ]),
            email: _firstNonEmpty([
              userData['email'],
              membership['email'],
            ]),
            phoneNumber: _firstNonEmpty([
              userData['phoneNumber'],
              membership['phoneNumber'],
            ]),
            photoUrl: _firstNonEmpty([
              userData['photoUrl'],
              userData['photoURL'],
            ]),
            profile: profile,
          ),
        );
      }

      entries.sort(
        (a, b) => a.name.toLowerCase().compareTo(
              b.name.toLowerCase(),
            ),
      );

      return entries;
    });
  }

  /// Gets one doctor from the clinic directory.
  Future<DoctorDirectoryEntry?> getDoctor({
    required String clinicId,
    required String doctorUid,
  }) async {
    final membership = await _members(clinicId).doc(doctorUid).get();

    if (!membership.exists) return null;

    final memberData = membership.data()!;

    if (memberData['isActive'] != true) return null;

    final role = memberData['role']
        ?.toString()
        .trim()
        .toLowerCase();

    if (role != 'doctor' && role != 'owner') return null;

    final profileSnapshot = await _doctors(clinicId)
        .doc(doctorUid)
        .get();

    // Owners remain visible in the directory without a professional
    // profile so they can create their own doctor profile from that screen.

    final userSnapshot = await _user(doctorUid).get();
    final userData = userSnapshot.data() ?? {};

    return DoctorDirectoryEntry(
      userId: doctorUid,
      role: role ?? '',
      name: _firstNonEmpty([
        userData['displayName'],
        userData['name'],
        userData['fullName'],
      ]),
      email: _firstNonEmpty([
        userData['email'],
        memberData['email'],
      ]),
      phoneNumber: _firstNonEmpty([
        userData['phoneNumber'],
        memberData['phoneNumber'],
      ]),
      photoUrl: _firstNonEmpty([
        userData['photoUrl'],
        userData['photoURL'],
      ]),
      profile: profileSnapshot.exists
          ? DoctorProfileModel.fromMap(profileSnapshot.data()!)
          : null,
    );
  }

  // ------------------------------------------------------------
  // CREATE / UPDATE PROFESSIONAL PROFILE
  // ------------------------------------------------------------

  Future<void> saveDoctorProfile({
    required String clinicId,
    required String doctorUid,
    required DoctorProfileModel profile,
  }) async {
    await _ensureDoctorOrManager(clinicId, doctorUid);

    if (profile.clinicId != clinicId ||
        profile.userId != doctorUid) {
      throw Exception('Doctor profile information is invalid.');
    }

    final membership = await _getActiveMembership(
      clinicId,
      doctorUid,
    );

    final role = membership['role']
        ?.toString()
        .trim()
        .toLowerCase();

    if (role != 'doctor' && role != 'owner') {
      throw Exception(
        'This user does not have a doctor or owner membership.',
      );
    }

    if (profile.consultationFee < 0) {
      throw Exception('Consultation fee cannot be negative.');
    }

    if (profile.experienceYears < 0) {
      throw Exception('Experience cannot be negative.');
    }

    final reference = _doctors(clinicId).doc(doctorUid);
    final existing = await reference.get();

    final currentUid = _currentUid;

    final data = profile.toMap();

    data['userId'] = doctorUid;
    data['clinicId'] = clinicId;
    data['isClinicOwner'] = role == 'owner';
    final existingData = existing.data();
    final existingCreatedBy = existingData == null
        ? null
        : existingData['createdBy'];

    data['createdBy'] = existingCreatedBy ?? currentUid;
    data['updatedBy'] = currentUid;
    data['updatedAt'] = FieldValue.serverTimestamp();

    if (!existing.exists) {
      data['createdAt'] = FieldValue.serverTimestamp();
    } else {
      data.remove('createdAt');
    }

    await reference.set(
      data,
      SetOptions(merge: true),
    );
  }

  // ------------------------------------------------------------
  // DOCTOR AVAILABILITY
  // ------------------------------------------------------------

  Future<void> updateDoctorStatus({
    required String clinicId,
    required String doctorUid,
    required bool isActive,
  }) async {
    await _ensureManager(clinicId);

    final reference = _doctors(clinicId).doc(doctorUid);
    final snapshot = await reference.get();

    if (!snapshot.exists) {
      throw Exception('Doctor profile not found.');
    }

    await reference.update({
      'isActive': isActive,
      'updatedBy': _currentUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ------------------------------------------------------------
  // DELETE PROFESSIONAL PROFILE
  // ------------------------------------------------------------

  /// Removes only the professional profile.
  ///
  /// It does not delete the Firebase account, invitation,
  /// or clinic membership.
  Future<void> deleteDoctorProfile({
    required String clinicId,
    required String doctorUid,
  }) async {
    await _ensureManager(clinicId);

    final reference = _doctors(clinicId).doc(doctorUid);
    final snapshot = await reference.get();

    if (!snapshot.exists) return;

    final role = snapshot.data()?['isClinicOwner'] == true;

    if (role) {
      throw Exception(
        'The clinic owner profile cannot be deleted from here.',
      );
    }

    await reference.delete();
  }

  // ------------------------------------------------------------
  // HELPERS
  // ------------------------------------------------------------

  String _firstNonEmpty(List<dynamic> values) {
    for (final value in values) {
      final text = value?.toString().trim() ?? '';

      if (text.isNotEmpty) return text;
    }

    return '';
  }
}

// ============================================================
// DOCTOR DIRECTORY ENTRY
// ============================================================

class DoctorDirectoryEntry {
  final String userId;
  final String role;

  final String name;
  final String email;
  final String phoneNumber;
  final String photoUrl;

  final DoctorProfileModel? profile;

  const DoctorDirectoryEntry({
    required this.userId,
    required this.role,
    required this.name,
    required this.email,
    required this.phoneNumber,
    required this.photoUrl,
    required this.profile,
  });

  bool get isClinicOwner => role == 'owner';

  bool get hasProfessionalProfile => profile != null;

  String get displayName =>
      name.isEmpty ? 'Doctor' : name;

  String get specialization =>
      profile?.specialization ?? '';

  bool get isActive => profile?.isActive ?? true;
}
