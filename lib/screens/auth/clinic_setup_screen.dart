
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';

class ClinicSetupScreen extends StatefulWidget {
  const ClinicSetupScreen({super.key});

  @override
  State<ClinicSetupScreen> createState() =>
      _ClinicSetupScreenState();
}

class _ClinicSetupScreenState extends State<ClinicSetupScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  static const Color primary = Color(0xFF0D9488);
  static const Color dark = Color(0xFF102C35);
  static const Color muted = Color(0xFF7B8B91);

  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.09),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // NAVIGATION
  // --------------------------------------------------

  void _openCreateClinic() {
    if (_isLoggingOut) return;

    Navigator.pushNamed(context, '/create-clinic');
  }

  void _openJoinClinic() {
    if (_isLoggingOut) return;

    Navigator.pushNamed(context, '/join-clinic');
  }

  // --------------------------------------------------
  // LOGOUT
  // --------------------------------------------------

  Future<void> _logout() async {
    if (_isLoggingOut) return;

    setState(() => _isLoggingOut = true);

    try {
      await context.read<AuthProvider>().logout();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'Unable to sign out: ${error.toString().replaceFirst('Exception: ', '')}',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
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
          backgroundColor:
              isError ? Colors.redAccent : primary,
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
    final isDesktop = MediaQuery.sizeOf(context).width > 850;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9FA),
      body: SafeArea(
        child: isDesktop
            ? _desktopLayout()
            : _mobileLayout(),
      ),
    );
  }

  // --------------------------------------------------
  // MOBILE LAYOUT
  // --------------------------------------------------

  Widget _mobileLayout() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 35),
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 43),
              _heading(),
              const SizedBox(height: 30),
              _createCard(),
              const SizedBox(height: 17),
              _joinCard(),
              const SizedBox(height: 30),
              _helpSection(),
              const SizedBox(height: 25),
              _logoutButton(),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // DESKTOP LAYOUT
  // --------------------------------------------------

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
              padding: const EdgeInsets.all(55),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 550),
                child: FadeTransition(
                  opacity: _fade,
                  child: SlideTransition(
                    position: _slide,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _heading(),
                        const SizedBox(height: 35),
                        _createCard(),
                        const SizedBox(height: 18),
                        _joinCard(),
                        const SizedBox(height: 30),
                        _helpSection(),
                        const SizedBox(height: 25),
                        _logoutButton(),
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

  // --------------------------------------------------
  // HEADER
  // --------------------------------------------------

  Widget _header() {
    return Row(
      children: [
        _logo(),
        const Spacer(),
        TextButton.icon(
          onPressed: _isLoggingOut ? null : _logout,
          icon: _isLoggingOut
              ? const SizedBox(
                  height: 15,
                  width: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: muted,
                  ),
                )
              : const Icon(
                  Icons.logout_rounded,
                  size: 17,
                ),
          label: Text(
            _isLoggingOut ? 'Signing out...' : 'Sign out',
          ),
          style: TextButton.styleFrom(
            foregroundColor: muted,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // BRAND PANEL
  // --------------------------------------------------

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
              borderRadius: BorderRadius.circular(27),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
              ),
            ),
            child: const Icon(
              Icons.local_hospital_rounded,
              color: Colors.white,
              size: 48,
            ),
          ),
          const SizedBox(height: 35),
          const Text(
            'One platform.\nYour entire clinic.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 47,
              height: 1.12,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.8,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Create your clinic workspace or join your '
            'team using an invitation. Manage your practice '
            'from one simple platform.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              height: 1.8,
            ),
          ),
          const Spacer(),
          const Text(
            'CLINICOS  •  CLINIC MANAGEMENT REIMAGINED',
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

  // --------------------------------------------------
  // HEADING
  // --------------------------------------------------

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
                'WORKSPACE SETUP',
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
        const SizedBox(height: 23),
        const Text(
          'How would you like\nto get started?',
          style: TextStyle(
            color: dark,
            fontSize: 35,
            height: 1.15,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.4,
          ),
        ),
        const SizedBox(height: 13),
        const Text(
          'Choose how you want to access ClinicOS.',
          style: TextStyle(
            color: muted,
            fontSize: 14,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // OPTIONS
  // --------------------------------------------------

  Widget _createCard() {
    return _optionCard(
      icon: Icons.add_business_rounded,
      title: 'Create a new clinic',
      description:
          'Set up your clinic, add your first branch and '
          'start managing your practice.',
      tag: 'FOR CLINIC OWNERS',
      onTap: _openCreateClinic,
      primaryOption: true,
    );
  }

  Widget _joinCard() {
    return _optionCard(
      icon: Icons.group_add_rounded,
      title: 'Join an existing clinic',
      description:
          'Already part of a clinic? Join your team using '
          'an invitation code.',
      tag: 'FOR DOCTORS & STAFF',
      onTap: _openJoinClinic,
      primaryOption: false,
    );
  }

  Widget _optionCard({
    required IconData icon,
    required String title,
    required String description,
    required String tag,
    required VoidCallback onTap,
    required bool primaryOption,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isLoggingOut ? null : onTap,
        borderRadius: BorderRadius.circular(23),
        child: Ink(
          padding: const EdgeInsets.all(23),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: primaryOption
                  ? const Color(0xFFB9E6DC)
                  : const Color(0xFFE5ECEE),
              width: primaryOption ? 1.4 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF163C43)
                    .withValues(alpha: 0.045),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                height: 57,
                width: 57,
                decoration: BoxDecoration(
                  color: primaryOption
                      ? const Color(0xFFE4F5F1)
                      : const Color(0xFFF0F3F5),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  icon,
                  color: primaryOption ? primary : dark,
                  size: 27,
                ),
              ),
              const SizedBox(width: 17),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tag,
                      style: const TextStyle(
                        color: primary,
                        fontSize: 9,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      title,
                      style: const TextStyle(
                        color: dark,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      description,
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: primary,
                size: 17,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // HELP SECTION
  // --------------------------------------------------

  Widget _helpSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF7F6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: primary,
            size: 22,
          ),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Not sure what to choose?',
                  style: TextStyle(
                    color: dark,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'If you own or manage a clinic, create a new '
                  'clinic. If your clinic administrator has '
                  'invited you, choose join an existing clinic.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // LOGOUT BUTTON
  // --------------------------------------------------

  Widget _logoutButton() {
    return Center(
      child: TextButton.icon(
        onPressed: _isLoggingOut ? null : _logout,
        icon: _isLoggingOut
            ? const SizedBox(
                height: 15,
                width: 15,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: muted,
                ),
              )
            : const Icon(
                Icons.logout_rounded,
                size: 17,
              ),
        label: Text(
          _isLoggingOut
              ? 'Signing out...'
              : 'Sign out of your account',
        ),
        style: TextButton.styleFrom(
          foregroundColor: muted,
        ),
      ),
    );
  }

  // --------------------------------------------------
  // LOGO
  // --------------------------------------------------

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
}
