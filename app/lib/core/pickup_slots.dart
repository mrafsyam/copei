import 'outlet_info.dart';

/// How far apart the pickup times offered at checkout are.
const pickupSlotInterval = Duration(minutes: 30);

/// The soonest a scheduled pickup can be, so the drinks can be made.
const pickupLeadTime = Duration(minutes: 15);

/// The pickup times a customer can choose at [now]: every half hour in
/// Copei's current or next opening (5 PM to 2 AM), never in the past and
/// never after closing. Empty when it's too late for any (ASAP is then
/// the only choice).
List<DateTime> pickupSlots(DateTime now) {
  // The opening that is running now, or the next one.
  final DateTime opens;
  if (now.hour < OutletInfo.closeHour) {
    // After midnight: still yesterday's opening.
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    opens = DateTime(yesterday.year, yesterday.month, yesterday.day, OutletInfo.openHour);
  } else {
    opens = DateTime(now.year, now.month, now.day, OutletInfo.openHour);
  }
  final closes = DateTime(
    opens.year,
    opens.month,
    opens.day + 1,
    OutletInfo.closeHour,
  );

  final earliest = now.add(pickupLeadTime);
  var slot = opens;
  final slots = <DateTime>[];
  // The last pickup is one interval before closing (1:30 AM).
  while (slot.isBefore(closes)) {
    if (!slot.isBefore(earliest)) slots.add(slot);
    slot = slot.add(pickupSlotInterval);
  }
  return slots;
}
