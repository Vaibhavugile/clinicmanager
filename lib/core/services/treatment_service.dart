
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/treatment_model.dart';

class TreatmentService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  TreatmentService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _treatments(
    String clinicId,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('treatments');
  }

  DocumentReference<Map<String, dynamic>> _membership(
    String clinicId,
    String uid,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('members')
        .doc(uid);
  }

  Future<String> createTreatment({
    required String clinicId,
    required String name,
    required String category,
    required String description,
    required int durationMinutes,
    required double basePrice,
    Map<String, double> doctorPricing = const {},
    List<String> branchIds = const [],
  }) async {
    final user = _requireUser();

    _validateTreatmentInput(
      name: name,
      durationMinutes: durationMinutes,
      basePrice: basePrice,
      doctorPricing: doctorPricing,
    );

    final clinicRef = _firestore.collection('clinics').doc(clinicId);
    final treatmentRef = _treatments(clinicId).doc();

    final normalizedBranches = branchIds.toSet().toList();

    await _firestore.runTransaction((transaction) async {
      final clinicSnapshot = await transaction.get(clinicRef);
      final membershipSnapshot = await transaction.get(
        _membership(clinicId, user.uid),
      );

      _validateClinicAndManager(
        clinicSnapshot: clinicSnapshot,
        membershipSnapshot: membershipSnapshot,
      );

      final membership = membershipSnapshot.data()!;
      final role = (membership['role'] ?? '').toString().toLowerCase();

      if (role != 'owner') {
        final allowedBranches =
            (membership['branchIds'] as List<dynamic>? ?? [])
                .map((e) => e.toString())
                .toSet();

        if (normalizedBranches.any(
          (branchId) => !allowedBranches.contains(branchId),
        )) {
          throw Exception(
            'You can only manage treatments for your assigned branches.',
          );
        }
      }

      final branchRefs = normalizedBranches
          .map(
            (id) => _firestore
                .collection('clinics')
                .doc(clinicId)
                .collection('branches')
                .doc(id),
          )
          .toList();

      final branchSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];

      for (final ref in branchRefs) {
        branchSnapshots.add(await transaction.get(ref));
      }

      _validateBranches(branchSnapshots);

      final now = FieldValue.serverTimestamp();

      final treatment = TreatmentModel(
        id: treatmentRef.id,
        clinicId: clinicId,
        name: name.trim(),
        category: category.trim(),
        description: description.trim(),
        durationMinutes: durationMinutes,
        basePrice: basePrice,
        doctorPricing: doctorPricing,
        branchIds: normalizedBranches,
        isActive: true,
        createdBy: user.uid,
        updatedBy: user.uid,
      );

      final data = treatment.toMap()
        ..['createdAt'] = now
        ..['updatedAt'] = now;

      transaction.set(treatmentRef, data);
    });

    return treatmentRef.id;
  }

  Future<void> updateTreatment({
    required String clinicId,
    required String treatmentId,
    required String name,
    required String category,
    required String description,
    required int durationMinutes,
    required double basePrice,
    Map<String, double> doctorPricing = const {},
    List<String> branchIds = const [],
  }) async {
    final user = _requireUser();

    _validateTreatmentInput(
      name: name,
      durationMinutes: durationMinutes,
      basePrice: basePrice,
      doctorPricing: doctorPricing,
    );

    final clinicRef = _firestore.collection('clinics').doc(clinicId);
    final treatmentRef = _treatments(clinicId).doc(treatmentId);

    final normalizedBranches = branchIds.toSet().toList();

    await _firestore.runTransaction((transaction) async {
      final clinicSnapshot = await transaction.get(clinicRef);
      final membershipSnapshot = await transaction.get(
        _membership(clinicId, user.uid),
      );
      final treatmentSnapshot = await transaction.get(treatmentRef);

      _validateClinicAndManager(
        clinicSnapshot: clinicSnapshot,
        membershipSnapshot: membershipSnapshot,
      );

      if (!treatmentSnapshot.exists) {
        throw Exception('Treatment not found.');
      }

      final membership = membershipSnapshot.data()!;
      final role = (membership['role'] ?? '').toString().toLowerCase();

      if (role != 'owner') {
        final allowedBranches =
            (membership['branchIds'] as List<dynamic>? ?? [])
                .map((e) => e.toString())
                .toSet();

        if (normalizedBranches.any(
          (branchId) => !allowedBranches.contains(branchId),
        )) {
          throw Exception(
            'You can only manage treatments for your assigned branches.',
          );
        }
      }

      final branchRefs = normalizedBranches
          .map(
            (id) => _firestore
                .collection('clinics')
                .doc(clinicId)
                .collection('branches')
                .doc(id),
          )
          .toList();

      final branchSnapshots = <DocumentSnapshot<Map<String, dynamic>>>[];

      for (final ref in branchRefs) {
        branchSnapshots.add(await transaction.get(ref));
      }

      _validateBranches(branchSnapshots);

      transaction.update(treatmentRef, {
        'name': name.trim(),
        'category': category.trim(),
        'description': description.trim(),
        'durationMinutes': durationMinutes,
        'basePrice': basePrice,
        'doctorPricing': doctorPricing,
        'branchIds': normalizedBranches,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': user.uid,
      });
    });
  }

  Future<void> setTreatmentStatus({
    required String clinicId,
    required String treatmentId,
    required bool isActive,
  }) async {
    final user = _requireUser();

    final clinicRef = _firestore.collection('clinics').doc(clinicId);
    final membershipRef = _membership(clinicId, user.uid);
    final treatmentRef = _treatments(clinicId).doc(treatmentId);

    await _firestore.runTransaction((transaction) async {
      final clinicSnapshot = await transaction.get(clinicRef);
      final membershipSnapshot = await transaction.get(membershipRef);
      final treatmentSnapshot = await transaction.get(treatmentRef);

      _validateClinicAndManager(
        clinicSnapshot: clinicSnapshot,
        membershipSnapshot: membershipSnapshot,
      );

      if (!treatmentSnapshot.exists) {
        throw Exception('Treatment not found.');
      }

      transaction.update(treatmentRef, {
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': user.uid,
      });
    });
  }

  Future<void> deleteTreatment({
    required String clinicId,
    required String treatmentId,
  }) async {
    // Treatments are deactivated rather than permanently deleted.
    await setTreatmentStatus(
      clinicId: clinicId,
      treatmentId: treatmentId,
      isActive: false,
    );
  }

  Stream<List<TreatmentModel>> watchTreatments({
    required String clinicId,
    bool activeOnly = false,
  }) {
    return _treatments(clinicId).snapshots().map((snapshot) {
      final treatments = snapshot.docs
          .map(
            (doc) => TreatmentModel.fromMap(
              doc.data(),
              documentId: doc.id,
            ),
          )
          .where((treatment) => !activeOnly || treatment.isActive)
          .toList();

      treatments.sort(
        (a, b) => a.name.toLowerCase().compareTo(
              b.name.toLowerCase(),
            ),
      );

      return treatments;
    });
  }

  Future<TreatmentModel?> getTreatment({
    required String clinicId,
    required String treatmentId,
  }) async {
    final snapshot = await _treatments(clinicId).doc(treatmentId).get();

    if (!snapshot.exists || snapshot.data() == null) {
      return null;
    }

    return TreatmentModel.fromMap(
      snapshot.data()!,
      documentId: snapshot.id,
    );
  }

  User _requireUser() {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in to continue.');
    }

    return user;
  }

  void _validateTreatmentInput({
    required String name,
    required int durationMinutes,
    required double basePrice,
    required Map<String, double> doctorPricing,
  }) {
    if (name.trim().isEmpty) {
      throw Exception('Treatment name is required.');
    }

    if (durationMinutes <= 0) {
      throw Exception('Treatment duration must be greater than zero.');
    }

    if (!basePrice.isFinite || basePrice < 0) {
      throw Exception('Enter a valid treatment price.');
    }

    for (final entry in doctorPricing.entries) {
      if (entry.key.trim().isEmpty ||
          !entry.value.isFinite ||
          entry.value < 0) {
        throw Exception('One or more doctor prices are invalid.');
      }
    }
  }

  void _validateClinicAndManager({
    required DocumentSnapshot<Map<String, dynamic>> clinicSnapshot,
    required DocumentSnapshot<Map<String, dynamic>> membershipSnapshot,
  }) {
    if (!clinicSnapshot.exists) {
      throw Exception('Clinic not found.');
    }

    final clinic = clinicSnapshot.data()!;

    if (clinic['isActive'] == false || clinic['isDeleted'] == true) {
      throw Exception('This clinic is inactive.');
    }

    if (!membershipSnapshot.exists) {
      throw Exception('You are not a member of this clinic.');
    }

    final membership = membershipSnapshot.data()!;

    if (membership['isActive'] != true) {
      throw Exception('Your clinic membership is inactive.');
    }

    final role = (membership['role'] ?? '').toString().toLowerCase();

    if (role != 'owner' && role != 'admin') {
      throw Exception(
        'Only clinic owners and admins can manage treatments.',
      );
    }
  }

  void _validateBranches(
    List<DocumentSnapshot<Map<String, dynamic>>> branches,
  ) {
    for (final branch in branches) {
      if (!branch.exists) {
        throw Exception('One of the selected branches does not exist.');
      }

      final data = branch.data()!;

      if (data['isActive'] == false || data['isDeleted'] == true) {
        throw Exception('One of the selected branches is inactive.');
      }
    }
  }
}
