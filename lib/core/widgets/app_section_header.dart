import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle, actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;
  final bool showDivider;
  final EdgeInsetsGeometry padding;

  const AppSectionHeader({
    super.key, required this.title, this.subtitle, this.actionLabel,
    this.onAction, this.trailing, this.showDivider = false,
    this.padding = const EdgeInsets.only(top: 12, bottom: 14),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: padding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(title, style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800, letterSpacing: -.3))),
          if (trailing != null) trailing!
          else if (actionLabel != null)
            TextButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.arrow_forward_ios_rounded, size: 12),
              label: Text(actionLabel!),
              style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            ),
        ]),
        if (subtitle != null) ...[
          const SizedBox(height: 5),
          Text(subtitle!, style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant)),
        ],
        if (showDivider) ...[
          const SizedBox(height: 14),
          const Divider(height: 1),
        ],
      ]),
    );
  }
}
