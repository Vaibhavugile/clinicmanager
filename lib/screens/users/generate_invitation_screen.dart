
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/clinic_provider.dart';
import '../../core/services/invitation_service.dart';

class GenerateInvitationScreen extends StatefulWidget {
  const GenerateInvitationScreen({super.key});

  @override
  State<GenerateInvitationScreen> createState() =>
      _GenerateInvitationScreenState();
}

class _GenerateInvitationScreenState
    extends State<GenerateInvitationScreen> {
  static const Color _primary = Color(0xFF2563EB);
  static const Color _background = Color(0xFFF5F7FB);
  static const Color _text = Color(0xFF172033);
  static const Color _muted = Color(0xFF7B8497);

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _maxUsesController = TextEditingController(text: '1');

  final InvitationService _invitationService = InvitationService();

  String _selectedRole = 'doctor';
  int _expiryDays = 7;
  bool _unlimitedUses = false;
  bool _isGenerating = false;

  final Set<String> _selectedBranchIds = {};

  InvitationResult? _generatedInvitation;

  final List<_RoleOption> _roles = const [
    _RoleOption(
      value: 'doctor',
      title: 'Doctor',
      subtitle: 'Medical professionals',
      icon: Icons.medical_services_outlined,
      color: Color(0xFF2563EB),
    ),
    _RoleOption(
      value: 'receptionist',
      title: 'Receptionist',
      subtitle: 'Front desk management',
      icon: Icons.support_agent_rounded,
      color: Color(0xFF0D9488),
    ),
    _RoleOption(
      value: 'staff',
      title: 'Staff',
      subtitle: 'Clinic operations',
      icon: Icons.badge_outlined,
      color: Color(0xFF7C3AED),
    ),
    _RoleOption(
      value: 'nurse',
      title: 'Nurse',
      subtitle: 'Patient care support',
      icon: Icons.health_and_safety_outlined,
      color: Color(0xFFDB6A8F),
    ),
  ];

  @override
  void dispose() {
    _emailController.dispose();
    _maxUsesController.dispose();
    super.dispose();
  }

  Future<void> _generateInvitation() async {
    if (_isGenerating) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final clinic = context.read<ClinicProvider>();

    final clinicId = clinic.clinicId;

    if (clinicId == null) {
      _showMessage('Please select a clinic first.');
      return;
    }

    if (_selectedBranchIds.isEmpty) {
      _showMessage('Please select at least one branch.');
      return;
    }

    final email = _emailController.text.trim();

    int? maxUses;

    if (!_unlimitedUses) {
      maxUses = int.tryParse(_maxUsesController.text.trim());

      if (maxUses == null || maxUses < 1) {
        _showMessage('Please enter a valid maximum use count.');
        return;
      }
    }

    setState(() {
      _isGenerating = true;
      _generatedInvitation = null;
    });

    try {
      final result = await _invitationService.createInvitation(
        clinicId: clinicId,
        branchIds: _selectedBranchIds.toList(),
        role: _selectedRole,
        expiresInDays: _expiryDays,
        invitedEmail: email.isEmpty ? null : email,
        maxUses: maxUses,
      );

      if (!mounted) return;

      setState(() {
        _generatedInvitation = result;
      });

      _showMessage('Invitation generated successfully.');
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        error.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  Future<void> _copyInvitationCode() async {
    final invitation = _generatedInvitation;

    if (invitation == null) return;

    await Clipboard.setData(
      ClipboardData(text: invitation.code),
    );

    if (!mounted) return;

    _showMessage('Invitation code copied.');
  }

  Future<void> _copyInvitationMessage() async {
    final invitation = _generatedInvitation;

    if (invitation == null) return;

    final clinic = context.read<ClinicProvider>();

    final message = '''
You have been invited to join ${clinic.clinicName ?? 'our clinic'} on ClinicOS.

Your invitation code:

${invitation.code}

Please open ClinicOS and select "Join Clinic" to enter this code.

This invitation expires on ${_formatDate(invitation.expiresAt)}.
''';

    await Clipboard.setData(
      ClipboardData(text: message.trim()),
    );

    if (!mounted) return;

    _showMessage('Invitation message copied. You can now share it.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ClinicProvider>(
      builder: (context, clinic, child) {
        return Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            surfaceTintColor: Colors.white,
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: _text,
              ),
            ),
            title: const Text(
              'Generate invitation',
              style: TextStyle(
                color: _text,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 850;

                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 32 : 18,
                    vertical: 24,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: 850,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildHeader(clinic),
                            const SizedBox(height: 25),
                            _buildRoleSection(isWide),
                            const SizedBox(height: 25),
                            _buildEmailSection(),
                            const SizedBox(height: 25),
                            _buildBranchSection(clinic),
                            const SizedBox(height: 25),
                            _buildExpirySection(),
                            const SizedBox(height: 25),
                            _buildUsageSection(),
                            const SizedBox(height: 28),
                            _buildGenerateButton(),
                            if (_generatedInvitation != null) ...[
                              const SizedBox(height: 25),
                              _buildGeneratedResult(),
                            ],
                            const SizedBox(height: 35),
                          ],
                        ),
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

  Widget _buildHeader(ClinicProvider clinic) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1D4ED8),
            Color(0xFF3B82F6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 43,
            width: 43,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.17),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.mail_outline_rounded,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(height: 17),
          const Text(
            'Invite your team',
            style: TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Generate a secure invitation for ${clinic.clinicName ?? 'your clinic'} and give your team the access they need.',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 15,
                color: Colors.white70,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  clinic.branchName ?? 'Select branch access below',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoleSection(bool isWide) {
    return _sectionCard(
      title: 'Choose a role',
      subtitle: 'Select the team member access level.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 550 ? 2 : 1;

          const spacing = 11.0;

          final width =
              (constraints.maxWidth - spacing * (columns - 1)) /
                  columns;

          return Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: _roles.map((role) {
              final selected = _selectedRole == role.value;

              return SizedBox(
                width: width,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _selectedRole = role.value;
                      _generatedInvitation = null;
                    });
                  },
                  borderRadius: BorderRadius.circular(13),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: selected
                          ? role.color.withOpacity(0.06)
                          : const Color(0xFFFAFBFD),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: selected
                            ? role.color
                            : const Color(0xFFE8ECF3),
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          height: 40,
                          width: 40,
                          decoration: BoxDecoration(
                            color: role.color.withOpacity(0.11),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            role.icon,
                            color: role.color,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                role.title,
                                style: const TextStyle(
                                  color: _text,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                role.subtitle,
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          color: selected
                              ? role.color
                              : const Color(0xFFCBD2DE),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Widget _buildEmailSection() {
    return _sectionCard(
      title: 'Email restriction',
      subtitle: 'Optional. Restrict this invitation to one email address.',
      child: TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        decoration: _inputDecoration(
          hint: 'Enter email address',
          icon: Icons.email_outlined,
        ),
        validator: (value) {
          final email = value?.trim() ?? '';

          if (email.isEmpty) return null;

          final valid = RegExp(
            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
          ).hasMatch(email);

          if (!valid) return 'Enter a valid email address.';

          return null;
        },
        onChanged: (_) {
          setState(() => _generatedInvitation = null);
        },
      ),
    );
  }

  Widget _buildBranchSection(ClinicProvider clinic) {
    final branches = clinic.branches;

    return _sectionCard(
      title: 'Branch access',
      subtitle: 'Select the branches this team member can access.',
      trailing: TextButton(
        onPressed: branches.isEmpty
            ? null
            : () {
                setState(() {
                  if (_selectedBranchIds.length == branches.length) {
                    _selectedBranchIds.clear();
                  } else {
                    _selectedBranchIds
                      ..clear()
                      ..addAll(
                        branches
                            .map((branch) => branch['id'] as String)
                            .toList(),
                      );
                  }

                  _generatedInvitation = null;
                });
              },
        child: Text(
          _selectedBranchIds.length == branches.length
              ? 'Clear all'
              : 'Select all',
          style: const TextStyle(
            color: _primary,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
      child: branches.isEmpty
          ? _emptyBranches()
          : Column(
              children: branches.map((branch) {
                final id = branch['id'] as String;
                final name =
                    (branch['name'] ?? 'Unnamed branch').toString();

                final selected = _selectedBranchIds.contains(id);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        if (selected) {
                          _selectedBranchIds.remove(id);
                        } else {
                          _selectedBranchIds.add(id);
                        }

                        _generatedInvitation = null;
                      });
                    },
                    borderRadius: BorderRadius.circular(11),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFEAF1FF)
                            : const Color(0xFFFAFBFD),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: selected
                              ? _primary
                              : const Color(0xFFE9EDF4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            color: selected ? _primary : _muted,
                            size: 19,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                color: _text,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Checkbox(
                            value: selected,
                            activeColor: _primary,
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selectedBranchIds.add(id);
                                } else {
                                  _selectedBranchIds.remove(id);
                                }

                                _generatedInvitation = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _emptyBranches() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: Color(0xFFCA8A04),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'No accessible branches are available. Check your clinic membership and branch assignments.',
              style: TextStyle(
                color: Color(0xFF855D12),
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpirySection() {
    return _sectionCard(
      title: 'Invitation expiry',
      subtitle: 'Choose how long this invitation remains valid.',
      child: Wrap(
        spacing: 9,
        runSpacing: 9,
        children: [
          _expiryOption(1, '1 day'),
          _expiryOption(3, '3 days'),
          _expiryOption(7, '7 days'),
          _expiryOption(14, '14 days'),
          _expiryOption(30, '30 days'),
          _expiryOption(90, '90 days'),
        ],
      ),
    );
  }

  Widget _expiryOption(int days, String label) {
    final selected = _expiryDays == days;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _expiryDays = days;
          _generatedInvitation = null;
        });
      },
      selectedColor: const Color(0xFFEAF1FF),
      backgroundColor: const Color(0xFFF7F8FA),
      side: BorderSide(
        color: selected
            ? _primary
            : const Color(0xFFE8ECF3),
      ),
      labelStyle: TextStyle(
        color: selected ? _primary : _muted,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      showCheckmark: false,
    );
  }

  Widget _buildUsageSection() {
    return _sectionCard(
      title: 'Invitation usage',
      subtitle: 'Control how many times this invitation can be accepted.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Unlimited uses',
              style: TextStyle(
                color: _text,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: const Text(
              'Allow multiple users to use this code.',
              style: TextStyle(
                color: _muted,
                fontSize: 11,
              ),
            ),
            activeTrackColor: _primary,
            value: _unlimitedUses,
            onChanged: (value) {
              setState(() {
                _unlimitedUses = value;
                _generatedInvitation = null;
              });
            },
          ),
          if (!_unlimitedUses) ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _maxUsesController,
              keyboardType: TextInputType.number,
              decoration: _inputDecoration(
                hint: 'Maximum uses',
                icon: Icons.people_outline_rounded,
              ),
              validator: (value) {
                if (_unlimitedUses) return null;

                final number = int.tryParse(value ?? '');

                if (number == null || number < 1) {
                  return 'Enter a valid number.';
                }

                return null;
              },
              onChanged: (_) {
                setState(() => _generatedInvitation = null);
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGenerateButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isGenerating ? null : _generateInvitation,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primary,
          disabledBackgroundColor: _primary.withOpacity(0.5),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isGenerating
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.send_rounded, size: 19),
                  SizedBox(width: 9),
                  Text(
                    'Generate invitation',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildGeneratedResult() {
    final invitation = _generatedInvitation!;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFB7E4CB),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F8EF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF16A34A),
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invitation created',
                      style: TextStyle(
                        color: _text,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Your invitation code is ready.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'INVITATION CODE',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 17,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F6FC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFE3EAF5),
              ),
            ),
            child: SelectableText(
              invitation.code,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _primary,
                fontSize: 23,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
              ),
            ),
          ),
          const SizedBox(height: 17),
          _resultDetail(
            Icons.calendar_today_outlined,
            'Expires on',
            _formatDate(invitation.expiresAt),
          ),
          const SizedBox(height: 10),
          _resultDetail(
            Icons.badge_outlined,
            'Invitation ID',
            invitation.invitationId,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _copyInvitationCode,
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: const Text('Copy code'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _primary,
                    side: const BorderSide(color: _primary),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _copyInvitationMessage,
                  icon: const Icon(Icons.share_outlined, size: 17),
                  label: const Text('Copy message'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          const Text(
            'Share this code only with the intended team member. They can enter it from the Join Clinic screen.',
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultDetail(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Icon(icon, color: _muted, size: 16),
        const SizedBox(width: 9),
        Text(
          '$label:',
          style: const TextStyle(
            color: _muted,
            fontSize: 11,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: _text,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE9EDF4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: _text,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 17),
          child,
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: Color(0xFFADB5C2),
        fontSize: 12,
      ),
      prefixIcon: Icon(
        icon,
        color: _muted,
        size: 19,
      ),
      filled: true,
      fillColor: const Color(0xFFFAFBFD),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 15,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: Color(0xFFE7EBF2),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: Color(0xFFE7EBF2),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: _primary,
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: Colors.redAccent,
        ),
      ),
    );
  }
}

class _RoleOption {
  const _RoleOption({
    required this.value,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String value;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
}
