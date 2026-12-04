
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class ClinicProvider extends ChangeNotifier {
  ClinicProvider({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  List<Map<String, dynamic>> _clinics = [];
  List<Map<String, dynamic>> _branches = [];

  Map<String, dynamic>? _currentClinic;
  Map<String, dynamic>? _currentBranch;
  Map<String, dynamic>? _currentMembership;

  bool _isLoading = false;
  bool _isInitialized = false;

  String? _errorMessage;

  int _requestVersion = 0;

  List<Map<String, dynamic>> get clinics =>
      List.unmodifiable(_clinics);

  List<Map<String, dynamic>> get branches =>
      List.unmodifiable(_branches);

  Map<String, dynamic>? get currentClinic => _currentClinic;

  Map<String, dynamic>? get currentBranch => _currentBranch;

  Map<String, dynamic>? get currentMembership =>
      _currentMembership;

  String? get clinicId => _currentClinic?['id'] as String?;

  String? get branchId => _currentBranch?['id'] as String?;

  String? get clinicName => _currentClinic?['name'] as String?;

  String? get branchName => _currentBranch?['name'] as String?;

  String? get role => _currentMembership?['role'] as String?;

  bool get isLoading => _isLoading;

  bool get isInitialized => _isInitialized;

  String? get errorMessage => _errorMessage;

  bool get hasClinics => _clinics.isNotEmpty;

  bool get hasBranches => _branches.isNotEmpty;

  bool get hasSelectedClinic => clinicId != null;

  bool get hasSelectedBranch => branchId != null;

  bool get isClinicOwner => role == 'owner';

  bool get isAdmin => role == 'admin' || isClinicOwner;

  /// Load clinics belonging to the authenticated user.
  Future<void> initialize() async {
    final user = _auth.currentUser;

    if (user == null) {
      clear();
      return;
    }

    if (_isInitialized) return;

    await refresh();
  }

  /// Refresh clinic memberships and clinic information.
  Future<void> refresh() async {
    final user = _auth.currentUser;

    if (user == null) {
      clear();
      return;
    }

    final request = ++_requestVersion;

    final previousClinicId = clinicId;
    final previousBranchId = branchId;

    _setLoading(true);
    _errorMessage = null;

    try {
      final membershipSnapshot = await _db
          .collectionGroup('members')
          .where('userId', isEqualTo: user.uid)
          .get();

      if (request != _requestVersion) return;

      final memberships = membershipSnapshot.docs;

      final clinicResults = await Future.wait(
        memberships.map((membershipDoc) async {
          final membership = membershipDoc.data();

          // Ignore inactive memberships.
          if (membership['isActive'] != true) {
            return null;
          }

          final clinicRef =
              membershipDoc.reference.parent.parent;

          if (clinicRef == null) return null;

          final clinicSnapshot = await clinicRef.get();

          if (!clinicSnapshot.exists) return null;

          final clinicData = clinicSnapshot.data();

          if (clinicData == null) return null;

          if (clinicData['isDeleted'] == true) return null;

          if (clinicData['isActive'] != true) return null;

          return {
            'id': clinicSnapshot.id,
            ...clinicData,
            '_membership': membership,
          };
        }),
      );

      if (request != _requestVersion) return;

      _clinics = clinicResults
          .whereType<Map<String, dynamic>>()
          .toList();

      _isInitialized = true;

      Map<String, dynamic>? selectedClinic;

      for (final clinic in _clinics) {
        if (clinic['id'] == previousClinicId) {
          selectedClinic = clinic;
          break;
        }
      }

      selectedClinic ??=
          _clinics.isNotEmpty ? _clinics.first : null;

      if (selectedClinic != null) {
        await _applyClinic(
          selectedClinic,
          request,
          preferredBranchId: previousBranchId,
        );
      } else {
        _clearSelection();
      }

      if (request == _requestVersion) {
        _errorMessage = null;
      }
    } catch (error, stackTrace) {
      debugPrint('ClinicProvider refresh error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (request == _requestVersion) {
        _errorMessage = 'Unable to load your clinics.';
      }
    } finally {
      if (request == _requestVersion) {
        _setLoading(false);
      }
    }
  }

  /// Switch to another clinic.
  Future<bool> selectClinic(String selectedClinicId) async {
    final selectedClinic = _clinics.cast<Map<String, dynamic>?>().firstWhere(
          (clinic) => clinic?['id'] == selectedClinicId,
          orElse: () => null,
        );

    if (selectedClinic == null) return false;

    if (selectedClinicId == clinicId && hasSelectedClinic) {
      return true;
    }

    final request = ++_requestVersion;

    _setLoading(true);
    _errorMessage = null;

    try {
      await _applyClinic(
        selectedClinic,
        request,
      );

      if (request != _requestVersion) return false;

      return hasSelectedClinic;
    } catch (error, stackTrace) {
      debugPrint('Clinic switching error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (request == _requestVersion) {
        _errorMessage = 'Unable to switch clinic.';
      }

      return false;
    } finally {
      if (request == _requestVersion) {
        _setLoading(false);
      }
    }
  }

  /// Load branches accessible through the selected membership.
  Future<void> _applyClinic(
    Map<String, dynamic> clinic,
    int request, {
    String? preferredBranchId,
  }) async {
    final selectedClinicId = clinic['id'] as String;

    final membership =
        clinic['_membership'] as Map<String, dynamic>?;

    if (membership == null ||
        membership['isActive'] != true) {
      throw Exception('Clinic membership is inactive.');
    }

    final branchIds = (membership['branchIds'] as List?)
            ?.whereType<String>()
            .toSet() ??
        <String>{};

    if (branchIds.isEmpty) {
      _currentClinic = null;
      _currentBranch = null;
      _currentMembership = null;
      _branches = [];

      notifyListeners();
      return;
    }

    final branchSnapshot = await _db
        .collection('clinics')
        .doc(selectedClinicId)
        .collection('branches')
        .where('isActive', isEqualTo: true)
        .get();

    if (request != _requestVersion) return;

    final loadedBranches = branchSnapshot.docs
        .where((doc) {
          final data = doc.data();

          return branchIds.contains(doc.id) &&
              data['isDeleted'] != true;
        })
        .map((doc) => {
              'id': doc.id,
              ...doc.data(),
            })
        .toList();

    _currentClinic = Map<String, dynamic>.from(clinic)
      ..remove('_membership');

    _currentMembership =
        Map<String, dynamic>.from(membership);

    _branches = loadedBranches;

    Map<String, dynamic>? selectedBranch;

    final branchToPreserve = preferredBranchId ?? branchId;

    for (final branch in _branches) {
      if (branch['id'] == branchToPreserve) {
        selectedBranch = branch;
        break;
      }
    }

    selectedBranch ??=
        _branches.isNotEmpty ? _branches.first : null;

    _currentBranch = selectedBranch;

    _errorMessage = null;

    notifyListeners();
  }

  /// Switch the active branch.
  bool selectBranch(String selectedBranchId) {
    final selectedBranch = _branches.cast<Map<String, dynamic>?>().firstWhere(
          (branch) => branch?['id'] == selectedBranchId,
          orElse: () => null,
        );

    if (selectedBranch == null) return false;

    _currentBranch = selectedBranch;

    notifyListeners();

    return true;
  }

  /// Check the current user's clinic permission.
  bool hasRole(List<String> allowedRoles) {
    final currentRole = role;

    if (currentRole == null) return false;

    return allowedRoles.contains(currentRole);
  }

  /// Clear cached clinic data on logout.
  void clear() {
    ++_requestVersion;

    _clinics = [];
    _branches = [];

    _currentClinic = null;
    _currentBranch = null;
    _currentMembership = null;

    _isLoading = false;
    _isInitialized = false;
    _errorMessage = null;

    notifyListeners();
  }

  void _clearSelection() {
    _branches = [];

    _currentClinic = null;
    _currentBranch = null;
    _currentMembership = null;

    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
