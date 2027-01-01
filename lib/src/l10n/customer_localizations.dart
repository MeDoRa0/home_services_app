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

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'bytktmam'**
  String get appName;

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

  /// No description provided for @requestsCurrent.
  ///
  /// In ar, this message translates to:
  /// **'الحالية'**
  String get requestsCurrent;

  /// No description provided for @requestsPast.
  ///
  /// In ar, this message translates to:
  /// **'السابقة'**
  String get requestsPast;

  /// No description provided for @requestsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد طلبات حالية'**
  String get requestsEmpty;

  /// No description provided for @requestsPastEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد طلبات سابقة'**
  String get requestsPastEmpty;

  /// No description provided for @requestUnknownCategory.
  ///
  /// In ar, this message translates to:
  /// **'خدمة منزلية'**
  String get requestUnknownCategory;

  /// No description provided for @requestStatusOpen.
  ///
  /// In ar, this message translates to:
  /// **'مفتوح'**
  String get requestStatusOpen;

  /// No description provided for @requestStatusBooked.
  ///
  /// In ar, this message translates to:
  /// **'محجوز'**
  String get requestStatusBooked;

  /// No description provided for @requestStatusCompleted.
  ///
  /// In ar, this message translates to:
  /// **'مكتمل'**
  String get requestStatusCompleted;

  /// No description provided for @requestStatusCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغي'**
  String get requestStatusCancelled;

  /// No description provided for @requestStatusExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهى'**
  String get requestStatusExpired;

  /// No description provided for @requestWindowValue.
  ///
  /// In ar, this message translates to:
  /// **'{date}، من {from} إلى {to}'**
  String requestWindowValue(String date, String from, String to);

  /// No description provided for @requestDetailsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الطلب'**
  String get requestDetailsTitle;

  /// No description provided for @requestOpenHint.
  ///
  /// In ar, this message translates to:
  /// **'طلبك ظاهر للفنيين المناسبين. ستصلك عروضهم هنا.'**
  String get requestOpenHint;

  /// No description provided for @requestCreatedAt.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الطلب'**
  String get requestCreatedAt;

  /// No description provided for @requestCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الطلب'**
  String get requestCancel;

  /// No description provided for @requestCancelReason.
  ///
  /// In ar, this message translates to:
  /// **'لماذا تريد إلغاء الطلب؟'**
  String get requestCancelReason;

  /// No description provided for @requestCancelNote.
  ///
  /// In ar, this message translates to:
  /// **'التوضيح (اختياري)'**
  String get requestCancelNote;

  /// No description provided for @requestCancelConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الإلغاء'**
  String get requestCancelConfirm;

  /// No description provided for @requestCancelled.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء الطلب.'**
  String get requestCancelled;

  /// No description provided for @cancelReasonScheduleChanged.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت مواعيدي'**
  String get cancelReasonScheduleChanged;

  /// No description provided for @cancelReasonProblemSolved.
  ///
  /// In ar, this message translates to:
  /// **'تم حل المشكلة'**
  String get cancelReasonProblemSolved;

  /// No description provided for @cancelReasonFoundFaster.
  ///
  /// In ar, this message translates to:
  /// **'وجدت فنيًا أسرع'**
  String get cancelReasonFoundFaster;

  /// No description provided for @cancelReasonOther.
  ///
  /// In ar, this message translates to:
  /// **'سبب آخر'**
  String get cancelReasonOther;

  /// No description provided for @directoryTitle.
  ///
  /// In ar, this message translates to:
  /// **'تصفح الفنيين'**
  String get directoryTitle;

  /// No description provided for @directoryEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد فنيون هنا بعد'**
  String get directoryEmpty;

  /// No description provided for @directoryEmptyHint.
  ///
  /// In ar, this message translates to:
  /// **'اطلب الخدمة الآن، وسيصل طلبك لأي فني مناسب ينضم قبل موعدك.'**
  String get directoryEmptyHint;

  /// No description provided for @directoryAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get directoryAll;

  /// No description provided for @providerTitle.
  ///
  /// In ar, this message translates to:
  /// **'ملف الفني'**
  String get providerTitle;

  /// No description provided for @providerNew.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get providerNew;

  /// No description provided for @providerReviews.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد تقييمات بعد} =1{تقييم واحد} =2{تقييمان} few{{count} تقييمات} many{{count} تقييمًا} other{{count} تقييم}}'**
  String providerReviews(int count);

  /// No description provided for @providerCompleted.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد طلبات مكتملة بعد} =1{طلب مكتمل واحد} =2{طلبان مكتملان} few{{count} طلبات مكتملة} many{{count} طلبًا مكتملًا} other{{count} طلب مكتمل}}'**
  String providerCompleted(int count);

  /// No description provided for @providerAbout.
  ///
  /// In ar, this message translates to:
  /// **'نبذة'**
  String get providerAbout;

  /// No description provided for @providerAreas.
  ///
  /// In ar, this message translates to:
  /// **'مناطق العمل'**
  String get providerAreas;

  /// No description provided for @providerPortfolio.
  ///
  /// In ar, this message translates to:
  /// **'صور الأعمال'**
  String get providerPortfolio;

  /// No description provided for @providerPortfolioEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لم يضف صور أعمال بعد.'**
  String get providerPortfolioEmpty;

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

  /// No description provided for @backToRequest.
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى الطلب'**
  String get backToRequest;

  /// No description provided for @offersTitle.
  ///
  /// In ar, this message translates to:
  /// **'العروض'**
  String get offersTitle;

  /// No description provided for @offersOldest.
  ///
  /// In ar, this message translates to:
  /// **'الأقدم'**
  String get offersOldest;

  /// No description provided for @offersCheapest.
  ///
  /// In ar, this message translates to:
  /// **'الأقل سعرًا'**
  String get offersCheapest;

  /// No description provided for @offersEarliest.
  ///
  /// In ar, this message translates to:
  /// **'الأقرب موعدًا'**
  String get offersEarliest;

  /// No description provided for @offerAccept.
  ///
  /// In ar, this message translates to:
  /// **'قبول العرض'**
  String get offerAccept;

  /// No description provided for @offerNegotiate.
  ///
  /// In ar, this message translates to:
  /// **'تفاوض'**
  String get offerNegotiate;

  /// No description provided for @negotiationTitle.
  ///
  /// In ar, this message translates to:
  /// **'التفاوض'**
  String get negotiationTitle;

  /// No description provided for @negotiationTerms.
  ///
  /// In ar, this message translates to:
  /// **'الشروط'**
  String get negotiationTerms;

  /// No description provided for @negotiationChat.
  ///
  /// In ar, this message translates to:
  /// **'المحادثة'**
  String get negotiationChat;

  /// No description provided for @negotiationOpenWith.
  ///
  /// In ar, this message translates to:
  /// **'تتفاوض الآن مع {name}'**
  String negotiationOpenWith(String name);

  /// No description provided for @negotiationAgreedWith.
  ///
  /// In ar, this message translates to:
  /// **'اتفقت مع {name}'**
  String negotiationAgreedWith(String name);

  /// No description provided for @negotiationOpenHint.
  ///
  /// In ar, this message translates to:
  /// **'لاختيار عرض آخر، أنهِ هذا التفاوض أولًا.'**
  String get negotiationOpenHint;

  /// No description provided for @negotiationOpen.
  ///
  /// In ar, this message translates to:
  /// **'فتح التفاوض'**
  String get negotiationOpen;

  /// No description provided for @negotiationFee.
  ///
  /// In ar, this message translates to:
  /// **'رسوم المشوار: {amount}. لا تتغير في التفاوض.'**
  String negotiationFee(String amount);

  /// No description provided for @negotiationWaiting.
  ///
  /// In ar, this message translates to:
  /// **'في انتظار رد {name}.'**
  String negotiationWaiting(String name);

  /// No description provided for @negotiationEnd.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء التفاوض'**
  String get negotiationEnd;

  /// No description provided for @negotiationEndQuestion.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء التفاوض؟'**
  String get negotiationEndQuestion;

  /// No description provided for @negotiationEndHint.
  ///
  /// In ar, this message translates to:
  /// **'ستُغلق المحادثة، ويمكنك بعدها اختيار أي عرض متاح.'**
  String get negotiationEndHint;

  /// No description provided for @negotiationEndConfirm.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء'**
  String get negotiationEndConfirm;

  /// No description provided for @negotiationEnded.
  ///
  /// In ar, this message translates to:
  /// **'انتهى التفاوض'**
  String get negotiationEnded;

  /// No description provided for @negotiationEndedHint.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك متابعة العروض المتاحة من صفحة الطلب.'**
  String get negotiationEndedHint;

  /// No description provided for @proposalAccept.
  ///
  /// In ar, this message translates to:
  /// **'قبول الاقتراح'**
  String get proposalAccept;

  /// No description provided for @proposeOther.
  ///
  /// In ar, this message translates to:
  /// **'اقتراح شروط أخرى'**
  String get proposeOther;

  /// No description provided for @proposePrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر بالجنيه'**
  String get proposePrice;

  /// No description provided for @proposePriceInvalid.
  ///
  /// In ar, this message translates to:
  /// **'اكتب سعرًا صحيحًا، مثل 450.'**
  String get proposePriceInvalid;

  /// No description provided for @proposePriceBelowFee.
  ///
  /// In ar, this message translates to:
  /// **'السعر لا يقل عن رسوم المشوار ({amount}).'**
  String proposePriceBelowFee(String amount);

  /// No description provided for @proposeDeposit.
  ///
  /// In ar, this message translates to:
  /// **'العربون بالجنيه (اختياري)'**
  String get proposeDeposit;

  /// No description provided for @proposeDepositInvalid.
  ///
  /// In ar, this message translates to:
  /// **'اكتب عربونًا صحيحًا، أو اتركه فارغًا.'**
  String get proposeDepositInvalid;

  /// No description provided for @proposeDepositAbovePrice.
  ///
  /// In ar, this message translates to:
  /// **'العربون لا يزيد عن السعر.'**
  String get proposeDepositAbovePrice;

  /// No description provided for @proposeArrivalRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر موعد الوصول.'**
  String get proposeArrivalRequired;

  /// No description provided for @proposeNoTimes.
  ///
  /// In ar, this message translates to:
  /// **'انتهت الفترة التي اخترتها لوصول الفني، ولا يوجد موعد متاح فيها.'**
  String get proposeNoTimes;

  /// No description provided for @proposeSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الاقتراح'**
  String get proposeSend;

  /// No description provided for @bookingContinue.
  ///
  /// In ar, this message translates to:
  /// **'متابعة تأكيد الحجز'**
  String get bookingContinue;

  /// No description provided for @bookingConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة الحجز'**
  String get bookingConfirmTitle;

  /// No description provided for @bookingConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الحجز'**
  String get bookingConfirm;

  /// No description provided for @bookingConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'تم تأكيد الحجز'**
  String get bookingConfirmed;

  /// No description provided for @bookingTermsChanged.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت الشروط. راجع الشروط الجديدة قبل التأكيد.'**
  String get bookingTermsChanged;

  /// No description provided for @bookingDepositNote.
  ///
  /// In ar, this message translates to:
  /// **'العربون يُدفع للفني مباشرة. التطبيق لا يحتفظ به ولا يضمن رده.'**
  String get bookingDepositNote;

  /// No description provided for @bookingPayment.
  ///
  /// In ar, this message translates to:
  /// **'وسيلة الدفع'**
  String get bookingPayment;

  /// No description provided for @paymentCash.
  ///
  /// In ar, this message translates to:
  /// **'كاش'**
  String get paymentCash;

  /// No description provided for @paymentInstapay.
  ///
  /// In ar, this message translates to:
  /// **'InstaPay'**
  String get paymentInstapay;

  /// No description provided for @bookingFeeAgreement.
  ///
  /// In ar, this message translates to:
  /// **'أوافق على دفع رسوم المشوار ({amount}) إذا ألغيت بعد وصول الفني.'**
  String bookingFeeAgreement(String amount);

  /// No description provided for @bookingTitle.
  ///
  /// In ar, this message translates to:
  /// **'متابعة الحجز'**
  String get bookingTitle;

  /// No description provided for @bookingWith.
  ///
  /// In ar, this message translates to:
  /// **'حجزك مع {name}'**
  String bookingWith(String name);

  /// No description provided for @bookingFollow.
  ///
  /// In ar, this message translates to:
  /// **'متابعة الحجز'**
  String get bookingFollow;

  /// No description provided for @bookingDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الحجز'**
  String get bookingDetails;

  /// No description provided for @backToBooking.
  ///
  /// In ar, this message translates to:
  /// **'العودة إلى الحجز'**
  String get backToBooking;

  /// No description provided for @bookingOnTheWay.
  ///
  /// In ar, this message translates to:
  /// **'الفني في الطريق'**
  String get bookingOnTheWay;

  /// No description provided for @bookingArrived.
  ///
  /// In ar, this message translates to:
  /// **'وصل الفني'**
  String get bookingArrived;

  /// No description provided for @bookingInProgress.
  ///
  /// In ar, this message translates to:
  /// **'الشغل جارٍ'**
  String get bookingInProgress;

  /// No description provided for @bookingAwaitingConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'أنهى الفني الشغل'**
  String get bookingAwaitingConfirmation;

  /// No description provided for @bookingCompleted.
  ///
  /// In ar, this message translates to:
  /// **'اكتملت الخدمة'**
  String get bookingCompleted;

  /// No description provided for @bookingCancelled.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء الحجز'**
  String get bookingCancelled;

  /// No description provided for @bookingAppointment.
  ///
  /// In ar, this message translates to:
  /// **'الموعد: {time}'**
  String bookingAppointment(String time);

  /// No description provided for @bookingPaymentValue.
  ///
  /// In ar, this message translates to:
  /// **'الدفع للفني مباشرة: {method}'**
  String bookingPaymentValue(String method);

  /// No description provided for @bookingChat.
  ///
  /// In ar, this message translates to:
  /// **'محادثة الفني'**
  String get bookingChat;

  /// No description provided for @bookingCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الحجز'**
  String get bookingCancel;

  /// No description provided for @bookingCancelReason.
  ///
  /// In ar, this message translates to:
  /// **'لماذا تريد إلغاء الحجز؟'**
  String get bookingCancelReason;

  /// No description provided for @bookingCancelFree.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد رسوم مشوار إذا ألغيت قبل وصول الفني.'**
  String get bookingCancelFree;

  /// No description provided for @bookingCancelFee.
  ///
  /// In ar, this message translates to:
  /// **'وصل الفني، لذلك تدفع له رسوم المشوار ({amount}) مباشرة إذا ألغيت الآن.'**
  String bookingCancelFee(String amount);

  /// No description provided for @bookingCancelledByCustomer.
  ///
  /// In ar, this message translates to:
  /// **'ألغيت هذا الحجز، وأُغلق الطلب.'**
  String get bookingCancelledByCustomer;

  /// No description provided for @bookingCancelledByProvider.
  ///
  /// In ar, this message translates to:
  /// **'ألغى الفني هذا الحجز، وعاد طلبك مفتوحًا لعروض الفنيين الآخرين.'**
  String get bookingCancelledByProvider;

  /// No description provided for @bookingCancelledAbsent.
  ///
  /// In ar, this message translates to:
  /// **'ألغى الفني هذا الحجز لأنه لم يجدك في الموعد، وأُغلق الطلب.'**
  String get bookingCancelledAbsent;

  /// No description provided for @arrivalCodePrompt.
  ///
  /// In ar, this message translates to:
  /// **'عندما يصل الفني، اعرض عليه الكود ليؤكد وصوله.'**
  String get arrivalCodePrompt;

  /// No description provided for @arrivalCodeShow.
  ///
  /// In ar, this message translates to:
  /// **'عرض كود الوصول'**
  String get arrivalCodeShow;

  /// No description provided for @arrivalCodeTitle.
  ///
  /// In ar, this message translates to:
  /// **'كود الوصول'**
  String get arrivalCodeTitle;

  /// No description provided for @arrivalCodeHint.
  ///
  /// In ar, this message translates to:
  /// **'يمسح الفني هذا الكود من تطبيقه أو يكتب أرقامه. لا تعرضه قبل وصوله.'**
  String get arrivalCodeHint;

  /// No description provided for @arrivalCodeRenews.
  ///
  /// In ar, this message translates to:
  /// **'يتجدد الكود تلقائيًا بعد {time}'**
  String arrivalCodeRenews(String time);

  /// No description provided for @completionQuestion.
  ///
  /// In ar, this message translates to:
  /// **'هل انتهت الخدمة؟'**
  String get completionQuestion;

  /// No description provided for @completionTimeLeft.
  ///
  /// In ar, this message translates to:
  /// **'يُغلق الحجز تلقائيًا بعد {time}'**
  String completionTimeLeft(String time);

  /// No description provided for @completionClosing.
  ///
  /// In ar, this message translates to:
  /// **'انتهت المهلة، وسيُغلق الحجز خلال لحظات.'**
  String get completionClosing;

  /// No description provided for @completionNotDoneHint.
  ///
  /// In ar, this message translates to:
  /// **'اختيار «لا» يبلغ الفني، ولا يوقف الإغلاق التلقائي.'**
  String get completionNotDoneHint;

  /// No description provided for @completionNotDoneSent.
  ///
  /// In ar, this message translates to:
  /// **'أبلغنا الفني أن الخدمة لم تنتهِ. تواصل معه في المحادثة قبل الإغلاق التلقائي.'**
  String get completionNotDoneSent;

  /// No description provided for @completionYes.
  ///
  /// In ar, this message translates to:
  /// **'نعم، انتهت'**
  String get completionYes;

  /// No description provided for @completionNo.
  ///
  /// In ar, this message translates to:
  /// **'لا، لم تنتهِ'**
  String get completionNo;

  /// No description provided for @newTimeTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر موعدًا جديدًا'**
  String get newTimeTitle;

  /// No description provided for @newTimeHint.
  ///
  /// In ar, this message translates to:
  /// **'ألغى الفني الحجز، وانتهت الفترة التي اخترتها. اختر موعدًا قبل {deadline} ليظهر طلبك للفنيين مرة أخرى.'**
  String newTimeHint(String deadline);

  /// No description provided for @newTimeSend.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الموعد'**
  String get newTimeSend;

  /// No description provided for @newTimeSent.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير الموعد، وعاد طلبك للفنيين.'**
  String get newTimeSent;

  /// No description provided for @providerReviewsTitle.
  ///
  /// In ar, this message translates to:
  /// **'التقييمات'**
  String get providerReviewsTitle;

  /// No description provided for @reviewPrompt.
  ///
  /// In ar, this message translates to:
  /// **'كيف كانت الخدمة؟ تقييمك يساعد العملاء الآخرين على الاختيار.'**
  String get reviewPrompt;

  /// No description provided for @reviewWrite.
  ///
  /// In ar, this message translates to:
  /// **'تقييم الفني'**
  String get reviewWrite;

  /// No description provided for @reviewTitle.
  ///
  /// In ar, this message translates to:
  /// **'تقييم الخدمة'**
  String get reviewTitle;

  /// No description provided for @reviewHint.
  ///
  /// In ar, this message translates to:
  /// **'اختر من نجمة إلى 5 نجوم لكل عنصر.'**
  String get reviewHint;

  /// No description provided for @reviewOverall.
  ///
  /// In ar, this message translates to:
  /// **'التقييم العام'**
  String get reviewOverall;

  /// No description provided for @reviewQuality.
  ///
  /// In ar, this message translates to:
  /// **'جودة الشغل'**
  String get reviewQuality;

  /// No description provided for @reviewPunctuality.
  ///
  /// In ar, this message translates to:
  /// **'الالتزام بالموعد'**
  String get reviewPunctuality;

  /// No description provided for @reviewProfessionalism.
  ///
  /// In ar, this message translates to:
  /// **'أسلوب التعامل'**
  String get reviewProfessionalism;

  /// No description provided for @reviewStars.
  ///
  /// In ar, this message translates to:
  /// **'{label}: {stars}/5'**
  String reviewStars(String label, int stars);

  /// No description provided for @reviewComment.
  ///
  /// In ar, this message translates to:
  /// **'التعليق (اختياري)'**
  String get reviewComment;

  /// No description provided for @reviewFinal.
  ///
  /// In ar, this message translates to:
  /// **'يظهر تقييمك لكل المستخدمين دون اسمك، ولا يمكن تعديله بعد الإرسال.'**
  String get reviewFinal;

  /// No description provided for @reviewSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال التقييم'**
  String get reviewSend;

  /// No description provided for @reviewSent.
  ///
  /// In ar, this message translates to:
  /// **'شكرًا، تم إرسال تقييمك.'**
  String get reviewSent;

  /// No description provided for @reviewOwn.
  ///
  /// In ar, this message translates to:
  /// **'تقييمك'**
  String get reviewOwn;

  /// No description provided for @reviewReply.
  ///
  /// In ar, this message translates to:
  /// **'رد الفني'**
  String get reviewReply;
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
