/// Copei Coffee's contact details and opening hours.
abstract final class OutletInfo {
  static const String name = 'Copei Coffee';

  /// Shown on the Visit Us page.
  static const String phoneDisplay = '011-6080 5779';

  /// The WhatsApp number orders are sent to, in international format
  /// without "+" (what wa.me links need).
  static const String whatsAppNumber = '601160805779';

  /// Opening hours, 24-hour clock. Copei opens 5 PM and closes 2 AM the
  /// next day, so [closeHour] is smaller than [openHour].
  static const int openHour = 17;
  static const int closeHour = 2;

  /// Whether Copei is open at [time] (local time).
  static bool isOpenAt(int hour) {
    if (openHour < closeHour) return hour >= openHour && hour < closeHour;
    return hour >= openHour || hour < closeHour;
  }
}
