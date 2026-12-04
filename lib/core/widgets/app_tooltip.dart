import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppTooltip extends StatelessWidget {
  final String message;
  final Widget child;
  final Duration waitDuration;
  final bool preferBelow;
  const AppTooltip({super.key, required this.message, required this.child,
    this.waitDuration = const Duration(milliseconds: 500), this.preferBelow = false});
  @override
  Widget build(BuildContext context) => Tooltip(
    message: message, waitDuration: waitDuration, preferBelow: preferBelow,
    decoration: BoxDecoration(color: AppColors.textPrimary, borderRadius: BorderRadius.circular(9)),
    textStyle: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9), child: child);
}
class AppHelpIcon extends StatelessWidget {
  final String message;
  final double size;
  final Color? color;
  const AppHelpIcon({super.key, required this.message, this.size = 18, this.color});
  @override
  Widget build(BuildContext context) => AppTooltip(message: message,
    child: Icon(Icons.help_outline_rounded, size: size, color: color ?? AppColors.textSecondary));
}
class AppLabelWithHelp extends StatelessWidget {
  final String label;
  final String? helpMessage;
  final bool requiredField;
  const AppLabelWithHelp({super.key, required this.label, this.helpMessage, this.requiredField = false});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Flexible(child: Text(requiredField ? '$label *' : label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700))),
    if (helpMessage != null) ...[const SizedBox(width: 6), AppHelpIcon(message: helpMessage!)],
  ]);
}
