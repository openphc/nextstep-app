import 'dart:math';

import '../storage/key_value_store.dart';
import 'auth_api.dart';

/// Owns the login session: tokens in secure storage, silent refresh, logout.
class AuthRepository {
  AuthRepository(this._api, this._store, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  static const _accessKey = 'auth.access_token';
  static const _refreshKey = 'auth.refresh_token';
  static const _expiresKey = 'auth.access_expires_at';
  static const _deviceKey = 'auth.device_id';

  /// Refresh a little early so a request never leaves with a token about to expire.
  static const refreshMargin = Duration(seconds: 60);

  final AuthApi _api;
  final KeyValueStore _store;
  final DateTime Function() _now;
  Future<String>? _refreshing;

  Future<bool> hasSession() async => await _store.read(_refreshKey) != null;

  Future<void> requestOtp(String phone) => _api.requestOtp(phone);

  Future<void> verifyOtp({required String phone, required String otp}) async =>
      _save(await _api.verifyOtp(phone: phone, otp: otp, deviceId: await deviceId()));

  /// A valid access token, refreshed silently while the refresh token is valid.
  /// Throws [AuthException] with [AuthError.sessionExpired] when the user must log in again.
  Future<String> accessToken() async {
    final token = await _store.read(_accessKey);
    final expires = DateTime.tryParse(await _store.read(_expiresKey) ?? '');
    if (token != null && expires != null && _now().add(refreshMargin).isBefore(expires)) {
      return token;
    }
    // One refresh at a time: the refresh token rotates, so parallel refreshes would fail.
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  Future<void> logout() async {
    for (final key in [_accessKey, _refreshKey, _expiresKey]) {
      await _store.delete(key);
    }
  }

  /// Random ID generated on this phone and kept in secure storage; binds refresh tokens to the device.
  Future<String> deviceId() async {
    final existing = await _store.read(_deviceKey);
    if (existing != null) return existing;
    final random = Random.secure();
    final id = List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    await _store.write(_deviceKey, id);
    return id;
  }

  Future<String> _refresh() async {
    final refreshToken = await _store.read(_refreshKey);
    if (refreshToken == null) throw const AuthException(AuthError.sessionExpired);
    try {
      final tokens = await _api.refresh(refreshToken: refreshToken, deviceId: await deviceId());
      // Logged out while the refresh was in flight: don't bring the session back.
      if (await _store.read(_refreshKey) != refreshToken) {
        throw const AuthException(AuthError.sessionExpired);
      }
      await _save(tokens);
      return tokens.accessToken;
    } on AuthException catch (e) {
      if (e.error == AuthError.sessionExpired) await logout();
      rethrow;
    }
  }

  Future<void> _save(Tokens tokens) async {
    await _store.write(_accessKey, tokens.accessToken);
    await _store.write(_refreshKey, tokens.refreshToken);
    await _store.write(_expiresKey, tokens.accessExpiresAt.toIso8601String());
  }
}
