import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppDropdown<T> extends StatelessWidget {
  final String label, hintText;
  final T? value;
  final List<AppDropdownItem<T>> items;
  final ValueChanged<T?> onChanged;
  final String? Function(T?)? validator;
  final IconData? prefixIcon;
  final bool enabled, requiredField, isExpanded;
  final double borderRadius;
  final Widget? helper;
  const AppDropdown({
    super.key, required this.label, required this.items, required this.value,
    required this.onChanged, this.hintText = 'Select an option', this.validator,
    this.prefixIcon, this.enabled = true, this.requiredField = false,
    this.isExpanded = true, this.borderRadius = 12, this.helper,
  });
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(borderRadius),
      borderSide: const BorderSide(color: AppColors.border));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(requiredField ? '$label *' : label,
        style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 9),
      DropdownButtonFormField<T>(
        initialValue: value, isExpanded: isExpanded, validator: validator,
        onChanged: enabled ? onChanged : null,
        decoration: InputDecoration(
          hintText: hintText, filled: true,
          fillColor: theme.inputDecorationTheme.fillColor ?? AppColors.surface,
          prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
          contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          border: border, enabledBorder: border,
          focusedBorder: border.copyWith(borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        ),
        items: items.map((item) => DropdownMenuItem<T>(
          value: item.value, enabled: item.enabled,
          child: Row(children: [
            if (item.icon != null) ...[Icon(item.icon, size: 19, color: AppColors.primary), const SizedBox(width: 10)],
            Expanded(child: Text(item.label, overflow: TextOverflow.ellipsis)),
            if (item.trailing != null) item.trailing!,
          ]),
        )).toList(),
      ),
      if (helper != null) ...[const SizedBox(height: 6), helper!],
    ]);
  }
}

class AppDropdownItem<T> {
  final T value;
  final String label;
  final IconData? icon;
  final Widget? trailing;
  final bool enabled;
  const AppDropdownItem({required this.value, required this.label, this.icon, this.trailing, this.enabled = true});
}
