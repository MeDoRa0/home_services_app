import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'shared_localizations_ar.dart';
import 'shared_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of SharedLocalizations
/// returned by `SharedLocalizations.of(context)`.
///
/// Applications need to include `SharedLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/shared_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: SharedLocalizations.localizationsDelegates,
///   supportedLocales: SharedLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the SharedLocalizations.supportedLocales
/// property.
abstract class SharedLocalizations {
  SharedLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static SharedLocalizations of(BuildContext context) {
    return Localizations.of<SharedLocalizations>(context, SharedLocalizations)!;
  }

  static const LocalizationsDelegate<SharedLocalizations> delegate =
      _SharedLocalizationsDelegate();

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

  /// Name of the language the toggle switches to, written in that language.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get otherLanguageName;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل'**
  String get loading;

  /// No description provided for @retry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retry;

  /// No description provided for @photoOpen.
  ///
  /// In ar, this message translates to:
  /// **'فتح الصورة'**
  String get photoOpen;

  /// No description provided for @photoClose.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get photoClose;

  /// No description provided for @priceLabel.
  ///
  /// In ar, this message translates to:
  /// **'السعر'**
  String get priceLabel;

  /// No description provided for @arrivalLabel.
  ///
  /// In ar, this message translates to:
  /// **'موعد الوصول'**
  String get arrivalLabel;

  /// No description provided for @depositLabel.
  ///
  /// In ar, this message translates to:
  /// **'العربون'**
  String get depositLabel;

  /// No description provided for @cancellationFeeLabel.
  ///
  /// In ar, this message translates to:
  /// **'رسوم المشوار'**
  String get cancellationFeeLabel;

  /// No description provided for @proposalMine.
  ///
  /// In ar, this message translates to:
  /// **'اقتراحك'**
  String get proposalMine;

  /// No description provided for @proposalFrom.
  ///
  /// In ar, this message translates to:
  /// **'اقتراح {name}'**
  String proposalFrom(String name);

  /// No description provided for @chatEmpty.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ المحادثة برسالة أو صورة'**
  String get chatEmpty;

  /// No description provided for @chatMessage.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رسالة'**
  String get chatMessage;

  /// No description provided for @chatSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get chatSend;

  /// No description provided for @chatAddImage.
  ///
  /// In ar, this message translates to:
  /// **'إرسال صورة'**
  String get chatAddImage;

  /// No description provided for @chatOlder.
  ///
  /// In ar, this message translates to:
  /// **'عرض الرسائل الأقدم'**
  String get chatOlder;

  /// No description provided for @configMissing.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات التطبيق ناقصة. أضف القيم التالية:'**
  String get configMissing;

  /// No description provided for @price.
  ///
  /// In ar, this message translates to:
  /// **'{amount} ج.م'**
  String price(String amount);

  /// No description provided for @dateWithTime.
  ///
  /// In ar, this message translates to:
  /// **'{date}، {time}'**
  String dateWithTime(String date, String time);

  /// No description provided for @ratingValue.
  ///
  /// In ar, this message translates to:
  /// **'التقييم {value} من 5'**
  String ratingValue(String value);

  /// Label of one star in the rating input, from 1 to 5.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{نجمة واحدة} =2{نجمتان} other{{count} نجوم}}'**
  String ratingStars(int count);

  /// No description provided for @stepDone.
  ///
  /// In ar, this message translates to:
  /// **'تمت'**
  String get stepDone;

  /// No description provided for @stepCurrent.
  ///
  /// In ar, this message translates to:
  /// **'الخطوة الحالية'**
  String get stepCurrent;

  /// No description provided for @stepUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'لم تبدأ بعد'**
  String get stepUpcoming;

  /// No description provided for @signInPrompt.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم موبايلك لنرسل لك كود الدخول.'**
  String get signInPrompt;

  /// No description provided for @phoneLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الموبايل'**
  String get phoneLabel;

  /// No description provided for @sendCode.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الكود'**
  String get sendCode;

  /// No description provided for @tryDemo.
  ///
  /// In ar, this message translates to:
  /// **'جرّب الآن'**
  String get tryDemo;

  /// No description provided for @codeSentTo.
  ///
  /// In ar, this message translates to:
  /// **'أرسلنا كودًا من 6 أرقام إلى:'**
  String get codeSentTo;

  /// No description provided for @codeLabel.
  ///
  /// In ar, this message translates to:
  /// **'كود الدخول'**
  String get codeLabel;

  /// No description provided for @confirmCode.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirmCode;

  /// No description provided for @changePhone.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الرقم'**
  String get changePhone;

  /// No description provided for @resendCode.
  ///
  /// In ar, this message translates to:
  /// **'إعادة إرسال الكود'**
  String get resendCode;

  /// Shown while the user waits. The time is minutes and seconds, such as 0:45.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الإرسال بعد {time}'**
  String resendCodeIn(String time);

  /// No description provided for @signOut.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get signOut;

  /// No description provided for @notificationsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات'**
  String get notificationsEmpty;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل كمقروء'**
  String get notificationsMarkAllRead;

  /// No description provided for @notificationsMore.
  ///
  /// In ar, this message translates to:
  /// **'عرض المزيد'**
  String get notificationsMore;

  /// No description provided for @notificationUnread.
  ///
  /// In ar, this message translates to:
  /// **'غير مقروء'**
  String get notificationUnread;

  /// No description provided for @notificationOfferReceived.
  ///
  /// In ar, this message translates to:
  /// **'وصلك عرض جديد على طلبك.'**
  String get notificationOfferReceived;

  /// No description provided for @notificationRequestNeedsNewTime.
  ///
  /// In ar, this message translates to:
  /// **'ألغى الفني الحجز. اختر موعدًا جديدًا قبل انتهاء المهلة.'**
  String get notificationRequestNeedsNewTime;

  /// No description provided for @notificationRequestExpiredNoOffers.
  ///
  /// In ar, this message translates to:
  /// **'انتهى موعد طلبك دون عروض. يمكنك إنشاء طلب جديد.'**
  String get notificationRequestExpiredNoOffers;

  /// No description provided for @notificationRequestExpiredNoAgreement.
  ///
  /// In ar, this message translates to:
  /// **'انتهى موعد طلبك دون تأكيد حجز. يمكنك إنشاء طلب جديد.'**
  String get notificationRequestExpiredNoAgreement;

  /// No description provided for @notificationRequestExpiredNoNewTime.
  ///
  /// In ar, this message translates to:
  /// **'انتهت مهلة اختيار موعد جديد لطلبك. يمكنك إنشاء طلب جديد.'**
  String get notificationRequestExpiredNoNewTime;

  /// No description provided for @notificationBookingStatusChanged.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت حالة حجزك.'**
  String get notificationBookingStatusChanged;

  /// No description provided for @notificationCompletionRequested.
  ///
  /// In ar, this message translates to:
  /// **'أنهى الفني الشغل. هل انتهت الخدمة؟'**
  String get notificationCompletionRequested;

  /// No description provided for @notificationBookingCancelled.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء الحجز.'**
  String get notificationBookingCancelled;

  /// No description provided for @notificationRequestAvailable.
  ///
  /// In ar, this message translates to:
  /// **'يوجد طلب جديد يناسبك.'**
  String get notificationRequestAvailable;

  /// No description provided for @notificationOfferClosed.
  ///
  /// In ar, this message translates to:
  /// **'عرضك على أحد الطلبات لم يعد متاحًا.'**
  String get notificationOfferClosed;

  /// No description provided for @notificationRequestReopened.
  ///
  /// In ar, this message translates to:
  /// **'عاد طلب يناسبك مفتوحًا للعروض.'**
  String get notificationRequestReopened;

  /// No description provided for @notificationBookingConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'أكّد العميل الحجز.'**
  String get notificationBookingConfirmed;

  /// No description provided for @notificationCustomerNotDone.
  ///
  /// In ar, this message translates to:
  /// **'قال العميل إن الخدمة لم تنتهِ بعد.'**
  String get notificationCustomerNotDone;

  /// No description provided for @notificationAccountVerified.
  ///
  /// In ar, this message translates to:
  /// **'تمت الموافقة على حسابك. يمكنك الآن استقبال الطلبات.'**
  String get notificationAccountVerified;

  /// No description provided for @notificationAccountRejected.
  ///
  /// In ar, this message translates to:
  /// **'لم تتم الموافقة على حسابك. راجع السبب وأعد الإرسال.'**
  String get notificationAccountRejected;

  /// No description provided for @notificationReviewReceived.
  ///
  /// In ar, this message translates to:
  /// **'وصلك تقييم جديد.'**
  String get notificationReviewReceived;

  /// No description provided for @notificationDebtLimitReached.
  ///
  /// In ar, this message translates to:
  /// **'وصلت مديونيتك إلى الحد الأقصى. سددها لإرسال عروض جديدة.'**
  String get notificationDebtLimitReached;

  /// No description provided for @notificationProposalReceived.
  ///
  /// In ar, this message translates to:
  /// **'وصلك اقتراح جديد في التفاوض.'**
  String get notificationProposalReceived;

  /// No description provided for @notificationProposalAccepted.
  ///
  /// In ar, this message translates to:
  /// **'تم قبول اقتراحك.'**
  String get notificationProposalAccepted;

  /// No description provided for @notificationNegotiationEnded.
  ///
  /// In ar, this message translates to:
  /// **'انتهى التفاوض.'**
  String get notificationNegotiationEnded;

  /// No description provided for @notificationMessageReceived.
  ///
  /// In ar, this message translates to:
  /// **'وصلتك رسالة جديدة.'**
  String get notificationMessageReceived;

  /// No description provided for @notificationUnknown.
  ///
  /// In ar, this message translates to:
  /// **'لديك تحديث جديد.'**
  String get notificationUnknown;

  /// No description provided for @errorPhoneInvalid.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم موبايل مصري صحيح، مثل 01012345678.'**
  String get errorPhoneInvalid;

  /// No description provided for @errorLoginCode.
  ///
  /// In ar, this message translates to:
  /// **'الكود غير صحيح أو انتهت صلاحيته. راجعه أو اطلب كودًا جديدًا.'**
  String get errorLoginCode;

  /// No description provided for @errorNoSms.
  ///
  /// In ar, this message translates to:
  /// **'هذه نسخة تجريبية لا ترسل رسائل SMS حقيقية، لذلك لا يمكن الدخول بهذا الرقم.'**
  String get errorNoSms;

  /// No description provided for @errorNoSmsUseDemo.
  ///
  /// In ar, this message translates to:
  /// **'هذه نسخة تجريبية لا ترسل رسائل SMS حقيقية. اضغط «جرّب الآن» للدخول بحساب تجريبي.'**
  String get errorNoSmsUseDemo;

  /// No description provided for @errorTooManyAttempts.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كثيرة. انتظر دقيقة ثم حاول مرة أخرى.'**
  String get errorTooManyAttempts;

  /// No description provided for @errorNoConnection.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الاتصال. تأكد من الإنترنت ثم حاول مرة أخرى.'**
  String get errorNoConnection;

  /// No description provided for @errorGeneric.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ. حاول مرة أخرى.'**
  String get errorGeneric;

  /// No description provided for @errorNotAuthenticated.
  ///
  /// In ar, this message translates to:
  /// **'انتهت جلستك. سجّل الدخول مرة أخرى.'**
  String get errorNotAuthenticated;

  /// No description provided for @errorForbidden.
  ///
  /// In ar, this message translates to:
  /// **'غير مسموح لحسابك بتنفيذ هذا الإجراء.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In ar, this message translates to:
  /// **'ما تبحث عنه لم يعد موجودًا. ارجع وحدّث الصفحة.'**
  String get errorNotFound;

  /// No description provided for @errorInvalidInput.
  ///
  /// In ar, this message translates to:
  /// **'بعض البيانات غير صحيحة. راجعها وحاول مرة أخرى.'**
  String get errorInvalidInput;

  /// No description provided for @errorInvalidTransition.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت الحالة، ولا يمكن تنفيذ هذه الخطوة الآن. حدّث الصفحة لترى آخر حالة.'**
  String get errorInvalidTransition;

  /// No description provided for @errorProviderNotVerified.
  ///
  /// In ar, this message translates to:
  /// **'حساب الفني لم تتم الموافقة عليه بعد. انتظر موافقة الإدارة.'**
  String get errorProviderNotVerified;

  /// No description provided for @errorProviderBlocked.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن إرسال عروض أو تثبيت حجوزات جديدة مع هذا الفني الآن بسبب عمولات مستحقة. يستطيع الفني سدادها من المحفظة.'**
  String get errorProviderBlocked;

  /// No description provided for @errorRequestNotOpen.
  ///
  /// In ar, this message translates to:
  /// **'هذا الطلب لم يعد مفتوحًا. حدّث الصفحة لترى آخر حالة.'**
  String get errorRequestNotOpen;

  /// No description provided for @errorOfferExists.
  ///
  /// In ar, this message translates to:
  /// **'لديك عرض على هذا الطلب بالفعل. اسحب عرضك الحالي لإرسال عرض جديد.'**
  String get errorOfferExists;

  /// No description provided for @errorNegotiationActive.
  ///
  /// In ar, this message translates to:
  /// **'يوجد تفاوض مفتوح الآن. أكمله أو أنهِه أولًا.'**
  String get errorNegotiationActive;

  /// No description provided for @errorNotYourTurn.
  ///
  /// In ar, this message translates to:
  /// **'ليس دورك الآن. انتظر رد الطرف الآخر.'**
  String get errorNotYourTurn;

  /// No description provided for @errorTermsChanged.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت الشروط. راجع آخر اقتراح ثم حاول مرة أخرى.'**
  String get errorTermsChanged;

  /// No description provided for @errorNotAgreed.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم الاتفاق على الشروط بعد. يجب قبول آخر اقتراح أولًا.'**
  String get errorNotAgreed;

  /// No description provided for @errorArrivalPassed.
  ///
  /// In ar, this message translates to:
  /// **'موعد الوصول فات. اتفقا على موعد جديد.'**
  String get errorArrivalPassed;

  /// No description provided for @errorOutsideWindow.
  ///
  /// In ar, this message translates to:
  /// **'الموعد خارج الفترة التي اختارها العميل. اختر موعدًا داخلها.'**
  String get errorOutsideWindow;

  /// No description provided for @errorProviderTimeConflict.
  ///
  /// In ar, this message translates to:
  /// **'لدى الفني حجز آخر قريب من هذا الموعد. اختر موعدًا آخر.'**
  String get errorProviderTimeConflict;

  /// No description provided for @errorCodeInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الكود غير صحيح. راجعه وحاول مرة أخرى.'**
  String get errorCodeInvalid;

  /// No description provided for @errorCodeExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحية الكود. اطلب من العميل كودًا جديدًا.'**
  String get errorCodeExpired;

  /// No description provided for @errorTooEarly.
  ///
  /// In ar, this message translates to:
  /// **'الوقت ما زال مبكرًا لهذا الإجراء. انتظر قليلًا ثم حاول مرة أخرى.'**
  String get errorTooEarly;

  /// No description provided for @errorChatClosed.
  ///
  /// In ar, this message translates to:
  /// **'المحادثة مغلقة، ولا يمكن إرسال رسائل جديدة.'**
  String get errorChatClosed;

  /// No description provided for @errorAlreadyReviewed.
  ///
  /// In ar, this message translates to:
  /// **'أرسلت تقييمك من قبل، ولا يمكن تغييره.'**
  String get errorAlreadyReviewed;

  /// No description provided for @errorAlreadyReplied.
  ///
  /// In ar, this message translates to:
  /// **'أرسلت ردك على هذا التقييم من قبل، ولا يمكن تغييره.'**
  String get errorAlreadyReplied;

  /// No description provided for @errorLimitReached.
  ///
  /// In ar, this message translates to:
  /// **'وصلت إلى الحد الأقصى. احذف عنصرًا قديمًا لإضافة عنصر جديد.'**
  String get errorLimitReached;
}

class _SharedLocalizationsDelegate
    extends LocalizationsDelegate<SharedLocalizations> {
  const _SharedLocalizationsDelegate();

  @override
  Future<SharedLocalizations> load(Locale locale) {
    return SynchronousFuture<SharedLocalizations>(
      lookupSharedLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_SharedLocalizationsDelegate old) => false;
}

SharedLocalizations lookupSharedLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return SharedLocalizationsAr();
    case 'en':
      return SharedLocalizationsEn();
  }

  throw FlutterError(
    'SharedLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
