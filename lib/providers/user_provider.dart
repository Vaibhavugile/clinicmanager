
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class UserProvider extends ChangeNotifier {
  UserProvider({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance {
    _authSubscription = _auth.authStateChanges().listen(
      _handleAuthChange,
      onError: _handleAuthError,
    );
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  StreamSubscription<User?>? _authSubscription;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _profileSubscription;

  User? _firebaseUser;
  Map<String, dynamic>? _profile;

  bool _isLoading = true;
  bool _profileExists = false;

  String? _loadedProfileUid;
  String? _errorMessage;

  int _requestVersion = 0;

  User? get firebaseUser => _firebaseUser;

  Map<String, dynamic>? get profile => _profile;

  String? get uid => _firebaseUser?.uid;

  String? get email => _firebaseUser?.email;

  String? get displayName =>
      _profile?['displayName'] as String? ??
      _firebaseUser?.displayName;

  String? get phoneNumber =>
      _profile?['phoneNumber'] as String? ??
      _firebaseUser?.phoneNumber;

  String? get photoUrl =>
      _profile?['photoUrl'] as String? ??
      _firebaseUser?.photoURL;

  String? get accountStatus =>
      _profile?['accountStatus'] as String?;

  bool get isLoading => _isLoading;

  bool get profileExists => _profileExists;

  bool get isAuthenticated => _firebaseUser != null;

  bool get isActive => accountStatus == 'active';

  String? get errorMessage => _errorMessage;

  /// True only after the Firestore profile for this UID
  /// has successfully loaded.
  bool get isProfileLoaded =>
      _firebaseUser != null &&
      _loadedProfileUid == _firebaseUser!.uid;

  /// Verify that the profile belongs to the requested UID.
  bool isProfileLoadedFor(String userId) {
    return _loadedProfileUid == userId &&
        _firebaseUser?.uid == userId;
  }

  /// Handle Firebase authentication changes.
  Future<void> _handleAuthChange(User? user) async {
    final request = ++_requestVersion;

    final previousSubscription = _profileSubscription;
    _profileSubscription = null;

    await previousSubscription?.cancel();

    // Ignore outdated authentication events.
    if (request != _requestVersion) return;

    _firebaseUser = user;
    _profile = null;
    _profileExists = false;
    _loadedProfileUid = null;
    _errorMessage = null;

    if (user == null) {
      _setLoading(false);
      return;
    }

    _setLoading(true);

    final profileReference =
        _db.collection('users').doc(user.uid);

    _profileSubscription = profileReference.snapshots().listen(
      (snapshot) {
        if (request != _requestVersion) return;

        _profileExists = snapshot.exists;
        _profile = snapshot.data();

        _loadedProfileUid = user.uid;
        _errorMessage = null;

        _setLoading(false);
      },
      onError: (error) {
        if (request != _requestVersion) return;

        debugPrint('User profile listener error: $error');

        _errorMessage = 'Unable to load your profile.';
        _setLoading(false);
      },
    );
  }

  void _handleAuthError(Object error) {
    debugPrint('Authentication state error: $error');

    _errorMessage = 'Unable to verify your account.';
    _setLoading(false);
  }

  /// Refresh Firebase user information.
  Future<void> reloadFirebaseUser() async {
    await _firebaseUser?.reload();

    _firebaseUser = _auth.currentUser;

    notifyListeners();
  }

  /// Update permitted profile fields.
  ///
  /// Account status, roles and permissions must only be
  /// changed through trusted backend operations.
  Future<void> updateProfile({
    String? displayName,
    String? phoneNumber,
    String? photoUrl,
  }) async {
    final userId = uid;

    if (userId == null) {
      throw Exception('User is not authenticated.');
    }

    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (displayName != null) {
      updates['displayName'] = displayName.trim();
    }

    if (phoneNumber != null) {
      updates['phoneNumber'] = phoneNumber.trim();
    }

    if (photoUrl != null) {
      updates['photoUrl'] = photoUrl.trim();
    }

    await _db.collection('users').doc(userId).update(updates);

    if (displayName != null) {
      await _firebaseUser?.updateDisplayName(displayName.trim());
    }

    if (photoUrl != null) {
      await _firebaseUser?.updatePhotoURL(photoUrl.trim());
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    ++_requestVersion;

    _authSubscription?.cancel();
    _profileSubscription?.cancel();

    super.dispose();
  }
}
