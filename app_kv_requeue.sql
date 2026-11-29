-- 🔁 إعادة رفع أوردرات Squad اللي عدّى عليها 24 ساعة ومترفعتش (زرار "رجّع للرفع" في 📥 الرسايل والمهام)
-- المشكلة: خدمة العملاء (مش أدمن) لما بيدوسوا الزرار بيطلع
--   "new row violates row-level security policy for table app_kv"
-- لأن مفتاح up_requeue مكانش مسموح يتكتب غير للأدمن.
-- الحل: أي حد داخل يقدر يقرا ويكتب المفتاح ده بس (مش بيفتح أي مفتاح تاني).
-- شغّله مرة واحدة في Supabase → SQL Editor. مش بيلغي أي صلاحية موجودة (بيزوّد بس).

drop policy if exists "app_kv: requeue read"   on public.app_kv;
drop policy if exists "app_kv: requeue insert" on public.app_kv;
drop policy if exists "app_kv: requeue update" on public.app_kv;

create policy "app_kv: requeue read" on public.app_kv for select to authenticated
  using (key = 'up_requeue');

create policy "app_kv: requeue insert" on public.app_kv for insert to authenticated
  with check (key = 'up_requeue');

create policy "app_kv: requeue update" on public.app_kv for update to authenticated
  using (key = 'up_requeue')
  with check (key = 'up_requeue');
