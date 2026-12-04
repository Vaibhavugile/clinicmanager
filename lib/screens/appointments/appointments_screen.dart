
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/models/appointment_model.dart';
import '../../core/models/invoice_model.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/billing_provider.dart';
import '../../providers/clinic_provider.dart';

// ===============================================================
// APPOINTMENTS SCREEN
// ===============================================================

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  DateTime _selectedDate = DateTime.now();

  String _selectedFilter = 'All';

  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final clinic = context.read<ClinicProvider>();

      final clinicId = clinic.clinicId;
      if (clinicId == null || clinicId.isEmpty) return;

      context.read<AppointmentProvider>().initialize(
            clinicId: clinicId,
            branchId: clinic.branchId,
          );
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

    final appointments = _filteredAppointments(provider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FB),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 32 : 18,
                vertical: 22,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1400,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(context),

                      const SizedBox(height: 26),

                      _buildWelcomeCard(),

                      const SizedBox(height: 22),

                      _buildStats(provider),

                      const SizedBox(height: 28),

                      _buildDateSection(),

                      const SizedBox(height: 24),

                      _buildAppointmentToolbar(),

                      const SizedBox(height: 16),

                      if (provider.isLoading && provider.appointments.isEmpty)
                        const _LoadingState()
                      else if (provider.errorMessage != null &&
                          provider.appointments.isEmpty)
                        _ErrorState(
                          message: provider.errorMessage!,
                          onRetry: () {
                            final clinic =
                                context.read<ClinicProvider>();

                            final clinicId = clinic.clinicId;
                            if (clinicId == null) return;

                            provider.initialize(
                              clinicId: clinicId,
                              branchId: clinic.branchId,
                            );
                          },
                        )
                      else if (appointments.isEmpty)
                        _EmptyState(
                          date: _selectedDate,
                          onCreate: _openCreateAppointment,
                        )
                      else
                        _buildAppointmentList(
                          appointments,
                          isWide,
                          billing.invoices,
                        ),

                      const SizedBox(height: 32),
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

  // =============================================================
  // HEADER
  // =============================================================

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFFE9EAFE),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.calendar_month_rounded,
            color: Color(0xFF5558D9),
            size: 25,
          ),
        ),

        const SizedBox(width: 14),

        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Appointments',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF20233D),
                  letterSpacing: -0.6,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Manage your clinic schedule and bookings',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF85899F),
                ),
              ),
            ],
          ),
        ),

        IconButton(
          tooltip: 'Refresh appointments',
          onPressed: () {
            context.read<AppointmentProvider>().refresh();
          },
          icon: const Icon(
            Icons.refresh_rounded,
            color: Color(0xFF5558D9),
          ),
        ),
      ],
    );
  }

  // =============================================================
  // WELCOME CARD
  // =============================================================

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF5558D9),
            Color(0xFF7776E8),
            Color(0xFF9188ED),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5558D9).withOpacity(0.20),
            blurRadius: 25,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your clinic schedule',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 9),

                const Text(
                  'Every appointment,\none organized workspace.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  _formatFullDate(DateTime.now()),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.13),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Colors.white.withOpacity(0.18),
              ),
            ),
            child: const Icon(
              Icons.event_available_rounded,
              color: Colors.white,
              size: 47,
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // STATISTICS
  // =============================================================

  Widget _buildStats(AppointmentProvider provider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        final columns = width >= 900
            ? 4
            : width >= 550
                ? 2
                : 2;

        final cards = [
          _StatData(
            title: 'Total',
            value: provider.totalAppointments,
            icon: Icons.calendar_month_rounded,
            color: const Color(0xFF5558D9),
            background: const Color(0xFFECEBFF),
          ),
          _StatData(
            title: 'Confirmed',
            value: provider.confirmedAppointments,
            icon: Icons.check_circle_outline_rounded,
            color: const Color(0xFF179C78),
            background: const Color(0xFFE4F7F0),
          ),
          _StatData(
            title: 'Pending',
            value: provider.pendingAppointments,
            icon: Icons.schedule_rounded,
            color: const Color(0xFFE49A36),
            background: const Color(0xFFFFF3E1),
          ),
          _StatData(
            title: 'Completed',
            value: provider.completedAppointments,
            icon: Icons.task_alt_rounded,
            color: const Color(0xFF4387D9),
            background: const Color(0xFFE8F1FF),
          ),
        ];

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 105,
          ),
          itemBuilder: (context, index) {
            return _StatCard(data: cards[index]);
          },
        );
      },
    );
  }

  // =============================================================
  // DATE SELECTOR
  // =============================================================

  Widget _buildDateSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Schedule',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF252842),
                ),
              ),
            ),

            TextButton.icon(
              onPressed: _pickDate,
              icon: const Icon(
                Icons.calendar_today_rounded,
                size: 15,
              ),
              label: const Text('Choose date'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF5558D9),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        SizedBox(
          height: 83,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 14,
            separatorBuilder: (_, __) =>
                const SizedBox(width: 9),
            itemBuilder: (context, index) {
              final date = DateTime.now().add(
                Duration(days: index - 3),
              );

              final selected = _isSameDay(date, _selectedDate);

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedDate = date;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 61,
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF5558D9)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF5558D9)
                          : const Color(0xFFE9EAF2),
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF5558D9)
                                  .withOpacity(0.18),
                              blurRadius: 12,
                              offset: const Offset(0, 5),
                            ),
                          ]
                        : [],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _weekday(date),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white70
                              : const Color(0xFF9296A9),
                        ),
                      ),

                      const SizedBox(height: 7),

                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF292D48),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF5558D9),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF252842),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;

    setState(() {
      _selectedDate = picked;
    });
  }

  // =============================================================
  // TOOLBAR
  // =============================================================

  Widget _buildAppointmentToolbar() {
    final filters = [
      'All',
      'Pending',
      'Confirmed',
      'Completed',
      'Cancelled',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Appointments list',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF252842),
                ),
              ),
            ),

            ElevatedButton.icon(
              onPressed: _openCreateAppointment,
              icon: const Icon(
                Icons.add_rounded,
                size: 18,
              ),
              label: const Text('New booking'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5558D9),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        SizedBox(
          height: 39,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: filters.length,
            separatorBuilder: (_, __) =>
                const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final filter = filters[index];
              final selected = _selectedFilter == filter;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedFilter = filter;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFF5558D9)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: selected
                          ? const Color(0xFF5558D9)
                          : const Color(0xFFE8E9F0),
                    ),
                  ),
                  child: Text(
                    filter,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? Colors.white
                          : const Color(0xFF747991),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // =============================================================
  // APPOINTMENT LIST
  // =============================================================

  Widget _buildAppointmentList(
    List<AppointmentModel> appointments,
    bool isWide,
    List<InvoiceModel> invoices,
  ) {
    return Column(
      children: [
        for (final appointment in appointments) ...[
          _AppointmentCard(
            appointment: appointment,
            invoice: _invoiceForAppointment(invoices, appointment.id),
            onTap: () {
              Navigator.pushNamed(
                context,
                AppRoutes.appointmentDetails,
                arguments: appointment,
              );
            },
            onStatusChanged: (status) async {
              final success = await context
                  .read<AppointmentProvider>()
                  .updateAppointmentStatus(
                    appointmentId: appointment.id,
                    status: status,
                  );

              if (!mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? 'Appointment status updated.'
                        : context
                                .read<AppointmentProvider>()
                                .errorMessage ??
                            'Unable to update appointment.',
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  InvoiceModel? _invoiceForAppointment(List<InvoiceModel> invoices, String appointmentId) {
    for (final invoice in invoices) {
      if (invoice.appointmentId == appointmentId) return invoice;
    }
    return null;
  }

  List<AppointmentModel> _filteredAppointments(
    AppointmentProvider provider,
  ) {
    var items = provider.appointments.where((appointment) {
      return _isSameDay(appointment.startAt, _selectedDate);
    }).toList();

    if (_selectedFilter != 'All') {
      final status = _selectedFilter.toLowerCase();

      items = items.where((appointment) {
        return appointment.status.name.toLowerCase() == status;
      }).toList();
    }

    items.sort(
      (a, b) => a.startAt.compareTo(b.startAt),
    );

    return items;
  }

  // =============================================================
  // CREATE APPOINTMENT
  // =============================================================

  void _openCreateAppointment() {
    Navigator.pushNamed(
      context,
      AppRoutes.addAppointment,
    );
  }

  // =============================================================
  // DATE HELPERS
  // =============================================================

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year &&
        a.month == b.month &&
        a.day == b.day;
  }

  String _weekday(DateTime date) {
    const days = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];

    return days[date.weekday - 1];
  }

  String _formatFullDate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

// ===============================================================
// STAT CARD DATA
// ===============================================================

class _StatData {
  final String title;
  final int value;
  final IconData icon;
  final Color color;
  final Color background;

  const _StatData({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
  });
}

// ===============================================================
// STAT CARD
// ===============================================================

class _StatCard extends StatelessWidget {
  final _StatData data;

  const _StatCard({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFEDEEF4),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF252842).withOpacity(0.025),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: data.background,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              data.icon,
              color: data.color,
              size: 22,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data.title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF85899E),
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  '${data.value}',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF252842),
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

// ===============================================================
// APPOINTMENT CARD
// ===============================================================

class _AppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;
  final InvoiceModel? invoice;
  final VoidCallback onTap;
  final ValueChanged<AppointmentStatus> onStatusChanged;

  const _AppointmentCard({
    required this.appointment,
    this.invoice,
    required this.onTap,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final status = _statusStyle(appointment.status);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFEDEEF4),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF252842).withOpacity(0.025),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 53,
                height: 53,
                decoration: BoxDecoration(
                  color: const Color(0xFFECEBFF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Color(0xFF5558D9),
                  size: 28,
                ),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.patientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF252842),
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      appointment.patientPhone,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF898DA0),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: status.background,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  status.label,
                  style: TextStyle(
                    color: status.foreground,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Divider(
            height: 1,
            color: Color(0xFFF0F0F5),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: _AppointmentInfo(
                  icon: Icons.medical_services_outlined,
                  label: 'Treatment',
                  value: appointment.treatmentName,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: _AppointmentInfo(
                  icon: Icons.person_outline_rounded,
                  label: 'Doctor',
                  value: appointment.doctorName,
                ),
              ),
            ],
          ),

          if (invoice != null && invoice!.items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8FC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE9EBF3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('BILLED ITEMS', style: TextStyle(fontSize: 9, letterSpacing: .7, color: Color(0xFF9296A8), fontWeight: FontWeight.w900)),
                  const SizedBox(height: 7),
                  for (final item in invoice!.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('${item.description}  ·  ${item.itemType.toUpperCase()}  ·  Qty ${item.quantity}', style: const TextStyle(fontSize: 11, color: Color(0xFF343750), fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(width: 8),
                          Text('₹${item.total.toStringAsFixed(2)}', style: const TextStyle(fontSize: 11, color: Color(0xFF343750), fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: _AppointmentInfo(
                  icon: Icons.access_time_rounded,
                  label: 'Time',
                  value: _formatTime(appointment.startAt),
                ),
              ),

              Expanded(
                child: _AppointmentInfo(
                  icon: Icons.timelapse_rounded,
                  label: 'Duration',
                  value: '${appointment.durationMinutes} min',
                ),
              ),

              Expanded(
                child: _AppointmentInfo(
                  icon: Icons.currency_rupee_rounded,
                  label: 'Fee',
                  value: appointment.price.toStringAsFixed(0),
                ),
              ),
            ],
          ),

          if (invoice != null) ...[
            const SizedBox(height: 13),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F7FC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    invoice!.calculatedStatus == InvoiceStatus.paid
                        ? Icons.check_circle_rounded
                        : Icons.payments_outlined,
                    size: 17,
                    color: invoice!.calculatedStatus == InvoiceStatus.paid
                        ? const Color(0xFF159B78)
                        : const Color(0xFF5558D9),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      invoice!.calculatedStatus == InvoiceStatus.paid
                          ? 'Paid'
                          : invoice!.calculatedStatus == InvoiceStatus.partiallyPaid
                              ? 'Partially paid'
                              : 'Unpaid',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    'Paid ₹${invoice!.totalPaid.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF159B78)),
                  ),
                  if (invoice!.balanceDue > 0) ...[
                    const SizedBox(width: 9),
                    Text(
                      'Due ₹${invoice!.balanceDue.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFD08A2E)),
                    ),
                  ],
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 9),
            const Align(
              alignment: Alignment.centerRight,
              child: Text('Payment: Not invoiced', style: TextStyle(fontSize: 10, color: Color(0xFF9297A8))),
            ),
          ],

          if (appointment.reason.isNotEmpty) ...[
            const SizedBox(height: 13),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F7FB),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                appointment.reason,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF73778D),
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: Text(
                  _formatDate(appointment.startAt),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9296A8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              if (appointment.status == AppointmentStatus.pending)
                _ActionButton(
                  label: 'Confirm',
                  color: const Color(0xFF179C78),
                  onTap: () {
                    onStatusChanged(
                      AppointmentStatus.confirmed,
                    );
                  },
                ),

              if (appointment.status == AppointmentStatus.confirmed)
                _ActionButton(
                  label: 'Complete',
                  color: const Color(0xFF5558D9),
                  onTap: () {
                    onStatusChanged(
                      AppointmentStatus.completed,
                    );
                  },
                ),

              if (appointment.status == AppointmentStatus.pending ||
                  appointment.status == AppointmentStatus.confirmed) ...[
                const SizedBox(width: 8),

                PopupMenuButton<AppointmentStatus>(
                  tooltip: 'More actions',
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: Color(0xFF85899E),
                  ),
                  onSelected: onStatusChanged,
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: AppointmentStatus.cancelled,
                      child: Text('Cancel appointment'),
                    ),
                    const PopupMenuItem(
                      value: AppointmentStatus.noShow,
                      child: Text('Mark as no-show'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
        ),
      ),
    );
  }

  static String _formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  static String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static _StatusStyle _statusStyle(AppointmentStatus status) {
    switch (status) {
      case AppointmentStatus.pending:
        return const _StatusStyle(
          'Pending',
          Color(0xFFFFF3E1),
          Color(0xFFD88C24),
        );

      case AppointmentStatus.confirmed:
        return const _StatusStyle(
          'Confirmed',
          Color(0xFFE4F7F0),
          Color(0xFF179C78),
        );

      case AppointmentStatus.completed:
        return const _StatusStyle(
          'Completed',
          Color(0xFFE8F1FF),
          Color(0xFF4387D9),
        );

      case AppointmentStatus.cancelled:
        return const _StatusStyle(
          'Cancelled',
          Color(0xFFFFEAEA),
          Color(0xFFD85C5C),
        );

      case AppointmentStatus.noShow:
        return const _StatusStyle(
          'No-show',
          Color(0xFFF0EDF5),
          Color(0xFF777087),
        );

      case AppointmentStatus.postponed:
        return const _StatusStyle(
          'Postponed',
          Color(0xFFFFF0E5),
          Color(0xFFCC7832),
        );
    }
  }
}

class _StatusStyle {
  final String label;
  final Color background;
  final Color foreground;

  const _StatusStyle(
    this.label,
    this.background,
    this.foreground,
  );
}

// ===============================================================
// APPOINTMENT INFORMATION
// ===============================================================

class _AppointmentInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _AppointmentInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 15,
          color: const Color(0xFF7779D9),
        ),

        const SizedBox(width: 6),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF9699AA),
                ),
              ),

              const SizedBox(height: 4),

              Text(
                value,
                maxLines: 3,
                overflow: TextOverflow.fade,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF343750),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ===============================================================
// ACTION BUTTON
// ===============================================================

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: color.withOpacity(0.09),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ),
    );
  }
}

// ===============================================================
// EMPTY STATE
// ===============================================================

class _EmptyState extends StatelessWidget {
  final DateTime date;
  final VoidCallback onCreate;

  const _EmptyState({
    required this.date,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 42,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFEDEEF4),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 75,
            height: 75,
            decoration: const BoxDecoration(
              color: Color(0xFFECEBFF),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_busy_rounded,
              size: 35,
              color: Color(0xFF5558D9),
            ),
          ),

          const SizedBox(height: 17),

          const Text(
            'No appointments found',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF252842),
            ),
          ),

          const SizedBox(height: 7),

          Text(
            'There are no matching appointments for '
            '${date.day}/${date.month}/${date.year}.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: Color(0xFF9296A9),
            ),
          ),

          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create appointment'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5558D9),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===============================================================
// LOADING STATE
// ===============================================================

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(50),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        children: [
          CircularProgressIndicator(
            color: Color(0xFF5558D9),
          ),
          SizedBox(height: 15),
          Text(
            'Loading appointments...',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF85899E),
            ),
          ),
        ],
      ),
    );
  }
}

// ===============================================================
// ERROR STATE
// ===============================================================

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 38,
            color: Color(0xFFD85C5C),
          ),
          const SizedBox(height: 12),
          const Text(
            'Unable to load appointments',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF85899E),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}
