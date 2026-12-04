
/// ============================================================
/// CLINICOS — FORM VALIDATORS
/// Centralised validation for application forms.
/// ============================================================

class AppValidators {
  AppValidators._();

  // ----------------------------------------------------------
  // REQUIRED FIELD
  // ----------------------------------------------------------

  static String? required(
    String? value, {
    String fieldName = 'This field',
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // NAME VALIDATION
  // ----------------------------------------------------------

  static String? name(String? value) {
    final error = required(value, fieldName: 'Name');

    if (error != null) return error;

    final normalized = value!.trim();

    if (normalized.length < 2) {
      return 'Name must contain at least 2 characters.';
    }

    if (normalized.length > 80) {
      return 'Name cannot exceed 80 characters.';
    }

    if (!RegExp(r"^[\p{L}][\p{L}\s.'-]*$", unicode: true)
        .hasMatch(normalized)) {
      return 'Please enter a valid name.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // EMAIL VALIDATION
  // ----------------------------------------------------------

  static String? email(String? value) {
    final error = required(value, fieldName: 'Email');

    if (error != null) return error;

    final normalized = value!.trim();

    if (normalized.length > 254) {
      return 'Email address is too long.';
    }

    final pattern = RegExp(
      r'^[A-Za-z0-9.!#$%&*+/=?^_`{|}~-]+@'
      r'[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?'
      r'(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?)+$',
    );

    if (!pattern.hasMatch(normalized)) {
      return 'Please enter a valid email address.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // INDIAN MOBILE NUMBER
  // ----------------------------------------------------------

  static String? phone(String? value) {
    final error = required(value, fieldName: 'Mobile number');

    if (error != null) return error;

    final normalized = value!.replaceAll(
      RegExp(r'[\s-]'),
      '',
    );

    final pattern = RegExp(
      r'^(?:\+91|91)?[6-9]\d{9}$',
    );

    if (!pattern.hasMatch(normalized)) {
      return 'Enter a valid Indian mobile number.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // PASSWORD VALIDATION
  // ----------------------------------------------------------

  static String? password(String? value) {
    final error = required(value, fieldName: 'Password');

    if (error != null) return error;

    if (value!.length < 8) {
      return 'Password must contain at least 8 characters.';
    }

    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Include at least one uppercase letter.';
    }

    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Include at least one lowercase letter.';
    }

    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Include at least one number.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // CONFIRM PASSWORD
  // ----------------------------------------------------------

  static String? confirmPassword(
    String? value,
    String originalPassword,
  ) {
    final error = required(
      value,
      fieldName: 'Confirm password',
    );

    if (error != null) return error;

    if (value != originalPassword) {
      return 'Passwords do not match.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // AGE VALIDATION
  // ----------------------------------------------------------

  static String? age(String? value) {
    final error = required(value, fieldName: 'Age');

    if (error != null) return error;

    final parsedAge = int.tryParse(value!.trim());

    if (parsedAge == null) {
      return 'Enter a valid age.';
    }

    if (parsedAge < 0 || parsedAge > 120) {
      return 'Enter an age between 0 and 120.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // NUMERIC VALIDATION
  // ----------------------------------------------------------

  static String? positiveAmount(String? value) {
    final error = required(value, fieldName: 'Amount');

    if (error != null) return error;

    final amount = double.tryParse(value!.trim());

    if (amount == null) {
      return 'Enter a valid amount.';
    }

    if (!amount.isFinite || amount <= 0) {
      return 'Amount must be greater than zero.';
    }

    return null;
  }

  static String? nonNegativeAmount(String? value) {
    final error = required(value, fieldName: 'Amount');

    if (error != null) return error;

    final amount = double.tryParse(value!.trim());

    if (amount == null) {
      return 'Enter a valid amount.';
    }

    if (!amount.isFinite || amount < 0) {
      return 'Amount cannot be negative.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // CLINIC NAME
  // ----------------------------------------------------------

  static String? clinicName(String? value) {
    final error = required(
      value,
      fieldName: 'Clinic name',
    );

    if (error != null) return error;

    final normalized = value!.trim();

    if (normalized.length < 3) {
      return 'Clinic name must contain at least 3 characters.';
    }

    if (normalized.length > 120) {
      return 'Clinic name cannot exceed 120 characters.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // ADDRESS
  // ----------------------------------------------------------

  static String? address(String? value) {
    final error = required(
      value,
      fieldName: 'Address',
    );

    if (error != null) return error;

    if (value!.trim().length < 5) {
      return 'Please enter a complete address.';
    }

    if (value.trim().length > 300) {
      return 'Address cannot exceed 300 characters.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // PINCODE
  // ----------------------------------------------------------

  static String? indianPincode(String? value) {
    final error = required(
      value,
      fieldName: 'PIN code',
    );

    if (error != null) return error;

    if (!RegExp(r'^[1-9][0-9]{5}$')
        .hasMatch(value!.trim())) {
      return 'Enter a valid 6-digit Indian PIN code.';
    }

    return null;
  }

  // ----------------------------------------------------------
  // GENERIC MAX LENGTH
  // ----------------------------------------------------------

  static String? maxLength(
    String? value, {
    required int length,
    String fieldName = 'This field',
  }) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    if (value.trim().length > length) {
      return '$fieldName cannot exceed $length characters.';
    }

    return null;
  }
}
