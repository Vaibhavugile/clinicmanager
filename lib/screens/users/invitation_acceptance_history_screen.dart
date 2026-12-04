
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/clinic_provider.dart';

class InvitationAcceptanceHistoryScreen extends StatelessWidget {
  final String clinicId;
  final String invitationId;
  final String invitationCode;

  const InvitationAcceptanceHistoryScreen({
    super.key,
    required this.clinicId,
    required this.invitationId,
    required this.invitationCode,
  });

  static const Color primary = Color(0xFF3157D5);
  static const Color background = Color(0xFFF6F7FB);
  static const Color dark = Color(0xFF172033);
  static const Color muted = Color(0xFF7B8498);

  @override
  Widget build(BuildContext context) {
    final clinicProvider = context.watch<ClinicProvider>();

    if (!clinicProvider.isAdmin) {
      return Scaffold(
        backgroundColor: background,
        appBar: AppBar(
          title: const Text('Acceptance History'),
        ),
        body: const Center(
          child: Text(
            'You do not have permission to view this history.',
          ),
        ),
      );
    }

    final invitationRef = FirebaseFirestore.instance
        .collection('clinics')
        .doc(clinicId)
        .collection('invitations')
        .doc(invitationId);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Acceptance History',
          style: TextStyle(
            color: dark,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(
          stream: invitationRef.snapshots(),
          builder: (context, invitationSnapshot) {
            if (invitationSnapshot.hasError) {
              return _message(
                Icons.error_outline_rounded,
                'Unable to load invitation details.',
              );
            }

            if (!invitationSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  color: primary,
                ),
              );
            }

            if (!invitationSnapshot.data!.exists) {
              return _message(
                Icons.info_outline_rounded,
                'This invitation no longer exists.',
              );
            }

            final invitation =
                invitationSnapshot.data!.data()!;

            return _buildContent(
              context,
              invitationRef,
              invitation,
            );
          },
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> invitationRef,
    Map<String, dynamic> invitation,
  ) {
    final usedCount =
        (invitation['usedCount'] as num?)?.toInt() ?? 0;

    final maxUses =
        (invitation['maxUses'] as num?)?.toInt();

    final role = (invitation['role'] ?? 'staff').toString();

    final invitedEmail =
        (invitation['invitedEmail'] ?? '').toString();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 15),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF3157D5),
                  Color(0xFF5477E8),
                ],
              ),
              borderRadius: BorderRadius.circular(19),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'INVITATION CODE',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  invitationCode,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 20,
                  runSpacing: 12,
                  children: [
                    _headerInfo('ROLE', _capitalize(role)),
                    _headerInfo(
                      'ACCEPTANCES',
                      '$usedCount / ${maxUses ?? 'Unlimited'}',
                    ),
                    _headerInfo(
                      'EMAIL',
                      invitedEmail.isEmpty
                          ? 'Any email'
                          : invitedEmail,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 21),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'People who joined',
                  style: TextStyle(
                    color: dark,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '$usedCount accepted',
                style: const TextStyle(
                  color: muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: StreamBuilder<
              QuerySnapshot<Map<String, dynamic>>>(
            stream: invitationRef
                .collection('acceptances')
                .orderBy('acceptedAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _message(
                  Icons.error_outline_rounded,
                  'Unable to load acceptance records. '
                  'Check your Firestore rules and index configuration.',
                );
              }

              if (snapshot.connectionState ==
                      ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: primary,
                  ),
                );
              }

              final records = snapshot.data?.docs ?? [];

              if (records.isEmpty) {
                return _message(
                  Icons.people_outline_rounded,
                  'No one has accepted this invitation yet.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  20,
                  5,
                  20,
                  25,
                ),
                itemCount: records.length,
                itemBuilder: (context, index) {
                  final record = records[index];

                  return _AcceptanceCard(
                    data: record.data(),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _headerInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 8,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _message(IconData icon, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 42,
              color: muted,
            ),
            const SizedBox(height: 13),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}

// ==================================================
// ACCEPTANCE CARD
// ==================================================

class _AcceptanceCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _AcceptanceCard({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final name =
        (data['displayName'] ?? 'Unknown User').toString();

    final email = (data['email'] ?? '').toString();

    final role = (data['role'] ?? 'staff').toString();

    final userId = (data['userId'] ?? '').toString();

    final branchIds = data['branchIds'] is List
        ? (data['branchIds'] as List)
            .map((e) => e.toString())
            .toList()
        : <String>[];

    final acceptedAt = data['acceptedAt'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE9ECF3),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: const Color(0xFFEAF0FF),
                child: Text(
                  name.isNotEmpty
                      ? name[0].toUpperCase()
                      : 'U',
                  style: const TextStyle(
                    color: Color(0xFF3157D5),
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
              ),
              const SizedBox(width: 12),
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
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email.isEmpty ? userId : email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF7B8498),
                        fontSize: 10,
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
                  color: const Color(0xFFE8F7EF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Joined',
                  style: TextStyle(
                    color: Color(0xFF059669),
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(
            height: 1,
            color: Color(0xFFF0F1F5),
          ),
          const SizedBox(height: 12),
          _detail(
            Icons.badge_outlined,
            'Assigned role',
            _capitalize(role),
          ),
          const SizedBox(height: 9),
          _detail(
            Icons.apartment_rounded,
            'Branch IDs',
            branchIds.isEmpty
                ? 'No branches'
                : branchIds.join(', '),
          ),
          const SizedBox(height: 9),
          _detail(
            Icons.calendar_today_rounded,
            'Accepted on',
            _formatDate(acceptedAt),
          ),
        ],
      ),
    );
  }

  Widget _detail(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 15,
          color: const Color(0xFF8992A5),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 95,
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFF8992A5),
              fontSize: 10,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Color(0xFF344054),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  static String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}

// ==================================================
// DATE FORMATTER
// ==================================================

String _formatDate(dynamic value) {
  if (value is Timestamp) {
    final date = value.toDate();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year at $hour:$minute';
  }

  return 'Not available';
}
