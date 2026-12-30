# مهام الأساس المشترك (Supabase + packages/shared)

هذا الملف للـAgent المسؤول عن قاعدة البيانات والكود المشترك. القسم 2 هو **العقد** الذي تعتمد عليه ملفات التطبيقات الثلاثة.

- **اقرأ أولًا:** [`IMPLEMENTATION_PLAN.md`](../IMPLEMENTATION_PLAN.md) كاملًا.
- **ملفاتك:** `supabase/`، `packages/shared/`، `scripts/`، `.github/`، وملفات جذر المستودع.
- **ليست ملفاتك:** تطبيق العميل (`lib/` و`android/` و`ios/` و`test/` في الجذر)، ومجلدا `home_services_provider_app` و`home_services_admin`، ما عدا إنشائها فارغة في F-01 والتجهيز النهائي في F-09.

## 1. قواعد

1. العقد ثابت. إذا احتجت تغييره، عدّل القسم 2 في نفس المهمة واذكر التغيير في تقريرك.
2. لا تعدّل migration بعد تطبيقها على Supabase. أضف واحدة جديدة.
3. كل جدول عليه RLS مع `GRANT` صريح. كل RPC من نوع `security definer` لها `set search_path = ''`، وتتحقق من `auth.uid()`، ويُسحب تنفيذها من `public` و`anon`.
4. الـsecret key في `.env` محلي خارج Git، ويستخدمه `scripts/` فقط.
5. الأخطاء المتوقعة ترجع بـ`raise exception 'CODE'`، والتطبيق يترجم الكود إلى رسالة.

## 2. العقد

### 2.1 القيم الثابتة

| النوع | القيم |
|---|---|
| حالة الفني | `pending`, `verified`, `rejected` |
| حالة الطلب | `open`, `booked`, `completed`, `cancelled`, `expired` |
| حالة العرض | `active`, `accepted`, `withdrawn`, `closed` |
| حالة التفاوض | `active`, `agreed`, `confirmed`, `ended` |
| حالة الحجز | `confirmed`, `on_the_way`, `arrived`, `in_progress`, `awaiting_confirmation`, `completed`, `cancelled` |
| الدفع | `cash`, `instapay` |
| أسباب إلغاء العميل | `schedule_changed`, `problem_solved`, `found_faster`, `other` |
| أسباب إلغاء الفني | `emergency`, `health`, `cannot_reach`, `time_misjudged`, `customer_absent`, `other` |

الأموال `bigint` بالقرش وتنتهي أسماؤها بـ`_piasters`. الأوقات `timestamptz`.

### 2.2 الإعدادات (`settings`)

| المفتاح | القيمة |
|---|---|
| `commission_bps` | 200 (أي 2%) |
| `debt_limit_piasters` | 5000 |
| `completion_timeout_minutes` | 60 |
| `slot_buffer_minutes` | 60 |
| `renewal_hours` | 24 |
| `absent_wait_minutes` | 15 |
| `arrival_code_ttl_seconds` | 120 |
| `max_portfolio_images` | 6 |

### 2.3 الجداول التي يقرؤها التطبيق مباشرة

الأعمدة المهمة فقط. كل القراءات تخضع لـRLS.

«الجميع» تعني كل مستخدم سجّل الدخول، وليس `anon`. الإدارة تقرأ كل الصفوف في بعض الجداول، لذلك يحدد التطبيق دائمًا `id` صاحب الحساب عند قراءة بياناته.

| الجدول | الأعمدة | من يقرأ |
|---|---|---|
| `settings` | `key, value` | الجميع |
| `categories`, `areas` | `id, name_ar, name_en, is_active`، و`icon` في `categories` | الجميع |
| `profiles` | `id, full_name, phone, is_admin` | صاحبها |
| `provider_profiles` | `id, bio, status, rejection_reason` | صاحبها والإدارة |
| `provider_categories`, `provider_areas` | `provider_id`، و`category_id` أو `area_id` | صاحبها والإدارة |
| `provider_verifications` | `provider_id, id_front_path, id_back_path` | الإدارة فقط |
| `portfolio_images` | `id, provider_id, path` | الجميع |
| `addresses` | `id, label, area_id, street, building, floor, apartment, landmark, lat, lng, is_default` | صاحبها، وله الإضافة والتعديل والحذف مباشرة |
| `service_requests` | `id, customer_id, category_id, description, area_id, window_start, window_end, status, renewal_deadline, created_at` | العميل صاحبها، والفني المسموح له |
| `request_media` | `request_id, position, path` | من يستطيع قراءة الطلب |
| `offers` | `id, request_id, category_id, area_id, provider_id, price_piasters, arrival_at, deposit_piasters, cancellation_fee_piasters, status` | عميل الطلب، والفني صاحبها |
| `negotiations` | `id, request_id, offer_id, customer_id, provider_id, customer_name, provider_name, status` | الطرفان |
| `proposals` | `negotiation_id, version, author_id, price_piasters, arrival_at, deposit_piasters` | الطرفان |
| `chat_messages` | `id, negotiation_id, sender_id, body, image_path, created_at` | الطرفان والمحادثة مفتوحة |
| `bookings` | `id, request_id, negotiation_id, category_id, area_id, customer_id, provider_id, customer_name, provider_name, price_piasters, appointment_at, deposit_piasters, cancellation_fee_piasters, payment_method, status, completion_requested_at, customer_said_done, cancelled_by, cancel_reason, created_at` | الطرفان |
| `reviews` | `id, booking_id, provider_id, overall, quality, punctuality, professionalism, comment, reply, created_at` | الجميع |
| `notifications` | `id, audience, type, data, read_at, created_at` | صاحبها |
| `commission_entries` | `id, provider_id, booking_id, kind, amount_piasters, created_at`، و`kind` هي `commission` (موجبة) أو `settlement` (سالبة) | الفني صاحبها |

**الفني المسموح له بقراءة الطلب:** المؤهل حسب 5.2 في الخطة والطلب `open`، أو صاحب عرض `active` أو تفاوض أو حجز لم ينته. الفني الذي سبق أن ألغى حجزًا على الطلب ليس مؤهلًا له. بعد الإغلاق أو الإلغاء يفقد الفني الوصول للعنوان والصور، وتكفي بيانات `bookings` لعرض السجل.

**أين تُكتب هذه القاعدة:** التأهيل في `private.request_matches` فقط، ومنه تقرأ القائمة والإشعارات. القراءة في `private.provider_request_ids()` فقط، ومنها تقرأ سياسات الجداول والصور و`get_request`. المهام التالية تعدّل هاتين ولا تكرر الشرط.

**عنوان الطلب** نسخة مستقلة داخل `service_requests`، وأعمدته لا تُقرأ من الجدول بل من `get_request`. نفس الحساب قد يكون عميلًا وفنيًا، لذلك يحدد تطبيق العميل دائمًا `customer_id` عند قراءة طلباته.

**العناوين:** أول عنوان يصبح الافتراضي تلقائيًا، و`is_default` لا يتغير بعد ذلك إلا بـ`set_default_address`. حذف الافتراضي يترك المستخدم دون عنوان افتراضي.

### 2.4 الـRPC

**مشتركة**

| الدالة | الوصف |
|---|---|
| `complete_profile(p_full_name)` | حفظ الاسم أول مرة أو تعديله. ترجع `id, full_name, phone, is_admin` |
| `get_request(p_request_id)` | أعمدة الطلب في 2.3 مع `customer_name` و`address` (كائن بأعمدة العنوان) و`media_paths` بالترتيب. ترجع `NOT_FOUND` لمن لا يستطيع القراءة |
| `propose(p_negotiation_id, p_price_piasters, p_arrival_at, p_deposit_piasters)` | اقتراح جديد، ترجع رقم الإصدار. إذا كانت الحالة `agreed` تعود `active` |
| `accept_proposal(p_negotiation_id, p_version)` | قبول آخر اقتراح للطرف الآخر، فتصبح `agreed` |
| `end_negotiation(p_negotiation_id)` | إنهاء، ويعود العرض `active` |
| `send_message(p_negotiation_id, p_body, p_image_path)` | المحادثة مفتوحة طوال التفاوض والحجز غير المنتهي |
| `cancel_booking(p_booking_id, p_reason, p_note)` | القواعد تختلف حسب الطرف |
| `mark_notifications_read(p_audience, p_ids)` | `p_ids = null` تعني كل إشعارات هذا التطبيق |

**العميل**

| الدالة | الوصف |
|---|---|
| `set_default_address(p_address_id)` | عنوان افتراضي واحد |
| `create_request(p_category_id, p_description, p_address, p_window_start, p_window_end, p_media_paths)` | `p_address` نسخة `jsonb` بنفس أعمدة العنوان. ترجع `request_id` |
| `cancel_request(p_request_id, p_reason, p_note)` | للطلب `open` فقط |
| `reschedule_request(p_request_id, p_window_start, p_window_end)` | بعد إلغاء الفني وقبل `renewal_deadline`، ثم تصبح `null`. ترجع `INVALID_TRANSITION` لطلب لم يلغه فني، و`REQUEST_NOT_OPEN` بعد المهلة |
| `list_providers(p_category_id, p_area_id)` | تصفح، والترتيب يتغير يوميًا بتوقيت القاهرة وليس بالتقييم. `null` تعني الكل. ترجع صفوفًا: `provider_id, full_name, bio, categories, rating, reviews_count, completed_count, is_new` |
| `get_provider_public(p_provider_id)` | نفس حقول `list_providers` مع `areas` و`portfolio` (قائمة `id, path`). للفني الموثق، ولصاحب الملف في أي حالة للمعاينة |
| `list_offers(p_request_id)` | العروض `active` و`accepted`، الأقدم أولًا. ترجع صفوفًا: `offer_id, provider_id, provider_name, rating, reviews_count, completed_count, is_new, price_piasters, arrival_at, deposit_piasters, cancellation_fee_piasters, status, created_at` |
| `start_negotiation(p_offer_id)` | ترجع `negotiation_id`. شروط العرض تصبح الاقتراح رقم 1 باسم الفني |
| `confirm_booking(p_negotiation_id, p_version, p_payment_method)` | ترجع `booking_id`. تكرار النداء يرجع نفس الحجز |
| `issue_arrival_code(p_booking_id)` | ترجع `code` و`expires_at`، والحالة `on_the_way` فقط |
| `respond_completion(p_booking_id, p_done)` | `true` يغلق فورًا، `false` يُسجَّل فقط |
| `submit_review(p_booking_id, p_overall, p_quality, p_punctuality, p_professionalism, p_comment)` | مرة واحدة بعد `completed` |

**الفني**

| الدالة | الوصف |
|---|---|
| `submit_provider_profile(p_full_name, p_bio, p_category_ids, p_area_ids, p_id_front_path, p_id_back_path)` | تسجيل أو إعادة إرسال بعد الرفض، فتصبح `pending`. تحفظ الاسم في `profiles` أيضًا |
| `update_provider_profile(p_bio, p_category_ids, p_area_ids)` | للفني `verified` فقط، دون مراجعة جديدة |
| `add_portfolio_image(p_path)` | ترجع `id` الصورة. الملف يُرفع أولًا، والحد من `settings` |
| `delete_portfolio_image(p_id)` | تحذف السطر فقط، ثم يحذف التطبيق الملف من Storage |
| `list_available_requests()` | الطلبات المناسبة، الأحدث أولًا، و`PROVIDER_NOT_VERIFIED` لغير الموثق. ترجع صفوفًا: `request_id, customer_name, category_id, area_id, description, window_start, window_end, created_at, has_my_offer` |
| `submit_offer(p_request_id, p_price_piasters, p_arrival_at, p_deposit_piasters, p_cancellation_fee_piasters)` | ترجع `offer_id`. الموعد داخل فترة العميل وغير متعارض |
| `withdraw_offer(p_offer_id)` | للعرض `active` دون تفاوض مفتوح |
| `start_trip(p_booking_id)` | `confirmed` ← `on_the_way` |
| `confirm_arrival(p_booking_id, p_code)` | ترجع `{ok, error}`، انظر الملاحظة |
| `start_work(p_booking_id)` | `arrived` ← `in_progress` |
| `request_completion(p_booking_id)` | `in_progress` ← `awaiting_confirmation` |
| `resume_work(p_booking_id)` | `awaiting_confirmation` ← `in_progress` |
| `reply_review(p_review_id, p_body)` | رد واحد نهائي |
| `get_wallet()` | `debt_piasters`, `limit_piasters`, `is_blocked`. للفني `verified` فقط |
| `settle_debt_demo()` | سداد تجريبي يصفّر المديونية |

**الإدارة**

| الدالة | الوصف |
|---|---|
| `admin_list_providers(p_status)` | `null` تعني كل الحالات، والأقدم إرسالًا أولًا. ترجع صفوفًا: `provider_id, full_name, phone, status, submitted_at` |
| `admin_get_provider(p_provider_id)` | ترجع `provider_id, full_name, phone, bio, status, rejection_reason, submitted_at, categories, areas, id_front_path, id_back_path` |
| `admin_review_provider(p_provider_id, p_approve, p_reason)` | للحالة `pending` فقط، والسبب إلزامي عند الرفض. لا يراجع المسؤول حسابه كفني (`FORBIDDEN`) |

**قيم الحسابات والفنيين:**

- `categories` و`areas` في النتائج قوائم من `id, name_ar, name_en`. الدالة التي لم يُذكر لها ناتج لا ترجع شيئًا.
- الحد الأقصى للنص بعد حذف المسافات من الطرفين: الاسم 80 حرفًا، والنبذة 1000، وسبب الرفض 500. النص الفارغ مرفوض بـ`INVALID_INPUT`.
- التخصصات والمناطق المرسلة كلها مفعّلة، وواحد على الأقل من كل نوع.
- مسار صورة غير موجودة أو ليست في مجلد المستخدم يرجع `INVALID_INPUT`.
- `phone` كما يخزنه Supabase Auth، أي بكود الدولة ودون `+`، و`null` لحساب البريد.

**قيم العناوين والطلبات:**

- الحد الأقصى: اسم العنوان 40 حرفًا، والشارع 200، والعمارة 40، والدور 20، والشقة 20، والعلامة المميزة 200، ووصف الطلب 1000، وملاحظة الإلغاء 500. الشارع والعمارة إلزاميان.
- `lat` و`lng` معًا أو `null` معًا.
- 5 صور كحد أقصى للطلب، من مجلد المستخدم في `request-media`، ولا تُستخدم الصورة في طلبين.
- نهاية الفترة بعد بدايتها وبعد الوقت الحالي. البداية قد تكون مرّت، مثل طلب «اليوم من 2 إلى 5» الساعة 3.

**قيم العروض والتفاوض:**

- السعر من 1 إلى 100000000 قرش. العربون ورسوم المشوار من 0 إلى السعر، و0 تعني لا يوجد، و`null` مرفوض. رسوم المشوار من العرض ولا تتغير في التفاوض، فلا يقل السعر المقترح عنها.
- موعد الوصول في العرض والاقتراح في المستقبل، وداخل فترة العميل دون لحظة نهايتها، ويبعد `slot_buffer_minutes` على الأقل عن كل حجز للفني. القاعدة في `private.require_arrival` فقط، وتُفحص أيضًا عند القبول.
- العرض يظل `active` أثناء التفاوض، ويصبح `accepted` عند تثبيت الحجز، و`closed` عند إلغاء الطلب أو حجزه مع غيره. عرض `active` واحد لكل فني على الطلب.
- يستطيع أي طرف الاقتراح في أي وقت والتفاوض `active` أو `agreed`، حتى بعد اقتراحه هو. قبول اقتراح النفس يرجع `NOT_YOUR_TURN`.
- تكرار `start_negotiation` لنفس العرض يرجع نفس التفاوض، وتكرار `accept_proposal` لنفس الإصدار لا يفعل شيئًا.
- الرسالة نص أو صورة أو الاثنان. النص 1000 حرف كحد أقصى، والصورة من مجلد المستخدم في `chat-media` ولا تُرسل مرتين. إشعار `message_received` واحد غير مقروء لكل محادثة.
- **المحادثة المفتوحة** معرّفة في `private.open_chat_ids()` فقط، ومنها تقرأ الرسائل والصور و`send_message`.
- كل RPC تغيّر عرضًا أو تفاوضًا تقفل الطلب أولًا. `private.close_offers(p_request_id)` تنهي التفاوض المفتوح وتغلق العروض `active` وترسل `offer_closed`.

**قيم الحجز والتنفيذ:**

- `confirm_booking` تتحقق بالترتيب: `REQUEST_NOT_OPEN`، ثم `INVALID_TRANSITION` لتفاوض منتهٍ، ثم `TERMS_CHANGED`، ثم `NOT_AGREED`، ثم `PROVIDER_BLOCKED`، ثم موعد الوصول. وسيلة دفع غير معروفة ترجع `INVALID_INPUT`.
- حجز واحد غير ملغي لكل طلب، وحجز واحد لكل تفاوض.
- خطوات الفني كلها في `private.advance_booking`، وترسل للعميل `completion_requested` عند طلب الإنهاء و`booking_status_changed` في الباقي. `data` فيها `request_id` و`booking_id`.
- كود الوصول 8 أرقام. إصدار كود جديد يلغي السابق. `CODE_EXPIRED` تعني أن العميل يجب أن يعرض كودًا جديدًا، وترجع أيضًا بعد 5 محاولات خاطئة.
- `resume_work` تمسح `completion_requested_at` و`customer_said_done`، فتبدأ المهلة من جديد في المرة التالية.
- الدالة التي تنهي حجزًا تقفل الطلب ثم الحجز ثم التفاوض ثم الفني، بهذا الترتيب. `send_message` تعتمد على قفل التفاوض حتى لا تُحفظ رسالة بعد إغلاق المحادثة.

**قيم الإلغاء والإغلاق والتقييم:**

- `cancel_booking`: العميل من `confirmed` إلى `in_progress`، والفني من `confirmed` إلى `arrived`. سبب من قائمة الطرف الآخر يرجع `INVALID_INPUT`. الملاحظة 500 حرف كحد أقصى ولا يقرؤها أي طرف.
- عند الإلغاء يصبح التفاوض `ended` والعرض `closed`، ويعود وقت الفني متاحًا.
- `renewal_deadline` = وقت إلغاء الفني + `renewal_hours`. العميل يستلم `request_needs_new_time` إذا انتهت الفترة، وإلا `booking_cancelled`. إذا انتهت الفترة لاحقًا قبل المهلة يستلم `request_needs_new_time` وقتها.
- الفنيون المناسبون يستلمون `request_reopened` عند إلغاء الفني، و`request_available` بعد اختيار موعد جديد.
- `respond_completion` بـ`false` ترسل `customer_not_done` مرة واحدة لكل طلب إنهاء. الإغلاق التلقائي يرسل للعميل `booking_status_changed`.
- العمولة تُقرَّب لأسفل إلى أقرب قرش. `debt_limit_reached` يُرسل فقط عند الوصول إلى الحد.
- الطلب المفتوح يصبح `expired` بعد نهاية فترته وبعد `renewal_deadline` إن وُجد، حتى لو كان التفاوض `agreed`. الإشعار `request_expired_no_new_time` إذا كانت المهلة بعد نهاية الفترة، ثم `request_expired_no_agreement` إذا وُجد عرض `active`، وإلا `request_expired_no_offers`.
- التعليق ورد الفني 1000 حرف كحد أقصى لكل منهما. `rating` متوسط `overall` بخانتين عشريتين، و`null` دون تقييمات. `is_new` تعني عدم وجود حجز `completed`.
- `private.run_scheduled_tasks()` في schema غير مكشوف، ولا يستدعيها أي تطبيق.

**ملاحظة `confirm_arrival`:** الكود الخاطئ يجب أن يزيد عدد المحاولات. استخدام `raise exception` يلغي هذه الزيادة مع الـtransaction، لذلك ترجع الدالة `{"ok": false, "error": "CODE_INVALID"}` بدل رفع خطأ.

### 2.5 أكواد الأخطاء

`NOT_AUTHENTICATED`, `FORBIDDEN`, `NOT_FOUND`, `INVALID_INPUT`, `INVALID_TRANSITION`, `PROVIDER_NOT_VERIFIED`, `PROVIDER_BLOCKED` (المديونية), `REQUEST_NOT_OPEN`, `OFFER_EXISTS`, `NEGOTIATION_ACTIVE`, `NOT_YOUR_TURN`, `TERMS_CHANGED`, `NOT_AGREED`, `ARRIVAL_PASSED`, `OUTSIDE_WINDOW`, `PROVIDER_TIME_CONFLICT`, `CODE_INVALID`, `CODE_EXPIRED`, `TOO_EARLY`, `CHAT_CLOSED`, `ALREADY_REVIEWED`, `ALREADY_REPLIED`, `LIMIT_REACHED`.

### 2.6 الإشعارات

القاعدة تخزن النوع والبيانات، والتطبيق يكتب النص حسب اللغة. `data` تحمل المعرفات المطلوبة للفتح.

| `audience` | `type` | يفتح |
|---|---|---|
| `customer` | `offer_received`, `request_needs_new_time` | الطلب |
| `customer` | `request_expired_no_offers`, `request_expired_no_agreement`, `request_expired_no_new_time` | طلب جديد |
| `customer` | `booking_status_changed`, `completion_requested`, `booking_cancelled` | الحجز |
| `provider` | `request_available`, `offer_closed`, `request_reopened` | الطلب، أو القائمة إذا لم يعد متاحًا |
| `provider` | `booking_confirmed`, `customer_not_done`, `booking_cancelled` | الحجز |
| `provider` | `account_verified`, `account_rejected` | حالة الحساب |
| `provider` | `review_received`, `debt_limit_reached` | التقييمات، المحفظة |
| الاثنان | `proposal_received`, `proposal_accepted`, `negotiation_ended`, `message_received` | التفاوض |

### 2.7 Storage

| الـbucket | النوع | القراءة |
|---|---|---|
| `portfolio` | عام | الجميع |
| `request-media` | خاص | من يستطيع قراءة الطلب |
| `chat-media` | خاص | طرفا المحادثة وهي مفتوحة |
| `identity` | خاص | الإدارة فقط |

المسار دائمًا `{user_id}/{uuid}.jpg`، ولا يرفع المستخدم إلا داخل مجلده. صور فقط، بحد أقصى 5MB.

النوع `image/jpeg` فقط، والـ`uuid` بحروف صغيرة. الملف لا يُستبدل بعد رفعه، ويحذف المستخدم ملفاته من `portfolio` فقط. ملفات `portfolio` تُفتح برابطها العام دون دخول.

### 2.8 Realtime

مفعّل على: `notifications`, `service_requests`, `offers`, `negotiations`, `proposals`, `chat_messages`, `bookings`. التطبيق يعيد القراءة أيضًا عند فتحه وعند عودة الاتصال.

### 2.9 بيانات العرض

- `npm run seed` ينشئ الحسابات ويرفع الصور ثم يستدعي `reset_demo_data()`. الدالة لـ`service_role` والمهمة اليومية فقط (1:00 UTC)، ولا يستدعيها أي تطبيق.
- الحساب التجريبي معرّف بـ`demo_role` في `app_metadata`: `customer_1` و`customer_2`، و`provider_1` إلى `provider_5`، و`admin`. الدخول المتاح للجميع هو `customer_1` و`provider_1` فقط، وحساب المسؤول بكلمة مروره.
- الضبط يحذف كل بيانات هذه الحسابات ويعيدها، ولا يلمس الحسابات الأخرى ولا `is_admin`.
- `provider_4` جديد دون تقييمات، و`provider_5` حالته `pending`. مديونية `provider_1` ‏3300 قرش.
- بين `customer_1` و`provider_1` تفاوض آخر اقتراح فيه من الفني، وحجز `on_the_way` لتجربة كود الوصول. ولـ`customer_1` حجز `completed` دون تقييم.
- الحجز `awaiting_confirmation` يُغلق وحده بعد ساعة من الضبط، مثل أي حجز، ثم يمكن تقييمه.
- الصور مرفوعة بمسار ثابت (`private.demo_image`). صورة أعمال يحذفها زائر تعود بـ`npm run seed` وليس بالضبط اليومي.

## 3. المهام

### F-01 هيكل المستودع

- Dart workspace فيه تطبيق العميل في الجذر و`packages/shared`. تطبيق الفني في مجلد مستقل `home_services_provider_app`، ومشروع Vite React TypeScript في مجلد مستقل `home_services_admin`.
- `supabase init`، وربط المشروع، وتجهيز PGlite مع ملف يضيف `auth.uid()` وأدوار `anon` و`authenticated`.
- الإعدادات من `--dart-define-from-file=env.json`، مع `env.example.json` فيه أسماء المفاتيح دون قيم. الملفات الحقيقية في `.gitignore`.
- GitHub Actions يشغّل أوامر القسم 4.

**القبول:** المشاريع الثلاثة تعمل فارغة، والأوامر تنجح، و`npx supabase db push` يعمل على المشروع المستضاف دون Docker. إذا احتاج Docker، توقف واذكر ذلك.

### F-02 التصميم والدخول (`packages/shared`)

- Theme فاتح: العميل `#0F766E` والفني `#1E3A5F`، ولون مساعد `#F59E0B`، وخط Cairo ملف داخل المشروع.
- مكونات: أزرار، حقول، بطاقات، شارة حالة، تقييم بالنجوم، Timeline، وحالات التحميل والفراغ والخطأ.
- ملفات ARB عربي وإنجليزي، والعربية هي الافتراضية، والاختيار محفوظ.
- شاشة رقم الموبايل ثم OTP، وزر «جرّب الآن» يدخل بالحساب التجريبي مباشرة.
- أدوات مشتركة: عرض السعر من القرش، والوقت بتوقيت القاهرة، وتحويل أكواد الأخطاء إلى رسائل.

**القبول:** تغيير اللغة يقلب الاتجاه. رقم غير تجريبي يعرض رسالة مفهومة بدل خطأ تقني.

### F-03 الحسابات والفنيون

- الجداول والـRPC الخاصة بـ`profiles` والفني والإدارة وصور الأعمال، وجدول `notifications`، والـbuckets، والـmodels والـrepositories المقابلة في `shared`.
- `is_admin` لا يتغير من أي تطبيق.

**القبول:** غير المسؤول لا يقرأ `provider_verifications` ولا ملفات `identity`، ولا يستطيع توثيق نفسه.

### F-04 الطلبات والمطابقة والإشعارات

- العناوين والطلبات، والقسم 5.2 من الخطة، والـmodels والـrepositories.
- مركز إشعارات مشترك في `shared` يعرض إشعارات التطبيق الحالي ويستقبل callback للفتح.
- `provider_time_blocks` أُنشئ هنا لأن المطابقة تحتاجه، ودون foreign key على `bookings`.

**القبول:** كل حالات 5.2 لها اختبارات ناجحة. الفني غير المؤهل أو غير الموثق لا يقرأ الطلب من الجدول أو الـRPC. الفني لا يرى طلبًا أنشأه بنفسه.

### F-05 العروض والتفاوض والمحادثة

- الجداول والـRPC، وشاشة محادثة مشتركة في `shared` (نص وصور)، وبطاقة اقتراح قابلة لإعادة الاستخدام.
- `get_wallet` وجدول `commission_entries` هنا لأن منع العرض وشاشة P-03 يحتاجان المديونية. الجدول دون foreign key على `bookings` وفارغ حتى F-07. `has_my_offer` (ثابتة الآن)، وإغلاق العروض والتفاوض في `cancel_request`، وإضافة أصحاب العروض والتفاوض إلى `private.provider_request_ids()`.

**القبول:** تفاوض واحد مفتوح لكل طلب. لا يقبل الطرف اقتراحه. قبول إصدار قديم يرجع `TERMS_CHANGED`. الفني المدين بـ5000 قرش لا يرسل عرضًا.

### F-06 الحجز والتنفيذ

- `confirm_booking` والـtime blocks وكل انتقالات القسم 5.1 وكود الوصول (5.3).
- إضافة foreign key من `provider_time_blocks.booking_id` و`commission_entries.booking_id` إلى `bookings`، وأصحاب الحجوزات غير المنتهية إلى `private.provider_request_ids()` و`private.open_chat_ids()`.
- `confirm_booking` تقفل الطلب ثم التفاوض، وتتحقق من كل الشروط، ثم تغلق العروض الأخرى.

**القبول:** كل انتقال غير مسموح يرجع `INVALID_TRANSITION`. حجزان متعارضان لنفس الفني ينجح أولهما فقط. الكود المنتهي أو المستخدم مرفوض، وبعد 5 محاولات يُلغى.

### F-07 الإلغاء والإغلاق والتقييم والعمولة

- `cancel_booking` حسب قواعد القسم 4 في الخطة، و`run_scheduled_tasks()` (5.4)، والتقييم والرد، والعمولة عند `completed` فقط.
- استبعاد الفني الذي ألغى حجزًا على الطلب من `private.request_matches`.
- `customer_absent` متاح في `on_the_way` بعد 15 دقيقة من الموعد، ويحوّل الطلب إلى `cancelled`. قبلها يرجع `TOO_EARLY`.
- `cron.schedule` في migration مستقلة تتخطاها اختبارات PGlite.
- إكمال `rating` و`reviews_count` و`completed_count` و`is_new` في `list_providers` و`get_provider_public` و`list_offers`، فهي قيم ثابتة الآن.

**القبول:** سعر 50000 قرش ينتج عمولة 1000. عند مديونية 4999 يُسمح وعند 5000 يُمنع. رد `false` لا يغير موعد الإغلاق. الإلغاء أثناء الشغل متاح للعميل فقط ودون عمولة. إلغاء الفني يعيد الطلب `open` مع `renewal_deadline`، ولا يظهر له نفس الطلب مرة أخرى.

### F-08 بيانات العرض

- المناطق والتخصصات موجودة من migration باسم `seed_catalog`. `scripts/seed.mjs` ينشئ حسابات Auth من `.env`، ودالة `reset_demo_data()` تعيد بيانات العرض وتعمل يوميًا.
- الحسابات: عميلان، و5 فنيين (منهم واحد `pending` وواحد جديد دون تقييمات)، ومسؤول بالبريد وكلمة مرور. الأسماء والصور وهمية، وصورة البطاقة نموذجية مكتوب عليها «نموذج».
- `service_role` ليس له وصول إلى `profiles`، لذلك تُضبط `is_admin` لحساب المسؤول التجريبي بـSQL وليس بالـsecret key.
- طلبات وحجوزات في كل الحالات، بأوقات نسبية من الوقت الحالي.

**القبول:** تشغيل السكربت مرتين لا يكرر البيانات. بعد الضبط يجد الحساب التجريبي شيئًا مفيدًا في كل شاشة رئيسية.

### F-09 تجهيز العرض النهائي

بعد انتهاء مهام التطبيقات الثلاثة. نفّذ القسم 8 من الخطة: ملفا APK، وREADME بالإنجليزية بالصور.

رفع الملفات على GitHub Releases يحتاج موافقة صاحب المشروع وقت التنفيذ. الفيديو يسجله صاحب المشروع، ويجهز الـAgent سيناريو من 6 خطوات.

**القبول:** رحلة كاملة بملفي APK: طلب ← عرض ← تفاوض ← حجز ← كود وصول ← إنهاء ← تقييم.

## 4. الفحص

```bash
node --test "supabase/tests/**/*.test.mjs"
dart format --output=none --set-exit-if-changed apps packages
flutter analyze
flutter test        # من داخل packages/shared
```

**التقرير:** الملفات المتغيرة، نتيجة كل أمر، تغييرات العقد، وما لم يُختبر.
