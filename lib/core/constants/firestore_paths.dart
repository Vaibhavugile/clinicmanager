
class FirestorePaths {
  FirestorePaths._();

  // Global collections
  static const String users = 'users';
  static const String clinics = 'clinics';
  static const String invitations = 'invitations';
  static const String subscriptions = 'subscriptions';
  static const String platformSettings = 'platformSettings';

  // Clinic-level collections
  static const String branches = 'branches';
  static const String members = 'members';
  static const String patients = 'patients';
  static const String appointments = 'appointments';
  static const String consultations = 'consultations';
  static const String prescriptions = 'prescriptions';
  static const String invoices = 'invoices';
  static const String payments = 'payments';
  static const String expenses = 'expenses';
  static const String inventory = 'inventory';
  static const String staff = 'staff';
  static const String services = 'services';
  static const String notifications = 'notifications';
  static const String auditLogs = 'auditLogs';
  static const String counters = 'counters';

  // Patient subcollections
  static const String medicalRecords = 'medicalRecords';
  static const String patientDocuments = 'documents';
  static const String patientVitals = 'vitals';

  // Consultation subcollections
  static const String consultationNotes = 'notes';
  static const String consultationAttachments = 'attachments';

  // Appointment subcollections
  static const String appointmentReminders = 'reminders';

  // Clinic-scoped path builders
  static String clinic(String clinicId) =>
      '$clinics/$clinicId';

  static String clinicBranches(String clinicId) =>
      '$clinics/$clinicId/$branches';

  static String clinicMembers(String clinicId) =>
      '$clinics/$clinicId/$members';

  static String clinicPatients(String clinicId) =>
      '$clinics/$clinicId/$patients';

  static String clinicAppointments(String clinicId) =>
      '$clinics/$clinicId/$appointments';

  static String clinicConsultations(String clinicId) =>
      '$clinics/$clinicId/$consultations';

  static String clinicPrescriptions(String clinicId) =>
      '$clinics/$clinicId/$prescriptions';

  static String clinicInvoices(String clinicId) =>
      '$clinics/$clinicId/$invoices';

  static String clinicPayments(String clinicId) =>
      '$clinics/$clinicId/$payments';

  static String clinicExpenses(String clinicId) =>
      '$clinics/$clinicId/$expenses';

  static String clinicInventory(String clinicId) =>
      '$clinics/$clinicId/$inventory';

  static String clinicStaff(String clinicId) =>
      '$clinics/$clinicId/$staff';

  static String clinicServices(String clinicId) =>
      '$clinics/$clinicId/$services';

  static String clinicNotifications(String clinicId) =>
      '$clinics/$clinicId/$notifications';

  static String clinicAuditLogs(String clinicId) =>
      '$clinics/$clinicId/$auditLogs';

  static String clinicCounters(String clinicId) =>
      '$clinics/$clinicId/$counters';

  // Patient document paths
  static String patientMedicalRecords(
    String clinicId,
    String patientId,
  ) =>
      '${clinicPatients(clinicId)}/$patientId/$medicalRecords';

  static String patientDocuments(
    String clinicId,
    String patientId,
  ) =>
      '${clinicPatients(clinicId)}/$patientId/$patientDocuments';

  static String patientVitals(
    String clinicId,
    String patientId,
  ) =>
      '${clinicPatients(clinicId)}/$patientId/$patientVitals';
}
