
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;

import '../../app/routes.dart';
import '../../core/services/clinic_onboarding_service.dart';

class CreateClinicScreen extends StatefulWidget {
  const CreateClinicScreen({super.key});

  @override
  State<CreateClinicScreen> createState() => _CreateClinicScreenState();
}

class _CreateClinicScreenState extends State<CreateClinicScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _clinicNameController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _branchNameController = TextEditingController();

  final ClinicOnboardingService _onboardingService =
      ClinicOnboardingService();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  static const Color primary = Color(0xFF0D9488);
  static const Color dark = Color(0xFF102C35);
  static const Color muted = Color(0xFF7B8B91);

  bool _isLoading = false;
  String? _selectedClinicType;

  final List<String> _clinicTypes = [
    'General Practice',
    'Dental Clinic',
    'Cardiology',
    'Dermatology',
    'Orthopaedic',
    'Paediatrics',
    'Gynaecology',
    'Physiotherapy',
    'Eye Clinic',
    'Multi-Speciality',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    // Firebase Auth is aliased to avoid AuthProvider naming conflicts.
    final user = fb_auth.FirebaseAuth.instance.currentUser;
    _ownerNameController.text = user?.displayName ?? '';

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _clinicNameController.dispose();
    _ownerNameController.dispose();
    _phoneController.dispose();
    _branchNameController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _createClinic() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_selectedClinicType == null) {
      _showMessage('Please select your clinic specialty.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _onboardingService.createClinic(
        clinicName: _clinicNameController.text.trim(),
        ownerName: _ownerNameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        branchName: _branchNameController.text.trim(),
        clinicType: _selectedClinicType,
      );

      if (!mounted) return;

      _showMessage('Your clinic has been created successfully.');

      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.dashboard,
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.redAccent : primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width > 900;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9FA),
      body: SafeArea(
        child: isDesktop ? _desktopLayout() : _mobileLayout(),
      ),
    );
  }

  // MOBILE

  Widget _mobileLayout() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 35),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 35),
              _heading(),
              const SizedBox(height: 28),
              _formContent(),
            ],
          ),
        ),
      ),
    );
  }

  // DESKTOP

  Widget _desktopLayout() {
    return Row(
      children: [
        Expanded(
          flex: 9,
          child: _brandPanel(),
        ),
        Expanded(
          flex: 11,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(45),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _heading(),
                        const SizedBox(height: 30),
                        _formContent(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _header() {
    return Row(
      children: [
        _logo(),
        const Spacer(),
        TextButton.icon(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_rounded, size: 17),
          label: const Text('Back'),
          style: TextButton.styleFrom(
            foregroundColor: muted,
          ),
        ),
      ],
    );
  }

  Widget _brandPanel() {
    return Container(
      padding: const EdgeInsets.all(55),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF073E43),
            Color(0xFF087F76),
            Color(0xFF0D9488),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _logo(light: true),
          const Spacer(),
          Container(
            height: 90,
            width: 90,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(26),
            ),
            child: const Icon(
              Icons.add_business_rounded,
              color: Colors.white,
              size: 47,
            ),
          ),
          const SizedBox(height: 35),
          const Text(
            'Build your\nclinic workspace.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 49,
              height: 1.12,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.8,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Bring your team, appointments, patients and '
            'daily clinic operations together in one place.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              height: 1.8,
            ),
          ),
          const Spacer(),
          _brandFeature(
            Icons.people_alt_outlined,
            'Manage your clinic team',
          ),
          const SizedBox(height: 18),
          _brandFeature(
            Icons.calendar_month_outlined,
            'Organise appointments',
          ),
          const SizedBox(height: 18),
          _brandFeature(
            Icons.analytics_outlined,
            'Track clinic performance',
          ),
          const Spacer(),
          const Text(
            'CLINICOS  •  YOUR PRACTICE, SIMPLIFIED',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 10,
              letterSpacing: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _brandFeature(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF8BE5D8), size: 21),
        const SizedBox(width: 13),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _heading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFE4F5F1),
            borderRadius: BorderRadius.circular(30),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.verified_rounded,
                color: primary,
                size: 15,
              ),
              SizedBox(width: 7),
              Text(
                'NEW CLINIC WORKSPACE',
                style: TextStyle(
                  color: primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Create your clinic',
          style: TextStyle(
            color: dark,
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.3,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Enter your clinic details to get your workspace ready.',
          style: TextStyle(
            color: muted,
            fontSize: 14,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  // FORM

  Widget _formContent() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Clinic information',
            'Basic details about your practice',
            Icons.local_hospital_outlined,
          ),
          const SizedBox(height: 22),

          _label('Clinic name'),
          const SizedBox(height: 9),
          TextFormField(
            controller: _clinicNameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: _decoration(
              'e.g. CareWell Clinic',
              Icons.business_outlined,
            ),
            validator: (value) {
              if ((value ?? '').trim().length < 2) {
                return 'Please enter your clinic name';
              }
              return null;
            },
          ),

          const SizedBox(height: 21),

          _label('Clinic specialty'),
          const SizedBox(height: 9),
          DropdownButtonFormField<String>(
            value: _selectedClinicType,
            isExpanded: true,
            decoration: _decoration(
              'Select clinic specialty',
              Icons.medical_services_outlined,
            ),
            items: _clinicTypes.map((type) {
              return DropdownMenuItem(
                value: type,
                child: Text(
                  type,
                  style: const TextStyle(fontSize: 14),
                ),
              );
            }).toList(),
            onChanged: (value) {
              setState(() => _selectedClinicType = value);
            },
          ),

          const SizedBox(height: 30),

          _sectionTitle(
            'Owner information',
            'Primary contact for this clinic',
            Icons.person_outline_rounded,
          ),
          const SizedBox(height: 22),

          _label('Owner full name'),
          const SizedBox(height: 9),
          TextFormField(
            controller: _ownerNameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: _decoration(
              'Enter owner name',
              Icons.person_outline_rounded,
            ),
            validator: (value) {
              if ((value ?? '').trim().length < 2) {
                return 'Please enter the owner name';
              }
              return null;
            },
          ),

          const SizedBox(height: 21),

          _label('Contact phone number'),
          const SizedBox(height: 9),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            maxLength: 15,
            textInputAction: TextInputAction.next,
            decoration: _decoration(
              'Enter contact number',
              Icons.phone_outlined,
            ).copyWith(counterText: ''),
            validator: (value) {
              final digits = (value ?? '')
                  .replaceAll(RegExp(r'\D'), '');

              if (digits.length < 10 || digits.length > 15) {
                return 'Enter a valid phone number';
              }

              return null;
            },
          ),

          const SizedBox(height: 30),

          _sectionTitle(
            'First branch',
            'You can add more branches later',
            Icons.location_city_outlined,
          ),
          const SizedBox(height: 22),

          _label('Branch name'),
          const SizedBox(height: 9),
          TextFormField(
            controller: _branchNameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            decoration: _decoration(
              'e.g. Main Branch',
              Icons.store_outlined,
            ),
            validator: (value) {
              if ((value ?? '').trim().length < 2) {
                return 'Please enter your first branch name';
              }
              return null;
            },
            onFieldSubmitted: (_) => _createClinic(),
          ),

          const SizedBox(height: 30),

          _createButton(),

          const SizedBox(height: 20),

          const Center(
            child: Text(
              'YOUR CLINIC DATA IS STORED IN YOUR OWN WORKSPACE',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(
    String title,
    String subtitle,
    IconData icon,
  ) {
    return Row(
      children: [
        Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            color: const Color(0xFFE4F5F1),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: primary, size: 22),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: dark,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: dark,
        fontSize: 12,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _createButton() {
    return SizedBox(
      width: double.infinity,
      height: 57,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _createClinic,
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: primary.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 23,
                width: 23,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.3,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Create clinic workspace',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(width: 10),
                  Icon(Icons.arrow_forward_rounded, size: 19),
                ],
              ),
      ),
    );
  }

  Widget _logo({bool light = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: light ? Colors.white : primary,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            Icons.medical_services_rounded,
            color: light ? primary : Colors.white,
            size: 23,
          ),
        ),
        const SizedBox(width: 11),
        Text(
          'ClinicOS',
          style: TextStyle(
            color: light ? Colors.white : dark,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
          ),
        ),
      ],
    );
  }

  InputDecoration _decoration(
    String hint,
    IconData icon,
  ) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFFA4B0B5),
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        color: primary,
        size: 20,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFE4EBED),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFE4EBED),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: primary,
          width: 1.5,
        ),
      ),
    );
  }
}
