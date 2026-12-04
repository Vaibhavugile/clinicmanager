
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/clinic_provider.dart';
import '../../core/services/member_management_service.dart';

class EditMemberScreen extends StatefulWidget {
  final String clinicId;
  final String memberId;
  final String memberName;
  final String initialRole;
  final List<String> initialBranchIds;

  const EditMemberScreen({
    super.key,
    required this.clinicId,
    required this.memberId,
    required this.memberName,
    required this.initialRole,
    required this.initialBranchIds,
  });

  @override
  State<EditMemberScreen> createState() => _EditMemberScreenState();
}

class _EditMemberScreenState extends State<EditMemberScreen> {
  final _service = MemberManagementService();

  static const List<String> _roles = [
    'doctor',
    'receptionist',
    'nurse',
    'staff',
  ];

  late String _selectedRole;
  late Set<String> _selectedBranches;

  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final role = widget.initialRole.toLowerCase();

    _selectedRole = _roles.contains(role) ? role : 'staff';
    _selectedBranches = widget.initialBranchIds.toSet();
  }

  String _branchId(dynamic branch) {
    if (branch is Map) {
      return (branch['id'] ??
              branch['branchId'] ??
              branch['branch_id'] ??
              '')
          .toString();
    }

    try {
      return (branch.id ?? branch.branchId ?? '').toString();
    } catch (_) {
      return '';
    }
  }

  String _branchName(dynamic branch) {
    if (branch is Map) {
      return (branch['name'] ??
              branch['branchName'] ??
              branch['branch_name'] ??
              'Unnamed branch')
          .toString();
    }

    try {
      return (branch.name ?? branch.branchName ?? 'Unnamed branch')
          .toString();
    } catch (_) {
      return 'Unnamed branch';
    }
  }

  Future<void> _save() async {
    if (_selectedBranches.isEmpty) {
      _showMessage('Select at least one branch.');
      return;
    }

    setState(() => _saving = true);

    try {
      await _service.updateMember(
        clinicId: widget.clinicId,
        memberId: widget.memberId,
        role: _selectedRole,
        branchIds: _selectedBranches.toList(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Team member updated successfully.'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _showMessage(String message) {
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
    final branches = clinicProvider.branches;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172033),
        elevation: 0,
        title: const Text(
          'Edit team member',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildMemberHeader(),
                const SizedBox(height: 24),
                _buildSectionTitle('Member role'),
                const SizedBox(height: 10),
                _buildRoleSelector(),
                const SizedBox(height: 28),
                _buildSectionTitle('Branch access'),
                const SizedBox(height: 6),
                const Text(
                  'Choose which clinic branches this member can access.',
                  style: TextStyle(
                    color: Color(0xFF788397),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                if (branches.isEmpty)
                  _buildEmptyBranches()
                else
                  ...branches.map((branch) {
                    final id = _branchId(branch);
                    final name = _branchName(branch);

                    if (id.isEmpty) {
                      return const SizedBox.shrink();
                    }

                    final selected = _selectedBranches.contains(id);

                    return _buildBranchTile(
                      id: id,
                      name: name,
                      selected: selected,
                    );
                  }),
                const SizedBox(height: 18),
                _buildSelectionSummary(),
                const SizedBox(height: 30),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade400,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.3,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save changes',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMemberHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE9ECF3)),
      ),
      child: Row(
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              color: const Color(0xFFEDEBFF),
              borderRadius: BorderRadius.circular(17),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              color: Color(0xFF4F46E5),
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.memberName.isEmpty
                      ? 'Team member'
                      : widget.memberName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF172033),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Update role and branch permissions',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8993A5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: Color(0xFF172033),
      ),
    );
  }

  Widget _buildRoleSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE5E8F0)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedRole,
          isExpanded: true,
          borderRadius: BorderRadius.circular(14),
          items: _roles.map((role) {
            return DropdownMenuItem(
              value: role,
              child: Text(
                _roleLabel(role),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() => _selectedRole = value);
          },
        ),
      ),
    );
  }

  Widget _buildBranchTile({
    required String id,
    required String name,
    required bool selected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          setState(() {
            if (selected) {
              _selectedBranches.remove(id);
            } else {
              _selectedBranches.add(id);
            }
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFEEEEFF) : Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected
                  ? const Color(0xFF7770EA)
                  : const Color(0xFFE5E8F0),
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                color: selected
                    ? const Color(0xFF4F46E5)
                    : const Color(0xFF8993A5),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF253047),
                  ),
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected
                    ? const Color(0xFF4F46E5)
                    : const Color(0xFFADB5C4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyBranches() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Text(
        'No branches are available for this clinic.',
        style: TextStyle(color: Color(0xFF788397)),
      ),
    );
  }

  Widget _buildSelectionSummary() {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_outline_rounded,
          color: Color(0xFF4F46E5),
          size: 18,
        ),
        const SizedBox(width: 8),
        Text(
          '${_selectedBranches.length} branch(es) selected',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF5F6B80),
          ),
        ),
      ],
    );
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'doctor':
        return 'Doctor';
      case 'receptionist':
        return 'Receptionist';
      case 'nurse':
        return 'Nurse';
      case 'staff':
        return 'Staff';
      default:
        return role;
    }
  }
}
