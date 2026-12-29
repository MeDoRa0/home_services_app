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
  String get requestsCurrent => 'الحالية';

  @override
  String get requestsPast => 'السابقة';

  @override
  String get requestsEmpty => 'لا توجد طلبات حالية';

  @override
  String get requestsPastEmpty => 'لا توجد طلبات سابقة';

  @override
  String get requestUnknownCategory => 'خدمة منزلية';

  @override
  String get requestStatusOpen => 'مفتوح';

  @override
  String get requestStatusBooked => 'محجوز';

  @override
  String get requestStatusCompleted => 'مكتمل';

  @override
  String get requestStatusCancelled => 'ملغي';

  @override
  String get requestStatusExpired => 'انتهى';

  @override
  String requestWindowValue(String date, String from, String to) {
    return '$date، من $from إلى $to';
  }

  @override
  String get requestDetailsTitle => 'تفاصيل الطلب';

  @override
  String get requestOpenHint =>
      'طلبك ظاهر للفنيين المناسبين. ستصلك عروضهم هنا.';

  @override
  String get requestCreatedAt => 'تاريخ الطلب';

  @override
  String get requestCancel => 'إلغاء الطلب';

  @override
  String get requestCancelReason => 'لماذا تريد إلغاء الطلب؟';

  @override
  String get requestCancelNote => 'التوضيح (اختياري)';

  @override
  String get requestCancelConfirm => 'تأكيد الإلغاء';

  @override
  String get requestCancelled => 'تم إلغاء الطلب.';

  @override
  String get cancelReasonScheduleChanged => 'تغيّرت مواعيدي';

  @override
  String get cancelReasonProblemSolved => 'تم حل المشكلة';

  @override
  String get cancelReasonFoundFaster => 'وجدت فنيًا أسرع';

  @override
  String get cancelReasonOther => 'سبب آخر';

  @override
  String get photoOpen => 'فتح الصورة';

  @override
  String get photoClose => 'إغلاق';

  @override
  String get directoryTitle => 'تصفح الفنيين';

  @override
  String get directoryEmpty => 'لا يوجد فنيون هنا بعد';

  @override
  String get directoryEmptyHint =>
      'اطلب الخدمة الآن، وسيصل طلبك لأي فني مناسب ينضم قبل موعدك.';

  @override
  String get directoryAll => 'الكل';

  @override
  String get providerTitle => 'ملف الفني';

  @override
  String get providerNew => 'جديد';

  @override
  String providerReviews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تقييم',
      many: '$count تقييمًا',
      few: '$count تقييمات',
      two: 'تقييمان',
      one: 'تقييم واحد',
      zero: 'لا توجد تقييمات بعد',
    );
    return '$_temp0';
  }

  @override
  String providerCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count طلب مكتمل',
      many: '$count طلبًا مكتملًا',
      few: '$count طلبات مكتملة',
      two: 'طلبان مكتملان',
      one: 'طلب مكتمل واحد',
      zero: 'لا توجد طلبات مكتملة بعد',
    );
    return '$_temp0';
  }

  @override
  String get providerAbout => 'نبذة';

  @override
  String get providerAreas => 'مناطق العمل';

  @override
  String get providerPortfolio => 'صور الأعمال';

  @override
  String get providerPortfolioEmpty => 'لم يضف صور أعمال بعد.';

  @override
  String get language => 'اللغة';

  @override
  String get listSeparator => '، ';

  @override
  String get keep => 'رجوع';

  @override
  String get addressesTitle => 'عناويني';

  @override
  String get addressesEmpty => 'لا توجد عناوين محفوظة';

  @override
  String get addressesEmptyHint => 'احفظ عنوانك لتطلب الخدمة أسرع.';

  @override
  String get addressAdd => 'إضافة عنوان';

  @override
  String get addressEdit => 'تعديل العنوان';

  @override
  String get addressSave => 'حفظ العنوان';

  @override
  String get addressDelete => 'حذف';

  @override
  String addressDeleteQuestion(String label) {
    return 'حذف عنوان «$label»؟';
  }

  @override
  String get addressDefault => 'العنوان الافتراضي';

  @override
  String get addressMakeDefault => 'جعله الافتراضي';

  @override
  String get addressLabel => 'اسم العنوان';

  @override
  String get addressLabelHint => 'مثل: المنزل';

  @override
  String get addressLabelRequired => 'اكتب اسمًا للعنوان.';

  @override
  String get addressArea => 'المنطقة';

  @override
  String get addressAreaRequired => 'اختر المنطقة.';

  @override
  String get addressStreet => 'الشارع';

  @override
  String get addressStreetRequired => 'اكتب اسم الشارع.';

  @override
  String get addressBuilding => 'رقم أو اسم العمارة';

  @override
  String get addressBuildingRequired => 'اكتب رقم العمارة أو اسمها.';

  @override
  String get addressFloor => 'الدور';

  @override
  String get addressApartment => 'الشقة';

  @override
  String get addressLandmark => 'علامة مميزة (اختياري)';

  @override
  String addressBuildingNumber(String value) {
    return 'عمارة $value';
  }

  @override
  String addressFloorNumber(String value) {
    return 'الدور $value';
  }

  @override
  String addressApartmentNumber(String value) {
    return 'شقة $value';
  }

  @override
  String get pinTitle => 'المكان على الخريطة';

  @override
  String get pinHint => 'اضغط على مكانك، أو اسحب العلامة لتعديله.';

  @override
  String get pinConfirm => 'تأكيد المكان';

  @override
  String get pinAdd => 'تحديد المكان على الخريطة (اختياري)';

  @override
  String get pinChange => 'تم تحديد المكان. تغييره؟';

  @override
  String get pinRemove => 'إزالة المكان';

  @override
  String get photosTitle => 'صور المشكلة';

  @override
  String photosHint(int count) {
    return 'اختياري، حتى $count صور.';
  }

  @override
  String get photoFromCamera => 'الكاميرا';

  @override
  String get photoFromGallery => 'المعرض';

  @override
  String get photoRemove => 'إزالة الصورة';

  @override
  String get photoFailed =>
      'تعذّر فتح الصورة. تأكد من السماح للتطبيق بالكاميرا والصور، أو اختر صورة أخرى.';

  @override
  String get windowFrom => 'من';

  @override
  String get windowTo => 'إلى';

  @override
  String get requestCategory => 'نوع الخدمة';

  @override
  String get requestCategoryRequired => 'اختر نوع الخدمة.';

  @override
  String get requestDescription => 'وصف المشكلة';

  @override
  String get requestDescriptionHint => 'مثل: حنفية المطبخ تسرّب الماء.';

  @override
  String get requestDescriptionRequired => 'اكتب وصفًا للمشكلة.';

  @override
  String get requestAddress => 'العنوان';

  @override
  String get requestOtherAddress => 'عنوان آخر';

  @override
  String get requestAddressNote => 'أي تعديل هنا يخص هذا الطلب فقط.';

  @override
  String get requestWindow => 'موعد وصول الفني';

  @override
  String get requestWindowOver => 'موعد الوصول فات. اختر موعدًا آخر.';

  @override
  String get requestIncomplete => 'أكمل البيانات المطلوبة أولًا.';

  @override
  String get requestSend => 'إرسال الطلب';

  @override
  String get requestSent => 'تم إرسال طلبك.';
}
