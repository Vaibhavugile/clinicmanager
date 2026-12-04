import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/models/appointment_model.dart';
import '../../core/models/invoice_model.dart';
import '../../core/models/patient_model.dart';
import '../../core/services/appointment_service.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/billing_provider.dart';
import '../../providers/clinic_provider.dart';
import '../../providers/patient_provider.dart';

class AppointmentDetailsScreen extends StatefulWidget {
  final AppointmentModel appointment;

  const AppointmentDetailsScreen({
    super.key,
    required this.appointment,
  });

  @override
  State<AppointmentDetailsScreen> createState() =>
      _AppointmentDetailsScreenState();
}

class _AppointmentDetailsScreenState
    extends State<AppointmentDetailsScreen> {
  static const _ink = Color(0xFF20233D);
  static const _muted = Color(0xFF85899F);
  static const _primary = Color(0xFF5558D9);
  static const _canvas = Color(0xFFF5F6FB);

  final _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );
  final _dateFormat = DateFormat('EEEE, dd MMMM yyyy');
  final _timeFormat = DateFormat('hh:mm a');
  bool _updating = false;
  AppointmentStatus? _localStatus;
  DateTime? _localStartAt;
  DateTime? _localEndAt;

  AppointmentModel get appointment => widget.appointment.copyWith(
        status: _localStatus,
        startAt: _localStartAt,
        endAt: _localEndAt,
      );

  bool _billingInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_billingInitialized) return;
    _billingInitialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final clinic = context.read<ClinicProvider>();
      final clinicId = clinic.clinicId;
      if (clinicId == null || clinicId.isEmpty) return;
      context.read<BillingProvider>().initialize(
        clinicId: clinicId,
        branchId: clinic.branchId,
        type: InvoiceType.appointment,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppointmentProvider>();
    final billing = context.watch<BillingProvider>();
    InvoiceModel? linkedInvoice;
    for (final candidate in billing.invoices) {
      if (candidate.appointmentId == appointment.id) {
        linkedInvoice = candidate;
        break;
      }
    }
    final history = provider.appointments
        .where((item) =>
            item.patientId == appointment.patientId &&
            item.id != appointment.id)
        .toList()
      ..sort((a, b) => b.startAt.compareTo(a.startAt));

    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _canvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_rounded, color: _ink),
        ),
        title: const Text(
          'Appointment details',
          style: TextStyle(
            color: _ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => context.read<AppointmentProvider>().refresh(),
            icon: const Icon(Icons.refresh_rounded, color: _primary),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(wide ? 32 : 18, 12, wide ? 32 : 18, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _hero(),
                      const SizedBox(height: 18),
                      _quickFacts(),
                      const SizedBox(height: 22),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: Column(
                                children: [
                                  _patientCard(),
                                  const SizedBox(height: 16),
                                  _visitCard(linkedInvoice),
                                  const SizedBox(height: 16),
                                  _notesCard(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              flex: 4,
                              child: Column(
                                children: [
                                  _actionsCard(linkedInvoice),
                                  const SizedBox(height: 16),
                                  _historyCard(history),
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _patientCard(),
                        const SizedBox(height: 16),
                        _visitCard(linkedInvoice),
                        const SizedBox(height: 16),
                        _notesCard(),
                        const SizedBox(height: 16),
                        _actionsCard(linkedInvoice),
                        const SizedBox(height: 16),
                        _historyCard(history),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _hero() {
    final style = _statusStyle(appointment.status);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4F52D2), Color(0xFF7776E8), Color(0xFF9188ED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _primary.withOpacity(.18),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'APPOINTMENT OVERVIEW',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.17),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white.withOpacity(.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: style.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      style.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            appointment.patientName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              height: 1.1,
              fontWeight: FontWeight.w900,
              letterSpacing: -.5,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            appointment.treatmentName,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 18,
            runSpacing: 12,
            children: [
              _heroMeta(Icons.calendar_month_rounded, _dateFormat.format(appointment.startAt)),
              _heroMeta(Icons.schedule_rounded, '${_timeFormat.format(appointment.startAt)} – ${_timeFormat.format(appointment.endAt)}'),
              _heroMeta(Icons.person_outline_rounded, 'Dr. ${appointment.doctorName}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroMeta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white70, size: 15),
        const SizedBox(width: 7),
        Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _quickFacts() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = constraints.maxWidth >= 700 ? 4 : 2;
        final width = (constraints.maxWidth - (count - 1) * 10) / count;
        final facts = [
          _Fact('Appointment fee', _currency.format(appointment.price), Icons.currency_rupee_rounded, const Color(0xFFEDEEFF), _primary),
          _Fact('Duration', '${appointment.durationMinutes} min', Icons.timelapse_rounded, const Color(0xFFE7F7F2), const Color(0xFF159B78)),
          _Fact('Patient phone', appointment.patientPhone.isEmpty ? 'Not added' : appointment.patientPhone, Icons.phone_rounded, const Color(0xFFFFF3E7), const Color(0xFFDA8A32)),
          _Fact('Appointment ID', _shortId(appointment.id), Icons.tag_rounded, const Color(0xFFF0ECFF), const Color(0xFF8064C8)),
        ];
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: facts.map((fact) => SizedBox(width: width, child: _factCard(fact))).toList(),
        );
      },
    );
  }

  Widget _factCard(_Fact fact) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), border: Border.all(color: const Color(0xFFECEEF5))),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: fact.bg, borderRadius: BorderRadius.circular(12)),
            child: Icon(fact.icon, color: fact.fg, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fact.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(fact.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _patientCard() {
    return _section(
      title: 'Patient information',
      subtitle: 'Contact and patient reference',
      icon: Icons.person_outline_rounded,
      child: Column(
        children: [
          _detailRow('Patient name', appointment.patientName, Icons.badge_outlined),
          _detailRow('Phone number', appointment.patientPhone.isEmpty ? 'Not provided' : appointment.patientPhone, Icons.call_outlined),
          _detailRow('Patient ID', appointment.patientId, Icons.fingerprint_rounded, last: true),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openPatientDetails,
              icon: const Icon(Icons.open_in_new_rounded, size: 17),
              label: const Text('See patient details'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _primary,
                side: BorderSide(color: _primary.withOpacity(.22)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _visitCard(InvoiceModel? linkedInvoice) {
    return _section(
      title: 'Visit information',
      subtitle: 'Assigned care and schedule details',
      icon: Icons.medical_services_outlined,
      child: Column(
        children: [
          if (linkedInvoice != null && linkedInvoice.items.isNotEmpty) ...[
            _invoiceTreatmentBreakdown(linkedInvoice),
          ] else
            _detailRow('Treatment', appointment.treatmentName, Icons.healing_rounded),
          _detailRow('Doctor', 'Dr. ${appointment.doctorName}', Icons.medical_information_outlined),
          _detailRow('Appointment date', _dateFormat.format(appointment.startAt), Icons.calendar_today_outlined),
          _detailRow('Start time', _timeFormat.format(appointment.startAt), Icons.login_rounded),
          _detailRow('End time', _timeFormat.format(appointment.endAt), Icons.logout_rounded),
          _detailRow('Duration', '${appointment.durationMinutes} minutes', Icons.timer_outlined),
          _detailRow('Fee', _currency.format(appointment.price), Icons.currency_rupee_rounded, last: true),
        ],
      ),
    );
  }

  Widget _notesCard() {
    return _section(
      title: 'Visit notes',
      subtitle: 'Reason and additional notes recorded for this booking',
      icon: Icons.notes_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _noteBlock('Reason for visit', appointment.reason),
          const SizedBox(height: 12),
          _noteBlock('Additional notes', appointment.notes),
        ],
      ),
    );
  }

  Widget _noteBlock(String title, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFF7F8FC), borderRadius: BorderRadius.circular(13)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 7),
          Text(value.trim().isEmpty ? 'No information added.' : value, style: const TextStyle(color: _ink, fontSize: 13, height: 1.5, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _actionsCard(InvoiceModel? invoice) {
    final status = appointment.status;
    final canConfirm = status == AppointmentStatus.pending;
    final canComplete = status == AppointmentStatus.pending || status == AppointmentStatus.confirmed;
    final canCancel = status == AppointmentStatus.pending || status == AppointmentStatus.confirmed;
    final canBill = status == AppointmentStatus.completed;

    return _section(
      title: 'Manage appointment',
      subtitle: 'Update the booking or continue to billing',
      icon: Icons.tune_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_updating)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(minHeight: 3),
            ),
          if (canConfirm)
            _actionButton(
              label: 'Confirm appointment',
              icon: Icons.check_circle_outline_rounded,
              color: const Color(0xFF159B78),
              onTap: () => _changeStatus(AppointmentStatus.confirmed),
            ),
          if (canComplete)
            _actionButton(
              label: 'Mark as completed',
              icon: Icons.task_alt_rounded,
              color: _primary,
              onTap: () => _confirmStatus(AppointmentStatus.completed),
            ),
          if (canCancel) ...[
            const SizedBox(height: 9),
            _actionButton(
              label: 'Mark as no-show',
              icon: Icons.person_off_outlined,
              color: const Color(0xFFB7791F),
              outlined: true,
              onTap: () => _confirmStatus(AppointmentStatus.noShow),
            ),
            const SizedBox(height: 9),
            _actionButton(
              label: 'Cancel appointment',
              icon: Icons.close_rounded,
              color: const Color(0xFFD94B55),
              outlined: true,
              onTap: () => _confirmStatus(AppointmentStatus.cancelled),
            ),
          ],
          if (canCancel) ...[
            const SizedBox(height: 9),
            _actionButton(
              label: 'Edit date & time',
              icon: Icons.edit_calendar_outlined,
              color: _primary,
              outlined: true,
              onTap: _rescheduleAppointment,
            ),
            const SizedBox(height: 9),
            _actionButton(
              label: 'Postpone appointment',
              icon: Icons.event_busy_outlined,
              color: const Color(0xFFB7791F),
              outlined: true,
              onTap: _postponeAppointment,
            ),
          ],
          if (status == AppointmentStatus.completed) ...[
            _actionButton(
              label: 'Schedule follow-up appointment',
              icon: Icons.event_repeat_rounded,
              color: const Color(0xFF159B78),
              outlined: true,
              onTap: _scheduleFollowUp,
            ),
            const SizedBox(height: 10),
          ],
          if (canBill) ...[
            if (invoice != null) ...[
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F7FC),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Column(
                  children: [
                    _paymentAmountRow('Invoice total', invoice.grossTotal),
                    const SizedBox(height: 7),
                    _paymentAmountRow('Paid', invoice.totalPaid, valueColor: const Color(0xFF159B78)),
                    const Divider(height: 18),
                    _paymentAmountRow('Balance due', invoice.balanceDue, valueColor: invoice.balanceDue > 0 ? const Color(0xFFD08A2E) : const Color(0xFF159B78)),
                    const SizedBox(height: 7),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        invoice.calculatedStatus == InvoiceStatus.paid ? 'PAID' : invoice.calculatedStatus == InvoiceStatus.partiallyPaid ? 'PARTIALLY PAID' : 'UNPAID',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: _primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _actionButton(
                label: 'Manage invoice',
                icon: Icons.edit_note_rounded,
                color: _primary,
                onTap: () => _openInvoice(invoice.id),
              ),
            ] else ...[
              _actionButton(
                label: 'Generate bill',
                icon: Icons.receipt_long_rounded,
                color: _primary,
                onTap: _generateBill,
              ),
              const SizedBox(height: 8),
              const Text(
                'Create an invoice for this completed appointment.',
                style: TextStyle(color: _muted, fontSize: 11, height: 1.4),
                textAlign: TextAlign.center,
              ),
            ],
          ],
          if (!canConfirm && !canComplete && !canCancel && !canBill)
            _terminalStatusMessage(),
        ],
      ),
    );
  }

  Widget _paymentAmountRow(String label, double amount, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w600)),
        Text(_currency.format(amount), style: TextStyle(color: valueColor ?? _ink, fontSize: 13, fontWeight: FontWeight.w900)),
      ],
    );
  }

  Future<void> _openPatientDetails() async {
    final clinicId = context.read<ClinicProvider>().clinicId;
    if (clinicId == null || clinicId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a clinic to view patient details.')),
      );
      return;
    }
    await context.read<PatientProvider>().initialize(clinicId);
    final patient = await context.read<PatientProvider>().getPatient(appointment.patientId);
    if (!mounted) return;
    if (patient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to load patient details. Please check the clinic selection.')),
      );
      return;
    }
    await Navigator.pushNamed(context, AppRoutes.patientDetails, arguments: patient);
  }

  Future<void> _rescheduleAppointment() async {
    if (_updating) return;
    final provider = context.read<AppointmentProvider>();
    final clinic = context.read<ClinicProvider>();
    final branchId = appointment.branchId.isNotEmpty ? appointment.branchId : clinic.branchId;
    if (branchId == null || branchId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a branch before rescheduling.')),
      );
      return;
    }

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: appointment.startAt.isAfter(DateTime.now())
          ? appointment.startAt
          : DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    await provider.loadAvailableSlots(
      doctorId: appointment.doctorId,
      branchId: branchId,
      treatmentId: appointment.treatmentId,
      date: pickedDate,
    );
    if (!mounted) return;

    final slots = provider.availableSlots.where((slot) =>
      !(slot.startAt == appointment.startAt)
    ).toList();
    if (slots.isEmpty) {
      provider.clearAvailableSlots();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'No available slots on ${DateFormat('dd MMM yyyy').format(pickedDate)}.')),
      );
      return;
    }

    final selected = await showDialog<AppointmentSlot>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Choose new appointment time'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: slots.map((slot) => ChoiceChip(
                label: Text(DateFormat('hh:mm a').format(slot.startAt)),
                selected: false,
                onSelected: (_) => Navigator.pop(dialogContext, slot),
              )).toList(),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
        ],
      ),
    );
    provider.clearAvailableSlots();
    if (selected == null || !mounted) return;

    setState(() => _updating = true);
    final success = await provider.rescheduleAppointment(
      appointmentId: appointment.id,
      newStartAt: selected.startAt,
      newStatus: AppointmentStatus.confirmed,
    );
    if (!mounted) return;
    setState(() => _updating = false);
    if (success) {
      setState(() {
        _localStatus = AppointmentStatus.confirmed;
        _localStartAt = selected.startAt;
        _localEndAt = selected.startAt.add(Duration(minutes: appointment.durationMinutes));
      });
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Appointment rescheduled successfully.'
            : provider.errorMessage ?? 'Unable to reschedule appointment.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _postponeAppointment() async {
    if (_updating) return;
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Postpone appointment'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason for postponement',
            hintText: 'Enter a reason (optional)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Postpone')),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || !mounted) return;

    setState(() => _updating = true);
    final success = await context.read<AppointmentProvider>().updateAppointmentStatus(
      appointmentId: appointment.id,
      status: AppointmentStatus.postponed,
      postponedReason: reason,
    );
    if (!mounted) return;
    setState(() {
      _updating = false;
      if (success) _localStatus = AppointmentStatus.postponed;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Appointment postponed. Its time slot has been released.'
            : context.read<AppointmentProvider>().errorMessage ?? 'Unable to postpone appointment.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _scheduleFollowUp() async {
    if (_updating) return;
    final provider = context.read<AppointmentProvider>();
    final clinic = context.read<ClinicProvider>();
    final branchId = appointment.branchId.isNotEmpty ? appointment.branchId : clinic.branchId;
    if (branchId == null || branchId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a branch before scheduling a follow-up.')),
      );
      return;
    }

    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    AppointmentSlot? selectedSlot;
    final result = await showDialog<AppointmentSlot>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final appointmentProvider = dialogContext.watch<AppointmentProvider>();
          return AlertDialog(
            title: const Text('Schedule follow-up'),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Patient: ${appointment.patientName}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 5),
                    Text('Doctor: Dr. ${appointment.doctorName}', style: const TextStyle(color: _muted, fontSize: 12)),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: selectedDate,
                          firstDate: DateTime.now().add(const Duration(days: 1)),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setDialogState(() {
                            selectedDate = DateTime(picked.year, picked.month, picked.day);
                            selectedSlot = null;
                          });
                          provider.clearAvailableSlots();
                        }
                      },
                      icon: const Icon(Icons.calendar_month_rounded),
                      label: Text(DateFormat('EEE, dd MMM yyyy').format(selectedDate)),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: appointmentProvider.isLoadingSlots
                          ? null
                          : () async {
                              setDialogState(() => selectedSlot = null);
                              await provider.loadAvailableSlots(
                                doctorId: appointment.doctorId,
                                branchId: branchId,
                                treatmentId: appointment.treatmentId,
                                date: selectedDate,
                              );
                            },
                      icon: const Icon(Icons.search_rounded),
                      label: Text(appointmentProvider.isLoadingSlots ? 'Checking slots...' : 'Check available slots'),
                    ),
                    if (appointmentProvider.errorMessage != null && !appointmentProvider.isLoadingSlots) ...[
                      const SizedBox(height: 8),
                      Text(appointmentProvider.errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ],
                    if (appointmentProvider.availableSlots.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text('Available time slots', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: appointmentProvider.availableSlots.map((slot) {
                          final isSelected = selectedSlot?.startAt == slot.startAt;
                          return ChoiceChip(
                            label: Text(DateFormat('hh:mm a').format(slot.startAt)),
                            selected: isSelected,
                            onSelected: (_) => setDialogState(() => selectedSlot = slot),
                          );
                        }).toList(),
                      ),
                    ] else if (!appointmentProvider.isLoadingSlots) ...[
                      const SizedBox(height: 10),
                      const Text('Choose a date and check available slots.', style: TextStyle(color: _muted, fontSize: 12)),
                    ],
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(color: const Color(0xFFF2F8F5), borderRadius: BorderRadius.circular(11)),
                      child: const Text('The follow-up will be saved with Pending status. The original appointment will remain Completed.', style: TextStyle(fontSize: 12, height: 1.4)),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
              FilledButton(
                onPressed: selectedSlot == null ? null : () => Navigator.pop(dialogContext, selectedSlot),
                child: const Text('Schedule follow-up'),
              ),
            ],
          );
        },
      ),
    );

    provider.clearAvailableSlots();
    if (result == null || !mounted) return;

    setState(() => _updating = true);
    final newAppointmentId = await provider.createAppointment(
      branchId: branchId,
      patientId: appointment.patientId,
      doctorId: appointment.doctorId,
      treatmentId: appointment.treatmentId,
      startAt: result.startAt,
      reason: 'Follow-up for appointment ${appointment.id}',
      notes: 'Follow-up scheduled from completed appointment.',
      initialStatus: AppointmentStatus.pending,
    );
    if (!mounted) return;
    setState(() => _updating = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(newAppointmentId == null
            ? provider.errorMessage ?? 'Unable to schedule follow-up.'
            : 'Follow-up appointment scheduled as Pending.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openInvoice(String invoiceId) async {
    await Navigator.pushNamed(context, AppRoutes.invoices, arguments: invoiceId);
    if (!mounted) return;
    await context.read<BillingProvider>().refresh();
  }

  Widget _terminalStatusMessage() {
    final text = appointment.status == AppointmentStatus.cancelled
        ? 'This appointment has been cancelled.'
        : appointment.status == AppointmentStatus.noShow
            ? 'This appointment was marked as no-show.'
            : 'No further status actions are available.';
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: const Color(0xFFF7F8FC), borderRadius: BorderRadius.circular(12)),
      child: Text(text, style: const TextStyle(color: _muted, fontSize: 12, height: 1.4)),
    );
  }

  Widget _historyCard(List<AppointmentModel> history) {
    return _section(
      title: 'Patient appointment history',
      subtitle: 'Other appointments visible in this branch',
      icon: Icons.history_rounded,
      trailing: Text('${history.length}', style: const TextStyle(color: _primary, fontSize: 12, fontWeight: FontWeight.w800)),
      child: history.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('No other appointments found in the current appointment list.', style: TextStyle(color: _muted, fontSize: 12, height: 1.4)),
            )
          : Column(
              children: history.take(5).map((item) {
                final style = _statusStyle(item.status);
                return Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: const Color(0xFFF8F9FC), borderRadius: BorderRadius.circular(13)),
                  child: Row(
                    children: [
                      Container(width: 36, height: 36, decoration: BoxDecoration(color: style.color.withOpacity(.10), borderRadius: BorderRadius.circular(11)), child: Icon(Icons.calendar_month_rounded, color: style.color, size: 17)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.treatmentName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text('${DateFormat('dd MMM yyyy').format(item.startAt)} • ${_timeFormat.format(item.startAt)}', style: const TextStyle(color: _muted, fontSize: 10)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(style.label, style: TextStyle(color: style.color, fontSize: 10, fontWeight: FontWeight.w800)),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _section({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFECEEF5)),
        boxShadow: [BoxShadow(color: const Color(0xFF25294A).withOpacity(.025), blurRadius: 16, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFEDEEFF), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: _primary, size: 19)),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: const TextStyle(color: _muted, fontSize: 10)),
                  ],
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 17),
          child,
        ],
      ),
    );
  }

  Widget _invoiceTreatmentBreakdown(InvoiceModel invoice) {
    final items = invoice.items;
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.healing_rounded, size: 16, color: _muted),
          const SizedBox(width: 10),
          const SizedBox(
            width: 112,
            child: Text('Treatments', style: TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in items) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.description, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w800, height: 1.3)),
                              Text('${item.itemType.toUpperCase()}  •  Qty ${item.quantity}  •  ${_currency.format(item.unitPrice)} each', style: const TextStyle(color: _muted, fontSize: 10, height: 1.35)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(_currency.format(item.total), style: const TextStyle(color: _ink, fontSize: 11, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ],
                const Divider(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text('Invoice total: ${_currency.format(invoice.grossTotal)}', style: const TextStyle(color: _primary, fontSize: 12, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, IconData icon, {bool last = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: _muted),
          const SizedBox(width: 10),
          SizedBox(width: 112, child: Text(label, style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w600))),
          const SizedBox(width: 8),
          Expanded(child: Text(value.isEmpty ? '—' : value, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700, height: 1.35))),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool outlined = false,
  }) {
    return SizedBox(
      height: 46,
      child: OutlinedButton.icon(
        onPressed: _updating ? null : onTap,
        icon: Icon(icon, size: 17),
        label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: outlined ? Colors.white : color.withOpacity(.08),
          side: BorderSide(color: color.withOpacity(outlined ? .25 : .12)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
      ),
    );
  }

  Future<void> _confirmStatus(AppointmentStatus status) async {
    final label = _statusStyle(status).label.toLowerCase();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${_statusStyle(status).label} appointment?'),
        content: Text('Are you sure you want to $label this appointment?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Go back')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Confirm')),
        ],
      ),
    );
    if (confirmed == true) await _changeStatus(status);
  }

  Future<void> _changeStatus(AppointmentStatus status) async {
    if (_updating) return;
    setState(() => _updating = true);
    final success = await context.read<AppointmentProvider>().updateAppointmentStatus(
      appointmentId: appointment.id,
      status: status,
    );
    if (!mounted) return;
    setState(() => _updating = false);
    final provider = context.read<AppointmentProvider>();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? 'Appointment ${_statusStyle(status).label.toLowerCase()} successfully.' : provider.errorMessage ?? 'Unable to update appointment.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (success) {
      setState(() {
        _localStatus = status;
      });
      if (status == AppointmentStatus.completed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Appointment completed. You can generate the bill now.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _generateBill() {
    final clinic = context.read<ClinicProvider>();
    if (clinic.clinicId == null || clinic.clinicId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select a clinic before creating an invoice.')));
      return;
    }
    Navigator.pushNamed(
      context,
      AppRoutes.createInvoice,
      arguments: {
        'type': InvoiceType.appointment,
        'appointment': appointment,
      },
    );
  }

  String _shortId(String id) {
    if (id.length <= 12) return id;
    return '${id.substring(0, 6)}…${id.substring(id.length - 4)}';
  }

  _StatusStyle _statusStyle(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.pending:
        return const _StatusStyle('Pending', Color(0xFFDA8A32));
      case AppointmentStatus.confirmed:
        return const _StatusStyle('Confirmed', Color(0xFF2685D8));
      case AppointmentStatus.completed:
        return const _StatusStyle('Completed', Color(0xFF159B78));
      case AppointmentStatus.cancelled:
        return const _StatusStyle('Cancelled', Color(0xFFD94B55));
      case AppointmentStatus.noShow:
        return const _StatusStyle('No-show', Color(0xFF8A6BBE));
      case AppointmentStatus.postponed:
        return const _StatusStyle('Postponed', Color(0xFFB7791F));
    }
  }
}

class _Fact {
  final String label;
  final String value;
  final IconData icon;
  final Color bg;
  final Color fg;
  const _Fact(this.label, this.value, this.icon, this.bg, this.fg);
}

class _StatusStyle {
  final String label;
  final Color color;
  const _StatusStyle(this.label, this.color);
}
