

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/patient_model.dart';
import '../../providers/patient_provider.dart';

class AddPatientScreen extends StatefulWidget {
  final PatientModel? patient;

  const AddPatientScreen({
    super.key,
    this.patient,
  });

  @override
  State<AddPatientScreen> createState() => _AddPatientScreenState();
}

class _AddPatientScreenState extends State<AddPatientScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;

  bool _isSubmitting = false;
  PatientModel? _existingPhonePatient;
  bool _isCheckingPhone = false;

  bool get _isEditing => widget.patient != null;

  static const Color _primary = Color(0xFF6257D9);
  static const Color _background = Color(0xFFF6F7FB);
  static const Color _dark = Color(0xFF20243A);
  static const Color _muted = Color(0xFF85899B);

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.patient?.name ?? '',
    );

    _phoneController = TextEditingController(
      text: widget.patient?.phone ?? '',
    );

    _emailController = TextEditingController(
      text: widget.patient?.email ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: _dark,
          ),
        ),
        title: Text(
          _isEditing ? 'Edit Patient' : 'Add New Patient',
          style: const TextStyle(
            color: _dark,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 30),
            children: [
              _buildHero(),
              const SizedBox(height: 25),
              _buildSectionTitle(
                'Patient Information',
                'Enter the patient details below.',
              ),
              const SizedBox(height: 20),
              _buildNameField(),
              const SizedBox(height: 17),
              _buildPhoneField(),
              if (_isCheckingPhone) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(minHeight: 2),
              ],
              if (_existingPhonePatient != null && !_isEditing) ...[
                const SizedBox(height: 10),
                _buildExistingPatientNotice(_existingPhonePatient!),
              ],
              const SizedBox(height: 17),
              _buildEmailField(),
              const SizedBox(height: 24),
              _buildInformationNote(),
              const SizedBox(height: 30),
              _buildSaveButton(),
              const SizedBox(height: 12),
              _buildCancelButton(),
            ],
          ),
        ),
      ),
    );
  }

  // =============================================================
  // HERO
  // =============================================================

  Widget _buildHero() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF6257D9),
            Color(0xFF8B7FEC),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 55,
            width: 55,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.17),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Icon(
              _isEditing
                  ? Icons.edit_note_rounded
                  : Icons.person_add_alt_1_rounded,
              color: Colors.white,
              size: 29,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing
                      ? 'Update patient profile'
                      : 'Create patient profile',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _isEditing
                      ? 'Keep patient contact information up to date.'
                      : 'Add a patient to your clinic directory.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.82),
                    fontSize: 11,
                    height: 1.4,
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
  // SECTION TITLE
  // =============================================================

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _dark,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: _muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  // =============================================================
  // NAME FIELD
  // =============================================================

  Widget _buildNameField() {
    return _buildField(
      label: 'Patient Full Name',
      hint: 'Enter full name',
      controller: _nameController,
      icon: Icons.person_outline_rounded,
      keyboardType: TextInputType.name,
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Patient name is required.';
        }

        if (value.trim().length < 2) {
          return 'Enter a valid patient name.';
        }

        return null;
      },
    );
  }

  // =============================================================
  // PHONE FIELD
  // =============================================================

  Widget _buildPhoneField() {
    return _buildField(
      label: 'Phone Number',
      hint: 'Enter phone number',
      controller: _phoneController,
      icon: Icons.phone_outlined,
      keyboardType: TextInputType.phone,
      onChanged: _isEditing ? null : _checkExistingPhone,
      validator: (value) {
        final phone = value?.trim() ?? '';

        if (phone.isEmpty) {
          return 'Phone number is required.';
        }

        final digits = phone.replaceAll(RegExp(r'\D'), '');

        if (digits.length < 7 || digits.length > 15) {
          return 'Enter a valid phone number.';
        }

        return null;
      },
    );
  }

  Future<void> _checkExistingPhone(String value) async {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7 || digits.length > 15) {
      if (mounted && _existingPhonePatient != null) {
        setState(() => _existingPhonePatient = null);
      }
      return;
    }

    setState(() => _isCheckingPhone = true);
    final provider = context.read<PatientProvider>();
    await provider.searchPatients(value.trim());

    if (!mounted ||
        _phoneController.text.trim() != value.trim()) {
      return;
    }

    final normalizedInput = digits;
    PatientModel? match;
    for (final patient in provider.searchResults) {
      final normalizedStored = patient.phone.replaceAll(RegExp(r'\D'), '');
      if (normalizedStored == normalizedInput) {
        match = patient;
        break;
      }
    }

    setState(() {
      _existingPhonePatient = match;
      _isCheckingPhone = false;
    });
  }

  Widget _buildExistingPatientNotice(PatientModel patient) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5E8),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFFFD9A8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: Color(0xFFB56A12)),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'A patient with this phone number already exists: ${patient.name}. Please use the existing patient record instead of creating a duplicate.',
              style: const TextStyle(
                color: Color(0xFF815016),
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // EMAIL FIELD
  // =============================================================

  Widget _buildEmailField() {
    return _buildField(
      label: 'Email Address',
      hint: 'Enter email address (optional)',
      controller: _emailController,
      icon: Icons.email_outlined,
      keyboardType: TextInputType.emailAddress,
      validator: (value) {
        final email = value?.trim() ?? '';

        if (email.isEmpty) return null;

        final valid = RegExp(
          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
        ).hasMatch(email);

        if (!valid) {
          return 'Enter a valid email address.';
        }

        return null;
      },
    );
  }

  // =============================================================
  // REUSABLE FIELD
  // =============================================================

  Widget _buildField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    required TextInputType keyboardType,
    required String? Function(String?) validator,
    void Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _dark,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 9),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: keyboardType == TextInputType.name
              ? TextCapitalization.words
              : TextCapitalization.none,
          validator: validator,
          onChanged: onChanged,
          enabled: !_isSubmitting,
          style: const TextStyle(
            color: _dark,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: Icon(
              icon,
              color: _primary,
              size: 20,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 17,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: Color(0xFFECEEF4),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: Color(0xFFECEEF4),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: _primary,
                width: 1.4,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: Colors.redAccent,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: Colors.redAccent,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // =============================================================
  // INFORMATION NOTE
  // =============================================================

  Widget _buildInformationNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEBFF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: _primary,
            size: 19,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Patient records are stored within your selected clinic. '
              'You can use the patient directory when creating appointments.',
              style: TextStyle(
                color: Color(0xFF59528F),
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =============================================================
  // SAVE BUTTON
  // =============================================================

  Widget _buildSaveButton() {
    return SizedBox(
      height: 53,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _savePatient,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _primary.withOpacity(0.5),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: _isSubmitting
            ? const SizedBox(
                height: 21,
                width: 21,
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
                        ? Icons.save_rounded
                        : Icons.person_add_alt_1_rounded,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Text(
                    _isEditing ? 'Save Changes' : 'Create Patient',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // =============================================================
  // CANCEL BUTTON
  // =============================================================

  Widget _buildCancelButton() {
    return SizedBox(
      height: 48,
      child: TextButton(
        onPressed: _isSubmitting
            ? null
            : () => Navigator.maybePop(context),
        child: const Text(
          'Cancel',
          style: TextStyle(
            color: _muted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  // =============================================================
  // SAVE PATIENT
  // =============================================================

  Future<void> _savePatient() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (!_isEditing && _existingPhonePatient != null) {
      _showError(
        'This phone number already belongs to ${_existingPhonePatient!.name}. Use the existing patient record.',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final provider = context.read<PatientProvider>();

    bool success;

    try {
      if (_isEditing) {
        success = await provider.updatePatient(
          patientId: widget.patient!.id,
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
        );
      } else {
        final patientId = await provider.createPatient(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
        );

        success = patientId != null;
      }

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? 'Patient updated successfully.'
                  : 'Patient added successfully.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );

        Navigator.pop(context, true);
      } else {
        _showError(
          provider.errorMessage ?? 'Unable to save patient.',
        );
      }
    } catch (error) {
      if (mounted) {
        _showError(
          error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
