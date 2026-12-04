
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// ============================================================
// APP CONFIGURATION
// ============================================================

import 'routes.dart';
import '../core/theme/app_theme.dart';

// ============================================================
// MODELS
// ============================================================

import '../core/models/patient_model.dart';
import '../core/models/appointment_model.dart';
import '../core/models/invoice_model.dart';

// ============================================================
// PROVIDERS
// ============================================================

import '../providers/auth_provider.dart';
import '../providers/user_provider.dart';
import '../providers/clinic_provider.dart';
import '../providers/treatment_provider.dart';
import '../providers/doctor_provider.dart';
import '../providers/appointment_provider.dart';
import '../providers/patient_provider.dart';
import '../providers/billing_provider.dart';

// ============================================================
// AUTHENTICATION SCREENS
// ============================================================

import '../screens/auth/login_screen.dart';
import '../screens/auth/auth_gate_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/forgot_password_screen.dart';

// ============================================================
// ONBOARDING SCREENS
// ============================================================

import '../screens/auth/profile_setup_screen.dart';
import '../screens/auth/clinic_setup_screen.dart';
import '../screens/auth/create_clinic_screen.dart';
import '../screens/auth/join_clinic_screen.dart';
import '../screens/auth/verify_clinic_invitation_screen.dart';
// import '../screens/auth/branch_setup_screen.dart';

// ============================================================
// DASHBOARD
// ============================================================

import '../screens/dashboard/dashboard_screen.dart';

// ============================================================
// STAFF
// ============================================================

import '../screens/users/users_screen.dart';

// ============================================================
// DOCTORS
// ============================================================

import '../screens/doctors/doctors_screen.dart';

// ============================================================
// TREATMENTS
// ============================================================

import '../screens/treatments/treatments_screen.dart';

// ============================================================
// APPOINTMENTS
// ============================================================

import '../screens/appointments/appointments_screen.dart';
import '../screens/appointments/add_appointment_screen.dart';
import '../screens/appointments/appointment_details_screen.dart';

// ============================================================
// PATIENTS
// ============================================================

import '../screens/patients/patients_screen.dart';
import '../screens/patients/add_patient_screen.dart';
import '../screens/patients/patient_details_screen.dart';

// ============================================================
// BILLING
// ============================================================

import '../screens/billing/billing_screen.dart';
import '../screens/billing/create_invoice_screen.dart';
import '../screens/billing/invoice_details_screen.dart';

// ============================================================
// CLINICOS APPLICATION
// ============================================================

class ClinicOSApp extends StatelessWidget {
  const ClinicOSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ------------------------------------------------------
        // CLINIC
        // ------------------------------------------------------

        ChangeNotifierProvider(
          create: (_) => ClinicProvider(),
        ),

        // ------------------------------------------------------
        // USER
        // ------------------------------------------------------

        ChangeNotifierProvider(
          create: (_) => UserProvider(),
        ),

        // ------------------------------------------------------
        // AUTHENTICATION
        // ------------------------------------------------------

        ChangeNotifierProvider(
          create: (context) => AuthProvider(
            userProvider: context.read<UserProvider>(),
            clinicProvider: context.read<ClinicProvider>(),
          ),
        ),

        // ------------------------------------------------------
        // TREATMENTS
        // ------------------------------------------------------

        ChangeNotifierProvider(
          create: (_) => TreatmentProvider(),
        ),

        // ------------------------------------------------------
        // DOCTORS
        // ------------------------------------------------------

        ChangeNotifierProvider(
          create: (_) => DoctorProvider(),
        ),

        // ------------------------------------------------------
        // APPOINTMENTS
        // ------------------------------------------------------

        ChangeNotifierProvider(
          create: (_) => AppointmentProvider(),
        ),

        // ------------------------------------------------------
        // PATIENTS
        // ------------------------------------------------------

        ChangeNotifierProvider(
          create: (_) => PatientProvider(),
        ),

        // ------------------------------------------------------
        // BILLING
        // ------------------------------------------------------

        ChangeNotifierProvider(
          create: (_) => BillingProvider(),
        ),
      ],

      child: MaterialApp(
        title: 'ClinicOS',
        debugShowCheckedModeBanner: false,

        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,

        initialRoute: AppRoutes.splash,

        onGenerateRoute: _generateRoute,
      ),
    );
  }

  // ============================================================
  // ROUTE GENERATOR
  // ============================================================

  Route<dynamic> _generateRoute(RouteSettings settings) {
    final arguments = settings.arguments;

    switch (settings.name) {

      // ========================================================
      // AUTHENTICATION
      // ========================================================

      case AppRoutes.login:
        return _page(
          const LoginScreen(),
          settings,
        );

      case AppRoutes.register:
        return _page(
          const RegisterScreen(),
          settings,
        );

      case AppRoutes.forgotPassword:
        return _page(
          const ForgotPasswordScreen(),
          settings,
        );

      // ========================================================
      // PROFILE SETUP
      // ========================================================

      case AppRoutes.profileSetup:
        final initialName = arguments is Map
            ? arguments['initialName']?.toString()
            : null;

        return _page(
          ProfileSetupScreen(
            initialName: initialName,
          ),
          settings,
        );

      // ========================================================
      // CLINIC ONBOARDING
      // ========================================================

      case AppRoutes.clinicSetup:
        return _page(
          const ClinicSetupScreen(),
          settings,
        );

      case AppRoutes.createClinic:
        return _page(
          const CreateClinicScreen(),
          settings,
        );

      case AppRoutes.joinClinic:
        return _page(
          const JoinClinicScreen(),
          settings,
        );

      case AppRoutes.verifyClinicInvitation:
        final invitationCode =
            arguments is String ? arguments : '';

        return _page(
          VerifyClinicInvitationScreen(
            invitationCode: invitationCode,
          ),
          settings,
        );

      // case AppRoutes.branchSetup:
      //   return _page(
      //     const BranchSetupScreen(),
      //     settings,
      //   );

      // ========================================================
      // DASHBOARD
      // ========================================================

      case AppRoutes.dashboard:
        return _page(
          const DashboardScreen(),
          settings,
        );

      // ========================================================
      // STAFF
      // ========================================================

      case AppRoutes.staff:
        return _page(
          const UsersScreen(),
          settings,
        );

      // ========================================================
      // DOCTORS
      // ========================================================

      case AppRoutes.doctors:
        return _page(
          const DoctorsScreen(),
          settings,
        );

      // ========================================================
      // TREATMENTS
      // ========================================================

      case AppRoutes.treatments:
        return _page(
          const TreatmentsScreen(),
          settings,
        );

      // ========================================================
      // APPOINTMENTS
      // ========================================================

      case AppRoutes.appointments:
        return _page(
          const AppointmentsScreen(),
          settings,
        );

      case AppRoutes.addAppointment:
        return _page(
          const AddAppointmentScreen(),
          settings,
        );

      // Appointment details.
      // Pass AppointmentModel as route argument.

      case AppRoutes.appointmentDetails:
        if (arguments is AppointmentModel) {
          return _page(
            AppointmentDetailsScreen(
              appointment: arguments,
            ),
            settings,
          );
        }

        return _unknownRoute(settings);

      // ========================================================
      // PATIENTS
      // ========================================================

      case AppRoutes.patients:
        return _page(
          const PatientsScreen(),
          settings,
        );

      case AppRoutes.addPatient:
        return _page(
          const AddPatientScreen(),
          settings,
        );

      case AppRoutes.editPatient:
        if (arguments is PatientModel) {
          return _page(
            AddPatientScreen(
              patient: arguments,
            ),
            settings,
          );
        }

        return _unknownRoute(settings);

      case AppRoutes.patientDetails:
        if (arguments is PatientModel) {
          return _page(
            PatientDetailsScreen(
              patient: arguments,
            ),
            settings,
          );
        }

        return _unknownRoute(settings);

      // ========================================================
      // BILLING DASHBOARD
      // ========================================================

      case AppRoutes.billing:
        return _page(
          const BillingScreen(),
          settings,
        );

      // ========================================================
      // CREATE INVOICE
      // ========================================================

      // Supports:
      //
      // 1. Individual invoice:
      //    arguments: InvoiceType.individual
      //
      // 2. Sales invoice:
      //    arguments: InvoiceType.sales
      //
      // 3. Appointment invoice:
      //    arguments: {
      //      'type': InvoiceType.appointment,
      //      'appointment': appointment,
      //    }

      case AppRoutes.createInvoice:
        InvoiceType invoiceType = InvoiceType.individual;
        AppointmentModel? initialAppointment;

        if (arguments is InvoiceType) {
          // Existing navigation remains supported.
          invoiceType = arguments;
        } else if (arguments is Map) {
          final type = arguments['type'];
          final appointment = arguments['appointment'];

          if (type is InvoiceType) {
            invoiceType = type;
          }

          if (appointment is AppointmentModel) {
            initialAppointment = appointment;
            invoiceType = InvoiceType.appointment;
          }
        }

        return _page(
          CreateInvoiceScreen(
            initialType: invoiceType,
            initialAppointment: initialAppointment,
          ),
          settings,
        );

      // ========================================================
      // INVOICE DETAILS
      // ========================================================

      // Pass invoice ID as String.

      case AppRoutes.invoices:
        if (arguments is String && arguments.isNotEmpty) {
          return _page(
            InvoiceDetailsScreen(
              invoiceId: arguments,
            ),
            settings,
          );
        }

        return _unknownRoute(settings);

      // ========================================================
      // SPLASH
      // ========================================================

      case AppRoutes.splash:
        return _page(
          const AuthGateScreen(),
          settings,
        );

      // ========================================================
      // UNKNOWN ROUTE
      // ========================================================

      default:
        return _unknownRoute(settings);
    }
  }

  // ============================================================
  // PAGE TRANSITION
  // ============================================================

  MaterialPageRoute<dynamic> _page(
    Widget screen,
    RouteSettings settings,
  ) {
    return MaterialPageRoute<dynamic>(
      builder: (_) => screen,
      settings: settings,
    );
  }

  // ============================================================
  // UNKNOWN ROUTE
  // ============================================================

  MaterialPageRoute<dynamic> _unknownRoute(
    RouteSettings settings,
  ) {
    return MaterialPageRoute<dynamic>(
      builder: (_) => UnknownRouteScreen(
        routeName: settings.name,
      ),
      settings: settings,
    );
  }
}

// ============================================================
// UNKNOWN ROUTE SCREEN
// ============================================================

class UnknownRouteScreen extends StatelessWidget {
  final String? routeName;

  const UnknownRouteScreen({
    super.key,
    this.routeName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.route_outlined,
                size: 64,
                color: Colors.grey,
              ),

              const SizedBox(height: 20),

              const Text(
                'Page Not Found',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                routeName ?? 'Unknown route',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.grey,
                ),
              ),

              const SizedBox(height: 24),

              FilledButton(
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.dashboard,
                    (route) => false,
                  );
                },
                child: const Text('Go to Dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
