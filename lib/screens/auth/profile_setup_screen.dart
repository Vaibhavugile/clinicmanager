
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/services/user_profile_service.dart';
import '../../providers/auth_provider.dart';

class ProfileSetupScreen extends StatefulWidget {
  final String? initialName;

  const ProfileSetupScreen({
    super.key,
    this.initialName,
  });

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  final UserProfileService _profileService = UserProfileService();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isLoading = false;

  static const Color primary = Color(0xFF0D9488);
  static const Color dark = Color(0xFF102C35);
  static const Color muted = Color(0xFF7B8B91);

  @override
  void initState() {
    super.initState();

    _nameController.text = widget.initialName ?? '';

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.12),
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
    _nameController.dispose();
    _phoneController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // SAVE PROFILE AND CONTINUE

  Future<void> _continue() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      // STEP 1: Save or update the profile.
      // UserProfileService now supports updating an existing profile.
      await _profileService.createProfile(
        fullName: _nameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
      );

      if (!mounted) return;

      // STEP 2: Refresh the authenticated session separately.
      // A session/clinic query failure must NOT be treated as
      // a profile-saving failure.
      try {
        await context.read<AuthProvider>().refreshSession();
      } catch (error) {
        if (!mounted) return;

        final auth = context.read<AuthProvider>();

        // If the provider has already resolved the user's state,
        // continue to the appropriate screen.
        if (auth.needsClinicSetup) {
          _goToClinicSetup();
          return;
        }

        if (auth.isReadyForApp) {
          _goToDashboard();
          return;
        }

        _showMessage(
          'Your profile was saved successfully, but we could not '
          'load your clinic access. Please try again. '
          'If this continues, check your Firestore members index.',
          isError: true,
        );

        debugPrint('Session refresh failed after profile save: $error');
        return;
      }

      if (!mounted) return;

      // STEP 3: Route based on the refreshed session.
      final auth = context.read<AuthProvider>();

      if (auth.needsClinicSetup) {
        _goToClinicSetup();
      } else if (auth.isReadyForApp) {
        _goToDashboard();
      } else {
        _showMessage(
          auth.errorMessage ??
              'Your profile was saved, but we could not determine '
                  'your clinic access. Please try again.',
          isError: true,
        );
      }
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );

      debugPrint('Profile save error: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _goToClinicSetup() {
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.clinicSetup,
      (_) => false,
    );
  }

  void _goToDashboard() {
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.dashboard,
      (_) => false,
    );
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: isDesktop
                    ? _buildDesktopLayout()
                    : _buildMobileLayout(),
              ),
            );
          },
        ),
      ),
    );
  }

  // MOBILE LAYOUT

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildMobileHeader(),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 35, 24, 30),
          child: _buildForm(),
        ),
      ],
    );
  }

  Widget _buildMobileHeader() {
    return SizedBox(
      height: 225,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF087F76),
                    Color(0xFF0D9488),
                    Color(0xFF20B9A8),
                  ],
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(38),
                  bottomRight: Radius.circular(38),
                ),
              ),
            ),
          ),
          Positioned(
            top: -70,
            right: -35,
            child: _circle(190),
          ),
          Positioned(
            bottom: -115,
            left: 20,
            child: _circle(190),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 28, 28, 25),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLogo(light: true),
                  const Spacer(),
                  const Text(
                    'Your profile,\nyour workspace.',
                    style: TextStyle(
                      fontSize: 35,
                      height: 1.1,
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'A few details before we set up your clinic.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white70,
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

  // DESKTOP LAYOUT

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        Expanded(
          flex: 11,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height,
            child: _buildBrandPanel(),
          ),
        ),
        Expanded(
          flex: 9,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(55),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: _buildForm(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBrandPanel() {
    return Container(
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
      padding: const EdgeInsets.all(55),
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLogo(light: true),
            const Spacer(),
            const Icon(
              Icons.person_pin_circle_outlined,
              size: 65,
              color: Color(0xFF79E5D6),
            ),
            const SizedBox(height: 32),
            const Text(
              'Everything\nstarts with\nyou.',
              style: TextStyle(
                fontSize: 55,
                height: 1.1,
                color: Colors.white,
                fontWeight: FontWeight.w900,
                letterSpacing: -2,
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'Set up your personal account and get ready '
              'to manage your clinic with ClinicOS.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
                height: 1.8,
              ),
            ),
            const Spacer(),
            const Text(
              'CLINICOS  •  YOUR CLINIC MANAGEMENT PLATFORM',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 10,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // MAIN FORM

  Widget _buildForm() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (MediaQuery.sizeOf(context).width > 900) ...[
                _buildLogo(),
                const SizedBox(height: 45),
              ],
              _buildIconBox(),
              const SizedBox(height: 27),
              const Text(
                'Complete your profile',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                  color: dark,
                  letterSpacing: -1.1,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Tell us a little about yourself. '
                'This information will be used for your clinic account.',
                style: TextStyle(
                  color: muted,
                  fontSize: 14,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 30),
              _buildProgress(),
              const SizedBox(height: 30),
              _buildLabel('Full name'),
              const SizedBox(height: 9),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: _inputDecoration(
                  hint: 'Enter your full name',
                  icon: Icons.person_outline_rounded,
                ),
                validator: (value) {
                  final name = value?.trim() ?? '';

                  if (name.length < 2) {
                    return 'Please enter your full name';
                  }

                  if (name.length > 100) {
                    return 'Name is too long';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 23),
              _buildLabel('Phone number'),
              const SizedBox(height: 9),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                maxLength: 15,
                decoration: _inputDecoration(
                  hint: 'Enter your phone number',
                  icon: Icons.phone_outlined,
                ).copyWith(counterText: ''),
                validator: (value) {
                  final digits =
                      (value ?? '').replaceAll(RegExp(r'\D'), '');

                  if (digits.length < 10 || digits.length > 15) {
                    return 'Enter a valid phone number';
                  }

                  return null;
                },
                onFieldSubmitted: (_) => _continue(),
              ),
              const SizedBox(height: 28),
              _buildContinueButton(),
              const SizedBox(height: 25),
              const Center(
                child: Text(
                  'YOUR INFORMATION IS SECURE WITH CLINICOS',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: muted,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgress() {
    return Row(
      children: [
        _progressStep('Account', true),
        _progressLine(),
        _progressStep('Profile', true),
        _progressLine(),
        _progressStep('Clinic', false),
      ],
    );
  }

  Widget _progressStep(String label, bool active) {
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: 29,
          width: 29,
          decoration: BoxDecoration(
            color: active ? primary : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: active ? primary : const Color(0xFFDCE5E7),
            ),
          ),
          child: Icon(
            active ? Icons.check_rounded : Icons.circle_outlined,
            color: active ? Colors.white : muted,
            size: 16,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: active ? primary : muted,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _progressLine() {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 20),
        color: const Color(0xFFDCE5E7),
      ),
    );
  }

  Widget _buildIconBox() {
    return Container(
      height: 76,
      width: 76,
      decoration: BoxDecoration(
        color: const Color(0xFFE6F6F3),
        borderRadius: BorderRadius.circular(23),
      ),
      child: const Icon(
        Icons.person_outline_rounded,
        color: primary,
        size: 38,
      ),
    );
  }

  Widget _buildContinueButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF087F76),
              Color(0xFF0D9488),
              Color(0xFF17B5A4),
            ],
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.23),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _continue,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: primary.withValues(alpha: 0.6),
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.3,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Save and continue',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(width: 11),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 19,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: dark,
        fontWeight: FontWeight.w800,
        fontSize: 13,
      ),
    );
  }

  Widget _buildLogo({bool light = false}) {
    return Row(
      children: [
        Container(
          height: 43,
          width: 43,
          decoration: BoxDecoration(
            color: light ? Colors.white : primary,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
            Icons.medical_services_rounded,
            color: light ? primary : Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'ClinicOS',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.9,
            color: light ? Colors.white : dark,
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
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
        vertical: 19,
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

  Widget _circle(double size) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.055),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.07),
        ),
      ),
    );
  }
}
