import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

class AppConfirmationSheet extends StatelessWidget {
  final String title, message, confirmLabel, cancelLabel;
  final IconData icon;
  final Color? iconColor;
  final bool isDestructive;
  final VoidCallback onConfirm;
  const AppConfirmationSheet({
    super.key, required this.title, required this.message, required this.onConfirm,
    this.confirmLabel = 'Confirm', this.cancelLabel = 'Cancel',
    this.icon = Icons.help_outline_rounded, this.iconColor, this.isDestructive = false,
  });

  static Future<bool> show(BuildContext context, {
    required String title, required String message,
    String confirmLabel = 'Confirm', String cancelLabel = 'Cancel',
    IconData icon = Icons.help_outline_rounded, Color? iconColor, bool isDestructive = false,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (ctx) => AppConfirmationSheet(
        title: title, message: message, confirmLabel: confirmLabel, cancelLabel: cancelLabel,
        icon: icon, iconColor: iconColor, isDestructive: isDestructive,
        onConfirm: () => Navigator.pop(ctx, true),
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = iconColor ?? (isDestructive ? AppColors.error : AppColors.primary);
    return SafeArea(top: false, child: Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      decoration: BoxDecoration(color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 42, height: 5, decoration: BoxDecoration(
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: .25), borderRadius: BorderRadius.circular(10))),
        const SizedBox(height: 26),
        Container(width: 68, height: 68, decoration: BoxDecoration(color: color.withValues(alpha: .10), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 32)),
        const SizedBox(height: 20),
        Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant, height: 1.5)),
        const SizedBox(height: 28),
        Row(children: [
          Expanded(child: AppButton(label: cancelLabel, variant: AppButtonVariant.outlined,
            onPressed: () => Navigator.pop(context, false))),
          const SizedBox(width: 12),
          Expanded(child: AppButton(label: confirmLabel, backgroundColor: isDestructive ? AppColors.error : null, onPressed: onConfirm)),
        ]),
      ]),
    ));
  }
}
