
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/doctor_profile_model.dart';
import '../../core/services/doctor_service.dart';
import '../../providers/doctor_provider.dart';

class DoctorScheduleScreen extends StatefulWidget {
  final DoctorDirectoryEntry doctor;
  final String clinicId;

  const DoctorScheduleScreen({
    super.key,
    required this.doctor,
    required this.clinicId,
  });

  @override
  State<DoctorScheduleScreen> createState() =>
      _DoctorScheduleScreenState();
}

class _DoctorScheduleScreenState extends State<DoctorScheduleScreen> {
  static const Color primary = Color(0xFF536FE0);
  static const Color ink = Color(0xFF202B45);
  static const Color muted = Color(0xFF8993A8);
  static const Color canvas = Color(0xFFF5F6FB);

  static const List<String> days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  late Map<String, DoctorDaySchedule> schedule;

  bool saving = false;

  @override
  void initState() {
    super.initState();

    final existing = widget.doctor.profile?.weeklySchedule ?? {};

    schedule = {
      for (final day in days)
        day: existing[day] ??
            const DoctorDaySchedule(
              isWorking: false,
              startTime: '09:00',
              endTime: '17:00',
            ),
    };
  }

  int get workingDays =>
      schedule.values.where((item) => item.isWorking).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: canvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(19, 8, 19, 25),
                children: [
                  _buildHero(),
                  const SizedBox(height: 20),
                  _buildSummary(),
                  const SizedBox(height: 26),
                  _buildSectionHeading(),
                  const SizedBox(height: 13),
                  ...days.map(
                    (day) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildDayCard(day),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildInformationCard(),
                ],
              ),
            ),
            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 9, 19, 12),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: ink,
            ),
          ),
          const SizedBox(width: 5),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Doctor availability',
                  style: TextStyle(
                    color: ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Weekly working hours',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF0FF),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              color: primary,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    final doctor = widget.doctor;
    final photo = doctor.photoUrl;

    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFE9EEFF),
            Color(0xFFF1F1FF),
            Color(0xFFEAF6F3),
          ],
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: Colors.white),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: primary.withOpacity(.13),
                  blurRadius: 13,
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 28,
              backgroundColor: const Color(0xFFDCE5FF),
              backgroundImage:
                  photo != null && photo.isNotEmpty
                      ? NetworkImage(photo)
                      : null,
              child: photo == null || photo.isEmpty
                  ? const Icon(
                      Icons.person_rounded,
                      color: primary,
                      size: 28,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MANAGE SCHEDULE',
                  style: TextStyle(
                    color: primary,
                    fontSize: 9,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  doctor.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  doctor.specialization.isEmpty
                      ? 'Professional availability'
                      : doctor.specialization,
                  style: const TextStyle(
                    color: Color(0xFF78849C),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    final percentage = (workingDays / 7 * 100).round();

    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE9ECF3)),
        boxShadow: [
          BoxShadow(
            color: ink.withOpacity(.035),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Weekly overview',
                  style: TextStyle(
                    color: ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9F6F2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$percentage% availability',
                  style: const TextStyle(
                    color: Color(0xFF219B80),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          Row(
            children: [
              _summaryValue(
                '$workingDays',
                'Working days',
                const Color(0xFF536FE0),
              ),
              const SizedBox(width: 25),
              _summaryValue(
                '${7 - workingDays}',
                'Days off',
                const Color(0xFFD49A47),
              ),
              const SizedBox(width: 25),
              _summaryValue(
                '${schedule.values.where((e) => e.isWorking && e.breakStartTime != null).length}',
                'Break days',
                const Color(0xFF219B80),
              ),
            ],
          ),
          const SizedBox(height: 17),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: workingDays / 7,
              minHeight: 7,
              backgroundColor: const Color(0xFFEDF0F7),
              valueColor: const AlwaysStoppedAnimation(primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryValue(
    String value,
    String label,
    Color color,
  ) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 25,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: muted,
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading() {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Weekly planner',
                style: TextStyle(
                  color: ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.4,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Configure availability for each day',
                style: TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: _copyMondayToWeekdays,
          child: const Text(
            'Copy Monday',
            style: TextStyle(
              color: primary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDayCard(String day) {
    final item = schedule[day]!;
    final isWorking = item.isWorking;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: isWorking
              ? const Color(0xFFDCE4FF)
              : const Color(0xFFE9ECF3),
          width: isWorking ? 1.3 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: ink.withOpacity(.025),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 39,
                width: 39,
                decoration: BoxDecoration(
                  color: isWorking
                      ? const Color(0xFFEDF0FF)
                      : const Color(0xFFF2F3F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.calendar_today_rounded,
                  size: 17,
                  color: isWorking ? primary : muted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      day,
                      style: const TextStyle(
                        color: ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isWorking
                          ? '${_formatTime(item.startTime)} – ${_formatTime(item.endTime)}'
                          : 'Not available',
                      style: const TextStyle(
                        color: muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: isWorking,
                activeColor: primary,
                onChanged: (value) {
                  setState(() {
                    schedule[day] = DoctorDaySchedule(
                      isWorking: value,
                      startTime: item.startTime,
                      endTime: item.endTime,
                      breakStartTime: item.breakStartTime,
                      breakEndTime: item.breakEndTime,
                    );
                  });
                },
              ),
            ],
          ),
          if (isWorking) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _timeField(
                    'START TIME',
                    item.startTime,
                    () => _pickTime(day, TimeField.start),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _timeField(
                    'END TIME',
                    item.endTime,
                    () => _pickTime(day, TimeField.end),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            _breakPanel(day, item),
          ],
        ],
      ),
    );
  }

  Widget _timeField(
    String label,
    String value,
    VoidCallback onTap,
  ) {
    return Material(
      color: const Color(0xFFF6F7FC),
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: muted,
                  fontSize: 8,
                  letterSpacing: .8,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    color: primary,
                    size: 16,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    _formatTime(value),
                    style: const TextStyle(
                      color: ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.edit_rounded,
                    color: muted,
                    size: 12,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _breakPanel(
    String day,
    DoctorDaySchedule item,
  ) {
    final hasBreak =
        item.breakStartTime != null && item.breakEndTime != null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8ED),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFFFEBD0)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.free_breakfast_rounded,
                color: Color(0xFFC18A43),
                size: 17,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Break period',
                  style: TextStyle(
                    color: Color(0xFF87643B),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    schedule[day] = DoctorDaySchedule(
                      isWorking: true,
                      startTime: item.startTime,
                      endTime: item.endTime,
                      breakStartTime:
                          hasBreak ? null : '13:00',
                      breakEndTime:
                          hasBreak ? null : '14:00',
                    );
                  });
                },
                child: Text(
                  hasBreak ? 'Remove' : '+ Add break',
                  style: const TextStyle(
                    color: Color(0xFFB17A36),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          if (hasBreak) ...[
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: _timeField(
                    'BREAK START',
                    item.breakStartTime!,
                    () => _pickTime(day, TimeField.breakStart),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _timeField(
                    'BREAK END',
                    item.breakEndTime!,
                    () => _pickTime(day, TimeField.breakEnd),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInformationCard() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF0FF),
        borderRadius: BorderRadius.circular(15),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: primary,
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'This is the doctor’s regular weekly availability. Individual appointment slots, holidays and leave can be managed separately.',
              style: TextStyle(
                color: Color(0xFF53658D),
                fontSize: 10,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(19, 12, 19, 17),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE9ECF3)),
        ),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 51,
        child: ElevatedButton.icon(
          onPressed: saving ? null : _save,
          icon: saving
              ? const SizedBox(
                  height: 17,
                  width: 17,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Icon(Icons.check_circle_outline_rounded),
          label: Text(
            saving ? 'Saving schedule...' : 'Save weekly availability',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
    );
  }

  void _copyMondayToWeekdays() {
    final monday = schedule['Monday']!;

    setState(() {
      for (final day in days.skip(1).take(5)) {
        schedule[day] = DoctorDaySchedule(
          isWorking: monday.isWorking,
          startTime: monday.startTime,
          endTime: monday.endTime,
          breakStartTime: monday.breakStartTime,
          breakEndTime: monday.breakEndTime,
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Monday timings copied to Tuesday–Saturday.'),
      ),
    );
  }

  Future<void> _pickTime(
    String day,
    TimeField field,
  ) async {
    final item = schedule[day]!;

    final value = switch (field) {
      TimeField.start => item.startTime,
      TimeField.end => item.endTime,
      TimeField.breakStart => item.breakStartTime ?? '13:00',
      TimeField.breakEnd => item.breakEndTime ?? '14:00',
    };

    final parts = value.split(':');

    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts[1]) ?? 0,
      ),
    );

    if (picked == null || !mounted) return;

    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';

    setState(() {
      schedule[day] = DoctorDaySchedule(
        isWorking: item.isWorking,
        startTime: field == TimeField.start
            ? formatted
            : item.startTime,
        endTime: field == TimeField.end
            ? formatted
            : item.endTime,
        breakStartTime: field == TimeField.breakStart
            ? formatted
            : item.breakStartTime,
        breakEndTime: field == TimeField.breakEnd
            ? formatted
            : item.breakEndTime,
      );
    });
  }

  int _minutes(String value) {
    final parts = value.split(':');
    return (int.tryParse(parts[0]) ?? 0) * 60 +
        (int.tryParse(parts[1]) ?? 0);
  }

  String _formatTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 9,
      minute: int.tryParse(parts[1]) ?? 0,
    ).format(context);
  }

  String? _validate() {
    if (workingDays == 0) {
      return 'Select at least one working day.';
    }

    for (final day in days) {
      final item = schedule[day]!;

      if (!item.isWorking) continue;

      final start = _minutes(item.startTime);
      final end = _minutes(item.endTime);

      if (end <= start) {
        return '$day: end time must be after start time.';
      }

      final hasBreak = item.breakStartTime != null &&
          item.breakEndTime != null;

      if (hasBreak) {
        final breakStart = _minutes(item.breakStartTime!);
        final breakEnd = _minutes(item.breakEndTime!);

        if (breakEnd <= breakStart) {
          return '$day: break end must be after break start.';
        }

        if (breakStart < start || breakEnd > end) {
          return '$day: break must be inside working hours.';
        }
      }
    }

    return null;
  }

  Future<void> _save() async {
    final validation = _validate();

    if (validation != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validation)),
      );
      return;
    }

    setState(() => saving = true);

    final existing = widget.doctor.profile;

    final updated = DoctorProfileModel(
      userId: widget.doctor.userId,
      clinicId: widget.clinicId,
      specialization: existing?.specialization ?? '',
      qualification: existing?.qualification ?? '',
      registrationNumber: existing?.registrationNumber ?? '',
      experienceYears: existing?.experienceYears ?? 0,
      bio: existing?.bio ?? '',
      consultationFee: existing?.consultationFee ?? 0,
      branchIds: existing?.branchIds ?? [],
      treatmentIds: existing?.treatmentIds ?? [],
      weeklySchedule: Map<String, DoctorDaySchedule>.from(schedule),
      isActive: existing?.isActive ?? true,
      createdAt: existing?.createdAt,
      createdBy: existing?.createdBy,
      updatedBy: existing?.updatedBy,
    );

    final success =
        await context.read<DoctorProvider>().saveDoctorProfile(
              doctorUid: widget.doctor.userId,
              profile: updated,
            );

    if (!mounted) return;

    setState(() => saving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Weekly availability saved successfully.'),
        ),
      );
      Navigator.pop(context);
    } else {
      final error =
          context.read<DoctorProvider>().errorMessage;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Unable to save schedule.'),
        ),
      );
    }
  }
}

enum TimeField {
  start,
  end,
  breakStart,
  breakEnd,
}
