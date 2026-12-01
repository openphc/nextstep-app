import 'package:flutter_test/flutter_test.dart';
import 'package:nextstep_app/features/login/indian_mobile_formatter.dart';

void main() {
  test('a pasted number with country code or trunk 0 keeps the right 10 digits', () {
    for (final pasted in ['+91 98765 43210', '919876543210', '09876543210', '98765-43210']) {
      expect(IndianMobileFormatter.national(pasted), '9876543210', reason: pasted);
    }
  });

  test('typing past 10 digits is capped', () {
    expect(IndianMobileFormatter.national('98765432109'), '9876543210');
  });
}
