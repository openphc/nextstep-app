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
  String get logOut => 'Log out';

  @override
  String get searchLabel => 'Search for a patient';

  @override
  String get searchHint => 'Name or mobile number';

  @override
  String get searchIntro =>
      'Type at least 3 letters of a name, or the first digits of a mobile number.';

  @override
  String get searchTooShort => 'Type at least 3 letters or digits.';

  @override
  String get searchMixedInput =>
      'Search by a name or by a mobile number, not both.';

  @override
  String get searchNoResults =>
      'No patient found. Check the spelling or try the mobile number.';

  @override
  String ageYears(int years) {
    return '$years yrs';
  }

  @override
  String relative(String name) {
    return 'Relative: $name';
  }
}
