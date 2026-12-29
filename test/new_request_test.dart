import 'dart:async';
import 'dart:typed_data';

import 'package:customer_app/src/home/categories.dart';
import 'package:customer_app/src/l10n/customer_localizations.dart';
import 'package:customer_app/src/requests/arrival_window.dart';
import 'package:customer_app/src/requests/photo_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import 'helpers/test_app.dart';

final _photo = image.encodeJpg(image.Image(width: 4, height: 4));

void main() {
  late TestApp app;
  setUp(() => app = TestApp());

  final send = find.text(ar.requestSend);

  Future<void> openForm(WidgetTester tester) async {
    await app.pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('سباكة'));
    await tester.pumpAndSettle();
    expect(find.text(ar.newRequestTitle), findsOneWidget);
  }

  Future<void> chooseFrom(
    WidgetTester tester,
    String label,
    String option,
  ) async {
    await tapInForm(
      tester,
      find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate(
          (widget) => widget is DropdownButtonFormField,
        ),
      ),
    );
    await tester.ensureVisible(find.text(option).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a default address needs only a description, on one screen', (
    tester,
  ) async {
    app.addresses.addresses.addAll([home, office]);
    await openForm(tester);
    await tester.enterText(field(ar.requestDescription), ' حنفية بتسرب ');
    await tapInForm(tester, send);

    expect(find.text(ar.newRequestTitle), findsNothing);
    expect(find.text(ar.requestSent), findsOneWidget);
    final sent = app.requests.requests.single;
    expect(sent.request.categoryId, plumbing.id);
    expect(sent.request.description, 'حنفية بتسرب');
    expect(sent.address.toJson(), home.address.toJson());
    // The next full hours after 10:20 in Cairo, which is UTC+2 then.
    expect(sent.request.windowStart, DateTime.utc(2026, 3, 1, 9));
    expect(sent.request.windowEnd, DateTime.utc(2026, 3, 1, 11));
  });

  testWidgets('changing the address here leaves the saved one alone', (
    tester,
  ) async {
    app.addresses.addresses.addAll([home, office]);
    await openForm(tester);
    await tester.enterText(field(ar.requestDescription), 'حنفية');
    await tester.ensureVisible(field(ar.addressStreet));
    await tester.enterText(field(ar.addressStreet), 'شارع 10');
    await tapInForm(tester, send);

    expect(app.requests.requests.single.address.street, 'شارع 10');
    expect(app.addresses.addresses.first.address.street, 'شارع 9');
  });

  testWidgets('another saved address, or none, refills the fields', (
    tester,
  ) async {
    app.addresses.addresses.addAll([home, office]);
    await openForm(tester);
    expect(find.text('شارع 9'), findsOneWidget);

    await tapInForm(tester, find.text(office.label));
    expect(find.text('شارع 26 يوليو'), findsOneWidget);
    expect(find.text(zamalek.nameAr), findsOneWidget);

    await tapInForm(tester, find.text(ar.requestOtherAddress));
    expect(find.text('شارع 26 يوليو'), findsNothing);
    expect(find.text(zamalek.nameAr), findsNothing);
  });

  testWidgets('missing details are named, and nothing is sent', (tester) async {
    await app.pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text(ar.requestService));
    await tester.pumpAndSettle();
    await tapInForm(tester, send);

    for (final message in [
      ar.requestCategoryRequired,
      ar.requestDescriptionRequired,
      ar.addressAreaRequired,
      ar.addressStreetRequired,
      ar.addressBuildingRequired,
      ar.requestIncomplete,
    ]) {
      expect(find.text(message), findsOneWidget, reason: message);
    }
    expect(app.requests.requests, isEmpty);
    // The first missing detail is on the screen.
    expect(find.text(ar.requestCategoryRequired).hitTestable(), findsOneWidget);

    await chooseFrom(tester, ar.requestCategory, 'سباكة');
    await tester.enterText(field(ar.requestDescription), 'حنفية');
    await tester.pump();
    expect(find.text(ar.requestDescriptionRequired), findsNothing);
    await chooseFrom(tester, ar.addressArea, 'الزمالك');
    await tester.enterText(field(ar.addressStreet), 'شارع 9');
    expect(find.text(ar.requestIncomplete), findsOneWidget);
    await tester.enterText(field(ar.addressBuilding), '12');
    await tester.pump();
    expect(find.text(ar.addressStreetRequired), findsNothing);
    expect(find.text(ar.requestIncomplete), findsNothing);
    await tapInForm(tester, send);
    expect(app.requests.requests.single.address.areaId, zamalek.id);
  });

  testWidgets('a window that ends while the form is open is refused', (
    tester,
  ) async {
    app.addresses.addresses.add(home);
    await openForm(tester);
    await tester.enterText(field(ar.requestDescription), 'حنفية');
    app.now = DateTime.utc(2026, 3, 1, 11);
    await tapInForm(tester, send);
    expect(find.text(ar.requestWindowOver), findsOneWidget);
    expect(app.requests.requests, isEmpty);
  });

  testWidgets('the end moves when the start passes it', (tester) async {
    app.addresses.addresses.add(home);
    await openForm(tester);
    await tester.enterText(field(ar.requestDescription), 'حنفية');
    const locale = Locale('ar');
    await chooseFrom(
      tester,
      ar.windowFrom,
      formatCairoTime(DateTime.utc(2026, 3, 1, 18), locale),
    );
    await tapInForm(tester, send);
    final request = app.requests.requests.single.request;
    expect(request.windowStart, DateTime.utc(2026, 3, 1, 18));
    expect(request.windowEnd, DateTime.utc(2026, 3, 1, 20));
  });

  testWidgets('another day is chosen without a jump to the typed field', (
    tester,
  ) async {
    app.addresses.addresses.add(home);
    await openForm(tester);
    await tester.enterText(field(ar.requestDescription), 'حنفية');
    await tapInForm(
      tester,
      find.text(
        formatCairoDate(DateTime.utc(2026, 3, 1, 9), const Locale('ar')),
      ),
    );
    await tester.tap(find.text('5'));
    await tester.tap(find.text('حسنًا'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);

    await tapInForm(tester, send);
    expect(
      app.requests.requests.single.request.windowStart,
      DateTime.utc(2026, 3, 5, 9),
    );
  });

  testWidgets('it is sent once, and a failure keeps the form', (tester) async {
    app.addresses.addresses.add(home);
    await openForm(tester);
    await tester.enterText(field(ar.requestDescription), 'حنفية');

    app.requests.pending = Completer();
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pump();
    final button = tester.widget<FilledButton>(
      find.ancestor(of: send, matching: find.byType(FilledButton)),
    );
    expect(button.onPressed, isNull);

    app.requests.failure = const DataFailure.noConnection();
    app.requests.pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
    expect(find.text('حنفية'), findsOneWidget);

    app.requests.failure = null;
    await tapInForm(tester, send);
    expect(app.requests.requests, hasLength(1));
  });

  testWidgets('photos are added, removed, and limited to five', (tester) async {
    app.addresses.addresses.add(home);
    app.photos
      ..camera = _photo
      ..gallery = [_photo, _photo, _photo, _photo];
    await openForm(tester);
    await tester.enterText(field(ar.requestDescription), 'حنفية');
    final remove = find.byTooltip(ar.photoRemove);

    await tapInForm(tester, find.text(ar.photoFromCamera));
    expect(remove, findsOneWidget);
    await tapInForm(tester, find.text(ar.photoFromGallery));
    expect(app.photos.lastLimit, 4);
    expect(remove, findsNWidgets(5));
    final gallery = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text(ar.photoFromGallery),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(gallery.onPressed, isNull);

    await tapInForm(tester, remove.first);
    expect(remove, findsNWidgets(4));
    await tapInForm(tester, send);
    expect(app.requests.createdImages, hasLength(4));
  });

  testWidgets('a photo that cannot be opened is explained', (tester) async {
    app.photos.fails = true;
    await openForm(tester);
    await tapInForm(tester, find.text(ar.photoFromCamera));
    expect(find.text(ar.photoFailed), findsOneWidget);
  });

  testWidgets('says why the form cannot load, and tries again', (tester) async {
    app.addresses.failure = const DataFailure.noConnection();
    await openForm(tester);
    expect(find.text(sharedAr.errorNoConnection), findsOneWidget);
    app.addresses.failure = null;
    await tester.tap(find.text(sharedAr.retry));
    await tester.pumpAndSettle();
    expect(send, findsOneWidget);
  });

  testWidgets('the map button needs a key', (tester) async {
    await openForm(tester);
    expect(find.text(ar.pinAdd), findsNothing);
  });

  testWidgets('with a key a chosen pin can be removed', (tester) async {
    app.addresses.addresses.add(
      const SavedAddress(
        id: 'address-3',
        label: 'البيت',
        isDefault: true,
        address: Address(
          areaId: 'area-1',
          street: 'شارع 9',
          building: '12',
          pin: (lat: 30, lng: 31),
        ),
      ),
    );
    await app.pump(tester, hasMaps: true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('سباكة'));
    await tester.pumpAndSettle();
    expect(find.text(ar.pinChange), findsOneWidget);
    await tapInForm(tester, find.byTooltip(ar.pinRemove));
    expect(find.text(ar.pinAdd), findsOneWidget);
  });

  for (final locale in SharedLocalizations.supportedLocales) {
    testWidgets('the form fits a small phone in $locale', (tester) async {
      useSmallPhone(tester);
      app.addresses.addresses.addAll([home, office]);
      app.photos.camera = _photo;
      final l10n = lookupCustomerLocalizations(locale);
      await app.pump(tester, locale: locale, hasMaps: true);
      await tester.pumpAndSettle();
      await tester.tap(find.text(plumbing.nameIn(locale)));
      await tester.pumpAndSettle();
      await tapInForm(tester, find.text(l10n.photoFromCamera));
      await tapInForm(tester, find.text(l10n.requestOtherAddress));
      await tapInForm(tester, find.text(l10n.requestSend));
      expect(find.text(l10n.requestIncomplete), findsOneWidget);
    });
  }

  group('ArrivalWindow', () {
    // Cairo is UTC+2 on these days.
    DateTime cairo(int hour, [int minute = 0]) =>
        DateTime.utc(2026, 3, 1, hour - 2, minute);
    final today = DateTime.utc(2026, 3, 1);
    final tomorrow = DateTime.utc(2026, 3, 2);
    (DateTime, int, int) parts(ArrivalWindow window) =>
        (window.day, window.startHour, window.endHour);

    test('starts at the next full hour, or tomorrow late at night', () {
      expect(parts(ArrivalWindow.next(cairo(3))), (today, 7, 9));
      expect(parts(ArrivalWindow.next(cairo(10, 59))), (today, 11, 13));
      expect(parts(ArrivalWindow.next(cairo(21, 30))), (today, 22, 24));
      expect(parts(ArrivalWindow.next(cairo(22))), (tomorrow, 10, 12));
      // Already the next day in Cairo.
      expect(parts(ArrivalWindow.next(cairo(24, 30))), (tomorrow, 7, 9));
    });

    test('hour 24 is midnight', () {
      final window = ArrivalWindow(day: today, startHour: 22, endHour: 24);
      expect(window.end, DateTime.utc(2026, 3, 1, 22));
      expect(window.isOver(cairo(23, 59)), isFalse);
      expect(window.isOver(cairo(24)), isTrue);
    });

    test('follows daylight saving time', () {
      final summer = ArrivalWindow(
        day: DateTime.utc(2026, 7, 1),
        startHour: 10,
        endHour: 12,
      );
      expect(summer.start, DateTime.utc(2026, 7, 1, 7));
    });

    test('never ends before it starts', () {
      final window = ArrivalWindow(day: today, startHour: 10, endHour: 12);
      expect(parts(window.withStart(11)), (today, 11, 12));
      expect(parts(window.withStart(12)), (today, 12, 14));
      expect(parts(window.withStart(23)), (today, 23, 24));
      expect(window.endHours.first, 11);
      expect(window.endHours.last, 24);
    });

    test('offers only hours that have not passed today', () {
      expect(ArrivalWindow.startHours(today, cairo(15, 30)).first, 15);
      expect(ArrivalWindow.startHours(tomorrow, cairo(15, 30)).first, 7);
      final early = ArrivalWindow(day: tomorrow, startHour: 8, endHour: 10);
      expect(parts(early.withDay(today, cairo(15, 30))), (today, 15, 17));
    });
  });

  group('toJpeg', () {
    test('keeps a JPEG as it is', () {
      expect(toJpeg(_photo), same(_photo));
    });

    test('puts a transparent PNG on white', () {
      final png = image.encodePng(
        image.Image(width: 8, height: 8, numChannels: 4),
      );
      final jpeg = toJpeg(png)!;
      expect(jpeg.take(3), [0xFF, 0xD8, 0xFF]);
      expect(image.decodeJpg(jpeg)!.getPixel(4, 4).r, greaterThan(250));
    });

    test('is null for a file that is not a picture', () {
      expect(toJpeg(Uint8List.fromList([1, 2, 3, 4])), isNull);
      expect(toJpeg(Uint8List(0)), isNull);
    });
  });

  test('every category of the database has its own icon', () {
    const names = [
      'plumbing',
      'electrical',
      'painting',
      'cleaning',
      'carpentry',
      'air_conditioning',
      'appliances',
    ];
    expect({for (final name in names) categoryIcon(name)}, hasLength(7));
  });
}
