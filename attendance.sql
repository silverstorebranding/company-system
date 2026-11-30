-- 🕘 الحضور والانصراف (قسم "🕘 الحضور والانصراف")
-- شغّله مرة واحدة في Supabase → SQL Editor. مش بيغيّر أي حاجة موجودة (بيزوّد بس).
-- - كل موظف بيسجّل لنفسه بس (الوقت بييجي من السيرفر، مش من الموبايل)
-- - الموظف بيشوف تسجيلاته هو بس · الأدمن بيشوف الكل وبيقدر يمسح
-- - مكان المكتب: app_kv بمفتاح att_cfg = { lat, lng, radius } — أي حد داخل يقدر يقراه، والأدمن بس اللي بيكتبه

create table if not exists public.attendance (
  id         bigserial primary key,
  user_id    uuid not null default auth.uid(),
  user_name  text,
  kind       text not null check (kind in ('in', 'out')),
  at         timestamptz not null default now(),
  day        date not null default ((now() at time zone 'Africa/Cairo')::date),
  lat        double precision,
  lng        double precision,
  acc        double precision,
  dist_m     double precision,
  in_range   boolean,
  device     text
);
create index if not exists attendance_day_idx  on public.attendance (day);
create index if not exists attendance_user_idx on public.attendance (user_id, day);

alter table public.attendance enable row level security;

drop policy if exists "attendance: insert own"   on public.attendance;
drop policy if exists "attendance: read own/admin" on public.attendance;
drop policy if exists "attendance: admin delete" on public.attendance;

-- بيسجّل لنفسه بس، وبالوقت الحالي بتاع السيرفر (مايقدرش يكتب وقت قديم أو جديد)
create policy "attendance: insert own" on public.attendance for insert to authenticated
  with check (user_id = auth.uid() and at between now() - interval '2 minutes' and now() + interval '2 minutes');

create policy "attendance: read own/admin" on public.attendance for select to authenticated
  using (user_id = auth.uid() or exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin));

create policy "attendance: admin delete" on public.attendance for delete to authenticated
  using (exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_admin));

-- 📍 مكان المكتب: أي حد داخل يقرا att_cfg (عشان يعرف هو في النطاق ولا لأ)
drop policy if exists "app_kv: att_cfg read" on public.app_kv;
create policy "app_kv: att_cfg read" on public.app_kv for select to authenticated
  using (key = 'att_cfg');
