// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'shared_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class SharedLocalizationsAr extends SharedLocalizations {
  SharedLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get otherLanguageName => 'English';

  @override
  String get loading => 'جارٍ التحميل';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get photoOpen => 'فتح الصورة';

  @override
  String get photoClose => 'إغلاق';

  @override
  String get priceLabel => 'السعر';

  @override
  String get arrivalLabel => 'موعد الوصول';

  @override
  String get depositLabel => 'العربون';

  @override
  String get cancellationFeeLabel => 'رسوم المشوار';

  @override
  String get proposalMine => 'اقتراحك';

  @override
  String proposalFrom(String name) {
    return 'اقتراح $name';
  }

  @override
  String get chatEmpty => 'ابدأ المحادثة برسالة أو صورة';

  @override
  String get chatMessage => 'اكتب رسالة';

  @override
  String get chatSend => 'إرسال';

  @override
  String get chatAddImage => 'إرسال صورة';

  @override
  String get chatOlder => 'عرض الرسائل الأقدم';

  @override
  String get configMissing => 'إعدادات التطبيق ناقصة. أضف القيم التالية:';

  @override
  String price(String amount) {
    return '$amount ج.م';
  }

  @override
  String dateWithTime(String date, String time) {
    return '$date، $time';
  }

  @override
  String ratingValue(String value) {
    return 'التقييم $value من 5';
  }

  @override
  String ratingStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نجوم',
      two: 'نجمتان',
      one: 'نجمة واحدة',
    );
    return '$_temp0';
  }

  @override
  String get stepDone => 'تمت';

  @override
  String get stepCurrent => 'الخطوة الحالية';

  @override
  String get stepUpcoming => 'لم تبدأ بعد';

  @override
  String get signInPrompt => 'اكتب رقم موبايلك لنرسل لك كود الدخول.';

  @override
  String get phoneLabel => 'رقم الموبايل';

  @override
  String get sendCode => 'إرسال الكود';

  @override
  String get tryDemo => 'جرّب الآن';

  @override
  String get codeSentTo => 'أرسلنا كودًا من 6 أرقام إلى:';

  @override
  String get codeLabel => 'كود الدخول';

  @override
  String get confirmCode => 'تأكيد';

  @override
  String get changePhone => 'تغيير الرقم';

  @override
  String get resendCode => 'إعادة إرسال الكود';

  @override
  String resendCodeIn(String time) {
    return 'إعادة الإرسال بعد $time';
  }

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get notificationsEmpty => 'لا توجد إشعارات';

  @override
  String get notificationsMarkAllRead => 'تحديد الكل كمقروء';

  @override
  String get notificationsMore => 'عرض المزيد';

  @override
  String get notificationUnread => 'غير مقروء';

  @override
  String get notificationOfferReceived => 'وصلك عرض جديد على طلبك.';

  @override
  String get notificationRequestNeedsNewTime =>
      'ألغى الفني الحجز. اختر موعدًا جديدًا قبل انتهاء المهلة.';

  @override
  String get notificationRequestExpiredNoOffers =>
      'انتهى موعد طلبك دون عروض. يمكنك إنشاء طلب جديد.';

  @override
  String get notificationRequestExpiredNoAgreement =>
      'انتهى موعد طلبك دون تأكيد حجز. يمكنك إنشاء طلب جديد.';

  @override
  String get notificationRequestExpiredNoNewTime =>
      'انتهت مهلة اختيار موعد جديد لطلبك. يمكنك إنشاء طلب جديد.';

  @override
  String get notificationBookingStatusChanged => 'تغيّرت حالة حجزك.';

  @override
  String get notificationCompletionRequested =>
      'أنهى الفني الشغل. هل انتهت الخدمة؟';

  @override
  String get notificationBookingCancelled => 'تم إلغاء الحجز.';

  @override
  String get notificationRequestAvailable => 'يوجد طلب جديد يناسبك.';

  @override
  String get notificationOfferClosed => 'عرضك على أحد الطلبات لم يعد متاحًا.';

  @override
  String get notificationRequestReopened => 'عاد طلب يناسبك مفتوحًا للعروض.';

  @override
  String get notificationBookingConfirmed => 'أكّد العميل الحجز.';

  @override
  String get notificationCustomerNotDone =>
      'قال العميل إن الخدمة لم تنتهِ بعد.';

  @override
  String get notificationAccountVerified =>
      'تمت الموافقة على حسابك. يمكنك الآن استقبال الطلبات.';

  @override
  String get notificationAccountRejected =>
      'لم تتم الموافقة على حسابك. راجع السبب وأعد الإرسال.';

  @override
  String get notificationReviewReceived => 'وصلك تقييم جديد.';

  @override
  String get notificationDebtLimitReached =>
      'وصلت مديونيتك إلى الحد الأقصى. سددها لإرسال عروض جديدة.';

  @override
  String get notificationProposalReceived => 'وصلك اقتراح جديد في التفاوض.';

  @override
  String get notificationProposalAccepted => 'تم قبول اقتراحك.';

  @override
  String get notificationNegotiationEnded => 'انتهى التفاوض.';

  @override
  String get notificationMessageReceived => 'وصلتك رسالة جديدة.';

  @override
  String get notificationUnknown => 'لديك تحديث جديد.';

  @override
  String get errorPhoneInvalid => 'اكتب رقم موبايل مصري صحيح، مثل 01012345678.';

  @override
  String get errorLoginCode =>
      'الكود غير صحيح أو انتهت صلاحيته. راجعه أو اطلب كودًا جديدًا.';

  @override
  String get errorNoSms =>
      'هذه نسخة تجريبية لا ترسل رسائل SMS حقيقية، لذلك لا يمكن الدخول بهذا الرقم.';

  @override
  String get errorNoSmsUseDemo =>
      'هذه نسخة تجريبية لا ترسل رسائل SMS حقيقية. اضغط «جرّب الآن» للدخول بحساب تجريبي.';

  @override
  String get errorTooManyAttempts =>
      'محاولات كثيرة. انتظر دقيقة ثم حاول مرة أخرى.';

  @override
  String get errorNoConnection =>
      'تعذّر الاتصال. تأكد من الإنترنت ثم حاول مرة أخرى.';

  @override
  String get errorGeneric => 'حدث خطأ. حاول مرة أخرى.';

  @override
  String get errorNotAuthenticated => 'انتهت جلستك. سجّل الدخول مرة أخرى.';

  @override
  String get errorForbidden => 'غير مسموح لحسابك بتنفيذ هذا الإجراء.';

  @override
  String get errorNotFound => 'ما تبحث عنه لم يعد موجودًا. ارجع وحدّث الصفحة.';

  @override
  String get errorInvalidInput =>
      'بعض البيانات غير صحيحة. راجعها وحاول مرة أخرى.';

  @override
  String get errorInvalidTransition =>
      'تغيّرت الحالة، ولا يمكن تنفيذ هذه الخطوة الآن. حدّث الصفحة لترى آخر حالة.';

  @override
  String get errorProviderNotVerified =>
      'حساب الفني لم تتم الموافقة عليه بعد. انتظر موافقة الإدارة.';

  @override
  String get errorProviderBlocked =>
      'لا يمكن إرسال عروض أو تثبيت حجوزات جديدة مع هذا الفني الآن بسبب عمولات مستحقة. يستطيع الفني سدادها من المحفظة.';

  @override
  String get errorRequestNotOpen =>
      'هذا الطلب لم يعد مفتوحًا. حدّث الصفحة لترى آخر حالة.';

  @override
  String get errorOfferExists =>
      'لديك عرض على هذا الطلب بالفعل. اسحب عرضك الحالي لإرسال عرض جديد.';

  @override
  String get errorNegotiationActive =>
      'يوجد تفاوض مفتوح الآن. أكمله أو أنهِه أولًا.';

  @override
  String get errorNotYourTurn => 'ليس دورك الآن. انتظر رد الطرف الآخر.';

  @override
  String get errorTermsChanged =>
      'تغيّرت الشروط. راجع آخر اقتراح ثم حاول مرة أخرى.';

  @override
  String get errorNotAgreed =>
      'لم يتم الاتفاق على الشروط بعد. يجب قبول آخر اقتراح أولًا.';

  @override
  String get errorArrivalPassed => 'موعد الوصول فات. اتفقا على موعد جديد.';

  @override
  String get errorOutsideWindow =>
      'الموعد خارج الفترة التي اختارها العميل. اختر موعدًا داخلها.';

  @override
  String get errorProviderTimeConflict =>
      'لدى الفني حجز آخر قريب من هذا الموعد. اختر موعدًا آخر.';

  @override
  String get errorCodeInvalid => 'الكود غير صحيح. راجعه وحاول مرة أخرى.';

  @override
  String get errorCodeExpired =>
      'انتهت صلاحية الكود. اطلب من العميل كودًا جديدًا.';

  @override
  String get errorTooEarly =>
      'الوقت ما زال مبكرًا لهذا الإجراء. انتظر قليلًا ثم حاول مرة أخرى.';

  @override
  String get errorChatClosed => 'المحادثة مغلقة، ولا يمكن إرسال رسائل جديدة.';

  @override
  String get errorAlreadyReviewed => 'أرسلت تقييمك من قبل، ولا يمكن تغييره.';

  @override
  String get errorAlreadyReplied =>
      'أرسلت ردك على هذا التقييم من قبل، ولا يمكن تغييره.';

  @override
  String get errorLimitReached =>
      'وصلت إلى الحد الأقصى. احذف عنصرًا قديمًا لإضافة عنصر جديد.';
}
