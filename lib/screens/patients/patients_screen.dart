
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/models/patient_model.dart';
import '../../providers/clinic_provider.dart';
import '../../providers/patient_provider.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  bool _showInactive = false;
  bool _initialized = false;

  static const Color _primary = Color(0xFF6257D9);
  static const Color _background = Color(0xFFF6F7FB);
  static const Color _textDark = Color(0xFF20243A);
  static const Color _textMuted = Color(0xFF85899B);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    final clinicId = context.read<ClinicProvider>().clinicId;

    if (clinicId != null && clinicId.isNotEmpty) {
      context.read<PatientProvider>().initialize(clinicId);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PatientProvider>();

    final patients = provider.filteredPatients.where((patient) {
      return _showInactive
          ? !patient.isActive
          : patient.isActive;
    }).toList();

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: RefreshIndicator(
          color: _primary,
          onRefresh: provider.refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildHeader(context),
                    const SizedBox(height: 25),
                    _buildHero(provider),
                    const SizedBox(height: 22),
                    _buildStats(provider),
                    const SizedBox(height: 28),
                    _buildDirectoryHeader(),
                    const SizedBox(height: 15),
                    _buildSearch(provider),
                    const SizedBox(height: 14),
                    _buildFilters(),
                    const SizedBox(height: 20),
                    _buildPatientList(provider, patients),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =============================================================
  // NAVIGATION HELPERS
  // =============================================================

  void _openPatientDetails(PatientModel patient) {
    Navigator.pushNamed(
      context,
      AppRoutes.patientDetails,
      arguments: patient,
    );
  }

  void _openEditPatient(PatientModel patient) {
    Navigator.pushNamed(
      context,
      AppRoutes.editPatient,
      arguments: patient,
    );
  }

  void _openAddPatient() {
    Navigator.pushNamed(
      context,
      AppRoutes.addPatient,
    );
  }

  // =============================================================
  // HEADER
  // =============================================================

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: _textDark,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 13),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Patient Management',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: _textDark,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Manage your clinic patients',
                style: TextStyle(
                  fontSize: 12,
                  color: _textMuted,
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.people_alt_outlined,
            color: _primary,
          ),
        ),
      ],
    );
  }

  // =============================================================
  // HERO
  // =============================================================

  Widget _buildHero(PatientProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF6257D9),
            Color(0xFF8175EC),
            Color(0xFF9A8CF1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _primary.withOpacity(0.20),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -20,
            child: Icon(
              Icons.people_alt_rounded,
              size: 125,
              color: Colors.white.withOpacity(0.09),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.17),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'CLINIC DIRECTORY',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Every patient,\none organized place.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${provider.totalPatients} patient records in your clinic',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.82),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 21),
              SizedBox(
                height: 44,
                child: ElevatedButton.icon(
                  onPressed: _openAddPatient,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                    ),
                  ),
                  icon: const Icon(
                    Icons.add_rounded,
                    size: 19,
                  ),
                  label: const Text(
                    'Add New Patient',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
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

  Widget _buildStats(PatientProvider provider) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            title: 'Total Patients',
            value: provider.totalPatients.toString(),
            icon: Icons.people_alt_outlined,
            color: _primary,
            background: const Color(0xFFEDEBFF),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: _StatCard(
            title: 'Active',
            value: provider.activePatients.toString(),
            icon: Icons.check_circle_outline_rounded,
            color: const Color(0xFF159B76),
            background: const Color(0xFFE4F7F0),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: _StatCard(
            title: 'Inactive',
            value: provider.inactivePatients.toString(),
            icon: Icons.person_off_outlined,
            color: const Color(0xFFE18A42),
            background: const Color(0xFFFFF1E4),
          ),
        ),
      ],
    );
  }

  // =============================================================
  // DIRECTORY HEADER
  // =============================================================

  Widget _buildDirectoryHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Patient Directory',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
        ),
        Text(
          _showInactive ? 'Inactive records' : 'Active records',
          style: const TextStyle(
            color: _textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // =============================================================
  // SEARCH
  // =============================================================

  Widget _buildSearch(PatientProvider provider) {
    return Container(
      height: 53,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFECEEF4),
        ),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: provider.searchLocally,
        style: const TextStyle(
          color: _textDark,
          fontSize: 14,
        ),
        decoration: InputDecoration(
          hintText: 'Search name, phone or email...',
          hintStyle: const TextStyle(
            color: _textMuted,
            fontSize: 13,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: _textMuted,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                    provider.clearSearch();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close_rounded),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
          ),
        ),
      ),
    );
  }

  // =============================================================
  // FILTERS
  // =============================================================

  Widget _buildFilters() {
    return Row(
      children: [
        _FilterChip(
          label: 'Active',
          selected: !_showInactive,
          onTap: () {
            setState(() => _showInactive = false);
          },
        ),
        const SizedBox(width: 9),
        _FilterChip(
          label: 'Inactive',
          selected: _showInactive,
          onTap: () {
            setState(() => _showInactive = true);
          },
        ),
      ],
    );
  }

  // =============================================================
  // PATIENT LIST
  // =============================================================

  Widget _buildPatientList(
    PatientProvider provider,
    List<PatientModel> patients,
  ) {
    if (provider.isLoading && provider.patients.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(45),
        child: Center(
          child: CircularProgressIndicator(
            color: _primary,
          ),
        ),
      );
    }

    if (provider.errorMessage != null &&
        provider.patients.isEmpty) {
      return _EmptyState(
        icon: Icons.cloud_off_outlined,
        title: 'Unable to load patients',
        description: provider.errorMessage!,
        actionLabel: 'Retry',
        onAction: provider.refresh,
      );
    }

    if (patients.isEmpty) {
      return _EmptyState(
        icon: Icons.person_search_outlined,
        title: _searchController.text.isNotEmpty
            ? 'No matching patients'
            : _showInactive
                ? 'No inactive patients'
                : 'No patients found',
        description: _searchController.text.isNotEmpty
            ? 'Try searching with another name, phone number or email.'
            : _showInactive
                ? 'Inactive patient records will appear here.'
                : 'Add your first patient to start building your clinic directory.',
        actionLabel: _showInactive ||
                _searchController.text.isNotEmpty
            ? null
            : 'Add Patient',
        onAction: _showInactive ||
                _searchController.text.isNotEmpty
            ? null
            : _openAddPatient,
      );
    }

    return Column(
      children: patients.map((patient) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _PatientCard(
            patient: patient,
            onTap: () => _openPatientDetails(patient),
            onEdit: () => _openEditPatient(patient),
            onStatusChanged: () => _confirmStatusChange(patient),
          ),
        );
      }).toList(),
    );
  }

  // =============================================================
  // STATUS CONFIRMATION
  // =============================================================

  Future<void> _confirmStatusChange(PatientModel patient) async {
    final activate = !patient.isActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            activate ? 'Activate patient?' : 'Deactivate patient?',
          ),
          content: Text(
            activate
                ? 'This patient will become active again.'
                : 'This patient will be hidden from the active patient directory.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
              ),
              child: Text(activate ? 'Activate' : 'Deactivate'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final provider = context.read<PatientProvider>();

    final success = await provider.setPatientStatus(
      patientId: patient.id,
      isActive: activate,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? activate
                  ? 'Patient activated successfully.'
                  : 'Patient deactivated successfully.'
              : provider.errorMessage ??
                  'Unable to update patient.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// ===============================================================
// STAT CARD
// ===============================================================

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color background;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFECEEF4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF20243A),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF85899B),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ===============================================================
// PATIENT CARD
// ===============================================================

class _PatientCard extends StatelessWidget {
  final PatientModel patient;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onStatusChanged;

  const _PatientCard({
    required this.patient,
    required this.onTap,
    required this.onEdit,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: const Color(0xFFECEEF4),
            ),
          ),
          child: Row(
            children: [
              _Avatar(
                name: patient.name,
                size: 49,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patient.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF20243A),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 13,
                          color: Color(0xFF85899B),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            patient.phone,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF85899B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (patient.email.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        patient.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF85899B),
                        ),
                      ),
                    ],
                    const SizedBox(height: 9),
                    _StatusBadge(
                      isActive: patient.isActive,
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: Color(0xFF85899B),
                ),
                onSelected: (value) {
                  if (value == 'details') onTap();
                  if (value == 'edit') onEdit();
                  if (value == 'status') onStatusChanged();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'details',
                    child: Row(
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 18,
                        ),
                        SizedBox(width: 10),
                        Text('View patient profile'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 18,
                        ),
                        SizedBox(width: 10),
                        Text('Edit patient'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'status',
                    child: Row(
                      children: [
                        Icon(
                          patient.isActive
                              ? Icons.person_off_outlined
                              : Icons.check_circle_outline,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          patient.isActive
                              ? 'Deactivate'
                              : 'Activate',
                        ),
                      ],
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

// ===============================================================
// AVATAR
// ===============================================================

class _Avatar extends StatelessWidget {
  final String name;
  final double size;

  const _Avatar({
    required this.name,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim()[0].toUpperCase();

    return Container(
      height: size,
      width: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFECEAFF),
            Color(0xFFDCD8FF),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: const Color(0xFF6257D9),
          fontSize: size * 0.39,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// ===============================================================
// STATUS BADGE
// ===============================================================

class _StatusBadge extends StatelessWidget {
  final bool isActive;

  const _StatusBadge({
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? const Color(0xFF159B76)
        : const Color(0xFFE18A42);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActive ? 'ACTIVE' : 'INACTIVE',
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

// ===============================================================
// FILTER CHIP
// ===============================================================

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 17,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF6257D9)
              : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected
                ? const Color(0xFF6257D9)
                : const Color(0xFFECEEF4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : const Color(0xFF85899B),
            fontSize: 12,
            fontWeight: FontWeight.w700,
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
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: const Color(0xFFECEEF4),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 65,
            width: 65,
            decoration: const BoxDecoration(
              color: Color(0xFFEDEBFF),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 30,
              color: const Color(0xFF6257D9),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF20243A),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: Color(0xFF85899B),
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 19),
            ElevatedButton(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6257D9),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
