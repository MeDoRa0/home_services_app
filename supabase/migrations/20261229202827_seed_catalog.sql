-- The categories and areas the apps offer. `icon` is a name that the customer app maps to a picture.

insert into public.categories (name_ar, name_en, icon) values
  ('سباكة', 'Plumbing', 'plumbing'),
  ('كهرباء', 'Electrical', 'electrical'),
  ('نقاشة', 'Painting', 'painting'),
  ('تنظيف', 'Cleaning', 'cleaning'),
  ('نجارة', 'Carpentry', 'carpentry'),
  ('تكييف وتبريد', 'Air conditioning', 'air_conditioning'),
  ('أجهزة منزلية', 'Home appliances', 'appliances');

insert into public.areas (name_ar, name_en) values
  ('المعادي', 'Maadi'),
  ('مدينة نصر', 'Nasr City'),
  ('مصر الجديدة', 'Heliopolis'),
  ('التجمع الخامس', 'Fifth Settlement'),
  ('المقطم', 'Mokattam'),
  ('الزمالك', 'Zamalek'),
  ('وسط البلد', 'Downtown'),
  ('شبرا', 'Shubra');
