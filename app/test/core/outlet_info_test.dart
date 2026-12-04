import 'package:copei_coffee/core/outlet_info.dart';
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
}
