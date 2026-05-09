-- API keys for external bots/tools (store hash only, never plaintext)
create table if not exists public.api_keys (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  key_hash text not null unique,
  key_prefix text not null,
  created_at timestamptz not null default now(),
  last_used_at timestamptz,
  revoked_at timestamptz,
  expires_at timestamptz,
  note text
);

create index if not exists idx_api_keys_user_id on public.api_keys(user_id);
create index if not exists idx_api_keys_active on public.api_keys(user_id, revoked_at, expires_at);

alter table public.api_keys enable row level security;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'api_keys' and policyname = 'Users can view own api keys'
  ) then
    create policy "Users can view own api keys"
      on public.api_keys
      for select
      using (auth.uid() = user_id);
  end if;
end
$$;
