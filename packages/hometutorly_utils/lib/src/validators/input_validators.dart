/// Reusable form and input validation helpers.
abstract final class InputValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  /// Validates that [value] is non-empty after trimming.
  static String? requiredField(String? value, {String fieldName = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Validates that [value] is a well-formed email address.
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Validates that [value] is an E.164 international phone number.
  static String? phoneE164(
    String? value, {
    bool isRequired = true,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return isRequired ? 'Phone number is required' : null;
    }
    if (!RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(trimmed)) {
      return 'Enter phone number in E.164 format (e.g. +919876543210)';
    }
    return null;
  }

  /// Validates that [value] has at least [minLength] characters.
  static String? minLength(
    String? value, {
    int minLength = 8,
    String fieldName = 'Password',
  }) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    if (value.length < minLength) {
      return '$fieldName must be at least $minLength characters';
    }
    return null;
  }
}
