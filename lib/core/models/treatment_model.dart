
import 'package:cloud_firestore/cloud_firestore.dart';

class TreatmentModel {
  final String id;
  final String clinicId;
  final String name;
  final String category;
  final String description;
  final int durationMinutes;
  final double basePrice;

  /// Optional doctor-specific prices.
  /// Key = Firebase UID, Value = treatment price.
  final Map<String, double> doctorPricing;

  /// Branches where this treatment is available.
  final List<String> branchIds;

  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;
  final String? updatedBy;

  const TreatmentModel({
    required this.id,
    required this.clinicId,
    required this.name,
    this.category = '',
    this.description = '',
    this.durationMinutes = 30,
    this.basePrice = 0,
    this.doctorPricing = const {},
    this.branchIds = const [],
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
  });

  /// Returns the doctor-specific price when configured.
  /// Otherwise, returns the default clinic price.
  double priceForDoctor(String doctorUid) {
    return doctorPricing[doctorUid] ?? basePrice;
  }

  factory TreatmentModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    final rawPricing = map['doctorPricing'];

    final pricing = <String, double>{};

    if (rawPricing is Map) {
      rawPricing.forEach((key, value) {
        if (value is num) {
          pricing[key.toString()] = value.toDouble();
        }
      });
    }

    return TreatmentModel(
      id: documentId ?? map['id']?.toString() ?? '',
      clinicId: map['clinicId']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      category: map['category']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 30,
      basePrice: (map['basePrice'] as num?)?.toDouble() ?? 0,
      doctorPricing: pricing,
      branchIds: (map['branchIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      isActive: map['isActive'] as bool? ?? true,
      createdAt: _dateFromValue(map['createdAt']),
      updatedAt: _dateFromValue(map['updatedAt']),
      createdBy: map['createdBy']?.toString(),
      updatedBy: map['updatedBy']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'clinicId': clinicId,
      'name': name.trim(),
      'category': category.trim(),
      'description': description.trim(),
      'durationMinutes': durationMinutes,
      'basePrice': basePrice,
      'doctorPricing': doctorPricing,
      'branchIds': branchIds,
      'isActive': isActive,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
      'updatedBy': updatedBy,
    };
  }

  TreatmentModel copyWith({
    String? id,
    String? clinicId,
    String? name,
    String? category,
    String? description,
    int? durationMinutes,
    double? basePrice,
    Map<String, double>? doctorPricing,
    List<String>? branchIds,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? updatedBy,
  }) {
    return TreatmentModel(
      id: id ?? this.id,
      clinicId: clinicId ?? this.clinicId,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      basePrice: basePrice ?? this.basePrice,
      doctorPricing: doctorPricing ?? this.doctorPricing,
      branchIds: branchIds ?? this.branchIds,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }

  static DateTime? _dateFromValue(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
