import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? color;
  final VoidCallback? onDeleted;
  const AppChip({super.key, required this.label, this.icon, this.color, this.onDeleted});
  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    return Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: c.withValues(alpha: .09), borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: c), const SizedBox(width: 5)],
        Text(label, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
        if (onDeleted != null) ...[const SizedBox(width: 4), InkWell(onTap: onDeleted,
          child: Icon(Icons.close, size: 14, color: c))],
      ]),
    );
  }
}
