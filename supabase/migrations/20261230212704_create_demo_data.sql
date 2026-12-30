-- The data of the public demo. Anyone can sign in to the demo accounts and change what is in them,
-- so reset_demo_data() deletes all of it and adds it again. scripts/seed.mjs creates the accounts,
-- marks each one with a demo_role in its app_metadata, uploads the images, and runs the reset. A
-- daily job runs it after that.
--
-- The rows are inserted directly, because the RPCs refuse times in the past. All times are relative
-- to the reset. Whatever is open stays open for more than a day, until the next reset.

-- Helpers

create function private.demo_account(p_role text) returns uuid
language plpgsql stable set search_path = '' as $$
declare
  v_ids uuid[] := array(
    select u.id from auth.users u where u.raw_app_meta_data ->> 'demo_role' = p_role
  );
begin
  if cardinality(v_ids) <> 1 then
    raise exception 'Expected one demo account with the role %, but found %. Run scripts/seed.mjs.',
      p_role, cardinality(v_ids);
  end if;
  return v_ids[1];
end;
$$;

-- scripts/seed.mjs uploads each image to this path, in the folder of its owner.
create function private.demo_image(p_user_id uuid, p_number int) returns text
language sql stable set search_path = '' as $$
  select format('%s/00000000-0000-4000-8000-%s.jpg', p_user_id, lpad(p_number::text, 12, '0'))
$$;

-- A clock time in Cairo, some days from today.
create function private.demo_time(p_days int, p_clock time) returns timestamptz
language sql stable set search_path = '' as $$
  select ((now() at time zone 'Africa/Cairo')::date + p_days + p_clock) at time zone 'Africa/Cairo'
$$;

create function private.add_demo_provider(
  p_user_id uuid, p_full_name text, p_bio text, p_status text, p_submitted_at timestamptz,
  p_icons text[], p_areas text[]
) returns void
language plpgsql set search_path = '' as $$
begin
  perform private.save_profile(p_user_id, p_full_name);
  insert into public.provider_profiles (id, bio, status, submitted_at)
  values (p_user_id, p_bio, p_status, p_submitted_at);
  insert into public.provider_verifications (provider_id, id_front_path, id_back_path)
  values (p_user_id, private.demo_image(p_user_id, 1), private.demo_image(p_user_id, 2));
  perform private.save_provider_services(
    p_user_id,
    array(select c.id from public.categories c where c.icon = any (p_icons)),
    array(select a.id from public.areas a where a.name_en = any (p_areas))
  );
end;
$$;

-- An open request at one of the customer's saved addresses.
create function private.add_demo_request(
  p_customer_id uuid, p_address_label text, p_icon text, p_description text,
  p_window_start timestamptz, p_window_end timestamptz, p_created_at timestamptz
) returns uuid
language plpgsql set search_path = '' as $$
declare
  v_id uuid;
begin
  insert into public.service_requests (
    customer_id, category_id, description, area_id,
    street, building, floor, apartment, landmark, lat, lng,
    window_start, window_end, created_at
  )
  select
    p_customer_id, c.id, p_description, a.area_id,
    a.street, a.building, a.floor, a.apartment, a.landmark, a.lat, a.lng,
    p_window_start, p_window_end, p_created_at
  from public.addresses a, public.categories c
  where a.user_id = p_customer_id and a.label = p_address_label and c.icon = p_icon
  returning id into strict v_id;
  return v_id;
end;
$$;

create function private.add_demo_offer(
  p_request_id uuid, p_provider_id uuid, p_price bigint, p_arrival_at timestamptz,
  p_deposit bigint, p_fee bigint, p_created_at timestamptz
) returns uuid
language sql set search_path = '' as $$
  insert into public.offers (
    request_id, category_id, area_id, provider_id,
    price_piasters, arrival_at, deposit_piasters, cancellation_fee_piasters, created_at
  )
  select
    r.id, r.category_id, r.area_id, p_provider_id,
    p_price, p_arrival_at, p_deposit, p_fee, p_created_at
  from public.service_requests r where r.id = p_request_id
  returning id
$$;

-- Like start_negotiation: the offer becomes the first proposal.
create function private.add_demo_negotiation(p_offer_id uuid, p_status text) returns uuid
language plpgsql set search_path = '' as $$
declare
  v_id uuid;
begin
  insert into public.negotiations (
    request_id, offer_id, customer_id, provider_id, customer_name, provider_name, status, created_at
  )
  select r.id, o.id, c.id, p.id, c.full_name, p.full_name, p_status, o.created_at
  from public.offers o
  join public.service_requests r on r.id = o.request_id
  join public.profiles c on c.id = r.customer_id
  join public.profiles p on p.id = o.provider_id
  where o.id = p_offer_id
  returning id into strict v_id;

  insert into public.proposals (
    negotiation_id, version, author_id, price_piasters, arrival_at, deposit_piasters, created_at
  )
  select v_id, 1, o.provider_id, o.price_piasters, o.arrival_at, o.deposit_piasters, o.created_at
  from public.offers o where o.id = p_offer_id;
  return v_id;
end;
$$;

-- Books an open request on the terms of one offer, and moves the booking and the request to their
-- status. The work of a completed booking took two hours.
create function private.add_demo_booking(
  p_request_id uuid, p_provider_id uuid, p_price bigint, p_appointment_at timestamptz,
  p_status text, p_cancelled_by text default null, p_cancel_reason text default null
) returns uuid
language plpgsql set search_path = '' as $$
declare
  v_is_cancelled   constant boolean := p_status = 'cancelled';
  v_finished_at    constant timestamptz := p_appointment_at + interval '2 hours';
  v_offer_id       uuid;
  v_negotiation_id uuid;
  v_id             uuid;
begin
  v_offer_id := private.add_demo_offer(
    p_request_id, p_provider_id, p_price, p_appointment_at, 0, 5000,
    (select r.created_at + interval '20 minutes'
     from public.service_requests r where r.id = p_request_id)
  );
  v_negotiation_id := private.add_demo_negotiation(
    v_offer_id, case when v_is_cancelled then 'ended' else 'confirmed' end
  );
  update public.offers set status = case when v_is_cancelled then 'closed' else 'accepted' end
  where id = v_offer_id;

  insert into public.bookings (
    request_id, negotiation_id, category_id, area_id,
    customer_id, provider_id, customer_name, provider_name,
    price_piasters, appointment_at, deposit_piasters, cancellation_fee_piasters, payment_method,
    status, completion_requested_at, customer_said_done, cancelled_by, cancel_reason, created_at
  )
  select
    r.id, n.id, r.category_id, r.area_id,
    n.customer_id, n.provider_id, n.customer_name, n.provider_name,
    p_price, p_appointment_at, 0, 5000, 'cash',
    p_status,
    case p_status when 'awaiting_confirmation' then now() when 'completed' then v_finished_at end,
    case when p_status = 'completed' then true end,
    p_cancelled_by, p_cancel_reason, r.created_at + interval '1 hour'
  from public.negotiations n
  join public.service_requests r on r.id = n.request_id
  where n.id = v_negotiation_id
  returning id into strict v_id;

  insert into public.provider_time_blocks (provider_id, booking_id, starts_at, slot, active)
  values (
    p_provider_id, v_id, p_appointment_at,
    tstzrange(
      p_appointment_at,
      p_appointment_at + make_interval(mins => private.setting('slot_buffer_minutes')::int)
    ),
    not v_is_cancelled
  );
  if p_status = 'completed' then
    insert into public.commission_entries (
      provider_id, booking_id, kind, amount_piasters, created_at
    )
    values (
      p_provider_id, v_id, 'commission',
      p_price * private.setting('commission_bps') / 10000, v_finished_at
    );
  end if;

  update public.service_requests
  set status = case
    when p_status = 'completed' then 'completed'
    when p_cancelled_by = 'customer' then 'cancelled'
    when p_cancelled_by = 'provider' then 'open'
    else 'booked'
  end
  where id = p_request_id;
  return v_id;
end;
$$;

-- A completed booking from some days ago. p_stars are overall, quality, punctuality, and
-- professionalism, or null for a booking without a review.
create function private.add_demo_history(
  p_customer_id uuid, p_address_label text, p_icon text, p_description text, p_provider_id uuid,
  p_price bigint, p_days_ago int, p_stars int[], p_comment text, p_reply text
) returns void
language plpgsql set search_path = '' as $$
declare
  v_appointment_at constant timestamptz := private.demo_time(-p_days_ago, '11:00');
  v_booking_id     uuid;
begin
  v_booking_id := private.add_demo_booking(
    private.add_demo_request(
      p_customer_id, p_address_label, p_icon, p_description,
      private.demo_time(-p_days_ago, '10:00'), private.demo_time(-p_days_ago, '14:00'),
      v_appointment_at - interval '1 day'
    ),
    p_provider_id, p_price, v_appointment_at, 'completed'
  );
  if p_stars is not null then
    insert into public.reviews (
      booking_id, provider_id, overall, quality, punctuality, professionalism,
      comment, reply, created_at
    )
    values (
      v_booking_id, p_provider_id, p_stars[1], p_stars[2], p_stars[3], p_stars[4],
      p_comment, p_reply, v_appointment_at + interval '3 hours'
    );
  end if;
end;
$$;

-- The steps of the reset

-- Requests go first, in the order of the RPCs: they lock a request before its provider. Profiles
-- stay, because is_admin is in there.
create function private.delete_demo_data() returns void
language plpgsql set search_path = '' as $$
declare
  v_ids constant uuid[] := array(
    select u.id from auth.users u where u.raw_app_meta_data ->> 'demo_role' is not null
  );
begin
  delete from public.service_requests where customer_id = any (v_ids);
  delete from public.provider_profiles where id = any (v_ids);
  delete from public.addresses where user_id = any (v_ids);
  delete from public.notifications where user_id = any (v_ids);
end;
$$;

create function private.add_demo_accounts() returns void
language plpgsql set search_path = '' as $$
declare
  v_customer_1 constant uuid := private.demo_account('customer_1');
  v_customer_2 constant uuid := private.demo_account('customer_2');
begin
  perform private.save_profile(v_customer_1, 'سارة أحمد');
  perform private.save_profile(v_customer_2, 'محمد علي');
  perform private.save_profile(private.demo_account('admin'), 'مسؤول المنصة');

  insert into public.addresses (
    user_id, label, area_id, street, building, floor, apartment, landmark, lat, lng, created_at
  )
  select
    place.user_id, place.label, a.id, place.street, place.building, place.floor, place.apartment,
    place.landmark, place.lat, place.lng, now() - interval '60 days' + place.position * interval '1 day'
  from (
    values
      (1, v_customer_1, 'المنزل', 'Maadi', 'شارع 9', '24', '3', '7', 'بجوار محطة المترو', 29.9602, 31.2569),
      (2, v_customer_1, 'الشغل', 'Nasr City', 'شارع عباس العقاد', '15', '5', null, null, 30.0561, 31.3374),
      (3, v_customer_2, 'المنزل', 'Heliopolis', 'شارع بغداد', '8', '2', '4', 'أمام الحديقة', 30.0886, 31.3225),
      (4, v_customer_2, 'بيت العيلة', 'Fifth Settlement', 'شارع التسعين الجنوبي', '102', null, null, null, null, null)
  ) as place (
    position, user_id, label, area, street, building, floor, apartment, landmark, lat, lng
  )
  join public.areas a on a.name_en = place.area
  order by place.position;

  perform private.add_demo_provider(
    private.demo_account('provider_1'), 'كريم محمود',
    'فني سباكة وأجهزة منزلية، خبرة 12 سنة. بكشف على المشكلة وأوضح السعر قبل ما أبدأ.',
    'verified', now() - interval '60 days',
    array['plumbing', 'appliances', 'air_conditioning'],
    array['Maadi', 'Nasr City', 'Heliopolis', 'Fifth Settlement']
  );
  perform private.add_demo_provider(
    private.demo_account('provider_2'), 'محمود السيد',
    'كهربائي وفني تكييف، خبرة 8 سنين في الشقق والمكاتب.',
    'verified', now() - interval '55 days',
    array['electrical', 'air_conditioning'],
    array['Maadi', 'Nasr City', 'Heliopolis']
  );
  perform private.add_demo_provider(
    private.demo_account('provider_3'), 'أحمد حسن',
    'نقاشة ونجارة وتشطيبات، بتسليم في الميعاد وتنظيف المكان بعد الشغل.',
    'verified', now() - interval '50 days',
    array['painting', 'carpentry'],
    array['Maadi', 'Nasr City', 'Fifth Settlement', 'Mokattam']
  );
  perform private.add_demo_provider(
    private.demo_account('provider_4'), 'يوسف إبراهيم',
    'صيانة منزلية عامة وتنظيف. جديد على التطبيق وبأسعار مناسبة.',
    'verified', now() - interval '2 days',
    array['cleaning', 'plumbing', 'air_conditioning'],
    array['Maadi', 'Nasr City', 'Heliopolis', 'Zamalek']
  );
  perform private.add_demo_provider(
    private.demo_account('provider_5'), 'مصطفى عادل',
    'نجار موبيليا وأبواب، خبرة 5 سنين.',
    'pending', now() - interval '5 hours',
    array['carpentry'],
    array['Shubra', 'Downtown']
  );

  -- A provider can delete the files of this bucket, and only seed.mjs brings a file back. Until
  -- then its row is left out.
  insert into public.portfolio_images (provider_id, path, created_at)
  select image.provider_id, o.name, now() - interval '40 days' + image.number * interval '1 day'
  from (
    select private.demo_account(portfolio.role), portfolio.number
    from (
      values
        ('provider_1', 1), ('provider_1', 2), ('provider_1', 3),
        ('provider_2', 1), ('provider_2', 2), ('provider_2', 3),
        ('provider_3', 1), ('provider_3', 2)
    ) as portfolio (role, number)
  ) as image (provider_id, number)
  join storage.objects o
    on o.bucket_id = 'portfolio' and o.name = private.demo_image(image.provider_id, image.number);
end;
$$;

-- Completed bookings, which give the providers their ratings and their debts. The first provider
-- owes 33 of the 50 pounds that block new offers.
create function private.add_demo_past() returns void
language plpgsql set search_path = '' as $$
declare
  v_customer_1 constant uuid := private.demo_account('customer_1');
  v_customer_2 constant uuid := private.demo_account('customer_2');
  v_provider_1 constant uuid := private.demo_account('provider_1');
  v_provider_2 constant uuid := private.demo_account('provider_2');
  v_provider_3 constant uuid := private.demo_account('provider_3');
  v_request_id uuid;
begin
  perform private.add_demo_history(
    v_customer_2, 'المنزل', 'plumbing', 'تغيير خلاط الحمام', v_provider_1, 45000, 30,
    array[5, 5, 5, 5], 'شغل ممتاز ووصل في ميعاده.', 'شكرًا لحضرتك، تحت أمرك في أي وقت.'
  );
  perform private.add_demo_history(
    v_customer_2, 'بيت العيلة', 'appliances', 'الغسالة بتطلع صوت عالي', v_provider_1, 60000, 22,
    array[4, 4, 3, 5], 'صلّح الغسالة كويس بس اتأخر نص ساعة.', 'آسف على التأخير، الطريق كان زحمة.'
  );
  perform private.add_demo_history(
    v_customer_2, 'المنزل', 'plumbing', 'تسريب في مواسير المطبخ', v_provider_1, 80000, 15,
    array[5, 5, 4, 5], 'لقى مكان التسريب بسرعة ومن غير تكسير.', null
  );
  perform private.add_demo_history(
    v_customer_1, 'المنزل', 'plumbing', 'تركيب سخان جديد', v_provider_1, 50000, 12,
    array[5, 5, 5, 5], 'محترم ونضيف في شغله، هكلمه تاني أكيد.', 'ده من ذوق حضرتك.'
  );
  perform private.add_demo_history(
    v_customer_2, 'المنزل', 'air_conditioning', 'تنظيف التكييف قبل الصيف', v_provider_1, 35000, 8,
    null, null, null
  );
  insert into public.commission_entries (provider_id, kind, amount_piasters, created_at)
  values (v_provider_1, 'settlement', -2100, private.demo_time(-20, '18:00'));

  perform private.add_demo_history(
    v_customer_2, 'المنزل', 'electrical', 'تغيير لوحة الكهرباء', v_provider_2, 70000, 25,
    array[5, 5, 5, 5], 'فاهم شغله جدًا.', 'شكرًا لحضرتك.'
  );
  perform private.add_demo_history(
    v_customer_1, 'المنزل', 'air_conditioning', 'شحن فريون', v_provider_2, 55000, 18,
    array[4, 5, 4, 4], 'التكييف رجع يبرد زي الأول.', null
  );
  perform private.add_demo_history(
    v_customer_2, 'المنزل', 'electrical', 'تركيب نجف', v_provider_2, 25000, 9,
    array[3, 4, 2, 4], 'الشغل كويس لكن الميعاد اتغير مرتين.', null
  );
  -- Without a review, so the demo customer can write one.
  perform private.add_demo_history(
    v_customer_1, 'الشغل', 'electrical', 'فيشتين مش شغالين في المكتب', v_provider_2, 35000, 3,
    null, null, null
  );

  perform private.add_demo_history(
    v_customer_2, 'بيت العيلة', 'painting', 'دهان أوضة الأطفال', v_provider_3, 120000, 28,
    array[5, 5, 5, 5], 'الألوان طلعت زي ما طلبنا بالظبط.', 'مبروك عليكم الأوضة.'
  );
  perform private.add_demo_history(
    v_customer_1, 'المنزل', 'carpentry', 'تركيب رفوف في الصالة', v_provider_3, 90000, 11,
    array[4, 4, 5, 4], 'رفوف متينة وشكلها حلو.', null
  );

  -- Bookings and requests that ended in another way
  v_request_id := private.add_demo_request(
    v_customer_2, 'المنزل', 'plumbing', 'تغيير سيفون الحمام',
    private.demo_time(-4, '12:00'), private.demo_time(-4, '16:00'), private.demo_time(-5, '19:00')
  );
  perform private.add_demo_booking(
    v_request_id, v_provider_1, 30000, private.demo_time(-4, '13:00'),
    'cancelled', 'customer', 'schedule_changed'
  );
  v_request_id := private.add_demo_request(
    v_customer_1, 'المنزل', 'cleaning', 'تنظيف شقة بعد التشطيب',
    private.demo_time(-5, '10:00'), private.demo_time(-5, '15:00'), private.demo_time(-6, '20:00')
  );
  update public.service_requests set status = 'cancelled', cancel_reason = 'found_faster'
  where id = v_request_id;
  v_request_id := private.add_demo_request(
    v_customer_1, 'الشغل', 'cleaning', 'تنظيف سجاد المكتب',
    private.demo_time(-2, '10:00'), private.demo_time(-2, '13:00'), private.demo_time(-3, '18:00')
  );
  update public.service_requests set status = 'expired' where id = v_request_id;

  insert into public.notifications (user_id, audience, type, data, read_at, created_at)
  values
    (
      v_customer_1, 'customer', 'request_expired_no_offers',
      jsonb_build_object('request_id', v_request_id),
      private.demo_time(-2, '14:00'), private.demo_time(-2, '13:00')
    ),
    (
      v_provider_1, 'provider', 'account_verified', '{}',
      now() - interval '59 days', now() - interval '59 days'
    );
  insert into public.notifications (user_id, audience, type, data, created_at)
  select
    v_provider_1, 'provider', 'review_received',
    jsonb_build_object('booking_id', r.booking_id, 'review_id', r.id), r.created_at
  from public.reviews r
  where r.provider_id = v_provider_1 and r.reply is null;
end;
$$;

-- Open requests: one with offers to compare, one in a negotiation, one that needs a new time, and
-- two that wait for the first offer.
create function private.add_demo_open_requests() returns void
language plpgsql set search_path = '' as $$
declare
  v_customer_1     constant uuid := private.demo_account('customer_1');
  v_customer_2     constant uuid := private.demo_account('customer_2');
  v_provider_1     constant uuid := private.demo_account('provider_1');
  v_provider_4     constant uuid := private.demo_account('provider_4');
  v_request_id     uuid;
  v_negotiation_id uuid;
  v_booking_id     uuid;
begin
  v_request_id := private.add_demo_request(
    v_customer_1, 'المنزل', 'air_conditioning', 'التكييف مش بيبرد كويس ومحتاج تنظيف وشحن فريون',
    private.demo_time(2, '12:00'), private.demo_time(2, '18:00'), now() - interval '5 hours'
  );
  perform private.add_demo_offer(
    v_request_id, private.demo_account('provider_2'), 45000, private.demo_time(2, '13:00'),
    0, 5000, now() - interval '4 hours'
  );
  perform private.add_demo_offer(
    v_request_id, v_provider_1, 52000, private.demo_time(2, '16:00'),
    10000, 5000, now() - interval '3 hours'
  );
  perform private.add_demo_offer(
    v_request_id, v_provider_4, 38000, private.demo_time(2, '15:00'),
    0, 3000, now() - interval '2 hours'
  );
  insert into public.notifications (user_id, audience, type, data, created_at)
  select
    v_customer_1, 'customer', 'offer_received',
    jsonb_build_object('request_id', o.request_id, 'offer_id', o.id), o.created_at
  from public.offers o where o.request_id = v_request_id;

  -- The last proposal is the provider's, so the demo customer can accept it and book.
  v_request_id := private.add_demo_request(
    v_customer_1, 'المنزل', 'plumbing', 'حنفية المطبخ بتسرب، والمياه وصلت لدولاب الحوض',
    private.demo_time(3, '10:00'), private.demo_time(3, '14:00'), now() - interval '9 hours'
  );
  insert into public.request_media (request_id, position, path)
  values (v_request_id, 1, private.demo_image(v_customer_1, 1));
  perform private.add_demo_offer(
    v_request_id, v_provider_4, 35000, private.demo_time(3, '12:30'),
    0, 3000, now() - interval '7 hours'
  );
  v_negotiation_id := private.add_demo_negotiation(
    private.add_demo_offer(
      v_request_id, v_provider_1, 40000, private.demo_time(3, '11:00'),
      10000, 5000, now() - interval '8 hours'
    ),
    'active'
  );
  insert into public.proposals (
    negotiation_id, version, author_id, price_piasters, arrival_at, deposit_piasters, created_at
  )
  values
    (
      v_negotiation_id, 2, v_customer_1, 32000, private.demo_time(3, '11:00'), 0,
      now() - interval '90 minutes'
    ),
    (
      v_negotiation_id, 3, v_provider_1, 36000, private.demo_time(3, '11:00'), 0,
      now() - interval '60 minutes'
    );
  insert into public.chat_messages (negotiation_id, sender_id, body, created_at)
  values
    (
      v_negotiation_id, v_customer_1, 'السلام عليكم، السعر شامل الحنفية الجديدة؟',
      now() - interval '100 minutes'
    ),
    (
      v_negotiation_id, v_provider_1, 'وعليكم السلام، شامل التركيب والخامات من غير الحنفية نفسها',
      now() - interval '95 minutes'
    ),
    (
      v_negotiation_id, v_customer_1, 'تمام، الحنفية عندي. بعت لحضرتك سعر أقل ومن غير عربون',
      now() - interval '89 minutes'
    ),
    (
      v_negotiation_id, v_provider_1, 'موافق من غير عربون، وده أقل سعر أقدر عليه',
      now() - interval '59 minutes'
    );
  insert into public.notifications (user_id, audience, type, data, read_at, created_at)
  select
    news.user_id, news.audience, news.type,
    jsonb_build_object('request_id', v_request_id, 'negotiation_id', v_negotiation_id),
    news.read_at, news.created_at
  from (
    values
      (
        v_provider_1, 'provider', 'proposal_received',
        now() - interval '80 minutes', now() - interval '90 minutes'
      ),
      (v_customer_1, 'customer', 'proposal_received', null, now() - interval '60 minutes'),
      (v_customer_1, 'customer', 'message_received', null, now() - interval '59 minutes')
  ) as news (user_id, audience, type, read_at, created_at);

  -- The provider cancelled, and the window is over.
  v_request_id := private.add_demo_request(
    v_customer_1, 'الشغل', 'carpentry', 'باب المكتب مش بيقفل كويس',
    private.demo_time(-1, '10:00'), private.demo_time(-1, '14:00'), private.demo_time(-2, '17:00')
  );
  v_booking_id := private.add_demo_booking(
    v_request_id, private.demo_account('provider_3'), 30000, private.demo_time(-1, '12:00'),
    'cancelled', 'provider', 'emergency'
  );
  update public.service_requests
  set renewal_deadline = now() + make_interval(hours => private.setting('renewal_hours')::int)
  where id = v_request_id;
  insert into public.notifications (user_id, audience, type, data)
  values (
    v_customer_1, 'customer', 'request_needs_new_time',
    jsonb_build_object('request_id', v_request_id, 'booking_id', v_booking_id)
  );

  v_request_id := private.add_demo_request(
    v_customer_2, 'المنزل', 'plumbing', 'ماسورة الحمام بتنقط ومحتاجة تغيير',
    private.demo_time(2, '09:00'), private.demo_time(2, '13:00'), now() - interval '2 hours'
  );
  insert into public.notifications (user_id, audience, type, data, created_at)
  values (
    v_provider_1, 'provider', 'request_available',
    jsonb_build_object('request_id', v_request_id), now() - interval '2 hours'
  );
  perform private.add_demo_request(
    v_customer_2, 'بيت العيلة', 'appliances', 'الغسالة مش بتصرف المياه',
    private.demo_time(3, '14:00'), private.demo_time(3, '18:00'), now() - interval '6 hours'
  );
end;
$$;

-- One booking in each step.
create function private.add_demo_current_bookings() returns void
language plpgsql set search_path = '' as $$
declare
  v_customer_1 constant uuid := private.demo_account('customer_1');
  v_customer_2 constant uuid := private.demo_account('customer_2');
  v_provider_1 constant uuid := private.demo_account('provider_1');
  v_provider_2 constant uuid := private.demo_account('provider_2');
  v_booking_id uuid;
begin
  perform private.add_demo_booking(
    private.add_demo_request(
      v_customer_1, 'المنزل', 'painting', 'دهان الصالة وأوضة النوم',
      private.demo_time(1, '10:00'), private.demo_time(1, '14:00'), private.demo_time(-1, '15:00')
    ),
    private.demo_account('provider_3'), 250000, private.demo_time(1, '11:00'), 'confirmed'
  );

  -- Between the two public accounts, so one can show the arrival code and the other can scan it.
  v_booking_id := private.add_demo_booking(
    private.add_demo_request(
      v_customer_1, 'الشغل', 'plumbing', 'سخان الحمام مش بيسخن',
      private.demo_time(0, '10:00'), private.demo_time(0, '16:00'), private.demo_time(-1, '16:00')
    ),
    v_provider_1, 45000, private.demo_time(0, '12:00'), 'on_the_way'
  );
  insert into public.notifications (user_id, audience, type, data, created_at)
  select
    b.customer_id, 'customer', 'booking_status_changed',
    jsonb_build_object('request_id', b.request_id, 'booking_id', b.id),
    now() - interval '20 minutes'
  from public.bookings b where b.id = v_booking_id;

  -- It completes by itself after completion_timeout_minutes, and then the customer can review it.
  v_booking_id := private.add_demo_booking(
    private.add_demo_request(
      v_customer_1, 'المنزل', 'electrical', 'النور بيفصل لوحده',
      private.demo_time(-1, '16:00'), private.demo_time(-1, '20:00'), private.demo_time(-2, '16:00')
    ),
    v_provider_2, 30000, private.demo_time(-1, '17:00'), 'awaiting_confirmation'
  );
  insert into public.notifications (user_id, audience, type, data)
  select
    b.customer_id, 'customer', 'completion_requested',
    jsonb_build_object('request_id', b.request_id, 'booking_id', b.id)
  from public.bookings b where b.id = v_booking_id;

  v_booking_id := private.add_demo_booking(
    private.add_demo_request(
      v_customer_2, 'المنزل', 'appliances', 'التلاجة مش بتبرد',
      private.demo_time(1, '16:00'), private.demo_time(1, '20:00'), private.demo_time(-1, '18:00')
    ),
    v_provider_1, 40000, private.demo_time(1, '17:00'), 'confirmed'
  );
  insert into public.notifications (user_id, audience, type, data, created_at)
  select
    b.provider_id, 'provider', 'booking_confirmed',
    jsonb_build_object('request_id', b.request_id, 'booking_id', b.id), b.created_at
  from public.bookings b where b.id = v_booking_id;

  perform private.add_demo_booking(
    private.add_demo_request(
      v_customer_2, 'بيت العيلة', 'plumbing', 'تأسيس سباكة مطبخ صغير',
      private.demo_time(0, '08:00'), private.demo_time(0, '12:00'), private.demo_time(-1, '14:00')
    ),
    v_provider_1, 60000, private.demo_time(0, '09:00'), 'in_progress'
  );
  perform private.add_demo_booking(
    private.add_demo_request(
      v_customer_2, 'المنزل', 'electrical', 'تركيب مروحة سقف',
      private.demo_time(0, '09:00'), private.demo_time(0, '13:00'), private.demo_time(-1, '13:00')
    ),
    v_provider_2, 28000, private.demo_time(0, '10:00'), 'arrived'
  );
end;
$$;

revoke all on function
  private.demo_account(text),
  private.demo_image(uuid, int),
  private.demo_time(int, time),
  private.add_demo_provider(uuid, text, text, text, timestamptz, text[], text[]),
  private.add_demo_request(uuid, text, text, text, timestamptz, timestamptz, timestamptz),
  private.add_demo_offer(uuid, uuid, bigint, timestamptz, bigint, bigint, timestamptz),
  private.add_demo_negotiation(uuid, text),
  private.add_demo_booking(uuid, uuid, bigint, timestamptz, text, text, text),
  private.add_demo_history(uuid, text, text, text, uuid, bigint, int, int[], text, text),
  private.delete_demo_data(),
  private.add_demo_accounts(),
  private.add_demo_past(),
  private.add_demo_open_requests(),
  private.add_demo_current_bookings()
from public, anon, authenticated;

-- For scripts/seed.mjs, which has only the Data API, and for the daily job. It does not make the
-- demo admin an admin, because then the secret key could make anyone one.
create function public.reset_demo_data() returns void
language plpgsql security definer set search_path = '' as $$
begin
  -- Two resets at the same time would add everything twice.
  perform pg_advisory_xact_lock(hashtext('reset_demo_data'));
  perform private.delete_demo_data();
  perform private.add_demo_accounts();
  perform private.add_demo_past();
  perform private.add_demo_open_requests();
  perform private.add_demo_current_bookings();
end;
$$;

revoke all on function public.reset_demo_data() from public, anon, authenticated;
grant execute on function public.reset_demo_data() to service_role;
