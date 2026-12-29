// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'customer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class CustomerLocalizationsAr extends CustomerLocalizations {
  CustomerLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get tabHome => 'الرئيسية';

  @override
  String get tabRequests => 'طلباتي';

  @override
  String get tabNotifications => 'الإشعارات';

  @override
  String get tabAccount => 'حسابي';

  @override
  String get nameTitle => 'ما اسمك؟';

  @override
  String get namePrompt => 'يظهر اسمك للفني عندما تطلب خدمة.';

  @override
  String get nameLabel => 'الاسم';

  @override
  String get nameRequired => 'اكتب اسمك أولًا.';

  @override
  String get nameContinue => 'متابعة';

  @override
  String get nameEditTitle => 'تعديل الاسم';

  @override
  String get nameSave => 'حفظ';

  @override
  String homeGreeting(String name) {
    return 'أهلًا، $name';
  }

  @override
  String get homePrompt =>
      'اطلب خدمة منزلية، وقارن عروض الفنيين واختر الأنسب لك.';

  @override
  String get requestService => 'اطلب خدمة';

  @override
  String get categoriesTitle => 'الخدمات';

  @override
  String get categoriesEmpty => 'لا توجد خدمات متاحة الآن';

  @override
  String get newRequestTitle => 'طلب جديد';

  @override
  String get newRequestSoon => 'إنشاء الطلبات سيتاح قريبًا';

  @override
  String get requestsEmpty => 'لا توجد طلبات بعد';

  @override
  String get notificationsEmpty => 'لا توجد إشعارات';

  @override
  String get language => 'اللغة';
}
