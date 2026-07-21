-- Falcım — çekirdek şema
-- Kredi yazımı yalnızca service-role (Edge Function) üzerinden yapılır;
-- istemci kredileri sadece okur.

-- ============================================================ profiles
create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  display_name text,
  birth_date date,
  gender text,
  relationship_status text,
  focus_topics text[] not null default '{}',
  credits int not null default 0 check (credits >= 0),
  last_free_fal_at timestamptz,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "own profile select" on public.profiles
  for select using (id = auth.uid());
create policy "own profile update" on public.profiles
  for update using (id = auth.uid()) with check (id = auth.uid());

-- Kredi kolonunu istemci güncelleyemez: kolon bazlı yetki
revoke update on public.profiles from authenticated;
grant update (display_name, birth_date, gender, relationship_status, focus_topics)
  on public.profiles to authenticated;

-- Yeni kullanıcıya profil + hoş geldin kredisi
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, credits) values (new.id, 1);
  insert into public.credit_ledger (user_id, delta, reason, ref)
    values (new.id, 1, 'welcome', new.id::text);
  return new;
end;
$$;

-- ============================================================ falcilar
create table public.falcilar (
  id text primary key,
  name text not null,
  title text not null,
  persona_prompt text not null,
  voice_id text not null,
  avatar_asset text not null,
  is_premium boolean not null default false,
  sort int not null default 0
);

alter table public.falcilar enable row level security;
create policy "falcilar public read" on public.falcilar
  for select using (true);

-- ============================================================ fortunes
create table public.fortunes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  falci_id text not null references public.falcilar,
  status text not null default 'pending'
    check (status in ('pending','processing','ready','rejected','failed')),
  photo_paths text[] not null,
  fal_json jsonb,
  audio_path text,
  audio_duration_sec int,
  char_timestamps jsonb,
  questions_used int not null default 0,
  was_free boolean not null default false,
  error_reason text,
  created_at timestamptz not null default now(),
  ready_at timestamptz
);

create index fortunes_user_created_idx on public.fortunes (user_id, created_at desc);

alter table public.fortunes enable row level security;

create policy "own fortunes select" on public.fortunes
  for select using (user_id = auth.uid());
-- İstemci yalnızca pending durumda fal açabilir; durum geçişleri service-role'de
create policy "own fortunes insert" on public.fortunes
  for insert with check (user_id = auth.uid() and status = 'pending');

-- ============================================================ fortune_messages
create table public.fortune_messages (
  id uuid primary key default gen_random_uuid(),
  fortune_id uuid not null references public.fortunes on delete cascade,
  user_id uuid not null references auth.users on delete cascade,
  role text not null check (role in ('user','falci')),
  text text,
  audio_path text,
  created_at timestamptz not null default now()
);

create index fortune_messages_fortune_idx
  on public.fortune_messages (fortune_id, created_at);

alter table public.fortune_messages enable row level security;
create policy "own messages select" on public.fortune_messages
  for select using (user_id = auth.uid());

-- ============================================================ credit_ledger
create table public.credit_ledger (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users on delete cascade,
  delta int not null,
  reason text not null
    check (reason in ('welcome','purchase','reward_ad','daily_free','fal','question','refund')),
  ref text,
  created_at timestamptz not null default now()
);

-- Aynı (reason, ref) ikinci kez işlenemez → webhook/refund idempotency
create unique index credit_ledger_reason_ref_key
  on public.credit_ledger (reason, ref) where ref is not null;
create index credit_ledger_user_idx on public.credit_ledger (user_id, created_at desc);

alter table public.credit_ledger enable row level security;
create policy "own ledger select" on public.credit_ledger
  for select using (user_id = auth.uid());

-- ============================================================ kredi fonksiyonları
-- Yalnız service-role çağırır (Edge Functions).

create or replace function public.spend_credit(
  p_user uuid, p_amount int, p_reason text, p_ref text
) returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  update profiles set credits = credits - p_amount
    where id = p_user and credits >= p_amount;
  if not found then
    return false;
  end if;
  insert into credit_ledger (user_id, delta, reason, ref)
    values (p_user, -p_amount, p_reason, p_ref);
  return true;
end;
$$;

create or replace function public.grant_credit(
  p_user uuid, p_amount int, p_reason text, p_ref text
) returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into credit_ledger (user_id, delta, reason, ref)
    values (p_user, p_amount, p_reason, p_ref)
    on conflict do nothing;
  if not found then
    return false; -- aynı ref daha önce işlenmiş
  end if;
  update profiles set credits = credits + p_amount where id = p_user;
  return true;
end;
$$;

-- Günlük ücretsiz fal hakkı (Europe/Istanbul gününe göre), atomik
create or replace function public.use_daily_free(p_user uuid, p_ref text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  update profiles set last_free_fal_at = now()
    where id = p_user
      and (last_free_fal_at is null
        or (last_free_fal_at at time zone 'Europe/Istanbul')::date
           < (now() at time zone 'Europe/Istanbul')::date);
  if not found then
    return false;
  end if;
  insert into credit_ledger (user_id, delta, reason, ref)
    values (p_user, 0, 'daily_free', p_ref);
  return true;
end;
$$;

revoke execute on function public.spend_credit from public, anon, authenticated;
revoke execute on function public.grant_credit from public, anon, authenticated;
revoke execute on function public.use_daily_free from public, anon, authenticated;
grant execute on function public.spend_credit to service_role;
grant execute on function public.grant_credit to service_role;
grant execute on function public.use_daily_free to service_role;

-- Trigger'ı ledger tablosu kurulduktan sonra bağla
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ============================================================ realtime
alter publication supabase_realtime add table public.profiles;
alter publication supabase_realtime add table public.fortunes;
alter publication supabase_realtime add table public.fortune_messages;
