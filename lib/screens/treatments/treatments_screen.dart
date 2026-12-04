
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/clinic_provider.dart';
import '../../providers/treatment_provider.dart';
import '../../core/models/treatment_model.dart';

import 'add_treatment_screen.dart';

class TreatmentsScreen extends StatefulWidget {
  const TreatmentsScreen({super.key});

  @override
  State<TreatmentsScreen> createState() => _TreatmentsScreenState();
}

class _TreatmentsScreenState extends State<TreatmentsScreen> {
  final TextEditingController _searchController = TextEditingController();

  bool _showInactive = false;

  static const Color primary = Color(0xFF5B5CE2);
  static const Color background = Color(0xFFF6F7FB);
  static const Color textDark = Color(0xFF20243A);
  static const Color textMuted = Color(0xFF858BA3);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final clinicId = context.read<ClinicProvider>().clinicId;

      if (clinicId != null && clinicId.isNotEmpty) {
        context.read<TreatmentProvider>().initialize(clinicId);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TreatmentProvider>(
      builder: (context, provider, _) {
        final treatments = provider.filteredTreatments
            .where((t) => _showInactive ? !t.isActive : t.isActive)
            .toList();

        return Scaffold(
          backgroundColor: background,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 700;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(isMobile ? 17 : 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1450),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeader(context, isMobile),
                          const SizedBox(height: 26),
                          _buildOverview(provider),
                          const SizedBox(height: 25),
                          _buildToolbar(provider, isMobile),
                          const SizedBox(height: 18),
                          if (provider.isLoading)
                            const Padding(
                              padding: EdgeInsets.all(60),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: primary,
                                ),
                              ),
                            )
                          else if (provider.errorMessage != null)
                            _buildError(provider)
                          else if (treatments.isEmpty)
                            _buildEmptyState(context)
                          else
                            _buildTreatmentGrid(
                              context,
                              treatments,
                              isMobile,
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
      },
    );
  }

  Widget _buildHeader(BuildContext context, bool isMobile) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Treatments & Pricing',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Manage your clinic services, treatment durations and prices.',
                style: TextStyle(
                  fontSize: 12,
                  color: textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        ElevatedButton.icon(
          onPressed: () => _openAddTreatment(context),
          icon: const Icon(Icons.add, size: 19),
          label: Text(isMobile ? 'Add' : 'Add Treatment'),
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 13 : 19,
              vertical: 15,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverview(TreatmentProvider provider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 500 ? 2 : 4;

        final items = [
          _OverviewData(
            'Total treatments',
            '${provider.totalTreatments}',
            Icons.medical_services_outlined,
            primary,
          ),
          _OverviewData(
            'Active treatments',
            '${provider.activeCount}',
            Icons.check_circle_outline,
            const Color(0xFF16A58A),
          ),
          _OverviewData(
            'Inactive treatments',
            '${provider.inactiveCount}',
            Icons.pause_circle_outline,
            const Color(0xFFE49B39),
          ),
          _OverviewData(
            'Average price',
            '₹${provider.averagePrice.toStringAsFixed(0)}',
            Icons.currency_rupee_rounded,
            const Color(0xFFE16D82),
          ),
        ];

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 105,
          ),
          itemBuilder: (context, index) {
            final item = items[index];

            return Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFEAECF2)),
              ),
              child: Row(
                children: [
                  Container(
                    height: 39,
                    width: 39,
                    decoration: BoxDecoration(
                      color: item.color.withOpacity(.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      item.icon,
                      color: item.color,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.value,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: textDark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: textMuted,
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

  Widget _buildToolbar(
    TreatmentProvider provider,
    bool isMobile,
  ) {
    return Column(
      children: [
        TextField(
          controller: _searchController,
          onChanged: provider.search,
          decoration: InputDecoration(
            hintText: 'Search treatments by name or category...',
            hintStyle: const TextStyle(
              fontSize: 12,
              color: textMuted,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: textMuted,
            ),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    onPressed: () {
                      _searchController.clear();
                      provider.search('');
                    },
                    icon: const Icon(Icons.close),
                  )
                : null,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFEAECF2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFEAECF2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: primary),
            ),
          ),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip(
                      'Active',
                      !_showInactive,
                      () => setState(() => _showInactive = false),
                    ),
                    const SizedBox(width: 7),
                    _filterChip(
                      'Inactive',
                      _showInactive,
                      () => setState(() => _showInactive = true),
                    ),
                    const SizedBox(width: 12),
                    ...provider.categories.map(
                      (category) => Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: _filterChip(
                          category,
                          provider.selectedCategory == category,
                          () => provider.selectCategory(category),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _filterChip(
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: selected ? primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? primary : const Color(0xFFEAECF2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : textMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildTreatmentGrid(
    BuildContext context,
    List<TreatmentModel> treatments,
    bool isMobile,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1100
            ? 3
            : constraints.maxWidth >= 650
                ? 2
                : 1;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: treatments.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            mainAxisExtent: 205,
          ),
          itemBuilder: (context, index) {
            return _treatmentCard(context, treatments[index]);
          },
        );
      },
    );
  }

  Widget _treatmentCard(
    BuildContext context,
    TreatmentModel treatment,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 43,
                width: 43,
                decoration: BoxDecoration(
                  color: primary.withOpacity(.09),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: primary,
                  size: 22,
                ),
              ),
              const Spacer(),
              _statusBadge(treatment.isActive),
              PopupMenuButton<String>(
                tooltip: 'More options',
                onSelected: (value) {
                  if (value == 'edit') {
                    _openEditTreatment(context, treatment);
                  } else if (value == 'status') {
                    _changeStatus(context, treatment);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18),
                        SizedBox(width: 10),
                        Text('Edit treatment'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'status',
                    child: Row(
                      children: [
                        Icon(
                          treatment.isActive
                              ? Icons.pause_circle_outline
                              : Icons.check_circle_outline,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          treatment.isActive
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
          const SizedBox(height: 13),
          Text(
            treatment.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: textDark,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            treatment.category.isEmpty
                ? 'Uncategorized'
                : treatment.category,
            style: const TextStyle(
              fontSize: 11,
              color: textMuted,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              const Icon(
                Icons.schedule_outlined,
                size: 15,
                color: textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                '${treatment.durationMinutes} minutes',
                style: const TextStyle(
                  fontSize: 11,
                  color: textMuted,
                ),
              ),
              const Spacer(),
              Text(
                '₹${treatment.basePrice.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(bool active) {
    final color = active
        ? const Color(0xFF16A58A)
        : const Color(0xFFE49B39);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'ACTIVE' : 'INACTIVE',
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: .5,
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final hasSearch = _searchController.text.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 55,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAECF2)),
      ),
      child: Column(
        children: [
          Container(
            height: 68,
            width: 68,
            decoration: BoxDecoration(
              color: primary.withOpacity(.09),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.medical_services_outlined,
              size: 31,
              color: primary,
            ),
          ),
          const SizedBox(height: 17),
          Text(
            hasSearch
                ? 'No matching treatments'
                : _showInactive
                    ? 'No inactive treatments'
                    : 'No treatments added yet',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: textDark,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Add treatments and configure their prices and durations.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: textMuted,
            ),
          ),
          const SizedBox(height: 20),
          if (!_showInactive && !hasSearch)
            ElevatedButton.icon(
              onPressed: () => _openAddTreatment(context),
              icon: const Icon(Icons.add),
              label: const Text('Add your first treatment'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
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

  Widget _buildError(TreatmentProvider provider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAECF2)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.redAccent,
            size: 32,
          ),
          const SizedBox(height: 10),
          Text(
            provider.errorMessage ?? 'Unable to load treatments.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: textDark),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              final clinicId = context.read<ClinicProvider>().clinicId;

              if (clinicId != null && clinicId.isNotEmpty) {
                provider.initialize(clinicId);
              }
            },
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }

  Future<void> _openAddTreatment(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddTreatmentScreen(),
      ),
    );
  }

  Future<void> _openEditTreatment(
    BuildContext context,
    TreatmentModel treatment,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTreatmentScreen(
          treatment: treatment,
        ),
      ),
    );
  }

  Future<void> _changeStatus(
    BuildContext context,
    TreatmentModel treatment,
  ) async {
    final action = treatment.isActive ? 'deactivate' : 'activate';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            treatment.isActive
                ? 'Deactivate treatment?'
                : 'Activate treatment?',
          ),
          content: Text(
            'Are you sure you want to $action "${treatment.name}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(
                treatment.isActive ? 'Deactivate' : 'Activate',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final success = await context
        .read<TreatmentProvider>()
        .setTreatmentStatus(
          treatmentId: treatment.id,
          isActive: !treatment.isActive,
        );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Treatment ${treatment.isActive ? 'deactivated' : 'activated'} successfully.'
              : context.read<TreatmentProvider>().errorMessage ??
                  'Unable to update treatment.',
        ),
      ),
    );
  }
}

class _OverviewData {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _OverviewData(
    this.title,
    this.value,
    this.icon,
    this.color,
  );
}
