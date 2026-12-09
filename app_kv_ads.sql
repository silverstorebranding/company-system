-- 📢 صلاحيات شيت الإعلانات للميديا باير (زي جوزيف) — من غير ما يبقى أدمن
-- المشكلة: اللي معاه صلاحية 📢 الإعلانات بس كان بيكتب الأرقام ومش بتتحفظ (app_kv مقفول على الأدمن) فبتتمسح بعد الريفرش
-- الحل: أي حد معاه صلاحية ads أو meta_ads يقرا مفاتيح ads_* ويكتب شيته (ads_buyer_*) وأسماء البراندات (ads_buyers)
-- شغّله مرة واحدة في Supabase → SQL Editor. مش بيلغي أي صلاحية موجودة (بيزوّد بس).

create or replace function public.app_has_section(sec text) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select is_admin or (to_jsonb(allowed_sections) ? sec) from public.profiles where id = auth.uid()), false);
$$;

drop policy if exists "app_kv: ads read"   on public.app_kv;
drop policy if exists "app_kv: ads insert" on public.app_kv;
drop policy if exists "app_kv: ads update" on public.app_kv;

create policy "app_kv: ads read" on public.app_kv for select to authenticated
  using ((key like 'ads\_%') and (public.app_has_section('ads') or public.app_has_section('meta_ads')));

create policy "app_kv: ads insert" on public.app_kv for insert to authenticated
  with check ((key like 'ads\_buyer\_%' or key = 'ads_buyers') and public.app_has_section('ads'));

create policy "app_kv: ads update" on public.app_kv for update to authenticated
  using ((key like 'ads\_buyer\_%' or key = 'ads_buyers') and public.app_has_section('ads'))
  with check ((key like 'ads\_buyer\_%' or key = 'ads_buyers') and public.app_has_section('ads'));
