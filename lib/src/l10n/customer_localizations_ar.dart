// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'customer_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class CustomerLocalizationsAr extends CustomerLocalizations {
  CustomerLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'bytktmam';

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

  @override
  String get backToRequest => 'العودة إلى الطلب';

  @override
  String get offersTitle => 'العروض';

  @override
  String get offersOldest => 'الأقدم';

  @override
  String get offersCheapest => 'الأقل سعرًا';

  @override
  String get offersEarliest => 'الأقرب موعدًا';

  @override
  String get offerAccept => 'قبول العرض';

  @override
  String get offerNegotiate => 'تفاوض';

  @override
  String get negotiationTitle => 'التفاوض';

  @override
  String get negotiationTerms => 'الشروط';

  @override
  String get negotiationChat => 'المحادثة';

  @override
  String negotiationOpenWith(String name) {
    return 'تتفاوض الآن مع $name';
  }

  @override
  String negotiationAgreedWith(String name) {
    return 'اتفقت مع $name';
  }

  @override
  String get negotiationOpenHint => 'لاختيار عرض آخر، أنهِ هذا التفاوض أولًا.';

  @override
  String get negotiationOpen => 'فتح التفاوض';

  @override
  String negotiationFee(String amount) {
    return 'رسوم المشوار: $amount. لا تتغير في التفاوض.';
  }

  @override
  String negotiationWaiting(String name) {
    return 'في انتظار رد $name.';
  }

  @override
  String get negotiationEnd => 'إنهاء التفاوض';

  @override
  String get negotiationEndQuestion => 'إنهاء التفاوض؟';

  @override
  String get negotiationEndHint =>
      'ستُغلق المحادثة، ويمكنك بعدها اختيار أي عرض متاح.';

  @override
  String get negotiationEndConfirm => 'إنهاء';

  @override
  String get negotiationEnded => 'انتهى التفاوض';

  @override
  String get negotiationEndedHint =>
      'يمكنك متابعة العروض المتاحة من صفحة الطلب.';

  @override
  String get proposalAccept => 'قبول الاقتراح';

  @override
  String get proposeOther => 'اقتراح شروط أخرى';

  @override
  String get proposePrice => 'السعر بالجنيه';

  @override
  String get proposePriceInvalid => 'اكتب سعرًا صحيحًا، مثل 450.';

  @override
  String proposePriceBelowFee(String amount) {
    return 'السعر لا يقل عن رسوم المشوار ($amount).';
  }

  @override
  String get proposeDeposit => 'العربون بالجنيه (اختياري)';

  @override
  String get proposeDepositInvalid => 'اكتب عربونًا صحيحًا، أو اتركه فارغًا.';

  @override
  String get proposeDepositAbovePrice => 'العربون لا يزيد عن السعر.';

  @override
  String get proposeArrivalRequired => 'اختر موعد الوصول.';

  @override
  String get proposeNoTimes =>
      'انتهت الفترة التي اخترتها لوصول الفني، ولا يوجد موعد متاح فيها.';

  @override
  String get proposeSend => 'إرسال الاقتراح';

  @override
  String get bookingContinue => 'متابعة تأكيد الحجز';

  @override
  String get bookingConfirmTitle => 'مراجعة الحجز';

  @override
  String get bookingConfirm => 'تأكيد الحجز';

  @override
  String get bookingConfirmed => 'تم تأكيد الحجز';

  @override
  String get bookingTermsChanged =>
      'تغيّرت الشروط. راجع الشروط الجديدة قبل التأكيد.';

  @override
  String get bookingDepositNote =>
      'العربون يُدفع للفني مباشرة. التطبيق لا يحتفظ به ولا يضمن رده.';

  @override
  String get bookingPayment => 'وسيلة الدفع';

  @override
  String get paymentCash => 'كاش';

  @override
  String get paymentInstapay => 'InstaPay';

  @override
  String bookingFeeAgreement(String amount) {
    return 'أوافق على دفع رسوم المشوار ($amount) إذا ألغيت بعد وصول الفني.';
  }

  @override
  String get bookingTitle => 'متابعة الحجز';

  @override
  String bookingWith(String name) {
    return 'حجزك مع $name';
  }

  @override
  String get bookingFollow => 'متابعة الحجز';

  @override
  String get bookingDetails => 'تفاصيل الحجز';

  @override
  String get backToBooking => 'العودة إلى الحجز';

  @override
  String get bookingOnTheWay => 'الفني في الطريق';

  @override
  String get bookingArrived => 'وصل الفني';

  @override
  String get bookingInProgress => 'الشغل جارٍ';

  @override
  String get bookingAwaitingConfirmation => 'أنهى الفني الشغل';

  @override
  String get bookingCompleted => 'اكتملت الخدمة';

  @override
  String get bookingCancelled => 'تم إلغاء الحجز';

  @override
  String bookingAppointment(String time) {
    return 'الموعد: $time';
  }

  @override
  String bookingPaymentValue(String method) {
    return 'الدفع للفني مباشرة: $method';
  }

  @override
  String get bookingChat => 'محادثة الفني';

  @override
  String get bookingCancel => 'إلغاء الحجز';

  @override
  String get bookingCancelReason => 'لماذا تريد إلغاء الحجز؟';

  @override
  String get bookingCancelFree =>
      'لا توجد رسوم مشوار إذا ألغيت قبل وصول الفني.';

  @override
  String bookingCancelFee(String amount) {
    return 'وصل الفني، لذلك تدفع له رسوم المشوار ($amount) مباشرة إذا ألغيت الآن.';
  }

  @override
  String get bookingCancelledByCustomer => 'ألغيت هذا الحجز، وأُغلق الطلب.';

  @override
  String get bookingCancelledByProvider =>
      'ألغى الفني هذا الحجز، وعاد طلبك مفتوحًا لعروض الفنيين الآخرين.';

  @override
  String get bookingCancelledAbsent =>
      'ألغى الفني هذا الحجز لأنه لم يجدك في الموعد، وأُغلق الطلب.';

  @override
  String get arrivalCodePrompt =>
      'عندما يصل الفني، اعرض عليه الكود ليؤكد وصوله.';

  @override
  String get arrivalCodeShow => 'عرض كود الوصول';

  @override
  String get arrivalCodeTitle => 'كود الوصول';

  @override
  String get arrivalCodeHint =>
      'يمسح الفني هذا الكود من تطبيقه أو يكتب أرقامه. لا تعرضه قبل وصوله.';

  @override
  String arrivalCodeRenews(String time) {
    return 'يتجدد الكود تلقائيًا بعد $time';
  }

  @override
  String get completionQuestion => 'هل انتهت الخدمة؟';

  @override
  String completionTimeLeft(String time) {
    return 'يُغلق الحجز تلقائيًا بعد $time';
  }

  @override
  String get completionClosing => 'انتهت المهلة، وسيُغلق الحجز خلال لحظات.';

  @override
  String get completionNotDoneHint =>
      'اختيار «لا» يبلغ الفني، ولا يوقف الإغلاق التلقائي.';

  @override
  String get completionNotDoneSent =>
      'أبلغنا الفني أن الخدمة لم تنتهِ. تواصل معه في المحادثة قبل الإغلاق التلقائي.';

  @override
  String get completionYes => 'نعم، انتهت';

  @override
  String get completionNo => 'لا، لم تنتهِ';

  @override
  String get newTimeTitle => 'اختر موعدًا جديدًا';

  @override
  String newTimeHint(String deadline) {
    return 'ألغى الفني الحجز، وانتهت الفترة التي اخترتها. اختر موعدًا قبل $deadline ليظهر طلبك للفنيين مرة أخرى.';
  }

  @override
  String get newTimeSend => 'تأكيد الموعد';

  @override
  String get newTimeSent => 'تم تغيير الموعد، وعاد طلبك للفنيين.';

  @override
  String get providerReviewsTitle => 'التقييمات';

  @override
  String get reviewPrompt =>
      'كيف كانت الخدمة؟ تقييمك يساعد العملاء الآخرين على الاختيار.';

  @override
  String get reviewWrite => 'تقييم الفني';

  @override
  String get reviewTitle => 'تقييم الخدمة';

  @override
  String get reviewHint => 'اختر من نجمة إلى 5 نجوم لكل عنصر.';

  @override
  String get reviewOverall => 'التقييم العام';

  @override
  String get reviewQuality => 'جودة الشغل';

  @override
  String get reviewPunctuality => 'الالتزام بالموعد';

  @override
  String get reviewProfessionalism => 'أسلوب التعامل';

  @override
  String reviewStars(String label, int stars) {
    return '$label: $stars/5';
  }

  @override
  String get reviewComment => 'التعليق (اختياري)';

  @override
  String get reviewFinal =>
      'يظهر تقييمك لكل المستخدمين دون اسمك، ولا يمكن تعديله بعد الإرسال.';

  @override
  String get reviewSend => 'إرسال التقييم';

  @override
  String get reviewSent => 'شكرًا، تم إرسال تقييمك.';

  @override
  String get reviewOwn => 'تقييمك';

  @override
  String get reviewReply => 'رد الفني';
}
