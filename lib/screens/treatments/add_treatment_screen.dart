
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/treatment_model.dart';
import '../../providers/clinic_provider.dart';
import '../../providers/treatment_provider.dart';

class AddTreatmentScreen extends StatefulWidget {
  final TreatmentModel? treatment;

  const AddTreatmentScreen({
    super.key,
    this.treatment,
  });

  @override
  State<AddTreatmentScreen> createState() =>
      _AddTreatmentScreenState();
}

class _AddTreatmentScreenState extends State<AddTreatmentScreen> {
  static const Color primary = Color(0xFF5B5CE2);
  static const Color background = Color(0xFFF6F7FB);
  static const Color textDark = Color(0xFF20243A);
  static const Color textMuted = Color(0xFF858BA3);

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _durationController = TextEditingController();

  final List<String> _selectedBranchIds = [];

  bool _saving = false;
  bool _branchesInitialized = false;

  bool get _isEditing => widget.treatment != null;

  final List<String> _suggestedCategories = const [
    'Consultation',
    'Physiotherapy',
    'Dental',
    'General',
    'Diagnostics',
    'Therapy',
    'Surgery',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    _populateForm();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final clinicProvider = context.read<ClinicProvider>();
      final clinicId = clinicProvider.clinicId;

      if (clinicId != null && clinicId.isNotEmpty) {
        context.read<TreatmentProvider>().initialize(clinicId);
      }

      _initializeBranches(clinicProvider);
    });
  }

  void _populateForm() {
    final treatment = widget.treatment;

    if (treatment == null) {
      _durationController.text = '30';
      _priceController.text = '';
      return;
    }

    _nameController.text = treatment.name;
    _categoryController.text = treatment.category;
    _descriptionController.text = treatment.description;
    _priceController.text = treatment.basePrice.toStringAsFixed(0);
    _durationController.text = treatment.durationMinutes.toString();

    _selectedBranchIds.addAll(treatment.branchIds);
  }

  void _initializeBranches(ClinicProvider clinicProvider) {
    if (_branchesInitialized) return;

    _branchesInitialized = true;

    if (!_isEditing && clinicProvider.branches.isNotEmpty) {
      _selectedBranchIds.addAll(
        clinicProvider.branches.map(_branchId).where(
              (id) => id.isNotEmpty,
            ),
      );
    }

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  String _safeText(Object? value, [String fallback = '']) {
    final result = value?.toString().trim() ?? '';
    return result.isEmpty ? fallback : result;
  }

  String _branchId(dynamic branch) {
    if (branch is Map) {
      return _safeText(
        branch['id'] ?? branch['branchId'] ?? branch['documentId'],
      );
    }

    try {
      return _safeText(branch.id);
    } catch (_) {}

    try {
      return _safeText(branch.branchId);
    } catch (_) {}

    return '';
  }

  String _branchName(dynamic branch) {
    if (branch is Map) {
      return _safeText(
        branch['name'] ?? branch['branchName'],
        'Branch',
      );
    }

    try {
      return _safeText(branch.name, 'Branch');
    } catch (_) {}

    try {
      return _safeText(branch.branchName, 'Branch');
    } catch (_) {}

    return 'Branch';
  }

  void _toggleBranch(String branchId) {
    setState(() {
      if (_selectedBranchIds.contains(branchId)) {
        _selectedBranchIds.remove(branchId);
      } else {
        _selectedBranchIds.add(branchId);
      }
    });
  }

  void _selectAllBranches(List<dynamic> branches) {
    setState(() {
      _selectedBranchIds
        ..clear()
        ..addAll(
          branches.map(_branchId).where((id) => id.isNotEmpty),
        );
    });
  }

  void _clearBranches() {
    setState(() => _selectedBranchIds.clear());
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Treatment name is required';
    }

    if (value.trim().length < 2) {
      return 'Enter at least 2 characters';
    }

    return null;
  }

  String? _validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter treatment price';
    }

    final price = double.tryParse(value.trim());

    if (price == null || !price.isFinite || price < 0) {
      return 'Enter a valid non-negative price';
    }

    return null;
  }

  String? _validateDuration(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter duration';
    }

    final duration = int.tryParse(value.trim());

    if (duration == null || duration <= 0) {
      return 'Enter a valid duration in minutes';
    }

    if (duration > 1440) {
      return 'Duration cannot exceed 1440 minutes';
    }

    return null;
  }

  Future<void> _saveTreatment() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final clinicId = context.read<ClinicProvider>().clinicId;

    if (clinicId == null || clinicId.isEmpty) {
      _showMessage('Please select a clinic first.');
      return;
    }

    final provider = context.read<TreatmentProvider>();

    final name = _nameController.text.trim();
    final category = _categoryController.text.trim();
    final description = _descriptionController.text.trim();
    final price = double.parse(_priceController.text.trim());
    final duration = int.parse(_durationController.text.trim());

    setState(() => _saving = true);

    bool success;

    if (_isEditing) {
      success = await provider.updateTreatment(
        treatmentId: widget.treatment!.id,
        name: name,
        category: category,
        description: description,
        durationMinutes: duration,
        basePrice: price,
        doctorPricing: widget.treatment!.doctorPricing,
        branchIds: _selectedBranchIds,
      );
    } else {
      final id = await provider.createTreatment(
        name: name,
        category: category,
        description: description,
        durationMinutes: duration,
        basePrice: price,
        branchIds: _selectedBranchIds,
      );

      success = id != null;
    }

    if (!mounted) return;

    setState(() => _saving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Treatment updated successfully.'
                : 'Treatment created successfully.',
          ),
          backgroundColor: const Color(0xFF16A58A),
        ),
      );

      Navigator.pop(context, true);
    } else {
      _showMessage(
        provider.errorMessage ?? 'Unable to save treatment.',
      );
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clinicProvider = context.watch<ClinicProvider>();

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: textDark,
          ),
        ),
        title: Text(
          _isEditing ? 'Edit Treatment' : 'Add Treatment',
          style: const TextStyle(
            color: textDark,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 850),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildIntro(),
                        const SizedBox(height: 22),

                        _buildSectionCard(
                          title: 'Treatment information',
                          subtitle:
                              'Basic details about the service offered by your clinic.',
                          icon: Icons.medical_services_outlined,
                          children: [
                            _buildLabel('Treatment name *'),
                            _buildTextField(
                              controller: _nameController,
                              hint: 'e.g. General Consultation',
                              icon: Icons.medical_information_outlined,
                              validator: _validateName,
                            ),
                            const SizedBox(height: 18),
                            _buildLabel('Category'),
                            _buildCategoryField(),
                            const SizedBox(height: 18),
                            _buildLabel('Description'),
                            _buildTextField(
                              controller: _descriptionController,
                              hint:
                                  'Describe this treatment and what it includes...',
                              icon: Icons.notes_rounded,
                              maxLines: 4,
                              textCapitalization:
                                  TextCapitalization.sentences,
                            ),
                          ],
                        ),

                        const SizedBox(height: 17),

                        _buildSectionCard(
                          title: 'Pricing & duration',
                          subtitle:
                              'Set the default price and expected appointment duration.',
                          icon: Icons.currency_rupee_rounded,
                          children: [
                            LayoutBuilder(
                              builder: (context, box) {
                                final stacked = box.maxWidth < 450;

                                final priceField = Expanded(
                                  flex: stacked ? 0 : 1,
                                  child: _buildPriceField(),
                                );

                                final durationField = Expanded(
                                  flex: stacked ? 0 : 1,
                                  child: _buildDurationField(),
                                );

                                if (stacked) {
                                  return Column(
                                    children: [
                                      _buildPriceField(),
                                      const SizedBox(height: 17),
                                      _buildDurationField(),
                                    ],
                                  );
                                }

                                return Row(
                                  children: [
                                    priceField,
                                    const SizedBox(width: 15),
                                    durationField,
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 13),
                            _buildInfoBanner(
                              Icons.info_outline_rounded,
                              'This is the default clinic price. '
                              'Doctor-specific prices can be configured separately.',
                            ),
                          ],
                        ),

                        const SizedBox(height: 17),

                        _buildSectionCard(
                          title: 'Branch availability',
                          subtitle:
                              'Choose the branches where this treatment can be booked.',
                          icon: Icons.location_on_outlined,
                          children: [
                            _buildBranchSelector(clinicProvider),
                          ],
                        ),

                        const SizedBox(height: 17),

                        _buildSectionCard(
                          title: 'Pricing preview',
                          subtitle:
                              'Review the main details before saving.',
                          icon: Icons.visibility_outlined,
                          children: [
                            _buildPreview(),
                          ],
                        ),

                        const SizedBox(height: 25),

                        _buildSaveButton(),

                        const SizedBox(height: 25),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF5557D9),
            Color(0xFF7778ED),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing
                      ? 'UPDATE YOUR SERVICE'
                      : 'NEW CLINIC SERVICE',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  _isEditing
                      ? 'Update treatment details'
                      : 'Create a new treatment',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Configure services, pricing and branch availability.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            height: 57,
            width: 57,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.15),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.medical_services_outlined,
              color: Colors.white,
              size: 29,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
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
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: primary.withOpacity(.09),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  color: primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 10,
                        color: textMuted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 21),
          ...children,
        ],
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          color: textDark,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    int maxLines = 1,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      maxLines: maxLines,
      textCapitalization: textCapitalization,
      style: const TextStyle(
        fontSize: 13,
        color: textDark,
      ),
      decoration: _inputDecoration(
        hint: hint,
        icon: icon,
        alignIconTop: maxLines > 1,
      ),
    );
  }

  Widget _buildCategoryField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _categoryController,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(
            fontSize: 13,
            color: textDark,
          ),
          decoration: _inputDecoration(
            hint: 'e.g. Consultation, Physiotherapy, Dental',
            icon: Icons.category_outlined,
          ),
        ),
        const SizedBox(height: 11),
        Wrap(
          spacing: 7,
          runSpacing: 8,
          children: _suggestedCategories.map((category) {
            final selected =
                _categoryController.text.toLowerCase() ==
                category.toLowerCase();

            return InkWell(
              onTap: () {
                setState(() {
                  _categoryController.text = category;
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? primary.withOpacity(.10)
                      : const Color(0xFFF7F7FC),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? primary.withOpacity(.5)
                        : const Color(0xFFEAECF2),
                  ),
                ),
                child: Text(
                  category,
                  style: TextStyle(
                    color: selected ? primary : textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPriceField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Default treatment price *'),
        TextFormField(
          controller: _priceController,
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
          ),
          validator: _validatePrice,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: textDark,
          ),
          decoration: _inputDecoration(
            hint: '500',
            icon: Icons.currency_rupee_rounded,
          ),
        ),
      ],
    );
  }

  Widget _buildDurationField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Duration (minutes) *'),
        TextFormField(
          controller: _durationController,
          keyboardType: TextInputType.number,
          validator: _validateDuration,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: textDark,
          ),
          decoration: _inputDecoration(
            hint: '30',
            icon: Icons.schedule_outlined,
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    bool alignIconTop = false,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontSize: 11,
        color: Color(0xFFADB1BF),
      ),
      prefixIcon: Padding(
        padding: EdgeInsets.only(
          top: alignIconTop ? 13 : 0,
        ),
        child: Icon(
          icon,
          color: textMuted,
          size: 18,
        ),
      ),
      filled: true,
      fillColor: const Color(0xFFFAFAFC),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFEAECF2),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFEAECF2),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: primary,
          width: 1.3,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Colors.redAccent,
        ),
      ),
    );
  }

  Widget _buildInfoBanner(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F1FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: primary,
            size: 17,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 10,
                height: 1.5,
                color: Color(0xFF5557A8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBranchSelector(ClinicProvider clinicProvider) {
    final branches = clinicProvider.branches;

    if (branches.isEmpty) {
      return _buildInfoBanner(
        Icons.info_outline,
        'No branches are currently available. '
        'You can configure branch availability after adding branches.',
      );
    }

    final allSelected = _selectedBranchIds.length == branches.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_selectedBranchIds.length} of ${branches.length} selected',
                style: const TextStyle(
                  color: textMuted,
                  fontSize: 11,
                ),
              ),
            ),
            TextButton(
              onPressed: allSelected
                  ? _clearBranches
                  : () => _selectAllBranches(branches),
              child: Text(
                allSelected ? 'Clear selection' : 'Select all',
                style: const TextStyle(
                  color: primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ...branches.map((branch) {
          final id = _branchId(branch);

          if (id.isEmpty) return const SizedBox.shrink();

          final selected = _selectedBranchIds.contains(id);

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => _toggleBranch(id),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? primary.withOpacity(.06)
                      : const Color(0xFFFAFAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? primary.withOpacity(.45)
                        : const Color(0xFFEAECF2),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: selected ? primary : textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _branchName(branch),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: textDark,
                        ),
                      ),
                    ),
                    Checkbox(
                      value: selected,
                      activeColor: primary,
                      onChanged: (_) => _toggleBranch(id),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 5),
        const Text(
          'Only selected branches will be assigned to this treatment. '
          'If no branches are selected, the treatment has no branch restriction '
          'in the saved data; confirm how your booking rules should interpret that.',
          style: TextStyle(
            fontSize: 10,
            color: textMuted,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildPreview() {
    final name = _nameController.text.trim();
    final category = _categoryController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0;
    final duration = int.tryParse(_durationController.text) ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8FC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEAECF2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: primary.withOpacity(.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: primary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Treatment name' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      category.isEmpty ? 'Category' : category,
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
          const Divider(height: 24),
          Row(
            children: [
              const Icon(
                Icons.schedule_outlined,
                color: textMuted,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                '$duration minutes',
                style: const TextStyle(
                  fontSize: 11,
                  color: textMuted,
                ),
              ),
              const Spacer(),
              Text(
                '₹${price.toStringAsFixed(2)}',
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

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 53,
      child: ElevatedButton(
        onPressed: _saving ? null : _saveTreatment,
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          disabledBackgroundColor: primary.withOpacity(.5),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _saving
            ? const SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _isEditing
                        ? Icons.save_outlined
                        : Icons.add_circle_outline,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Text(
                    _isEditing
                        ? 'Update Treatment'
                        : 'Create Treatment',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
