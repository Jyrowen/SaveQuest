import 'package:flutter_test/flutter_test.dart';
import 'package:savequest/utils/money_input.dart';

void main() {
  test('parses PHP amounts directly into exact centavos', () {
    expect(parseCentavos('1,250.09'), 125009);
    expect(parseCentavos('20'), 2000);
    expect(parseCentavos('0.5'), 50);
  });

  test('rejects malformed, over-precision, and empty values', () {
    expect(parseCentavos(''), isNull);
    expect(parseCentavos('12.345'), isNull);
    expect(parseCentavos('-2.00'), isNull);
    expect(parseCentavos('1,2.00'), isNull);
    expect(parseCentavos('90071992547409.92'), isNull);
  });
}
