create schema if not exists private;

revoke all on schema private from public, anon, authenticated;

create table public.user_subscriptions (
  user_id uuid primary key references auth.users(id) on delete cascade,
  status text not null default 'trialing' check (status in ('trialing', 'active', 'past_due', 'canceled')),
  trial_ends_at timestamptz not null default (now() + interval '7 days'),
  current_period_end timestamptz,
  stripe_customer_id text unique,
  stripe_subscription_id text unique,
  updated_at timestamptz not null default now()
);

alter table public.user_subscriptions enable row level security;

revoke all on table public.user_subscriptions from public, anon, authenticated;
grant select on table public.user_subscriptions to authenticated;

create policy "user_subscriptions_select_own"
  on public.user_subscriptions
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.user_subscriptions (user_id, status, trial_ends_at, updated_at)
  values (new.id, 'trialing', now() + interval '7 days', now())
  on conflict (user_id) do nothing;
  return new;
end;
$$;

revoke execute on function private.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_user();
