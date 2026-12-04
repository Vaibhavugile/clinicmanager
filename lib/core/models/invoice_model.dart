
import 'package:cloud_firestore/cloud_firestore.dart';

enum InvoiceType {
  appointment,
  individual,
  sales,
}

enum InvoiceStatus {
  draft,
  unpaid,
  partiallyPaid,
  paid,
  cancelled,
}

enum PaymentMethod {
  cash,
  upi,
  card,
  bankTransfer,
  cheque,
  other,
}

enum PaymentStatus {
  completed,
  refunded,
  cancelled,
}

class InvoiceItem {
  final String id;
  final String description;
  final String? referenceId;
  final String itemType;
  final double quantity;
  final double unitPrice;
  final double discount;
  final double taxPercentage;

  const InvoiceItem({
    required this.id,
    required this.description,
    this.referenceId,
    this.itemType = 'service',
    this.quantity = 1,
    required this.unitPrice,
    this.discount = 0,
    this.taxPercentage = 0,
  });

  double get subtotal => quantity * unitPrice;

  double get taxableAmount =>
      (subtotal - discount).clamp(0, double.infinity).toDouble();

  double get taxAmount => taxableAmount * taxPercentage / 100;

  double get total => taxableAmount + taxAmount;

  factory InvoiceItem.fromMap(Map<String, dynamic> map) {
    return InvoiceItem(
      id: map['id']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      referenceId: map['referenceId']?.toString(),
      itemType: map['itemType']?.toString() ?? 'service',
      quantity: _toDouble(map['quantity'], 1),
      unitPrice: _toDouble(map['unitPrice']),
      discount: _toDouble(map['discount']),
      taxPercentage: _toDouble(map['taxPercentage']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'description': description,
      'referenceId': referenceId,
      'itemType': itemType,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'discount': discount,
      'taxPercentage': taxPercentage,
    };
  }

  InvoiceItem copyWith({
    String? id,
    String? description,
    String? referenceId,
    String? itemType,
    double? quantity,
    double? unitPrice,
    double? discount,
    double? taxPercentage,
  }) {
    return InvoiceItem(
      id: id ?? this.id,
      description: description ?? this.description,
      referenceId: referenceId ?? this.referenceId,
      itemType: itemType ?? this.itemType,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      discount: discount ?? this.discount,
      taxPercentage: taxPercentage ?? this.taxPercentage,
    );
  }
}

class InvoicePayment {
  final String id;
  final double amount;
  final PaymentMethod method;
  final PaymentStatus status;
  final String? transactionReference;
  final String? notes;
  final DateTime paymentDate;
  final String? receivedBy;

  const InvoicePayment({
    required this.id,
    required this.amount,
    required this.method,
    this.status = PaymentStatus.completed,
    this.transactionReference,
    this.notes,
    required this.paymentDate,
    this.receivedBy,
  });

  factory InvoicePayment.fromMap(Map<String, dynamic> map) {
    return InvoicePayment(
      id: map['id']?.toString() ?? '',
      amount: _toDouble(map['amount']),
      method: _enumFromString(
        PaymentMethod.values,
        map['method'],
        PaymentMethod.cash,
      ),
      status: _enumFromString(
        PaymentStatus.values,
        map['status'],
        PaymentStatus.completed,
      ),
      transactionReference: map['transactionReference']?.toString(),
      notes: map['notes']?.toString(),
      paymentDate: _parseDate(map['paymentDate']) ?? DateTime.now(),
      receivedBy: map['receivedBy']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'method': method.name,
      'status': status.name,
      'transactionReference': transactionReference,
      'notes': notes,
      'paymentDate': Timestamp.fromDate(paymentDate),
      'receivedBy': receivedBy,
    };
  }

  InvoicePayment copyWith({
    String? id,
    double? amount,
    PaymentMethod? method,
    PaymentStatus? status,
    String? transactionReference,
    String? notes,
    DateTime? paymentDate,
    String? receivedBy,
  }) {
    return InvoicePayment(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      method: method ?? this.method,
      status: status ?? this.status,
      transactionReference:
          transactionReference ?? this.transactionReference,
      notes: notes ?? this.notes,
      paymentDate: paymentDate ?? this.paymentDate,
      receivedBy: receivedBy ?? this.receivedBy,
    );
  }
}

class InvoiceModel {
  final String id;
  final String invoiceNumber;

  final String clinicId;
  final String branchId;

  final InvoiceType type;

  final String patientId;
  final String patientName;
  final String patientPhone;

  final String? appointmentId;
  final String? doctorId;
  final String? doctorName;

  final List<InvoiceItem> items;
  final List<InvoicePayment> payments;

  final double discountAmount;
  final double taxAmount;
  final double roundOff;

  final InvoiceStatus status;

  final String? notes;
  final String? terms;

  final DateTime invoiceDate;
  final DateTime? dueDate;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  final String? createdBy;
  final String? updatedBy;

  const InvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.clinicId,
    required this.branchId,
    required this.type,
    required this.patientId,
    required this.patientName,
    required this.patientPhone,
    this.appointmentId,
    this.doctorId,
    this.doctorName,
    this.items = const [],
    this.payments = const [],
    this.discountAmount = 0,
    this.taxAmount = 0,
    this.roundOff = 0,
    this.status = InvoiceStatus.draft,
    this.notes,
    this.terms,
    required this.invoiceDate,
    this.dueDate,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.updatedBy,
  });

  double get subtotal =>
      items.fold(0, (sum, item) => sum + item.subtotal);

  double get itemDiscount =>
      items.fold(0, (sum, item) => sum + item.discount);

  double get itemTax =>
      items.fold(0, (sum, item) => sum + item.taxAmount);

  double get totalDiscount => itemDiscount + discountAmount;

  double get totalTax => itemTax + taxAmount;

  double get grossTotal {
    final value = subtotal - totalDiscount + totalTax + roundOff;
    return value < 0 ? 0 : value;
  }

  double get totalPaid => payments
      .where((payment) => payment.status == PaymentStatus.completed)
      .fold(0, (sum, payment) => sum + payment.amount);

  double get balanceDue {
    final balance = grossTotal - totalPaid;
    return balance < 0 ? 0 : balance;
  }

  double get amountOverpaid {
    final amount = totalPaid - grossTotal;
    return amount > 0 ? amount : 0;
  }

  bool get isFullyPaid => balanceDue <= 0;

  bool get hasPayments => totalPaid > 0;

  bool get isOverdue =>
      balanceDue > 0 &&
      dueDate != null &&
      dueDate!.isBefore(DateTime.now());

  InvoiceStatus get calculatedStatus {
    if (status == InvoiceStatus.cancelled ||
        status == InvoiceStatus.draft) {
      return status;
    }

    if (isFullyPaid) return InvoiceStatus.paid;
    if (hasPayments) return InvoiceStatus.partiallyPaid;

    return InvoiceStatus.unpaid;
  }

  factory InvoiceModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return InvoiceModel(
      id: id,
      invoiceNumber: map['invoiceNumber']?.toString() ?? '',
      clinicId: map['clinicId']?.toString() ?? '',
      branchId: map['branchId']?.toString() ?? '',
      type: _enumFromString(
        InvoiceType.values,
        map['type'],
        InvoiceType.individual,
      ),
      patientId: map['patientId']?.toString() ?? '',
      patientName: map['patientName']?.toString() ?? '',
      patientPhone: map['patientPhone']?.toString() ?? '',
      appointmentId: map['appointmentId']?.toString(),
      doctorId: map['doctorId']?.toString(),
      doctorName: map['doctorName']?.toString(),
      items: (map['items'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => InvoiceItem.fromMap(
                Map<String, dynamic>.from(item),
              ))
          .toList(),
      payments: (map['payments'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((payment) => InvoicePayment.fromMap(
                Map<String, dynamic>.from(payment),
              ))
          .toList(),
      discountAmount: _toDouble(map['discountAmount']),
      taxAmount: _toDouble(map['taxAmount']),
      roundOff: _toDouble(map['roundOff']),
      status: _enumFromString(
        InvoiceStatus.values,
        map['status'],
        InvoiceStatus.draft,
      ),
      notes: map['notes']?.toString(),
      terms: map['terms']?.toString(),
      invoiceDate: _parseDate(map['invoiceDate']) ?? DateTime.now(),
      dueDate: _parseDate(map['dueDate']),
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      createdBy: map['createdBy']?.toString(),
      updatedBy: map['updatedBy']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'invoiceNumber': invoiceNumber,
      'clinicId': clinicId,
      'branchId': branchId,
      'type': type.name,
      'patientId': patientId,
      'patientName': patientName,
      'patientPhone': patientPhone,
      'appointmentId': appointmentId,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'items': items.map((item) => item.toMap()).toList(),
      'payments': payments.map((payment) => payment.toMap()).toList(),
      'discountAmount': discountAmount,
      'taxAmount': taxAmount,
      'roundOff': roundOff,
      'status': calculatedStatus.name,
      'notes': notes,
      'terms': terms,
      'invoiceDate': Timestamp.fromDate(invoiceDate),
      'dueDate': dueDate == null
          ? null
          : Timestamp.fromDate(dueDate!),
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
      'updatedBy': updatedBy,
    };
  }

  InvoiceModel copyWith({
    String? id,
    String? invoiceNumber,
    String? clinicId,
    String? branchId,
    InvoiceType? type,
    String? patientId,
    String? patientName,
    String? patientPhone,
    String? appointmentId,
    String? doctorId,
    String? doctorName,
    List<InvoiceItem>? items,
    List<InvoicePayment>? payments,
    double? discountAmount,
    double? taxAmount,
    double? roundOff,
    InvoiceStatus? status,
    String? notes,
    String? terms,
    DateTime? invoiceDate,
    DateTime? dueDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
    String? updatedBy,
  }) {
    return InvoiceModel(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      clinicId: clinicId ?? this.clinicId,
      branchId: branchId ?? this.branchId,
      type: type ?? this.type,
      patientId: patientId ?? this.patientId,
      patientName: patientName ?? this.patientName,
      patientPhone: patientPhone ?? this.patientPhone,
      appointmentId: appointmentId ?? this.appointmentId,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      items: items ?? this.items,
      payments: payments ?? this.payments,
      discountAmount: discountAmount ?? this.discountAmount,
      taxAmount: taxAmount ?? this.taxAmount,
      roundOff: roundOff ?? this.roundOff,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      terms: terms ?? this.terms,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
      updatedBy: updatedBy ?? this.updatedBy,
    );
  }
}

double _toDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

DateTime? _parseDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

T _enumFromString<T extends Enum>(
  List<T> values,
  dynamic value,
  T fallback,
) {
  return values.firstWhere(
    (item) => item.name == value?.toString(),
    orElse: () => fallback,
  );
}
