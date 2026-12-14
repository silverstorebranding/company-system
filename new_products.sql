-- 🆕 رفع المنتجات الجديدة: سمية (أو أي حد معاه صلاحية new_products) تقرا وتكتب مفاتيح np_* في app_kv
-- شغّله مرة واحدة في Supabase → SQL Editor. مش بيلغي أي صلاحية موجودة (بيزوّد بس).

create or replace function public.app_np_ok() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select is_admin or (to_jsonb(allowed_sections) ? 'new_products')
                   or (coalesce(full_name, '') || ' ' || coalesce(username, '')) ~* '(سمي|سومي|somay|sumay|somai|sumai|somia|sumia|somya|sumya)'
                   from public.profiles where id = auth.uid()), false);
$$;

drop policy if exists "app_kv: np read"   on public.app_kv;
drop policy if exists "app_kv: np insert" on public.app_kv;
drop policy if exists "app_kv: np update" on public.app_kv;

create policy "app_kv: np read" on public.app_kv for select to authenticated
  using (key like 'np\_%' and public.app_np_ok());
create policy "app_kv: np insert" on public.app_kv for insert to authenticated
  with check (key like 'np\_%' and public.app_np_ok());
create policy "app_kv: np update" on public.app_kv for update to authenticated
  using (key like 'np\_%' and public.app_np_ok()) with check (key like 'np\_%' and public.app_np_ok());
