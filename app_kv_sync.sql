-- ☁️ كل الأجهزة تشوف نفس الداتا (مزامنة الإعدادات والليستات اللي كانت على الجهاز بس)
-- السيستم بقى بيحفظ الحاجات دي على app_kv بمفاتيح بتبدأ بـ sync:
--   (أسعار QP في الأسعار، إعدادات البوصلة، ماب حالات QP، رقم عميل QP، تارجت المخزن، ليستات البوالص المتصوّرة،
--    مراجعة البيكب، أعمدة الشيت الإضافية، …)
-- + مفتاح up_urg_ok (أوردرات Squad اللي اتضمت في الرفع) — عشان نوران وأي حد مش أدمن يشوف نفس العدد.
-- من غير الملف ده: الأدمن بس هو اللي بيتزامن، وأي حد تاني بيفضل شايف اللي على جهازه.
-- شغّله مرة واحدة في Supabase → SQL Editor. مش بيلغي أي صلاحية موجودة (بيزوّد بس).

drop policy if exists "app_kv: sync read"   on public.app_kv;
drop policy if exists "app_kv: sync insert" on public.app_kv;
drop policy if exists "app_kv: sync update" on public.app_kv;

create policy "app_kv: sync read" on public.app_kv for select to authenticated
  using (key like 'sync:%' or key = 'up_urg_ok');

create policy "app_kv: sync insert" on public.app_kv for insert to authenticated
  with check (key like 'sync:%' or key = 'up_urg_ok');

create policy "app_kv: sync update" on public.app_kv for update to authenticated
  using (key like 'sync:%' or key = 'up_urg_ok')
  with check (key like 'sync:%' or key = 'up_urg_ok');

-- =====================================================================
-- 📤 رفع الأوردرات / Squad: كل اللي معاه صلاحية "📤 رفع الأوردرات" يشوف نفس الأرقام اللي الأدمن شايفها
-- المشكلة: الصفحة بتقرا مفاتيح مشتركة (آخر أوردر Squad اتاخد، اللي اترفع/اتشال، المؤجل، إعادة الرفع، …)
--   ولو الحساب مش أدمن الـ RLS بيرجّعها فاضية من غير error → كل حساب بيبدأ من نقطة مختلفة فالأرقام بتختلف
--   (ده اللي بيخلّي نوران / سمية / الأدمن كل واحد شايف رقم Squad مختلف)
-- =====================================================================
create or replace function public.app_has_section(sec text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select is_admin or (to_jsonb(allowed_sections) ? sec) from public.profiles where id = auth.uid()), false);
$$;

create or replace function public.app_up_key(k text) returns boolean
language sql immutable as $$
  select k in ('up_done_keys', 'up_history', 'up_postponed', 'up_cutoff', 'up_requeue', 'up_urg_ok',
               'squad_last_at', 'squad_page_notes', 'easy_sources', 'qp_deleted_log')
      or k like 'easy\_last\_seq%' or k like 'easy\_last\_excel\_id%';
$$;

drop policy if exists "app_kv: upload read"   on public.app_kv;
drop policy if exists "app_kv: upload insert" on public.app_kv;
drop policy if exists "app_kv: upload update" on public.app_kv;
create policy "app_kv: upload read" on public.app_kv for select to authenticated
  using (public.app_up_key(key) and public.app_has_section('qp_upload'));
create policy "app_kv: upload insert" on public.app_kv for insert to authenticated
  with check (public.app_up_key(key) and public.app_has_section('qp_upload'));
create policy "app_kv: upload update" on public.app_kv for update to authenticated
  using (public.app_up_key(key) and public.app_has_section('qp_upload'))
  with check (public.app_up_key(key) and public.app_has_section('qp_upload'));

-- أوردرات Squad والطلبات المستعجلة وأوردرات EasyOrders: اللي بيرفع لازم يشوفهم كلهم (مش بتوعه بس)
drop policy if exists "orders: upload read" on public.orders;
create policy "orders: upload read" on public.orders for select to authenticated
  using (public.app_has_section('qp_upload'));

drop policy if exists "urgent_orders: upload read"   on public.urgent_orders;
drop policy if exists "urgent_orders: upload update" on public.urgent_orders;
create policy "urgent_orders: upload read" on public.urgent_orders for select to authenticated
  using (public.app_has_section('qp_upload'));
create policy "urgent_orders: upload update" on public.urgent_orders for update to authenticated
  using (public.app_has_section('qp_upload')) with check (public.app_has_section('qp_upload'));

drop policy if exists "easy_orders: upload read" on public.easy_orders;
create policy "easy_orders: upload read" on public.easy_orders for select to authenticated
  using (public.app_has_section('qp_upload'));
