-- ❌ "QP رفض ليه؟" في صفحة رفع الأوردرات: الأوردرات اللي QP رفضها بتتحفظ في app_kv (مفتاح qp_rejects)
-- عشان ماتختفيش لما الشيت يتجاب تاني. من غير الملف ده: اللي بيرفع ومش أدمن الحفظ بيفشل من غير ما يبان.
-- شغّله مرة واحدة في Supabase → SQL Editor. مش بيلغي أي صلاحية موجودة (بيزوّد بس).

drop policy if exists "app_kv: qp rejects read"   on public.app_kv;
drop policy if exists "app_kv: qp rejects insert" on public.app_kv;
drop policy if exists "app_kv: qp rejects update" on public.app_kv;

create policy "app_kv: qp rejects read" on public.app_kv for select to authenticated
  using (key = 'qp_rejects');
create policy "app_kv: qp rejects insert" on public.app_kv for insert to authenticated
  with check (key = 'qp_rejects');
create policy "app_kv: qp rejects update" on public.app_kv for update to authenticated
  using (key = 'qp_rejects') with check (key = 'qp_rejects');
