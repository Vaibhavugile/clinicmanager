import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AppSnackBarType { success, error, warning, info }

class AppSnackBar {
  AppSnackBar._();
  static void show(BuildContext context, {
    required String message, AppSnackBarType type = AppSnackBarType.info,
    Duration duration = const Duration(seconds: 3), String? actionLabel, VoidCallback? onAction,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final color = switch (type) {
      AppSnackBarType.success => AppColors.success,
      AppSnackBarType.error => AppColors.error,
      AppSnackBarType.warning => AppColors.warning,
      AppSnackBarType.info => AppColors.primary,
    };
    final icon = switch (type) {
      AppSnackBarType.success => Icons.check_circle_outline_rounded,
      AppSnackBarType.error => Icons.error_outline_rounded,
      AppSnackBarType.warning => Icons.warning_amber_rounded,
      AppSnackBarType.info => Icons.info_outline_rounded,
    };
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating, backgroundColor: color, duration: duration,
      margin: const EdgeInsets.all(16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Row(children: [
        Icon(icon, color: Colors.white, size: 21), const SizedBox(width: 12),
        Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
      ]),
      action: actionLabel == null ? null : SnackBarAction(label: actionLabel, textColor: Colors.white, onPressed: onAction ?? () {}),
    ));
  }
  static void success(BuildContext c, String m) => show(c, message: m, type: AppSnackBarType.success);
  static void error(BuildContext c, String m) => show(c, message: m, type: AppSnackBarType.error, duration: const Duration(seconds: 4));
  static void warning(BuildContext c, String m) => show(c, message: m, type: AppSnackBarType.warning);
  static void info(BuildContext c, String m) => show(c, message: m);
  static void dismiss(BuildContext c) => ScaffoldMessenger.of(c).hideCurrentSnackBar();
}
