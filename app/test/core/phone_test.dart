import 'package:copei_coffee/core/phone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts Malaysian mobile numbers in any common format', () {
    expect(MalaysianPhone.format('0123456789'), '012-345 6789');
    expect(MalaysianPhone.format('012-345 6789'), '012-345 6789');
    expect(MalaysianPhone.format('+60123456789'), '012-345 6789');
    expect(MalaysianPhone.format('60 12 345 6789'), '012-345 6789');
    expect(MalaysianPhone.format('01160805779'), '011-6080 5779');
    expect(MalaysianPhone.format('+6011-6080 5779'), '011-6080 5779');
  });

  test('rejects anything that is not a Malaysian mobile number', () {
    expect(MalaysianPhone.isValid('abc'), isFalse);
    expect(MalaysianPhone.isValid(''), isFalse);
    expect(MalaysianPhone.isValid('012345'), isFalse); // too short
    expect(MalaysianPhone.isValid('012345678901'), isFalse); // too long
    expect(MalaysianPhone.isValid('0312345678'), isFalse); // landline
    expect(MalaysianPhone.isValid('+6512345678'), isFalse); // Singapore
  });
}
