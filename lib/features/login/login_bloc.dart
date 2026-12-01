import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/auth/auth_api.dart';
import '../../core/auth/auth_repository.dart';

enum LoginStep { phone, otp }

enum LoginError {
  invalidPhone,
  invalidOtp,
  wrongOtp,
  lockedOut,
  notRegistered,
  rateLimited,
  network,
  unknown,
}

class LoginState {
  const LoginState({
    this.step = LoginStep.phone,
    this.phone = '',
    this.busy = false,
    this.error,
    this.resendAt,
    this.loggedIn = false,
  });

  final LoginStep step;

  /// E.164, e.g. +919876543210.
  final String phone;
  final bool busy;
  final LoginError? error;

  /// When "Resend OTP" becomes available again.
  final DateTime? resendAt;
  final bool loggedIn;

  LoginState copyWith({
    LoginStep? step,
    String? phone,
    bool? busy,
    LoginError? error,
    DateTime? resendAt,
    bool? loggedIn,
  }) =>
      LoginState(
        step: step ?? this.step,
        phone: phone ?? this.phone,
        busy: busy ?? this.busy,
        error: error, // every transition sets or clears the error explicitly
        resendAt: resendAt ?? this.resendAt,
        loggedIn: loggedIn ?? this.loggedIn,
      );
}

sealed class LoginEvent {
  const LoginEvent();
}

class PhoneSubmitted extends LoginEvent {
  const PhoneSubmitted(this.input);
  final String input;
}

class OtpSubmitted extends LoginEvent {
  const OtpSubmitted(this.otp);
  final String otp;
}

class OtpResendRequested extends LoginEvent {
  const OtpResendRequested();
}

class ChangeNumberRequested extends LoginEvent {
  const ChangeNumberRequested();
}

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc(this._auth, {DateTime Function()? now})
      : _now = now ?? DateTime.now,
        super(const LoginState()) {
    on<PhoneSubmitted>(_onPhoneSubmitted);
    on<OtpSubmitted>(_onOtpSubmitted);
    on<OtpResendRequested>(_onResend);
    on<ChangeNumberRequested>((_, emit) => emit(const LoginState()));
  }

  /// Matches the backend's 30 s resend cooldown (Auth page).
  static const resendCooldown = Duration(seconds: 30);

  final AuthRepository _auth;
  final DateTime Function() _now;

  /// Indian mobile number in any common form → E.164, or null if invalid.
  static String? normalisePhone(String input) {
    var digits = input.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) digits = digits.substring(2);
    if (digits.length == 11 && digits.startsWith('0')) digits = digits.substring(1);
    return RegExp(r'^[6-9]\d{9}$').hasMatch(digits) ? '+91$digits' : null;
  }

  Future<void> _onPhoneSubmitted(PhoneSubmitted event, Emitter<LoginState> emit) async {
    final phone = normalisePhone(event.input);
    if (phone == null) return emit(state.copyWith(error: LoginError.invalidPhone));
    emit(state.copyWith(busy: true));
    try {
      await _auth.requestOtp(phone);
      emit(state.copyWith(
        step: LoginStep.otp,
        phone: phone,
        busy: false,
        resendAt: _now().add(resendCooldown),
      ));
    } on AuthException catch (e) {
      emit(state.copyWith(busy: false, error: _map(e.error)));
    } catch (_) {
      // e.g. a Keystore failure on a low-end phone: never leave the buttons disabled.
      emit(state.copyWith(busy: false, error: LoginError.unknown));
    }
  }

  Future<void> _onOtpSubmitted(OtpSubmitted event, Emitter<LoginState> emit) async {
    if (state.busy) return; // auto-read and a tap can arrive together
    if (!RegExp(r'^\d{6}$').hasMatch(event.otp)) {
      return emit(state.copyWith(error: LoginError.invalidOtp));
    }
    emit(state.copyWith(busy: true));
    try {
      await _auth.verifyOtp(phone: state.phone, otp: event.otp);
      emit(state.copyWith(busy: false, loggedIn: true));
    } on AuthException catch (e) {
      emit(state.copyWith(busy: false, error: _map(e.error)));
    } catch (_) {
      // e.g. a Keystore failure on a low-end phone: never leave the buttons disabled.
      emit(state.copyWith(busy: false, error: LoginError.unknown));
    }
  }

  Future<void> _onResend(OtpResendRequested event, Emitter<LoginState> emit) async {
    final resendAt = state.resendAt;
    if (state.busy || (resendAt != null && _now().isBefore(resendAt))) return;
    emit(state.copyWith(busy: true));
    try {
      await _auth.requestOtp(state.phone);
      emit(state.copyWith(busy: false, resendAt: _now().add(resendCooldown)));
    } on AuthException catch (e) {
      emit(state.copyWith(busy: false, error: _map(e.error)));
    } catch (_) {
      // e.g. a Keystore failure on a low-end phone: never leave the buttons disabled.
      emit(state.copyWith(busy: false, error: LoginError.unknown));
    }
  }

  static LoginError _map(AuthError error) => switch (error) {
        AuthError.wrongOtp => LoginError.wrongOtp,
        AuthError.lockedOut => LoginError.lockedOut,
        AuthError.notRegistered => LoginError.notRegistered,
        AuthError.rateLimited => LoginError.rateLimited,
        AuthError.network => LoginError.network,
        AuthError.sessionExpired || AuthError.unknown => LoginError.unknown,
      };
}
