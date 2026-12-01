import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nextstep_app/core/auth/auth_repository.dart';
import 'package:nextstep_app/core/auth/fake_auth_api.dart';
import 'package:nextstep_app/features/login/login_bloc.dart';

import '../../support/memory_store.dart';

class BrokenApi extends FakeAuthApi {
  @override
  Future<void> requestOtp(String phone) => throw const FormatException('HTML from a captive portal');
}

void main() {
  late AuthRepository auth;
  final t0 = DateTime(2026, 12, 1, 10);

  setUp(() => auth = AuthRepository(FakeAuthApi(), MemoryStore()));

  group('normalisePhone', () {
    test('accepts common Indian formats', () {
      for (final input in ['9876543210', '+91 98765 43210', '09876543210', '919876543210']) {
        expect(LoginBloc.normalisePhone(input), '+919876543210', reason: input);
      }
    });

    test('rejects short numbers and landline-style starts', () {
      for (final input in ['', '98765', '1234567890', '98765432101']) {
        expect(LoginBloc.normalisePhone(input), isNull, reason: input);
      }
    });
  });

  blocTest<LoginBloc, LoginState>(
    'an invalid phone stays on the phone step with an error',
    build: () => LoginBloc(auth),
    act: (b) => b.add(const PhoneSubmitted('12345')),
    expect: () => [isA<LoginState>().having((s) => s.error, 'error', LoginError.invalidPhone)],
  );

  blocTest<LoginBloc, LoginState>(
    'a registered phone moves to the OTP step with a 30 s resend cooldown',
    build: () => LoginBloc(auth, now: () => t0),
    act: (b) => b.add(const PhoneSubmitted('9876543210')),
    skip: 1, // busy
    expect: () => [
      isA<LoginState>()
          .having((s) => s.step, 'step', LoginStep.otp)
          .having((s) => s.phone, 'phone', '+919876543210')
          .having((s) => s.resendAt, 'resendAt', t0.add(LoginBloc.resendCooldown)),
    ],
  );

  blocTest<LoginBloc, LoginState>(
    'an unregistered phone gets a clear error and no OTP step',
    build: () => LoginBloc(auth),
    act: (b) => b.add(const PhoneSubmitted('9876500000')),
    skip: 1,
    expect: () => [
      isA<LoginState>()
          .having((s) => s.step, 'step', LoginStep.phone)
          .having((s) => s.error, 'error', LoginError.notRegistered),
    ],
  );

  blocTest<LoginBloc, LoginState>(
    'the right OTP logs in',
    build: () => LoginBloc(auth),
    seed: () => const LoginState(step: LoginStep.otp, phone: '+919876543210'),
    act: (b) => b.add(const OtpSubmitted(FakeAuthApi.otp)),
    skip: 1,
    expect: () => [isA<LoginState>().having((s) => s.loggedIn, 'loggedIn', true)],
    verify: (_) async => expect(await auth.hasSession(), isTrue),
  );

  blocTest<LoginBloc, LoginState>(
    'wrong OTPs show "wrong OTP", then "locked out" after five',
    build: () => LoginBloc(auth),
    seed: () => const LoginState(step: LoginStep.otp, phone: '+919876543210'),
    act: (b) async {
      for (var i = 0; i < FakeAuthApi.maxAttempts; i++) {
        b.add(const OtpSubmitted('000000'));
        await b.stream.firstWhere((s) => !s.busy);
      }
    },
    verify: (b) => expect(b.state.error, LoginError.lockedOut),
    expect: () => contains(isA<LoginState>().having((s) => s.error, 'error', LoginError.wrongOtp)),
  );

  blocTest<LoginBloc, LoginState>(
    'an OTP that is not 6 digits is rejected before calling the server',
    build: () => LoginBloc(auth),
    seed: () => const LoginState(step: LoginStep.otp, phone: '+919876543210'),
    act: (b) => b.add(const OtpSubmitted('123')),
    expect: () => [isA<LoginState>().having((s) => s.error, 'error', LoginError.invalidOtp)],
  );

  blocTest<LoginBloc, LoginState>(
    'resend is ignored during the cooldown',
    build: () => LoginBloc(auth, now: () => t0),
    seed: () => LoginState(
      step: LoginStep.otp,
      phone: '+919876543210',
      resendAt: t0.add(const Duration(seconds: 10)),
    ),
    act: (b) => b.add(const OtpResendRequested()),
    expect: () => <LoginState>[],
  );

  blocTest<LoginBloc, LoginState>(
    'change number goes back to the phone step',
    build: () => LoginBloc(auth),
    seed: () => const LoginState(step: LoginStep.otp, phone: '+919876543210'),
    act: (b) => b.add(const ChangeNumberRequested()),
    expect: () => [isA<LoginState>().having((s) => s.step, 'step', LoginStep.phone)],
  );

  blocTest<LoginBloc, LoginState>(
    'an unexpected error shows a message and never leaves the buttons disabled',
    build: () => LoginBloc(AuthRepository(BrokenApi(), MemoryStore())),
    act: (b) => b.add(const PhoneSubmitted('9876543210')),
    skip: 1,
    expect: () => [
      isA<LoginState>()
          .having((s) => s.busy, 'busy', false)
          .having((s) => s.error, 'error', LoginError.unknown),
    ],
  );
}
