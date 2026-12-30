import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'package:shared/testing.dart';

import 'helpers/mock_supabase.dart' show jpeg;

final _ar = lookupSharedLocalizations(const Locale('ar'));

void main() {
  late FakeChatRepository repository;
  Uint8List? picked;

  setUp(() {
    repository = FakeChatRepository();
    picked = null;
  });

  Future<void> pump(
    WidgetTester tester, {
    Widget? home,
    Locale locale = const Locale('ar'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [chatRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: buildAppTheme(AppBrand.customer),
          locale: locale,
          supportedLocales: SharedLocalizations.supportedLocales,
          localizationsDelegates: SharedLocalizations.localizationsDelegates,
          home: Scaffold(
            body:
                home ??
                ChatView(negotiationId: 'n1', pickImage: () async => picked),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final send = find.byTooltip(_ar.chatSend);
  final field = find.byType(TextField);

  testWidgets('sends a trimmed text once, and clears the field', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text(_ar.chatEmpty), findsOneWidget);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(repository.messages, isEmpty);

    await tester.enterText(field, '  أهلًا \n');
    repository.pending = Completer();
    await tester.tap(send);
    await tester.pump();
    await tester.tap(send);
    repository.pending!.complete();
    await tester.pumpAndSettle();
    expect(repository.messages.single.body, 'أهلًا');
    expect(find.text('أهلًا'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
  });

  testWidgets('a text that was not sent stays in the field', (tester) async {
    await pump(tester);
    repository.isClosed = true;
    await tester.enterText(field, 'أهلًا');
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text(_ar.errorChatClosed), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, 'أهلًا');
  });

  testWidgets('sends a picked photo, and nothing when none is picked', (
    tester,
  ) async {
    await pump(tester);
    final add = find.byTooltip(_ar.chatAddImage);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(repository.messages, isEmpty);

    picked = jpeg;
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(repository.sentImage, jpeg);
    expect(
      tester.widget<PhotoTile>(find.byType(PhotoTile)).url,
      'https://example.com/user-1/1.jpg',
    );
  });

  testWidgets('a message from the other side appears without a refresh', (
    tester,
  ) async {
    await pump(tester);
    repository.receive('وصلت');
    await tester.pumpAndSettle();
    expect(find.text('وصلت'), findsOneWidget);
  });

  testWidgets('own messages are on the end side', (tester) async {
    repository.receive('رسالته');
    await repository.send('n1', body: 'رسالتي');
    await pump(tester);
    // The end is on the left in Arabic.
    expect(
      tester.getTopLeft(find.text('رسالتي')).dx,
      lessThan(tester.getTopLeft(find.text('رسالته')).dx),
    );
  });

  testWidgets('a message has the direction of its own language', (
    tester,
  ) async {
    const directions = {
      'Are you coming?': TextDirection.ltr,
      '👍 OK!': TextDirection.ltr,
      '👍 تمام؟': TextDirection.rtl,
      '3 حنفيات AB؟': TextDirection.rtl,
      '450؟': null,
    };
    directions.keys.forEach(repository.receive);
    await pump(tester);
    for (final MapEntry(key: body, value: direction) in directions.entries) {
      expect(
        tester.widget<Text>(find.text(body)).textDirection,
        direction,
        reason: body,
      );
    }
  });

  testWidgets('older messages are loaded on demand', (tester) async {
    for (var i = 1; i <= 60; i++) {
      repository.receive('رسالة $i');
    }
    await pump(tester);
    expect(find.text('رسالة 60'), findsOneWidget);
    final older = find.text(_ar.chatOlder);
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(older, 500, scrollable: list);
    expect(find.text('رسالة 10'), findsNothing);
    await tester.ensureVisible(older);
    await tester.pumpAndSettle();
    await tester.tap(older);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('رسالة 1'),
      500,
      scrollable: list,
    );
    expect(older, findsNothing);
  });

  testWidgets('a failed load can be retried', (tester) async {
    repository
      ..receive('أهلًا')
      ..failure = const DataFailure.noConnection();
    await pump(tester);
    expect(find.text(_ar.errorNoConnection), findsOneWidget);
    repository.failure = null;
    await tester.tap(find.text(_ar.retry));
    await tester.pumpAndSettle();
    expect(find.text('أهلًا'), findsOneWidget);
  });

  testWidgets('a proposal shows who wrote it, its terms, and the actions', (
    tester,
  ) async {
    Proposal proposal({required bool isMine, int deposit = 0}) => Proposal(
      version: 1,
      isMine: isMine,
      terms: Terms(
        pricePiasters: 45050,
        arrivalAt: DateTime.utc(2026, 3, 1, 10),
        depositPiasters: deposit,
      ),
      createdAt: DateTime.utc(2026, 3, 1),
    );
    await pump(
      tester,
      home: ProposalCard(
        proposal: proposal(isMine: false, deposit: 10000),
        otherSideName: 'كريم',
        isLatest: true,
        actions: const Text('أزرار'),
      ),
    );
    const locale = Locale('ar');
    for (final text in [
      _ar.proposalFrom('كريم'),
      formatPiasters(45050, locale),
      formatCairoDateTime(DateTime.utc(2026, 3, 1, 10), locale),
      _ar.depositLabel,
      formatPiasters(10000, locale),
      'أزرار',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    await pump(
      tester,
      home: ProposalCard(
        proposal: proposal(isMine: true),
        otherSideName: 'كريم',
      ),
    );
    expect(find.text(_ar.proposalMine), findsOneWidget);
    expect(find.text(_ar.depositLabel), findsNothing);
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('fits a small phone with large text in $locale', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(360, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      repository.receive('رسالة طويلة ' * 20);
      await repository.send('n1', body: 'A long message ' * 20, image: jpeg);
      await pump(tester, locale: locale);
      await tester.enterText(field, 'نص طويل ' * 30);
      await tester.pumpAndSettle();

      await pump(
        tester,
        locale: locale,
        home: TermsSummary(
          terms: Terms(
            pricePiasters: 99999999,
            arrivalAt: DateTime.utc(2026, 12, 31, 10),
            depositPiasters: 99999999,
          ),
          cancellationFeePiasters: 99999999,
        ),
      );
    });
  }
}
