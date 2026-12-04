
import 'package:cloud_firestore/cloud_firestore.dart';

class PatientModel {
  final String id;
  final String clinicId;

  final String name;
  final String phone;
  final String email;

  final bool isActive;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  final String? createdBy;
  final String? updatedBy;

  const PatientModel({
    required this.id,
    required this.clinicId,
    required this.name,
    required this.phone,
    this.email = '',
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
  });

  // =============================================================
  // FIRESTORE FACTORY
  // =============================================================

  factory PatientModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return PatientModel(
      id: id,
      clinicId: map['clinicId']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      phone: map['phone']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      isActive: map['isActive'] as bool? ?? true,
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      createdBy: map['createdBy']?.toString(),
      updatedBy: map['updatedBy']?.toString(),
    );
  }

  // =============================================================
  // FIRESTORE MAP
  // =============================================================

  Map<String, dynamic> toMap() {
    return {
      'clinicId': clinicId,
      'name': name.trim(),
      'phone': phone.trim(),
      'email': email.trim(),
      'isActive': isActive,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
      'updatedBy': updatedBy,
    };
  }

  // =============================================================
  // COPY WITH
  // =============================================================

  PatientModel copyWith({
    String? id,
    String? clinicId,
    String? name,
    String? phone,
    String? email,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? updatedBy,
  }) {
    return PatientModel(
      id: id ?? this.id,
      clinicId: clinicId ?? this.clinicId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  // =============================================================
  // DATE PARSER
  // =============================================================

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }
}
