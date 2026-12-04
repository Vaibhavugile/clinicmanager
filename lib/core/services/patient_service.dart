
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/patient_model.dart';

class PatientService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  PatientService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  // =============================================================
  // COLLECTION REFERENCES
  // =============================================================

  CollectionReference<Map<String, dynamic>> _patients(
    String clinicId,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('patients');
  }

  DocumentReference<Map<String, dynamic>> _member(
    String clinicId,
    String uid,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('members')
        .doc(uid);
  }

  // =============================================================
  // AUTHORIZATION
  // =============================================================

  Future<String> _requireMember(
    String clinicId, {
    List<String>? allowedRoles,
  }) async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw Exception('Please sign in to continue.');
    }

    final clinicSnapshot = await _firestore
        .collection('clinics')
        .doc(clinicId)
        .get();

    if (!clinicSnapshot.exists) {
      throw Exception('Clinic not found.');
    }

    final clinicData = clinicSnapshot.data()!;

    if (clinicData['isActive'] == false ||
        clinicData['isDeleted'] == true) {
      throw Exception('This clinic is currently unavailable.');
    }

    final membership = await _member(clinicId, uid).get();

    if (!membership.exists) {
      throw Exception('You are not a member of this clinic.');
    }

    final memberData = membership.data()!;

    if (memberData['isActive'] != true) {
      throw Exception('Your clinic membership is inactive.');
    }

    final role = memberData['role']?.toString() ?? '';

    if (allowedRoles != null && !allowedRoles.contains(role)) {
      throw Exception('You do not have permission to perform this action.');
    }

    return uid;
  }

  Future<String> _requireManager(String clinicId) {
    return _requireMember(
      clinicId,
      allowedRoles: const ['owner', 'admin'],
    );
  }

  // =============================================================
  // CREATE PATIENT
  // =============================================================

  Future<String> createPatient({
    required String clinicId,
    required String name,
    required String phone,
    String email = '',
  }) async {
    final uid = await _requireMember(
      clinicId,
      allowedRoles: const [
        'owner',
        'admin',
        'receptionist',
        'staff',
      ],
    );

    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    final cleanEmail = email.trim();

    if (cleanName.isEmpty) {
      throw Exception('Patient name is required.');
    }

    if (cleanPhone.isEmpty) {
      throw Exception('Patient phone number is required.');
    }

    // Prevent duplicate active patient records with the same phone.
    final duplicate = await _patients(clinicId)
        .where('phone', isEqualTo: cleanPhone)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (duplicate.docs.isNotEmpty) {
      throw Exception(
        'A patient with this phone number already exists.',
      );
    }

    final document = _patients(clinicId).doc();

    await document.set({
      'clinicId': clinicId,
      'name': cleanName,
      'phone': cleanPhone,
      'email': cleanEmail,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': uid,
      'updatedBy': uid,
    });

    return document.id;
  }

  // =============================================================
  // UPDATE PATIENT
  // =============================================================

  Future<void> updatePatient({
    required String clinicId,
    required String patientId,
    required String name,
    required String phone,
    String email = '',
  }) async {
    final uid = await _requireMember(
      clinicId,
      allowedRoles: const [
        'owner',
        'admin',
        'receptionist',
      ],
    );

    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    final cleanEmail = email.trim();

    if (patientId.trim().isEmpty) {
      throw Exception('Invalid patient.');
    }

    if (cleanName.isEmpty) {
      throw Exception('Patient name is required.');
    }

    if (cleanPhone.isEmpty) {
      throw Exception('Patient phone number is required.');
    }

    final patientRef = _patients(clinicId).doc(patientId);
    final patientSnapshot = await patientRef.get();

    if (!patientSnapshot.exists) {
      throw Exception('Patient not found.');
    }

    final patientData = patientSnapshot.data()!;

    if (patientData['isActive'] != true) {
      throw Exception('This patient record is inactive.');
    }

    // Check duplicate phone only if the phone number changed.
    if (patientData['phone']?.toString() != cleanPhone) {
      final duplicate = await _patients(clinicId)
          .where('phone', isEqualTo: cleanPhone)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (duplicate.docs.any((doc) => doc.id != patientId)) {
        throw Exception(
          'Another patient already uses this phone number.',
        );
      }
    }

    await patientRef.update({
      'name': cleanName,
      'phone': cleanPhone,
      'email': cleanEmail,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
    });
  }

  // =============================================================
  // GET PATIENT
  // =============================================================

  Future<PatientModel?> getPatient({
    required String clinicId,
    required String patientId,
  }) async {
    await _requireMember(clinicId);

    final snapshot = await _patients(clinicId).doc(patientId).get();

    if (!snapshot.exists) return null;

    return PatientModel.fromMap(
      snapshot.id,
      snapshot.data()!,
    );
  }

  // =============================================================
  // WATCH ALL PATIENTS
  // =============================================================

  Stream<List<PatientModel>> watchPatients({
    required String clinicId,
    bool includeInactive = false,
  }) async* {
    await _requireMember(clinicId);

    Query<Map<String, dynamic>> query = _patients(clinicId)
        .orderBy('name');

    if (!includeInactive) {
      query = query.where('isActive', isEqualTo: true);
    }

    yield* query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return PatientModel.fromMap(
          doc.id,
          doc.data(),
        );
      }).toList();
    });
  }

  // =============================================================
  // SEARCH PATIENTS
  // =============================================================

  Future<List<PatientModel>> searchPatients({
    required String clinicId,
    required String query,
    int limit = 30,
  }) async {
    await _requireMember(clinicId);

    final search = query.trim();

    if (search.isEmpty) return [];

    final safeLimit = limit.clamp(1, 100);

    final nameQuery = _patients(clinicId)
        .where('isActive', isEqualTo: true)
        .orderBy('name')
        .startAt([search])
        .endAt(['$search\uf8ff'])
        .limit(safeLimit);

    final phoneQuery = _patients(clinicId)
        .where('isActive', isEqualTo: true)
        .where('phone', isEqualTo: search)
        .limit(safeLimit);

    final results = await Future.wait([
      nameQuery.get(),
      phoneQuery.get(),
    ]);

    final unique = <String, PatientModel>{};

    for (final snapshot in results) {
      for (final doc in snapshot.docs) {
        unique[doc.id] = PatientModel.fromMap(
          doc.id,
          doc.data(),
        );
      }
    }

    final patients = unique.values.toList()
      ..sort(
        (a, b) => a.name.toLowerCase().compareTo(
              b.name.toLowerCase(),
            ),
      );

    return patients.take(safeLimit).toList();
  }

  // =============================================================
  // SET PATIENT STATUS
  // =============================================================

  Future<void> setPatientStatus({
    required String clinicId,
    required String patientId,
    required bool isActive,
  }) async {
    final uid = await _requireManager(clinicId);

    final patientRef = _patients(clinicId).doc(patientId);

    final snapshot = await patientRef.get();

    if (!snapshot.exists) {
      throw Exception('Patient not found.');
    }

    await patientRef.update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': uid,
    });
  }

  // =============================================================
  // SOFT DELETE PATIENT
  // =============================================================

  Future<void> deletePatient({
    required String clinicId,
    required String patientId,
  }) async {
    await setPatientStatus(
      clinicId: clinicId,
      patientId: patientId,
      isActive: false,
    );
  }
}
