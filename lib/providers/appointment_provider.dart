
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/models/appointment_model.dart';
import '../core/services/appointment_service.dart';

class AppointmentProvider extends ChangeNotifier {
  final AppointmentService _service;

  AppointmentProvider({
    AppointmentService? service,
  }) : _service = service ?? AppointmentService();

  // ------------------------------------------------------------
  // STATE
  // ------------------------------------------------------------

  List<AppointmentModel> _appointments = [];
  List<PatientSearchResult> _patientResults = [];
  List<AppointmentSlot> _availableSlots = [];

  StreamSubscription<List<AppointmentModel>>? _subscription;

  bool _isLoading = false;
  bool _isSearchingPatients = false;
  bool _isCreatingPatient = false;
  bool _isLoadingSlots = false;
  bool _isSaving = false;

  String? _errorMessage;
  String? _clinicId;
  String? _branchId;

  DateTime _selectedDate = DateTime.now();

  // ------------------------------------------------------------
  // GETTERS
  // ------------------------------------------------------------

  List<AppointmentModel> get appointments =>
      List.unmodifiable(_appointments);

  List<PatientSearchResult> get patientResults =>
      List.unmodifiable(_patientResults);

  List<AppointmentSlot> get availableSlots =>
      List.unmodifiable(_availableSlots);

  bool get isLoading => _isLoading;
  bool get isSearchingPatients => _isSearchingPatients;
  bool get isCreatingPatient => _isCreatingPatient;
  bool get isLoadingSlots => _isLoadingSlots;
  bool get isSaving => _isSaving;

  String? get errorMessage => _errorMessage;

  DateTime get selectedDate => _selectedDate;

  int get totalAppointments => _appointments.length;

  int get pendingAppointments => _appointments
      .where((item) => item.status == AppointmentStatus.pending)
      .length;

  int get confirmedAppointments => _appointments
      .where((item) => item.status == AppointmentStatus.confirmed)
      .length;

  int get completedAppointments => _appointments
      .where((item) => item.status == AppointmentStatus.completed)
      .length;

  int get cancelledAppointments => _appointments
      .where((item) => item.status == AppointmentStatus.cancelled)
      .length;

  int get noShowAppointments => _appointments
      .where((item) => item.status == AppointmentStatus.noShow)
      .length;

  int get postponedAppointments => _appointments
      .where((item) => item.status == AppointmentStatus.postponed)
      .length;

  List<AppointmentModel> get todayAppointments {
    final now = DateTime.now();

    return _appointments.where((item) {
      return item.startAt.year == now.year &&
          item.startAt.month == now.month &&
          item.startAt.day == now.day;
    }).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
  }

  List<AppointmentModel> get selectedDateAppointments {
    return _appointments.where((item) {
      return item.startAt.year == _selectedDate.year &&
          item.startAt.month == _selectedDate.month &&
          item.startAt.day == _selectedDate.day;
    }).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
  }

  List<AppointmentModel> get upcomingAppointments {
    final now = DateTime.now();

    return _appointments.where((item) {
      return item.startAt.isAfter(now) &&
          (item.status == AppointmentStatus.pending ||
              item.status == AppointmentStatus.confirmed);
    }).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
  }

  // ------------------------------------------------------------
  // INITIALIZE APPOINTMENT STREAM
  // ------------------------------------------------------------

  Future<void> initialize({
    required String clinicId,
    String? branchId,
    DateTime? date,
  }) async {
    final normalizedBranch =
        branchId == null || branchId.isEmpty ? null : branchId;

    final normalizedDate = date == null
        ? null
        : DateTime(date.year, date.month, date.day);

    final sameConfiguration = _clinicId == clinicId &&
        _branchId == normalizedBranch &&
        _sameDate(_streamDate, normalizedDate) &&
        _subscription != null;

    if (sameConfiguration) return;

    _clinicId = clinicId;
    _branchId = normalizedBranch;
    _streamDate = normalizedDate;

    await _subscription?.cancel();
    _subscription = null;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _service
        .watchAppointments(
          clinicId: clinicId,
          branchId: normalizedBranch,
          date: normalizedDate,
        )
        .listen(
      (items) {
        _appointments = items;
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
      },
      onError: (error) {
        _isLoading = false;
        _errorMessage = _message(error);
        notifyListeners();
      },
    );
  }

  DateTime? _streamDate;

  bool _sameDate(DateTime? first, DateTime? second) {
    if (first == null || second == null) {
      return first == second;
    }

    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  // ------------------------------------------------------------
  // REFRESH
  // ------------------------------------------------------------

  Future<void> refresh() async {
    final clinicId = _clinicId;

    if (clinicId == null) return;

    final branchId = _branchId;
    final date = _streamDate;

    await initialize(
      clinicId: clinicId,
      branchId: branchId,
      date: date,
    );

    if (_subscription == null) return;
  }

  // ------------------------------------------------------------
  // SELECT DATE
  // ------------------------------------------------------------

  void selectDate(DateTime date) {
    _selectedDate = DateTime(
      date.year,
      date.month,
      date.day,
    );

    notifyListeners();
  }

  // ------------------------------------------------------------
  // PATIENT SEARCH
  // ------------------------------------------------------------

  Future<void> searchPatients(String query) async {
    final clinicId = _clinicId;

    if (clinicId == null) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return;
    }

    final value = query.trim();

    if (value.isEmpty) {
      _patientResults = [];
      _isSearchingPatients = false;
      notifyListeners();
      return;
    }

    _isSearchingPatients = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await _service.searchPatients(
        clinicId: clinicId,
        query: value,
      );

      _patientResults = results;
    } catch (error) {
      _errorMessage = _message(error);
      _patientResults = [];
    } finally {
      _isSearchingPatients = false;
      notifyListeners();
    }
  }

  void clearPatientSearch() {
    _patientResults = [];
    _isSearchingPatients = false;
    notifyListeners();
  }

  // ------------------------------------------------------------
  // CREATE PATIENT INLINE
  // ------------------------------------------------------------

  Future<PatientSearchResult?> createPatient({
    required String name,
    required String phone,
    String email = '',
  }) async {
    final clinicId = _clinicId;

    if (clinicId == null) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return null;
    }

    if (_isCreatingPatient) return null;

    _isCreatingPatient = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final patient = await _service.createPatient(
        clinicId: clinicId,
        name: name,
        phone: phone,
        email: email,
      );

      _patientResults = [
        patient,
        ..._patientResults.where((item) => item.id != patient.id),
      ];

      return patient;
    } catch (error) {
      _errorMessage = _message(error);
      return null;
    } finally {
      _isCreatingPatient = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------
  // DOCTOR AVAILABILITY
  // ------------------------------------------------------------

  Future<void> loadAvailableSlots({
    required String doctorId,
    required String branchId,
    required String treatmentId,
    required DateTime date,
    int slotIntervalMinutes = 15,
  }) async {
    final clinicId = _clinicId;

    if (clinicId == null) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return;
    }

    _isLoadingSlots = true;
    _availableSlots = [];
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await _service.getAvailableSlots(
        clinicId: clinicId,
        doctorId: doctorId,
        branchId: branchId,
        treatmentId: treatmentId,
        date: date,
        slotIntervalMinutes: slotIntervalMinutes,
      );

      _availableSlots = results;
    } catch (error) {
      _errorMessage = _message(error);
      _availableSlots = [];
    } finally {
      _isLoadingSlots = false;
      notifyListeners();
    }
  }

  void clearAvailableSlots() {
    _availableSlots = [];
    _isLoadingSlots = false;
    notifyListeners();
  }

  // ------------------------------------------------------------
  // CREATE APPOINTMENT
  // ------------------------------------------------------------

  Future<String?> createAppointment({
    required String branchId,
    required String patientId,
    required String doctorId,
    required String treatmentId,
    required DateTime startAt,
    String reason = '',
    String notes = '',
    AppointmentStatus initialStatus = AppointmentStatus.confirmed,
  }) async {
    final clinicId = _clinicId;

    if (clinicId == null) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return null;
    }

    if (_isSaving) return null;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final appointmentId = await _service.createAppointment(
        clinicId: clinicId,
        branchId: branchId,
        patientId: patientId,
        doctorId: doctorId,
        treatmentId: treatmentId,
        startAt: startAt,
        reason: reason,
        notes: notes,
        initialStatus: initialStatus,
      );

      _availableSlots = [];

      return appointmentId;
    } catch (error) {
      _errorMessage = _message(error);
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------
  // RESCHEDULE / POSTPONE APPOINTMENT
  // ------------------------------------------------------------

  Future<bool> rescheduleAppointment({
    required String appointmentId,
    required DateTime newStartAt,
    String? postponedReason,
    AppointmentStatus newStatus = AppointmentStatus.confirmed,
  }) async {
    final clinicId = _clinicId;

    if (clinicId == null) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return false;
    }

    if (_isSaving) return false;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service.rescheduleAppointment(
        clinicId: clinicId,
        appointmentId: appointmentId,
        newStartAt: newStartAt,
        postponedReason: postponedReason,
        newStatus: newStatus,
      );
      return true;
    } catch (error) {
      _errorMessage = _message(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------
  // UPDATE STATUS
  // ------------------------------------------------------------

  Future<bool> updateAppointmentStatus({
    required String appointmentId,
    required AppointmentStatus status,
    String postponedReason = '',
  }) async {
    final clinicId = _clinicId;

    if (clinicId == null) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return false;
    }

    try {
      _errorMessage = null;

      await _service.updateAppointmentStatus(
        clinicId: clinicId,
        appointmentId: appointmentId,
        status: status,
        postponedReason: postponedReason,
      );

      return true;
    } catch (error) {
      _errorMessage = _message(error);
      notifyListeners();
      return false;
    }
  }

  // ------------------------------------------------------------
  // HELPERS
  // ------------------------------------------------------------

  AppointmentModel? getAppointment(String id) {
    for (final appointment in _appointments) {
      if (appointment.id == id) return appointment;
    }

    return null;
  }

  List<AppointmentModel> appointmentsForDoctor(String doctorId) {
    return _appointments
        .where((item) => item.doctorId == doctorId)
        .toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
  }

  List<AppointmentModel> appointmentsForPatient(String patientId) {
    return _appointments
        .where((item) => item.patientId == patientId)
        .toList()
      ..sort((a, b) => b.startAt.compareTo(a.startAt));
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _message(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void clear() {
    _subscription?.cancel();
    _subscription = null;

    _appointments = [];
    _patientResults = [];
    _availableSlots = [];

    _isLoading = false;
    _isSearchingPatients = false;
    _isCreatingPatient = false;
    _isLoadingSlots = false;
    _isSaving = false;

    _errorMessage = null;
    _clinicId = null;
    _branchId = null;
    _streamDate = null;

    _selectedDate = DateTime.now();

    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
