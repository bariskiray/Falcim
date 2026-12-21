-- Supabase'in migration'ların varsaydığı parçalarını taklit eder.
-- Yalnız test koşumu için; projeye girmez.

-- Roller VERİTABANI değil KÜME düzeyindedir; testin tekrar çalışabilmesi için
-- varlık kontrolü şart.
do $$
declare r text;
begin
  foreach r in array array['anon', 'authenticated', 'service_role'] loop
    if not exists (select 1 from pg_roles where rolname = r) then
      execute format('create role %I', r);
    end if;
  end loop;
end $$;

create extension if not exists pgcrypto;

-- ---- auth şeması
create schema auth;
create table auth.users (
  id uuid primary key default gen_random_uuid(),
  email text,
  phone text,
  is_anonymous boolean not null default true,
  created_at timestamptz not null default now(),
  last_sign_in_at timestamptz
);

-- ---- storage şeması
create schema storage;
create table storage.buckets (
  id text primary key,
  name text not null,
  public boolean not null default false,
  file_size_limit bigint,
  allowed_mime_types text[]
);
create table storage.objects (
  id uuid primary key default gen_random_uuid(),
  bucket_id text,
  name text
);
alter table storage.objects enable row level security;

create or replace function storage.foldername(name text)
returns text[] language sql immutable as $$
  select string_to_array(name, '/');
$$;

create or replace function auth.uid() returns uuid
language sql stable as $$ select null::uuid $$;

-- ---- realtime publication
create publication supabase_realtime;

-- ---- pg_cron yok; migration'lar exception bloğuyla zaten atlıyor
