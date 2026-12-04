
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/models/patient_model.dart';
import '../../core/models/appointment_model.dart';
import '../../core/models/invoice_model.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/clinic_provider.dart';
import '../../providers/billing_provider.dart';

class PatientDetailsScreen extends StatefulWidget {
  final PatientModel patient;

  const PatientDetailsScreen({
    super.key,
    required this.patient,
  });

  @override
  State<PatientDetailsScreen> createState() =>
      _PatientDetailsScreenState();
}

class _PatientDetailsScreenState extends State<PatientDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const Color _primary = Color(0xFF6257D9);
  static const Color _background = Color(0xFFF6F7FB);
  static const Color _dark = Color(0xFF20243A);
  static const Color _muted = Color(0xFF85899B);
  static const Color _border = Color(0xFFECEEF4);

  PatientModel get patient => widget.patient;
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
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appointmentProvider = context.watch<AppointmentProvider>();
    final billing = context.watch<BillingProvider>();

    final patientAppointments = appointmentProvider.appointments
        .where((appointment) => appointment.patientId == patient.id)
        .toList()
      ..sort((a, b) => b.startAt.compareTo(a.startAt));

    final upcomingAppointments = patientAppointments
        .where((appointment) =>
            appointment.startAt.isAfter(DateTime.now()) &&
            appointment.status != AppointmentStatus.cancelled)
        .length;

    final completedAppointments = patientAppointments
        .where((appointment) =>
            appointment.status == AppointmentStatus.completed)
        .length;

    final totalBilled = patientAppointments
        .where((appointment) =>
            appointment.status != AppointmentStatus.cancelled)
        .fold<double>(0, (sum, item) => sum + item.price);

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                        child: Column(
                          children: [
                            _buildPatientHero(),
                            const SizedBox(height: 17),
                            _buildStatistics(
                              totalAppointments: patientAppointments.length,
                              completedAppointments: completedAppointments,
                              upcomingAppointments: upcomingAppointments,
                              totalBilled: totalBilled,
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _TabHeaderDelegate(
                        child: _buildTabs(),
                      ),
                    ),
                  ];
                },
                body: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildOverview(
                      patientAppointments,
                      totalBilled,
                    ),
                    _buildAppointments(patientAppointments, billing.invoices),
                    _buildTreatments(patientAppointments),
                    _buildBilling(patientAppointments),
                    _buildMedicalHistory(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =============================================================
  // HEADER
  // =============================================================

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
      child: Row(
        children: [
          _IconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Patient Profile',
                  style: TextStyle(
                    color: _dark,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Complete patient record',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          _IconButton(
            icon: Icons.edit_outlined,
            onTap: () {
              Navigator.pushNamed(
                context,
                AppRoutes.editPatient,
                arguments: patient,
              );
            },
          ),
          const SizedBox(width: 8),
          _IconButton(
            icon: Icons.more_horiz_rounded,
            onTap: _showMoreOptions,
          ),
        ],
      ),
    );
  }

  // =============================================================
  // PATIENT HERO
  // =============================================================

  Widget _buildPatientHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF6257D9),
            Color(0xFF8275E8),
            Color(0xFF9B8EF0),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _primary.withOpacity(0.18),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -22,
            child: Icon(
              Icons.health_and_safety_rounded,
              size: 125,
              color: Colors.white.withOpacity(0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 67,
                    width: 67,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.19),
                      borderRadius: BorderRadius.circular(21),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                      ),
                    ),
                    child: Text(
                      _initials(patient.name),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          patient.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          'Patient ID: ${patient.id}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.78),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  _HeroInfo(
                    icon: Icons.phone_outlined,
                    value: patient.phone,
                  ),
                  const SizedBox(width: 17),
                  _HeroInfo(
                    icon: Icons.calendar_today_outlined,
                    value: patient.createdAt == null
                        ? 'Registered'
                        : DateFormat('dd MMM yyyy')
                            .format(patient.createdAt!),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _HeroStatus(isActive: patient.isActive),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.editPatient,
                        arguments: patient,
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text(
                      'Edit profile',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =============================================================
  // STATISTICS
  // =============================================================

  Widget _buildStatistics({
    required int totalAppointments,
    required int completedAppointments,
    required int upcomingAppointments,
    required double totalBilled,
  }) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.1,
      children: [
        _MiniStat(
          title: 'Total Appointments',
          value: '$totalAppointments',
          icon: Icons.event_note_rounded,
          color: _primary,
        ),
        _MiniStat(
          title: 'Completed',
          value: '$completedAppointments',
          icon: Icons.check_circle_outline_rounded,
          color: const Color(0xFF159B76),
        ),
        _MiniStat(
          title: 'Upcoming',
          value: '$upcomingAppointments',
          icon: Icons.upcoming_rounded,
          color: const Color(0xFFE18A42),
        ),
        _MiniStat(
          title: 'Appointment Value',
          value: _money(totalBilled),
          icon: Icons.currency_rupee_rounded,
          color: const Color(0xFF347CCB),
        ),
      ],
    );
  }

  // =============================================================
  // TABS
  // =============================================================

  Widget _buildTabs() {
    return Container(
      color: _background,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 49,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          indicator: BoxDecoration(
            color: _primary,
            borderRadius: BorderRadius.circular(11),
          ),
          labelColor: Colors.white,
          unselectedLabelColor: _muted,
          labelStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          padding: const EdgeInsets.all(4),
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Appointments'),
            Tab(text: 'Treatments'),
            Tab(text: 'Billing'),
            Tab(text: 'Medical'),
          ],
        ),
      ),
    );
  }

  // =============================================================
  // OVERVIEW
  // =============================================================

  Widget _buildOverview(
    List<AppointmentModel> appointments,
    double totalBilled,
  ) {
    final upcoming = appointments.where((item) {
      return item.startAt.isAfter(DateTime.now()) &&
          item.status != AppointmentStatus.cancelled;
    }).toList();

    return _tabContent(
      children: [
        _sectionTitle('Patient Information', 'Contact details'),
        _card(
          child: Column(
            children: [
              _DetailLine(
                icon: Icons.person_outline,
                label: 'Full name',
                value: patient.name,
              ),
              _lineDivider(),
              _DetailLine(
                icon: Icons.phone_outlined,
                label: 'Phone number',
                value: patient.phone,
              ),
              if (patient.email.isNotEmpty) ...[
                _lineDivider(),
                _DetailLine(
                  icon: Icons.email_outlined,
                  label: 'Email address',
                  value: patient.email,
                ),
              ],
              _lineDivider(),
              _DetailLine(
                icon: Icons.calendar_month_outlined,
                label: 'Registered on',
                value: patient.createdAt == null
                    ? 'Not available'
                    : DateFormat('dd MMMM yyyy')
                        .format(patient.createdAt!),
              ),
              _lineDivider(),
              _DetailLine(
                icon: Icons.verified_user_outlined,
                label: 'Patient status',
                value: patient.isActive ? 'Active' : 'Inactive',
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _sectionTitle('Upcoming Appointments', 'Next scheduled visits'),
        if (upcoming.isEmpty)
          _emptyCard(
            icon: Icons.event_available_outlined,
            title: 'No upcoming appointments',
            description: 'Future appointments for this patient will appear here.',
          )
        else
          ...upcoming.take(3).map(_appointmentCard),
        const SizedBox(height: 22),
        _sectionTitle('Recent Activity', 'Latest patient appointments'),
        if (appointments.isEmpty)
          _emptyCard(
            icon: Icons.history_rounded,
            title: 'No activity yet',
            description: 'Appointment activity will appear here once bookings are created.',
          )
        else
          ...appointments.take(3).map(_appointmentCard),
        const SizedBox(height: 22),
        _sectionTitle('Appointment Value', 'Based on appointment records'),
        _card(
          child: Row(
            children: [
              _iconContainer(
                Icons.currency_rupee_rounded,
                const Color(0xFFE4F0FF),
                const Color(0xFF347CCB),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Text(
                  'Total appointment value',
                  style: TextStyle(
                    color: _dark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                _money(totalBilled),
                style: const TextStyle(
                  color: _dark,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =============================================================
  // APPOINTMENTS
  // =============================================================

  Widget _buildAppointments(
    List<AppointmentModel> appointments,
    List<InvoiceModel> invoices,
  ) {
    return _tabContent(
      children: [
        _sectionTitle(
          'Appointment History',
          '${appointments.length} appointment records',
        ),
        if (appointments.isEmpty)
          _emptyCard(
            icon: Icons.event_busy_outlined,
            title: 'No appointments found',
            description: 'Appointments associated with this patient will appear here.',
          )
        else
          ...appointments.map((appointment) => _appointmentCard(
                appointment,
                _invoiceForAppointment(invoices, appointment.id),
              )),
      ],
    );
  }

  InvoiceModel? _invoiceForAppointment(List<InvoiceModel> invoices, String appointmentId) {
    for (final invoice in invoices) {
      if (invoice.appointmentId == appointmentId && invoice.status != InvoiceStatus.cancelled) {
        return invoice;
      }
    }
    return null;
  }

  Widget _appointmentCard(AppointmentModel appointment, [InvoiceModel? invoice]) {
    final color = _statusColor(appointment.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconContainer(
                Icons.event_note_rounded,
                const Color(0xFFEDEBFF),
                _primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  appointment.treatmentName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _StatusTag(
                label: _statusLabel(appointment.status),
                color: color,
              ),
            ],
          ),
          if (invoice != null && invoice.items.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8FC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('BILLED TREATMENT BREAKDOWN', style: TextStyle(fontSize: 9, letterSpacing: .6, color: _muted, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 7),
                  for (final item in invoice.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(child: Text('${item.description} · ${item.itemType.toUpperCase()} · Qty ${item.quantity}', style: const TextStyle(color: _dark, fontSize: 11, fontWeight: FontWeight.w700))),
                          const SizedBox(width: 8),
                          Text(_money(item.total), style: const TextStyle(color: _dark, fontSize: 11, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 15),
          _smallInfo(
            Icons.calendar_today_outlined,
            DateFormat('dd MMM yyyy').format(appointment.startAt),
          ),
          const SizedBox(height: 8),
          _smallInfo(
            Icons.access_time_rounded,
            DateFormat('hh:mm a').format(appointment.startAt),
          ),
          const SizedBox(height: 8),
          _smallInfo(
            Icons.medical_services_outlined,
            appointment.doctorName,
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: _border),
              ),
            ),
            child: Row(
              children: [
                const Text(
                  'Appointment value',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                Text(
                  _money(invoice?.grossTotal ?? appointment.price),
                  style: const TextStyle(
                    color: _dark,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // TREATMENTS
  // =============================================================

  Widget _buildTreatments(
    List<AppointmentModel> appointments,
  ) {
    final treatmentGroups = <String, List<AppointmentModel>>{};

    for (final appointment in appointments) {
      treatmentGroups
          .putIfAbsent(appointment.treatmentName, () => [])
          .add(appointment);
    }

    return _tabContent(
      children: [
        _sectionTitle(
          'Treatment History',
          'Treatments recorded through appointments',
        ),
        if (treatmentGroups.isEmpty)
          _emptyCard(
            icon: Icons.healing_outlined,
            title: 'No treatment history',
            description: 'Treatment records will appear here when appointments are created.',
          )
        else
          ...treatmentGroups.entries.map((entry) {
            final records = entry.value;
            final completed = records
                .where((item) =>
                    item.status == AppointmentStatus.completed)
                .length;

            final totalValue = records
                .where((item) =>
                    item.status != AppointmentStatus.cancelled)
                .fold<double>(
                  0,
                  (sum, item) => sum + item.price,
                );

            return Container(
              margin: const EdgeInsets.only(bottom: 13),
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _iconContainer(
                        Icons.spa_outlined,
                        const Color(0xFFE5F6EF),
                        const Color(0xFF159B76),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          entry.key,
                          style: const TextStyle(
                            color: _dark,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 17),
                  Row(
                    children: [
                      _TreatmentMetric(
                        label: 'Appointments',
                        value: '${records.length}',
                      ),
                      _TreatmentMetric(
                        label: 'Completed',
                        value: '$completed',
                      ),
                      _TreatmentMetric(
                        label: 'Value',
                        value: _money(totalValue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  const Text(
                    'Individual appointment records are available in the Appointments tab.',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 10,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 8),
        _informationNote(
          'Treatment sessions and progress tracking are not yet stored as a separate treatment-course record. These entries are grouped from appointment history.',
        ),
      ],
    );
  }

  // =============================================================
  // BILLING
  // =============================================================

  Widget _buildBilling(
    List<AppointmentModel> appointments,
  ) {
    final appointmentValue = appointments
        .where((item) => item.status != AppointmentStatus.cancelled)
        .fold<double>(0, (sum, item) => sum + item.price);

    return _tabContent(
      children: [
        _sectionTitle('Patient Billing', 'Financial overview'),
        Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF347CCB),
                Color(0xFF5B9CE0),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Appointment value',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _money(appointmentValue),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Calculated from non-cancelled appointment price records. This is not a payment or collection total.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 10,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _sectionTitle('Invoices & Payments', 'Actual billing records'),
        _emptyCard(
          icon: Icons.receipt_long_outlined,
          title: 'Billing integration pending',
          description:
              'Invoices, payment transactions, outstanding balances, refunds and payment methods will appear here when the clinic billing module is connected.',
        ),
        const SizedBox(height: 14),
        _informationNote(
          'Appointment prices do not establish whether a patient has paid. Payment totals and outstanding balances will only be shown from verified invoice and payment records.',
        ),
      ],
    );
  }

  // =============================================================
  // MEDICAL HISTORY
  // =============================================================

  Widget _buildMedicalHistory() {
    return _tabContent(
      children: [
        _sectionTitle(
          'Medical History',
          'Clinical information and patient follow-ups',
        ),
        _emptyCard(
          icon: Icons.medical_information_outlined,
          title: 'Consultation records not connected',
          description:
              'Diagnosis, complaints, clinical observations, prescriptions and consultation notes will appear here once the consultation module is implemented.',
        ),
        const SizedBox(height: 18),
        _sectionTitle(
          'Follow-up Schedule',
          'Upcoming and previous follow-ups',
        ),
        _emptyCard(
          icon: Icons.notifications_active_outlined,
          title: 'No follow-up records available',
          description:
              'Follow-up dates, reminders, doctor instructions and completion status will appear here once the follow-up module is connected.',
        ),
        const SizedBox(height: 18),
        _sectionTitle(
          'Documents',
          'Patient reports and attachments',
        ),
        _emptyCard(
          icon: Icons.folder_open_outlined,
          title: 'Document management pending',
          description:
              'Medical reports, prescriptions, scans and uploaded documents will be displayed here.',
        ),
      ],
    );
  }

  // =============================================================
  // MORE OPTIONS
  // =============================================================

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _optionTile(
                icon: Icons.edit_outlined,
                title: 'Edit patient',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.pushNamed(
                    context,
                    AppRoutes.editPatient,
                    arguments: patient,
                  );
                },
              ),
              _optionTile(
                icon: Icons.event_available_outlined,
                title: 'Create appointment',
                onTap: () {
                  Navigator.pop(sheetContext);
                  Navigator.pushNamed(
                    context,
                    AppRoutes.addAppointment,
                  );
                },
              ),
              _optionTile(
                icon: Icons.close_rounded,
                title: 'Close profile',
                onTap: () => Navigator.pop(sheetContext),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _optionTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: _primary),
      title: Text(
        title,
        style: const TextStyle(
          color: _dark,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  // =============================================================
  // COMMON LAYOUT HELPERS
  // =============================================================

  Widget _tabContent({
    required List<Widget> children,
  }) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 35),
      children: children,
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _dark,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _border),
      ),
      child: child,
    );
  }

  Widget _lineDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Divider(
        height: 1,
        color: _border,
      ),
    );
  }

  Widget _smallInfo(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: _muted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _iconContainer(
    IconData icon,
    Color background,
    Color foreground,
  ) {
    return Container(
      height: 42,
      width: 42,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(
        icon,
        color: foreground,
        size: 20,
      ),
    );
  }

  Widget _emptyCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 27,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          _iconContainer(
            icon,
            const Color(0xFFEDEBFF),
            _primary,
          ),
          const SizedBox(height: 13),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _dark,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _informationNote(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEBFF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: _primary,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF59528F),
                fontSize: 10,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // UTILITIES
  // =============================================================

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return '?';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _money(double value) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(value);
  }

  Color _statusColor(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.pending:
        return const Color(0xFFE19A36);
      case AppointmentStatus.confirmed:
        return const Color(0xFF347CCB);
      case AppointmentStatus.completed:
        return const Color(0xFF159B76);
      case AppointmentStatus.cancelled:
        return const Color(0xFFE35D69);
      case AppointmentStatus.noShow:
        return const Color(0xFF85899B);
      case AppointmentStatus.postponed:
        return const Color(0xFFCC7832);
    }
  }

  String _statusLabel(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.pending:
        return 'Pending';
      case AppointmentStatus.confirmed:
        return 'Confirmed';
      case AppointmentStatus.completed:
        return 'Completed';
      case AppointmentStatus.cancelled:
        return 'Cancelled';
      case AppointmentStatus.noShow:
        return 'No Show';
      case AppointmentStatus.postponed:
        return 'Postponed';
    }
  }
}

// ===============================================================
// TAB HEADER DELEGATE
// ===============================================================

class _TabHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  _TabHeaderDelegate({required this.child});

  // Match the actual tab bar height. The previous 57px extent was
  // larger than the 49px child, causing invalid pinned-header geometry.
  @override
  double get minExtent => 49;

  @override
  double get maxExtent => 49;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _TabHeaderDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}

// ===============================================================
// SMALL WIDGETS
// ===============================================================

class _IconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _IconButton({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: SizedBox(
          height: 42,
          width: 42,
          child: Icon(
            icon,
            color: const Color(0xFF20243A),
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _HeroInfo extends StatelessWidget {
  final IconData icon;
  final String value;

  const _HeroInfo({
    required this.icon,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        children: [
          Icon(
            icon,
            color: Colors.white70,
            size: 14,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStatus extends StatelessWidget {
  final bool isActive;

  const _HeroStatus({required this.isActive});

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? const Color(0xFFB6F5D9)
        : const Color(0xFFFFD9B5);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: [
          Icon(
            Icons.circle,
            color: color,
            size: 8,
          ),
          const SizedBox(width: 7),
          Text(
            isActive ? 'ACTIVE PATIENT' : 'INACTIVE PATIENT',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MiniStat({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF20243A),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF85899B),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 35,
          width: 35,
          decoration: BoxDecoration(
            color: const Color(0xFFEDEBFF),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: const Color(0xFF6257D9),
            size: 17,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF85899B),
              fontSize: 11,
            ),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Color(0xFF20243A),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusTag extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusTag({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _TreatmentMetric extends StatelessWidget {
  final String label;
  final String value;

  const _TreatmentMetric({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF20243A),
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF85899B),
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }
}
