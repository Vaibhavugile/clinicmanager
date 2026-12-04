
import 'package:intl/intl.dart';

/// ============================================================
/// CLINICOS — APP HELPERS
/// Reusable formatting and validation utilities.
/// ============================================================

class AppHelpers {
  AppHelpers._();

  // ----------------------------------------------------------
  // CURRENCY FORMATTING
  // ----------------------------------------------------------

  /// Formats an amount using Indian currency conventions.
  ///
  /// Example: 125000.50 -> ₹1,25,000.50
  static String formatCurrency(
    num amount, {
    bool showDecimal = false,
  }) {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: showDecimal ? 2 : 0,
    );

    return formatter.format(amount);
  }

  // ----------------------------------------------------------
  // DATE FORMATTING
  // ----------------------------------------------------------

  /// Example: 2026-11-20 -> 20 Nov 2026
  static String formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy').format(date);
  }

  /// Example: 2026-11-20 14:30 -> 02:30 PM
  static String formatTime(DateTime date) {
    return DateFormat('hh:mm a').format(date);
  }

  /// Example: 20 Nov 2026, 02:30 PM
  static String formatDateTime(DateTime date) {
    return DateFormat('dd MMM yyyy, hh:mm a').format(date);
  }

  /// Example: Friday, 20 November 2026
  static String formatFullDate(DateTime date) {
    return DateFormat('EEEE, dd MMMM yyyy').format(date);
  }

  // ----------------------------------------------------------
  // RELATIVE DATE
  // ----------------------------------------------------------

  static String getRelativeDate(DateTime date) {
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);

    final difference = target.difference(today).inDays;

    if (difference == 0) {
      return 'Today';
    }

    if (difference == 1) {
      return 'Tomorrow';
    }

    if (difference == -1) {
      return 'Yesterday';
    }

    if (difference > 1 && difference <= 7) {
      return DateFormat('EEEE').format(date);
    }

    return formatDate(date);
  }

  // ----------------------------------------------------------
  // EMAIL VALIDATION
  // ----------------------------------------------------------

  static bool isValidEmail(String email) {
    final normalizedEmail = email.trim();

    final pattern = RegExp(
      r'^[A-Za-z0-9.!#$%&*+/=?^_`{|}~-]+@'
      r'[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?'
      r'(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?)+$',
    );

    return pattern.hasMatch(normalizedEmail);
  }

  // ----------------------------------------------------------
  // INDIAN PHONE VALIDATION
  // ----------------------------------------------------------

  /// Accepts a 10-digit Indian mobile number,
  /// optionally prefixed with +91 or 91.
  static bool isValidIndianPhone(String phone) {
    final normalizedPhone = phone.replaceAll(
      RegExp(r'[\s-]'),
      '',
    );

    final pattern = RegExp(
      r'^(?:\+91|91)?[6-9]\d{9}$',
    );

    return pattern.hasMatch(normalizedPhone);
  }

  // ----------------------------------------------------------
  // STRING HELPERS
  // ----------------------------------------------------------

  static String capitalizeFirst(String value) {
    final text = value.trim();

    if (text.isEmpty) {
      return text;
    }

    return '${text[0].toUpperCase()}${text.substring(1)}';
  }

  static String getInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return '';
    }

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'
        .toUpperCase();
  }

  // ----------------------------------------------------------
  // APPOINTMENT STATUS
  // ----------------------------------------------------------

  static String getAppointmentStatusLabel(String status) {
    switch (status.toLowerCase().trim()) {
      case 'scheduled':
        return 'Scheduled';

      case 'confirmed':
        return 'Confirmed';

      case 'checked_in':
        return 'Checked In';

      case 'in_progress':
        return 'In Progress';

      case 'completed':
        return 'Completed';

      case 'cancelled':
        return 'Cancelled';

      case 'no_show':
        return 'No Show';

      default:
        return 'Unknown';
    }
  }
}
