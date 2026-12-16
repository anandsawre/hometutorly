/// Common string helper extensions.
extension StringExtensions on String {
  /// Returns `true` if this string is blank (empty or whitespace-only).
  bool get isBlank => trim().isEmpty;

  /// Returns `true` if this string is not blank.
  bool get isNotBlank => !isBlank;

  /// Capitalizes the first character of this string if non-empty.
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}
