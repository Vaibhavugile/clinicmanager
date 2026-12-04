import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';

class AppDialog {
  AppDialog._();

  static Future<bool> confirm({
    required BuildContext context, required String title, required String message,
    String confirmText = 'Confirm', String cancelText = 'Cancel',
    IconData icon = Icons.help_outline_rounded, Color? confirmColor, bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context, barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Column(children: [
          _DialogIcon(icon: icon, color: isDestructive ? AppColors.error : AppColors.primary),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center),
        ]),
        content: Text(message, textAlign: TextAlign.center),
        actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        actions: [Row(children: [
          Expanded(child: AppButton(label: cancelText, variant: AppButtonVariant.outlined,
            onPressed: () => Navigator.pop(ctx, false))),
          const SizedBox(width: 12),
          Expanded(child: AppButton(label: confirmText,
            backgroundColor: confirmColor ?? (isDestructive ? AppColors.error : null),
            onPressed: () => Navigator.pop(ctx, true))),
        ])],
      ),
    );
    return result ?? false;
  }

  static Future<bool> delete({required BuildContext context, required String itemName}) =>
      confirm(context: context, title: 'Delete $itemName?',
        message: 'Are you sure you want to delete this $itemName? This action may not be reversible.',
        confirmText: 'Delete', icon: Icons.delete_outline_rounded, isDestructive: true);

  static Future<void> success({required BuildContext context, required String title, required String message, String buttonText = 'Done'}) =>
      _message(context: context, title: title, message: message, icon: Icons.check_circle_outline_rounded, color: AppColors.success, buttonText: buttonText);
  static Future<void> error({required BuildContext context, required String title, required String message, String buttonText = 'Close'}) =>
      _message(context: context, title: title, message: message, icon: Icons.error_outline_rounded, color: AppColors.error, buttonText: buttonText);
  static Future<void> info({required BuildContext context, required String title, required String message, String buttonText = 'Got it'}) =>
      _message(context: context, title: title, message: message, icon: Icons.info_outline_rounded, color: AppColors.info, buttonText: buttonText);

  static Future<void> _message({required BuildContext context, required String title, required String message, required IconData icon, required Color color, required String buttonText}) async {
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Column(children: [
        _DialogIcon(icon: icon, color: color), const SizedBox(height: 18),
        Text(title, textAlign: TextAlign.center),
      ]),
      content: Text(message, textAlign: TextAlign.center),
      actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      actions: [AppButton(label: buttonText, onPressed: () => Navigator.pop(ctx))],
    ));
  }
}

class _DialogIcon extends StatelessWidget {
  final IconData icon; final Color color;
  const _DialogIcon({required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    width: 68, height: 68,
    decoration: BoxDecoration(color: color.withValues(alpha: .10), shape: BoxShape.circle),
    child: Icon(icon, color: color, size: 32),
  );
}
