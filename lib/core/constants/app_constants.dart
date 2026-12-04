
/// ============================================================
/// CLINICOS — APPLICATION CONSTANTS
/// Shared configuration used throughout the application.
/// ============================================================

class AppConstants {
  AppConstants._();

  // Application information
  static const String appName = 'ClinicOS';

  static const String appTagline =
      'Your clinic. One intelligent platform.';

  static const String appVersion = '1.0.0';

  static const String supportEmail = 'support@clinicos.app';

  // Subscription configuration
  static const int monthlySubscriptionPrice = 199;

  static const String currencyCode = 'INR';

  static const String currencySymbol = '₹';

  static const String subscriptionInterval = 'Monthly';

  // Clinic configuration
  static const int defaultAppointmentDuration = 15;

  static const int defaultFollowUpDays = 7;

  static const int defaultPageSize = 20;

  // Pagination
  static const int initialPage = 0;

  static const int maxPageSize = 100;

  // Date formats
  static const String dateFormat = 'dd MMM yyyy';

  static const String timeFormat = 'hh:mm a';

  static const String dateTimeFormat = 'dd MMM yyyy, hh:mm a';

  static const String apiDateFormat = 'yyyy-MM-dd';

  // UI configuration
  static const double mobileBreakpoint = 600;

  static const double tabletBreakpoint = 1024;

  static const double sidebarWidth = 260;

  static const double collapsedSidebarWidth = 76;

  static const double defaultPagePadding = 24;

  static const double defaultCardRadius = 18;

  // Animation durations
  static const Duration fastAnimation =
      Duration(milliseconds: 150);

  static const Duration normalAnimation =
      Duration(milliseconds: 250);

  static const Duration slowAnimation =
      Duration(milliseconds: 400);
}
