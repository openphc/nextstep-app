/// Login API of nextstep-user-service, as on the Confluence page
/// "Auth: login, OTP and tokens". Phone numbers are E.164 (+91XXXXXXXXXX).
abstract interface class AuthApi {
  Future<void> requestOtp(String phone);

  Future<Tokens> verifyOtp({
    required String phone,
    required String otp,
    required String deviceId,
  });

  /// The refresh token is rotated: the old one stops working.
  Future<Tokens> refresh({required String refreshToken, required String deviceId});
}

class Tokens {
  const Tokens({
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
  });

  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
}

enum AuthError {
  wrongOtp,
  lockedOut,
  notRegistered,
  rateLimited,
  network,
  sessionExpired,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.error);

  final AuthError error;

  @override
  String toString() => 'AuthException($error)';
}
