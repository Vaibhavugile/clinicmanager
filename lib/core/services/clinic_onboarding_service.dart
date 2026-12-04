
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ClinicOnboardingService {
  ClinicOnboardingService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<Map<String, String>> createClinic({
    required String clinicName,
    required String ownerName,
    required String phoneNumber,
    required String branchName,
    String? clinicType,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login before creating a clinic.');
    }

    final cleanClinicName = clinicName.trim();
    final cleanOwnerName = ownerName.trim();
    final cleanPhone = phoneNumber.trim();
    final cleanBranchName = branchName.trim();
    final cleanClinicType = clinicType?.trim();

    if (cleanClinicName.length < 2) {
      throw Exception('Enter a valid clinic name.');
    }

    if (cleanOwnerName.length < 2) {
      throw Exception('Enter a valid owner name.');
    }

    if (cleanPhone.length < 10) {
      throw Exception('Enter a valid phone number.');
    }

    if (cleanBranchName.length < 2) {
      throw Exception('Enter a valid branch name.');
    }

    final userRef = _db.collection('users').doc(user.uid);

    final clinicRef = _db.collection('clinics').doc();

    final branchRef = clinicRef
        .collection('branches')
        .doc();

    final memberRef = clinicRef
        .collection('members')
        .doc(user.uid);

    await _db.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);

      final timestamp = FieldValue.serverTimestamp();

      transaction.set(
        userRef,
        {
          'uid': user.uid,
          'email': user.email,
          'displayName': cleanOwnerName,
          'phoneNumber': cleanPhone,
          'accountStatus': 'active',
          'updatedAt': timestamp,
          if (!userSnapshot.exists) 'createdAt': timestamp,
        },
        SetOptions(merge: true),
      );

      transaction.set(clinicRef, {
        'name': cleanClinicName,
        'ownerId': user.uid,
        'clinicType': cleanClinicType?.isNotEmpty == true
            ? cleanClinicType
            : 'general',
        'isActive': true,
        'isDeleted': false,
        'createdAt': timestamp,
        'updatedAt': timestamp,
      });

      transaction.set(branchRef, {
        'name': cleanBranchName,
        'isActive': true,
        'isDeleted': false,
        'createdAt': timestamp,
        'updatedAt': timestamp,
      });

      transaction.set(memberRef, {
        'userId': user.uid,
        'clinicId': clinicRef.id,
        'role': 'owner',
        'branchIds': [branchRef.id],
        'isActive': true,
        'createdAt': timestamp,
        'updatedAt': timestamp,
      });
    });

    return {
      'clinicId': clinicRef.id,
      'branchId': branchRef.id,
    };
  }
}
