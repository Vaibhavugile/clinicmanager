
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class InvitationResult {
  final String invitationId;
  final String code;
  final DateTime expiresAt;

  const InvitationResult({
    required this.invitationId,
    required this.code,
    required this.expiresAt,
  });
}

class InvitationService {
  InvitationService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const List<String> allowedRoles = [
    'doctor',
    'receptionist',
    'staff',
    'nurse',
  ];

  static const String _characters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  String _generateCode() {
    final random = Random.secure();

    return List.generate(
      8,
      (_) => _characters[random.nextInt(_characters.length)],
    ).join();
  }

  Future<InvitationResult> createInvitation({
    required String clinicId,
    required List<String> branchIds,
    required String role,
    required int expiresInDays,
    String? invitedEmail,
    int? maxUses,
    Map<String, dynamic>? permissions,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('You must be logged in.');
    }

    final normalizedRole = role.trim().toLowerCase();

    if (!allowedRoles.contains(normalizedRole)) {
      throw Exception('Invalid invitation role.');
    }

    if (expiresInDays < 1 || expiresInDays > 365) {
      throw Exception('Expiry must be between 1 and 365 days.');
    }

    if (maxUses != null && maxUses < 1) {
      throw Exception('Maximum uses must be at least 1.');
    }

    final normalizedBranches = branchIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    if (normalizedBranches.isEmpty) {
      throw Exception('Select at least one branch.');
    }

    final normalizedEmail = invitedEmail?.trim().toLowerCase();

    if (normalizedEmail != null &&
        normalizedEmail.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
            .hasMatch(normalizedEmail)) {
      throw Exception('Enter a valid email address.');
    }

    final clinicRef = _firestore.collection('clinics').doc(clinicId);

    final memberRef =
        clinicRef.collection('members').doc(user.uid);

    final now = DateTime.now();
    final expiresAt = now.add(Duration(days: expiresInDays));

    final safePermissions = permissions ?? <String, dynamic>{};

    // Retry if a generated invitation code is already reserved.
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = _generateCode();

      final invitationRef =
          clinicRef.collection('invitations').doc(code);

      final codeRef =
          _firestore.collection('invitationCodes').doc(code);

      try {
        await _firestore.runTransaction((transaction) async {
          final clinicSnapshot = await transaction.get(clinicRef);
          final memberSnapshot = await transaction.get(memberRef);
          final codeSnapshot = await transaction.get(codeRef);
          final invitationSnapshot =
              await transaction.get(invitationRef);

          if (codeSnapshot.exists || invitationSnapshot.exists) {
            throw _InvitationCodeCollision();
          }

          if (!clinicSnapshot.exists) {
            throw Exception('Clinic not found.');
          }

          final clinic = clinicSnapshot.data()!;

          if (clinic['isActive'] == false ||
              clinic['isDeleted'] == true) {
            throw Exception('This clinic is inactive.');
          }

          if (!memberSnapshot.exists) {
            throw Exception('You are not a member of this clinic.');
          }

          final membership = memberSnapshot.data()!;

          if (membership['isActive'] != true) {
            throw Exception('Your clinic membership is inactive.');
          }

          final creatorRole =
              (membership['role'] ?? '').toString().toLowerCase();

          if (creatorRole != 'owner' && creatorRole != 'admin') {
            throw Exception(
              'Only clinic owners and admins can create invitations.',
            );
          }

          final creatorBranches =
              (membership['branchIds'] as List<dynamic>? ?? [])
                  .map((value) => value.toString())
                  .toSet();

          if (creatorRole != 'owner') {
            final unauthorized = normalizedBranches.any(
              (id) => !creatorBranches.contains(id),
            );

            if (unauthorized) {
              throw Exception(
                'You cannot invite members to branches outside your access.',
              );
            }
          }

          // All branch reads happen before transaction writes.
          final branchSnapshots =
              <DocumentSnapshot<Map<String, dynamic>>>[];

          for (final branchId in normalizedBranches) {
            final branchRef =
                clinicRef.collection('branches').doc(branchId);

            branchSnapshots.add(await transaction.get(branchRef));
          }

          for (final branchSnapshot in branchSnapshots) {
            if (!branchSnapshot.exists) {
              throw Exception('A selected branch does not exist.');
            }

            final branch = branchSnapshot.data()!;

            if (branch['isActive'] == false ||
                branch['isDeleted'] == true) {
              throw Exception('A selected branch is inactive.');
            }
          }

          final timestamp = Timestamp.fromDate(now);

          transaction.set(invitationRef, {
            'code': code,
            'clinicId': clinicId,
            'isActive': true,
            'status': 'pending',
            'role': normalizedRole,
            'branchIds': normalizedBranches,
            'invitedEmail': normalizedEmail ?? '',
            'expiresAt': Timestamp.fromDate(expiresAt),
            'usedCount': 0,
            'maxUses': maxUses,
            'permissions': safePermissions,
            'createdBy': user.uid,
            'createdByEmail': user.email ?? '',
            'createdAt': timestamp,
            'updatedAt': timestamp,
          });

          transaction.set(codeRef, {
            'code': code,
            'clinicId': clinicId,
            'invitationId': code,
            'createdAt': timestamp,
          });
        });

        return InvitationResult(
          invitationId: code,
          code: code,
          expiresAt: expiresAt,
        );
      } on _InvitationCodeCollision {
        // Generate another code and retry.
        continue;
      }
    }

    throw Exception(
      'Unable to generate a unique invitation code. Please try again.',
    );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchInvitations({
    required String clinicId,
  }) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('invitations')
        .snapshots();
  }

  Future<void> revokeInvitation({
    required String clinicId,
    required String invitationId,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('You must be logged in.');
    }

    final clinicRef = _firestore.collection('clinics').doc(clinicId);

    final memberRef =
        clinicRef.collection('members').doc(user.uid);

    final invitationRef =
        clinicRef.collection('invitations').doc(invitationId);

    await _firestore.runTransaction((transaction) async {
      final memberSnapshot = await transaction.get(memberRef);
      final invitationSnapshot = await transaction.get(invitationRef);

      if (!memberSnapshot.exists || !invitationSnapshot.exists) {
        throw Exception('Member or invitation not found.');
      }

      final member = memberSnapshot.data()!;
      final invitation = invitationSnapshot.data()!;

      if (member['isActive'] != true) {
        throw Exception('Your membership is inactive.');
      }

      final role = (member['role'] ?? '').toString().toLowerCase();

      if (role != 'owner' && role != 'admin') {
        throw Exception('You cannot revoke invitations.');
      }

      if (invitation['isActive'] != true) {
        throw Exception('This invitation is already inactive.');
      }

      transaction.update(invitationRef, {
        'isActive': false,
        'status': 'revoked',
        'revokedBy': user.uid,
        'revokedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}

class _InvitationCodeCollision implements Exception {
  const _InvitationCodeCollision();
}
