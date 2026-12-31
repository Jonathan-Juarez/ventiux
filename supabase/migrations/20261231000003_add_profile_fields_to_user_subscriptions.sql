alter table public.user_subscriptions
  add column if not exists email text,
  add column if not exists full_name text;

update public.user_subscriptions us
set
  email = u.email,
  full_name = coalesce(u.raw_user_meta_data->>'full_name', u.raw_user_meta_data->>'name')
from auth.users u
where u.id = us.user_id;

create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.user_subscriptions (user_id, email, full_name, status, trial_ends_at, updated_at)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name'),
    'trialing',
    now() + interval '7 days',
    now()
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

revoke execute on function private.handle_new_user() from public, anon, authenticated;
