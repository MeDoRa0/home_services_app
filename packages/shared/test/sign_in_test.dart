import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'package:shared/testing.dart';

const _demo = DemoAccount(phone: '+201000000001', code: '123456');
const _typedPhone = '01012345678';
const _phone = '+201012345678';
const _code = '654321';

final _ar = lookupSharedLocalizations(const Locale('ar'));

void main() {
  late FakeAuthRepository auth;

  setUp(() {
    auth = FakeAuthRepository(
      accounts: {_demo.phone: _demo.code, _phone: _code},
    );
  });

  Future<void> pumpGate(
    WidgetTester tester, {
    DemoAccount? demoAccount = _demo,
    Locale locale = const Locale('ar'),
  }) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          localeProvider.overrideWithBuild((_, _) => locale),
        ],
        child: BytkTamamApp(
          brand: AppBrand.customer,
          title: 'Test',
          config: const AppConfig(
            supabaseUrl: 'url',
            supabasePublishableKey: 'key',
          ),
          home: AuthGate(
            appName: 'Test',
            demoAccount: demoAccount,
            child: const Scaffold(
              body: Column(children: [Text('Home'), SignOutButton()]),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> sendCodeTo(WidgetTester tester, String phone) async {
    await tester.enterText(find.byType(TextField), phone);
    await tester.tap(find.text(_ar.sendCode));
    await tester.pumpAndSettle();
  }

  testWidgets('signs in with a phone and a code, and out again', (
    tester,
  ) async {
    await pumpGate(tester);
    await sendCodeTo(tester, _typedPhone);
    expect(auth.sentTo, [_phone]);
    expect(find.text(_phone), findsOneWidget);

    // Arabic-Indic digits are converted, and the sixth one submits the code.
    await tester.enterText(find.byType(TextField), '٦٥٤٣٢١');
    await tester.pumpAndSettle();
    expect(auth.triedCodes, [_code]);
    expect(find.text('Home'), findsOneWidget);
    expect(find.byType(SignInScreen), findsNothing);

    await tester.tap(find.byTooltip(_ar.signOut));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsNothing);
    expect(find.text(_ar.sendCode), findsOneWidget);
  });

  testWidgets('a signed-in user goes straight to the app', (tester) async {
    auth.isSignedIn = true;
    await pumpGate(tester);

    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('an invalid phone shows a message and sends nothing', (
    tester,
  ) async {
    await pumpGate(tester);
    await sendCodeTo(tester, '0123');

    expect(find.text(_ar.errorPhoneInvalid), findsOneWidget);
    expect(auth.sentTo, isEmpty);
  });

  testWidgets('after a wrong code the user can try again', (tester) async {
    await pumpGate(tester);
    await sendCodeTo(tester, _typedPhone);

    await tester.enterText(find.byType(TextField), '000000');
    await tester.pumpAndSettle();
    expect(find.text(_ar.errorLoginCode), findsOneWidget);
    expect(auth.triedCodes, ['000000']);

    await tester.tap(find.text(_ar.confirmCode));
    await tester.pumpAndSettle();
    expect(auth.triedCodes, ['000000', '000000']);

    await tester.enterText(find.byType(TextField), _code);
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('the demo button signs in without the code step', (tester) async {
    auth.pending = Completer();
    await pumpGate(tester);

    await tester.tap(find.text(_ar.tryDemo));
    await tester.pump();
    expect(find.text(_ar.confirmCode), findsNothing);
    auth.pending!.complete();
    await tester.pumpAndSettle();

    expect(auth.sentTo, [_demo.phone]);
    expect(auth.triedCodes, [_demo.code]);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('the demo works while its last code is less than a minute old', (
    tester,
  ) async {
    auth.sendFailure = AuthFailureReason.tooManyAttempts;
    await pumpGate(tester);

    await tester.tap(find.text(_ar.tryDemo));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('a failing demo account does not send the user to the demo', (
    tester,
  ) async {
    auth.sendFailure = AuthFailureReason.cannotReceiveCode;
    await pumpGate(tester);

    await tester.tap(find.text(_ar.tryDemo));
    await tester.pumpAndSettle();

    expect(find.text(_ar.errorGeneric), findsOneWidget);
  });

  testWidgets('a number outside the demo gets a friendly message', (
    tester,
  ) async {
    await pumpGate(tester);
    await sendCodeTo(tester, '01112345678');

    expect(auth.sentTo, ['+201112345678']);
    expect(find.text(_ar.errorNoSmsUseDemo), findsOneWidget);
  });

  testWidgets('without a demo account nothing mentions the demo button', (
    tester,
  ) async {
    await pumpGate(tester, demoAccount: null);
    await sendCodeTo(tester, '01112345678');

    expect(find.text(_ar.errorNoSms), findsOneWidget);
    expect(find.textContaining(_ar.tryDemo), findsNothing);
  });

  testWidgets('a running request disables every action', (tester) async {
    auth.pending = Completer();
    await pumpGate(tester);
    await tester.enterText(find.byType(TextField), _typedPhone);

    // Both taps come before the screen rebuilds.
    await tester.tap(find.text(_ar.sendCode));
    await tester.tap(find.text(_ar.sendCode));
    await tester.pump();
    await tester.tap(find.text(_ar.sendCode));
    await tester.tap(find.text(_ar.tryDemo));
    await tester.tap(find.byType(LanguageToggle));
    await tester.pump();
    expect(auth.sentTo, [_phone]);
    expect(find.text(_ar.tryDemo), findsOneWidget);

    auth.pending!.complete();
    await tester.pumpAndSettle();

    // The same holds for the code step, including the back button.
    auth.pending = Completer();
    await tester.enterText(find.byType(TextField), _code);
    await tester.pump();
    await tester.tap(find.text(_ar.confirmCode));
    await tester.tap(find.text(_ar.changePhone));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(auth.triedCodes, [_code]);
    expect(find.text(_ar.confirmCode), findsOneWidget);

    auth.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('resend waits for the countdown', (tester) async {
    await pumpGate(tester);
    await sendCodeTo(tester, _typedPhone);

    await tester.pump(const Duration(seconds: 59));
    await tester.tap(find.text(_ar.resendCodeIn('0:01')));
    await tester.pump();
    expect(auth.sentTo, hasLength(1));

    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text(_ar.resendCode));
    await tester.pump();
    expect(auth.sentTo, [_phone, _phone]);
    expect(find.text(_ar.resendCodeIn('1:00')), findsOneWidget);
  });

  testWidgets('back and "change number" return to the typed phone', (
    tester,
  ) async {
    await pumpGate(tester);
    final goBack = [
      () => tester.binding.handlePopRoute(),
      () => tester.tap(find.text(_ar.changePhone)),
    ];
    for (final action in goBack) {
      await sendCodeTo(tester, _typedPhone);
      expect(find.text(_ar.confirmCode), findsOneWidget);

      await action();
      await tester.pumpAndSettle();
      expect(find.text(_ar.confirmCode), findsNothing);
      expect(find.text(_typedPhone), findsOneWidget);
    }
  });

  testWidgets('leaving the screen during a request is safe', (tester) async {
    auth.pending = Completer();
    await pumpGate(tester);
    await tester.tap(find.text(_ar.tryDemo));
    await tester.pump();

    await tester.pumpWidget(const SizedBox());
    auth.pending!.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(auth.triedCodes, isEmpty);
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    for (final keyboardHeight in [0.0, 300.0]) {
      testWidgets('both steps fit 360x640 in $locale with a '
          '$keyboardHeight high keyboard', (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
        addTearDown(tester.view.reset);
        final l10n = lookupSharedLocalizations(locale);
        await pumpGate(tester, locale: locale);

        Future<void> tapVisible(String label) async {
          await tester.ensureVisible(find.text(label));
          await tester.pumpAndSettle();
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }

        // The longest message of the phone step.
        await tester.enterText(find.byType(TextField), '01112345678');
        await tapVisible(l10n.sendCode);
        expect(find.text(l10n.errorNoSmsUseDemo), findsOneWidget);

        await tester.enterText(find.byType(TextField), _typedPhone);
        await tapVisible(l10n.sendCode);
        await tester.enterText(find.byType(TextField), '000000');
        await tester.pumpAndSettle();
        expect(find.text(l10n.errorLoginCode), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tapVisible(l10n.changePhone);
        expect(find.text(l10n.sendCode), findsOneWidget);
      });
    }
  }
}
