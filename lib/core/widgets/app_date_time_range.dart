import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class AppDateTimeRange extends StatelessWidget {
  final DateTime? selectedDate;
  final TimeOfDay? startTime, endTime;
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<TimeOfDay> onStartTimeChanged, onEndTimeChanged;
  final DateTime? firstDate, lastDate;
  final int intervalMinutes;
  final bool allowPastDates;
  const AppDateTimeRange({super.key, required this.selectedDate, required this.startTime,
    required this.endTime, required this.onDateChanged, required this.onStartTimeChanged,
    required this.onEndTimeChanged, this.firstDate, this.lastDate,
    this.intervalMinutes = 15, this.allowPastDates = false}) : assert(intervalMinutes > 0);

  int _mins(TimeOfDay t) => t.hour * 60 + t.minute;
  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final min = firstDate ?? (allowPastDates ? DateTime(1900) : DateTime(now.year, now.month, now.day));
    final max = lastDate ?? DateTime(2100);
    final selected = selectedDate ?? now;
    final initial = selected.isBefore(min) ? min : selected.isAfter(max) ? max : selected;
    final result = await showDatePicker(context: context, initialDate: initial, firstDate: min, lastDate: max);
    if (result != null) onDateChanged(result);
  }
  Future<void> _pickStart(BuildContext context) async {
    final t = await showTimePicker(context: context, initialTime: startTime ?? TimeOfDay.now());
    if (t == null || (endTime != null && _mins(t) >= _mins(endTime!))) return;
    onStartTimeChanged(t);
  }
  Future<void> _pickEnd(BuildContext context) async {
    if (startTime == null) return;
    final initial = endTime ?? TimeOfDay.fromDateTime(DateTime(2026, 1, 1, startTime!.hour, startTime!.minute).add(Duration(minutes: intervalMinutes)));
    final t = await showTimePicker(context: context, initialTime: initial);
    if (t == null || _mins(t) <= _mins(startTime!)) return;
    onEndTimeChanged(t);
  }
  String _time(TimeOfDay? t) => t == null ? 'Select time' :
    DateFormat('hh:mm a').format(DateTime(2026, 1, 1, t.hour, t.minute));
  Widget _tile(BuildContext context, IconData icon, String label, String value, VoidCallback? tap) {
    final theme = Theme.of(context);
    return Expanded(child: InkWell(onTap: tap, borderRadius: BorderRadius.circular(13),
      child: Container(padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: theme.inputDecorationTheme.fillColor ?? AppColors.surface,
          borderRadius: BorderRadius.circular(13), border: Border.all(color: AppColors.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: AppColors.primary, size: 21), const SizedBox(height: 12),
          Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 5), Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800)),
        ]),
      ),
    ));
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    _tile(context, Icons.calendar_month_outlined, 'Appointment date',
      selectedDate == null ? 'Select date' : DateFormat('EEE, dd MMM yyyy').format(selectedDate!),
      () => _pickDate(context)),
    const SizedBox(height: 12),
    Row(children: [
      _tile(context, Icons.access_time_rounded, 'Start time', _time(startTime), () => _pickStart(context)),
      const SizedBox(width: 12),
      _tile(context, Icons.schedule_rounded, 'End time', _time(endTime), startTime == null ? null : () => _pickEnd(context)),
    ]),
  ]);
}
