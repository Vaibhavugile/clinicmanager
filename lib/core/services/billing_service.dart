
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/invoice_model.dart';

class BillingService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  BillingService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _invoices(String clinicId) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('invoices');
  }

  DocumentReference<Map<String, dynamic>> _clinic(String clinicId) {
    return _firestore.collection('clinics').doc(clinicId);
  }

  DocumentReference<Map<String, dynamic>> _member(
    String clinicId,
    String uid,
  ) {
    return _clinic(clinicId).collection('members').doc(uid);
  }

  DocumentReference<Map<String, dynamic>> _patient(
    String clinicId,
    String patientId,
  ) {
    return _clinic(clinicId)
        .collection('patients')
        .doc(patientId);
  }

  DocumentReference<Map<String, dynamic>> _appointment(
    String clinicId,
    String appointmentId,
  ) {
    return _clinic(clinicId)
        .collection('appointments')
        .doc(appointmentId);
  }

  DocumentReference<Map<String, dynamic>> _branch(
    String clinicId,
    String branchId,
  ) {
    return _clinic(clinicId)
        .collection('branches')
        .doc(branchId);
  }

  DocumentReference<Map<String, dynamic>> _counter(
    String clinicId,
    String branchId,
    int year,
  ) {
    return _clinic(clinicId)
        .collection('counters')
        .doc('invoice_${branchId}_$year');
  }

  String get _uid {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw Exception('Please sign in to continue.');
    }

    return uid;
  }

  // ------------------------------------------------------------
  // ACCESS VALIDATION
  // ------------------------------------------------------------

  Future<Map<String, dynamic>> _requireMember({
    required String clinicId,
    required String branchId,
    List<String> allowedRoles = const [
      'owner',
      'admin',
      'receptionist',
      'staff',
    ],
  }) async {
    final uid = _uid;

    final results = await Future.wait([
      _clinic(clinicId).get(),
      _member(clinicId, uid).get(),
      _branch(clinicId, branchId).get(),
    ]);

    final clinicSnapshot =
        results[0] as DocumentSnapshot<Map<String, dynamic>>;
    final memberSnapshot =
        results[1] as DocumentSnapshot<Map<String, dynamic>>;
    final branchSnapshot =
        results[2] as DocumentSnapshot<Map<String, dynamic>>;

    if (!clinicSnapshot.exists) {
      throw Exception('Clinic not found.');
    }

    final clinicData = clinicSnapshot.data()!;

    if (clinicData['isActive'] == false ||
        clinicData['isDeleted'] == true) {
      throw Exception('This clinic is currently unavailable.');
    }

    if (!memberSnapshot.exists) {
      throw Exception('You are not a member of this clinic.');
    }

    final memberData = memberSnapshot.data()!;

    if (memberData['isActive'] != true) {
      throw Exception('Your clinic membership is inactive.');
    }

    final role = memberData['role']?.toString() ?? '';

    if (!allowedRoles.contains(role)) {
      throw Exception('You do not have permission to perform this action.');
    }

    if (!branchSnapshot.exists) {
      throw Exception('Branch not found.');
    }

    final branchData = branchSnapshot.data()!;

    if (branchData['isActive'] == false ||
        branchData['isDeleted'] == true) {
      throw Exception('This branch is inactive.');
    }

    final branchIds = List<String>.from(
      memberData['branchIds'] ?? [],
    );

    // Owners and admins can access all clinic branches.
    // Other roles must have an explicit branch assignment.
    if (role != 'owner' &&
        role != 'admin' &&
        !branchIds.contains(branchId)) {
      throw Exception('You do not have access to this branch.');
    }

    return memberData;
  }

  // ------------------------------------------------------------
  // CREATE INVOICE
  // ------------------------------------------------------------

  Future<String> createInvoice(InvoiceModel invoice) async {
    if (invoice.type == InvoiceType.appointment) {
      throw Exception(
        'Use createAppointmentInvoice for appointment billing.',
      );
    }

    return _createInvoice(invoice);
  }

  Future<String> createAppointmentInvoice(
    InvoiceModel invoice,
  ) async {
    if (invoice.type != InvoiceType.appointment) {
      throw Exception('Invalid appointment invoice type.');
    }

    if (invoice.appointmentId == null ||
        invoice.appointmentId!.trim().isEmpty) {
      throw Exception('Appointment ID is required.');
    }

    return _createInvoice(invoice);
  }

  Future<String> _createInvoice(InvoiceModel invoice) async {
    _validateInvoice(invoice);

    final uid = _uid;

    final invoiceRef = invoice.type == InvoiceType.appointment
        ? _invoices(invoice.clinicId)
            .doc('appointment_${invoice.appointmentId}')
        : _invoices(invoice.clinicId).doc();

    final invoiceYear = invoice.invoiceDate.year;

    final counterRef = _counter(
      invoice.clinicId,
      invoice.branchId,
      invoiceYear,
    );

    final clinicRef = _clinic(invoice.clinicId);
    final memberRef = _member(invoice.clinicId, uid);
    final branchRef = _branch(
      invoice.clinicId,
      invoice.branchId,
    );
    final patientRef = _patient(
      invoice.clinicId,
      invoice.patientId,
    );

    final appointmentRef = invoice.appointmentId == null
        ? null
        : _appointment(
            invoice.clinicId,
            invoice.appointmentId!,
          );

    return _firestore.runTransaction<String>((transaction) async {
      // Read all documents before performing any writes.
      final clinicSnapshot = await transaction.get(clinicRef);
      final memberSnapshot = await transaction.get(memberRef);
      final branchSnapshot = await transaction.get(branchRef);
      final patientSnapshot = await transaction.get(patientRef);
      final counterSnapshot = await transaction.get(counterRef);
      final invoiceSnapshot = await transaction.get(invoiceRef);

      DocumentSnapshot<Map<String, dynamic>>? appointmentSnapshot;

      if (appointmentRef != null) {
        appointmentSnapshot = await transaction.get(appointmentRef);
      }

      if (!clinicSnapshot.exists) {
        throw Exception('Clinic not found.');
      }

      final clinicData = clinicSnapshot.data()!;

      if (clinicData['isActive'] == false ||
          clinicData['isDeleted'] == true) {
        throw Exception('Clinic is inactive.');
      }

      if (!memberSnapshot.exists ||
          memberSnapshot.data()?['isActive'] != true) {
        throw Exception('Active clinic membership required.');
      }

      final memberData = memberSnapshot.data()!;
      final role = memberData['role']?.toString() ?? '';

      if (![
        'owner',
        'admin',
        'receptionist',
        'staff',
      ].contains(role)) {
        throw Exception('You cannot create invoices.');
      }

      if (!branchSnapshot.exists) {
        throw Exception('Branch not found.');
      }

      final branchData = branchSnapshot.data()!;

      if (branchData['isActive'] == false ||
          branchData['isDeleted'] == true) {
        throw Exception('Branch is inactive.');
      }

      final branchIds = List<String>.from(
        memberData['branchIds'] ?? [],
      );

      if (role != 'owner' &&
          role != 'admin' &&
          !branchIds.contains(invoice.branchId)) {
        throw Exception('You cannot bill for this branch.');
      }

      if (!patientSnapshot.exists ||
          patientSnapshot.data()?['isActive'] == false) {
        throw Exception('Patient not found or inactive.');
      }

      if (invoiceSnapshot.exists) {
        throw Exception(
          invoice.type == InvoiceType.appointment
              ? 'An invoice already exists for this appointment.'
              : 'Invoice already exists.',
        );
      }

      // Appointment invoices can only be created after completion.
      if (appointmentSnapshot != null) {
        if (!appointmentSnapshot.exists) {
          throw Exception('Appointment not found.');
        }

        final appointmentData = appointmentSnapshot.data()!;

        if (appointmentData['status'] != 'completed') {
          throw Exception(
            'Complete the appointment before generating its invoice.',
          );
        }

        if (appointmentData['patientId'] != invoice.patientId ||
            appointmentData['branchId'] != invoice.branchId) {
          throw Exception(
            'Invoice details do not match the appointment.',
          );
        }

        if (appointmentData['clinicId'] != invoice.clinicId) {
          throw Exception('Appointment belongs to another clinic.');
        }
      }

      final previousSequence =
          (counterSnapshot.data()?['lastNumber'] as num?)?.toInt() ?? 0;

      final nextSequence = previousSequence + 1;

      final invoiceNumber = _generateInvoiceNumber(
        invoice.branchId,
        invoiceYear,
        nextSequence,
      );

      final savedInvoice = invoice.copyWith(
        id: invoiceRef.id,
        invoiceNumber: invoiceNumber,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        createdBy: uid,
        updatedBy: uid,
      );

      transaction.set(counterRef, {
        'lastNumber': nextSequence,
        'year': invoiceYear,
        'branchId': invoice.branchId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      transaction.set(invoiceRef, savedInvoice.toMap());

      // Keep the completed appointment's displayed treatment and fee in sync
      // with its appointment invoice. The invoice remains the financial source
      // of truth; these appointment fields are a denormalized summary used by
      // appointment and patient screens.
      if (appointmentRef != null) {
        final appointmentData = appointmentSnapshot!.data()!;
        final billedTreatmentNames = invoice.items
            .where((item) => item.itemType.toLowerCase() == 'treatment')
            .map((item) => item.description.trim())
            .where((name) => name.isNotEmpty)
            .toSet()
            .toList();

        final treatmentSummary = billedTreatmentNames.isNotEmpty
            ? billedTreatmentNames.join(' • ')
            : appointmentData['treatmentName']?.toString() ?? '';

        transaction.update(appointmentRef, {
          'treatmentName': treatmentSummary,
          'price': invoice.grossTotal,
          'invoiceId': invoiceRef.id,
          'invoiceNumber': invoiceNumber,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': uid,
        });
      }

      return invoiceRef.id;
    });
  }

  void _validateInvoice(InvoiceModel invoice) {
    if (invoice.clinicId.trim().isEmpty) {
      throw Exception('Clinic ID is required.');
    }

    if (invoice.branchId.trim().isEmpty) {
      throw Exception('Branch ID is required.');
    }

    if (invoice.patientId.trim().isEmpty) {
      throw Exception('Patient is required.');
    }

    if (invoice.items.isEmpty) {
      throw Exception('Add at least one invoice item.');
    }

    if (invoice.patientName.trim().isEmpty) {
      throw Exception('Patient name is required.');
    }

    if (invoice.items.any(
      (item) =>
          item.description.trim().isEmpty ||
          item.quantity <= 0 ||
          item.unitPrice < 0 ||
          item.discount < 0 ||
          item.discount > item.quantity * item.unitPrice ||
          item.taxPercentage < 0,
    )) {
      throw Exception('One or more invoice items are invalid.');
    }

    if (invoice.discountAmount < 0 ||
        invoice.taxAmount < 0 ||
        invoice.grossTotal < 0) {
      throw Exception('Invalid invoice totals.');
    }

    if (invoice.payments.isNotEmpty) {
      throw Exception(
        'Create the invoice first, then record payments separately.',
      );
    }
  }

  String _generateInvoiceNumber(
    String branchId,
    int year,
    int sequence,
  ) {
    final branchCode = branchId
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toUpperCase();

    final shortBranchCode = branchCode.length > 6
        ? branchCode.substring(0, 6)
        : branchCode;

    final formattedSequence =
        sequence.toString().padLeft(5, '0');

    return 'INV-$shortBranchCode-$year-$formattedSequence';
  }

  // ------------------------------------------------------------
  // UPDATE APPOINTMENT INVOICE
  // ------------------------------------------------------------

  Future<void> updateAppointmentInvoice({
    required String clinicId,
    required String invoiceId,
    required InvoiceModel updatedInvoice,
  }) async {
    if (updatedInvoice.type != InvoiceType.appointment ||
        updatedInvoice.appointmentId == null ||
        updatedInvoice.appointmentId!.trim().isEmpty) {
      throw Exception('A linked appointment invoice is required.');
    }

    if (updatedInvoice.clinicId != clinicId ||
        updatedInvoice.id != invoiceId) {
      throw Exception('Invoice details do not match the selected invoice.');
    }

    // Reuse the standard item/total validation without rejecting the
    // existing payment history (payments are preserved from Firestore).
    _validateInvoice(updatedInvoice.copyWith(payments: const []));

    final uid = _uid;
    final invoiceRef = _invoices(clinicId).doc(invoiceId);
    final appointmentRef = _appointment(
      clinicId,
      updatedInvoice.appointmentId!,
    );
    final memberRef = _member(clinicId, uid);

    await _firestore.runTransaction((transaction) async {
      final invoiceSnapshot = await transaction.get(invoiceRef);
      final memberSnapshot = await transaction.get(memberRef);
      final appointmentSnapshot = await transaction.get(appointmentRef);

      if (!invoiceSnapshot.exists) {
        throw Exception('Invoice not found.');
      }
      if (!memberSnapshot.exists ||
          memberSnapshot.data()?['isActive'] != true) {
        throw Exception('Active clinic membership required.');
      }

      final memberData = memberSnapshot.data()!;
      final role = memberData['role']?.toString() ?? '';
      if (!['owner', 'admin', 'receptionist', 'staff'].contains(role)) {
        throw Exception('You cannot edit invoices.');
      }

      final existing = InvoiceModel.fromMap(
        invoiceSnapshot.id,
        invoiceSnapshot.data()!,
      );

      if (existing.type != InvoiceType.appointment ||
          existing.appointmentId != updatedInvoice.appointmentId ||
          existing.patientId != updatedInvoice.patientId ||
          existing.branchId != updatedInvoice.branchId) {
        throw Exception('The linked appointment, patient or branch cannot be changed.');
      }
      if (existing.status == InvoiceStatus.cancelled ||
          existing.status == InvoiceStatus.draft) {
        throw Exception('This invoice cannot be edited.');
      }
      if (!appointmentSnapshot.exists) {
        throw Exception('Linked appointment not found.');
      }

      final branchIds = List<String>.from(memberData['branchIds'] ?? []);
      if (role != 'owner' && role != 'admin' &&
          !branchIds.contains(existing.branchId)) {
        throw Exception('You cannot access this invoice.');
      }

      // Never allow editing the bill to make the total lower than payments
      // already collected. Refunds must be recorded through a separate flow.
      final paid = existing.totalPaid;
      if (updatedInvoice.grossTotal + 0.001 < paid) {
        throw Exception(
          'The updated invoice total cannot be less than the amount already paid (₹${paid.toStringAsFixed(2)}).',
        );
      }

      final saved = updatedInvoice.copyWith(
        id: existing.id,
        invoiceNumber: existing.invoiceNumber,
        clinicId: existing.clinicId,
        branchId: existing.branchId,
        type: existing.type,
        patientId: existing.patientId,
        patientName: existing.patientName,
        patientPhone: existing.patientPhone,
        appointmentId: existing.appointmentId,
        payments: existing.payments,
        createdAt: existing.createdAt,
        createdBy: existing.createdBy,
        updatedAt: DateTime.now(),
        updatedBy: uid,
        status: existing.status,
      );

      final billedTreatmentNames = saved.items
          .where((item) => item.itemType.toLowerCase() == 'treatment')
          .map((item) => item.description.trim())
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();
      final appointmentData = appointmentSnapshot.data()!;
      final treatmentSummary = billedTreatmentNames.isNotEmpty
          ? billedTreatmentNames.join(' • ')
          : appointmentData['treatmentName']?.toString() ?? '';

      transaction.update(invoiceRef, saved.toMap());
      transaction.update(appointmentRef, {
        'treatmentName': treatmentSummary,
        'price': saved.grossTotal,
        'invoiceId': existing.id,
        'invoiceNumber': existing.invoiceNumber,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
    });
  }

  // ------------------------------------------------------------
  // GET INVOICE
  // ------------------------------------------------------------

  Future<InvoiceModel?> getInvoice({
    required String clinicId,
    required String invoiceId,
  }) async {
    final snapshot = await _invoices(clinicId).doc(invoiceId).get();

    if (!snapshot.exists) return null;

    final data = snapshot.data()!;

    await _requireMember(
      clinicId: clinicId,
      branchId: data['branchId']?.toString() ?? '',
    );

    return InvoiceModel.fromMap(snapshot.id, data);
  }

  // ------------------------------------------------------------
  // WATCH INVOICES
  // ------------------------------------------------------------

  Stream<List<InvoiceModel>> watchInvoices({
    required String clinicId,
    String? branchId,
    InvoiceType? type,
    InvoiceStatus? status,
  }) async* {
    final uid = _uid;

    final memberSnapshot = await _member(clinicId, uid).get();

    if (!memberSnapshot.exists ||
        memberSnapshot.data()?['isActive'] != true) {
      throw Exception('Active clinic membership required.');
    }

    final memberData = memberSnapshot.data()!;
    final role = memberData['role']?.toString() ?? '';

    Query<Map<String, dynamic>> query = _invoices(clinicId);

    if (branchId != null) {
      if (role != 'owner' && role != 'admin') {
        final branchIds = List<String>.from(
          memberData['branchIds'] ?? [],
        );

        if (!branchIds.contains(branchId)) {
          throw Exception('You cannot access this branch.');
        }
      }

      query = query.where('branchId', isEqualTo: branchId);
    } else if (role != 'owner' && role != 'admin') {
      final branchIds = List<String>.from(
        memberData['branchIds'] ?? [],
      );

      if (branchIds.isEmpty) {
        throw Exception('No branches assigned to your account.');
      }

      query = query.where('branchId', whereIn: branchIds.take(30).toList());
    }

    if (type != null) {
      query = query.where('type', isEqualTo: type.name);
    }

    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }

    query = query.orderBy('invoiceDate', descending: true);

    yield* query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => InvoiceModel.fromMap(doc.id, doc.data()))
          .toList();
    });
  }

  // ------------------------------------------------------------
  // RECORD PAYMENT
  // ------------------------------------------------------------

  Future<void> recordPayment({
    required String clinicId,
    required String invoiceId,
    required double amount,
    required PaymentMethod method,
    String? transactionReference,
    String? notes,
    DateTime? paymentDate,
  }) async {
    if (amount <= 0) {
      throw Exception('Payment amount must be greater than zero.');
    }

    final uid = _uid;
    final invoiceRef = _invoices(clinicId).doc(invoiceId);

    final paymentId = _invoices(clinicId).doc().id;

    await _firestore.runTransaction((transaction) async {
      final invoiceSnapshot = await transaction.get(invoiceRef);

      if (!invoiceSnapshot.exists) {
        throw Exception('Invoice not found.');
      }

      final data = invoiceSnapshot.data()!;

      final branchId = data['branchId']?.toString() ?? '';

      final memberSnapshot = await transaction.get(
        _member(clinicId, uid),
      );

      if (!memberSnapshot.exists ||
          memberSnapshot.data()?['isActive'] != true) {
        throw Exception('Active clinic membership required.');
      }

      final memberData = memberSnapshot.data()!;
      final role = memberData['role']?.toString() ?? '';

      if (![
        'owner',
        'admin',
        'receptionist',
        'staff',
      ].contains(role)) {
        throw Exception('You cannot record payments.');
      }

      final branchIds = List<String>.from(
        memberData['branchIds'] ?? [],
      );

      if (role != 'owner' &&
          role != 'admin' &&
          !branchIds.contains(branchId)) {
        throw Exception('You cannot access this invoice.');
      }

      final invoice = InvoiceModel.fromMap(
        invoiceSnapshot.id,
        data,
      );

      if (invoice.status == InvoiceStatus.cancelled ||
          invoice.status == InvoiceStatus.draft) {
        throw Exception('This invoice cannot receive payments.');
      }

      if (amount > invoice.balanceDue + 0.001) {
        throw Exception(
          'Payment exceeds the outstanding balance of '
          '₹${invoice.balanceDue.toStringAsFixed(2)}.',
        );
      }

      final payment = InvoicePayment(
        id: paymentId,
        amount: amount,
        method: method,
        status: PaymentStatus.completed,
        transactionReference: transactionReference,
        notes: notes,
        paymentDate: paymentDate ?? DateTime.now(),
        receivedBy: uid,
      );

      final updatedPayments = [
        ...invoice.payments,
        payment,
      ];

      final updatedInvoice = invoice.copyWith(
        payments: updatedPayments,
      );

      transaction.update(invoiceRef, {
        'payments': updatedPayments
            .map((payment) => payment.toMap())
            .toList(),
        'status': updatedInvoice.calculatedStatus.name,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
    });
  }

  // ------------------------------------------------------------
  // CANCEL INVOICE
  // ------------------------------------------------------------

  Future<void> cancelInvoice({
    required String clinicId,
    required String invoiceId,
    String? reason,
  }) async {
    final uid = _uid;
    final invoiceRef = _invoices(clinicId).doc(invoiceId);

    await _firestore.runTransaction((transaction) async {
      final invoiceSnapshot = await transaction.get(invoiceRef);

      if (!invoiceSnapshot.exists) {
        throw Exception('Invoice not found.');
      }

      final data = invoiceSnapshot.data()!;

      final memberSnapshot = await transaction.get(
        _member(clinicId, uid),
      );

      if (!memberSnapshot.exists ||
          memberSnapshot.data()?['isActive'] != true) {
        throw Exception('Active clinic membership required.');
      }

      final memberData = memberSnapshot.data()!;
      final role = memberData['role']?.toString() ?? '';

      if (!['owner', 'admin'].contains(role)) {
        throw Exception('Only owners and admins can cancel invoices.');
      }

      final invoice = InvoiceModel.fromMap(
        invoiceSnapshot.id,
        data,
      );

      if (invoice.status == InvoiceStatus.cancelled) {
        throw Exception('Invoice is already cancelled.');
      }

      if (invoice.hasPayments) {
        throw Exception(
          'This invoice has payments. Refund or reconcile them before cancellation.',
        );
      }

      transaction.update(invoiceRef, {
        'status': InvoiceStatus.cancelled.name,
        'cancellationReason': reason,
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancelledBy': uid,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid,
      });
    });
  }
}
