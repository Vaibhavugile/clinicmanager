import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? backgroundColor, borderColor;
  final double borderRadius, borderWidth, elevation;
  final VoidCallback? onTap;
  final Clip clipBehavior;
  final double? width, height;

  const AppCard({
    super.key, required this.child, this.padding = const EdgeInsets.all(18),
    this.margin, this.backgroundColor, this.borderRadius = 18,
    this.borderColor, this.borderWidth = 1, this.elevation = 0,
    this.onTap, this.clipBehavior = Clip.antiAlias, this.width, this.height,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: width, height: height, margin: margin,
    child: Material(
      color: backgroundColor ?? Theme.of(context).cardTheme.color ?? AppColors.surface,
      elevation: elevation, borderRadius: BorderRadius.circular(borderRadius),
      clipBehavior: clipBehavior,
      child: InkWell(
        onTap: onTap, borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: borderColor ?? AppColors.border, width: borderWidth),
          ),
          child: child,
        ),
      ),
    ),
  );
}

class AppStatCard extends StatelessWidget {
  final String title, value;
  final String? subtitle;
  final IconData icon;
  final Color? iconColor, iconBackgroundColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  const AppStatCard({
    super.key, required this.title, required this.value, required this.icon,
    this.subtitle, this.iconColor, this.iconBackgroundColor, this.trailing, this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? AppColors.primary;
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              color: iconBackgroundColor ?? color.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color),
          ),
          const Spacer(),
          if (trailing != null) trailing!,
        ]),
        const SizedBox(height: 18),
        Text(value, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(title, style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
        if (subtitle != null) ...[
          const SizedBox(height: 7),
          Text(subtitle!, style: theme.textTheme.bodySmall),
        ],
      ]),
    );
  }
}
