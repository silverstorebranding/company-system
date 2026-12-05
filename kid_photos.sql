-- 📷 صور أشكال Kidzzly في المخزن (زرار 📷 جنب كل شكل)
-- المشكلة: موظفين المخزن (مش أدمن) لما يحفظوا الصورة بيطلع
--   "new row violates row-level security policy"
-- الحل: أي حد داخل يقدر يرفع صور على bucket sheets، ويقرا ويكتب مفاتيح الصور بس (kidph:...)
-- شغّله مرة واحدة في Supabase → SQL Editor. مش بيلغي أي صلاحية موجودة (بيزوّد بس).

insert into storage.buckets (id, name, public) values ('sheets', 'sheets', true)
  on conflict (id) do update set public = true;
drop policy if exists "sheets: upload" on storage.objects;
create policy "sheets: upload" on storage.objects for insert to authenticated with check (bucket_id = 'sheets');

drop policy if exists "app_kv: kidph read"   on public.app_kv;
drop policy if exists "app_kv: kidph insert" on public.app_kv;
drop policy if exists "app_kv: kidph update" on public.app_kv;

create policy "app_kv: kidph read" on public.app_kv for select to authenticated
  using (key like 'kidph:%');

create policy "app_kv: kidph insert" on public.app_kv for insert to authenticated
  with check (key like 'kidph:%');

create policy "app_kv: kidph update" on public.app_kv for update to authenticated
  using (key like 'kidph:%')
  with check (key like 'kidph:%');
