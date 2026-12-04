
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late AnimationController _entryController;
  late AnimationController _backgroundController;

  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _acceptTerms = false;
  bool _isLoading = false;

  String _password = '';

  static const Color primary = Color(0xFF0D9488);
  static const Color dark = Color(0xFF102C35);
  static const Color muted = Color(0xFF7B8B91);

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    _backgroundController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);

    _fadeAnimation = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Curves.easeOutCubic,
      ),
    );

    _entryController.forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    _entryController.dispose();
    _backgroundController.dispose();

    super.dispose();
  }

  // --------------------------------------------------
  // PASSWORD STRENGTH
  // --------------------------------------------------

  int get _passwordStrength {
    int score = 0;

    if (_password.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(_password)) score++;
    if (RegExp(r'[a-z]').hasMatch(_password)) score++;
    if (RegExp(r'[0-9]').hasMatch(_password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(_password)) score++;

    return score;
  }

  String get _strengthLabel {
    if (_password.isEmpty) return 'Enter a password';
    if (_passwordStrength <= 2) return 'Weak password';
    if (_passwordStrength <= 3) return 'Fair password';
    if (_passwordStrength == 4) return 'Good password';
    return 'Strong password';
  }

  Color get _strengthColor {
    if (_password.isEmpty) return Colors.grey;
    if (_passwordStrength <= 2) return Colors.redAccent;
    if (_passwordStrength <= 3) return Colors.orange;
    if (_passwordStrength == 4) return Colors.blue;
    return Colors.green;
  }

  // --------------------------------------------------
  // REGISTRATION
  // --------------------------------------------------

  Future<void> _register() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (!_acceptTerms) {
      _showMessage(
        'Please accept the Terms and Conditions.',
        isError: true,
      );
      return;
    }

    final fullName = _nameController.text.trim();

    if (fullName.length < 2) {
      _showMessage(
        'Please enter your full name.',
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final auth = context.read<AuthProvider>();

      final success = await auth.register(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (!success) {
        _showMessage(
          auth.errorMessage ?? 'Registration failed.',
          isError: true,
        );
        return;
      }

      // Pass the name collected during registration to profile setup.
      // The route builder must forward this argument to
      // ProfileSetupScreen(initialName: ...).
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.profileSetup,
        (_) => false,
        arguments: {
          'initialName': fullName,
        },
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
    if (!mounted) return;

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

  // --------------------------------------------------
  // MAIN BUILD
  // --------------------------------------------------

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

  // --------------------------------------------------
  // MOBILE LAYOUT
  // --------------------------------------------------

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildMobileHeader(),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
          child: _buildRegistrationForm(),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // DESKTOP LAYOUT
  // --------------------------------------------------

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
              padding: const EdgeInsets.symmetric(
                horizontal: 55,
                vertical: 40,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: _buildRegistrationForm(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // MOBILE HEADER
  // --------------------------------------------------

  Widget _buildMobileHeader() {
    return SizedBox(
      height: 205,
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

          _buildFloatingCircle(
            top: -70,
            right: -30,
            size: 190,
          ),

          _buildFloatingCircle(
            bottom: -120,
            left: 20,
            size: 190,
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(28, 25, 28, 25),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLogo(light: true),
                  const Spacer(),
                  const Text(
                    'Start your\nClinicOS journey.',
                    style: TextStyle(
                      fontSize: 32,
                      height: 1.1,
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Create your account in just a few steps.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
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

  // --------------------------------------------------
  // DESKTOP BRAND PANEL
  // --------------------------------------------------

  Widget _buildBrandPanel() {
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Container(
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
        ),

        _buildFloatingCircle(
          top: -130,
          right: -80,
          size: 350,
        ),

        _buildFloatingCircle(
          bottom: -130,
          left: -80,
          size: 350,
        ),

        Padding(
          padding: const EdgeInsets.all(55),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLogo(light: true),

                const Spacer(),

                const Text(
                  'One clinic.\nOne platform.\nEndless possibilities.',
                  style: TextStyle(
                    fontSize: 48,
                    height: 1.13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.8,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Bring your clinic operations together with '
                  'a workspace designed for modern healthcare.',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.8,
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 42),

                _featureRow(
                  Icons.people_alt_outlined,
                  'Manage patients effortlessly',
                ),
                _featureRow(
                  Icons.calendar_month_outlined,
                  'Organise appointments',
                ),
                _featureRow(
                  Icons.insights_outlined,
                  'Understand your clinic performance',
                ),

                const Spacer(),

                const Text(
                  'CLINICOS  •  BUILT FOR MODERN HEALTHCARE',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.5,
                    color: Colors.white54,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _featureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Icon(
            icon,
            color: const Color(0xFF79E5D6),
            size: 21,
          ),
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
      ),
    );
  }

  // --------------------------------------------------
  // REGISTRATION FORM
  // --------------------------------------------------

  Widget _buildRegistrationForm() {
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
                const SizedBox(height: 35),
              ],

              const Text(
                'Create your account',
                style: TextStyle(
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                  color: dark,
                  letterSpacing: -1.1,
                ),
              ),

              const SizedBox(height: 9),

              const Text(
                'Get started with your clinic management workspace.',
                style: TextStyle(
                  color: muted,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 30),

              _buildLabel('Full name'),
              const SizedBox(height: 9),

              _buildTextField(
                controller: _nameController,
                hint: 'Enter your full name',
                icon: Icons.person_outline_rounded,
                textCapitalization: TextCapitalization.words,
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

              const SizedBox(height: 20),

              _buildLabel('Email address'),
              const SizedBox(height: 9),

              _buildTextField(
                controller: _emailController,
                hint: 'name@example.com',
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  final email = value?.trim() ?? '';

                  if (!RegExp(
                    r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                  ).hasMatch(email)) {
                    return 'Enter a valid email address';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),

              _buildLabel('Password'),
              const SizedBox(height: 9),

              _buildTextField(
                controller: _passwordController,
                hint: 'Create a strong password',
                icon: Icons.lock_outline_rounded,
                obscureText: _obscurePassword,
                suffix: IconButton(
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: muted,
                  ),
                ),
                onChanged: (value) {
                  setState(() => _password = value);
                },
                validator: (value) {
                  if (value == null || value.length < 8) {
                    return 'Use at least 8 characters';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 12),

              _buildPasswordStrength(),

              const SizedBox(height: 20),

              _buildLabel('Confirm password'),
              const SizedBox(height: 9),

              _buildTextField(
                controller: _confirmPasswordController,
                hint: 'Re-enter your password',
                icon: Icons.lock_reset_outlined,
                obscureText: _obscureConfirmPassword,
                suffix: IconButton(
                  onPressed: () {
                    setState(() {
                      _obscureConfirmPassword =
                          !_obscureConfirmPassword;
                    });
                  },
                  icon: Icon(
                    _obscureConfirmPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: muted,
                  ),
                ),
                validator: (value) {
                  if (value != _passwordController.text) {
                    return 'Passwords do not match';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 20),

              _buildTermsCheckbox(),

              const SizedBox(height: 24),

              _buildRegisterButton(),

              const SizedBox(height: 25),

              Row(
                children: [
                  Expanded(
                    child: Divider(color: Colors.grey.shade300),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 13),
                    child: Text(
                      'ALREADY HAVE AN ACCOUNT?',
                      style: TextStyle(
                        color: muted,
                        fontSize: 10,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Divider(color: Colors.grey.shade300),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: dark,
                    side: const BorderSide(
                      color: Color(0xFFDCE5E7),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Sign in instead',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              const Center(
                child: Text(
                  'SECURE REGISTRATION  •  CLINICOS',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.3,
                    color: muted,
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

  // --------------------------------------------------
  // PASSWORD STRENGTH WIDGET
  // --------------------------------------------------

  Widget _buildPasswordStrength() {
    final score = _passwordStrength;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(5, (index) {
            return Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 5,
                margin: EdgeInsets.only(
                  right: index == 4 ? 0 : 5,
                ),
                decoration: BoxDecoration(
                  color: index < score
                      ? _strengthColor
                      : const Color(0xFFE6ECEE),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            );
          }),
        ),

        const SizedBox(height: 8),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _strengthLabel,
              style: TextStyle(
                fontSize: 11,
                color: _strengthColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Text(
              'Minimum 8 characters',
              style: TextStyle(
                color: muted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --------------------------------------------------
  // TERMS CHECKBOX
  // --------------------------------------------------

  Widget _buildTermsCheckbox() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22,
          height: 22,
          child: Checkbox(
            value: _acceptTerms,
            activeColor: primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            onChanged: (value) {
              setState(() {
                _acceptTerms = value ?? false;
              });
            },
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Wrap(
            children: [
              const Text(
                'I agree to the ',
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                  height: 1.6,
                ),
              ),
              GestureDetector(
                onTap: () {
                  _showMessage(
                    'Add your Terms and Conditions page URL here.',
                  );
                },
                child: const Text(
                  'Terms and Conditions',
                  style: TextStyle(
                    color: primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Text(
                ' and ',
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                ),
              ),
              GestureDetector(
                onTap: () {
                  _showMessage(
                    'Add your Privacy Policy page URL here.',
                  );
                },
                child: const Text(
                  'Privacy Policy.',
                  style: TextStyle(
                    color: primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // REGISTER BUTTON
  // --------------------------------------------------

  Widget _buildRegisterButton() {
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
              color: primary.withValues(alpha: 0.25),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _register,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: primary.withValues(alpha: 0.6),
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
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
                      'Create account',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(width: 12),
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

  // --------------------------------------------------
  // REUSABLE FORM ELEMENTS
  // --------------------------------------------------

  Widget _buildLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 13,
        color: dark,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool obscureText = false,
    Widget? suffix,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      obscureText: obscureText,
      validator: validator,
      onChanged: onChanged,
      style: const TextStyle(
        fontSize: 14,
        color: dark,
        fontWeight: FontWeight.w600,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Color(0xFFA4B0B5),
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        prefixIcon: Icon(
          icon,
          color: primary,
          size: 20,
        ),
        suffixIcon: suffix,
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Colors.redAccent,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Colors.redAccent,
            width: 1.5,
          ),
        ),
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

  // --------------------------------------------------
  // ANIMATED BACKGROUND
  // --------------------------------------------------

  Widget _buildFloatingCircle({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required double size,
  }) {
    return AnimatedBuilder(
      animation: _backgroundController,
      builder: (context, child) {
        final movement = _backgroundController.value * 15;

        return Positioned(
          top: top == null ? null : top + movement,
          bottom: bottom == null ? null : bottom + movement,
          left: left,
          right: right,
          child: Container(
            height: size,
            width: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.055),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
        );
      },
    );
  }
}
