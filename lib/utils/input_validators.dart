/// Pure client-side validation helpers mirroring the backend rules from the plan.
abstract final class InputValidators {
  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
  );

  static const int minPasswordLength = 8;
  static const int minimumAdultAge = 18;
  static const int maxNameLength = 60;
  static const int maxCityLength = 50;
  static const int maxBioLength = 160;

  /// Validates email format and returns a field-level message when invalid.
  static String? validateEmail(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return 'Email is required';
    if (!_emailPattern.hasMatch(value)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Validates login password presence without leaking policy details on sign-in.
  static String? validateLoginPassword(String raw) {
    if (raw.isEmpty) return 'Password is required';
    return null;
  }

  /// Validates registration password strength (8+ chars with letters and numbers).
  static String? validateSignUpPassword(String raw) {
    if (raw.isEmpty) return 'Password is required';
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(raw);
    final hasDigit = RegExp(r'\d').hasMatch(raw);
    if (raw.length < minPasswordLength || !hasLetter || !hasDigit) {
      return 'Password must be at least 8 characters and include a number';
    }
    return null;
  }

  /// Ensures password confirmation matches the chosen registration password.
  static String? validateConfirmPassword(String password, String confirmation) {
    if (confirmation.isEmpty) return 'Please confirm your password';
    if (password != confirmation) return 'Passwords do not match';
    return null;
  }

  /// Calculates exact UTC calendar age in whole years matching backend `age.util.ts`.
  static int calculateAge(DateTime dateOfBirth, {DateTime? referenceDate}) {
    final rawToday = referenceDate ?? DateTime.now().toUtc();
    final todayYear = rawToday.year;
    final todayMonth = rawToday.month;
    final todayDay = rawToday.day;
    var age = todayYear - dateOfBirth.year;
    final hasHadBirthday =
        todayMonth > dateOfBirth.month ||
        (todayMonth == dateOfBirth.month && todayDay >= dateOfBirth.day);
    if (!hasHadBirthday) {
      age -= 1;
    }
    return age;
  }

  /// Validates that DOB is real, not in the future, and at least 18 full years old (UTC).
  static String? validateDateOfBirth(
    DateTime? dateOfBirth, {
    DateTime? referenceDate,
  }) {
    if (dateOfBirth == null) return 'Select your date of birth';
    final today = referenceDate ?? DateTime.now().toUtc();
    final todayDateOnly = DateTime.utc(today.year, today.month, today.day);
    final dobDateOnly = DateTime.utc(
      dateOfBirth.year,
      dateOfBirth.month,
      dateOfBirth.day,
    );

    if (dobDateOnly.isAfter(todayDateOnly)) {
      return 'Date of birth cannot be in the future';
    }

    final age = calculateAge(dobDateOnly, referenceDate: todayDateOnly);
    if (age < minimumAdultAge) {
      return 'You must be at least 18 years old to join Pairly (age $age)';
    }
    return null;
  }

  // Treat a DOB as a calendar date, independent of the device time zone.
  static DateTime? parseIsoDate(Object? raw) {
    if (raw is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) {
      return null;
    }
    final date = DateTime.tryParse('${raw}T00:00:00Z');
    return date != null && formatIsoDate(date) == raw ? date : null;
  }

  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Validates required profile full name with trim and max length bounds.
  static String? validateFullName(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return 'Full name is required';
    if (value.length < 2) return 'Enter at least 2 characters';
    if (value.length > maxNameLength) {
      return 'Keep your name under $maxNameLength characters';
    }
    return null;
  }

  /// Validates required city field with trim and max length bounds.
  static String? validateCity(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return 'City is required';
    if (value.length > maxCityLength) {
      return 'Keep your city under $maxCityLength characters';
    }
    return null;
  }

  /// Validates optional short bio length against the 160-character limit.
  static String? validateBio(String raw) {
    if (raw.trim().length > maxBioLength) {
      return 'Keep your bio within $maxBioLength characters';
    }
    return null;
  }

  /// Ensures at least one interest chip is selected during profile setup/edit.
  static String? validateInterests(List<String> interests) {
    if (interests.isEmpty) return 'Select at least one interest';
    return null;
  }
}
