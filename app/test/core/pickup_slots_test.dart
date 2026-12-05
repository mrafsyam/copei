import 'package:copei_coffee/core/pickup_slots.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('before opening: every half hour from 5 PM to 1:30 AM', () {
    final slots = pickupSlots(DateTime(2026, 12, 5, 12));
    expect(slots.first, DateTime(2026, 12, 5, 17));
    expect(slots.last, DateTime(2026, 12, 6, 1, 30));
    expect(slots, hasLength(18));
  });

  test('while open: nothing in the past or sooner than 15 minutes', () {
    final slots = pickupSlots(DateTime(2026, 12, 5, 21, 20));
    expect(slots.first, DateTime(2026, 12, 5, 22));
    expect(slots.last, DateTime(2026, 12, 6, 1, 30));
  });

  test('after midnight: still the same night, until 1:30 AM', () {
    final slots = pickupSlots(DateTime(2026, 12, 6, 0, 10));
    expect(slots.first, DateTime(2026, 12, 6, 0, 30));
    expect(slots.last, DateTime(2026, 12, 6, 1, 30));
  });

  test('too close to closing: no times left (ASAP only)', () {
    expect(pickupSlots(DateTime(2026, 12, 6, 1, 20)), isEmpty);
  });

  test('just after closing: the next evening', () {
    final slots = pickupSlots(DateTime(2026, 12, 6, 2, 5));
    expect(slots.first, DateTime(2026, 12, 6, 17));
  });
}
