
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/models/treatment_model.dart';
import '../core/services/treatment_service.dart';

class TreatmentProvider extends ChangeNotifier {
  final TreatmentService _service;

  TreatmentProvider({
    TreatmentService? service,
  }) : _service = service ?? TreatmentService();

  List<TreatmentModel> _treatments = [];

  StreamSubscription<List<TreatmentModel>>? _subscription;

  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String _clinicId = '';
  String _searchQuery = '';
  String _selectedCategory = 'All';

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String get clinicId => _clinicId;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  List<TreatmentModel> get treatments =>
      List.unmodifiable(_treatments);

  List<TreatmentModel> get activeTreatments =>
      _treatments.where((t) => t.isActive).toList();

  List<TreatmentModel> get inactiveTreatments =>
      _treatments.where((t) => !t.isActive).toList();

  int get totalTreatments => _treatments.length;

  int get activeCount =>
      _treatments.where((t) => t.isActive).length;

  int get inactiveCount =>
      _treatments.where((t) => !t.isActive).length;

  double get averagePrice {
    final active = activeTreatments;

    if (active.isEmpty) return 0;

    final total = active.fold<double>(
      0,
      (sum, treatment) => sum + treatment.basePrice,
    );

    return total / active.length;
  }

  List<String> get categories {
    final values = _treatments
        .map((t) => t.category.trim())
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList();

    values.sort();

    return ['All', ...values];
  }

  List<TreatmentModel> get filteredTreatments {
    var result = List<TreatmentModel>.from(_treatments);

    if (_selectedCategory != 'All') {
      result = result
          .where(
            (treatment) =>
                treatment.category.toLowerCase() ==
                _selectedCategory.toLowerCase(),
          )
          .toList();
    }

    if (_searchQuery.trim().isNotEmpty) {
      final query = _searchQuery.toLowerCase().trim();

      result = result.where((treatment) {
        return treatment.name.toLowerCase().contains(query) ||
            treatment.category.toLowerCase().contains(query) ||
            treatment.description.toLowerCase().contains(query);
      }).toList();
    }

    return result;
  }

  Future<void> initialize(String clinicId) async {
    if (clinicId.trim().isEmpty) {
      _errorMessage = 'Clinic ID is required.';
      notifyListeners();
      return;
    }

    if (_clinicId == clinicId && _subscription != null) {
      return;
    }

    await _subscription?.cancel();

    _clinicId = clinicId;
    _isLoading = true;
    _errorMessage = null;

    notifyListeners();

    _subscription = _service
        .watchTreatments(clinicId: clinicId)
        .listen(
      (items) {
        _treatments = items;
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

  void search(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void selectCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = 'All';
    notifyListeners();
  }

  Future<String?> createTreatment({
    required String name,
    required String category,
    required String description,
    required int durationMinutes,
    required double basePrice,
    Map<String, double> doctorPricing = const {},
    List<String> branchIds = const [],
  }) async {
    if (_clinicId.isEmpty) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return null;
    }

    _setSaving(true);

    try {
      final id = await _service.createTreatment(
        clinicId: _clinicId,
        name: name,
        category: category,
        description: description,
        durationMinutes: durationMinutes,
        basePrice: basePrice,
        doctorPricing: doctorPricing,
        branchIds: branchIds,
      );

      _errorMessage = null;
      return id;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      return null;
    } finally {
      _setSaving(false);
    }
  }

  Future<bool> updateTreatment({
    required String treatmentId,
    required String name,
    required String category,
    required String description,
    required int durationMinutes,
    required double basePrice,
    Map<String, double> doctorPricing = const {},
    List<String> branchIds = const [],
  }) async {
    if (_clinicId.isEmpty) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return false;
    }

    _setSaving(true);

    try {
      await _service.updateTreatment(
        clinicId: _clinicId,
        treatmentId: treatmentId,
        name: name,
        category: category,
        description: description,
        durationMinutes: durationMinutes,
        basePrice: basePrice,
        doctorPricing: doctorPricing,
        branchIds: branchIds,
      );

      _errorMessage = null;
      return true;
    } catch (error) {
      _errorMessage = _friendlyError(error);
      return false;
    } finally {
      _setSaving(false);
    }
  }

  Future<bool> setTreatmentStatus({
    required String treatmentId,
    required bool isActive,
  }) async {
    if (_clinicId.isEmpty) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return false;
    }

    try {
      await _service.setTreatmentStatus(
        clinicId: _clinicId,
        treatmentId: treatmentId,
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

  Future<bool> deleteTreatment(String treatmentId) async {
    return setTreatmentStatus(
      treatmentId: treatmentId,
      isActive: false,
    );
  }

  TreatmentModel? getById(String treatmentId) {
    for (final treatment in _treatments) {
      if (treatment.id == treatmentId) {
        return treatment;
      }
    }

    return null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setSaving(bool value) {
    _isSaving = value;
    notifyListeners();
  }

  String _friendlyError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
