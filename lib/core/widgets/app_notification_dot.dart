import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppNotificationDot extends StatelessWidget {
  final Widget child;
  final int count;
  final Color? color;
  const AppNotificationDot({super.key, required this.child, this.count = 0, this.color});
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
    child,
    if (count > 0) Positioned(right: -5, top: -5, child: Container(
      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(color: color ?? AppColors.error, shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).colorScheme.surface, width: 1.5)),
      alignment: Alignment.center,
      child: Text(count > 99 ? '99+' : '$count',
        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)),
    )),
  ]);
}
