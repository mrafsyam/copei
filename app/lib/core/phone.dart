/// Malaysian mobile numbers: what the customer types at checkout is
/// tidied into one format, so Copei can tap it in WhatsApp.
abstract final class MalaysianPhone {
  /// "012-345 6789" or "011-6080 5779", or null when [input] isn't a
  /// Malaysian mobile number. Accepts spaces, dashes, brackets and a
  /// +60 / 60 country code.
  static String? format(String input) {
    final digits = normalize(input);
    if (digits == null) return null;
    final prefix = digits.substring(0, 3);
    final rest = digits.substring(3);
    // 10 digits: 012-345 6789. 11 digits (011, 015): 011-6080 5779.
    final split = rest.length == 7 ? 3 : 4;
    return '$prefix-${rest.substring(0, split)} ${rest.substring(split)}';
  }

  /// The number as plain digits starting with 0 ("0123456789"), or null
  /// when it isn't a Malaysian mobile number.
  static String? normalize(String input) {
    var digits = input.replaceAll(RegExp(r'[\s\-().]'), '');
    if (digits.startsWith('+')) digits = digits.substring(1);
    if (!RegExp(r'^\d+$').hasMatch(digits)) return null;
    if (digits.startsWith('60')) digits = '0${digits.substring(2)}';
    return RegExp(r'^01\d{8,9}$').hasMatch(digits) ? digits : null;
  }

  static bool isValid(String input) => normalize(input) != null;
}
