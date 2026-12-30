import 'package:customer_app/main.dart';
import 'package:customer_app/src/l10n/customer_localizations.dart';
import 'package:customer_app/src/maps/maps_enabled.dart';
import 'package:customer_app/src/requests/arrival_window_field.dart';
import 'package:customer_app/src/requests/photo_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'package:shared/testing.dart';

final ar = lookupCustomerLocalizations(const Locale('ar'));
final sharedAr = lookupSharedLocalizations(const Locale('ar'));

const plumbing = ServiceCategory(
  id: 'category-1',
  nameAr: 'سباكة',
  nameEn: 'Plumbing',
  icon: 'plumbing',
);
const maadi = ServiceArea(id: 'area-1', nameAr: 'المعادي', nameEn: 'Maadi');
const zamalek = ServiceArea(id: 'area-2', nameAr: 'الزمالك', nameEn: 'Zamalek');
const home = SavedAddress(
  id: 'address-1',
  label: 'المنزل',
  isDefault: true,
  address: Address(
    areaId: 'area-1',
    street: 'شارع 9',
    building: '12',
    floor: '3',
  ),
);
const office = SavedAddress(
  id: 'address-2',
  label: 'الشغل',
  address: Address(areaId: 'area-2', street: 'شارع 26 يوليو', building: '5'),
);

class FakePhotoPicker implements PhotoPicker {
  List<Uint8List> gallery = const [];
  Uint8List? camera;
  bool fails = false;
  int? lastLimit;

  @override
  Future<List<Uint8List>> fromGallery({required int limit}) async {
    lastLimit = limit;
    if (fails) throw const PhotoFailure();
    return gallery;
  }

  @override
  Future<Uint8List?> fromCamera() async =>
      fails ? throw const PhotoFailure() : camera;
}

/// The app with fake repositories. By default a customer is signed in, has a
/// name, and has no saved address.
class TestApp {
  final auth = FakeAuthRepository(
    accounts: {'+201000000001': '123456'},
    isSignedIn: true,
  );
  final profiles = FakeProfileRepository(
    profile: const Profile(
      id: 'user-1',
      fullName: 'منى',
      phone: '201000000001',
    ),
  );
  final catalog = FakeCatalogRepository(
    categories: [plumbing],
    areas: [maadi, zamalek],
  );
  final addresses = FakeAddressRepository();
  final requests = FakeRequestRepository();
  final directory = FakeProviderDirectoryRepository();
  final offers = FakeOfferRepository();
  FakeNegotiationRepository negotiations = FakeNegotiationRepository();
  final bookings = FakeBookingRepository();
  final reviews = FakeReviewRepository();
  final chat = FakeChatRepository();
  final notifications = FakeNotificationRepository();
  final photos = FakePhotoPicker();

  /// 10:20 in Cairo.
  DateTime now = DateTime.utc(2026, 3, 1, 8, 20);

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    bool hasMaps = false,
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        catalogRepositoryProvider.overrideWithValue(catalog),
        addressRepositoryProvider.overrideWithValue(addresses),
        requestRepositoryProvider.overrideWithValue(requests),
        providerDirectoryRepositoryProvider.overrideWithValue(directory),
        offerRepositoryProvider.overrideWithValue(offers),
        negotiationRepositoryProvider.overrideWithValue(negotiations),
        bookingRepositoryProvider.overrideWithValue(bookings),
        reviewRepositoryProvider.overrideWithValue(reviews),
        chatRepositoryProvider.overrideWithValue(chat),
        notificationRepositoryProvider.overrideWithValue(notifications),
        photoPickerProvider.overrideWithValue(photos),
        clockProvider.overrideWithValue(() => now),
        mapsEnabledProvider.overrideWithValue(hasMaps),
        localeProvider.overrideWithBuild((_, _) => locale),
      ],
      child: const CustomerApp(
        config: AppConfig(
          supabaseUrl: 'https://example.supabase.co',
          supabasePublishableKey: 'key',
          demoCustomerPhone: '+201000000001',
          demoProviderPhone: '+201000000002',
          demoOtp: '123456',
        ),
      ),
    ),
  );
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

/// Scrolls to [finder] in the open screen and taps it.
Future<void> tapInForm(WidgetTester tester, Finder finder) async {
  // A field that was just typed in scrolls itself into view first.
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder field(String label) => find.widgetWithText(TextField, label);

/// A 360 wide screen with large text.
void useSmallPhone(WidgetTester tester) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(360, 640);
  tester.platformDispatcher.textScaleFactorTestValue = 1.5;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}
