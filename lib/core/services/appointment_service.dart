
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/appointment_model.dart';
import '../models/doctor_profile_model.dart';
import '../models/treatment_model.dart';

class AppointmentService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  AppointmentService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> _appointments(
    String clinicId,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('appointments');
  }

  CollectionReference<Map<String, dynamic>> _patients(
    String clinicId,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('patients');
  }

  CollectionReference<Map<String, dynamic>> _locks(
    String clinicId,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('appointmentLocks');
  }

  DocumentReference<Map<String, dynamic>> _member(
    String clinicId,
    String uid,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('members')
        .doc(uid);
  }

  DocumentReference<Map<String, dynamic>> _doctorProfile(
    String clinicId,
    String uid,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('doctors')
        .doc(uid);
  }

  DocumentReference<Map<String, dynamic>> _treatment(
    String clinicId,
    String id,
  ) {
    return _firestore
        .collection('clinics')
        .doc(clinicId)
        .collection('treatments')
        .doc(id);
  }

  // ------------------------------------------------------------
  // AUTHORIZATION
  // ------------------------------------------------------------

  Future<void> _requireClinicMember(String clinicId) async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw Exception('Please sign in to continue.');
    }

    final clinicSnapshot = await _firestore
        .collection('clinics')
        .doc(clinicId)
        .get();

    if (!clinicSnapshot.exists) {
      throw Exception('Clinic not found.');
    }

    final clinicData = clinicSnapshot.data()!;

    if (clinicData['isActive'] == false ||
        clinicData['isDeleted'] == true) {
      throw Exception('This clinic is not active.');
    }

    final membership = await _member(clinicId, uid).get();

    if (!membership.exists) {
      throw Exception('You do not have access to this clinic.');
    }

    final data = membership.data()!;

    if (data['isActive'] != true) {
      throw Exception('Your clinic membership is inactive.');
    }

    final role = (data['role'] ?? '').toString().toLowerCase();

    const permittedRoles = {
      'owner',
      'admin',
      'receptionist',
      'doctor',
      'staff',
      'nurse',
    };

    if (!permittedRoles.contains(role)) {
      throw Exception('You do not have permission to manage appointments.');
    }
  }

  // ------------------------------------------------------------
  // PATIENT SEARCH
  // ------------------------------------------------------------

  Future<List<PatientSearchResult>> searchPatients({
    required String clinicId,
    required String query,
    int limit = 20,
  }) async {
    await _requireClinicMember(clinicId);

    final search = query.trim();

    if (search.isEmpty) return [];

    final results = <String, PatientSearchResult>{};

    final nameQuery = await _patients(clinicId)
        .orderBy('name')
        .startAt([search])
        .endAt(['$search\uf8ff'])
        .limit(limit)
        .get();

    for (final doc in nameQuery.docs) {
      results[doc.id] = PatientSearchResult.fromMap(
        doc.id,
        doc.data(),
      );
    }

    // Phone lookup supports both exact and prefix searches. This lets
    // reception staff find a patient while typing their phone number.
    final phoneQueries = <Future<QuerySnapshot<Map<String, dynamic>>>>[
      _patients(clinicId)
          .where('phone', isEqualTo: search)
          .limit(limit)
          .get(),
    ];

    // Firestore prefix search works when the stored phone begins with
    // the digits entered by the user (including country-code prefixes).
    if (RegExp(r'^[+0-9()\-\s]+$').hasMatch(search)) {
      phoneQueries.add(
        _patients(clinicId)
            .orderBy('phone')
            .startAt([search])
            .endAt(['$search\uf8ff'])
            .limit(limit)
            .get(),
      );
    }

    final phoneSnapshots = await Future.wait(phoneQueries);
    for (final snapshot in phoneSnapshots) {
      for (final doc in snapshot.docs) {
        results[doc.id] = PatientSearchResult.fromMap(
          doc.id,
          doc.data(),
        );
      }
    }

    return results.values.take(limit).toList();
  }

  // ------------------------------------------------------------
  // CREATE PATIENT INLINE
  // ------------------------------------------------------------

  Future<PatientSearchResult> createPatient({
    required String clinicId,
    required String name,
    required String phone,
    String email = '',
  }) async {
    await _requireClinicMember(clinicId);

    final cleanName = name.trim();
    final cleanPhone = phone.trim();
    final cleanEmail = email.trim();

    if (cleanName.isEmpty) {
      throw Exception('Patient name is required.');
    }

    if (cleanPhone.isEmpty) {
      throw Exception('Patient phone number is required.');
    }

    final duplicate = await _patients(clinicId)
        .where('phone', isEqualTo: cleanPhone)
        .limit(1)
        .get();

    if (duplicate.docs.isNotEmpty) {
      throw Exception(
        'A patient with this phone number already exists. Search and select that patient.',
      );
    }

    final uid = _auth.currentUser!.uid;

    final reference = _patients(clinicId).doc();

    final data = <String, dynamic>{
      'name': cleanName,
      'phone': cleanPhone,
      'email': cleanEmail,
      'clinicId': clinicId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'createdBy': uid,
      'isActive': true,
    };

    await reference.set(data);

    return PatientSearchResult.fromMap(
      reference.id,
      {
        ...data,
        'createdAt': DateTime.now(),
      },
    );
  }

  // ------------------------------------------------------------
  // DOCTOR AVAILABILITY
  // ------------------------------------------------------------

  Future<List<AppointmentSlot>> getAvailableSlots({
    required String clinicId,
    required String doctorId,
    required String branchId,
    required String treatmentId,
    required DateTime date,
    int slotIntervalMinutes = 15,
  }) async {
    await _requireClinicMember(clinicId);

    if (slotIntervalMinutes < 5 ||
        slotIntervalMinutes % 5 != 0) {
      throw Exception('Slot interval must be a multiple of 5 minutes.');
    }

    final doctorMember = await _member(clinicId, doctorId).get();

    if (!doctorMember.exists ||
        doctorMember.data()?['isActive'] != true) {
      throw Exception('Selected doctor is not an active clinic member.');
    }

    final doctorRole =
        (doctorMember.data()?['role'] ?? '').toString().toLowerCase();

    if (doctorRole != 'doctor' && doctorRole != 'owner') {
      throw Exception('Selected member is not registered as a doctor.');
    }

    final doctorSnapshot =
        await _doctorProfile(clinicId, doctorId).get();

    if (!doctorSnapshot.exists) {
      throw Exception('Doctor professional profile is not configured.');
    }

    final doctor = DoctorProfileModel.fromMap(
      doctorSnapshot.data()!,
    );

    if (!doctor.isActive) {
      throw Exception('This doctor is currently inactive.');
    }

    if (doctor.branchIds.isNotEmpty &&
        !doctor.branchIds.contains(branchId)) {
      throw Exception('Doctor is not assigned to this branch.');
    }

    final treatmentSnapshot =
        await _treatment(clinicId, treatmentId).get();

    if (!treatmentSnapshot.exists) {
      throw Exception('Treatment not found.');
    }

    final treatment = TreatmentModel.fromMap(
      treatmentSnapshot.data()!,
      documentId: treatmentSnapshot.id,
    );

    if (!treatment.isActive) {
      throw Exception('This treatment is inactive.');
    }

    if (treatment.branchIds.isNotEmpty &&
        !treatment.branchIds.contains(branchId)) {
      throw Exception('Treatment is not available at this branch.');
    }

    if (doctor.treatmentIds.isNotEmpty &&
        !doctor.treatmentIds.contains(treatmentId)) {
      throw Exception('This doctor is not assigned to this treatment.');
    }

    final dayName = _weekdayName(date.weekday);
    final daySchedule = doctor.weeklySchedule[dayName];

    if (daySchedule == null || !daySchedule.isWorking) {
      return [];
    }

    final startMinutes = _minutes(daySchedule.startTime);
    final endMinutes = _minutes(daySchedule.endTime);

    final duration = treatment.durationMinutes;

    if (duration <= 0) {
      throw Exception('Treatment duration is not configured correctly.');
    }

    final dayStart = DateTime(date.year, date.month, date.day);
    final nextDay = dayStart.add(const Duration(days: 1));

    // This query retrieves appointments beginning on the selected day.
    // The final overlap check is performed locally.
    final existingSnapshot = await _appointments(clinicId)
        .where('doctorId', isEqualTo: doctorId)
        .where(
          'startAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart),
        )
        .where(
          'startAt',
          isLessThan: Timestamp.fromDate(nextDay),
        )
        .get();

    final busyAppointments = existingSnapshot.docs
        .map((doc) => AppointmentModel.fromMap(doc.id, doc.data()))
        .where(
          (appointment) =>
              appointment.status == AppointmentStatus.pending ||
              appointment.status == AppointmentStatus.confirmed,
        )
        .toList();

    final slots = <AppointmentSlot>[];

    final now = DateTime.now();

    for (
      var start = startMinutes;
      start + duration <= endMinutes;
      start += slotIntervalMinutes
    ) {
      final end = start + duration;

      // Break validation.
      final hasBreak = daySchedule.breakStartTime != null &&
          daySchedule.breakEndTime != null;

      if (hasBreak) {
        final breakStart = _minutes(daySchedule.breakStartTime!);
        final breakEnd = _minutes(daySchedule.breakEndTime!);

        if (_overlaps(start, end, breakStart, breakEnd)) {
          continue;
        }
      }

      final slotStart = dayStart.add(Duration(minutes: start));
      final slotEnd = dayStart.add(Duration(minutes: end));

      if (!slotStart.isAfter(now)) continue;

      // Existing appointment overlap validation.
      final overlapsAppointment = busyAppointments.any((appointment) {
        return slotStart.isBefore(appointment.endAt) &&
            slotEnd.isAfter(appointment.startAt);
      });

      if (overlapsAppointment) continue;

      // Check deterministic reservation documents too.
      final slotIds = _slotIds(
        doctorId,
        slotStart,
        slotEnd,
      );

      final lockRefs = slotIds
          .map((id) => _locks(clinicId).doc(id))
          .toList();

      final lockSnapshots = await Future.wait(
        lockRefs.map((ref) => ref.get()),
      );

      if (lockSnapshots.any((snapshot) => snapshot.exists)) {
        continue;
      }

      slots.add(
        AppointmentSlot(
          startAt: slotStart,
          endAt: slotEnd,
          durationMinutes: duration,
          price: treatment.priceForDoctor(doctorId),
        ),
      );
    }

    return slots;
  }

  // ------------------------------------------------------------
  // CREATE APPOINTMENT
  // ------------------------------------------------------------

  Future<String> createAppointment({
    required String clinicId,
    required String branchId,
    required String patientId,
    required String doctorId,
    required String treatmentId,
    required DateTime startAt,
    String reason = '',
    String notes = '',
    AppointmentStatus initialStatus = AppointmentStatus.confirmed,
  }) async {
    await _requireClinicMember(clinicId);

    final patientSnapshot =
        await _patients(clinicId).doc(patientId).get();

    if (!patientSnapshot.exists) {
      throw Exception('Selected patient no longer exists.');
    }

    final patient = patientSnapshot.data()!;

    if (patient['isActive'] == false) {
      throw Exception('Selected patient is inactive.');
    }

    final doctorMember = await _member(clinicId, doctorId).get();

    if (!doctorMember.exists ||
        doctorMember.data()?['isActive'] != true) {
      throw Exception('Selected doctor is unavailable.');
    }

    final doctorSnapshot =
        await _doctorProfile(clinicId, doctorId).get();

    if (!doctorSnapshot.exists) {
      throw Exception('Doctor profile not found.');
    }

    final doctor = DoctorProfileModel.fromMap(
      doctorSnapshot.data()!,
    );

    if (!doctor.isActive ||
        (doctor.branchIds.isNotEmpty &&
            !doctor.branchIds.contains(branchId))) {
      throw Exception('Doctor is not available at this branch.');
    }

    final treatmentSnapshot =
        await _treatment(clinicId, treatmentId).get();

    if (!treatmentSnapshot.exists) {
      throw Exception('Treatment not found.');
    }

    final treatment = TreatmentModel.fromMap(
      treatmentSnapshot.data()!,
      documentId: treatmentSnapshot.id,
    );

    if (!treatment.isActive) {
      throw Exception('Treatment is inactive.');
    }

    if (treatment.branchIds.isNotEmpty &&
        !treatment.branchIds.contains(branchId)) {
      throw Exception('Treatment is not available at this branch.');
    }

    if (doctor.treatmentIds.isNotEmpty &&
        !doctor.treatmentIds.contains(treatmentId)) {
      throw Exception('Doctor is not assigned to this treatment.');
    }

    final duration = treatment.durationMinutes;

    if (duration <= 0) {
      throw Exception('Treatment duration is invalid.');
    }

    if (startAt.minute % 5 != 0 || startAt.second != 0) {
      throw Exception('Appointment start time must be on a 5-minute boundary.');
    }

    final endAt = startAt.add(Duration(minutes: duration));

    // Validate working day and hours again at booking time.
    final daySchedule =
        doctor.weeklySchedule[_weekdayName(startAt.weekday)];

    if (daySchedule == null || !daySchedule.isWorking) {
      throw Exception('Doctor is not working on this day.');
    }

    final startMinutes = startAt.hour * 60 + startAt.minute;
    final endMinutes = endAt.hour * 60 + endAt.minute;

    if (startMinutes < _minutes(daySchedule.startTime) ||
        endMinutes > _minutes(daySchedule.endTime)) {
      throw Exception('Appointment is outside doctor working hours.');
    }

    if (daySchedule.breakStartTime != null &&
        daySchedule.breakEndTime != null) {
      if (_overlaps(
        startMinutes,
        endMinutes,
        _minutes(daySchedule.breakStartTime!),
        _minutes(daySchedule.breakEndTime!),
      )) {
        throw Exception('Appointment overlaps the doctor break.');
      }
    }

    final dayStart = DateTime(
      startAt.year,
      startAt.month,
      startAt.day,
    );

    final nextDay = dayStart.add(const Duration(days: 1));

    // Check existing appointments before acquiring reservation locks.
    final existingSnapshot = await _appointments(clinicId)
        .where('doctorId', isEqualTo: doctorId)
        .where(
          'startAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart),
        )
        .where(
          'startAt',
          isLessThan: Timestamp.fromDate(nextDay),
        )
        .get();

    for (final doc in existingSnapshot.docs) {
      final appointment = AppointmentModel.fromMap(
        doc.id,
        doc.data(),
      );

      final blocksTime =
          appointment.status == AppointmentStatus.pending ||
              appointment.status == AppointmentStatus.confirmed;

      if (!blocksTime) continue;

      if (startAt.isBefore(appointment.endAt) &&
          endAt.isAfter(appointment.startAt)) {
        throw Exception('This doctor already has an appointment at that time.');
      }
    }

    final lockIds = _slotIds(doctorId, startAt, endAt);

    final appointmentRef = _appointments(clinicId).doc();

    final lockRefs = lockIds
        .map((id) => _locks(clinicId).doc(id))
        .toList();

    final uid = _auth.currentUser!.uid;

    final appointment = AppointmentModel(
      id: appointmentRef.id,
      clinicId: clinicId,
      branchId: branchId,
      patientId: patientId,
      doctorId: doctorId,
      treatmentId: treatmentId,
      patientName: (patient['name'] ?? '').toString(),
      patientPhone: (patient['phone'] ?? '').toString(),
      doctorName: await _getDoctorName(clinicId, doctorId),
      treatmentName: treatment.name,
      startAt: startAt,
      endAt: endAt,
      durationMinutes: duration,
      price: treatment.priceForDoctor(doctorId),
      status: initialStatus,
      reason: reason.trim(),
      notes: notes.trim(),
      createdBy: uid,
    );

    // All reservation locks and the appointment are committed
    // atomically. Concurrent bookings sharing any 5-minute slot
    // cannot both acquire the same lock.
    await _firestore.runTransaction((transaction) async {
      final snapshots = await Future.wait(
        lockRefs.map((ref) => transaction.get(ref)),
      );

      if (snapshots.any((snapshot) => snapshot.exists)) {
        throw Exception(
          'This appointment time has just been booked. Please select another slot.',
        );
      }

      final now = FieldValue.serverTimestamp();

      transaction.set(appointmentRef, appointment.toMap());

      for (var i = 0; i < lockRefs.length; i++) {
        transaction.set(lockRefs[i], {
          'doctorId': doctorId,
          'appointmentId': appointmentRef.id,
          'startAt': Timestamp.fromDate(startAt),
          'createdAt': now,
        });
      }
    });

    return appointmentRef.id;
  }


  // ------------------------------------------------------------
  // RESCHEDULE APPOINTMENT
  // ------------------------------------------------------------

  /// Moves an existing appointment to a new time without creating a
  /// duplicate. The existing doctor, patient, branch and treatment remain
  /// unchanged. Reservation locks are moved atomically with the appointment.
  Future<void> rescheduleAppointment({
    required String clinicId,
    required String appointmentId,
    required DateTime newStartAt,
    String? postponedReason,
    AppointmentStatus newStatus = AppointmentStatus.confirmed,
  }) async {
    await _requireClinicMember(clinicId);

    if (newStartAt.minute % 5 != 0 || newStartAt.second != 0) {
      throw Exception(
        'Appointment start time must be on a 5-minute boundary.',
      );
    }

    final appointmentRef = _appointments(clinicId).doc(appointmentId);
    final appointmentSnapshot = await appointmentRef.get();

    if (!appointmentSnapshot.exists) {
      throw Exception('Appointment not found.');
    }

    final appointment = AppointmentModel.fromMap(
      appointmentSnapshot.id,
      appointmentSnapshot.data()!,
    );

    if (appointment.status == AppointmentStatus.completed ||
        appointment.status == AppointmentStatus.cancelled ||
        appointment.status == AppointmentStatus.noShow) {
      throw Exception(
        'Completed, cancelled or no-show appointments cannot be rescheduled.',
      );
    }

    final doctorSnapshot =
        await _doctorProfile(clinicId, appointment.doctorId).get();

    if (!doctorSnapshot.exists) {
      throw Exception('Doctor profile not found.');
    }

    final doctor = DoctorProfileModel.fromMap(doctorSnapshot.data()!);
    if (!doctor.isActive ||
        (doctor.branchIds.isNotEmpty &&
            !doctor.branchIds.contains(appointment.branchId))) {
      throw Exception('Doctor is not available at this branch.');
    }

    final duration = appointment.durationMinutes;
    if (duration <= 0) {
      throw Exception('Appointment duration is invalid.');
    }

    final newEndAt = newStartAt.add(Duration(minutes: duration));
    final daySchedule =
        doctor.weeklySchedule[_weekdayName(newStartAt.weekday)];

    if (daySchedule == null || !daySchedule.isWorking) {
      throw Exception('Doctor is not working on the selected day.');
    }

    final startMinutes = newStartAt.hour * 60 + newStartAt.minute;
    final endMinutes = newEndAt.hour * 60 + newEndAt.minute;

    if (startMinutes < _minutes(daySchedule.startTime) ||
        endMinutes > _minutes(daySchedule.endTime)) {
      throw Exception('Selected time is outside doctor working hours.');
    }

    if (daySchedule.breakStartTime != null &&
        daySchedule.breakEndTime != null &&
        _overlaps(
          startMinutes,
          endMinutes,
          _minutes(daySchedule.breakStartTime!),
          _minutes(daySchedule.breakEndTime!),
        )) {
      throw Exception('Selected time overlaps the doctor break.');
    }

    final oldLockIds = _slotIds(
      appointment.doctorId,
      appointment.startAt,
      appointment.endAt,
    );
    final newLockIds = _slotIds(
      appointment.doctorId,
      newStartAt,
      newEndAt,
    );

    final allLockIds = <String>{...oldLockIds, ...newLockIds};
    final lockRefs = {
      for (final id in allLockIds) id: _locks(clinicId).doc(id),
    };

    await _firestore.runTransaction((transaction) async {
      // Read every lock before performing any transaction writes.
      final lockSnapshots = <String, DocumentSnapshot<Map<String, dynamic>>>{};
      for (final entry in lockRefs.entries) {
        lockSnapshots[entry.key] = await transaction.get(entry.value);
      }

      final currentSnapshot = await transaction.get(appointmentRef);
      if (!currentSnapshot.exists) {
        throw Exception('Appointment no longer exists.');
      }

      for (final id in newLockIds) {
        final lock = lockSnapshots[id];
        if (lock != null &&
            lock.exists &&
            lock.data()?['appointmentId'] != appointmentId) {
          throw Exception(
            'This time has just been booked. Please select another slot.',
          );
        }
      }

      // Remove the old locks and create the new ones in the same commit.
      for (final id in oldLockIds) {
        transaction.delete(lockRefs[id]!);
      }

      for (final id in newLockIds) {
        transaction.set(lockRefs[id]!, {
          'doctorId': appointment.doctorId,
          'appointmentId': appointmentId,
          'startAt': Timestamp.fromDate(newStartAt),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      transaction.update(appointmentRef, {
        'startAt': Timestamp.fromDate(newStartAt),
        'endAt': Timestamp.fromDate(newEndAt),
        'status': newStatus.name,
        'postponedReason': (postponedReason ?? '').trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  // ------------------------------------------------------------
  // APPOINTMENT STREAM
  // ------------------------------------------------------------

  Stream<List<AppointmentModel>> watchAppointments({
    required String clinicId,
    String? branchId,
    DateTime? date,
  }) {
    Query<Map<String, dynamic>> query =
        _appointments(clinicId).orderBy('startAt');

    if (branchId != null && branchId.isNotEmpty) {
      query = query.where('branchId', isEqualTo: branchId);
    }

    if (date != null) {
      final start = DateTime(date.year, date.month, date.day);
      final end = start.add(const Duration(days: 1));

      query = query
          .where(
            'startAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start),
          )
          .where(
            'startAt',
            isLessThan: Timestamp.fromDate(end),
          );
    }

    return query.snapshots().map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => AppointmentModel.fromMap(
                  doc.id,
                  doc.data(),
                ),
              )
              .toList(),
        );
  }

  // ------------------------------------------------------------
  // UPDATE STATUS
  // ------------------------------------------------------------

  Future<void> updateAppointmentStatus({
    required String clinicId,
    required String appointmentId,
    required AppointmentStatus status,
    String postponedReason = '',
  }) async {
    await _requireClinicMember(clinicId);

    final appointmentRef =
        _appointments(clinicId).doc(appointmentId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(appointmentRef);

      if (!snapshot.exists) {
        throw Exception('Appointment not found.');
      }

      final appointment = AppointmentModel.fromMap(
        snapshot.id,
        snapshot.data()!,
      );

      transaction.update(appointmentRef, {
        'status': status.name,
        'postponedReason': postponedReason.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (status == AppointmentStatus.cancelled ||
          status == AppointmentStatus.completed ||
          status == AppointmentStatus.noShow ||
          status == AppointmentStatus.postponed) {
        final ids = _slotIds(
          appointment.doctorId,
          appointment.startAt,
          appointment.endAt,
        );

        for (final id in ids) {
          final ref = _locks(clinicId).doc(id);
          transaction.delete(ref);
        }
      }
    });
  }

  // ------------------------------------------------------------
  // HELPERS
  // ------------------------------------------------------------

  Future<String> _getDoctorName(
    String clinicId,
    String doctorId,
  ) async {
    final user = await _firestore
        .collection('users')
        .doc(doctorId)
        .get();

    final data = user.data() ?? {};

    return (data['displayName'] ??
            data['name'] ??
            'Doctor')
        .toString();
  }

  List<String> _slotIds(
    String doctorId,
    DateTime start,
    DateTime end,
  ) {
    final ids = <String>[];

    var cursor = DateTime(
      start.year,
      start.month,
      start.day,
      start.hour,
      start.minute,
    );

    final finish = DateTime(
      end.year,
      end.month,
      end.day,
      end.hour,
      end.minute,
    );

    while (cursor.isBefore(finish)) {
      final date =
          '${cursor.year.toString().padLeft(4, '0')}'
          '${cursor.month.toString().padLeft(2, '0')}'
          '${cursor.day.toString().padLeft(2, '0')}';

      final time =
          '${cursor.hour.toString().padLeft(2, '0')}'
          '${cursor.minute.toString().padLeft(2, '0')}';

      ids.add('${doctorId}_${date}_$time');

      cursor = cursor.add(const Duration(minutes: 5));
    }

    return ids;
  }

  int _minutes(String value) {
    final parts = value.split(':');

    if (parts.length != 2) return 0;

    return (int.tryParse(parts[0]) ?? 0) * 60 +
        (int.tryParse(parts[1]) ?? 0);
  }

  bool _overlaps(
    int firstStart,
    int firstEnd,
    int secondStart,
    int secondEnd,
  ) {
    return firstStart < secondEnd && firstEnd > secondStart;
  }

  String _weekdayName(int weekday) {
    const names = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return names[weekday - 1];
  }
}

// --------------------------------------------------------------
// SUPPORTING MODELS
// --------------------------------------------------------------

class PatientSearchResult {
  final String id;
  final String name;
  final String phone;
  final String email;

  const PatientSearchResult({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
  });

  factory PatientSearchResult.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return PatientSearchResult(
      id: id,
      name: (map['name'] ?? '').toString(),
      phone: (map['phone'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
    );
  }
}

class AppointmentSlot {
  final DateTime startAt;
  final DateTime endAt;
  final int durationMinutes;
  final double price;

  const AppointmentSlot({
    required this.startAt,
    required this.endAt,
    required this.durationMinutes,
    required this.price,
  });
}
