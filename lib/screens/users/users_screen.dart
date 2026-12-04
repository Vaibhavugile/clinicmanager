
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/clinic_provider.dart';
import '../../core/services/invitation_service.dart';
import '../../core/services/member_management_service.dart';

import 'generate_invitation_screen.dart';
import 'edit_member_screen.dart';
import 'invitation_acceptance_history_screen.dart';
import 'inactive_members_screen.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  final TextEditingController _searchController =
      TextEditingController();

  final InvitationService _invitationService =
      InvitationService();

  final MemberManagementService _memberService =
      MemberManagementService();

  String _selectedRole = 'all';
  String _searchQuery = '';

  static const Color primary = Color(0xFF4F46E5);
  static const Color background = Color(0xFFF6F7FB);
  static const Color textDark = Color(0xFF172033);
  static const Color textMuted = Color(0xFF8490A3);

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    _searchController.addListener(() {
      if (!mounted) return;

      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // BRANCH HELPERS
  // ============================================================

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
              'Branch')
          .toString();
    }

    try {
      return (branch.name ?? branch.branchName ?? 'Branch').toString();
    } catch (_) {
      return 'Branch';
    }
  }

  List<String> _branchNames(
    List<dynamic> branchIds,
    List<dynamic> branches,
  ) {
    final names = <String>[];

    for (final branchId in branchIds) {
      final id = branchId.toString();

      final matching = branches.where(
        (branch) => _branchId(branch) == id,
      );

      names.add(
        matching.isNotEmpty ? _branchName(matching.first) : id,
      );
    }

    return names;
  }

  String _dateLabel(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) return '—';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'owner':
        return 'Owner';
      case 'admin':
        return 'Admin';
      case 'doctor':
        return 'Doctor';
      case 'receptionist':
        return 'Receptionist';
      case 'nurse':
        return 'Nurse';
      case 'staff':
        return 'Staff';
      default:
        return role.isEmpty ? 'Member' : role;
    }
  }

  // ============================================================
  // NAVIGATION
  // ============================================================

  Future<void> _generateInvitation() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const GenerateInvitationScreen(),
      ),
    );
  }

  Future<void> _openInactiveMembers() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const InactiveMembersScreen(),
      ),
    );
  }

  Future<void> _editMember({
    required String clinicId,
    required String memberId,
    required String memberName,
    required String role,
    required List<String> branchIds,
  }) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditMemberScreen(
          clinicId: clinicId,
          memberId: memberId,
          memberName: memberName,
          initialRole: role,
          initialBranchIds: branchIds,
        ),
      ),
    );
  }

  // ============================================================
  // MEMBER ACTIONS
  // ============================================================

  Future<void> _deactivateMember({
    required String clinicId,
    required String memberId,
    required String memberName,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Deactivate member?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Are you sure you want to deactivate $memberName? '
          'They will lose access to this clinic.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade600,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _memberService.deactivateMember(
        clinicId: clinicId,
        memberId: memberId,
      );

      if (!mounted) return;

      _showMessage('$memberName has been deactivated.');
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  // ============================================================
  // INVITATION ACTIONS
  // ============================================================

  Future<void> _copyText(
    String value,
    String message,
  ) async {
    await Clipboard.setData(ClipboardData(text: value));

    if (!mounted) return;

    _showMessage(message);
  }

  Future<void> _revokeInvitation({
    required String clinicId,
    required String invitationId,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Revoke invitation?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'This invitation will no longer be usable by new members.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade600,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Revoke invitation'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _invitationService.revokeInvitation(
        clinicId: clinicId,
        invitationId: invitationId,
      );

      if (!mounted) return;

      _showMessage('Invitation revoked successfully.');
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // MAIN UI
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final clinicProvider = context.watch<ClinicProvider>();
    final clinicId = clinicProvider.clinicId;

    if (clinicId == null || clinicId.isEmpty) {
      return Scaffold(
        backgroundColor: background,
        body: _emptyState(
          icon: Icons.business_outlined,
          title: 'No clinic selected',
          subtitle: 'Select a clinic to manage its team.',
        ),
      );
    }

    final canManage = clinicProvider.isAdmin;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(
              clinicId: clinicId,
              canManage: canManage,
            ),
            _buildTabs(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildMembersTab(
                    clinicId: clinicId,
                    branches: clinicProvider.branches,
                    canManage: canManage,
                  ),
                  _buildInvitationsTab(
                    clinicId: clinicId,
                    branches: clinicProvider.branches,
                    canManage: canManage,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader({
    required String clinicId,
    required bool canManage,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Team Management',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        color: textDark,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Manage your clinic team and invitations',
                      style: TextStyle(
                        color: textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // Inactive members
              if (canManage)
                IconButton(
                  tooltip: 'Inactive members',
                  onPressed: _openInactiveMembers,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: primary,
                    side: const BorderSide(
                      color: Color(0xFFE7EAF1),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  icon: const Icon(
                    Icons.person_off_outlined,
                  ),
                ),

              if (canManage) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: _generateInvitation,
                  icon: const Icon(
                    Icons.person_add_alt_1,
                    size: 18,
                  ),
                  label: const Text('Invite'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          Container(
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: const Color(0xFFE7EAF1),
              ),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search members or invitations...',
                hintStyle: const TextStyle(
                  color: textMuted,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: textMuted,
                  size: 21,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: _searchController.clear,
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // TABS
  // ============================================================

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEFF5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: primary,
        unselectedLabelColor: textMuted,
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
        tabs: const [
          Tab(text: 'Team Members'),
          Tab(text: 'Invitations'),
        ],
      ),
    );
  }

  // ============================================================
  // TEAM MEMBERS
  // ============================================================

  Widget _buildMembersTab({
    required String clinicId,
    required List<dynamic> branches,
    required bool canManage,
  }) {
    final membersReference = FirebaseFirestore.instance
        .collection('clinics')
        .doc(clinicId)
        .collection('members');

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: membersReference.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorState(snapshot.error.toString());
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: primary),
          );
        }

        final members = snapshot.data?.docs ?? [];

        final activeMembers = members.where((doc) {
          return doc.data()['isActive'] == true;
        }).toList();

        activeMembers.sort((a, b) {
          final aDate = a.data()['joinedAt'];
          final bDate = b.data()['joinedAt'];

          final aMillis = aDate is Timestamp
              ? aDate.millisecondsSinceEpoch
              : 0;

          final bMillis = bDate is Timestamp
              ? bDate.millisecondsSinceEpoch
              : 0;

          return bMillis.compareTo(aMillis);
        });

        final filteredMembers = activeMembers.where((doc) {
          final data = doc.data();
          final role = (data['role'] ?? '').toString().toLowerCase();

          if (_selectedRole != 'all' && role != _selectedRole) {
            return false;
          }

          if (_searchQuery.isEmpty) return true;

          return doc.id.toLowerCase().contains(_searchQuery) ||
              role.contains(_searchQuery) ||
              (data['email'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_searchQuery);
        }).toList();

        return Column(
          children: [
            _buildRoleFilter(),
            Expanded(
              child: filteredMembers.isEmpty
                  ? _emptyState(
                      icon: Icons.groups_outlined,
                      title: activeMembers.isEmpty
                          ? 'No team members yet'
                          : 'No matching members',
                      subtitle: activeMembers.isEmpty
                          ? 'Invite doctors and staff to your clinic.'
                          : 'Try another search or role filter.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                        20,
                        12,
                        20,
                        25,
                      ),
                      itemCount: filteredMembers.length,
                      itemBuilder: (context, index) {
                        final doc = filteredMembers[index];
                        final data = doc.data();

                        final role =
                            (data['role'] ?? 'staff').toString();

                        final branchIds =
                            (data['branchIds'] as List<dynamic>? ?? [])
                                .map((e) => e.toString())
                                .toList();

                        return _MemberCard(
                          key: ValueKey(doc.id),
                          memberId: doc.id,
                          role: role,
                          branchNames: _branchNames(
                            branchIds,
                            branches,
                          ),
                          joinedAt: _dateLabel(data['joinedAt']),
                          canManage: canManage,
                          roleLabel: _roleLabel(role),
                          onEdit: (memberName) {
                            _editMember(
                              clinicId: clinicId,
                              memberId: doc.id,
                              memberName: memberName,
                              role: role,
                              branchIds: branchIds,
                            );
                          },
                          onDeactivate: (memberName) {
                            _deactivateMember(
                              clinicId: clinicId,
                              memberId: doc.id,
                              memberName: memberName,
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRoleFilter() {
    const roles = [
      'all',
      'owner',
      'admin',
      'doctor',
      'receptionist',
      'nurse',
      'staff',
    ];

    return SizedBox(
      height: 54,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
        scrollDirection: Axis.horizontal,
        itemCount: roles.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final role = roles[index];
          final selected = _selectedRole == role;

          return ChoiceChip(
            label: Text(
              role == 'all' ? 'All roles' : _roleLabel(role),
            ),
            selected: selected,
            onSelected: (_) {
              setState(() => _selectedRole = role);
            },
            selectedColor: const Color(0xFFE8E7FF),
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              color: selected ? primary : const Color(0xFF667085),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            side: BorderSide(
              color: selected
                  ? const Color(0xFFC9C5FF)
                  : const Color(0xFFE7EAF1),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // INVITATIONS
  // ============================================================

  Widget _buildInvitationsTab({
    required String clinicId,
    required List<dynamic> branches,
    required bool canManage,
  }) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _invitationService.watchInvitations(
        clinicId: clinicId,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorState(snapshot.error.toString());
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: primary),
          );
        }

        final invitations = snapshot.data?.docs ?? [];

        final filtered = invitations.where((doc) {
          final data = doc.data();

          if (_searchQuery.isEmpty) return true;

          return doc.id.toLowerCase().contains(_searchQuery) ||
              (data['code'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_searchQuery) ||
              (data['role'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_searchQuery) ||
              (data['invitedEmail'] ?? '')
                  .toString()
                  .toLowerCase()
                  .contains(_searchQuery);
        }).toList();

        filtered.sort((a, b) {
          final aDate = a.data()['createdAt'];
          final bDate = b.data()['createdAt'];

          final aMillis = aDate is Timestamp
              ? aDate.millisecondsSinceEpoch
              : 0;

          final bMillis = bDate is Timestamp
              ? bDate.millisecondsSinceEpoch
              : 0;

          return bMillis.compareTo(aMillis);
        });

        if (filtered.isEmpty) {
          return _emptyState(
            icon: Icons.mark_email_unread_outlined,
            title: 'No invitations found',
            subtitle: invitations.isEmpty
                ? 'Create an invitation to add someone to your team.'
                : 'Try searching with another keyword.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final doc = filtered[index];
            final data = doc.data();

            final branchIds =
                (data['branchIds'] as List<dynamic>? ?? [])
                    .map((e) => e.toString())
                    .toList();

            final code = (data['code'] ?? doc.id).toString();
            final role = (data['role'] ?? 'staff').toString();

            return _InvitationCard(
              key: ValueKey(doc.id),
              invitationCode: code,
              role: _roleLabel(role),
              invitedEmail:
                  (data['invitedEmail'] ?? '').toString(),
              branchNames: _branchNames(branchIds, branches),
              usedCount: (data['usedCount'] as num?)?.toInt() ?? 0,
              maxUses: (data['maxUses'] as num?)?.toInt(),
              expiresAt: data['expiresAt'],
              status: _invitationStatus(data),
              canManage: canManage,
              onCopy: () => _copyText(
                code,
                'Invitation code copied.',
              ),
              onRevoke: () => _revokeInvitation(
                clinicId: clinicId,
                invitationId: doc.id,
              ),
              onViewHistory: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => InvitationAcceptanceHistoryScreen(
                      clinicId: clinicId,
                      invitationId: doc.id,
                      invitationCode: code,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  String _invitationStatus(Map<String, dynamic> data) {
    final status = (data['status'] ?? '').toString().toLowerCase();
    final isActive = data['isActive'] == true;
    final usedCount = (data['usedCount'] as num?)?.toInt() ?? 0;
    final maxUses = (data['maxUses'] as num?)?.toInt();
    final expiresAt = data['expiresAt'];

    if (status == 'revoked') return 'revoked';

    if (status == 'accepted' ||
        (maxUses != null && usedCount >= maxUses)) {
      return 'accepted';
    }

    if (expiresAt is Timestamp &&
        expiresAt.toDate().isBefore(DateTime.now())) {
      return 'expired';
    }

    if (!isActive) return 'inactive';
    if (usedCount > 0) return 'partially_used';

    return 'active';
  }

  // ============================================================
  // EMPTY AND ERROR STATES
  // ============================================================

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 75,
              width: 75,
              decoration: BoxDecoration(
                color: const Color(0xFFEDEBFF),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                icon,
                size: 34,
                color: primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: textDark,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: textMuted,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.red,
              size: 40,
            ),
            const SizedBox(height: 12),
            const Text(
              'Unable to load data',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================================================================
// MEMBER CARD
// ================================================================

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    super.key,
    required this.memberId,
    required this.role,
    required this.roleLabel,
    required this.branchNames,
    required this.joinedAt,
    required this.canManage,
    required this.onEdit,
    required this.onDeactivate,
  });

  final String memberId;
  final String role;
  final String roleLabel;
  final List<String> branchNames;
  final String joinedAt;
  final bool canManage;
  final ValueChanged<String> onEdit;
  final ValueChanged<String> onDeactivate;

  static const Color primary = Color(0xFF4F46E5);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(memberId)
          .get(),
      builder: (context, snapshot) {
        final profile = snapshot.data?.data() ?? {};

        final name = (profile['displayName'] ??
                profile['name'] ??
                'Team member')
            .toString();

        final email = (profile['email'] ?? '').toString();
        final photoUrl = (profile['photoUrl'] ?? '').toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 13),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFE9ECF2),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: const Color(0xFFEDEBFF),
                    backgroundImage: photoUrl.isNotEmpty
                        ? NetworkImage(photoUrl)
                        : null,
                    child: photoUrl.isEmpty
                        ? const Icon(
                            Icons.person_rounded,
                            color: primary,
                            size: 25,
                          )
                        : null,
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF172033),
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email.isNotEmpty ? email : memberId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF8490A3),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _RoleBadge(role: role, label: roleLabel),
                  if (canManage && role.toLowerCase() != 'owner')
                    PopupMenuButton<String>(
                      tooltip: 'Member actions',
                      onSelected: (value) {
                        if (value == 'edit') {
                          onEdit(name);
                        } else if (value == 'deactivate') {
                          onDeactivate(name);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18),
                              SizedBox(width: 10),
                              Text('Edit member'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'deactivate',
                          child: Row(
                            children: [
                              Icon(
                                Icons.person_off_outlined,
                                color: Colors.red,
                                size: 18,
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Deactivate',
                                style: TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 15),
              const Divider(
                height: 1,
                color: Color(0xFFF0F1F5),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: Color(0xFF929CAF),
                    size: 16,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      branchNames.isEmpty
                          ? 'No branches assigned'
                          : branchNames.join(', '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF6E7A90),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.calendar_today_outlined,
                    color: Color(0xFF929CAF),
                    size: 13,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    joinedAt,
                    style: const TextStyle(
                      color: Color(0xFF929CAF),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ================================================================
// ROLE BADGE
// ================================================================

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({
    required this.role,
    required this.label,
  });

  final String role;
  final String label;

  @override
  Widget build(BuildContext context) {
    Color color;

    switch (role.toLowerCase()) {
      case 'owner':
        color = const Color(0xFF0F9D78);
        break;
      case 'admin':
        color = const Color(0xFF4F46E5);
        break;
      case 'doctor':
        color = const Color(0xFF1685C7);
        break;
      case 'receptionist':
        color = const Color(0xFFB7791F);
        break;
      case 'nurse':
        color = const Color(0xFFBE4B91);
        break;
      default:
        color = const Color(0xFF667085);
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }
}

// ================================================================
// INVITATION CARD
// ================================================================

class _InvitationCard extends StatelessWidget {
  const _InvitationCard({
    super.key,
    required this.invitationCode,
    required this.role,
    required this.invitedEmail,
    required this.branchNames,
    required this.usedCount,
    required this.maxUses,
    required this.expiresAt,
    required this.status,
    required this.canManage,
    required this.onCopy,
    required this.onRevoke,
    required this.onViewHistory,
  });

  final String invitationCode;
  final String role;
  final String invitedEmail;
  final List<String> branchNames;
  final int usedCount;
  final int? maxUses;
  final dynamic expiresAt;
  final String status;
  final bool canManage;
  final VoidCallback onCopy;
  final VoidCallback onRevoke;
  final VoidCallback onViewHistory;

  Color get _statusColor {
    switch (status) {
      case 'accepted':
        return const Color(0xFF0F9D78);
      case 'revoked':
      case 'expired':
      case 'inactive':
        return const Color(0xFFC24141);
      case 'partially_used':
        return const Color(0xFFB7791F);
      default:
        return const Color(0xFF1685C7);
    }
  }

  String get _statusLabel {
    if (status == 'partially_used') return 'Partially used';

    if (status.isEmpty) return 'Unknown';

    return '${status[0].toUpperCase()}${status.substring(1)}';
  }

  String get _expiryLabel {
    if (expiresAt is Timestamp) {
      final date = expiresAt.toDate();

      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    }

    return 'No expiry';
  }

  bool get _canRevoke {
    return canManage &&
        status != 'revoked' &&
        status != 'expired' &&
        status != 'inactive' &&
        status != 'accepted';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE9ECF2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDEBFF),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.mail_outline_rounded,
                  color: Color(0xFF4F46E5),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: Color(0xFF172033),
                      ),
                    ),
                    if (invitedEmail.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        invitedEmail,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF8490A3),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _statusLabel,
                  style: TextStyle(
                    color: _statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F7FB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'INVITATION CODE',
                        style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 1,
                          color: Color(0xFF929CAF),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      SelectableText(
                        invitationCode,
                        style: const TextStyle(
                          fontSize: 18,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF29334A),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onCopy,
                  tooltip: 'Copy code',
                  icon: const Icon(
                    Icons.copy_rounded,
                    color: Color(0xFF4F46E5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _infoRow(
            Icons.people_outline_rounded,
            'Usage',
            '$usedCount / ${maxUses?.toString() ?? 'Unlimited'}',
          ),
          const SizedBox(height: 9),
          _infoRow(
            Icons.calendar_month_outlined,
            'Expires',
            _expiryLabel,
          ),
          if (branchNames.isNotEmpty) ...[
            const SizedBox(height: 9),
            _infoRow(
              Icons.location_on_outlined,
              'Branches',
              branchNames.join(', '),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(
            height: 1,
            color: Color(0xFFF0F1F5),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              TextButton.icon(
                onPressed: onViewHistory,
                icon: const Icon(
                  Icons.history_rounded,
                  size: 17,
                ),
                label: const Text(
                  'Acceptance history',
                  style: TextStyle(fontSize: 11),
                ),
              ),
              const Spacer(),
              if (_canRevoke)
                TextButton.icon(
                  onPressed: onRevoke,
                  icon: const Icon(
                    Icons.block_rounded,
                    size: 16,
                    color: Colors.red,
                  ),
                  label: const Text(
                    'Revoke',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 11,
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

  Widget _infoRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 16,
          color: const Color(0xFF929CAF),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 65,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF929CAF),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF475467),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
