
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../core/services/join_clinic_service.dart';
import '../../providers/auth_provider.dart';

class VerifyClinicInvitationScreen extends StatefulWidget {
  final String invitationCode;

  const VerifyClinicInvitationScreen({
    super.key,
    required this.invitationCode,
  });

  @override
  State<VerifyClinicInvitationScreen> createState() =>
      _VerifyClinicInvitationScreenState();
}

class _VerifyClinicInvitationScreenState
    extends State<VerifyClinicInvitationScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  static const Color primary = Color(0xFF0D9488);
  static const Color dark = Color(0xFF102C35);
  static const Color muted = Color(0xFF7B8B91);

  bool _isJoining = false;
  bool _isVerified = false;

  // True once JoinClinicService has successfully created membership.
  // Subsequent attempts only refresh the session, avoiding duplicate joins.
  bool _membershipCreated = false;

  String? _errorMessage;

  String get _normalisedCode =>
      widget.invitationCode.trim().replaceAll(
        RegExp(r'\s+'),
        '',
      ).toUpperCase();

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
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
  // JOIN CLINIC
  // --------------------------------------------------

  Future<void> _joinClinic() async {
    if (_isJoining || _isVerified) return;

    setState(() {
      _isJoining = true;
      _errorMessage = null;
    });

    try {
      // Only create membership once.
      if (!_membershipCreated) {
        final service = JoinClinicService();

        await service.joinWithInvitation(
          code: _normalisedCode,
        );

        _membershipCreated = true;
      }

      if (!mounted) return;

      // Refresh authenticated user, profile and clinic membership.
      final authProvider = context.read<AuthProvider>();

      await authProvider.refreshSession();

      if (!mounted) return;

      // Do not navigate until the clinic session is ready.
      if (!authProvider.isReadyForApp) {
        setState(() {
          _errorMessage =
              'Your invitation has been accepted, but your '
              'workspace is still being prepared. Tap below '
              'to try refreshing your session again.';
        });
        return;
      }

      setState(() {
        _isVerified = true;
        _errorMessage = null;
      });

      await Future.delayed(
        const Duration(milliseconds: 700),
      );

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.dashboard,
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = error
            .toString()
            .replaceFirst('Exception: ', '')
            .trim();
      });
    } finally {
      if (mounted) {
        setState(() => _isJoining = false);
      }
    }
  }

  // --------------------------------------------------
  // COPY INVITATION CODE
  // --------------------------------------------------

  Future<void> _copyCode() async {
    await Clipboard.setData(
      ClipboardData(text: _normalisedCode),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Invitation code copied.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // --------------------------------------------------
  // BUILD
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
      padding: const EdgeInsets.fromLTRB(23, 22, 23, 35),
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 55),
              _verificationIcon(),
              const SizedBox(height: 35),
              _heading(),
              const SizedBox(height: 30),
              _invitationCard(),
              const SizedBox(height: 27),
              _joinButton(),
              const SizedBox(height: 20),
              _securityNote(),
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
                constraints: const BoxConstraints(maxWidth: 470),
                child: FadeTransition(
                  opacity: _fade,
                  child: SlideTransition(
                    position: _slide,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _heading(),
                        const SizedBox(height: 35),
                        _invitationCard(),
                        const SizedBox(height: 27),
                        _joinButton(),
                        const SizedBox(height: 22),
                        _securityNote(),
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
          onPressed: _isJoining
              ? null
              : () => Navigator.maybePop(context),
          icon: const Icon(
            Icons.arrow_back_rounded,
            size: 17,
          ),
          label: const Text('Back'),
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
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              color: Colors.white,
              size: 46,
            ),
          ),
          const SizedBox(height: 35),
          const Text(
            'A secure way\nto join your team.',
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
            'Your clinic invitation determines your '
            'workspace access and assigned permissions.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              height: 1.8,
            ),
          ),
          const Spacer(),
          const Text(
            'CLINICOS  •  SECURE TEAM ACCESS',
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
  // VERIFICATION ICON
  // --------------------------------------------------

  Widget _verificationIcon() {
    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        height: 125,
        width: 125,
        decoration: BoxDecoration(
          color: _isVerified
              ? const Color(0xFFE1F6EB)
              : const Color(0xFFE4F5F1),
          borderRadius: BorderRadius.circular(38),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: Icon(
            _isVerified
                ? Icons.check_circle_rounded
                : Icons.verified_user_rounded,
            key: ValueKey(_isVerified),
            color: _isVerified
                ? const Color(0xFF16A36A)
                : primary,
            size: 65,
          ),
        ),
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
                Icons.shield_outlined,
                color: primary,
                size: 15,
              ),
              SizedBox(width: 7),
              Text(
                'INVITATION CONFIRMATION',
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
        Text(
          _isVerified
              ? 'You are all set!'
              : 'Confirm your invitation',
          style: const TextStyle(
            color: dark,
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.3,
          ),
        ),
        const SizedBox(height: 11),
        Text(
          _isVerified
              ? 'Your clinic membership has been created.'
              : 'Review your invitation code and continue '
                  'to join your clinic workspace.',
          style: const TextStyle(
            color: muted,
            fontSize: 14,
            height: 1.7,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // INVITATION CARD
  // --------------------------------------------------

  Widget _invitationCard() {
    return Container(
      padding: const EdgeInsets.all(23),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: const Color(0xFFE5ECEE),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR INVITATION CODE',
            style: TextStyle(
              color: muted,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  _normalisedCode,
                  style: const TextStyle(
                    color: dark,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copy code',
                onPressed: _copyCode,
                icon: const Icon(
                  Icons.copy_rounded,
                  color: primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          const Divider(color: Color(0xFFEAF0F1)),
          const SizedBox(height: 15),
          _infoRow(
            Icons.admin_panel_settings_outlined,
            'Access role',
            'Assigned by clinic administrator',
          ),
          const SizedBox(height: 16),
          _infoRow(
            Icons.location_city_outlined,
            'Clinic access',
            'Based on invitation permissions',
          ),
          const SizedBox(height: 16),
          _infoRow(
            Icons.lock_outline_rounded,
            'Security',
            'Verified invitation required',
          ),
        ],
      ),
    );
  }

  Widget _infoRow(
    IconData icon,
    String title,
    String description,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: primary, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: dark,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  color: muted,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // JOIN BUTTON AND ERROR MESSAGE
  // --------------------------------------------------

  Widget _joinButton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_errorMessage != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEEEE),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.redAccent,
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        SizedBox(
          width: double.infinity,
          height: 57,
          child: ElevatedButton(
            onPressed: _isJoining || _isVerified
                ? null
                : _joinClinic,
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor:
                  primary.withValues(alpha: 0.55),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            child: _isJoining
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
                        _isVerified
                            ? 'Invitation accepted'
                            : _membershipCreated
                                ? 'Retry workspace connection'
                                : 'Accept and join clinic',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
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
      ],
    );
  }

  // --------------------------------------------------
  // SECURITY NOTE
  // --------------------------------------------------

  Widget _securityNote() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          color: muted,
          size: 17,
        ),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Your role and branch permissions are determined '
            'by the clinic invitation, not by information '
            'entered in this app.',
            style: TextStyle(
              color: muted,
              fontSize: 11,
              height: 1.6,
            ),
          ),
        ),
      ],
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
