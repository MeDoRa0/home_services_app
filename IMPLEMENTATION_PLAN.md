# خطة تنفيذ «بيتك تمام» (نسخة Portfolio)

- **الهدف:** مشروع يُعرض في CV ومواقع freelance: يعمل فعلًا، شكله احترافي، وكوده نظيف. لا يوجد مستخدمون حقيقيون.
- **المتطلبات الأصلية:** [`home_services_app_requirements_mvp.md`](home_services_app_requirements_mvp.md). عند الاختلاف، **هذه الخطة هي المرجع**.
- **النسخة التجارية:** تفاصيلها محفوظة في [`docs/PRODUCTION_PLAN.md`](docs/PRODUCTION_PLAN.md). لا تُنفَّذ منها مهام الآن.

## 1. ماذا نبني

| الجزء | التقنية | الوظيفة |
|---|---|---|
| تطبيق العميل | Flutter | طلب خدمة، مقارنة عروض، تفاوض، حجز، متابعة، تقييم |
| تطبيق الفني | Flutter | طلبات مناسبة، عروض، تنفيذ، مسح QR، محفظة العمولة |
| لوحة الإدارة | React + TypeScript | الموافقة على حسابات الفنيين الجدد فقط |
| الـBackend | Supabase (الخطة المجانية) | قاعدة البيانات والدخول والملفات والتحديث اللحظي |

**فكرة التطبيق:** يوصل العميل بالفني فقط. لا توجد مراجعة لجودة الشغل ولا شكاوى ولا تدخل في الدفع بينهما.

### داخل النطاق وخارجه

| داخل النطاق | مؤجل للنسخة التجارية |
|---|---|
| دخول بأرقام تجريبية وكود ثابت | SMS حقيقي، إدارة الأجهزة، تغيير الرقم |
| الطلبات والمطابقة ومنع تعارض المواعيد | شحن المحفظة والدفع الإلكتروني |
| العروض والتفاوض والمحادثة | بلاغات المحتوى والمستخدمين |
| الحجز وQR والإلغاء والإغلاق التلقائي | حذف الحساب وقيود إعادة التسجيل |
| التقييم ورد الفني | سجلات الاطلاع والمراجعة القانونية |
| عمولة ومديونية وحد 50 جنيهًا | النشر على المتاجر |
| إشعارات داخل التطبيق | |
| عربي وإنجليزي | |

## 2. قواعد لكل Agent

1. نفّذ مهمة واحدة، والتزم بنطاقها. لا تضف خصائص من عمود «المؤجل».
2. اختر الحل الأبسط الذي يحقق معيار القبول.
3. قواعد العمل المهمة في Postgres، والتطبيق يعرض ويستدعي.
4. لا تضع secret في الكود أو Git. التطبيقات تستخدم `publishable key` الخاص بـSupabase ومفتاح Google Maps مقيّدًا، ولا يُكتب أي منهما في Git.
5. ثبّت المكتبات بـ`flutter pub add` و`npm install`، ولا تكتب أرقام إصدارات من الذاكرة.
6. لا تقل إن الفحص نجح إلا إذا شغّلته ورأيت النتيجة.
7. المظهر جزء من المهمة: كل شاشة لها حالات تحميل وفراغ وخطأ، وتعمل RTL وLTR.

## 3. التقنيات

| الغرض | الاختيار |
|---|---|
| Flutter | `flutter_riverpod`، `go_router`، `supabase_flutter` 2.x، `intl`، `timezone` |
| QR | `qr_flutter` للعميل، `mobile_scanner` للفني، مع إدخال الكود يدويًا |
| الخرائط | `google_maps_flutter` في تطبيق العميل. تطبيق الفني يفتح رابط Google Maps خارجيًا دون مفتاح |
| React | Vite، `@supabase/supabase-js`، TanStack Query، React Router، Ant Design |
| التحديث اللحظي | Supabase Realtime (Postgres Changes) |
| المهام المجدولة | `pg_cron` |
| اختبار القاعدة | PGlite مع `node --test`، دون Docker |

لا نستخدم code generation في Flutter. الـmodels كلاسات عادية بـ`fromJson`.

```text
home_services_app/
  lib/, android/, ios/, test/   # تطبيق العميل Flutter
  packages/
    shared/          # models, repositories, theme, widgets, auth, chat, notifications, l10n
  supabase/
    migrations/
    tests/           # *.test.mjs على PGlite
  scripts/           # بيانات العرض: npm run seed
  docs/
  tasks/             # ملفات مهام الـAgents
home_services_provider_app/   # Flutter، مجلد مستقل بجانب الأول ويقرأ packages/shared منه
home_services_admin/          # React + TypeScript، مجلد مستقل
```

داخل كل feature: ‏`data/` و`presentation/`. الشاشات لا تستدعي Supabase مباشرة، بل عبر repository.

## 4. قواعد العمل النهائية

| الموضوع | القاعدة |
|---|---|
| النطاق | القاهرة. المناطق والتخصصات بيانات في القاعدة |
| الحساب | نفس الرقم يعمل في التطبيقين |
| الفني الجديد | لا يرى الطلبات إلا بعد موافقة الإدارة |
| ظهور الطلب | التخصص والمنطقة مطابقان، ويوجد وقت متاح للفني |
| التفاوض | مع فني واحد في كل مرة، على السعر والموعد والعربون |
| العربون | اختياري بالاتفاق، يُسجَّل كمعلومة فقط |
| رسوم المشوار | يحددها الفني في العرض، ويوافق عليها العميل قبل الحجز |
| انتهاء موعد الطلب دون حجز مؤكد | يُحذف تلقائيًا مع إشعار، حتى لو تم الاتفاق ولم يؤكد العميل |
| إلغاء الفني | قبل بدء الشغل فقط. الطلب يعود مفتوحًا، والعروض القديمة لا تعود. إذا انتهت فترة العميل فله 24 ساعة لاختيار موعد جديد |
| العميل غير موجود | بعد 15 دقيقة من الموعد يلغي الفني بهذا السبب، ويُغلق الطلب |
| إلغاء العميل | لأي سبب حتى أثناء الشغل، مع اختيار السبب من قائمة |
| انتهاء الشغل | تأكيد العميل يغلق فورًا. الرد بـ«لا» أو عدم الرد يغلق بعد ساعة |
| العمولة | 2% من السعر النهائي عند الإغلاق فقط. لا عمولة على الملغي |
| المديونية | عند 50 جنيهًا يرى الطلبات ولا يرسل عروضًا ولا يثبّت حجوزات جديدة |
| سداد المديونية | زر «سداد تجريبي» في المحفظة، مكتوب عليه أنه للعرض |
| التقييم | مرة واحدة بعد الإغلاق، ورد واحد من الفني، دون تعديل |
| صور الأعمال | 6 كحد أقصى |

العمولة وحد المديونية ومهلة الإغلاق والساعة الفاصلة بين المواعيد محفوظة في جدول `settings`.

## 5. قاعدة البيانات

```text
profiles, provider_profiles, provider_verifications, provider_categories, provider_areas, portfolio_images
categories, areas, settings
addresses, service_requests, request_media
offers, negotiations, proposals
bookings, provider_time_blocks, arrival_codes
chat_messages, notifications, reviews
commission_entries
```

- الأموال أرقام صحيحة بالقرش، والأوقات `timestamptz` وتُعرض بتوقيت `Africa/Cairo`.
- الطلب منفصل عن الحجز، لأن الطلب الواحد قد يُحجز من جديد بعد إلغاء الفني.
- RLS مفعّل على كل جدول. الكتابة المؤثرة عبر RPC، مثل `submit_offer` و`confirm_booking` و`confirm_arrival`.
- الـRPC من نوع `security definer` تستخدم `set search_path = ''` وتتحقق من `auth.uid()`.
- صور البطاقات في bucket خاص لا يقرؤه إلا حساب الإدارة.

### 5.1 حالات الحجز

```mermaid
flowchart LR
  A["confirmed"] --> B["on_the_way"]
  B -->|"مسح QR"| C["arrived"]
  C --> D["in_progress"]
  D -->|"الفني أنهى الشغل"| E["awaiting_confirmation"]
  E -->|"تأكيد أو مرور ساعة"| F["completed"]
  E -->|"الفني يكمل الشغل"| D
  A --> X["cancelled"]
  B --> X
  C --> X
  D -->|"العميل فقط"| X
```

- حالات الطلب: `open`، `booked`، `completed`، `cancelled`، `expired`.
- كل انتقال يتم في RPC تقفل السطر، وتتحقق من الحالة والدور، وتضيف الإشعار.

### 5.2 منع تعارض المواعيد

كل حجز يحجز ساعة للفني. القاعدة نفسها تمنع حجزين متداخلين حتى لو وصل الطلبان في نفس اللحظة.

```sql
create extension if not exists btree_gist with schema extensions;

create table public.provider_time_blocks (
  id          uuid primary key default gen_random_uuid(),
  provider_id uuid not null references public.provider_profiles (id),
  booking_id  uuid not null references public.bookings (id),
  starts_at   timestamptz not null,
  slot        tstzrange not null,  -- تملؤه الـRPC: [starts_at, starts_at + buffer)
  active      boolean not null default true,
  exclude using gist (provider_id with =, slot with &&) where (active)
);

create function public.has_free_start(
  p_provider uuid, p_from timestamptz, p_to timestamptz,
  p_now timestamptz, p_buffer interval
) returns boolean
language sql stable set search_path = '' as $$
  select case
    when p_to <= p_now or p_to <= p_from then false
    else
      tstzmultirange(tstzrange(greatest(p_from, p_now), p_to, '[)'))
      - coalesce((
          select range_agg(tstzrange(b.starts_at - p_buffer, b.starts_at + p_buffer, '()'))
          from public.provider_time_blocks b
          where b.provider_id = p_provider and b.active
        ), '{}'::tstzmultirange)
      <> '{}'::tstzmultirange
  end
$$;
```

حالات الاختبار والفني محجوز 9:00: فترة 10–12 تظهر، 9–11 تظهر، 9–10 لا تظهر، 8:30–9:45 لا تظهر. تثبيت 8:30 أو 9:59 مرفوض، و10:00 مقبول. عند الإلغاء يعود الطلب للظهور.

### 5.3 كود الوصول

- كود عشوائي من 8 خانات، صالح 10 دقائق ولمرة واحدة، ويُخزَّن الـhash فقط.
- نفس الكود يظهر كـQR وكنص، ليعمل العرض على المحاكي دون كاميرا.
- 5 محاولات خاطئة تلغي الكود، ويصدر العميل كودًا جديدًا.

### 5.4 الإغلاق والحذف التلقائي

دالة `run_scheduled_tasks()` من `pg_cron` كل دقيقة: تغلق الحجوزات التي مرت عليها المهلة، وتحذف الطلبات المنتهية، ومنها طلب تم الاتفاق عليه ولم يؤكده العميل قبل نهاية فترته. لا تحذف طلبًا ما زال في مهلة الـ24 ساعة بعد إلغاء الفني. الحذف يعني حالة `expired` تختفي من القوائم.

## 6. المهام

كل Agent يقرأ هذه الخطة ثم ملف مهامه:

| الملف | المسؤولية | المهام |
|---|---|---|
| [`tasks/00_FOUNDATION.md`](tasks/00_FOUNDATION.md) | قاعدة البيانات والكود المشترك والعقد بين الأجزاء | F-01 إلى F-09 |
| [`tasks/01_CUSTOMER_APP.md`](tasks/01_CUSTOMER_APP.md) | تطبيق العميل | C-01 إلى C-06 |
| [`home_services_provider_app/tasks/02_PROVIDER_APP.md`](../home_services_provider_app/tasks/02_PROVIDER_APP.md) | تطبيق الفني | P-01 إلى P-06 |
| [`home_services_admin/tasks/03_ADMIN_WEBSITE.md`](../home_services_admin/tasks/03_ADMIN_WEBSITE.md) | موقع الإدارة React | W-01 إلى W-03 |

مهام الأساس بالترتيب. مهام التطبيقات في نفس الصف يمكن تنفيذها بالتوازي، لأن كل Agent يعمل في مجلد مختلف.

| بعد انتهاء | يمكن بدء |
|---|---|
| F-01 وF-02 وF-03 | C-01، P-01، P-02، W-01، W-02 |
| F-04 | C-02، C-03 |
| F-05 | P-03، P-04 |
| F-06 | C-04 |
| F-07 | C-05، P-05 |
| F-08 | C-06، P-06، W-03 |
| كل ما سبق | F-09 |

داخل كل تطبيق تُنفَّذ المهام بترتيب أرقامها.

**إضافات اختيارية بعد F-09:** ‏Push Notifications بـFCM، تعديل السعر بعد الحجز، زيارة متابعة.

## 7. الفحص

```bash
node --test "supabase/tests/**/*.test.mjs"
dart format --output=none --set-exit-if-changed lib test packages
flutter analyze
flutter test            # من جذر المشروع ومن داخل packages/shared
```

أوامر فحص تطبيق الفني وموقع الإدارة في README الخاص بكل مجلد.

الاختبارات تركز على القاعدة: المطابقة، التعارض، الحالات، الصلاحيات، العمولة. وفي Flutter اختبارات قليلة للشاشات المهمة، واختبار رحلة واحد لكل تطبيق.

تشغيل `cron.schedule` يوضع في migration مستقلة تتخطاها اختبارات PGlite، ويُختبر `run_scheduled_tasks()` مباشرة. PGlite لا يحتوي `auth.uid()` ولا أدوار Supabase، فيضيفها ملف تجهيز صغير في الاختبارات.

## 8. تجهيز العرض (F-09)

- **التطبيقان:** ملفا APK في GitHub Releases.
- **بيانات جاهزة:** عملاء وفنيون وطلبات في كل الحالات، بأسماء وصور وهمية وصورة بطاقة نموذجية.
- **إعادة ضبط يومية** لبيانات العرض، لأن الحسابات التجريبية متاحة للجميع.
- **تنبيه في شاشة رفع البطاقة:** «نسخة تجريبية، لا ترفع بطاقة حقيقية».
- **README بالإنجليزية:** المشكلة، صور، فيديو قصير للرحلة، رسم البنية، أبرز الحلول التقنية، طريقة التشغيل، حسابات التجربة.
- **توقف المشروع:** Supabase [يوقف المشاريع المجانية قليلة النشاط خلال 7 أيام](https://supabase.com/docs/guides/platform/free-project-pausing)، ويمكن إعادة تشغيله من لوحة Supabase قبل أي عرض.

**ما يستحق الإبراز للعملاء:** منع الحجز المزدوج من داخل القاعدة، التفاوض اللحظي، إثبات الوصول بالـQR، والصلاحيات على مستوى الصف.

## 9. المطلوب للبدء

| المطلوب | الحالة |
|---|---|
| Flutter وAndroid SDK وNode.js | موجودة. تأكد أن `flutter --version` يعمل، لأنه لم ينتهِ أثناء الفحص |
| حساب Supabase مجاني ومشروع جديد | مطلوب منك |
| مفتاح Google Maps من Google Cloud Console | مطلوب منك قبل C-02، والخطوات أسفل الجدول |
| Docker، حساب SMS، حسابات المتاجر | غير مطلوبة |

**مفتاح Google Maps:** لتطبيق العميل فقط، ومفتاح منفصل لكل نظام.

| المفتاح | الـAPI المفعّل | التقييد |
|---|---|---|
| Android | Maps SDK for Android فقط | Application ID لتطبيق العميل + بصمة SHA-1 |
| iOS | Maps SDK for iOS فقط | Bundle ID لتطبيق العميل |

يحتاج المشروع في Google Cloud إلى تفعيل Billing. ضع Budget alert وحدًا يوميًا للاستخدام (Quota).

**الدخول التجريبي:** تُضاف الأرقام وأكوادها من إعدادات Supabase حسب [التوثيق](https://supabase.com/docs/guides/auth/testing-auth-flows#test-phone-sign-in-with-test-numbers)، مع قيم وهمية لمزود الـSMS وتاريخ انتهاء بعيد. الأرقام غير المضافة لن تستطيع الدخول، لذلك تظهر أزرار التجربة في شاشة الدخول.
