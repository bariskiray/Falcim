-- Falcım — ödüllü reklam ödülünü KREDİDEN "ekstra standart fal"a çevirir.
--
-- Neden: 1 kredi = 1 PREMIUM (sesli) fal; birim maliyeti ~$0.48 (Claude + TTS).
-- Ödüllü reklam geliri ~$0.01. Reklam başına 1 kredi vermek izleme başına
-- ~-$0.47 zarar demekti; günlük 2 reklam sınırıyla kullanıcı başına -$0.94/gün.
-- Ödül artık yalnızca STANDART (yazılı, TTS'siz, ~$0.08) fal hakkı verir:
-- huniyi besler, sesli ürünü ücretsizleştirmez.
--
-- Model: profiles.bonus_free_fal = reklamla kazanılmış, günlük hakkın ÜSTÜNE
-- biriken standart fal hakkı. use_daily_free önce günlük hakkı, tükendiyse
-- bonusu harcar; hangisini harcadığını ledger'a yazar ki iade doğru kaynağa
-- dönsün.

alter table public.profiles
  add column if not exists bonus_free_fal int not null default 0
    check (bonus_free_fal >= 0);

-- 'bonus_free' = reklamla kazanılmış hakkın harcanması (delta 0, muhasebe izi)
alter table public.credit_ledger drop constraint if exists credit_ledger_reason_check;

alter table public.credit_ledger add constraint credit_ledger_reason_check
  check (reason in (
    'welcome','purchase','reward_ad','daily_free','bonus_free',
    'fal','question','refund','subscription'
  ));

-- Reklam ödülü: +1 standart fal hakkı. `p_ref` = admob transaction_id →
-- (reason, ref) tekil indeksi sayesinde aynı reklam iki kez sayılmaz.
create or replace function public.grant_free_fal(p_user uuid, p_ref text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into credit_ledger (user_id, delta, reason, ref)
    values (p_user, 0, 'reward_ad', p_ref)
    on conflict do nothing;
  if not found then
    return false; -- aynı ref daha önce işlenmiş
  end if;
  update profiles set bonus_free_fal = bonus_free_fal + 1 where id = p_user;
  return true;
end;
$$;

-- Ücretsiz standart fal hakkı: önce günlük hak (Europe/Istanbul günü),
-- tükendiyse reklamla kazanılmış bonus. Her ikisi de atomik.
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
  if found then
    insert into credit_ledger (user_id, delta, reason, ref)
      values (p_user, 0, 'daily_free', p_ref);
    return true;
  end if;

  update profiles set bonus_free_fal = bonus_free_fal - 1
    where id = p_user and bonus_free_fal > 0;
  if not found then
    return false;
  end if;
  insert into credit_ledger (user_id, delta, reason, ref)
    values (p_user, 0, 'bonus_free', p_ref);
  return true;
end;
$$;

-- Fal reddedilir/başarısız olursa hakkı DOĞRU kaynağa iade eder.
-- Ledger satırı silinir ki aynı fal yeniden denenebilsin (tekil indeks).
create or replace function public.refund_free_fal(p_user uuid, p_ref text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_reason text;
begin
  delete from credit_ledger
    where user_id = p_user
      and ref = p_ref
      and reason in ('daily_free', 'bonus_free')
    returning reason into v_reason;
  if v_reason is null then
    return false;
  end if;
  if v_reason = 'daily_free' then
    update profiles set last_free_fal_at = null where id = p_user;
  else
    update profiles set bonus_free_fal = bonus_free_fal + 1 where id = p_user;
  end if;
  return true;
end;
$$;

revoke execute on function public.grant_free_fal from public, anon, authenticated;
revoke execute on function public.refund_free_fal from public, anon, authenticated;
grant execute on function public.grant_free_fal to service_role;
grant execute on function public.refund_free_fal to service_role;
