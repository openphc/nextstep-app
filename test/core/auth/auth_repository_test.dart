import 'package:flutter_test/flutter_test.dart';
import 'package:nextstep_app/core/auth/auth_api.dart';
import 'package:nextstep_app/core/auth/auth_repository.dart';
import 'package:nextstep_app/core/auth/fake_auth_api.dart';

import '../../support/memory_store.dart';

class CountingApi extends FakeAuthApi {
  CountingApi() : super(accessLifetime: Duration.zero);
  var refreshCalls = 0;

  @override
  Future<Tokens> refresh({required String refreshToken, required String deviceId}) {
    refreshCalls++;
    return super.refresh(refreshToken: refreshToken, deviceId: deviceId);
  }
}

void main() {
  const phone = '+919876543210';

  test('verifyOtp stores the session in the store', () async {
    final store = MemoryStore();
    final auth = AuthRepository(FakeAuthApi(), store);

    await auth.verifyOtp(phone: phone, otp: FakeAuthApi.otp);

    expect(await auth.hasSession(), isTrue);
    expect(await auth.accessToken(), startsWith('fake-access-'));
  });

  test('an expired access token is refreshed once, even for parallel callers', () async {
    final api = CountingApi();
    final auth = AuthRepository(api, MemoryStore());
    await auth.verifyOtp(phone: phone, otp: FakeAuthApi.otp);

    final tokens = await Future.wait([auth.accessToken(), auth.accessToken()]);

    expect(api.refreshCalls, 1);
    expect(tokens.toSet(), hasLength(1));
  });

  test('a rejected refresh token ends the session', () async {
    final store = MemoryStore();
    final auth = AuthRepository(CountingApi(), store);
    await auth.verifyOtp(phone: phone, otp: FakeAuthApi.otp);
    store.values['auth.refresh_token'] = 'revoked';

    await expectLater(
      auth.accessToken(),
      throwsA(isA<AuthException>().having((e) => e.error, 'error', AuthError.sessionExpired)),
    );
    expect(await auth.hasSession(), isFalse);
  });

  test('logout clears tokens but keeps the device id', () async {
    final auth = AuthRepository(FakeAuthApi(), MemoryStore());
    final deviceId = await auth.deviceId();
    await auth.verifyOtp(phone: phone, otp: FakeAuthApi.otp);

    await auth.logout();

    expect(await auth.hasSession(), isFalse);
    expect(await auth.deviceId(), deviceId);
    expect(deviceId, matches(RegExp(r'^[0-9a-f]{32}$')));
  });

  test('logging out while a refresh is in flight does not bring the session back', () async {
    final store = MemoryStore();
    final auth = AuthRepository(CountingApi(), store);
    await auth.verifyOtp(phone: phone, otp: FakeAuthApi.otp);

    final refreshing = expectLater(auth.accessToken(), throwsA(isA<AuthException>()));
    await auth.logout();

    await refreshing;
    expect(await auth.hasSession(), isFalse);
  });
}
