-- 🎨 Creatives (في 🛍️ المنتجات الجديدة وإرسال فوكس): زرار لكل منتج بيفتح فولدر الدرايف
-- التخزين: app_kv مفتاح np_creatives — أي حد داخل يقدر يقراه ويضيف/يعدّل (المسح للأدمن من جوه السيستم)
-- شغّله مرة واحدة في Supabase → SQL Editor. مش بيلغي أي صلاحية موجودة (بيزوّد بس).

drop policy if exists "app_kv: creatives read"   on public.app_kv;
drop policy if exists "app_kv: creatives insert" on public.app_kv;
drop policy if exists "app_kv: creatives update" on public.app_kv;

create policy "app_kv: creatives read" on public.app_kv for select to authenticated
  using (key = 'np_creatives');
create policy "app_kv: creatives insert" on public.app_kv for insert to authenticated
  with check (key = 'np_creatives');
create policy "app_kv: creatives update" on public.app_kv for update to authenticated
  using (key = 'np_creatives') with check (key = 'np_creatives');
