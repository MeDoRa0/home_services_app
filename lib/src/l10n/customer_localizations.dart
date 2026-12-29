import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'customer_localizations_ar.dart';
import 'customer_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of CustomerLocalizations
/// returned by `CustomerLocalizations.of(context)`.
///
/// Applications need to include `CustomerLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/customer_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: CustomerLocalizations.localizationsDelegates,
///   supportedLocales: CustomerLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the CustomerLocalizations.supportedLocales
/// property.
abstract class CustomerLocalizations {
  CustomerLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static CustomerLocalizations of(BuildContext context) {
    return Localizations.of<CustomerLocalizations>(
      context,
      CustomerLocalizations,
    )!;
  }

  static const LocalizationsDelegate<CustomerLocalizations> delegate =
      _CustomerLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @tabHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get tabHome;

  /// No description provided for @tabRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get tabRequests;

  /// No description provided for @tabNotifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get tabNotifications;

  /// No description provided for @tabAccount.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get tabAccount;

  /// No description provided for @nameTitle.
  ///
  /// In ar, this message translates to:
  /// **'ما اسمك؟'**
  String get nameTitle;

  /// No description provided for @namePrompt.
  ///
  /// In ar, this message translates to:
  /// **'يظهر اسمك للفني عندما تطلب خدمة.'**
  String get namePrompt;

  /// No description provided for @nameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get nameLabel;

  /// No description provided for @nameRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمك أولًا.'**
  String get nameRequired;

  /// No description provided for @nameContinue.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get nameContinue;

  /// No description provided for @nameEditTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الاسم'**
  String get nameEditTitle;

  /// No description provided for @nameSave.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get nameSave;

  /// No description provided for @homeGreeting.
  ///
  /// In ar, this message translates to:
  /// **'أهلًا، {name}'**
  String homeGreeting(String name);

  /// No description provided for @homePrompt.
  ///
  /// In ar, this message translates to:
  /// **'اطلب خدمة منزلية، وقارن عروض الفنيين واختر الأنسب لك.'**
  String get homePrompt;

  /// No description provided for @requestService.
  ///
  /// In ar, this message translates to:
  /// **'اطلب خدمة'**
  String get requestService;

  /// No description provided for @categoriesTitle.
  ///
  /// In ar, this message translates to:
  /// **'الخدمات'**
  String get categoriesTitle;

  /// No description provided for @categoriesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد خدمات متاحة الآن'**
  String get categoriesEmpty;

  /// No description provided for @newRequestTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب جديد'**
  String get newRequestTitle;

  /// No description provided for @requestsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد طلبات بعد'**
  String get requestsEmpty;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @listSeparator.
  ///
  /// In ar, this message translates to:
  /// **'، '**
  String get listSeparator;

  /// No description provided for @keep.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get keep;

  /// No description provided for @addressesTitle.
  ///
  /// In ar, this message translates to:
  /// **'عناويني'**
  String get addressesTitle;

  /// No description provided for @addressesEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد عناوين محفوظة'**
  String get addressesEmpty;

  /// No description provided for @addressesEmptyHint.
  ///
  /// In ar, this message translates to:
  /// **'احفظ عنوانك لتطلب الخدمة أسرع.'**
  String get addressesEmptyHint;

  /// No description provided for @addressAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة عنوان'**
  String get addressAdd;

  /// No description provided for @addressEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل العنوان'**
  String get addressEdit;

  /// No description provided for @addressSave.
  ///
  /// In ar, this message translates to:
  /// **'حفظ العنوان'**
  String get addressSave;

  /// No description provided for @addressDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get addressDelete;

  /// No description provided for @addressDeleteQuestion.
  ///
  /// In ar, this message translates to:
  /// **'حذف عنوان «{label}»؟'**
  String addressDeleteQuestion(String label);

  /// No description provided for @addressDefault.
  ///
  /// In ar, this message translates to:
  /// **'العنوان الافتراضي'**
  String get addressDefault;

  /// No description provided for @addressMakeDefault.
  ///
  /// In ar, this message translates to:
  /// **'جعله الافتراضي'**
  String get addressMakeDefault;

  /// No description provided for @addressLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم العنوان'**
  String get addressLabel;

  /// No description provided for @addressLabelHint.
  ///
  /// In ar, this message translates to:
  /// **'مثل: المنزل'**
  String get addressLabelHint;

  /// No description provided for @addressLabelRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسمًا للعنوان.'**
  String get addressLabelRequired;

  /// No description provided for @addressArea.
  ///
  /// In ar, this message translates to:
  /// **'المنطقة'**
  String get addressArea;

  /// No description provided for @addressAreaRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر المنطقة.'**
  String get addressAreaRequired;

  /// No description provided for @addressStreet.
  ///
  /// In ar, this message translates to:
  /// **'الشارع'**
  String get addressStreet;

  /// No description provided for @addressStreetRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم الشارع.'**
  String get addressStreetRequired;

  /// No description provided for @addressBuilding.
  ///
  /// In ar, this message translates to:
  /// **'رقم أو اسم العمارة'**
  String get addressBuilding;

  /// No description provided for @addressBuildingRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم العمارة أو اسمها.'**
  String get addressBuildingRequired;

  /// No description provided for @addressFloor.
  ///
  /// In ar, this message translates to:
  /// **'الدور'**
  String get addressFloor;

  /// No description provided for @addressApartment.
  ///
  /// In ar, this message translates to:
  /// **'الشقة'**
  String get addressApartment;

  /// No description provided for @addressLandmark.
  ///
  /// In ar, this message translates to:
  /// **'علامة مميزة (اختياري)'**
  String get addressLandmark;

  /// No description provided for @addressBuildingNumber.
  ///
  /// In ar, this message translates to:
  /// **'عمارة {value}'**
  String addressBuildingNumber(String value);

  /// No description provided for @addressFloorNumber.
  ///
  /// In ar, this message translates to:
  /// **'الدور {value}'**
  String addressFloorNumber(String value);

  /// No description provided for @addressApartmentNumber.
  ///
  /// In ar, this message translates to:
  /// **'شقة {value}'**
  String addressApartmentNumber(String value);

  /// No description provided for @pinTitle.
  ///
  /// In ar, this message translates to:
  /// **'المكان على الخريطة'**
  String get pinTitle;

  /// No description provided for @pinHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على مكانك، أو اسحب العلامة لتعديله.'**
  String get pinHint;

  /// No description provided for @pinConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد المكان'**
  String get pinConfirm;

  /// No description provided for @pinAdd.
  ///
  /// In ar, this message translates to:
  /// **'تحديد المكان على الخريطة (اختياري)'**
  String get pinAdd;

  /// No description provided for @pinChange.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديد المكان. تغييره؟'**
  String get pinChange;

  /// No description provided for @pinRemove.
  ///
  /// In ar, this message translates to:
  /// **'إزالة المكان'**
  String get pinRemove;

  /// No description provided for @photosTitle.
  ///
  /// In ar, this message translates to:
  /// **'صور المشكلة'**
  String get photosTitle;

  /// No description provided for @photosHint.
  ///
  /// In ar, this message translates to:
  /// **'اختياري، حتى {count} صور.'**
  String photosHint(int count);

  /// No description provided for @photoFromCamera.
  ///
  /// In ar, this message translates to:
  /// **'الكاميرا'**
  String get photoFromCamera;

  /// No description provided for @photoFromGallery.
  ///
  /// In ar, this message translates to:
  /// **'المعرض'**
  String get photoFromGallery;

  /// No description provided for @photoRemove.
  ///
  /// In ar, this message translates to:
  /// **'إزالة الصورة'**
  String get photoRemove;

  /// No description provided for @photoFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح الصورة. تأكد من السماح للتطبيق بالكاميرا والصور، أو اختر صورة أخرى.'**
  String get photoFailed;

  /// No description provided for @windowFrom.
  ///
  /// In ar, this message translates to:
  /// **'من'**
  String get windowFrom;

  /// No description provided for @windowTo.
  ///
  /// In ar, this message translates to:
  /// **'إلى'**
  String get windowTo;

  /// No description provided for @requestCategory.
  ///
  /// In ar, this message translates to:
  /// **'نوع الخدمة'**
  String get requestCategory;

  /// No description provided for @requestCategoryRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر نوع الخدمة.'**
  String get requestCategoryRequired;

  /// No description provided for @requestDescription.
  ///
  /// In ar, this message translates to:
  /// **'وصف المشكلة'**
  String get requestDescription;

  /// No description provided for @requestDescriptionHint.
  ///
  /// In ar, this message translates to:
  /// **'مثل: حنفية المطبخ تسرّب الماء.'**
  String get requestDescriptionHint;

  /// No description provided for @requestDescriptionRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب وصفًا للمشكلة.'**
  String get requestDescriptionRequired;

  /// No description provided for @requestAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get requestAddress;

  /// No description provided for @requestOtherAddress.
  ///
  /// In ar, this message translates to:
  /// **'عنوان آخر'**
  String get requestOtherAddress;

  /// No description provided for @requestAddressNote.
  ///
  /// In ar, this message translates to:
  /// **'أي تعديل هنا يخص هذا الطلب فقط.'**
  String get requestAddressNote;

  /// No description provided for @requestWindow.
  ///
  /// In ar, this message translates to:
  /// **'موعد وصول الفني'**
  String get requestWindow;

  /// No description provided for @requestWindowOver.
  ///
  /// In ar, this message translates to:
  /// **'موعد الوصول فات. اختر موعدًا آخر.'**
  String get requestWindowOver;

  /// No description provided for @requestIncomplete.
  ///
  /// In ar, this message translates to:
  /// **'أكمل البيانات المطلوبة أولًا.'**
  String get requestIncomplete;

  /// No description provided for @requestSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الطلب'**
  String get requestSend;

  /// No description provided for @requestSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلبك.'**
  String get requestSent;
}

class _CustomerLocalizationsDelegate
    extends LocalizationsDelegate<CustomerLocalizations> {
  const _CustomerLocalizationsDelegate();

  @override
  Future<CustomerLocalizations> load(Locale locale) {
    return SynchronousFuture<CustomerLocalizations>(
      lookupCustomerLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_CustomerLocalizationsDelegate old) => false;
}

CustomerLocalizations lookupCustomerLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return CustomerLocalizationsAr();
    case 'en':
      return CustomerLocalizationsEn();
  }

  throw FlutterError(
    'CustomerLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
