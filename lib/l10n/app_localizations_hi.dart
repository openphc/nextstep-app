// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'Next Step';

  @override
  String get phoneLabel => 'मोबाइल नंबर';

  @override
  String get phoneHint => '10 अंकों का मोबाइल नंबर';

  @override
  String get getOtp => 'OTP भेजें';

  @override
  String get otpLabel => 'OTP';

  @override
  String otpSentTo(String phone) {
    return '$phone पर भेजा गया 6 अंकों का OTP डालें';
  }

  @override
  String get logIn => 'लॉग इन करें';

  @override
  String get resendOtp => 'OTP फिर से भेजें';

  @override
  String resendOtpIn(int seconds) {
    return '$seconds सेकंड में OTP फिर से भेजें';
  }

  @override
  String get changeNumber => 'नंबर बदलें';

  @override
  String get errorInvalidPhone => 'सही 10 अंकों का मोबाइल नंबर डालें।';

  @override
  String get errorInvalidOtp => '6 अंकों का OTP डालें।';

  @override
  String get errorWrongOtp => 'गलत OTP। कृपया फिर से कोशिश करें।';

  @override
  String get errorLockedOut =>
      'बहुत बार गलत OTP डाला गया। कृपया कुछ देर बाद कोशिश करें।';

  @override
  String get errorNotRegistered =>
      'यह नंबर रजिस्टर नहीं है या बंद है। कृपया अपने सुपरवाइज़र से संपर्क करें।';

  @override
  String get errorRateLimited =>
      'बहुत ज़्यादा OTP माँगे गए। कृपया थोड़ी देर बाद कोशिश करें।';

  @override
  String get errorNetwork =>
      'इंटरनेट कनेक्शन नहीं है। कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get errorSessionExpired =>
      'आपका सेशन खत्म हो गया है। कृपया फिर से लॉग इन करें।';

  @override
  String get errorUnknown => 'कुछ गलत हो गया। कृपया फिर से कोशिश करें।';

  @override
  String get logOut => 'लॉग आउट';

  @override
  String get searchLabel => 'मरीज़ खोजें';

  @override
  String get searchHint => 'नाम या मोबाइल नंबर';

  @override
  String get searchIntro =>
      'नाम के कम से कम 3 अक्षर, या मोबाइल नंबर के शुरू के अंक लिखें।';

  @override
  String get searchTooShort => 'कम से कम 3 अक्षर या अंक लिखें।';

  @override
  String get searchMixedInput =>
      'नाम से या मोबाइल नंबर से खोजें, दोनों एक साथ नहीं।';

  @override
  String get searchNoResults =>
      'कोई मरीज़ नहीं मिला। नाम की स्पेलिंग जाँचें या मोबाइल नंबर से खोजें।';

  @override
  String ageYears(int years) {
    return '$years वर्ष';
  }

  @override
  String relative(String name) {
    return 'रिश्तेदार: $name';
  }
}
