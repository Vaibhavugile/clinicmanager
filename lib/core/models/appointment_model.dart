
import 'package:cloud_firestore/cloud_firestore.dart';

enum AppointmentStatus {
  pending,
  confirmed,
  completed,
  cancelled,
  noShow,
  postponed,
}

class AppointmentModel {
  final String id;
  final String clinicId;
  final String branchId;
  final String patientId;
  final String doctorId;
  final String treatmentId;

  final String patientName;
  final String patientPhone;
  final String doctorName;
  final String treatmentName;

  final DateTime startAt;
  final DateTime endAt;

  final int durationMinutes;
  final double price;

  final AppointmentStatus status;

  final String reason;
  final String notes;
  final String postponedReason;

  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;

  const AppointmentModel({
    required this.id,
    required this.clinicId,
    required this.branchId,
    required this.patientId,
    required this.doctorId,
    required this.treatmentId,
    required this.patientName,
    required this.patientPhone,
    required this.doctorName,
    required this.treatmentName,
    required this.startAt,
    required this.endAt,
    required this.durationMinutes,
    required this.price,
    required this.status,
    this.reason = '',
    this.notes = '',
    this.postponedReason = '',
    this.createdAt,
    this.updatedAt,
    this.createdBy,
  });

  static DateTime? _dateFrom(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static AppointmentStatus _statusFrom(dynamic value) {
    return AppointmentStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => AppointmentStatus.pending,
    );
  }

  factory AppointmentModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return AppointmentModel(
      id: id,
      clinicId: map['clinicId'] ?? '',
      branchId: map['branchId'] ?? '',
      patientId: map['patientId'] ?? '',
      doctorId: map['doctorId'] ?? '',
      treatmentId: map['treatmentId'] ?? '',
      patientName: map['patientName'] ?? '',
      patientPhone: map['patientPhone'] ?? '',
      doctorName: map['doctorName'] ?? '',
      treatmentName: map['treatmentName'] ?? '',
      startAt: _dateFrom(map['startAt']) ?? DateTime.now(),
      endAt: _dateFrom(map['endAt']) ?? DateTime.now(),
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 0,
      price: (map['price'] as num?)?.toDouble() ?? 0,
      status: _statusFrom(map['status']),
      reason: map['reason'] ?? '',
      notes: map['notes'] ?? '',
      postponedReason: map['postponedReason'] ?? '',
      createdAt: _dateFrom(map['createdAt']),
      updatedAt: _dateFrom(map['updatedAt']),
      createdBy: map['createdBy'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'clinicId': clinicId,
      'branchId': branchId,
      'patientId': patientId,
      'doctorId': doctorId,
      'treatmentId': treatmentId,
      'patientName': patientName,
      'patientPhone': patientPhone,
      'doctorName': doctorName,
      'treatmentName': treatmentName,
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(endAt),
      'durationMinutes': durationMinutes,
      'price': price,
      'status': status.name,
      'reason': reason,
      'notes': notes,
      'postponedReason': postponedReason,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
    };
  }

  AppointmentModel copyWith({
    AppointmentStatus? status,
    String? notes,
    String? reason,
    String? postponedReason,
    DateTime? startAt,
    DateTime? endAt,
    String? doctorId,
    String? doctorName,
    String? treatmentId,
    String? treatmentName,
    int? durationMinutes,
    double? price,
  }) {
    return AppointmentModel(
      id: id,
      clinicId: clinicId,
      branchId: branchId,
      patientId: patientId,
      doctorId: doctorId ?? this.doctorId,
      treatmentId: treatmentId ?? this.treatmentId,
      patientName: patientName,
      patientPhone: patientPhone,
      doctorName: doctorName ?? this.doctorName,
      treatmentName: treatmentName ?? this.treatmentName,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      price: price ?? this.price,
      status: status ?? this.status,
      reason: reason ?? this.reason,
      notes: notes ?? this.notes,
      postponedReason: postponedReason ?? this.postponedReason,
      createdAt: createdAt,
      updatedAt: updatedAt,
      createdBy: createdBy,
    );
  }
}
