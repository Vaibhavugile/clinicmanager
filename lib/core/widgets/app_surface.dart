import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding, margin;
  final Color? color;
  final double radius;
  final Border? border;
  const AppSurface({super.key, required this.child,
    this.padding = const EdgeInsets.all(16), this.margin = EdgeInsets.zero,
    this.color, this.radius = 14, this.border});
  @override
  Widget build(BuildContext context) => Container(
    margin: margin, padding: padding,
    decoration: BoxDecoration(color: color ?? Theme.of(context).cardTheme.color ?? AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: border ?? Border.all(color: AppColors.border)),
    child: child,
  );
}
