import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'core/auth/auth_api.dart';
import 'core/auth/auth_repository.dart';
import 'core/auth/fake_auth_api.dart';
import 'core/auth/http_auth_api.dart';
import 'core/l10n/locale_cubit.dart';
import 'core/storage/key_value_store.dart';
import 'features/home/home_page.dart';
import 'features/search/member_api.dart';
import 'features/login/login_page.dart';
import 'l10n/app_localizations.dart';

// shortcut: set at build time (--dart-define=API_BASE_URL=...); moves to remote config with Firebase (OPHC-104).
const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SecureKeyValueStore();
  final auth = AuthRepository(_authApi(), store);
  final members = _apiBaseUrl.isEmpty ? FakeMemberApi() : HttpMemberApi(_apiBaseUrl, auth);
  var loggedIn = false;
  var locale = const Locale('en');
  try {
    loggedIn = await auth.hasSession();
    locale = await LocaleCubit.load(store);
  } catch (_) {
    // Unreadable secure storage (Keystore reset, restored data): start clean at login.
    await const FlutterSecureStorage().deleteAll().catchError((_) {});
  }
  runApp(NextStepApp(auth: auth, members: members, locale: LocaleCubit(store, locale), loggedIn: loggedIn));
}

AuthApi _authApi() {
  if (_apiBaseUrl.isNotEmpty) return HttpAuthApi(_apiBaseUrl);
  // The fake accepts a fixed OTP: only ever in debug builds.
  if (!kDebugMode) throw StateError('Release and profile builds need --dart-define=API_BASE_URL');
  return FakeAuthApi();
}

class NextStepApp extends StatefulWidget {
  const NextStepApp({
    super.key,
    required this.auth,
    required this.members,
    required this.locale,
    required this.loggedIn,
    this.readSmsCode = readOtpWithUserConsent,
  });

  final AuthRepository auth;
  final MemberApi members;
  final LocaleCubit locale;
  final bool loggedIn;
  final SmsCodeReader readSmsCode;

  @override
  State<NextStepApp> createState() => _NextStepAppState();
}

class _NextStepAppState extends State<NextStepApp> {
  late bool _loggedIn = widget.loggedIn;

  Future<void> _logout() async {
    if (!_loggedIn) return; // a button tap and an ended session can both ask at once
    await widget.auth.logout();
    setState(() => _loggedIn = false);
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
        value: widget.locale,
        child: BlocBuilder<LocaleCubit, Locale>(
          builder: (context, locale) => MaterialApp(
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            // Not AppLocalizations.localizationsDelegates: gen-l10n still lists the pre-3.47
            // Material/Cupertino delegates, which material_ui widgets do not see (Hindi crashed).
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            theme: ThemeData(colorSchemeSeed: Colors.teal),
            home: _loggedIn
                ? HomePage(members: widget.members, onLogout: _logout)
                : LoginPage(
                    auth: widget.auth,
                    readSmsCode: widget.readSmsCode,
                    onLoggedIn: () => setState(() => _loggedIn = true),
                  ),
          ),
        ),
      );
}
