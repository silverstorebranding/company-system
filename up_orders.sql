-- 📤 رفع الأوردرات: أوردرات Squad تظهر لكل الحسابات اللي بترفع (مش بس الأدمن)
-- المشكلة: صلاحيات جدول orders (RLS) بتخلّي الحساب اللي مش أدمن يشوف أوردراته هو بس
--          فحساب زي سمية لما يفتح الرفع مابيظهرلوش غير أوردراتها (يعني تقريبًا مفيش أوردرات Squad)
-- الحل: دوال بتقرا الأوردرات للرفع بس لأي حد داخل — من غير ما تفتح الجدول نفسه
-- شغّله مرة واحدة في Supabase → SQL Editor.

create or replace function public.up_orders(p_from timestamptz default null, p_at timestamptz default null, p_ids text[] default null, p_off int default 0, p_lim int default 1000)
returns setof public.orders language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if p_ids is not null then
    return query select * from public.orders where id::text = any(p_ids);
  elsif p_at is not null then
    return query select * from public.orders where created_at = p_at limit 1;
  else
    return query select * from public.orders where created_at > coalesce(p_from, now() - interval '1 day')
      order by created_at asc offset greatest(coalesce(p_off, 0), 0) limit least(greatest(coalesce(p_lim, 1000), 1), 1000);
  end if;
end $$;

create or replace function public.up_orders_count(p_from timestamptz)
returns bigint language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  return (select count(*) from public.orders where created_at > p_from);
end $$;

create or replace function public.up_profiles()
returns jsonb language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', id, 'username', username, 'full_name', full_name)) from public.profiles), '[]'::jsonb);
end $$;

grant execute on function public.up_orders(timestamptz, timestamptz, text[], int, int) to authenticated;
grant execute on function public.up_orders_count(timestamptz) to authenticated;
grant execute on function public.up_profiles() to authenticated;
