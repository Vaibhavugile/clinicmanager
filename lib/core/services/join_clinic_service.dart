
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class JoinClinicService {
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  JoinClinicService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  static const Set<String> _allowedRoles = {
    'doctor',
    'receptionist',
    'staff',
    'nurse',
  };

  /// Validates an invitation, creates membership and records acceptance.
  Future<void> joinWithInvitation({
    required String code,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please log in before joining a clinic.');
    }

    final normalizedCode = code
        .trim()
        .replaceAll(RegExp(r'\s+'), '')
        .toUpperCase();

    if (normalizedCode.length < 4) {
      throw Exception('Please enter a valid invitation code.');
    }

    // --------------------------------------------------
    // 1. FIND INVITATION
    // --------------------------------------------------

    final invitationQuery = await _db
        .collectionGroup('invitations')
        .where('code', isEqualTo: normalizedCode)
        .limit(2)
        .get();

    if (invitationQuery.docs.isEmpty) {
      throw Exception('Invalid invitation code.');
    }

    if (invitationQuery.docs.length > 1) {
      throw Exception(
        'This invitation code is not unique. '
        'Please contact your clinic administrator.',
      );
    }

    final invitationRef = invitationQuery.docs.first.reference;
    final clinicRef = invitationRef.parent.parent;

    if (clinicRef == null) {
      throw Exception('Invalid clinic invitation.');
    }

    final userRef = _db.collection('users').doc(user.uid);
    final memberRef = clinicRef.collection('members').doc(user.uid);

    // A stable ID is generated outside the transaction.
    // Firestore transaction retries will reuse this same ID.
    final acceptanceRef =
        invitationRef.collection('acceptances').doc();

    // --------------------------------------------------
    // 2. TRANSACTION
    // --------------------------------------------------

    await _db.runTransaction<void>((transaction) async {
      // READ PRIMARY DOCUMENTS FIRST.

      final invitationSnapshot =
          await transaction.get(invitationRef);

      final clinicSnapshot =
          await transaction.get(clinicRef);

      final memberSnapshot =
          await transaction.get(memberRef);

      final userSnapshot =
          await transaction.get(userRef);

      if (!invitationSnapshot.exists) {
        throw Exception('This invitation no longer exists.');
      }

      if (!clinicSnapshot.exists) {
        throw Exception(
          'The clinic associated with this invitation was not found.',
        );
      }

      final invitation = invitationSnapshot.data()!;
      final clinic = clinicSnapshot.data()!;

      // --------------------------------------------------
      // 3. INVITATION VALIDATION
      // --------------------------------------------------

      final storedCode = (invitation['code'] ?? '')
          .toString()
          .trim()
          .replaceAll(RegExp(r'\s+'), '')
          .toUpperCase();

      if (storedCode != normalizedCode) {
        throw Exception('Invalid invitation code.');
      }

      if (invitation['status'] == 'revoked') {
        throw Exception('This invitation has been revoked.');
      }

      if (invitation['isActive'] != true) {
        throw Exception('This invitation has been deactivated.');
      }

      if (clinic['isActive'] != true ||
          clinic['isDeleted'] == true) {
        throw Exception('This clinic is currently unavailable.');
      }

      // --------------------------------------------------
      // 4. STRICT EXPIRY VALIDATION
      // --------------------------------------------------

      final expiresAtValue = invitation['expiresAt'];

      if (expiresAtValue is! Timestamp) {
        throw Exception(
          'This invitation has an invalid expiry date. '
          'Please contact your clinic administrator.',
        );
      }

      if (!expiresAtValue.toDate().isAfter(DateTime.now())) {
        throw Exception('This invitation has expired.');
      }

      // --------------------------------------------------
      // 5. EMAIL VALIDATION
      // --------------------------------------------------

      final invitedEmail = (invitation['invitedEmail'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      final currentEmail = (user.email ?? '')
          .trim()
          .toLowerCase();

      if (invitedEmail.isNotEmpty &&
          invitedEmail != currentEmail) {
        throw Exception(
          'This invitation was issued to a different email address.',
        );
      }

      // --------------------------------------------------
      // 6. ROLE VALIDATION
      // --------------------------------------------------

      final role = (invitation['role'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      if (!_allowedRoles.contains(role)) {
        throw Exception(
          'This invitation contains an invalid role.',
        );
      }

      // --------------------------------------------------
      // 7. BRANCH VALIDATION
      // --------------------------------------------------

      final rawBranchIds = invitation['branchIds'];

      if (rawBranchIds is! List || rawBranchIds.isEmpty) {
        throw Exception(
          'No branch access is assigned to this invitation.',
        );
      }

      final branchIds = rawBranchIds
          .map((value) => value.toString().trim())
          .where((value) => value.isNotEmpty)
          .toSet()
          .toList();

      if (branchIds.isEmpty) {
        throw Exception(
          'The invitation has no valid branch assignments.',
        );
      }

      // --------------------------------------------------
      // 8. USAGE LIMIT VALIDATION
      // --------------------------------------------------

      final usedCount =
          (invitation['usedCount'] as num?)?.toInt() ?? 0;

      final maxUses =
          (invitation['maxUses'] as num?)?.toInt();

      if (usedCount < 0) {
        throw Exception(
          'This invitation has invalid usage information.',
        );
      }

      if (maxUses != null && maxUses < 1) {
        throw Exception(
          'This invitation has an invalid usage limit.',
        );
      }

      if (maxUses != null && usedCount >= maxUses) {
        throw Exception(
          'This invitation has reached its usage limit.',
        );
      }

      // --------------------------------------------------
      // 9. EXISTING MEMBERSHIP CHECK
      // --------------------------------------------------

      if (memberSnapshot.exists) {
        final existingMember = memberSnapshot.data()!;

        if (existingMember['isActive'] == true) {
          final existingInvitationId =
              existingMember['invitationId'];

          // Idempotent retry: do not create another
          // acceptance record or increment usage.
          if (existingInvitationId == invitationRef.id) {
            return;
          }

          throw Exception(
            'You are already an active member of this clinic.',
          );
        }
      }

      // --------------------------------------------------
      // 10. VERIFY BRANCH DOCUMENTS
      // --------------------------------------------------

      final branchRefs = branchIds
          .map(
            (id) => clinicRef.collection('branches').doc(id),
          )
          .toList();

      final branchSnapshots =
          <DocumentSnapshot<Map<String, dynamic>>>[];

      for (final branchRef in branchRefs) {
        final snapshot = await transaction.get(branchRef);
        branchSnapshots.add(snapshot);
      }

      for (final snapshot in branchSnapshots) {
        if (!snapshot.exists) {
          throw Exception(
            'One of the assigned clinic branches no longer exists.',
          );
        }

        final branch = snapshot.data()!;

        if (branch['isActive'] != true ||
            branch['isDeleted'] == true) {
          throw Exception(
            'One of the assigned branches is unavailable.',
          );
        }
      }

      // --------------------------------------------------
      // 11. PREPARE DATA
      // --------------------------------------------------

      final now = FieldValue.serverTimestamp();

      final rawPermissions = invitation['permissions'];

      final permissions = rawPermissions is Map
          ? Map<String, dynamic>.from(rawPermissions)
          : <String, dynamic>{};

      final userProfile = userSnapshot.data() ?? {};

      final displayName = (
        userProfile['displayName'] ??
        user.displayName ??
        ''
      ).toString().trim();

      final email = (
        userProfile['email'] ??
        user.email ??
        ''
      ).toString().trim();

      // --------------------------------------------------
      // 12. CREATE MEMBERSHIP
      // --------------------------------------------------

      final membershipData = <String, dynamic>{
        'userId': user.uid,
        'clinicId': clinicRef.id,
        'role': role,
        'branchIds': branchIds,
        'isActive': true,
        'joinedAt': now,
        'invitationId': invitationRef.id,
        'permissions': permissions,
      };

      transaction.set(
        memberRef,
        membershipData,
        SetOptions(merge: true),
      );

      // --------------------------------------------------
      // 13. CREATE ACCEPTANCE HISTORY RECORD
      // --------------------------------------------------

      final acceptanceData = <String, dynamic>{
        'userId': user.uid,
        'displayName': displayName,
        'email': email,
        'clinicId': clinicRef.id,
        'invitationId': invitationRef.id,
        'invitationCode': normalizedCode,
        'role': role,
        'branchIds': branchIds,
        'acceptedAt': now,
        'status': 'accepted',
      };

      transaction.set(
        acceptanceRef,
        acceptanceData,
      );

      // --------------------------------------------------
      // 14. UPDATE INVITATION USAGE AND STATUS
      // --------------------------------------------------

      final nextUsedCount = usedCount + 1;

      final isLimitReached =
          maxUses != null && nextUsedCount >= maxUses;

      final invitationUpdates = <String, dynamic>{
        'usedCount': nextUsedCount,
        'lastAcceptedBy': user.uid,
        'lastAcceptedAt': now,
        'updatedAt': now,
        'status': isLimitReached
            ? 'accepted'
            : 'partially_used',
      };

      if (isLimitReached) {
        invitationUpdates['isActive'] = false;
      }

      transaction.update(
        invitationRef,
        invitationUpdates,
      );

      // --------------------------------------------------
      // 15. UPDATE USER CLINIC LIST
      // --------------------------------------------------

      transaction.set(
        userRef,
        {
          'uid': user.uid,
          'email': user.email,
          'displayName': user.displayName,
          'clinicIds': FieldValue.arrayUnion([
            clinicRef.id,
          ]),
          'updatedAt': now,
          if (!userSnapshot.exists) 'createdAt': now,
        },
        SetOptions(merge: true),
      );
    });
  }
}
