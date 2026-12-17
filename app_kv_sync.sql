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
