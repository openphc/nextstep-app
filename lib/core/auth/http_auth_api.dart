import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_api.dart';

class HttpAuthApi implements AuthApi {
  HttpAuthApi(this._baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  final String _baseUrl;
  final http.Client _client;

  @override
  Future<void> requestOtp(String phone) =>
      _post('/api/auth/otp/request', {'phone': phone});

  @override
  Future<Tokens> verifyOtp({
    required String phone,
    required String otp,
    required String deviceId,
  }) async => _tokens(await _post(
        '/api/auth/otp/verify',
        {'phone': phone, 'otp': otp, 'deviceId': deviceId},
      ));

  @override
  Future<Tokens> refresh({required String refreshToken, required String deviceId}) async =>
      _tokens(await _post(
        '/api/auth/refresh',
        {'refreshToken': refreshToken, 'deviceId': deviceId},
      ));

  Future<Map<String, dynamic>> _post(String path, Map<String, String> body) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse('$_baseUrl$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const AuthException(AuthError.network);
    } on http.ClientException {
      throw const AuthException(AuthError.network);
    }
    final json = _decode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) return json;
    throw AuthException(_errorFor(json['exception'], response.statusCode));
  }

  /// Captive portals and proxies return HTML; treat any unreadable body as an unknown error.
  static Map<String, dynamic> _decode(String body) {
    if (body.isEmpty) return {};
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      throw const AuthException(AuthError.unknown);
    }
  }

  /// Error body is the SPICE envelope (OPHC-184): `exception` holds a short code name.
  // shortcut: code names are proposals until user-service agrees them in OPHC-125 PR 2; map them here only.
  static AuthError _errorFor(Object? code, int status) => switch (code) {
        'OTP_INVALID' => AuthError.wrongOtp,
        'OTP_LOCKED' => AuthError.lockedOut,
        'USER_NOT_FOUND' || 'USER_INACTIVE' => AuthError.notRegistered,
        'RATE_LIMITED' => AuthError.rateLimited,
        'REFRESH_INVALID' => AuthError.sessionExpired,
        _ when status == 429 => AuthError.rateLimited,
        _ => AuthError.unknown,
      };

  static Tokens _tokens(Map<String, dynamic> json) {
    try {
      return Tokens(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
        accessExpiresAt: DateTime.now().add(Duration(seconds: json['expiresIn'] as int)),
      );
    } on TypeError {
      throw const AuthException(AuthError.unknown);
    }
  }
}
