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
