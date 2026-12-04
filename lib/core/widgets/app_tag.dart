import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppTag extends StatelessWidget {
  final String text;
  final Color? color;
  final IconData? icon;
  const AppTag({super.key, required this.text, this.color, this.icon});
  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.secondary;
    return Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: c.withValues(alpha: .1), borderRadius: BorderRadius.circular(7)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: c), const SizedBox(width: 4)],
        Text(text, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}
