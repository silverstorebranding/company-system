-- 📨 إرسال فوكس (يومية الإرسال / ريتارجت) + 📤 البيكب / ↩️ المرتجعات / 🆕 بضاعة جديدة في المخزن
-- المشكلة: أي حد مش أدمن لما بيحفظ بيطلع
--   "new row violates row-level security policy for table app_kv"
-- لأن ersal_focus كان مسموح يتقرا بس، ومفاتيح شيتات المخزن (invs:...) مكانتش مسموحة خالص.
-- الحل: أي حد داخل يقدر يقرا ويكتب المفاتيح دي بس (مش بيفتح أي مفتاح تاني).
-- (الإضافة/الإخراج الفعلي من المخزن لسه للأدمن بس — ده من جوه السيستم)
-- شغّله مرة واحدة في Supabase → SQL Editor. مش بيلغي أي صلاحية موجودة (بيزوّد بس).

drop policy if exists "app_kv: ersal+invs read"   on public.app_kv;
drop policy if exists "app_kv: ersal+invs insert" on public.app_kv;
drop policy if exists "app_kv: ersal+invs update" on public.app_kv;

create policy "app_kv: ersal+invs read" on public.app_kv for select to authenticated
  using (key = 'ersal_focus' or key like 'invs:%');

create policy "app_kv: ersal+invs insert" on public.app_kv for insert to authenticated
  with check (key = 'ersal_focus' or key like 'invs:%');

create policy "app_kv: ersal+invs update" on public.app_kv for update to authenticated
  using (key = 'ersal_focus' or key like 'invs:%')
  with check (key = 'ersal_focus' or key like 'invs:%');
