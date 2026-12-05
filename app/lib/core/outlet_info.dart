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

  /// Gap between the pickup times a customer can pick.
  static const Duration pickupSlotStep = Duration(minutes: 15);

  /// The opening session [now] falls in, or the next one if Copei is
  /// closed: e.g. at 11 PM, today 5 PM to tomorrow 2 AM; at 3 PM, today
  /// 5 PM to tomorrow 2 AM; at 1 AM, yesterday 5 PM to today 2 AM.
  static ({DateTime start, DateTime end}) sessionFor(DateTime now) {
    final spansMidnight = closeHour <= openHour;
    for (final dayOffset in const [-1, 0, 1]) {
      final start = DateTime(now.year, now.month, now.day + dayOffset, openHour);
      final end = DateTime(
        now.year,
        now.month,
        now.day + dayOffset + (spansMidnight ? 1 : 0),
        closeHour,
      );
      if (now.isBefore(end)) return (start: start, end: end);
    }
    throw StateError('unreachable: a session always ends within two days');
  }

  /// Whether Copei is open at [now].
  static bool isOpen(DateTime now) {
    final session = sessionFor(now);
    return !now.isBefore(session.start) && now.isBefore(session.end);
  }

  /// The pickup times a customer can schedule, every [pickupSlotStep],
  /// all within one opening session: from about 15 minutes from [now]
  /// (or opening time, when closed) up to the last slot before closing.
  /// Past times and times outside opening hours are never offered.
  static List<DateTime> pickupSlots(DateTime now) {
    final session = sessionFor(now);
    final earliest = now.add(pickupSlotStep);
    final stepMinutes = pickupSlotStep.inMinutes;
    // Round up to the next whole step (e.g. 9:07 PM -> 9:15 PM).
    final roundedMinute = ((earliest.minute + (earliest.second > 0 ? 1 : 0)) / stepMinutes)
            .ceil() *
        stepMinutes;
    var slot = DateTime(earliest.year, earliest.month, earliest.day, earliest.hour)
        .add(Duration(minutes: roundedMinute));
    if (slot.isBefore(session.start)) slot = session.start;
    final last = session.end.subtract(pickupSlotStep);
    return [
      for (; !slot.isAfter(last); slot = slot.add(pickupSlotStep)) slot,
    ];
  }
}
