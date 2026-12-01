import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_auth/smart_auth.dart';

import '../../core/auth/auth_repository.dart';
import '../../core/l10n/locale_cubit.dart';
import '../../l10n/app_localizations.dart';
import 'indian_mobile_formatter.dart';
import 'login_bloc.dart';

/// Waits for the OTP SMS and returns the code, or null if none was read.
typedef SmsCodeReader = Future<String?> Function();

/// Android SMS User Consent API: the user taps "Allow" once, no app hash needed in the SMS.
// shortcut: reads any 6-digit SMS the user allows; pass senderPhoneNumber once the DLT sender is known (OPHC-87).
Future<String?> readOtpWithUserConsent() async {
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  final result = await SmartAuth.instance.getSmsWithUserConsentApi(matcher: r'\d{6}');
  return result.data?.code;
}

class LoginPage extends StatelessWidget {
  const LoginPage({
    super.key,
    required this.auth,
    required this.onLoggedIn,
    this.readSmsCode = readOtpWithUserConsent,
  });

  final AuthRepository auth;
  final VoidCallback onLoggedIn;
  final SmsCodeReader readSmsCode;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => LoginBloc(auth),
        child: BlocListener<LoginBloc, LoginState>(
          listenWhen: (a, b) => !a.loggedIn && b.loggedIn,
          listener: (_, _) => onLoggedIn(),
          child: _LoginView(readSmsCode: readSmsCode),
        ),
      );
}

class _LoginView extends StatefulWidget {
  const _LoginView({required this.readSmsCode});

  final SmsCodeReader readSmsCode;

  @override
  State<_LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<_LoginView> {
  final _phone = TextEditingController();
  final _otp = TextEditingController();

  /// Each OTP request arms a new SMS read; results from an older one are ignored.
  var _smsGeneration = 0;

  @override
  void dispose() {
    _smsGeneration++;
    if (defaultTargetPlatform == TargetPlatform.android) {
      SmartAuth.instance.removeUserConsentApiListener();
    }
    _phone.dispose();
    _otp.dispose();
    super.dispose();
  }

  /// Runs when an OTP was (re)sent or the user went back to the phone step.
  void _onOtpRequested(BuildContext context, LoginState state) {
    final generation = ++_smsGeneration;
    if (state.step != LoginStep.otp) return;
    _otp.clear();
    final bloc = context.read<LoginBloc>();
    widget.readSmsCode().then((code) {
      if (!mounted || code == null || generation != _smsGeneration) return;
      _otp.text = code;
      bloc.add(OtpSubmitted(code));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<LoginBloc, LoginState>(
      listenWhen: (a, b) => a.step != b.step || a.resendAt != b.resendAt,
      listener: _onOtpRequested,
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(l10n.appTitle)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const _LanguageSwitch(),
              const SizedBox(height: 32),
              if (state.step == LoginStep.phone) ..._phoneStep(context, l10n, state),
              if (state.step == LoginStep.otp) ..._otpStep(context, l10n, state),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _phoneStep(BuildContext context, AppLocalizations l10n, LoginState state) => [
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          inputFormatters: const [IndianMobileFormatter()],
          enabled: !state.busy,
          decoration: InputDecoration(
            labelText: l10n.phoneLabel,
            hintText: l10n.phoneHint,
            prefixText: '+91 ',
            errorText: _message(l10n, state.error),
            errorMaxLines: 3,
          ),
          onSubmitted: (value) => context.read<LoginBloc>().add(PhoneSubmitted(value)),
        ),
        const SizedBox(height: 16),
        _PrimaryButton(
          label: l10n.getOtp,
          busy: state.busy,
          onPressed: () => context.read<LoginBloc>().add(PhoneSubmitted(_phone.text)),
        ),
      ];

  List<Widget> _otpStep(BuildContext context, AppLocalizations l10n, LoginState state) {
    final bloc = context.read<LoginBloc>();
    return [
      Text(l10n.otpSentTo(state.phone), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 16),
      TextField(
        controller: _otp,
        keyboardType: TextInputType.number,
        autofillHints: const [AutofillHints.oneTimeCode],
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        maxLength: 6,
        enabled: !state.busy,
        decoration: InputDecoration(
          labelText: l10n.otpLabel,
          errorText: _message(l10n, state.error),
          errorMaxLines: 3,
        ),
        onSubmitted: (value) => bloc.add(OtpSubmitted(value)),
      ),
      const SizedBox(height: 16),
      _PrimaryButton(
        label: l10n.logIn,
        busy: state.busy,
        onPressed: () => bloc.add(OtpSubmitted(_otp.text)),
      ),
      const SizedBox(height: 8),
      _ResendButton(
        resendAt: state.resendAt,
        busy: state.busy,
        onPressed: () => bloc.add(const OtpResendRequested()),
      ),
      TextButton(
        onPressed: state.busy ? null : () => bloc.add(const ChangeNumberRequested()),
        child: Text(l10n.changeNumber),
      ),
    ];
  }

  static String? _message(AppLocalizations l10n, LoginError? error) => switch (error) {
        null => null,
        LoginError.invalidPhone => l10n.errorInvalidPhone,
        LoginError.invalidOtp => l10n.errorInvalidOtp,
        LoginError.wrongOtp => l10n.errorWrongOtp,
        LoginError.lockedOut => l10n.errorLockedOut,
        LoginError.notRegistered => l10n.errorNotRegistered,
        LoginError.rateLimited => l10n.errorRateLimited,
        LoginError.network => l10n.errorNetwork,
        LoginError.unknown => l10n.errorUnknown,
      };
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.busy, required this.onPressed});

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: busy ? null : onPressed,
        child: busy
            ? SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 3, semanticsLabel: label),
              )
            : Text(label),
      );
}

/// Counts down to [resendAt]; only this widget rebuilds each second, and only until zero.
class _ResendButton extends StatefulWidget {
  const _ResendButton({required this.resendAt, required this.busy, required this.onPressed});

  final DateTime? resendAt;
  final bool busy;
  final VoidCallback onPressed;

  @override
  State<_ResendButton> createState() => _ResendButtonState();
}

class _ResendButtonState extends State<_ResendButton> {
  Timer? _timer;

  int get _secondsLeft {
    final at = widget.resendAt;
    if (at == null) return 0;
    final ms = at.difference(DateTime.now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(_ResendButton old) {
    super.didUpdateWidget(old);
    if (old.resendAt != widget.resendAt) _start();
  }

  void _start() {
    _timer?.cancel();
    if (_secondsLeft == 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft == 0) t.cancel();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wait = _secondsLeft;
    return TextButton(
      style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: widget.busy || wait > 0 ? null : widget.onPressed,
      child: Text(wait > 0 ? l10n.resendOtpIn(wait) : l10n.resendOtp),
    );
  }
}

/// Shown before login because the role (and so the default language) is unknown until then.
class _LanguageSwitch extends StatelessWidget {
  const _LanguageSwitch();

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<LocaleCubit>();
    return SegmentedButton<String>(
      style: const ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(0, 48))),
      segments: const [
        ButtonSegment(value: 'en', label: Text('English', locale: Locale('en'))),
        ButtonSegment(value: 'hi', label: Text('हिंदी', locale: Locale('hi'))),
      ],
      selected: {cubit.state.languageCode},
      onSelectionChanged: (s) => cubit.select(Locale(s.first)),
    );
  }
}
