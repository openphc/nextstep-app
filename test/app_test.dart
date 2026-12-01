import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nextstep_app/core/auth/auth_repository.dart';
import 'package:nextstep_app/core/auth/fake_auth_api.dart';
import 'package:nextstep_app/core/l10n/locale_cubit.dart';
import 'package:nextstep_app/features/search/member_api.dart';
import 'package:nextstep_app/main.dart';

import 'support/memory_store.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester, {Future<String?> Function()? sms}) async {
    final store = MemoryStore();
    await tester.pumpWidget(NextStepApp(
      auth: AuthRepository(FakeAuthApi(), store),
      members: FakeMemberApi(),
      locale: LocaleCubit(store, const Locale('en')),
      loggedIn: false,
      readSmsCode: sms ?? () async => null,
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('logs in with phone and a typed OTP, then logs out', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.tap(find.text('Get OTP'));
    await tester.pump();
    expect(find.text('Enter the 6-digit OTP sent to +919876543210'), findsOneWidget);

    await tester.enterText(find.byType(TextField), FakeAuthApi.otp);
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Search for a patient'), findsOneWidget);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Get OTP'), findsOneWidget);
  });

  testWidgets('an OTP read from the SMS logs in without typing', (tester) async {
    await pumpApp(tester, sms: () async => FakeAuthApi.otp);

    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.tap(find.text('Get OTP'));
    await tester.pumpAndSettle();

    expect(find.text('Search for a patient'), findsOneWidget);
  });

  testWidgets('an unregistered number shows a clear message', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byType(TextField), '9876500000');
    await tester.tap(find.text('Get OTP'));
    await tester.pumpAndSettle();

    expect(find.textContaining('not registered'), findsOneWidget);
  });

  testWidgets('after login, typing a name finds a patient after the pause', (tester) async {
    await pumpApp(tester, sms: () async => FakeAuthApi.otp);
    await tester.enterText(find.byType(TextField), '9876543210');
    await tester.tap(find.text('Get OTP'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'pooja');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pooja Devi'), findsNothing); // still typing
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('Pooja Devi'), findsOneWidget);
    expect(find.textContaining('24 yrs · Village One · 9811100001'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '981110000');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('Kavita Yadav'), findsOneWidget);
  });

  testWidgets('the login screen switches to Hindi', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('हिंदी'));
    await tester.pumpAndSettle();

    expect(find.text('OTP भेजें'), findsOneWidget);
  });
}
