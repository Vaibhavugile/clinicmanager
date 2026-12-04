import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../providers/clinic_provider.dart';
import '../../providers/user_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../providers/treatment_provider.dart';
import '../../providers/appointment_provider.dart';
import '../../providers/auth_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _loadedScope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final clinic = context.read<ClinicProvider>();
    final clinicId = clinic.clinicId;
    if (clinicId == null || clinicId.isEmpty) return;

    // Re-initialize when the active branch changes as well as the clinic.
    final scope = '$clinicId::${clinic.branchId ?? ''}';
    if (_loadedScope == scope) return;
    _loadedScope = scope;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<DoctorProvider>().initialize(clinicId);
      context.read<TreatmentProvider>().initialize(clinicId);
      context.read<AppointmentProvider>().initialize(
            clinicId: clinicId,
            branchId: clinic.branchId,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final clinic = context.watch<ClinicProvider>();
    final user = context.watch<UserProvider>();
    final doctors = context.watch<DoctorProvider>();
    final treatments = context.watch<TreatmentProvider>();
    final appointments = context.watch<AppointmentProvider>();
    final width = MediaQuery.of(context).size.width;
    final compact = width < 600;
    final name = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim().split(' ').first
        : 'there';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FC),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = constraints.maxWidth >= 1200
                ? 34.0
                : constraints.maxWidth >= 700
                    ? 26.0
                    : 18.0;

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(horizontal, 18, horizontal, 34),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TopBar(
                        branchName: clinic.branchName,
                        photoUrl: user.photoUrl,
                      ),
                      const SizedBox(height: 24),
                      _HeroPanel(
                        firstName: name,
                        clinicName: clinic.clinicName,
                        date: _dateLabel(DateTime.now()),
                        appointmentCount: appointments.todayAppointments.length,
                        compact: compact,
                      ),
                      const SizedBox(height: 30),
                      _SectionTitle(
                        title: 'Clinic at a glance',
                        subtitle: 'Your operations, all in one place',
                      ),
                      const SizedBox(height: 14),
                      _StatsGrid(
                        compact: compact,
                        appointments: appointments,
                        doctors: doctors,
                        treatments: treatments,
                        branchCount: clinic.branches.length,
                      ),
                      const SizedBox(height: 30),
                      _SectionTitle(
                        title: 'Quick actions',
                        subtitle: 'Jump straight into your daily work',
                      ),
                      const SizedBox(height: 14),
                      _QuickActions(compact: compact),
                      const SizedBox(height: 30),
                      _SectionTitle(
                        title: "Today's schedule",
                        subtitle: 'A quick look at the appointments ahead',
                        actionLabel: 'View schedule',
                        onAction: () => Navigator.pushNamed(
                          context,
                          AppRoutes.appointments,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _SchedulePanel(provider: appointments),
                      const SizedBox(height: 30),
                      _SectionTitle(
                        title: 'Clinic workspace',
                        subtitle: 'The tools that keep your clinic moving',
                      ),
                      const SizedBox(height: 14),
                      _WorkspaceGrid(compact: compact),
                      const SizedBox(height: 24),
                      _ClinicSummary(
                        clinicName: clinic.clinicName,
                        branchName: clinic.branchName,
                        role: clinic.role,
                        branchCount: clinic.branches.length,
                      ),
                      const SizedBox(height: 24),
                      const Center(
                        child: Text(
                          'CLINICOS  •  CARE, CONNECTED.',
                          style: TextStyle(
                            color: Color(0xFF9AA3B7),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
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
}

class _TopBar extends StatelessWidget {
  final String? branchName;
  final String? photoUrl;

  const _TopBar({this.branchName, this.photoUrl});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF5367E8), Color(0xFF7D8CF4)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF5367E8).withOpacity(.22),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: const Icon(Icons.health_and_safety_rounded,
              color: Colors.white, size: 25),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ClinicOS',
                style: TextStyle(
                  color: Color(0xFF18213B),
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.8,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'CLINIC MANAGEMENT',
                style: TextStyle(
                  color: Color(0xFF8D97AC),
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.35,
                ),
              ),
            ],
          ),
        ),
        if (branchName != null && branchName!.trim().isNotEmpty)
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFE8ECF4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on_rounded,
                      color: Color(0xFF5367E8), size: 15),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      branchName!,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF4C5872),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (photoUrl != null && photoUrl!.isNotEmpty) ...[
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 21,
            backgroundColor: const Color(0xFFE8ECFF),
            backgroundImage: NetworkImage(photoUrl!),
            onBackgroundImageError: (_, __) {},
          ),
        ],
        const SizedBox(width: 6),
        PopupMenuButton<String>(
          tooltip: 'Account options',
          onSelected: (value) {
            if (value == 'logout') {
              _confirmLogout(context);
            }
          },
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          itemBuilder: (context) => const [
            PopupMenuItem<String>(
              value: 'logout',
              child: Row(
                children: [
                  Icon(Icons.logout_rounded, color: Color(0xFFE05252), size: 19),
                  SizedBox(width: 10),
                  Text(
                    'Log out',
                    style: TextStyle(
                      color: Color(0xFF30384D),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: const Color(0xFFE8ECF4)),
            ),
            child: const Icon(
              Icons.more_horiz_rounded,
              color: Color(0xFF53617B),
              size: 23,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Log out?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text('Are you sure you want to log out of ClinicOS?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE05252),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.logout_rounded, size: 17),
            label: const Text('Log out'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !context.mounted) return;

    try {
      await context.read<AuthProvider>().logout();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to log out. Please try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

class _HeroPanel extends StatelessWidget {
  final String firstName;
  final String? clinicName;
  final String date;
  final int appointmentCount;
  final bool compact;

  const _HeroPanel({
    required this.firstName,
    required this.clinicName,
    required this.date,
    required this.appointmentCount,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 22 : 30),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF17264B), Color(0xFF293F78), Color(0xFF5367C8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF263B78).withOpacity(.20),
            blurRadius: 28,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -38,
            child: Container(
              width: 175,
              height: 175,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(.08), width: 25),
              ),
            ),
          ),
          Positioned(
            right: 48,
            bottom: -90,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(.045),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.12),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white.withOpacity(.12)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.wb_sunny_rounded,
                              size: 13, color: Color(0xFFFFD58A)),
                          SizedBox(width: 7),
                          Text(
                            'YOUR CLINIC OVERVIEW',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 17),
                    Text(
                      'Good day, $firstName',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 25 : 32,
                        height: 1.12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      clinicName?.trim().isNotEmpty == true
                          ? clinicName!
                          : 'Welcome to your clinic workspace',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFD7DDF2),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            size: 13, color: Color(0xFFBFC9F5)),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            date,
                            style: const TextStyle(
                              color: Color(0xFFCFD7F4),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!compact) ...[
                const SizedBox(width: 20),
                Container(
                  width: 116,
                  height: 116,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.09),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withOpacity(.14)),
                  ),
                  child: const Icon(Icons.medical_services_rounded,
                      color: Colors.white, size: 58),
                ),
              ],
            ],
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.event_available_rounded,
                      color: Color(0xFF9FE5D0), size: 15),
                  const SizedBox(width: 6),
                  Text(
                    '$appointmentCount today',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _SectionTitle({
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF1D2944),
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.55,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF8A95AA),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF5367E8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            ),
            child: Text(
              actionLabel!,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
            ),
          ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final bool compact;
  final dynamic appointments;
  final dynamic doctors;
  final dynamic treatments;
  final int branchCount;

  const _StatsGrid({
    required this.compact,
    required this.appointments,
    required this.doctors,
    required this.treatments,
    required this.branchCount,
  });

  @override
  Widget build(BuildContext context) {
    final stats = [
      _StatData('Appointments', '${appointments.totalAppointments}',
          '${appointments.todayAppointments.length} scheduled today',
          Icons.calendar_month_rounded, const Color(0xFF5367E8),
          const Color(0xFFEEF0FF), AppRoutes.appointments),
      _StatData('Doctors', '${doctors.totalDoctors}',
          '${doctors.activeDoctors} active professionals',
          Icons.medical_services_rounded, const Color(0xFF159B78),
          const Color(0xFFE8F8F2), AppRoutes.doctors),
      _StatData('Treatments', '${treatments.totalTreatments}',
          '${treatments.activeTreatments.length} currently active',
          Icons.spa_rounded, const Color(0xFFD28A31),
          const Color(0xFFFFF4E5), AppRoutes.treatments),
      _StatData('Branches', '$branchCount', 'Clinic locations',
          Icons.apartment_rounded, const Color(0xFF3986CF),
          const Color(0xFFEAF4FF), null),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050
            ? 4
            : constraints.maxWidth >= 560
                ? 2
                : 2;
        final ratio = compact ? 1.38 : 1.9;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stats.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: ratio,
          ),
          itemBuilder: (context, index) {
            final item = stats[index];
            return _StatCard(
              data: item,
              onTap: item.route == null
                  ? null
                  : () => Navigator.pushNamed(context, item.route!),
            );
          },
        );
      },
    );
  }
}

class _StatData {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color tint;
  final String? route;

  const _StatData(this.title, this.value, this.subtitle, this.icon,
      this.color, this.tint, this.route);
}

class _StatCard extends StatelessWidget {
  final _StatData data;
  final VoidCallback? onTap;

  const _StatCard({required this.data, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(21),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: const Color(0xFFE9EDF5)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF24345B).withOpacity(.025),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 37,
                    height: 37,
                    decoration: BoxDecoration(
                      color: data.tint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(data.icon, color: data.color, size: 19),
                  ),
                  const Spacer(),
                  if (onTap != null)
                    const Icon(Icons.arrow_outward_rounded,
                        size: 15, color: Color(0xFFADB6C8)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.value,
                    style: const TextStyle(
                      color: Color(0xFF1C2944),
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.8,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    data.title,
                    style: const TextStyle(
                      color: Color(0xFF4C5871),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    data.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF98A1B3),
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final bool compact;
  const _QuickActions({required this.compact});

  @override
  Widget build(BuildContext context) {
    final items = [
      _ActionData('New appointment', 'Create a patient booking',
          Icons.add_circle_outline_rounded, const Color(0xFF5367E8),
          const Color(0xFFEEF0FF), AppRoutes.addAppointment),
      _ActionData('Patients', 'Patient records and profiles',
          Icons.people_alt_rounded, const Color(0xFF3986CF),
          const Color(0xFFEAF4FF), AppRoutes.patients),
      _ActionData('Billing', 'Invoices and payments',
          Icons.receipt_long_rounded, const Color(0xFF159B78),
          const Color(0xFFE8F8F2), AppRoutes.billing),
      _ActionData('Manage doctors', 'Profiles and schedules',
          Icons.medical_services_rounded, const Color(0xFF9A70D6),
          const Color(0xFFF3EDFF), AppRoutes.doctors),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 560
                ? 2
                : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 11,
            mainAxisSpacing: 11,
            mainAxisExtent: 86,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return _ActionCard(
              data: item,
              onTap: () => Navigator.pushNamed(context, item.route),
            );
          },
        );
      },
    );
  }
}

class _ActionData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color tint;
  final String route;

  const _ActionData(this.title, this.subtitle, this.icon, this.color,
      this.tint, this.route);
}

class _ActionCard extends StatelessWidget {
  final _ActionData data;
  final VoidCallback onTap;
  const _ActionCard({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE9EDF5)),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: data.tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(data.icon, color: data.color, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF293550),
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        )),
                    const SizedBox(height: 4),
                    Text(data.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF98A1B3),
                          fontSize: 9,
                          fontWeight: FontWeight.w500,
                        )),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded,
                  color: Color(0xFFB1BACB), size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _SchedulePanel extends StatelessWidget {
  final AppointmentProvider provider;
  const _SchedulePanel({required this.provider});

  @override
  Widget build(BuildContext context) {
    final today = provider.todayAppointments;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: const Color(0xFFE9EDF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF24345B).withOpacity(.025),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _ScheduleMetric(
                  label: "Today's appointments",
                  value: '${today.length}',
                  icon: Icons.today_rounded,
                  color: const Color(0xFF5367E8),
                ),
              ),
              Container(width: 1, height: 43, color: const Color(0xFFEDF0F6)),
              Expanded(
                child: _ScheduleMetric(
                  label: 'Upcoming bookings',
                  value: '${provider.upcomingAppointments.length}',
                  icon: Icons.upcoming_rounded,
                  color: const Color(0xFF159B78),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          const Divider(height: 1, color: Color(0xFFEDF0F6)),
          const SizedBox(height: 15),
          if (provider.isLoading && provider.appointments.isEmpty)
            const Padding(
              padding: EdgeInsets.all(22),
              child: CircularProgressIndicator(color: Color(0xFF5367E8)),
            )
          else if (provider.errorMessage != null && provider.appointments.isEmpty)
            const _ScheduleEmpty(
              icon: Icons.cloud_off_rounded,
              title: 'Schedule unavailable',
              subtitle: 'Please check your connection and try again.',
            )
          else if (today.isEmpty)
            const _ScheduleEmpty(
              icon: Icons.event_available_rounded,
              title: 'Your day is clear',
              subtitle: 'No appointments are scheduled for today.',
            )
          else
            Column(
              children: today.take(5).map((appointment) {
                return _AppointmentTile(
                  patient: appointment.patientName,
                  treatment: appointment.treatmentName,
                  doctor: appointment.doctorName,
                  time: _timeLabel(appointment.startAt),
                  status: appointment.status.name,
                );
              }).toList(),
            ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.appointments,
              ),
              icon: const Icon(Icons.calendar_month_rounded, size: 16),
              label: const Text('Open appointment schedule'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF5367E8),
                side: const BorderSide(color: Color(0xFFDCE2F2)),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _ScheduleMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withOpacity(.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: const TextStyle(
                      color: Color(0xFF1D2944),
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    )),
                Text(label,
                    maxLines: 2,
                    style: const TextStyle(
                      color: Color(0xFF8D97AA),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  final String patient;
  final String treatment;
  final String doctor;
  final String time;
  final String status;

  const _AppointmentTile({
    required this.patient,
    required this.treatment,
    required this.doctor,
    required this.time,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final statusColor = normalized == 'confirmed'
        ? const Color(0xFF159B78)
        : normalized == 'completed'
            ? const Color(0xFF3986CF)
            : normalized == 'postponed'
                ? const Color(0xFFD28A31)
                : const Color(0xFF8A72C8);

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        children: [
          Container(
            width: 41,
            height: 41,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2FF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.person_rounded,
                color: Color(0xFF5367E8), size: 21),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF293550),
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$treatment  •  $doctor',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF929DB0),
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(time,
                  style: const TextStyle(
                    color: Color(0xFF35415B),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  )),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(.09),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _titleCase(status),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScheduleEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _ScheduleEmpty({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF9AA5B8), size: 30),
          const SizedBox(height: 9),
          Text(title,
              style: const TextStyle(
                color: Color(0xFF45516A),
                fontSize: 12,
                fontWeight: FontWeight.w900,
              )),
          const SizedBox(height: 4),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF9AA4B5),
                fontSize: 10,
              )),
        ],
      ),
    );
  }
}

class _WorkspaceGrid extends StatelessWidget {
  final bool compact;
  const _WorkspaceGrid({required this.compact});

  @override
  Widget build(BuildContext context) {
    final items = [
      _WorkspaceData('Appointments', 'Bookings and availability',
          Icons.calendar_month_rounded, const Color(0xFF5367E8),
          const Color(0xFFEEF0FF), AppRoutes.appointments),
      _WorkspaceData('Doctors', 'Profiles and working hours',
          Icons.medical_services_rounded, const Color(0xFF159B78),
          const Color(0xFFE8F8F2), AppRoutes.doctors),
      _WorkspaceData('Treatments', 'Services and pricing',
          Icons.spa_rounded, const Color(0xFFD28A31),
          const Color(0xFFFFF4E5), AppRoutes.treatments),
      _WorkspaceData('Team & staff', 'Roles and team access',
          Icons.groups_rounded, const Color(0xFF3986CF),
          const Color(0xFFEAF4FF), AppRoutes.staff),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 82,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return _WorkspaceTile(
              data: item,
              onTap: () => Navigator.pushNamed(context, item.route),
            );
          },
        );
      },
    );
  }
}

class _WorkspaceData {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color tint;
  final String route;

  const _WorkspaceData(this.title, this.subtitle, this.icon, this.color,
      this.tint, this.route);
}

class _WorkspaceTile extends StatelessWidget {
  final _WorkspaceData data;
  final VoidCallback onTap;

  const _WorkspaceTile({required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE9EDF5)),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: data.tint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(data.icon, color: data.color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data.title,
                        style: const TextStyle(
                          color: Color(0xFF293550),
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        )),
                    const SizedBox(height: 4),
                    Text(data.subtitle,
                        style: const TextStyle(
                          color: Color(0xFF929DB0),
                          fontSize: 9,
                          fontWeight: FontWeight.w500,
                        )),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded,
                  color: Color(0xFFB2BBCB), size: 17),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClinicSummary extends StatelessWidget {
  final String? clinicName;
  final String? branchName;
  final String? role;
  final int branchCount;

  const _ClinicSummary({
    required this.clinicName,
    required this.branchName,
    required this.role,
    required this.branchCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFE9EDF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.apartment_rounded,
                  color: Color(0xFF5367E8), size: 19),
              SizedBox(width: 9),
              Text(
                'Clinic information',
                style: TextStyle(
                  color: Color(0xFF293550),
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoLine(label: 'Clinic', value: clinicName ?? 'Not selected'),
          const SizedBox(height: 12),
          _InfoLine(label: 'Current branch', value: branchName ?? 'Not selected'),
          const SizedBox(height: 12),
          _InfoLine(label: 'Your role', value: _titleCase(role ?? 'Member')),
          const SizedBox(height: 12),
          _InfoLine(label: 'Total branches', value: '$branchCount'),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(label,
              style: const TextStyle(
                color: Color(0xFF929DB0),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              )),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF46526B),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

String _dateLabel(DateTime date) {
  const days = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday'
  ];
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];
  return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
}

String _timeLabel(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${date.hour >= 12 ? 'PM' : 'AM'}';
}

String _titleCase(String value) {
  if (value.isEmpty) return value;
  final spaced = value.replaceAllMapped(
    RegExp(r'([a-z])([A-Z])'),
    (match) => '${match[1]} ${match[2]}',
  ).replaceAll('_', ' ');
  return spaced[0].toUpperCase() + spaced.substring(1);
}
