
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';

import '../../core/models/invoice_model.dart';
import '../../core/models/appointment_model.dart';
import '../../core/models/patient_model.dart';
import '../../core/models/treatment_model.dart';

import '../../providers/billing_provider.dart';
import '../../providers/clinic_provider.dart';
import '../../providers/patient_provider.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/treatment_provider.dart';

class CreateInvoiceScreen extends StatefulWidget {
  final InvoiceType initialType;
  final AppointmentModel? initialAppointment;

  const CreateInvoiceScreen({
    super.key,
    this.initialType = InvoiceType.individual,
    this.initialAppointment,
  });

  @override
  State<CreateInvoiceScreen> createState() =>
      _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends State<CreateInvoiceScreen> {
  final _formKey = GlobalKey<FormState>();

  final _descriptionController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _priceController = TextEditingController();

  final _discountController = TextEditingController(text: '0');
  final _gstController = TextEditingController(text: '0');

  final _paymentController = TextEditingController();
  final _referenceController = TextEditingController();

  final _notesController = TextEditingController();
  final _termsController = TextEditingController();

  final _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  InvoiceType _invoiceType = InvoiceType.individual;
  PaymentMethod _paymentMethod = PaymentMethod.cash;

  PatientModel? _selectedPatient;
  AppointmentModel? _selectedAppointment;

  final List<_InvoiceDraftItem> _items = [];

  DateTime _invoiceDate = DateTime.now();
  DateTime? _dueDate;

  bool _collectPayment = false;
  bool _isSaving = false;
  bool _providersInitialized = false;

  String? _pageError;

  @override
  void initState() {
    super.initState();

    _invoiceType = widget.initialAppointment != null
        ? InvoiceType.appointment
        : widget.initialType;

    // When opened from an appointment, prepare its treatment line
    // immediately instead of asking the user to select it again.
    final appointment = widget.initialAppointment;
    if (appointment != null) {
      _selectedAppointment = appointment;
      _items.add(
        _InvoiceDraftItem(
          description: appointment.treatmentName,
          referenceId: appointment.treatmentId,
          itemType: 'treatment',
          quantity: 1,
          unitPrice: appointment.price,
        ),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_providersInitialized) return;
    _providersInitialized = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final clinic = context.read<ClinicProvider>();
      final clinicId = clinic.clinicId;

      if (clinicId == null || clinicId.isEmpty) return;

      context.read<PatientProvider>().initialize(clinicId);
      context.read<TreatmentProvider>().initialize(clinicId);

      context.read<AppointmentProvider>().initialize(
            clinicId: clinicId,
            branchId: clinic.branchId,
          );

      // Payment operations use the clinic context stored in
      // BillingProvider. Initialize it before creating an invoice
      // so an immediate payment can be recorded against that invoice.
      context.read<BillingProvider>().initialize(
            clinicId: clinicId,
            branchId: clinic.branchId,
          );

      // Load the patient linked to the appointment after the providers
      // have been initialized. The appointment itself is already selected.
      final initialAppointment = widget.initialAppointment;
      if (initialAppointment != null) {
        _loadAppointmentPatient(initialAppointment);
      }
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _discountController.dispose();
    _gstController.dispose();
    _paymentController.dispose();
    _referenceController.dispose();
    _notesController.dispose();
    _termsController.dispose();
    super.dispose();
  }

  // ============================================================
  // CALCULATIONS
  // ============================================================

  double get _subtotal {
    return _items.fold<double>(
      0,
      (sum, item) => sum + item.total,
    );
  }

  double get _discount =>
      double.tryParse(_discountController.text.trim()) ?? 0;

  double get _gstPercentage =>
      double.tryParse(_gstController.text.trim()) ?? 0;

  double get _taxableAmount =>
      (_subtotal - _discount).clamp(0.0, double.infinity);

  double get _taxAmount =>
      _taxableAmount * _gstPercentage / 100;

  double get _grandTotal =>
      _taxableAmount + _taxAmount;

  double get _paymentAmount =>
      double.tryParse(_paymentController.text.trim()) ?? 0;

  double get _balanceDue =>
      (_grandTotal - _paymentAmount).clamp(
        0.0,
        double.infinity,
      );

  InvoiceStatus get _paymentStatus {
    if (_paymentAmount <= 0) {
      return InvoiceStatus.unpaid;
    }

    if (_paymentAmount >= _grandTotal) {
      return InvoiceStatus.paid;
    }

    return InvoiceStatus.partiallyPaid;
  }

  // ============================================================
  // PROVIDER DATA
  // ============================================================

  List<AppointmentModel> get _completedAppointments {
    final appointments =
        context.read<AppointmentProvider>().appointments;

    final completedById = <String, AppointmentModel>{};

    for (final appointment in appointments) {
      if (appointment.status == AppointmentStatus.completed &&
          appointment.id.isNotEmpty) {
        completedById[appointment.id] = appointment;
      }
    }

    // The screen can be opened directly from appointment details. Include
    // that appointment even if the provider has not loaded it yet.
    final initialAppointment = widget.initialAppointment;
    if (initialAppointment != null && initialAppointment.id.isNotEmpty) {
      completedById[initialAppointment.id] = initialAppointment;
    }

    final completed = completedById.values.toList();
    completed.sort((a, b) => b.startAt.compareTo(a.startAt));
    return completed;
  }

  // ============================================================
  // INVOICE TYPE
  // ============================================================

  String _typeLabel(InvoiceType type) {
    switch (type) {
      case InvoiceType.appointment:
        return 'Appointment';
      case InvoiceType.individual:
        return 'Individual';
      case InvoiceType.sales:
        return 'Sales';
    }
  }

  void _changeType(InvoiceType type) {
    if (_isSaving || widget.initialAppointment != null) return;

    setState(() {
      _invoiceType = type;

      _selectedAppointment = null;
      _selectedPatient = null;

      _items.clear();

      _collectPayment = false;
      _paymentController.clear();

      _descriptionController.clear();
      _quantityController.text = '1';
      _priceController.clear();
    });
  }

  // ============================================================
  // APPOINTMENT SELECTION
  // ============================================================

  void _selectAppointment(AppointmentModel? appointment) {
    if (appointment == null) return;

    setState(() {
      _selectedAppointment = appointment;
      _selectedPatient = null;

      _items.clear();

      _items.add(
        _InvoiceDraftItem(
          description: appointment.treatmentName,
          referenceId: appointment.treatmentId,
          itemType: 'treatment',
          quantity: 1,
          unitPrice: appointment.price,
        ),
      );

      _paymentController.clear();
    });

    _loadAppointmentPatient(appointment);
  }

  Future<void> _loadAppointmentPatient(
    AppointmentModel appointment,
  ) async {
    try {
      final patient = await context
          .read<PatientProvider>()
          .getPatient(appointment.patientId);

      if (!mounted) return;

      if (patient == null) {
        _showMessage(
          'Appointment patient could not be loaded.',
        );
        return;
      }

      setState(() {
        _selectedPatient = patient;
      });
    } catch (_) {
      if (!mounted) return;

      _showMessage('Unable to load appointment patient.');
    }
  }

  // ============================================================
  // PATIENT SELECTION
  // ============================================================

  Widget _buildPatientSelector() {
    return Consumer<PatientProvider>(
      builder: (context, provider, _) {
        // Deduplicate by document ID. Patient objects may be recreated by
        // Firestore streams, so DropdownButton must use stable IDs as values.
        final patientsById = <String, PatientModel>{
          for (final patient in provider.patients) patient.id: patient,
        };
        final selectedPatient = _selectedPatient;
        if (selectedPatient != null) {
          patientsById.putIfAbsent(selectedPatient.id, () => selectedPatient);
        }
        final patients = patientsById.values.toList();

        return _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeading(
                'Patient details',
                'Select the patient for this invoice',
              ),
              const SizedBox(height: 15),
              DropdownButtonFormField<String>(
                value: patients.any((patient) => patient.id == _selectedPatient?.id)
                    ? _selectedPatient?.id
                    : null,
                isExpanded: true,
                decoration: _inputDecoration(
                  hint: 'Select patient',
                  prefix: Icons.person_outline_rounded,
                ),
                items: patients.map((patient) {
                  return DropdownMenuItem<String>(
                    value: patient.id,
                    child: Text(
                      '${patient.name} • ${patient.phone}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: _invoiceType == InvoiceType.appointment
                    ? null
                    : (patientId) {
                        setState(() {
                          _selectedPatient = patientId == null
                              ? null
                              : patientsById[patientId];
                        });
                      },
                validator: (_) {
                  if (_selectedPatient == null) {
                    return 'Please select a patient';
                  }
                  return null;
                },
              ),
              if (provider.isLoading && patients.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: LinearProgressIndicator(),
                ),
              if (patients.isEmpty && !provider.isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'No patients found. Add a patient before creating an invoice.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF8490A3),
                    ),
                  ),
                ),
              if (_selectedPatient != null) ...[
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.phone_outlined,
                        size: 17,
                        color: Color(0xFF788397),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _selectedPatient!.phone,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_invoiceType ==
                          InvoiceType.appointment)
                        const Text(
                          'Appointment patient',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF3867D6),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // ADD INVOICE ITEM
  // ============================================================

  Future<void> _selectCatalogTreatment() async {
    final treatmentProvider = context.read<TreatmentProvider>();
    final treatments = treatmentProvider.activeTreatments;
    if (treatments.isEmpty) {
      _showMessage('No active treatments found. Add a treatment in the Treatments section, or use the manual item fields.');
      return;
    }

    final selected = await showModalBottomSheet<TreatmentModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .72,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Row(
                  children: [
                    Expanded(child: Text('Select from treatment catalogue', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900))),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: treatments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final treatment = treatments[index];
                    final doctorId = _selectedAppointment?.doctorId ?? '';
                    final price = doctorId.isEmpty ? treatment.basePrice : treatment.priceForDoctor(doctorId);
                    return ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFE8ECF3))),
                      title: Text(treatment.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${treatment.category.isEmpty ? 'Treatment' : treatment.category} • ${treatment.durationMinutes} min'),
                      trailing: Text(_currency.format(price), style: const TextStyle(fontWeight: FontWeight.w900)),
                      onTap: () => Navigator.pop(sheetContext, treatment),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected == null || !mounted) return;
    final doctorId = _selectedAppointment?.doctorId ?? '';
    final price = doctorId.isEmpty ? selected.basePrice : selected.priceForDoctor(doctorId);
    setState(() {
      _items.add(_InvoiceDraftItem(
        description: selected.name,
        referenceId: selected.id,
        itemType: 'treatment',
        quantity: 1,
        unitPrice: price,
      ));
    });
  }

  void _addItem() {
    final description =
        _descriptionController.text.trim();

    final quantity =
        int.tryParse(_quantityController.text.trim()) ?? 0;

    final price =
        double.tryParse(_priceController.text.trim()) ?? -1;

    if (description.isEmpty) {
      _showMessage('Enter an item description.');
      return;
    }

    if (quantity <= 0) {
      _showMessage('Enter a valid quantity.');
      return;
    }

    if (price < 0) {
      _showMessage('Enter a valid price.');
      return;
    }

    setState(() {
      _items.add(
        _InvoiceDraftItem(
          description: description,
          referenceId: null,
          itemType: _invoiceType == InvoiceType.sales
              ? 'product'
              : 'service',
          quantity: quantity,
          unitPrice: price,
        ),
      );

      _descriptionController.clear();
      _quantityController.text = '1';
      _priceController.clear();
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
    });
  }

  // ============================================================
  // PAYMENT
  // ============================================================

  void _togglePayment(bool value) {
    setState(() {
      _collectPayment = value;

      if (value) {
        _paymentController.text =
            _grandTotal.toStringAsFixed(2);
      } else {
        _paymentController.clear();
      }
    });
  }

  void _setPaymentAmount(double amount) {
    setState(() {
      _paymentController.text =
          amount.toStringAsFixed(2);
    });
  }

  String _paymentMethodLabel(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.upi:
        return 'UPI';
      case PaymentMethod.card:
        return 'Card';
      case PaymentMethod.bankTransfer:
        return 'Bank transfer';
      case PaymentMethod.cheque:
        return 'Cheque';
      case PaymentMethod.other:
        return 'Other';
    }
  }

  IconData _paymentMethodIcon(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash:
        return Icons.payments_outlined;
      case PaymentMethod.upi:
        return Icons.qr_code_2_rounded;
      case PaymentMethod.card:
        return Icons.credit_card_rounded;
      case PaymentMethod.bankTransfer:
        return Icons.account_balance_outlined;
      case PaymentMethod.cheque:
        return Icons.receipt_long_outlined;
      case PaymentMethod.other:
        return Icons.more_horiz_rounded;
    }
  }

  // ============================================================
  // DATES
  // ============================================================

  Future<void> _pickInvoiceDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _invoiceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (selected == null || !mounted) return;

    setState(() {
      _invoiceDate = DateTime(
        selected.year,
        selected.month,
        selected.day,
      );
    });
  }

  Future<void> _pickDueDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );

    if (selected == null || !mounted) return;

    setState(() {
      _dueDate = DateTime(
        selected.year,
        selected.month,
        selected.day,
      );
    });
  }

  // ============================================================
  // CREATE INVOICE AND RECORD PAYMENT
  // ============================================================

  Future<void> _saveInvoice() async {
    if (_isSaving) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final clinic = context.read<ClinicProvider>();

    final clinicId = clinic.clinicId;
    final branchId = clinic.branchId;

    if (clinicId == null ||
        clinicId.isEmpty ||
        branchId == null ||
        branchId.isEmpty) {
      _showMessage('Please select a clinic and branch.');
      return;
    }

    if (_selectedPatient == null) {
      _showMessage('Please select a patient.');
      return;
    }

    if (_items.isEmpty) {
      _showMessage('Add at least one invoice item.');
      return;
    }

    if (_discount < 0 || _discount > _subtotal) {
      _showMessage('Please enter a valid discount.');
      return;
    }

    if (_gstPercentage < 0 || _gstPercentage > 100) {
      _showMessage('Please enter a valid GST percentage.');
      return;
    }

    if (_grandTotal <= 0) {
      _showMessage('Invoice total must be greater than zero.');
      return;
    }

    if (_invoiceType == InvoiceType.appointment &&
        _selectedAppointment == null) {
      _showMessage('Select a completed appointment.');
      return;
    }

    if (_collectPayment) {
      if (_paymentAmount <= 0) {
        _showMessage('Enter a valid payment amount.');
        return;
      }

      if (_paymentAmount > _grandTotal) {
        _showMessage(
          'Payment cannot exceed the invoice total.',
        );
        return;
      }
    }

    final patient = _selectedPatient!;

    final invoiceItems = _items.map((item) {
      return InvoiceItem(
        id: '',
        description: item.description,
        referenceId: item.referenceId,
        itemType: item.itemType,
        quantity: item.quantity.toDouble(),
        unitPrice: item.unitPrice,
        discount: 0,
        taxPercentage: 0,
      );
    }).toList();

    final invoice = InvoiceModel(
      id: '',
      invoiceNumber: '',
      clinicId: clinicId,
      branchId: branchId,
      type: _invoiceType,
      patientId: patient.id,
      patientName: patient.name,
      patientPhone: patient.phone,
      appointmentId: _selectedAppointment?.id,
      doctorId: _selectedAppointment?.doctorId,
      doctorName: _selectedAppointment?.doctorName,
      items: invoiceItems,
      payments: [],
      discountAmount: _discount,
      taxAmount: _taxAmount,
      roundOff: 0,
      status: InvoiceStatus.unpaid,
      notes: _notesController.text.trim(),
      terms: _termsController.text.trim(),
      invoiceDate: _invoiceDate,
      dueDate: _dueDate,
      createdBy: null,
    );

    setState(() {
      _isSaving = true;
      _pageError = null;
    });

    final billing = context.read<BillingProvider>();

    try {
      // --------------------------------------------------------
      // STEP 1: CREATE INVOICE
      // --------------------------------------------------------

      final String? invoiceId;

      if (_invoiceType == InvoiceType.appointment) {
        invoiceId = await billing.createAppointmentInvoice(
          invoice,
        );
      } else {
        invoiceId = await billing.createInvoice(invoice);
      }

      if (!mounted) return;

      if (invoiceId == null || invoiceId.isEmpty) {
        setState(() {
          _isSaving = false;
          _pageError = billing.errorMessage ??
              'Unable to create invoice.';
        });
        return;
      }

      // --------------------------------------------------------
      // STEP 2: RECORD PAYMENT AGAINST EXACT INVOICE ID
      // --------------------------------------------------------

      if (_collectPayment && _paymentAmount > 0) {
        final paymentSuccess = await billing.recordPayment(
          invoiceId: invoiceId,
          amount: _paymentAmount,
          method: _paymentMethod,
          transactionReference:
              _referenceController.text.trim().isEmpty
                  ? null
                  : _referenceController.text.trim(),
          paymentDate: DateTime.now(),
        );

        if (!mounted) return;

        if (!paymentSuccess) {
          setState(() {
            _isSaving = false;
            _pageError =
                'Invoice created successfully, but payment '
                'recording failed. Open the invoice to collect payment.';
          });

          _showMessage(
            'Invoice saved. Open the invoice to collect payment.',
          );

          // The invoice was committed successfully. Take the user
          // directly to its details screen, where payment can be
          // collected without recreating the invoice.
          await billing.refresh();
          if (!mounted) return;
          Navigator.pushNamed(
            context,
            AppRoutes.invoices,
            arguments: invoiceId,
          );
          return;
        }
      }

      // --------------------------------------------------------
      // STEP 3: FINISH
      // --------------------------------------------------------

      await billing.refresh();

      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _collectPayment
                ? 'Invoice and payment saved successfully.'
                : 'Invoice created successfully.',
          ),
          backgroundColor: const Color(0xFF16845B),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
        _pageError = error.toString();
      });
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // MAIN BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: _isSaving
              ? null
              : () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text(
          'Create Invoice',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInvoiceTypeSelector(),
                      const SizedBox(height: 18),

                      if (_invoiceType ==
                          InvoiceType.appointment) ...[
                        _buildAppointmentSelector(),
                        const SizedBox(height: 18),
                      ],

                      _buildPatientSelector(),
                      const SizedBox(height: 18),

                      _buildItemsSection(),
                      const SizedBox(height: 18),

                      _buildDiscountAndTax(),
                      const SizedBox(height: 18),

                      _buildInvoiceSummary(),
                      const SizedBox(height: 18),

                      _buildPaymentSection(),
                      const SizedBox(height: 18),

                      _buildAdditionalDetails(),

                      if (_pageError != null) ...[
                        const SizedBox(height: 16),
                        _buildErrorMessage(_pageError!),
                      ],

                      const SizedBox(height: 25),
                    ],
                  ),
                ),
              ),
              _buildBottomBar(),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // INVOICE TYPE SELECTOR
  // ============================================================

  Widget _buildInvoiceTypeSelector() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            'Invoice type',
            'Choose what you are billing for',
          ),
          const SizedBox(height: 14),
          Row(
            children: InvoiceType.values.map((type) {
              final selected = _invoiceType == type;

              return Expanded(
                child: GestureDetector(
                  onTap: () => _changeType(type),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(right: 7),
                    padding: const EdgeInsets.symmetric(
                      vertical: 13,
                      horizontal: 5,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFEAF1FF)
                          : const Color(0xFFF7F8FA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF3867D6)
                            : const Color(0xFFE8ECF2),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          type == InvoiceType.appointment
                              ? Icons.calendar_month_outlined
                              : type == InvoiceType.individual
                                  ? Icons.person_outline_rounded
                                  : Icons.shopping_bag_outlined,
                          color: selected
                              ? const Color(0xFF3867D6)
                              : const Color(0xFF788397),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          _typeLabel(type),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? const Color(0xFF3867D6)
                                : const Color(0xFF788397),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // APPOINTMENT SELECTOR
  // ============================================================

  Widget _buildAppointmentSelector() {
    return Consumer<AppointmentProvider>(
      builder: (context, provider, _) {
        final appointments = _completedAppointments;

        return _sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeading(
                'Completed appointment',
                'Select the appointment to generate its bill',
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: appointments.any(
                  (appointment) =>
                      appointment.id == _selectedAppointment?.id,
                )
                    ? _selectedAppointment!.id
                    : null,
                isExpanded: true,
                decoration: _inputDecoration(
                  hint: 'Select completed appointment',
                  prefix: Icons.event_available_outlined,
                ),
                items: appointments.map((appointment) {
                  return DropdownMenuItem<String>(
                    value: appointment.id,
                    child: Text(
                      '${appointment.patientName} • ${appointment.treatmentName}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (appointmentId) {
                  if (appointmentId == null) return;
                  final selected = appointments.firstWhere(
                    (appointment) => appointment.id == appointmentId,
                  );
                  _selectAppointment(selected);
                },
              ),
              if (appointments.isEmpty && !provider.isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    'No completed appointments available for billing.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF8490A3),
                    ),
                  ),
                ),
              if (provider.isLoading && appointments.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: LinearProgressIndicator(),
                ),
              if (_selectedAppointment != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _detailRow(
                        'Doctor',
                        _selectedAppointment!.doctorName,
                      ),
                      const SizedBox(height: 7),
                      _detailRow(
                        'Treatment',
                        _selectedAppointment!.treatmentName,
                      ),
                      const SizedBox(height: 7),
                      _detailRow(
                        'Appointment date',
                        DateFormat('dd MMM yyyy, hh:mm a')
                            .format(
                              _selectedAppointment!.startAt,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // ITEMS
  // ============================================================

  Widget _buildItemsSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            'Invoice items',
            'Add treatments, services or products',
          ),
          const SizedBox(height: 14),
          _buildTextField(
            controller: _descriptionController,
            label: 'Item description',
            hint: 'e.g. Physiotherapy session',
            icon: Icons.description_outlined,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _buildTextField(
                  controller: _quantityController,
                  label: 'Quantity',
                  hint: '1',
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: _buildTextField(
                  controller: _priceController,
                  label: 'Unit price (₹)',
                  hint: '0.00',
                  keyboardType:
                      const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isSaving ? null : _selectCatalogTreatment,
              icon: const Icon(Icons.medical_services_outlined),
              label: const Text('Add from treatment catalogue'),
            ),
          ),
          const SizedBox(height: 9),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isSaving ? null : _addItem,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add item'),
            ),
          ),
          if (_items.isNotEmpty) ...[
            const SizedBox(height: 15),
            const Divider(color: Color(0xFFE9EDF3)),
            ...List.generate(
              _items.length,
              _buildItemRow,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemRow(int index) {
    final item = _items[index];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF1FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 18,
              color: Color(0xFF3867D6),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.description,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.quantity} × ${_currency.format(item.unitPrice)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF8490A3),
                  ),
                ),
              ],
            ),
          ),
          Text(
            _currency.format(item.total),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          IconButton(
            onPressed: _isSaving
                ? null
                : () => _removeItem(index),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFD9534F),
              size: 19,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DISCOUNT AND GST
  // ============================================================

  Widget _buildDiscountAndTax() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            'Discount & GST',
            'Apply invoice-level discount and tax',
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _discountController,
                  label: 'Discount (₹)',
                  hint: '0',
                  keyboardType:
                      const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _gstController,
                  label: 'GST (%)',
                  hint: '0',
                  keyboardType:
                      const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INVOICE SUMMARY
  // ============================================================

  Widget _buildInvoiceSummary() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            'Invoice summary',
            'Review the amount before saving',
          ),
          const SizedBox(height: 16),
          _amountRow('Subtotal', _subtotal),
          const SizedBox(height: 10),
          _amountRow('Discount', -_discount),
          const SizedBox(height: 10),
          _amountRow('Taxable amount', _taxableAmount),
          const SizedBox(height: 10),
          _amountRow(
            'GST (${_gstPercentage.toStringAsFixed(2)}%)',
            _taxAmount,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 13),
            child: Divider(color: Color(0xFFE9EDF3)),
          ),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Grand total',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                _currency.format(_grandTotal),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF3867D6),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PAYMENT COLLECTION
  // ============================================================

  Widget _buildPaymentSection() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            'Payment collection',
            'Record payment received from the patient',
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F7FB),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Collect payment now',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Turn off to create an unpaid invoice.',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF8490A3),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _collectPayment,
                  onChanged: _isSaving ? null : _togglePayment,
                  activeTrackColor: const Color(0xFF3867D6),
                ),
              ],
            ),
          ),
          if (_collectPayment) ...[
            const SizedBox(height: 17),
            _buildTextField(
              controller: _paymentController,
              label: 'Amount received (₹)',
              hint: 'Enter amount',
              keyboardType:
                  const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'^\d*\.?\d{0,2}'),
                ),
              ],
              onChanged: (_) => setState(() {}),
              validator: (value) {
                final amount = double.tryParse(value ?? '');

                if (amount == null || amount <= 0) {
                  return 'Enter a valid payment amount';
                }

                if (amount > _grandTotal) {
                  return 'Amount exceeds invoice total';
                }

                return null;
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        _setPaymentAmount(_grandTotal),
                    child: const Text('Full payment'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        _setPaymentAmount(_grandTotal / 2),
                    child: const Text('50% payment'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Payment method',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: PaymentMethod.values.map((method) {
                final selected = _paymentMethod == method;

                return ChoiceChip(
                  selected: selected,
                  onSelected: _isSaving
                      ? null
                      : (_) {
                          setState(() {
                            _paymentMethod = method;
                          });
                        },
                  avatar: Icon(
                    _paymentMethodIcon(method),
                    size: 16,
                    color: selected
                        ? const Color(0xFF3867D6)
                        : const Color(0xFF788397),
                  ),
                  label: Text(_paymentMethodLabel(method)),
                  selectedColor: const Color(0xFFEAF1FF),
                  backgroundColor: const Color(0xFFF7F8FA),
                  side: BorderSide(
                    color: selected
                        ? const Color(0xFF3867D6)
                        : const Color(0xFFE5E9F0),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? const Color(0xFF3867D6)
                        : const Color(0xFF596579),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 17),
            _buildTextField(
              controller: _referenceController,
              label: 'Transaction reference (optional)',
              hint: 'UPI transaction ID / cheque number',
              icon: Icons.tag_rounded,
            ),
            const SizedBox(height: 17),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7FB),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Column(
                children: [
                  _amountRow('Invoice amount', _grandTotal),
                  const SizedBox(height: 10),
                  _amountRow('Received now', _paymentAmount),
                  const Divider(
                    height: 23,
                    color: Color(0xFFE1E6EE),
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Remaining balance',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        _currency.format(_balanceDue),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: _balanceDue <= 0
                              ? const Color(0xFF16845B)
                              : const Color(0xFFB7791F),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _paymentStatus == InvoiceStatus.paid
                          ? 'Invoice will be marked as Paid.'
                          : 'Invoice will be marked as Partially Paid.',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF8490A3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5E8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFFB7791F),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Invoice will remain unpaid. Outstanding: '
                      '${_currency.format(_grandTotal)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94651E),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // ADDITIONAL DETAILS
  // ============================================================

  Widget _buildAdditionalDetails() {
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeading(
            'Additional details',
            'Invoice date, due date and notes',
          ),
          const SizedBox(height: 15),
          _dateTile(
            'Invoice date',
            DateFormat('dd MMM yyyy').format(_invoiceDate),
            _pickInvoiceDate,
          ),
          const SizedBox(height: 10),
          _dateTile(
            'Due date',
            _dueDate == null
                ? 'Not set'
                : DateFormat('dd MMM yyyy').format(_dueDate!),
            _pickDueDate,
          ),
          const SizedBox(height: 15),
          _buildTextField(
            controller: _notesController,
            label: 'Internal notes',
            hint: 'Add additional notes',
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            controller: _termsController,
            label: 'Terms and conditions',
            hint: 'Payment terms or other conditions',
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BOTTOM BAR
  // ============================================================

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 13, 18, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color(0xFFE9EDF3),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Grand total',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF8490A3),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _currency.format(_grandTotal),
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF202B3C),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed: _isSaving ? null : _saveInvoice,
              icon: _isSaving
                  ? const SizedBox(
                      height: 17,
                      width: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                _isSaving ? 'Saving...' : 'Create invoice',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF3867D6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SHARED UI COMPONENTS
  // ============================================================

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE9EDF3),
        ),
      ),
      child: child,
    );
  }

  Widget _sectionHeading(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Color(0xFF202B3C),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF8490A3),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    IconData? prefix,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: prefix == null ? null : Icon(prefix, size: 19),
      filled: true,
      fillColor: const Color(0xFFF7F8FA),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE5E9F0),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE5E9F0),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFF3867D6),
          width: 1.4,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    IconData? icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF596579),
          ),
        ),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          validator: validator,
          onChanged: onChanged,
          decoration: _inputDecoration(
            hint: hint,
            prefix: icon,
          ),
        ),
      ],
    );
  }

  Widget _amountRow(String label, double amount) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF788397),
            ),
          ),
        ),
        Text(
          _currency.format(amount),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _dateTile(
    String label,
    String value,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: _isSaving ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F8FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFE5E9F0),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: Color(0xFF3867D6),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF3867D6),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF8490A3),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF8490A3),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF39465A),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEEEE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Color(0xFFB42318),
          fontSize: 12,
        ),
      ),
    );
  }
}

// ============================================================
// LOCAL INVOICE DRAFT ITEM
// ============================================================

class _InvoiceDraftItem {
  final String description;
  final String? referenceId;
  final String itemType;
  final int quantity;
  final double unitPrice;

  const _InvoiceDraftItem({
    required this.description,
    required this.referenceId,
    required this.itemType,
    required this.quantity,
    required this.unitPrice,
  });

  double get total => quantity * unitPrice;
}
