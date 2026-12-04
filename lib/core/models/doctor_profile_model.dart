
import 'package:cloud_firestore/cloud_firestore.dart';

class DoctorProfileModel {
  final String userId;
  final String clinicId;

  final String specialization;
  final String qualification;
  final String registrationNumber;
  final int experienceYears;
  final String bio;

  final double consultationFee;

  final List<String> branchIds;
  final List<String> treatmentIds;

  // Weekly working schedule
  final Map<String, DoctorDaySchedule> weeklySchedule;

  final bool isActive;

  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;
  final String? updatedBy;

  const DoctorProfileModel({
    required this.userId,
    required this.clinicId,
    this.specialization = '',
    this.qualification = '',
    this.registrationNumber = '',
    this.experienceYears = 0,
    this.bio = '',
    this.consultationFee = 0,
    this.branchIds = const [],
    this.treatmentIds = const [],
    this.weeklySchedule = const {},
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
  });

  factory DoctorProfileModel.fromMap(Map<String, dynamic> map) {
    final rawSchedule = map['weeklySchedule'];

    final schedule = <String, DoctorDaySchedule>{};

    if (rawSchedule is Map) {
      rawSchedule.forEach((key, value) {
        if (value is Map) {
          schedule[key.toString()] = DoctorDaySchedule.fromMap(
            Map<String, dynamic>.from(value),
          );
        }
      });
    }

    return DoctorProfileModel(
      userId: map['userId']?.toString() ?? '',
      clinicId: map['clinicId']?.toString() ?? '',
      specialization: map['specialization']?.toString() ?? '',
      qualification: map['qualification']?.toString() ?? '',
      registrationNumber:
          map['registrationNumber']?.toString() ?? '',
      experienceYears: _toInt(map['experienceYears']),
      bio: map['bio']?.toString() ?? '',
      consultationFee: _toDouble(map['consultationFee']),
      branchIds: _toStringList(map['branchIds']),
      treatmentIds: _toStringList(map['treatmentIds']),
      weeklySchedule: schedule,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: _toDateTime(map['createdAt']),
      updatedAt: _toDateTime(map['updatedAt']),
      createdBy: map['createdBy']?.toString(),
      updatedBy: map['updatedBy']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'clinicId': clinicId,
      'specialization': specialization,
      'qualification': qualification,
      'registrationNumber': registrationNumber,
      'experienceYears': experienceYears,
      'bio': bio,
      'consultationFee': consultationFee,
      'branchIds': branchIds,
      'treatmentIds': treatmentIds,
      'weeklySchedule': weeklySchedule.map(
        (key, value) => MapEntry(key, value.toMap()),
      ),
      'isActive': isActive,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
      'updatedBy': updatedBy,
    };
  }

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static List<String> _toStringList(dynamic value) {
    if (value is! List) return [];
    return value.map((item) => item.toString()).toList();
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}

class DoctorDaySchedule {
  final bool isWorking;
  final String startTime;
  final String endTime;
  final String? breakStartTime;
  final String? breakEndTime;

  const DoctorDaySchedule({
    this.isWorking = false,
    this.startTime = '09:00',
    this.endTime = '17:00',
    this.breakStartTime,
    this.breakEndTime,
  });

  factory DoctorDaySchedule.fromMap(Map<String, dynamic> map) {
    return DoctorDaySchedule(
      isWorking: map['isWorking'] as bool? ?? false,
      startTime: map['startTime']?.toString() ?? '09:00',
      endTime: map['endTime']?.toString() ?? '17:00',
      breakStartTime: map['breakStartTime']?.toString(),
      breakEndTime: map['breakEndTime']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'isWorking': isWorking,
      'startTime': startTime,
      'endTime': endTime,
      'breakStartTime': breakStartTime,
      'breakEndTime': breakEndTime,
    };
  }

  DoctorDaySchedule copyWith({
    bool? isWorking,
    String? startTime,
    String? endTime,
    String? breakStartTime,
    String? breakEndTime,
  }) {
    return DoctorDaySchedule(
      isWorking: isWorking ?? this.isWorking,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      breakStartTime: breakStartTime ?? this.breakStartTime,
      breakEndTime: breakEndTime ?? this.breakEndTime,
    );
  }
}
