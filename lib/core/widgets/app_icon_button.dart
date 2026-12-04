import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? color, backgroundColor;
  final double size, iconSize, radius;
  const AppIconButton({super.key, required this.icon, required this.onPressed,
    this.tooltip, this.color, this.backgroundColor, this.size = 42, this.iconSize = 20, this.radius = 12});
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip ?? '',
    child: Material(color: backgroundColor ?? AppColors.primary.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(onTap: onPressed, borderRadius: BorderRadius.circular(radius),
        child: SizedBox(width: size, height: size,
          child: Icon(icon, size: iconSize, color: color ?? AppColors.primary))),
    ),
  );
}
