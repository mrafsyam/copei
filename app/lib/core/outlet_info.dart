/// TODO(setup): PLACEHOLDER outlet details. Real address, hours, and
/// contact number are needed from you — these aren't things Claude can
/// look up or guess. Replace before launch; used on the "Visit Us" screen
/// and to constrain scheduled pickup times.
abstract final class OutletInfo {
  static const String name = 'Copei Coffee';
  static const String address = 'TODO-REPLACE: full outlet address';
  static const String phone = 'TODO-REPLACE: +60...';
  static const String mapsUrl = 'TODO-REPLACE: Google Maps link';

  /// 24-hour clock, used to constrain "scheduled" pickup time selection.
  static const int openHour = 8;
  static const int closeHour = 20;

  static const String hoursDisplay = 'Daily, 8:00 AM – 8:00 PM (TODO-REPLACE with real hours)';
}
