import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class AppTimePicker extends StatelessWidget {
  final TimeOfDay? selectedTime;
  final ValueChanged<TimeOfDay> onTimeSelected;
  final String label, hintText;
  final bool enabled, use24HourFormat;
  final TimeOfDay? minimumTime, maximumTime;
  const AppTimePicker({
    super.key, required this.selectedTime, required this.onTimeSelected,
    this.label = 'Time', this.hintText = 'Select time', this.enabled = true,
    this.minimumTime, this.maximumTime, this.use24HourFormat = false,
  });
  int _mins(TimeOfDay t) => t.hour * 60 + t.minute;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 9),
      InkWell(
        onTap: !enabled ? null : () async {
          final t = await showTimePicker(context: context, initialTime: selectedTime ?? TimeOfDay.now());
          if (t == null) return;
          if (minimumTime != null && _mins(t) < _mins(minimumTime!)) return;
          if (maximumTime != null && _mins(t) > _mins(maximumTime!)) return;
          onTimeSelected(t);
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.inputDecorationTheme.fillColor ?? AppColors.surface,
            border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            const Icon(Icons.access_time_rounded, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(selectedTime == null ? hintText : DateFormat(use24HourFormat ? 'HH:mm' : 'hh:mm a').format(
              DateTime(2026, 1, 1, selectedTime!.hour, selectedTime!.minute)))),
            const Icon(Icons.keyboard_arrow_down_rounded),
          ]),
        ),
      ),
    ]);
  }
}
