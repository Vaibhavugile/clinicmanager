
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

class JoinClinicScreen extends StatefulWidget {
  const JoinClinicScreen({super.key});

  @override
  State<JoinClinicScreen> createState() => _JoinClinicScreenState();
}

class _JoinClinicScreenState extends State<JoinClinicScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  static const Color primary = Color(0xFF0D9488);
  static const Color dark = Color(0xFF102C35);
  static const Color muted = Color(0xFF7B8B91);

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.09),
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
    _codeController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // INVITATION CODE
  // --------------------------------------------------

  String _normaliseCode(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), '').toUpperCase();
  }

  Future<void> _continue() async {
    if (_isLoading) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final code = _normaliseCode(_codeController.text);

    if (code.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      await Navigator.pushNamed(
        context,
        '/verify-clinic-invitation',
        arguments: code,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // --------------------------------------------------
  // CLIPBOARD
  // --------------------------------------------------

  Future<void> _pasteCode() async {
    if (_isLoading) return;

    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);

      if (!mounted || data?.text == null) return;

      final code = _normaliseCode(data!.text!);

      _codeController.value = TextEditingValue(
        text: code,
        selection: TextSelection.collapsed(
          offset: code.length,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to paste invitation code.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width > 900;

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
  // MOBILE
  // --------------------------------------------------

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
              const SizedBox(height: 55),
              _illustration(),
              const SizedBox(height: 35),
              _heading(),
              const SizedBox(height: 32),
              _invitationForm(),
              const SizedBox(height: 25),
              _helpCard(),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // DESKTOP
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
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _heading(),
                        const SizedBox(height: 38),
                        _invitationForm(),
                        const SizedBox(height: 30),
                        _helpCard(),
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
          onPressed: _isLoading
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
              Icons.groups_rounded,
              color: Colors.white,
              size: 47,
            ),
          ),
          const SizedBox(height: 35),
          const Text(
            'Your team.\nOne workspace.',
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
            'Join your clinic team and access the tools '
            'you need to manage your daily work.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              height: 1.8,
            ),
          ),
          const Spacer(),
          _feature(
            Icons.verified_user_outlined,
            'Secure invitation-based access',
          ),
          const SizedBox(height: 18),
          _feature(
            Icons.people_outline_rounded,
            'Connect with your clinic team',
          ),
          const SizedBox(height: 18),
          _feature(
            Icons.dashboard_outlined,
            'Access your assigned workspace',
          ),
          const Spacer(),
          const Text(
            'CLINICOS  •  BETTER CARE, TOGETHER',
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

  Widget _feature(IconData icon, String label) {
    return Row(
      children: [
        Icon(
          icon,
          color: const Color(0xFF8BE5D8),
          size: 21,
        ),
        const SizedBox(width: 13),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // ILLUSTRATION
  // --------------------------------------------------

  Widget _illustration() {
    return Center(
      child: Container(
        height: 125,
        width: 125,
        decoration: BoxDecoration(
          color: const Color(0xFFE4F5F1),
          borderRadius: BorderRadius.circular(38),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(
              Icons.business_rounded,
              color: primary,
              size: 65,
            ),
            Positioned(
              right: 12,
              bottom: 12,
              child: Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFF6F9FA),
                    width: 4,
                  ),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
            ),
          ],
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
                Icons.group_add_rounded,
                color: primary,
                size: 15,
              ),
              SizedBox(width: 7),
              Text(
                'JOIN YOUR CLINIC',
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
          'Join your clinic',
          style: TextStyle(
            color: dark,
            fontSize: 33,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.3,
          ),
        ),
        const SizedBox(height: 11),
        const Text(
          'Enter the invitation code shared by your '
          'clinic administrator to get started.',
          style: TextStyle(
            color: muted,
            fontSize: 14,
            height: 1.7,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // INVITATION FORM
  // --------------------------------------------------

  Widget _invitationForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Invitation code',
            style: TextStyle(
              color: dark,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 11),
          TextFormField(
            controller: _codeController,
            enabled: !_isLoading,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            maxLength: 30,
            style: const TextStyle(
              color: dark,
              fontWeight: FontWeight.w800,
              fontSize: 17,
              letterSpacing: 2,
            ),
            decoration: InputDecoration(
              hintText: 'ENTER YOUR CODE',
              hintStyle: const TextStyle(
                color: Color(0xFFA4B0B5),
                fontSize: 12,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w600,
              ),
              prefixIcon: const Icon(
                Icons.key_rounded,
                color: primary,
              ),
              suffixIcon: IconButton(
                tooltip: 'Paste code',
                icon: const Icon(
                  Icons.content_paste_rounded,
                  color: primary,
                ),
                onPressed: _isLoading ? null : _pasteCode,
              ),
              counterText: '',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 17,
                vertical: 20,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(
                  color: Color(0xFFE4EBED),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(
                  color: Color(0xFFE4EBED),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(
                  color: primary,
                  width: 1.5,
                ),
              ),
            ),
            validator: (value) {
              final code = _normaliseCode(value ?? '');

              if (code.isEmpty) {
                return 'Please enter your invitation code';
              }

              if (code.length < 4) {
                return 'Please enter a valid invitation code';
              }

              return null;
            },
            onChanged: (value) {
              final normalised = _normaliseCode(value);

              if (value != normalised) {
                _codeController.value = TextEditingValue(
                  text: normalised,
                  selection: TextSelection.collapsed(
                    offset: normalised.length,
                  ),
                );
              }
            },
            onFieldSubmitted: (_) => _continue(),
          ),
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _continue,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    primary.withValues(alpha: 0.6),
                elevation: 0,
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
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Continue with invitation',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(width: 10),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 19,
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
  // HELP CARD
  // --------------------------------------------------

  Widget _helpCard() {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF7F6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: primary,
            size: 22,
          ),
          SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Where can I find my code?',
                  style: TextStyle(
                    color: dark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Ask your clinic administrator to generate '
                  'an invitation and share the code with you. '
                  'Invitation access depends on the role and '
                  'permissions assigned by the administrator.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.65,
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
