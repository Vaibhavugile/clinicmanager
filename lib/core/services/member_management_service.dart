
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MemberManagementService {
  MemberManagementService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const List<String> allowedRoles = [
    'doctor',
    'receptionist',
    'nurse',
    'staff',
  ];

  // ============================================================
  // UPDATE MEMBER
  // ============================================================

  Future<void> updateMember({
    required String clinicId,
    required String memberId,
    required String role,
    required List<String> branchIds,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('You must be logged in.');
    }

    if (memberId == user.uid) {
      throw Exception('You cannot modify your own membership.');
    }

    final normalizedRole = role.trim().toLowerCase();

    final normalizedBranches = branchIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    if (!allowedRoles.contains(normalizedRole)) {
      throw Exception('Invalid member role.');
    }

    if (normalizedBranches.isEmpty) {
      throw Exception('Select at least one branch.');
    }

    final clinicRef = _firestore.collection('clinics').doc(clinicId);
    final actorRef = clinicRef.collection('members').doc(user.uid);
    final memberRef = clinicRef.collection('members').doc(memberId);

    await _firestore.runTransaction((transaction) async {
      final actorSnapshot = await transaction.get(actorRef);
      final memberSnapshot = await transaction.get(memberRef);

      if (!actorSnapshot.exists || !memberSnapshot.exists) {
        throw Exception('Member information could not be found.');
      }

      final actor = actorSnapshot.data()!;
      final member = memberSnapshot.data()!;

      _validateActor(actor);

      final actorRole = _getRole(actor);
      final targetRole = _getRole(member);

      if (member['isActive'] != true) {
        throw Exception('This member is inactive.');
      }

      if (targetRole == 'owner') {
        throw Exception('The clinic owner cannot be modified here.');
      }

      if (actorRole != 'owner' &&
          (targetRole == 'admin' || normalizedRole == 'admin')) {
        throw Exception(
          'Only the clinic owner can manage administrators.',
        );
      }

      _validateBranchAccess(
        actor: actor,
        actorRole: actorRole,
        selectedBranchIds: normalizedBranches,
      );

      final branchSnapshots = await _getBranchSnapshots(
        transaction: transaction,
        clinicRef: clinicRef,
        branchIds: normalizedBranches,
      );

      _validateBranches(branchSnapshots);

      transaction.update(memberRef, {
        'role': normalizedRole,
        'branchIds': normalizedBranches,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': user.uid,
      });
    });
  }

  // ============================================================
  // DEACTIVATE MEMBER
  // ============================================================

  Future<void> deactivateMember({
    required String clinicId,
    required String memberId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('You must be logged in.');
    }

    if (memberId == user.uid) {
      throw Exception('You cannot deactivate your own membership.');
    }

    final clinicRef = _firestore.collection('clinics').doc(clinicId);
    final actorRef = clinicRef.collection('members').doc(user.uid);
    final memberRef = clinicRef.collection('members').doc(memberId);

    await _firestore.runTransaction((transaction) async {
      final actorSnapshot = await transaction.get(actorRef);
      final memberSnapshot = await transaction.get(memberRef);

      if (!actorSnapshot.exists || !memberSnapshot.exists) {
        throw Exception('Member information could not be found.');
      }

      final actor = actorSnapshot.data()!;
      final member = memberSnapshot.data()!;

      _validateActor(actor);

      final actorRole = _getRole(actor);
      final targetRole = _getRole(member);

      if (targetRole == 'owner') {
        throw Exception('The clinic owner cannot be deactivated.');
      }

      if (actorRole != 'owner' && targetRole == 'admin') {
        throw Exception(
          'Only the clinic owner can deactivate administrators.',
        );
      }

      if (member['isActive'] != true) {
        throw Exception('This member is already inactive.');
      }

      transaction.update(memberRef, {
        'isActive': false,
        'deactivatedAt': FieldValue.serverTimestamp(),
        'deactivatedBy': user.uid,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': user.uid,
      });
    });
  }

  // ============================================================
  // REACTIVATE MEMBER
  // ============================================================

  Future<void> reactivateMember({
    required String clinicId,
    required String memberId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('You must be logged in.');
    }

    if (memberId == user.uid) {
      throw Exception(
        'You cannot change your own membership here.',
      );
    }

    final clinicRef = _firestore.collection('clinics').doc(clinicId);
    final actorRef = clinicRef.collection('members').doc(user.uid);
    final memberRef = clinicRef.collection('members').doc(memberId);

    await _firestore.runTransaction((transaction) async {
      final actorSnapshot = await transaction.get(actorRef);
      final memberSnapshot = await transaction.get(memberRef);

      if (!actorSnapshot.exists || !memberSnapshot.exists) {
        throw Exception('Member information could not be found.');
      }

      final actor = actorSnapshot.data()!;
      final member = memberSnapshot.data()!;

      _validateActor(actor);

      final actorRole = _getRole(actor);
      final targetRole = _getRole(member);

      if (targetRole == 'owner') {
        throw Exception('The clinic owner cannot be modified here.');
      }

      if (actorRole != 'owner' && targetRole == 'admin') {
        throw Exception(
          'Only the clinic owner can reactivate administrators.',
        );
      }

      if (member['isActive'] == true) {
        throw Exception('This member is already active.');
      }

      final branchIds = (member['branchIds'] as List<dynamic>? ?? [])
          .map((value) => value.toString().trim())
          .where((value) => value.isNotEmpty)
          .toSet()
          .toList();

      if (branchIds.isEmpty) {
        throw Exception(
          'This member has no assigned branches. '
          'Edit their branches before reactivation.',
        );
      }

      _validateBranchAccess(
        actor: actor,
        actorRole: actorRole,
        selectedBranchIds: branchIds,
      );

      final branchSnapshots = await _getBranchSnapshots(
        transaction: transaction,
        clinicRef: clinicRef,
        branchIds: branchIds,
      );

      _validateBranches(branchSnapshots);

      transaction.update(memberRef, {
        'isActive': true,
        'reactivatedAt': FieldValue.serverTimestamp(),
        'reactivatedBy': user.uid,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': user.uid,
      });
    });
  }

  // ============================================================
  // VALIDATION HELPERS
  // ============================================================

  void _validateActor(Map<String, dynamic> actor) {
    if (actor['isActive'] != true) {
      throw Exception('Your clinic membership is inactive.');
    }

    final role = _getRole(actor);

    if (role != 'owner' && role != 'admin') {
      throw Exception(
        'You do not have permission to manage team members.',
      );
    }
  }

  String _getRole(Map<String, dynamic> data) {
    return (data['role'] ?? '').toString().trim().toLowerCase();
  }

  void _validateBranchAccess({
    required Map<String, dynamic> actor,
    required String actorRole,
    required List<String> selectedBranchIds,
  }) {
    // Owners can manage assignments across all clinic branches.
    if (actorRole == 'owner') return;

    // Admins are limited to their own assigned branches.
    final actorBranchIds =
        (actor['branchIds'] as List<dynamic>? ?? [])
            .map((value) => value.toString())
            .toSet();

    final hasUnauthorizedBranch = selectedBranchIds.any(
      (id) => !actorBranchIds.contains(id),
    );

    if (hasUnauthorizedBranch) {
      throw Exception(
        'You cannot assign branches outside your own access.',
      );
    }
  }

  Future<List<DocumentSnapshot<Map<String, dynamic>>>>
      _getBranchSnapshots({
    required Transaction transaction,
    required DocumentReference<Map<String, dynamic>> clinicRef,
    required List<String> branchIds,
  }) async {
    final snapshots =
        <DocumentSnapshot<Map<String, dynamic>>>[];

    // All transaction reads happen before any writes.
    for (final branchId in branchIds) {
      final branchRef =
          clinicRef.collection('branches').doc(branchId);

      snapshots.add(await transaction.get(branchRef));
    }

    return snapshots;
  }

  void _validateBranches(
    List<DocumentSnapshot<Map<String, dynamic>>> snapshots,
  ) {
    for (final snapshot in snapshots) {
      if (!snapshot.exists) {
        throw Exception(
          'One or more selected branches do not exist.',
        );
      }

      final branch = snapshot.data()!;

      if (branch['isActive'] == false ||
          branch['isDeleted'] == true) {
        throw Exception(
          'One or more selected branches are inactive.',
        );
      }
    }
  }
}
