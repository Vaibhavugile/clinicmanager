
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/models/invoice_model.dart';
import '../core/services/billing_service.dart';

class BillingProvider extends ChangeNotifier {
  final BillingService _service;

  BillingProvider({BillingService? service})
      : _service = service ?? BillingService();

  // ------------------------------------------------------------
  // STATE
  // ------------------------------------------------------------

  List<InvoiceModel> _invoices = [];

  StreamSubscription<List<InvoiceModel>>? _subscription;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isInitialized = false;

  String? _errorMessage;

  String? _clinicId;
  String? _branchId;

  InvoiceType? _selectedType;
  InvoiceStatus? _selectedStatus;

  String _searchQuery = '';

  // ------------------------------------------------------------
  // GETTERS
  // ------------------------------------------------------------

  List<InvoiceModel> get invoices => _invoices;

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  bool get isInitialized => _isInitialized;

  String? get errorMessage => _errorMessage;

  String? get clinicId => _clinicId;

  String? get branchId => _branchId;

  InvoiceType? get selectedType => _selectedType;

  InvoiceStatus? get selectedStatus => _selectedStatus;

  String get searchQuery => _searchQuery;

  int get totalInvoices => _invoices.length;

  int get paidInvoices =>
      _invoices.where((invoice) =>
          invoice.calculatedStatus == InvoiceStatus.paid).length;

  int get unpaidInvoices =>
      _invoices.where((invoice) =>
          invoice.calculatedStatus == InvoiceStatus.unpaid).length;

  int get partiallyPaidInvoices =>
      _invoices.where((invoice) =>
          invoice.calculatedStatus == InvoiceStatus.partiallyPaid).length;

  int get cancelledInvoices =>
      _invoices.where((invoice) =>
          invoice.status == InvoiceStatus.cancelled).length;

  double get totalBilled => _invoices
      .where((invoice) => invoice.status != InvoiceStatus.cancelled)
      .fold(0, (sum, invoice) => sum + invoice.grossTotal);

  double get totalCollected => _invoices
      .where((invoice) => invoice.status != InvoiceStatus.cancelled)
      .fold(0, (sum, invoice) => sum + invoice.totalPaid);

  double get totalOutstanding => _invoices
      .where((invoice) => invoice.status != InvoiceStatus.cancelled)
      .fold(0, (sum, invoice) => sum + invoice.balanceDue);

  double get todayCollection {
    final now = DateTime.now();

    return _invoices.fold(0, (sum, invoice) {
      if (invoice.status == InvoiceStatus.cancelled) return sum;

      final todayPayments = invoice.payments.where((payment) {
        final date = payment.paymentDate;

        return payment.status == PaymentStatus.completed &&
            date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      });

      return sum +
          todayPayments.fold<double>(
            0,
            (paymentSum, payment) => paymentSum + payment.amount,
          );
    });
  }

  List<InvoiceModel> get filteredInvoices {
    return _invoices.where((invoice) {
      if (_selectedType != null && invoice.type != _selectedType) {
        return false;
      }

      if (_selectedStatus != null &&
          invoice.calculatedStatus != _selectedStatus) {
        return false;
      }

      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();

        final matches = invoice.invoiceNumber
                .toLowerCase()
                .contains(query) ||
            invoice.patientName.toLowerCase().contains(query) ||
            invoice.patientPhone.toLowerCase().contains(query) ||
            invoice.doctorName?.toLowerCase().contains(query) == true;

        if (!matches) return false;
      }

      return true;
    }).toList();
  }

  List<InvoiceModel> get appointmentInvoices => _invoices
      .where((invoice) => invoice.type == InvoiceType.appointment)
      .toList();

  List<InvoiceModel> get individualInvoices => _invoices
      .where((invoice) => invoice.type == InvoiceType.individual)
      .toList();

  List<InvoiceModel> get salesInvoices => _invoices
      .where((invoice) => invoice.type == InvoiceType.sales)
      .toList();

  List<InvoiceModel> get overdueInvoices => _invoices
      .where((invoice) =>
          invoice.status != InvoiceStatus.cancelled &&
          invoice.isOverdue)
      .toList();

  // ------------------------------------------------------------
  // LIVE LOOKUPS FOR APPOINTMENTS / PATIENTS / TREATMENTS
  // ------------------------------------------------------------

  /// Returns the appointment invoice from the live invoice stream.
  /// Because invoices are streamed from Firestore, edits and payments
  /// automatically update every screen listening to this provider.
  InvoiceModel? invoiceForAppointment(String appointmentId) {
    for (final invoice in _invoices) {
      if (invoice.appointmentId == appointmentId &&
          invoice.status != InvoiceStatus.cancelled) {
        return invoice;
      }
    }
    return null;
  }

  List<InvoiceModel> invoicesForPatient(String patientId) {
    return _invoices
        .where((invoice) =>
            invoice.patientId == patientId &&
            invoice.status != InvoiceStatus.cancelled)
        .toList()
      ..sort((a, b) => b.invoiceDate.compareTo(a.invoiceDate));
  }

  double billedForPatient(String patientId) {
    return invoicesForPatient(patientId)
        .fold(0, (sum, invoice) => sum + invoice.grossTotal);
  }

  double collectedForPatient(String patientId) {
    return invoicesForPatient(patientId)
        .fold(0, (sum, invoice) => sum + invoice.totalPaid);
  }

  double outstandingForPatient(String patientId) {
    return invoicesForPatient(patientId)
        .fold(0, (sum, invoice) => sum + invoice.balanceDue);
  }

  /// Returns billed value for invoice items explicitly linked to a
  /// treatment using referenceId. It deliberately does not guess from
  /// treatment names, preventing unrelated services from being counted.
  double billedForTreatment(String treatmentId) {
    return _invoices
        .where((invoice) => invoice.status != InvoiceStatus.cancelled)
        .expand((invoice) => invoice.items)
        .where((item) =>
            item.referenceId == treatmentId &&
            item.itemType.toLowerCase() == 'treatment')
        .fold(0, (sum, item) => sum + item.total);
  }

  // ------------------------------------------------------------
  // INITIALIZE / STREAM
  // ------------------------------------------------------------

  Future<void> initialize({
    required String clinicId,
    String? branchId,
    InvoiceType? type,
    InvoiceStatus? status,
  }) async {
    final sameConfiguration = _clinicId == clinicId &&
        _branchId == branchId &&
        _selectedType == type &&
        _selectedStatus == status &&
        _subscription != null;

    if (sameConfiguration) return;

    await _subscription?.cancel();

    _clinicId = clinicId;
    _branchId = branchId;
    _selectedType = type;
    _selectedStatus = status;

    _isLoading = true;
    _isInitialized = false;
    _errorMessage = null;

    notifyListeners();

    try {
      _subscription = _service
          .watchInvoices(
            clinicId: clinicId,
            branchId: branchId,
            type: type,
            status: status,
          )
          .listen(
        (data) {
          _invoices = data;
          _isLoading = false;
          _isInitialized = true;
          _errorMessage = null;
          notifyListeners();
        },
        onError: (error) {
          _isLoading = false;
          _isInitialized = false;
          _errorMessage = _readableError(error);
          notifyListeners();
        },
      );
    } catch (error) {
      _isLoading = false;
      _isInitialized = false;
      _errorMessage = _readableError(error);
      notifyListeners();
    }
  }

  // ------------------------------------------------------------
  // REFRESH / FILTERS
  // ------------------------------------------------------------

  Future<void> refresh() async {
    final clinic = _clinicId;

    if (clinic == null) return;

    await initialize(
      clinicId: clinic,
      branchId: _branchId,
      type: _selectedType,
      status: _selectedStatus,
    );

    notifyListeners();
  }

  Future<void> setBranch(String? branchId) async {
    if (_clinicId == null) return;

    await initialize(
      clinicId: _clinicId!,
      branchId: branchId,
      type: _selectedType,
      status: _selectedStatus,
    );
  }

  Future<void> setTypeFilter(InvoiceType? type) async {
    if (_clinicId == null) return;

    await initialize(
      clinicId: _clinicId!,
      branchId: _branchId,
      type: type,
      status: _selectedStatus,
    );
  }

  Future<void> setStatusFilter(InvoiceStatus? status) async {
    if (_clinicId == null) return;

    await initialize(
      clinicId: _clinicId!,
      branchId: _branchId,
      type: _selectedType,
      status: status,
    );
  }

  void search(String value) {
    _searchQuery = value.trim();
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedType = null;
    _selectedStatus = null;

    final clinic = _clinicId;

    if (clinic != null) {
      initialize(
        clinicId: clinic,
        branchId: _branchId,
      );
    } else {
      notifyListeners();
    }
  }

  // ------------------------------------------------------------
  // CREATE INVOICE
  // ------------------------------------------------------------

  Future<String?> createInvoice(InvoiceModel invoice) async {
    return _performSave(() async {
      final id = await _service.createInvoice(invoice);
      return id;
    });
  }

  Future<String?> createAppointmentInvoice(
    InvoiceModel invoice,
  ) async {
    return _performSave(() async {
      final id = await _service.createAppointmentInvoice(invoice);
      return id;
    });
  }

  // ------------------------------------------------------------
  // UPDATE EXISTING APPOINTMENT INVOICE
  // ------------------------------------------------------------

  /// Saves edited treatment items and charges for an existing appointment
  /// invoice. BillingService updates the linked appointment in the same
  /// Firestore transaction, so appointment and invoice totals stay aligned.
  Future<bool> updateAppointmentInvoice({
    required String invoiceId,
    required InvoiceModel updatedInvoice,
  }) async {
    final clinic = _clinicId;

    if (clinic == null) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return false;
    }

    if (updatedInvoice.id != invoiceId) {
      _errorMessage = 'Invoice details do not match the selected invoice.';
      notifyListeners();
      return false;
    }

    final success = await _performSave(() async {
      await _service.updateAppointmentInvoice(
        clinicId: clinic,
        invoiceId: invoiceId,
        updatedInvoice: updatedInvoice,
      );
      return true;
    });

    return success == true;
  }

  // ------------------------------------------------------------
  // GET INVOICE DETAILS
  // ------------------------------------------------------------

  Future<InvoiceModel?> getInvoice(String invoiceId) async {
    final clinic = _clinicId;

    if (clinic == null) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return null;
    }

    try {
      _errorMessage = null;

      return await _service.getInvoice(
        clinicId: clinic,
        invoiceId: invoiceId,
      );
    } catch (error) {
      _errorMessage = _readableError(error);
      notifyListeners();
      return null;
    }
  }

  // ------------------------------------------------------------
  // RECORD PAYMENT
  // ------------------------------------------------------------

  Future<bool> recordPayment({
    required String invoiceId,
    required double amount,
    required PaymentMethod method,
    String? transactionReference,
    String? notes,
    DateTime? paymentDate,
  }) async {
    final clinic = _clinicId;

    if (clinic == null) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return false;
    }

    final success = await _performSave(() async {
      await _service.recordPayment(
        clinicId: clinic,
        invoiceId: invoiceId,
        amount: amount,
        method: method,
        transactionReference: transactionReference,
        notes: notes,
        paymentDate: paymentDate,
      );

      return true;
    });

    return success == true;
  }

  // ------------------------------------------------------------
  // CANCEL INVOICE
  // ------------------------------------------------------------

  Future<bool> cancelInvoice({
    required String invoiceId,
    String? reason,
  }) async {
    final clinic = _clinicId;

    if (clinic == null) {
      _errorMessage = 'No clinic selected.';
      notifyListeners();
      return false;
    }

    final success = await _performSave(() async {
      await _service.cancelInvoice(
        clinicId: clinic,
        invoiceId: invoiceId,
        reason: reason,
      );

      return true;
    });

    return success == true;
  }

  // ------------------------------------------------------------
  // INTERNAL SAVE HANDLER
  // ------------------------------------------------------------

  Future<T?> _performSave<T>(
    Future<T> Function() action,
  ) async {
    if (_isSaving) {
      _errorMessage = 'Another billing operation is in progress.';
      notifyListeners();
      return null;
    }

    _isSaving = true;
    _errorMessage = null;

    notifyListeners();

    try {
      return await action();
    } catch (error) {
      _errorMessage = _readableError(error);
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  String _readableError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  // ------------------------------------------------------------
  // ERROR / CLEANUP
  // ------------------------------------------------------------

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> clear() async {
    await _subscription?.cancel();

    _subscription = null;
    _invoices = [];

    _clinicId = null;
    _branchId = null;

    _selectedType = null;
    _selectedStatus = null;

    _searchQuery = '';

    _isLoading = false;
    _isSaving = false;
    _isInitialized = false;

    _errorMessage = null;

    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
