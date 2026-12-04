
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isLoading = false;
  bool _emailSent = false;

  static const Color primary = Color(0xFF0D9488);
  static const Color dark = Color(0xFF102C35);
  static const Color muted = Color(0xFF7B8B91);

  @override
  void initState() {
    super.initState();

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
    _emailController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // SEND RESET EMAIL
  // --------------------------------------------------

  Future<void> _sendResetEmail() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = context.read<AuthProvider>();

      final success = await authProvider.resetPassword(
        email: _emailController.text.trim(),
      );

      if (!mounted) return;

      if (!success) {
        _showMessage(
          authProvider.errorMessage ??
              'Unable to send reset email. Please try again.',
          isError: true,
        );
        return;
      }

      setState(() => _emailSent = true);

      _animationController
        ..reset()
        ..forward();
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

  // --------------------------------------------------
  // MESSAGE
  // --------------------------------------------------

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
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
          padding: const EdgeInsets.fromLTRB(24, 38, 24, 30),
          child: _buildContent(),
        ),
      ],
    );
  }

  Widget _buildMobileHeader() {
    return SizedBox(
      height: 215,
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
            right: -30,
            child: _circle(190),
          ),
          Positioned(
            bottom: -120,
            left: 20,
            child: _circle(190),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 27, 28, 28),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLogo(light: true),
                  const Spacer(),
                  const Text(
                    'Account\nrecovery.',
                    style: TextStyle(
                      fontSize: 36,
                      height: 1.08,
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.3,
                    ),
                  ),
                  const SizedBox(height: 9),
                  const Text(
                    'Let’s help you get back in.',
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
              padding: const EdgeInsets.all(55),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 440,
                ),
                child: _buildContent(),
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
      child: Padding(
        padding: const EdgeInsets.all(55),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLogo(light: true),
              const Spacer(),
              const Icon(
                Icons.shield_outlined,
                color: Color(0xFF79E5D6),
                size: 65,
              ),
              const SizedBox(height: 35),
              const Text(
                'Your account.\nYour clinic.\nYour control.',
                style: TextStyle(
                  fontSize: 49,
                  height: 1.12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.8,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'We make it simple and secure to regain '
                'access to your ClinicOS workspace.',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.8,
                  color: Colors.white70,
                ),
              ),
              const Spacer(),
              const Text(
                'CLINICOS  •  SECURE ACCOUNT ACCESS',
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
    );
  }

  // --------------------------------------------------
  // MAIN CONTENT
  // --------------------------------------------------

  Widget _buildContent() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 450),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.08),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: _emailSent
              ? _buildSuccessContent()
              : _buildFormContent(),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // FORM CONTENT
  // --------------------------------------------------

  Widget _buildFormContent() {
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('forgot-form'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLogo(),
          const SizedBox(height: 48),

          _buildIconBox(Icons.lock_reset_rounded),

          const SizedBox(height: 28),

          const Text(
            'Forgot your password?',
            style: TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.w900,
              color: dark,
              letterSpacing: -1.2,
            ),
          ),

          const SizedBox(height: 11),

          const Text(
            'Enter the email address associated with your account. '
            'We’ll send you a link to reset your password.',
            style: TextStyle(
              fontSize: 14,
              height: 1.7,
              color: muted,
            ),
          ),

          const SizedBox(height: 35),

          const Text(
            'Email address',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: dark,
            ),
          ),

          const SizedBox(height: 10),

          TextFormField(
            controller: _emailController,
            enabled: !_isLoading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            onFieldSubmitted: (_) => _sendResetEmail(),
            validator: (value) {
              final email = value?.trim() ?? '';

              if (email.isEmpty) {
                return 'Email address is required';
              }

              if (!RegExp(
                r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
              ).hasMatch(email)) {
                return 'Enter a valid email address';
              }

              return null;
            },
            decoration: _inputDecoration(
              hint: 'name@example.com',
              icon: Icons.email_outlined,
            ),
          ),

          const SizedBox(height: 28),

          _buildPrimaryButton(
            label: 'Send reset link',
            onPressed: _sendResetEmail,
          ),

          const SizedBox(height: 25),

          _buildBackButton(),

          const SizedBox(height: 35),

          _buildSecurityNote(),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SUCCESS CONTENT
  // --------------------------------------------------

  Widget _buildSuccessContent() {
    return Column(
      key: const ValueKey('forgot-success'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLogo(),

        const SizedBox(height: 55),

        Container(
          height: 85,
          width: 85,
          decoration: BoxDecoration(
            color: const Color(0xFFE5F7F3),
            borderRadius: BorderRadius.circular(26),
          ),
          child: const Icon(
            Icons.mark_email_read_rounded,
            color: primary,
            size: 43,
          ),
        ),

        const SizedBox(height: 32),

        const Text(
          'Check your inbox.',
          style: TextStyle(
            fontSize: 31,
            fontWeight: FontWeight.w900,
            color: dark,
            letterSpacing: -1.2,
          ),
        ),

        const SizedBox(height: 14),

        const Text(
          'If an account exists for this email address, '
          'you will receive a password reset link shortly.',
          style: TextStyle(
            fontSize: 14,
            height: 1.7,
            color: muted,
          ),
        ),

        const SizedBox(height: 25),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: const Color(0xFFEAF7F5),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: primary.withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.email_outlined,
                color: primary,
                size: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _emailController.text.trim(),
                  style: const TextStyle(
                    color: dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 28),

        _buildPrimaryButton(
          label: 'Back to login',
          onPressed: () => Navigator.pop(context),
        ),

        const SizedBox(height: 15),

        Center(
          child: TextButton(
            onPressed: _isLoading ? null : _sendResetEmail,
            child: const Text(
              'Send another reset email',
              style: TextStyle(
                color: primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),

        const SizedBox(height: 25),

        _buildSecurityNote(),
      ],
    );
  }

  // --------------------------------------------------
  // REUSABLE COMPONENTS
  // --------------------------------------------------

  Widget _buildIconBox(IconData icon) {
    return Container(
      height: 77,
      width: 77,
      decoration: BoxDecoration(
        color: const Color(0xFFE6F6F3),
        borderRadius: BorderRadius.circular(23),
      ),
      child: Icon(
        icon,
        size: 38,
        color: primary,
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required VoidCallback onPressed,
  }) {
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
          onPressed: _isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor:
                primary.withValues(alpha: 0.6),
            foregroundColor: Colors.white,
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
                    strokeWidth: 2.2,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 19,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton.icon(
        onPressed: _isLoading
            ? null
            : () => Navigator.pop(context),
        icon: const Icon(
          Icons.arrow_back_rounded,
          size: 18,
        ),
        label: const Text(
          'Back to login',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: dark,
          side: const BorderSide(
            color: Color(0xFFDCE5E7),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildSecurityNote() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.shield_outlined,
          size: 17,
          color: primary,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'Your account security matters to us.',
            style: TextStyle(
              color: Colors.blueGrey.shade500,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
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
