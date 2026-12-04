import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final IconData? icon;
  final int? count;
  final bool showCheck;
  const AppFilterChip({super.key, required this.label, required this.selected,
    required this.onSelected, this.icon, this.count, this.showCheck = false});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected ? AppColors.primary : theme.colorScheme.onSurfaceVariant;
    return Material(color: selected ? AppColors.primary.withValues(alpha: .10) : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(onTap: onSelected, borderRadius: BorderRadius.circular(30),
        child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(30),
            border: Border.all(color: selected ? AppColors.primary.withValues(alpha: .35) : AppColors.border)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (showCheck && selected) ...[Icon(Icons.check_rounded, size: 15, color: color), const SizedBox(width: 5)]
            else if (icon != null) ...[Icon(icon, size: 16, color: color), const SizedBox(width: 6)],
            Text(label, style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: color)),
            if (count != null) ...[const SizedBox(width: 7), Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: selected ? AppColors.primary.withValues(alpha: .13) : AppColors.border,
                borderRadius: BorderRadius.circular(20)),
              child: Text('$count', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)))],
          ]),
        ),
      ),
    );
  }
}
class AppFilterChipGroup extends StatelessWidget {
  final List<String> options;
  final String selectedValue;
  final ValueChanged<String> onChanged;
  final bool showCheck;
  const AppFilterChipGroup({super.key, required this.options, required this.selectedValue,
    required this.onChanged, this.showCheck = false});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(scrollDirection: Axis.horizontal,
    child: Row(children: [
      for (int i = 0; i < options.length; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        AppFilterChip(label: options[i], selected: selectedValue == options[i],
          showCheck: showCheck, onSelected: () => onChanged(options[i])),
      ],
    ]));
}
