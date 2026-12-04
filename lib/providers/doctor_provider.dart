
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/models/doctor_profile_model.dart';
import '../core/services/doctor_service.dart';

class DoctorProvider extends ChangeNotifier {
  final DoctorService _service;

  DoctorProvider({DoctorService? service})
      : _service = service ?? DoctorService();

  StreamSubscription<List<DoctorDirectoryEntry>>? _subscription;

  List<DoctorDirectoryEntry> _doctors = [];

  bool _isLoading = false;
  bool _isSaving = false;

  String? _errorMessage;
  String? _clinicId;
  String _searchQuery = '';

  List<DoctorDirectoryEntry> get doctors => _doctors;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;

  int get totalDoctors => _doctors.length;

  int get activeDoctors =>
      _doctors.where((doctor) {
        return doctor.hasProfessionalProfile && doctor.isActive;
      }).length;

  int get inactiveDoctors =>
      _doctors.where((doctor) {
        return doctor.hasProfessionalProfile && !doctor.isActive;
      }).length;

  int get doctorsWithoutProfile =>
      _doctors.where((doctor) {
        return !doctor.hasProfessionalProfile;
      }).length;

  List<DoctorDirectoryEntry> get filteredDoctors {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) return _doctors;

    return _doctors.where((doctor) {
      return doctor.name.toLowerCase().contains(query) ||
          doctor.email.toLowerCase().contains(query) ||
          doctor.phoneNumber.toLowerCase().contains(query) ||
          doctor.specialization.toLowerCase().contains(query);
    }).toList();
  }

  // ------------------------------------------------------------
  // INITIALIZE DOCTOR STREAM
  // ------------------------------------------------------------

  Future<void> initialize(String clinicId) async {
    if (clinicId.trim().isEmpty) {
      _errorMessage = 'No clinic selected.';
      _doctors = [];
      _isLoading = false;
      notifyListeners();
      return;
    }

    if (_clinicId == clinicId && _subscription != null) {
      return;
    }

    await _subscription?.cancel();

    _clinicId = clinicId;
    _doctors = [];
    _isLoading = true;
    _errorMessage = null;
    _searchQuery = '';

    notifyListeners();

    _subscription = _service
        .watchDoctors(clinicId: clinicId)
        .listen(
      (doctors) {
        _doctors = doctors;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (error) {
        _isLoading = false;
        _errorMessage = _friendlyError(error);
        notifyListeners();
      },
    );
  }

  // ------------------------------------------------------------
  // SEARCH
  // ------------------------------------------------------------

  void search(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    notifyListeners();
  }

  // ------------------------------------------------------------
  // SAVE DOCTOR PROFILE
  // ------------------------------------------------------------

  Future<bool> saveDoctorProfile({
    required String doctorUid,
    required DoctorProfileModel profile,
  }) async {
    final clinicId = _clinicId;

    if (clinicId == null || clinicId.isEmpty) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service.saveDoctorProfile(
        clinicId: clinicId,
        doctorUid: doctorUid,
        profile: profile,
      );

      _isSaving = false;
      notifyListeners();
      return true;
    } catch (error) {
      _isSaving = false;
      _errorMessage = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  // ------------------------------------------------------------
  // UPDATE DOCTOR STATUS
  // ------------------------------------------------------------

  Future<bool> updateDoctorStatus({
    required String doctorUid,
    required bool isActive,
  }) async {
    final clinicId = _clinicId;

    if (clinicId == null || clinicId.isEmpty) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return false;
    }

    try {
      await _service.updateDoctorStatus(
        clinicId: clinicId,
        doctorUid: doctorUid,
        isActive: isActive,
      );

      _errorMessage = null;
      return true;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  // ------------------------------------------------------------
  // DELETE PROFESSIONAL PROFILE
  // ------------------------------------------------------------

  Future<bool> deleteDoctorProfile(String doctorUid) async {
    final clinicId = _clinicId;

    if (clinicId == null || clinicId.isEmpty) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return false;
    }

    try {
      await _service.deleteDoctorProfile(
        clinicId: clinicId,
        doctorUid: doctorUid,
      );

      _errorMessage = null;
      return true;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      notifyListeners();
      return false;
    }
  }

  // ------------------------------------------------------------
  // GET SINGLE DOCTOR
  // ------------------------------------------------------------

  Future<DoctorDirectoryEntry?> getDoctor(String doctorUid) async {
    final clinicId = _clinicId;

    if (clinicId == null || clinicId.isEmpty) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return null;
    }

    try {
      return await _service.getDoctor(
        clinicId: clinicId,
        doctorUid: doctorUid,
      );
    } catch (error) {
      _errorMessage = _friendlyError(error);
      notifyListeners();
      return null;
    }
  }

  // ------------------------------------------------------------
  // ERROR HANDLING
  // ------------------------------------------------------------

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _friendlyError(Object error) {
    return error
        .toString()
        .replaceFirst('Exception: ', '')
        .trim();
  }

  // ------------------------------------------------------------
  // CLEANUP
  // ------------------------------------------------------------

  Future<void> clear() async {
    await _subscription?.cancel();
    _subscription = null;

    _clinicId = null;
    _doctors = [];
    _searchQuery = '';
    _errorMessage = null;
    _isLoading = false;
    _isSaving = false;

    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
