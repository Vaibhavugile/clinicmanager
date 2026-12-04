import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppKeyValue extends StatelessWidget {
  final String label, value;
  final Widget? valueWidget;
  final bool vertical;
  final TextAlign valueAlign;
  const AppKeyValue({super.key, required this.label, required this.value,
    this.valueWidget, this.vertical = false, this.valueAlign = TextAlign.end});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelWidget = Text(label, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary));
    final val = valueWidget ?? Text(value, textAlign: valueAlign,
      style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700));
    if (vertical) return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      labelWidget, const SizedBox(height: 5), val,
    ]);
    return Row(children: [Expanded(child: labelWidget), const SizedBox(width: 12), Flexible(child: Align(alignment: Alignment.centerRight, child: val))]);
  }
}
