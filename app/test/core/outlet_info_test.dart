import 'package:copei_coffee/core/outlet_info.dart';
import 'package:copei_coffee/features/order/customer_details.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('open from 5 PM to 2 AM, across midnight', () {
    expect(OutletInfo.isOpenAt(16), isFalse);
    expect(OutletInfo.isOpenAt(17), isTrue);
    expect(OutletInfo.isOpenAt(23), isTrue);
    expect(OutletInfo.isOpenAt(0), isTrue);
    expect(OutletInfo.isOpenAt(1), isTrue);
    expect(OutletInfo.isOpenAt(2), isFalse);
    expect(OutletInfo.isOpenAt(12), isFalse);
  });

  group('pickup slots', () {
    test('while open, start about 15 minutes out and stop before closing', () {
      final slots = OutletInfo.pickupSlots(DateTime(2026, 12, 4, 23, 7));
      expect(slots.first, DateTime(2026, 12, 4, 23, 30));
      expect(slots.last, DateTime(2026, 12, 5, 1, 45));
      expect(slots, hasLength(10));
    });

    test('after midnight, stay in the same night', () {
      final slots = OutletInfo.pickupSlots(DateTime(2026, 12, 5, 1, 0));
      expect(slots, [
        DateTime(2026, 12, 5, 1, 15),
        DateTime(2026, 12, 5, 1, 30),
        DateTime(2026, 12, 5, 1, 45),
      ]);
    });

    test('when closed, offer tonight from opening time', () {
      final slots = OutletInfo.pickupSlots(DateTime(2026, 12, 5, 12, 0));
      expect(slots.first, DateTime(2026, 12, 5, 17, 0));
      expect(slots.last, DateTime(2026, 12, 6, 1, 45));
    });

    test('never offers a past time or one after closing', () {
      expect(OutletInfo.pickupSlots(DateTime(2026, 12, 5, 1, 50)), isEmpty);
      final now = DateTime(2026, 12, 4, 21, 0);
      for (final slot in OutletInfo.pickupSlots(now)) {
        expect(slot.isAfter(now), isTrue);
        expect(OutletInfo.isOpenAt(slot.hour), isTrue);
      }
    });
  });

  group('Malaysian phone numbers', () {
    test('accept local and +60 forms, with spaces or dashes', () {
      expect(MalaysianPhone.normalize('0123456789'), '0123456789');
      expect(MalaysianPhone.normalize('012-345 6789'), '0123456789');
      expect(MalaysianPhone.normalize('+60 12-345 6789'), '0123456789');
      expect(MalaysianPhone.normalize('601123456789'), '01123456789');
    });

    test('reject numbers that are not Malaysian mobiles', () {
      expect(MalaysianPhone.normalize('abc'), isNull);
      expect(MalaysianPhone.normalize('12345'), isNull);
      expect(MalaysianPhone.normalize('0312345678'), isNull); // landline
    });

    test('format as 012-345 6789 or 011-2345 6789', () {
      expect(MalaysianPhone.format('0123456789'), '012-345 6789');
      expect(MalaysianPhone.format('01123456789'), '011-2345 6789');
    });
  });
}
