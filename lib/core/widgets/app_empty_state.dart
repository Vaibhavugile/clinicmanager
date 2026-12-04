import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

class AppEmptyState extends StatelessWidget {
  final String title, description;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? illustration;
  final double iconSize;

  const AppEmptyState({
    super.key, required this.title, required this.description,
    this.icon = Icons.inbox_outlined, this.actionLabel, this.onAction,
    this.illustration, this.iconSize = 42,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          illustration ?? Container(
            width: 104, height: 104,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: .08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: iconSize, color: AppColors.primary),
          ),
          const SizedBox(height: 24),
          Text(title, textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 9),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Text(description, textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant, height: 1.6)),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 24),
            AppButton(label: actionLabel!, onPressed: onAction, icon: Icons.add_rounded),
          ],
        ]),
      ),
    );
  }
}
