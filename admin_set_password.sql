-- 🔑 الأدمن يغيّر باسورد أي حساب من ⚙️ الحسابات والصلاحيات (زرار "🔑 باسورد جديد")
-- ليه: الحسابات بإيميلات وهمية (username@agents-app.com) فـ "نسيت الباسورد" بالإيميل مش هينفع.
-- الدالة بتتأكد إن اللي بينادي أدمن (profiles.is_admin) قبل أي تغيير.
-- شغّله مرة واحدة في Supabase → SQL Editor.

create extension if not exists pgcrypto with schema extensions;

create or replace function public.admin_set_password(target uuid, new_pass text)
returns void
language plpgsql
security definer
set search_path = public, extensions, auth
as $$
begin
  if not exists (select 1 from public.profiles where id = auth.uid() and is_admin) then
    raise exception 'مسموح للأدمن بس';
  end if;
  if new_pass is null or length(new_pass) < 6 then
    raise exception 'الباسورد لازم 6 حروف/أرقام على الأقل';
  end if;
  update auth.users
     set encrypted_password = extensions.crypt(new_pass, extensions.gen_salt('bf')),
         updated_at = now()
   where id = target;
  if not found then raise exception 'الحساب مش موجود'; end if;
end;
$$;

revoke all on function public.admin_set_password(uuid, text) from public, anon;
grant execute on function public.admin_set_password(uuid, text) to authenticated;
