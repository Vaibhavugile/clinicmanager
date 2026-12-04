
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/models/patient_model.dart';
import '../core/services/patient_service.dart';

class PatientProvider extends ChangeNotifier {
  final PatientService _service;

  PatientProvider({PatientService? service})
      : _service = service ?? PatientService();

  // =============================================================
  // STATE
  // =============================================================

  List<PatientModel> _patients = [];
  List<PatientModel> _searchResults = [];

  StreamSubscription<List<PatientModel>>? _subscription;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isSearching = false;

  String? _errorMessage;
  String _clinicId = '';
  String _searchQuery = '';

  // =============================================================
  // GETTERS
  // =============================================================

  List<PatientModel> get patients => _patients;

  List<PatientModel> get searchResults => _searchResults;

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  bool get isSearching => _isSearching;

  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;

  int get totalPatients => _patients.length;

  int get activePatients =>
      _patients.where((patient) => patient.isActive).length;

  int get inactivePatients =>
      _patients.where((patient) => !patient.isActive).length;

  List<PatientModel> get filteredPatients {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) return _patients;

    return _patients.where((patient) {
      return patient.name.toLowerCase().contains(query) ||
          patient.phone.toLowerCase().contains(query) ||
          patient.email.toLowerCase().contains(query);
    }).toList();
  }

  // =============================================================
  // INITIALIZE LIVE PATIENT LIST
  // =============================================================

  Future<void> initialize(String clinicId) async {
    if (clinicId.trim().isEmpty) return;

    if (_clinicId == clinicId && _subscription != null) {
      return;
    }

    _clinicId = clinicId;

    await _subscription?.cancel();
    _subscription = null;

    _isLoading = true;
    _errorMessage = null;
    _patients = [];

    notifyListeners();

    try {
      _subscription = _service
          .watchPatients(clinicId: clinicId)
          .listen(
        (patients) {
          _patients = patients;
          _isLoading = false;
          _errorMessage = null;
          notifyListeners();
        },
        onError: (error) {
          _isLoading = false;
          _errorMessage = _readableError(error);
          notifyListeners();
        },
      );
    } catch (error) {
      _isLoading = false;
      _errorMessage = _readableError(error);
      notifyListeners();
    }
  }

  // =============================================================
  // REFRESH
  // =============================================================

  Future<void> refresh() async {
    if (_clinicId.isEmpty) return;

    final clinicId = _clinicId;

    await _subscription?.cancel();
    _subscription = null;

    await initialize(clinicId);
  }

  // =============================================================
  // SEARCH
  // =============================================================

  void searchLocally(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> searchPatients(String query) async {
    _searchQuery = query;

    if (query.trim().isEmpty) {
      _searchResults = [];
      _isSearching = false;
      notifyListeners();
      return;
    }

    if (_clinicId.isEmpty) {
      _errorMessage = 'Please select a clinic first.';
      notifyListeners();
      return;
    }

    _isSearching = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _searchResults = await _service.searchPatients(
        clinicId: _clinicId,
        query: query,
      );
    } catch (error) {
      _errorMessage = _readableError(error);
      _searchResults = [];
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  void clearSearch() {
    _searchQuery = '';
    _searchResults = [];
    _isSearching = false;
    notifyListeners();
  }

  // =============================================================
  // GET PATIENT
  // =============================================================

  Future<PatientModel?> getPatient(String patientId) async {
    if (_clinicId.isEmpty) {
      _errorMessage = 'Please select a clinic first.';
      notifyListeners();
      return null;
    }

    try {
      return await _service.getPatient(
        clinicId: _clinicId,
        patientId: patientId,
      );
    } catch (error) {
      _errorMessage = _readableError(error);
      notifyListeners();
      return null;
    }
  }

  // =============================================================
  // CREATE PATIENT
  // =============================================================

  Future<String?> createPatient({
    required String name,
    required String phone,
    String email = '',
  }) async {
    if (_clinicId.isEmpty) {
      _errorMessage = 'Please select a clinic first.';
      notifyListeners();
      return null;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final patientId = await _service.createPatient(
        clinicId: _clinicId,
        name: name,
        phone: phone,
        email: email,
      );

      clearSearch();
      return patientId;
    } catch (error) {
      _errorMessage = _readableError(error);
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // =============================================================
  // UPDATE PATIENT
  // =============================================================

  Future<bool> updatePatient({
    required String patientId,
    required String name,
    required String phone,
    String email = '',
  }) async {
    if (_clinicId.isEmpty) {
      _errorMessage = 'Please select a clinic first.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service.updatePatient(
        clinicId: _clinicId,
        patientId: patientId,
        name: name,
        phone: phone,
        email: email,
      );

      return true;
    } catch (error) {
      _errorMessage = _readableError(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // =============================================================
  // ACTIVATE / DEACTIVATE
  // =============================================================

  Future<bool> setPatientStatus({
    required String patientId,
    required bool isActive,
  }) async {
    if (_clinicId.isEmpty) {
      _errorMessage = 'Please select a clinic first.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service.setPatientStatus(
        clinicId: _clinicId,
        patientId: patientId,
        isActive: isActive,
      );

      return true;
    } catch (error) {
      _errorMessage = _readableError(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // =============================================================
  // DELETE PATIENT (SOFT DELETE)
  // =============================================================

  Future<bool> deletePatient(String patientId) async {
    return setPatientStatus(
      patientId: patientId,
      isActive: false,
    );
  }

  // =============================================================
  // ERROR HANDLING
  // =============================================================

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _readableError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  // =============================================================
  // CLEAR
  // =============================================================

  Future<void> clear() async {
    await _subscription?.cancel();
    _subscription = null;

    _patients = [];
    _searchResults = [];

    _clinicId = '';
    _searchQuery = '';

    _isLoading = false;
    _isSaving = false;
    _isSearching = false;

    _errorMessage = null;

    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
