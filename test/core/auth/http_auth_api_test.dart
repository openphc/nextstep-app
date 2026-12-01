import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nextstep_app/core/auth/auth_api.dart';
import 'package:nextstep_app/core/auth/http_auth_api.dart';

HttpAuthApi apiReturning(int status, String body) =>
    HttpAuthApi('https://dev.example', client: MockClient((_) async => http.Response(body, status)));

/// SPICE error envelope (OPHC-184).
String envelope(String exception) => jsonEncode({
      'dateTime': 0,
      'status': false,
      'errorCode': 4001,
      'message': 'msg',
      'exception': exception,
    });

Matcher throwsAuth(AuthError error) =>
    throwsA(isA<AuthException>().having((e) => e.error, 'error', error));

void main() {
  test('reads tokens from a successful verify', () async {
    final api = apiReturning(200, jsonEncode({'accessToken': 'a', 'refreshToken': 'r', 'expiresIn': 900}));

    final tokens = await api.verifyOtp(phone: '+919876543210', otp: '123456', deviceId: 'd');

    expect(tokens.accessToken, 'a');
    expect(tokens.refreshToken, 'r');
  });

  test('maps the envelope exception code', () {
    expect(apiReturning(401, envelope('OTP_INVALID')).requestOtp('+91'), throwsAuth(AuthError.wrongOtp));
    expect(apiReturning(403, envelope('OTP_LOCKED')).requestOtp('+91'), throwsAuth(AuthError.lockedOut));
    expect(apiReturning(404, envelope('USER_INACTIVE')).requestOtp('+91'), throwsAuth(AuthError.notRegistered));
  });

  test('a bare 429 is a rate limit', () {
    expect(apiReturning(429, '').requestOtp('+91'), throwsAuth(AuthError.rateLimited));
  });

  test('an HTML page from a captive portal is an unknown error, not a crash', () {
    expect(apiReturning(200, '<html>Login to Wi-Fi</html>').requestOtp('+91'), throwsAuth(AuthError.unknown));
  });

  test('a success body missing fields is an unknown error, not a crash', () {
    final api = apiReturning(200, jsonEncode({'accessToken': 'a'}));
    expect(api.verifyOtp(phone: '+91', otp: '1', deviceId: 'd'), throwsAuth(AuthError.unknown));
  });
}
