
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserProfileService {
  UserProfileService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  /// Creates or updates the authenticated user's profile.
  ///
  /// Safe to retry: it never creates a second document for the same UID.
  /// Existing clinic IDs, preferences and other profile fields are preserved.
  Future<void> createProfile({
    required String fullName,
    required String phoneNumber,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final name = fullName.trim();
    final phone = phoneNumber.trim();

    if (name.length < 2 || name.length > 100) {
      throw Exception('Please enter a valid full name.');
    }

    final digits = phone.replaceAll(RegExp(r'\D'), '');

    if (digits.length < 10 || digits.length > 15) {
      throw Exception('Please enter a valid phone number.');
    }

    final userRef = _db.collection('users').doc(user.uid);
    final timestamp = FieldValue.serverTimestamp();

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);

      final profileData = <String, dynamic>{
        'uid': user.uid,
        'email': user.email,
        'displayName': name,
        'phoneNumber': phone,
        'photoUrl': user.photoURL,
        'accountStatus': 'active',
        'profileCompleted': true,
        'updatedAt': timestamp,
      };

      if (!snapshot.exists) {
        profileData['createdAt'] = timestamp;
      }

      // Merge preserves existing fields such as clinicIds,
      // preferences and other account metadata.
      transaction.set(
        userRef,
        profileData,
        SetOptions(merge: true),
      );
    });

    // Firestore is the source of truth for the saved profile.
    // Firebase Auth display name is updated as a secondary operation.
    try {
      await user.updateDisplayName(name);
    } catch (error) {
      // Do not report profile saving as failed when Firestore
      // has already successfully saved the profile.
      print('Unable to update Firebase Auth display name: $error');
    }
  }

  /// Returns the authenticated user's profile.
  Future<Map<String, dynamic>?> getProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login first.');
    }

    final snapshot = await _db
        .collection('users')
        .doc(user.uid)
        .get();

    if (!snapshot.exists) return null;

    return {
      'id': snapshot.id,
      ...snapshot.data()!,
    };
  }

  /// Checks whether the authenticated user's profile exists.
  Future<bool> profileExists() async {
    final user = _auth.currentUser;

    if (user == null) return false;

    final snapshot = await _db
        .collection('users')
        .doc(user.uid)
        .get();

    return snapshot.exists;
  }
}
