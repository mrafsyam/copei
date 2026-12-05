import 'package:shared_preferences/shared_preferences.dart';

/// The name and phone number from the customer's last checkout, kept on
/// their phone so checkout is filled in when they edit an order or come
/// back for another drink.
class CustomerDetails {
  const CustomerDetails({required this.name, required this.phone});

  final String name;
  final String phone;

  static const _nameKey = 'customer_name';
  static const _phoneKey = 'customer_phone';

  static Future<CustomerDetails?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_nameKey);
    final phone = prefs.getString(_phoneKey);
    if (name == null && phone == null) return null;
    return CustomerDetails(name: name ?? '', phone: phone ?? '');
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nameKey, name);
    await prefs.setString(_phoneKey, phone);
  }
}

/// Malaysian mobile numbers: 01x-xxx xxxx (10 digits) or 011-xxxx xxxx
/// (11 digits), typed with or without +60 / 60, spaces or dashes.
abstract final class MalaysianPhone {
  /// The number in local form ("0123456789"), or null when it isn't a
  /// Malaysian mobile number.
  static String? normalize(String input) {
    var digits = input.replaceAll(RegExp(r'[\s\-().]'), '');
    if (digits.startsWith('+')) digits = digits.substring(1);
    if (!RegExp(r'^\d+$').hasMatch(digits)) return null;
    if (digits.startsWith('60')) digits = '0${digits.substring(2)}';
    if (!RegExp(r'^01\d{8,9}$').hasMatch(digits)) return null;
    return digits;
  }

  /// "012-345 6789" / "011-2345 6789", for the WhatsApp message and the
  /// field once the customer leaves it.
  static String format(String local) {
    final prefix = local.substring(0, 3);
    final rest = local.substring(3);
    final split = rest.length == 8 ? 4 : 3;
    return '$prefix-${rest.substring(0, split)} ${rest.substring(split)}';
  }
}
