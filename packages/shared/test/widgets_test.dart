import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Locale locale = const Locale('ar'),
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(AppBrand.customer),
      locale: locale,
      supportedLocales: SharedLocalizations.supportedLocales,
      localizationsDelegates: SharedLocalizations.localizationsDelegates,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('AppButton cannot be pressed while loading', (tester) async {
    var presses = 0;
    Widget button({required bool isLoading}) => AppButton(
      label: 'Save',
      isLoading: isLoading,
      onPressed: () => presses++,
    );

    await _pump(tester, button(isLoading: true));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(AppButton));
    expect(presses, 0);

    await _pump(tester, button(isLoading: false));
    await tester.tap(find.byType(AppButton));
    expect(presses, 1);
    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('ErrorView calls retry', (tester) async {
    var retries = 0;
    await _pump(tester, ErrorView(message: 'Failed', onRetry: () => retries++));

    await tester.tap(find.text('إعادة المحاولة'));

    expect(retries, 1);
  });

  testWidgets('StarRating input returns the tapped value', (tester) async {
    final semantics = tester.ensureSemantics();
    int? rating;
    await _pump(
      tester,
      StarRating(value: 0, onChanged: (value) => rating = value),
    );

    final fourthStar = find.bySemanticsLabel('4 نجوم');
    expect(tester.getSize(fourthStar), const Size(48, 48));
    await tester.tap(fourthStar);

    expect(rating, 4);
    semantics.dispose();
  });

  testWidgets('StarRating shows half stars', (tester) async {
    await _pump(tester, const StarRating(value: 3.5));

    expect(find.byIcon(Icons.star), findsNWidgets(3));
    expect(find.byIcon(Icons.star_half), findsOneWidget);
    expect(find.byIcon(Icons.star_border), findsOneWidget);
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('components fit a 360 wide screen in $locale', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final l10n = lookupSharedLocalizations(locale);
      final longText = l10n.errorProviderBlocked;

      await _pump(
        tester,
        locale: locale,
        SingleChildScrollView(
          child: Column(
            children: [
              for (final variant in AppButtonVariant.values)
                AppButton(
                  label: longText,
                  variant: variant,
                  icon: Icons.check,
                  onPressed: () {},
                ),
              AppButton(label: longText, isLoading: true, onPressed: () {}),
              AppTextField(
                label: longText,
                hint: longText,
                errorText: longText,
              ),
              AppCard(onTap: () {}, child: Text(longText)),
              StatusBadge(label: longText, tone: StatusTone.info),
              const StarRating(value: 4.5),
              StarRating(value: 3, onChanged: (_) {}),
              StatusTimeline(
                steps: [
                  for (final state in TimelineStepState.values)
                    TimelineStep(
                      title: longText,
                      subtitle: longText,
                      state: state,
                    ),
                ],
              ),
            ],
          ),
        ),
      );
      expect(tester.takeException(), isNull);

      await _pump(
        tester,
        locale: locale,
        EmptyView(
          icon: Icons.inbox,
          title: longText,
          message: longText,
          actionLabel: longText,
          onAction: () {},
        ),
      );
      expect(tester.takeException(), isNull);

      await _pump(
        tester,
        locale: locale,
        ErrorView(message: longText, onRetry: () {}),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
