import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_avatar.dart';

class AppDrawerHeader extends StatelessWidget {
  final String clinicName, userName, role;
  final String? clinicSubtitle, userImageUrl, clinicImageUrl;
  final VoidCallback? onProfileTap;
  const AppDrawerHeader({super.key, required this.clinicName, required this.userName,
    required this.role, this.clinicSubtitle, this.userImageUrl, this.clinicImageUrl, this.onProfileTap});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity, padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
    decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: .07)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        AppAvatar(name: clinicName, imageUrl: clinicImageUrl, size: 42,
          backgroundColor: AppColors.primary, foregroundColor: Colors.white),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(clinicName, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          if (clinicSubtitle != null) Text(clinicSubtitle!, style: Theme.of(context).textTheme.bodySmall),
        ])),
      ]),
      const SizedBox(height: 20),
      InkWell(onTap: onProfileTap, borderRadius: BorderRadius.circular(12),
        child: Row(children: [
          AppAvatar(name: userName, imageUrl: userImageUrl, size: 40),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(userName, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text(role, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ])),
          const Icon(Icons.chevron_right_rounded),
        ]),
      ),
    ]),
  );
}
