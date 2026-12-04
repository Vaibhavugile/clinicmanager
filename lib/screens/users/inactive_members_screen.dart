
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/clinic_provider.dart';
import '../../core/services/member_management_service.dart';

class InactiveMembersScreen extends StatefulWidget {
  const InactiveMembersScreen({super.key});

  @override
  State<InactiveMembersScreen> createState() =>
      _InactiveMembersScreenState();
}

class _InactiveMembersScreenState
    extends State<InactiveMembersScreen> {
  final MemberManagementService _service =
      MemberManagementService();

  final TextEditingController _searchController =
      TextEditingController();

  String _search = '';

  static const Color primary = Color(0xFF4F46E5);
  static const Color background = Color(0xFFF6F7FB);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _reactivate({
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
          'Reactivate member?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Restore clinic access for $memberName? '
          'Their previous role and branch assignments will be retained.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: primary,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _service.reactivateMember(
        clinicId: clinicId,
        memberId: memberId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$memberName has been reactivated.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final clinicProvider = context.watch<ClinicProvider>();
    final clinicId = clinicProvider.clinicId;

    if (clinicId == null || clinicId.isEmpty) {
      return Scaffold(
        backgroundColor: background,
        appBar: AppBar(title: const Text('Inactive members')),
        body: const Center(
          child: Text('Please select a clinic first.'),
        ),
      );
    }

    if (!clinicProvider.isAdmin) {
      return Scaffold(
        backgroundColor: background,
        appBar: AppBar(title: const Text('Inactive members')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'You do not have permission to view inactive members.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final membersRef = FirebaseFirestore.instance
        .collection('clinics')
        .doc(clinicId)
        .collection('members');

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF172033),
        elevation: 0,
        title: const Text(
          'Inactive Members',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Previously deactivated team members',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF8490A3),
                  ),
                ),
                const SizedBox(height: 15),
                Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFE7EAF1),
                    ),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _search = value.trim().toLowerCase();
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Search by name, email or role...',
                      hintStyle: const TextStyle(
                        color: Color(0xFF929CAF),
                        fontSize: 12,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF8490A3),
                      ),
                      suffixIcon: _search.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _search = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: membersRef.snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _message(
                    Icons.error_outline_rounded,
                    'Unable to load members',
                    snapshot.error.toString(),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: primary,
                    ),
                  );
                }

                final inactiveMembers =
                    (snapshot.data?.docs ?? []).where((doc) {
                  return doc.data()['isActive'] != true;
                }).toList();

                if (inactiveMembers.isEmpty) {
                  return _message(
                    Icons.verified_user_outlined,
                    'No inactive members',
                    'All your team members currently have active access.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 5, 20, 25),
                  itemCount: inactiveMembers.length,
                  itemBuilder: (context, index) {
                    final doc = inactiveMembers[index];

                    return _InactiveMemberCard(
                      key: ValueKey(doc.id),
                      memberId: doc.id,
                      clinicId: clinicId,
                      search: _search,
                      onReactivate: (name) => _reactivate(
                        clinicId: clinicId,
                        memberId: doc.id,
                        memberName: name,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 76,
              width: 76,
              decoration: BoxDecoration(
                color: const Color(0xFFEDEBFF),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                icon,
                color: primary,
                size: 34,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF172033),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF8490A3),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InactiveMemberCard extends StatelessWidget {
  const _InactiveMemberCard({
    super.key,
    required this.memberId,
    required this.clinicId,
    required this.search,
    required this.onReactivate,
  });

  final String memberId;
  final String clinicId;
  final String search;
  final Future<void> Function(String name) onReactivate;

  String _date(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    }
    return '—';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<
        DocumentSnapshot<Map<String, dynamic>>>(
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
        final role = (profile['role'] ?? '').toString();

        final membershipFuture = FirebaseFirestore.instance
            .collection('clinics')
            .doc(clinicId)
            .collection('members')
            .doc(memberId)
            .get();

        return FutureBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(
          future: membershipFuture,
          builder: (context, memberSnapshot) {
            final membership = memberSnapshot.data?.data() ?? {};

            final memberRole =
                (membership['role'] ?? role).toString();

            final branchIds =
                (membership['branchIds'] as List<dynamic>? ?? [])
                    .map((e) => e.toString())
                    .toList();

            final deactivatedAt =
                _date(membership['deactivatedAt']);

            final searchText =
                '$name $email $memberRole $memberId'.toLowerCase();

            if (search.isNotEmpty &&
                !searchText.contains(search)) {
              return const SizedBox.shrink();
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 13),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFE9ECF2),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor:
                            const Color(0xFFFCEAEA),
                        child: const Icon(
                          Icons.person_off_outlined,
                          color: Color(0xFFC24141),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF172033),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              email.isNotEmpty ? email : memberId,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF8490A3),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCEAEA),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Inactive',
                          style: TextStyle(
                            color: Color(0xFFC24141),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(
                    height: 1,
                    color: Color(0xFFF0F1F5),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.badge_outlined,
                        size: 15,
                        color: Color(0xFF929CAF),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          memberRole.isEmpty
                              ? 'Member'
                              : memberRole[0].toUpperCase() +
                                  memberRole.substring(1),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF667085),
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: Color(0xFF929CAF),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        deactivatedAt,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF929CAF),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 15,
                        color: Color(0xFF929CAF),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          branchIds.isEmpty
                              ? 'No branch assignments'
                              : '${branchIds.length} assigned branch(es)',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF667085),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 43,
                    child: OutlinedButton.icon(
                      onPressed: () => onReactivate(name),
                      icon: const Icon(
                        Icons.person_add_alt_1_rounded,
                        size: 17,
                      ),
                      label: const Text(
                        'Reactivate member',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF4F46E5),
                        side: const BorderSide(
                          color: Color(0xFFD5D2FF),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
