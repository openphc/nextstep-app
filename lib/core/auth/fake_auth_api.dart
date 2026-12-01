import 'auth_api.dart';

/// Dev-only stand-in for nextstep-user-service until its OTP APIs land (OPHC-125).
/// Mirrors the backend's fixed-OTP stub. main.dart refuses to use it in a release build.
///
/// * OTP is always [otp].
/// * Numbers ending in 0000 are "not registered".
/// * 5 wrong OTPs lock the number.
class FakeAuthApi implements AuthApi {
  FakeAuthApi({this.accessLifetime = const Duration(minutes: 15)});

  static const otp = '123456';
  static const maxAttempts = 5;

  final Duration accessLifetime;
  final _wrongAttempts = <String, int>{};
  final _validRefreshTokens = <String>{};
  var _counter = 0;

  @override
  Future<void> requestOtp(String phone) async {
    if (phone.endsWith('0000')) throw const AuthException(AuthError.notRegistered);
    if (_isLocked(phone)) throw const AuthException(AuthError.lockedOut);
  }

  @override
  Future<Tokens> verifyOtp({
    required String phone,
    required String otp,
    required String deviceId,
  }) async {
    if (_isLocked(phone)) throw const AuthException(AuthError.lockedOut);
    if (otp != FakeAuthApi.otp) {
      _wrongAttempts[phone] = (_wrongAttempts[phone] ?? 0) + 1;
      throw AuthException(_isLocked(phone) ? AuthError.lockedOut : AuthError.wrongOtp);
    }
    _wrongAttempts.remove(phone);
    return _issue();
  }

  @override
  Future<Tokens> refresh({required String refreshToken, required String deviceId}) async {
    if (!_validRefreshTokens.remove(refreshToken)) {
      throw const AuthException(AuthError.sessionExpired);
    }
    return _issue();
  }

  bool _isLocked(String phone) => (_wrongAttempts[phone] ?? 0) >= maxAttempts;

  Tokens _issue() {
    _counter++;
    final refreshToken = 'fake-refresh-$_counter';
    _validRefreshTokens.add(refreshToken);
    return Tokens(
      accessToken: 'fake-access-$_counter',
      refreshToken: refreshToken,
      accessExpiresAt: DateTime.now().add(accessLifetime),
    );
  }
}
