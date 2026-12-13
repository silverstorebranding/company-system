-- 🏢 المكتب لايف لحسابات مش أدمن (اللي اتفتحلها الصلاحية)
-- المشكلة: صلاحيات جداول الحضور والأوردرات (RLS) بتخلّي الحساب العادي يشوف نفسه بس، فالخريطة هتبان فاضية
-- الحل: دالة بترجع بيانات النهارده المختصرة بس (مين حضر/انصرف · عدد أوردرات كل واحد ووقت آخر أوردر) — من غير تفاصيل عملاء
-- شغّله مرة واحدة في Supabase → SQL Editor.

create or replace function public.office_live_data()
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare d date := (now() at time zone 'Africa/Cairo')::date;
        st timestamptz := (d::timestamp at time zone 'Africa/Cairo');
        r jsonb;
begin
  if auth.uid() is null then raise exception 'not allowed'; end if;
  select jsonb_build_object(
    'att', coalesce((select jsonb_agg(jsonb_build_object('user_id', user_id, 'kind', kind, 'at', at) order by at) from public.attendance where day = d), '[]'::jsonb),
    'ord', coalesce((select jsonb_agg(jsonb_build_object('agent_id', agent_id, 'created_at', created_at, 'status', status) order by created_at) from public.orders where created_at >= st), '[]'::jsonb),
    'sellers', coalesce((select jsonb_agg(distinct agent_id) from public.orders where created_at >= now() - interval '30 days' and agent_id is not null), '[]'::jsonb),
    'iss', coalesce((select jsonb_agg(jsonb_build_object('created_by', created_by, 'created_at', created_at)) from public.order_issues where created_at >= st), '[]'::jsonb)
  ) into r;
  return r;
end $$;

grant execute on function public.office_live_data() to authenticated;
