import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class AppDatePicker extends StatelessWidget {
  final DateTime? selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final DateTime? firstDate, lastDate;
  final String label, hintText;
  final bool allowPastDates, enabled;
  const AppDatePicker({
    super.key, required this.selectedDate, required this.onDateSelected,
    this.firstDate, this.lastDate, this.label = 'Date', this.hintText = 'Select date',
    this.allowPastDates = true, this.enabled = true,
  });

  Future<void> _pick(BuildContext context) async {
    if (!enabled) return;
    final now = DateTime.now();
    final min = firstDate ?? (allowPastDates ? DateTime(1900) : DateTime(now.year, now.month, now.day));
    final max = lastDate ?? DateTime(2100);
    final initial = selectedDate == null ? now
        : selectedDate!.isBefore(min) ? min : selectedDate!.isAfter(max) ? max : selectedDate!;
    final result = await showDatePicker(context: context, initialDate: initial, firstDate: min, lastDate: max);
    if (result != null) onDateSelected(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 9),
      InkWell(onTap: enabled ? () => _pick(context) : null, borderRadius: BorderRadius.circular(12),
        child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
          decoration: BoxDecoration(
            color: theme.inputDecorationTheme.fillColor ?? AppColors.surface,
            borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border),
          ),
          child: Row(children: [
            const Icon(Icons.calendar_month_outlined, color: AppColors.primary, size: 21),
            const SizedBox(width: 12),
            Expanded(child: Text(selectedDate == null ? hintText : DateFormat('dd MMM yyyy').format(selectedDate!),
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
            const Icon(Icons.keyboard_arrow_down_rounded),
          ]),
        ),
      ),
    ]);
  }
}

class AppDateRangePicker extends StatelessWidget {
  final DateTimeRange? selectedRange;
  final ValueChanged<DateTimeRange> onRangeSelected;
  final String label;
  final DateTime? firstDate, lastDate;
  const AppDateRangePicker({
    super.key, required this.selectedRange, required this.onRangeSelected,
    this.label = 'Date range', this.firstDate, this.lastDate,
  });
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final text = selectedRange == null ? 'Select date range'
        : '${DateFormat('dd MMM yyyy').format(selectedRange!.start)} - ${DateFormat('dd MMM yyyy').format(selectedRange!.end)}';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 9),
      InkWell(
        onTap: () async {
          final range = await showDateRangePicker(
            context: context, firstDate: firstDate ?? DateTime(2000),
            lastDate: lastDate ?? DateTime(now.year + 5), initialDateRange: selectedRange,
          );
          if (range != null) onRangeSelected(range);
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(border: Border.all(color: AppColors.border), borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.date_range_outlined, color: AppColors.primary),
            const SizedBox(width: 12), Expanded(child: Text(text)),
            const Icon(Icons.keyboard_arrow_down_rounded),
          ]),
        ),
      ),
    ]);
  }
}
