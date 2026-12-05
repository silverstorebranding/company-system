-- ✏️ تعديل أوردر موجود — يشتغل لكل الحسابات (مش بس الأدمن)
-- المشكلة: صلاحيات الجداول (RLS) بتخلّي الموظفة تشوف أوردراتها هي بس، فحسابات مش بتلاقي أوردر بالرقم وحسابات تانية بتلاقيه
-- الحل: دوال بتدوّر وتعدّل برقم الموبايل لأي حد داخل (القسم مفتوح للكل) — من غير ما تفتح الجداول نفسها
-- شغّله مرة واحدة في Supabase → SQL Editor.

create or replace function public.order_edit_search(p_tail text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare t text := right(regexp_replace(coalesce(p_tail, ''), '\D', '', 'g'), 9); r jsonb;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if length(t) < 9 then return jsonb_build_object('easy', '[]'::jsonb, 'squad', '[]'::jsonb, 'up', '[]'::jsonb); end if;
  select jsonb_build_object(
    'easy',  coalesce((select jsonb_agg(to_jsonb(e)) from (select * from public.easy_orders where payload->>'phone' like '%' || t || '%' order by seq desc limit 50) e), '[]'::jsonb),
    'squad', coalesce((select jsonb_agg(to_jsonb(o)) from (select * from public.orders where customer_phone like '%' || t || '%' order by created_at desc limit 50) o), '[]'::jsonb),
    'up',    coalesce((select jsonb_agg(jsonb_build_object('serial', o->>'serial', 'phone', o->>'phone', 'at', h->>'at'))
                       from public.app_kv k, jsonb_array_elements(coalesce(k.value->'list', '[]'::jsonb)) h, jsonb_array_elements(coalesce(h->'orders', '[]'::jsonb)) o
                       where k.key = 'up_history' and coalesce(o->>'phone', '') like '%' || t || '%'), '[]'::jsonb)
  ) into r;
  return r;
end $$;

create or replace function public.order_edit_squad(p_id text, p_name text, p_phone text, p_address text, p_details text, p_amount numeric, p_cancel boolean default false)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if p_cancel then update public.orders set status = 'cancelled' where id::text = p_id;
  else update public.orders set customer_name = p_name, customer_phone = p_phone, customer_address = p_address, order_details = p_details, amount = p_amount where id::text = p_id; end if;
end $$;

create or replace function public.order_edit_easy(p_seq bigint, p_payload jsonb, p_cancel boolean default false)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  if p_cancel then update public.easy_orders set status = 'cancelled', payload = p_payload where seq = p_seq;
  else update public.easy_orders set payload = p_payload where seq = p_seq; end if;
end $$;

grant execute on function public.order_edit_search(text) to authenticated;
grant execute on function public.order_edit_squad(text, text, text, text, text, numeric, boolean) to authenticated;
grant execute on function public.order_edit_easy(bigint, jsonb, boolean) to authenticated;
