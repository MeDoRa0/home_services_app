// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'customer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class CustomerLocalizationsEn extends CustomerLocalizations {
  CustomerLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tabHome => 'Home';

  @override
  String get tabRequests => 'My requests';

  @override
  String get tabNotifications => 'Notifications';

  @override
  String get tabAccount => 'Account';

  @override
  String get nameTitle => 'What is your name?';

  @override
  String get namePrompt =>
      'Providers see your name when you request a service.';

  @override
  String get nameLabel => 'Name';

  @override
  String get nameRequired => 'Enter your name first.';

  @override
  String get nameContinue => 'Continue';

  @override
  String get nameEditTitle => 'Edit name';

  @override
  String get nameSave => 'Save';

  @override
  String homeGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get homePrompt =>
      'Request a home service, compare offers, and choose the provider that suits you.';

  @override
  String get requestService => 'Request a service';

  @override
  String get categoriesTitle => 'Services';

  @override
  String get categoriesEmpty => 'No services are available right now';

  @override
  String get newRequestTitle => 'New request';

  @override
  String get newRequestSoon => 'Creating requests is coming soon';

  @override
  String get requestsEmpty => 'No requests yet';

  @override
  String get notificationsEmpty => 'No notifications';

  @override
  String get language => 'Language';
}
