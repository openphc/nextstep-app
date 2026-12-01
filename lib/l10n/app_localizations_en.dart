// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Next Step';

  @override
  String get phoneLabel => 'Mobile number';

  @override
  String get phoneHint => '10-digit mobile number';

  @override
  String get getOtp => 'Get OTP';

  @override
  String get otpLabel => 'OTP';

  @override
  String otpSentTo(String phone) {
    return 'Enter the 6-digit OTP sent to $phone';
  }

  @override
  String get logIn => 'Log in';

  @override
  String get resendOtp => 'Resend OTP';

  @override
  String resendOtpIn(int seconds) {
    return 'Resend OTP in $seconds s';
  }

  @override
  String get changeNumber => 'Change number';

  @override
  String get errorInvalidPhone => 'Enter a valid 10-digit mobile number.';

  @override
  String get errorInvalidOtp => 'Enter the 6-digit OTP.';

  @override
  String get errorWrongOtp => 'Wrong OTP. Please try again.';

  @override
  String get errorLockedOut =>
      'Too many wrong attempts. Please try again later.';

  @override
  String get errorNotRegistered =>
      'This number is not registered or is inactive. Please contact your supervisor.';

  @override
  String get errorRateLimited =>
      'Too many OTP requests. Please wait a little and try again.';

  @override
  String get errorNetwork =>
      'No internet connection. Check your connection and try again.';

  @override
  String get errorSessionExpired =>
      'Your session has ended. Please log in again.';

  @override
  String get errorUnknown => 'Something went wrong. Please try again.';

  @override
  String get loggedIn => 'You are logged in.';

  @override
  String get logOut => 'Log out';
}
