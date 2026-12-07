-- 🔑 الأدمن يغيّر اليوزرنيم و/أو الباسورد لأي حساب من ⚙️ الحسابات والصلاحيات (زرار "🔑 يوزرنيم وباسورد")
-- ليه: الحسابات بإيميلات وهمية (username@agents-app.com) فـ "نسيت الباسورد" بالإيميل مش هينفع.
-- الدالة بتتأكد إن اللي بينادي أدمن (profiles.is_admin) قبل أي تغيير.
-- سيب أي واحد فيهم فاضي (null) لو مش عايز تغيّره.
-- شغّله مرة واحدة في Supabase → SQL Editor.

create extension if not exists pgcrypto with schema extensions;

create or replace function public.admin_set_login(target uuid, new_username text, new_pass text)
returns void
language plpgsql
security definer
set search_path = public, extensions, auth
as $$
declare u text := lower(btrim(coalesce(new_username, ''))); em text;
begin
  if not exists (select 1 from public.profiles where id = auth.uid() and is_admin) then
    raise exception 'مسموح للأدمن بس';
  end if;
  if not exists (select 1 from auth.users where id = target) then raise exception 'الحساب مش موجود'; end if;

  if u <> '' then
    if u !~ '^[a-z0-9._-]{3,}$' then raise exception 'اليوزرنيم لازم 3 حروف على الأقل، إنجليزي أو أرقام، من غير مسافات'; end if;
    em := u || '@agents-app.com';
    if exists (select 1 from auth.users where lower(email) = em and id <> target)
       or exists (select 1 from public.profiles where lower(username) = u and id <> target) then
      raise exception 'اليوزرنيم ده متاخد لحساب تاني';
    end if;
    update auth.users set email = em, updated_at = now(),
           raw_user_meta_data = coalesce(raw_user_meta_data, '{}'::jsonb) || jsonb_build_object('username', u)
     where id = target;
    update auth.identities set identity_data = coalesce(identity_data, '{}'::jsonb) || jsonb_build_object('email', em), updated_at = now()
     where user_id = target and provider = 'email';
    update public.profiles set username = u where id = target;
  end if;

  if new_pass is not null and btrim(new_pass) <> '' then
    if length(new_pass) < 6 then raise exception 'الباسورد لازم 6 حروف/أرقام على الأقل'; end if;
    update auth.users set encrypted_password = extensions.crypt(new_pass, extensions.gen_salt('bf')), updated_at = now()
     where id = target;
  end if;
end;
$$;

revoke all on function public.admin_set_login(uuid, text, text) from public, anon;
grant execute on function public.admin_set_login(uuid, text, text) to authenticated;

-- الدالة القديمة (باسورد بس) مابقتش مستخدمة
drop function if exists public.admin_set_password(uuid, text);
