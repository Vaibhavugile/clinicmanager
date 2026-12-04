import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

class AppPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<AppBreadcrumb> breadcrumbs;
  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final IconData? primaryActionIcon;
  final List<Widget> actions;
  final Widget? trailing;
  final bool showDivider;
  const AppPageHeader({super.key, required this.title, this.subtitle,
    this.breadcrumbs = const [], this.primaryActionLabel, this.onPrimaryAction,
    this.primaryActionIcon, this.actions = const [], this.trailing, this.showDivider = false});

  @override
  Widget build(BuildContext context) {
    final mobile = MediaQuery.sizeOf(context).width < 600;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (breadcrumbs.isNotEmpty) ...[
        Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
          for (int i = 0; i < breadcrumbs.length; i++) ...[
            if (i > 0) Icon(Icons.chevron_right_rounded, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
            InkWell(onTap: breadcrumbs[i].onTap, child: Text(breadcrumbs[i].label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: i == breadcrumbs.length - 1 ? AppColors.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: i == breadcrumbs.length - 1 ? FontWeight.w700 : FontWeight.w500))),
          ],
        ]),
        const SizedBox(height: 14),
      ],
      if (mobile) Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title(context),
        if (actions.isNotEmpty || primaryActionLabel != null || trailing != null) ...[
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            ...actions,
            if (primaryActionLabel != null) AppButton(label: primaryActionLabel!, icon: primaryActionIcon, onPressed: onPrimaryAction),
            if (trailing != null) trailing!,
          ]),
        ],
      ]) else Row(children: [
        Expanded(child: _title(context)),
        ...actions,
        if (primaryActionLabel != null) ...[
          if (actions.isNotEmpty) const SizedBox(width: 12),
          AppButton(label: primaryActionLabel!, icon: primaryActionIcon, onPressed: onPrimaryAction),
        ],
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ]),
      if (showDivider) ...[const SizedBox(height: 20), Divider(height: 1, color: AppColors.border)],
    ]);
  }

  Widget _title(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -.6)),
    if (subtitle != null) ...[const SizedBox(height: 6), Text(subtitle!,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant))],
  ]);
}
class AppBreadcrumb {
  final String label;
  final VoidCallback? onTap;
  const AppBreadcrumb({required this.label, this.onTap});
}
