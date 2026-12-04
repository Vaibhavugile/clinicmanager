
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/services/auth_service.dart';
import 'clinic_provider.dart';
import 'user_provider.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  profileSetupRequired,
  clinicSetupRequired,
  authenticated,
}

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required UserProvider userProvider,
    required ClinicProvider clinicProvider,
    AuthService? authService,
  })  : _userProvider = userProvider,
        _clinicProvider = clinicProvider,
        _authService = authService ?? AuthService.instance {
    _authSubscription = _authService.authStateChanges.listen(
      _handleAuthState,
      onError: _handleAuthError,
    );
  }

  final UserProvider _userProvider;
  final ClinicProvider _clinicProvider;
  final AuthService _authService;

  StreamSubscription<User?>? _authSubscription;

  AuthStatus _status = AuthStatus.initializing;

  bool _isLoading = true;
  String? _errorMessage;

  int _requestVersion = 0;

  AuthStatus get status => _status;

  bool get isLoading => _isLoading;

  bool get isAuthenticated =>
      _authService.currentUser != null;

  bool get isReadyForApp =>
      _status == AuthStatus.authenticated;

  bool get needsProfileSetup =>
      _status == AuthStatus.profileSetupRequired;

  bool get needsClinicSetup =>
      _status == AuthStatus.clinicSetupRequired;

  bool get isInitializing =>
      _status == AuthStatus.initializing;

  String? get errorMessage => _errorMessage;

  User? get currentUser => _authService.currentUser;

  String? get uid => currentUser?.uid;

  /// Process Firebase authentication changes.
  Future<void> _handleAuthState(User? user) async {
    final request = ++_requestVersion;

    if (user == null) {
      _status = AuthStatus.unauthenticated;
      _clinicProvider.clear();
      _errorMessage = null;
      _setLoading(false);
      return;
    }

    _status = AuthStatus.initializing;
    _errorMessage = null;
    _setLoading(true);

    try {
      // Wait until UserProvider has loaded this user's profile.
      await _waitForUserProfile(
        user.uid,
        request,
      );

      if (request != _requestVersion) return;

      if (!_userProvider.profileExists) {
        _status = AuthStatus.profileSetupRequired;
        return;
      }

      if (_userProvider.accountStatus != 'active') {
        _status = AuthStatus.unauthenticated;
        _errorMessage = 'Your account is inactive.';

        await _authService.logout();

        return;
      }

      // Load clinic memberships and accessible branches.
      await _clinicProvider.refresh();

      if (request != _requestVersion) return;

      if (_clinicProvider.errorMessage != null) {
        throw Exception(_clinicProvider.errorMessage);
      }

      if (!_clinicProvider.hasClinics) {
        _status = AuthStatus.clinicSetupRequired;
        return;
      }

      if (!_clinicProvider.hasSelectedClinic) {
        throw Exception('Unable to select your clinic.');
      }

      _status = AuthStatus.authenticated;
    } catch (error, stackTrace) {
      debugPrint('Auth initialization error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (request == _requestVersion) {
        _status = AuthStatus.initializing;
        _errorMessage = 'Unable to initialize your account.';
      }
    } finally {
      if (request == _requestVersion) {
        _setLoading(false);
      }
    }
  }

  /// Wait for the Firestore profile belonging to the given UID.
  Future<void> _waitForUserProfile(
    String userId,
    int request,
  ) async {
    const timeout = Duration(seconds: 15);

    final stopwatch = Stopwatch()..start();

    while (request == _requestVersion) {
      if (_userProvider.errorMessage != null) {
        throw Exception(_userProvider.errorMessage);
      }

      if (_userProvider.isProfileLoadedFor(userId)) {
        return;
      }

      if (stopwatch.elapsed > timeout) {
        throw TimeoutException(
          'User profile loading timed out.',
        );
      }

      await Future.delayed(
        const Duration(milliseconds: 100),
      );
    }
  }

  /// Login with email and password.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _errorMessage = null;
    _setLoading(true);

    try {
      await _authService.login(
        email: email.trim(),
        password: password,
      );

      return true;
    } catch (error) {
      _errorMessage = _cleanError(error);
      return false;
    } finally {
      // Auth-state listener owns session initialization loading.
      if (_authService.currentUser == null) {
        _setLoading(false);
      }
    }
  }

  /// Register with email and password.
  Future<bool> register({
    required String email,
    required String password,
  }) async {
    _errorMessage = null;
    _setLoading(true);

    try {
      await _authService.register(
        email: email.trim(),
        password: password,
      );

      return true;
    } catch (error) {
      _errorMessage = _cleanError(error);
      return false;
    } finally {
      if (_authService.currentUser == null) {
        _setLoading(false);
      }
    }
  }

  /// Send password reset email.
  Future<bool> resetPassword({
    required String email,
  }) async {
    _errorMessage = null;
    _setLoading(true);

    try {
      await _authService.sendPasswordResetEmail(
        email: email.trim(),
      );

      return true;
    } catch (error) {
      _errorMessage = _cleanError(error);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Logout the current user.
  Future<void> logout() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await _authService.logout();

      _clinicProvider.clear();

      _status = AuthStatus.unauthenticated;
    } catch (error) {
      _errorMessage = _cleanError(error);
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  /// Refresh the authenticated session after profile or
  /// clinic onboarding changes.
  Future<void> refreshSession() async {
    final request = ++_requestVersion;

    final user = _authService.currentUser;

    if (user == null) {
      _status = AuthStatus.unauthenticated;
      _clinicProvider.clear();
      _setLoading(false);
      return;
    }

    _status = AuthStatus.initializing;
    _setLoading(true);

    try {
      await _userProvider.reloadFirebaseUser();

      if (request != _requestVersion) return;

      await _waitForUserProfile(
        user.uid,
        request,
      );

      if (request != _requestVersion) return;

      if (!_userProvider.profileExists) {
        _status = AuthStatus.profileSetupRequired;
        return;
      }

      if (_userProvider.accountStatus != 'active') {
        _status = AuthStatus.unauthenticated;
        _errorMessage = 'Your account is inactive.';

        await _authService.logout();

        return;
      }

      await _clinicProvider.refresh();

      if (request != _requestVersion) return;

      if (_clinicProvider.errorMessage != null) {
        throw Exception(_clinicProvider.errorMessage);
      }

      if (!_clinicProvider.hasClinics) {
        _status = AuthStatus.clinicSetupRequired;
        return;
      }

      _status = AuthStatus.authenticated;
      _errorMessage = null;
    } catch (error, stackTrace) {
      debugPrint('Session refresh error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (request == _requestVersion) {
        _errorMessage = 'Unable to refresh your session.';
      }
    } finally {
      if (request == _requestVersion) {
        _setLoading(false);
      }
    }
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _handleAuthError(Object error) {
    debugPrint('Auth state stream error: $error');

    _errorMessage = 'Authentication connection failed.';
    _setLoading(false);
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    ++_requestVersion;
    _authSubscription?.cancel();
    super.dispose();
  }
}
