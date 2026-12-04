
/// ============================================================
/// CLINICOS — APPLICATION ROUTES
/// Central registry for application navigation.
/// ============================================================

class AppRoutes {
  AppRoutes._();

  // ============================================================
  // AUTHENTICATION
  // ============================================================

  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';

  // ============================================================
  // USER ONBOARDING
  // ============================================================

  static const String profileSetup = '/profile-setup';

  // ============================================================
  // CLINIC ONBOARDING
  // ============================================================

  static const String clinicSetup = '/clinic-setup';
  static const String createClinic = '/create-clinic';
  static const String joinClinic = '/join-clinic';

  static const String verifyClinicInvitation =
      '/verify-clinic-invitation';

  static const String branchSetup = '/branch-setup';

  // ============================================================
  // MAIN APPLICATION
  // ============================================================

  static const String dashboard = '/dashboard';

  // ============================================================
  // PATIENT MANAGEMENT
  // ============================================================

  static const String patients = '/patients';
  static const String patientDetails = '/patients/details';
  static const String addPatient = '/patients/add';
  static const String editPatient = '/patients/edit';

  // ============================================================
  // DOCTORS
  // ============================================================

  static const String doctors = '/doctors';
  static const String doctorDetails = '/doctors/details';
  static const String addDoctor = '/doctors/add';
  static const String editDoctor = '/doctors/edit';

  // ============================================================
  // TREATMENTS & PRICING
  // ============================================================

  static const String treatments = '/treatments';
  static const String addTreatment = '/treatments/add';
  static const String editTreatment = '/treatments/edit';

  static const String doctorTreatmentPricing =
      '/treatments/doctor-pricing';

  // ============================================================
  // APPOINTMENTS
  // ============================================================

  static const String appointments = '/appointments';
  static const String addAppointment = '/appointments/add';

  // Appointment details — pass AppointmentModel as argument.
  static const String appointmentDetails =
      '/appointments/details';

  // ============================================================
  // CLINICAL MANAGEMENT
  // ============================================================

  static const String consultations = '/consultations';

  static const String consultationDetails =
      '/consultations/details';

  static const String prescriptions = '/prescriptions';

  // ============================================================
  // BILLING & INVOICES
  // ============================================================

  static const String billing = '/billing';

  // Invoice details — pass invoice ID as route argument.
  static const String invoices = '/billing/invoices';

  // Create invoice — pass InvoiceType as route argument.
  static const String createInvoice = '/billing/invoices/create';

  // Payments are collected inside invoice details.
  // No separate Payments navigation screen.

  // ============================================================
  // INVENTORY
  // ============================================================

  static const String inventory = '/inventory';
  static const String products = '/inventory/products';
  static const String suppliers = '/inventory/suppliers';

  // ============================================================
  // CLINIC OPERATIONS
  // ============================================================

  static const String staff = '/staff';
  static const String expenses = '/expenses';
  static const String reports = '/reports';
  static const String notifications = '/notifications';

  // ============================================================
  // SETTINGS
  // ============================================================

  static const String settings = '/settings';
  static const String clinicSettings = '/settings/clinic';
  static const String profile = '/settings/profile';
}
