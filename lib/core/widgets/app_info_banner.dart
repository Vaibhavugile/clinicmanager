import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AppBannerType { info, success, warning, error }
class AppInfoBanner extends StatelessWidget {
  final String message;
  final String? title;
  final AppBannerType type;
  final VoidCallback? onClose;
  final Widget? action;
  const AppInfoBanner({super.key, required this.message, this.title,
    this.type = AppBannerType.info, this.onClose, this.action});
  @override
  Widget build(BuildContext context) {
    final color = switch (type) {
      AppBannerType.info => AppColors.info,
      AppBannerType.success => AppColors.success,
      AppBannerType.warning => AppColors.warning,
      AppBannerType.error => AppColors.error,
    };
    final icon = switch (type) {
      AppBannerType.info => Icons.info_outline_rounded,
      AppBannerType.success => Icons.check_circle_outline_rounded,
      AppBannerType.warning => Icons.warning_amber_rounded,
      AppBannerType.error => Icons.error_outline_rounded,
    };
    return Container(padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withValues(alpha: .2))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color), const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (title != null) Text(title!, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          if (title != null) const SizedBox(height: 3),
          Text(message, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4)),
          if (action != null) ...[const SizedBox(height: 8), action!],
        ])),
        if (onClose != null) IconButton(onPressed: onClose, icon: const Icon(Icons.close, size: 18), visualDensity: VisualDensity.compact),
      ]),
    );
  }
}
