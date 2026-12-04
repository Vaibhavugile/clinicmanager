
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/doctor_profile_model.dart';
import '../../core/services/doctor_service.dart';
import '../../providers/clinic_provider.dart';
import '../../providers/doctor_provider.dart';
import '../../providers/user_provider.dart';
import 'doctor_schedule_screen.dart';

class DoctorsScreen extends StatefulWidget {
  const DoctorsScreen({super.key});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  static const Color primary = Color(0xFF536FE0);
  static const Color ink = Color(0xFF202B45);
  static const Color muted = Color(0xFF8993A8);
  static const Color canvas = Color(0xFFF5F6FB);

  final TextEditingController _searchController =
      TextEditingController();

  String _filter = 'All';
  String? _loadedClinicId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final clinicId = context.read<ClinicProvider>().clinicId;

    if (clinicId != null && clinicId != _loadedClinicId) {
      _loadedClinicId = clinicId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<DoctorProvider>().initialize(clinicId);
        }
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final clinic = context.watch<ClinicProvider>();
    final provider = context.watch<DoctorProvider>();
    final user = context.watch<UserProvider>();

    final clinicId = clinic.clinicId;

    if (clinicId == null) {
      return const Scaffold(
        backgroundColor: canvas,
        body: Center(child: Text('Please select a clinic first.')),
      );
    }

    final doctors = provider.filteredDoctors;
    final currentUid = user.uid;

    final total = provider.doctors.length;
    final active = provider.activeDoctors;
    final inactive = provider.inactiveDoctors;
    final pending = provider.doctorsWithoutProfile;

    final visibleDoctors = doctors.where((doctor) {
      final role = doctor.role.toLowerCase();

      if (_filter == 'Active') {
        return doctor.hasProfessionalProfile && doctor.isActive;
      }
      if (_filter == 'Inactive') {
        return doctor.hasProfessionalProfile && !doctor.isActive;
      }
      if (_filter == 'Pending') {
        return !doctor.hasProfessionalProfile;
      }
      return role == 'doctor' ||
          doctor.isClinicOwner ||
          doctor.hasProfessionalProfile;
    }).toList();

    return Scaffold(
      backgroundColor: canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 34 : 19,
                    vertical: 22,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildTopBar(context, clinic),
                      const SizedBox(height: 25),
                      _buildHero(total, active, pending),
                      const SizedBox(height: 22),
                      _buildStats(
                        total,
                        active,
                        inactive,
                        pending,
                        wide,
                      ),
                      const SizedBox(height: 28),
                      _buildDirectoryHeading(),
                      const SizedBox(height: 15),
                      _buildSearchAndFilters(),
                      const SizedBox(height: 18),
                      if (provider.isLoading && total == 0)
                        _buildLoading()
                      else if (provider.errorMessage != null && total == 0)
                        _buildError(provider)
                      else if (visibleDoctors.isEmpty)
                        _buildEmptyState()
                      else
                        _buildDoctorGrid(
                          visibleDoctors,
                          clinicId,
                          currentUid,
                          wide,
                        ),
                      const SizedBox(height: 25),
                      _buildInvitationInfo(),
                      const SizedBox(height: 25),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    ClinicProvider clinic,
  ) {
    return Row(
      children: [
        Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7189ED), Color(0xFF465FCB)],
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: primary.withOpacity(.22),
                blurRadius: 15,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.medical_services_rounded,
            color: Colors.white,
            size: 21,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ClinicOS',
              style: TextStyle(
                color: ink,
                fontWeight: FontWeight.w900,
                fontSize: 16,
                letterSpacing: -.5,
              ),
            ),
            Text(
              clinic.clinicName ?? 'Clinic workspace',
              style: const TextStyle(
                color: muted,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE8EAF2)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.people_alt_outlined,
                size: 15,
                color: primary,
              ),
              const SizedBox(width: 7),
              Text(
                clinic.role ?? 'Team',
                style: const TextStyle(
                  color: ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHero(int total, int active, int pending) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE8EDFF),
            Color(0xFFF0F1FF),
            Color(0xFFE7F4F4),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(.9)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -8,
            top: -12,
            child: Icon(
              Icons.health_and_safety_rounded,
              size: 125,
              color: primary.withOpacity(.07),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.8),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 13,
                      color: primary,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'CLINICAL TEAM MANAGEMENT',
                      style: TextStyle(
                        color: primary,
                        fontSize: 9,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 19),
              const Text(
                'Your people.\nYour practice.',
                style: TextStyle(
                  color: ink,
                  fontSize: 30,
                  height: 1.12,
                  letterSpacing: -1.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 9),
              const Text(
                'One place to manage doctors, professional profiles and availability.',
                style: TextStyle(
                  color: Color(0xFF707D98),
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 19),
              Wrap(
                spacing: 9,
                runSpacing: 8,
                children: [
                  _heroPill(
                    Icons.groups_rounded,
                    '$total team members',
                  ),
                  _heroPill(
                    Icons.verified_rounded,
                    '$active active',
                  ),
                  _heroPill(
                    Icons.pending_actions_rounded,
                    '$pending pending',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.82),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: primary),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: ink,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(
    int total,
    int active,
    int inactive,
    int pending,
    bool wide,
  ) {
    final items = [
      _StatData(
        'Total doctors',
        total,
        Icons.groups_rounded,
        const Color(0xFF536FE0),
        const Color(0xFFEDF0FF),
      ),
      _StatData(
        'Active',
        active,
        Icons.verified_rounded,
        const Color(0xFF219B80),
        const Color(0xFFE8F7F2),
      ),
      _StatData(
        'Inactive',
        inactive,
        Icons.pause_circle_rounded,
        const Color(0xFFD49A47),
        const Color(0xFFFFF5E7),
      ),
      _StatData(
        'Profile pending',
        pending,
        Icons.assignment_late_rounded,
        const Color(0xFF9A73D6),
        const Color(0xFFF3EDFF),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 800
            ? 4
            : constraints.maxWidth > 430
                ? 2
                : 2;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 112,
          ),
          itemBuilder: (context, index) {
            final item = items[index];

            return Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: const Color(0xFFEAECF3),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF25365D)
                        .withOpacity(.035),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    height: 43,
                    width: 43,
                    decoration: BoxDecoration(
                      color: item.background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      item.icon,
                      color: item.color,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.value}',
                          style: const TextStyle(
                            color: ink,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.7,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDirectoryHeading() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Doctor directory',
                style: TextStyle(
                  color: ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.5,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Your clinical professionals in one view',
                style: TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF0FF),
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.shield_outlined,
                color: primary,
                size: 14,
              ),
              SizedBox(width: 6),
              Text(
                'Secure team',
                style: TextStyle(
                  color: primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchAndFilters() {
    const filters = ['All', 'Active', 'Inactive', 'Pending'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFE7EAF2)),
            boxShadow: [
              BoxShadow(
                color: ink.withOpacity(.025),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: TextField(
            controller: _searchController,
            onChanged: (value) {
              context.read<DoctorProvider>().search(value);
            },
            style: const TextStyle(
              color: ink,
              fontSize: 13,
            ),
            decoration: InputDecoration(
              hintText: 'Search by doctor name, email or specialty...',
              hintStyle: const TextStyle(
                color: Color(0xFFA0A8B8),
                fontSize: 11,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: primary,
                size: 21,
              ),
              suffixIcon: _searchController.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        context.read<DoctorProvider>().clearSearch();
                        setState(() {});
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                      ),
                    ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 16,
              ),
            ),
          ),
        ),
        const SizedBox(height: 13),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filters.map((filter) {
              final selected = _filter == filter;

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => setState(() => _filter = filter),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? primary : Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: selected
                            ? primary
                            : const Color(0xFFE7EAF2),
                      ),
                    ),
                    child: Text(
                      filter,
                      style: TextStyle(
                        color: selected ? Colors.white : muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDoctorGrid(
    List<DoctorDirectoryEntry> doctors,
    String clinicId,
    String? currentUid,
    bool wide,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1050
            ? 3
            : constraints.maxWidth >= 650
                ? 2
                : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: doctors.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            mainAxisExtent: 280,
          ),
          itemBuilder: (context, index) {
            final doctor = doctors[index];

            return _DoctorCard(
              doctor: doctor,
              clinicId: clinicId,
              currentUid: currentUid,
              onEdit: () => _showEditProfile(context, doctor, clinicId),
              onSchedule: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DoctorScheduleScreen(
                      doctor: doctor,
                      clinicId: clinicId,
                    ),
                  ),
                );
              },
              onStatusChanged: (value) =>
                  _changeStatus(context, doctor, value),
            );
          },
        );
      },
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.all(50),
      child: Center(
        child: CircularProgressIndicator(color: primary),
      ),
    );
  }

  Widget _buildError(DoctorProvider provider) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            color: Color(0xFFD49A47),
            size: 35,
          ),
          const SizedBox(height: 12),
          Text(
            provider.errorMessage ?? 'Unable to load doctors.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: ink),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              final id = context.read<ClinicProvider>().clinicId;
              if (id != null) {
                provider.initialize(id);
              }
            },
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE9ECF3)),
      ),
      child: Column(
        children: [
          Container(
            height: 65,
            width: 65,
            decoration: BoxDecoration(
              color: const Color(0xFFEDF0FF),
              borderRadius: BorderRadius.circular(21),
            ),
            child: const Icon(
              Icons.person_search_rounded,
              color: primary,
              size: 31,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'No doctors found',
            style: TextStyle(
              color: ink,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try changing your search or selected filter.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvitationInfo() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF6F4),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFD8EEE8)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.link_rounded,
            color: Color(0xFF24977B),
            size: 21,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Connected to your clinic team',
                  style: TextStyle(
                    color: Color(0xFF267B68),
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Doctors appear here through your existing clinic invitation and membership process. Professional details are managed separately from their login account.',
                  style: TextStyle(
                    color: Color(0xFF628A80),
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changeStatus(
    BuildContext context,
    DoctorDirectoryEntry doctor,
    bool value,
  ) async {
    final provider = context.read<DoctorProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(value ? 'Activate doctor?' : 'Deactivate doctor?'),
        content: Text(
          value
              ? 'This will activate ${doctor.name} in the clinic directory.'
              : 'This will deactivate ${doctor.name} in the clinic directory.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final success = await provider.updateDoctorStatus(
      doctorUid: doctor.userId,
      isActive: value,
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Doctor status updated.'
              : provider.errorMessage ?? 'Unable to update status.',
        ),
      ),
    );
  }

  Future<void> _showEditProfile(
    BuildContext context,
    DoctorDirectoryEntry doctor,
    String clinicId,
  ) async {
    final existing = doctor.profile;

    final specialization = TextEditingController(
      text: existing?.specialization ?? '',
    );
    final qualification = TextEditingController(
      text: existing?.qualification ?? '',
    );
    final registration = TextEditingController(
      text: existing?.registrationNumber ?? '',
    );
    final experience = TextEditingController(
      text: '${existing?.experienceYears ?? 0}',
    );
    final fee = TextEditingController(
      text: '${existing?.consultationFee ?? 0}',
    );
    final bio = TextEditingController(
      text: existing?.bio ?? '',
    );

    final formKey = GlobalKey<FormState>();

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        bool saving = false;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * .88,
              decoration: const BoxDecoration(
                color: Color(0xFFF7F8FC),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(27),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    height: 4,
                    width: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8DCE7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(21, 20, 17, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Professional profile',
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                doctor.name,
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context, false),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Form(
                      key: formKey,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 5, 20, 25),
                        children: [
                          _formLabel('Specialization'),
                          _formField(
                            specialization,
                            'e.g. Physiotherapy',
                            Icons.medical_services_outlined,
                          ),
                          _formLabel('Qualification'),
                          _formField(
                            qualification,
                            'e.g. BPT, MPT',
                            Icons.school_outlined,
                          ),
                          _formLabel('Registration number'),
                          _formField(
                            registration,
                            'Professional registration',
                            Icons.badge_outlined,
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _formLabel('Experience (years)'),
                                    _formField(
                                      experience,
                                      'Years',
                                      Icons.work_outline_rounded,
                                      number: true,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    _formLabel('Consultation fee (₹)'),
                                    _formField(
                                      fee,
                                      'Amount',
                                      Icons.currency_rupee_rounded,
                                      number: true,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          _formLabel('Professional bio'),
                          _formField(
                            bio,
                            'Describe experience and expertise...',
                            Icons.notes_rounded,
                            maxLines: 4,
                          ),
                          const SizedBox(height: 15),
                          Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF0FF),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: const Text(
                              'Working days and timings can be managed separately from the schedule action on the doctor card.',
                              style: TextStyle(
                                color: Color(0xFF536FE0),
                                fontSize: 11,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      13,
                      20,
                      MediaQuery.of(context).viewInsets.bottom + 17,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xFFE9ECF3)),
                      ),
                    ),
                    child: SizedBox(
                      height: 50,
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: saving
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) {
                                  return;
                                }

                                final exp =
                                    int.tryParse(experience.text.trim());
                                final amount =
                                    double.tryParse(fee.text.trim());

                                if (exp == null || exp < 0 ||
                                    amount == null || amount < 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Enter valid experience and fee values.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                setSheetState(() => saving = true);

                                final profile = DoctorProfileModel(
                                  userId: doctor.userId,
                                  clinicId: clinicId,
                                  specialization:
                                      specialization.text.trim(),
                                  qualification: qualification.text.trim(),
                                  registrationNumber:
                                      registration.text.trim(),
                                  experienceYears: exp,
                                  bio: bio.text.trim(),
                                  consultationFee: amount,
                                  branchIds: existing?.branchIds ?? [],
                                  treatmentIds: existing?.treatmentIds ?? [],
                                  weeklySchedule:
                                      existing?.weeklySchedule ?? {},
                                  isActive: existing?.isActive ?? true,
                                  createdAt: existing?.createdAt,
                                  createdBy: existing?.createdBy,
                                  updatedBy: existing?.updatedBy,
                                );

                                final success = await sheetContext
                                    .read<DoctorProvider>()
                                    .saveDoctorProfile(
                                      doctorUid: doctor.userId,
                                      profile: profile,
                                    );

                                if (!sheetContext.mounted) return;

                                Navigator.pop(sheetContext, success);
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: saving
                            ? const SizedBox(
                                height: 21,
                                width: 21,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Save professional profile',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    // The bottom-sheet route may still be running its reverse transition
    // after showModalBottomSheet returns. Keep the controllers alive until
    // the TextFormFields have been detached from the widget tree.
    await Future<void>.delayed(const Duration(milliseconds: 300));

    specialization.dispose();
    qualification.dispose();
    registration.dispose();
    experience.dispose();
    fee.dispose();
    bio.dispose();

    if (result == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Professional profile saved successfully.'),
        ),
      );
    }
  }

  Widget _formLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 13, bottom: 7),
      child: Text(
        label,
        style: const TextStyle(
          color: ink,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _formField(
    TextEditingController controller,
    String hint,
    IconData icon, {
    bool number = false,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      maxLines: maxLines,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'This field is required';
        }
        return null;
      },
      style: const TextStyle(
        color: ink,
        fontSize: 13,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Color(0xFFA0A8B8),
          fontSize: 11,
        ),
        prefixIcon: Icon(icon, color: primary, size: 18),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.all(14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFE7EAF2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Color(0xFFE7EAF2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: primary, width: 1.3),
        ),
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  final DoctorDirectoryEntry doctor;
  final String clinicId;
  final String? currentUid;
  final VoidCallback onEdit;
  final VoidCallback onSchedule;
  final ValueChanged<bool> onStatusChanged;

  const _DoctorCard({
    required this.doctor,
    required this.clinicId,
    required this.currentUid,
    required this.onEdit,
    required this.onSchedule,
    required this.onStatusChanged,
  });

  static const Color ink = Color(0xFF202B45);
  static const Color primary = Color(0xFF536FE0);

  @override
  Widget build(BuildContext context) {
    final profile = doctor.profile;
    final hasProfile = doctor.hasProfessionalProfile;
    final active = hasProfile && doctor.isActive;
    final isSelf = doctor.userId == currentUid;
    final isManager = context.select<ClinicProvider, bool>(
      (clinic) => clinic.isClinicOwner || clinic.isAdmin,
    );

    final canManage = isManager && !isSelf && !doctor.isClinicOwner;

    final photo = doctor.photoUrl;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFFE8EAF2)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF25365D).withOpacity(.045),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active
                          ? const Color(0xFFB9E8D9)
                          : const Color(0xFFE8EAF2),
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 25,
                    backgroundColor: const Color(0xFFEDF0FF),
                    backgroundImage:
                        photo != null && photo.isNotEmpty
                            ? NetworkImage(photo)
                            : null,
                    child: photo == null || photo.isEmpty
                        ? const Icon(
                            Icons.person_rounded,
                            color: primary,
                            size: 25,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doctor.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        doctor.isClinicOwner
                            ? 'Clinic owner • Doctor profile'
                            : 'Clinic doctor',
                        style: const TextStyle(
                          color: Color(0xFF8993A8),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                _statusBadge(hasProfile, active),
              ],
            ),
            const SizedBox(height: 17),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F8FC),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _detailRow(
                    Icons.medical_information_outlined,
                    hasProfile && profile!.specialization.isNotEmpty
                        ? profile.specialization
                        : 'Specialization not added',
                  ),
                  const SizedBox(height: 9),
                  _detailRow(
                    Icons.school_outlined,
                    hasProfile && profile!.qualification.isNotEmpty
                        ? profile.qualification
                        : 'Qualification not added',
                  ),
                  const SizedBox(height: 9),
                  _detailRow(
                    Icons.mail_outline_rounded,
                    doctor.email.isEmpty ? 'No email available' : doctor.email,
                  ),
                  if (doctor.phoneNumber.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    _detailRow(
                      Icons.phone_outlined,
                      doctor.phoneNumber,
                    ),
                  ],
                ],
              ),
            ),
            const Spacer(),
            if (hasProfile)
              Row(
                children: [
                  _miniInfo(
                    Icons.work_history_outlined,
                    '${profile!.experienceYears} yrs',
                  ),
                  const SizedBox(width: 12),
                  _miniInfo(
                    Icons.currency_rupee_rounded,
                    profile!.consultationFee.toStringAsFixed(0),
                  ),
                ],
              )
            else
              const Text(
                'Complete professional profile to configure services and schedule.',
                maxLines: 2,
                style: TextStyle(
                  color: Color(0xFF9A73D6),
                  fontSize: 10,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            const SizedBox(height: 13),
            Row(
              children: [
                Expanded(
                  child: _actionButton(
                    icon: Icons.edit_outlined,
                    label: hasProfile
                        ? 'Edit profile'
                        : doctor.isClinicOwner
                            ? 'Set up doctor profile'
                            : 'Add details',
                    background: const Color(0xFFEDF0FF),
                    foreground: primary,
                    onTap: onEdit,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _actionButton(
                    icon: Icons.calendar_month_rounded,
                    label: 'Schedule',
                    background: const Color(0xFFE9F6F2),
                    foreground: const Color(0xFF24977B),
                    onTap: onSchedule,
                  ),
                ),
                if (canManage) ...[
                  const SizedBox(width: 3),
                  PopupMenuButton<String>(
                    tooltip: 'More actions',
                    icon: const Icon(
                      Icons.more_vert_rounded,
                      color: Color(0xFF8993A8),
                    ),
                    onSelected: (value) {
                      if (value == 'activate') {
                        onStatusChanged(true);
                      } else if (value == 'deactivate') {
                        onStatusChanged(false);
                      }
                    },
                    itemBuilder: (context) => [
                      if (!active)
                        const PopupMenuItem(
                          value: 'activate',
                          child: Text('Activate doctor'),
                        ),
                      if (active)
                        const PopupMenuItem(
                          value: 'deactivate',
                          child: Text('Deactivate doctor'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(bool hasProfile, bool active) {
    final color = !hasProfile
        ? const Color(0xFF9A73D6)
        : active
            ? const Color(0xFF219B80)
            : const Color(0xFFD49A47);

    final background = !hasProfile
        ? const Color(0xFFF3EDFF)
        : active
            ? const Color(0xFFE8F7F2)
            : const Color(0xFFFFF5E7);

    final label = !hasProfile
        ? 'Pending'
        : active
            ? 'Active'
            : 'Inactive';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 6,
            width: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(
          icon,
          size: 14,
          color: const Color(0xFF8792A8),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF66728A),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniInfo(IconData icon, String text) {
    return Row(
      children: [
        Icon(
          icon,
          size: 13,
          color: const Color(0xFF8993A8),
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: Color(0xFF65718A),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color background,
    required Color foreground,
    required VoidCallback onTap,
  }) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 7,
            vertical: 11,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: foreground),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatData {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final Color background;

  const _StatData(
    this.label,
    this.value,
    this.icon,
    this.color,
    this.background,
  );
}
