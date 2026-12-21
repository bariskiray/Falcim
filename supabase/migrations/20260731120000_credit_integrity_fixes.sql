-- Falcım — kredi bütünlüğü, kurtarma ve saklama düzeltmeleri
--
-- Dört kalıcı sorunu kapatır:
--   1. Ücretli soru bir kez patlarsa o fal için bir daha ücretli soru
--      sorulamıyordu. `spend_credit`'in INSERT'ü `on conflict` içermez ve
--      (reason, ref) tekildir; iade `grant_credit` ile yapıldığı için harcama
--      satırı ledger'da kalıyor, aynı soru numarası bir daha ödenemiyordu.
--      Kullanıcı krediye sahipken "kredin yok" görüyordu.
--   2. `questions_used` oku-sonra-yaz deseniyle ilerliyordu; paralel istekler
--      aynı numarayı alıp ücretsiz soru limitini aşabiliyordu.
--   3. Ödüllü reklamın günlük sınırı Deno tarafında yanlış saat diliminde
--      hesaplanıyordu (bkz. grant_free_fal yorumu) — her gece 3 saat boyunca
--      sınır tamamen devre dışı kalıyordu.
--   4. `pending`/`processing` durumunda takılan fal hiçbir zaman
--      kurtarılmıyordu: kredi düşmüş, ürün teslim edilmemiş, iade yok.

-- ============================================================ ledger sebepleri
-- 'clawback_failed' = iade/geri alma bakiye yetersizliğinden YAPILAMADI
-- (delta 0, yalnız iz). "Satın al → harca → iade iste" suistimali bu satırdan
-- sorgulanır; eskiden tamamen görünmezdi.
alter table public.credit_ledger drop constraint if exists credit_ledger_reason_check;

alter table public.credit_ledger add constraint credit_ledger_reason_check
  check (reason in (
    'welcome','purchase','reward_ad','daily_free','bonus_free',
    'fal','question','refund','subscription',
    'transfer_out','transfer_in','clawback_failed'
  ));

-- ============================================================ soru sayacı
-- Soru numarasını ATOMİK sahiplen: `update ... returning` satırı kilitler,
-- böylece eşzamanlı iki istek aynı numarayı alamaz. Fal `ready` değilse ya da
-- kullanıcının değilse null döner.
create or replace function public.claim_question(p_fortune uuid, p_user uuid)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_no int;
begin
  update fortunes set questions_used = questions_used + 1
    where id = p_fortune and user_id = p_user and status = 'ready'
    returning questions_used into v_no;
  return v_no;
end;
$$;

-- Soru başarısız olursa sayacı geri alır ve ödendiyse krediyi iade eder.
--
-- Kredi iadesi `grant_credit` ile DEĞİL, harcama satırı SİLİNEREK yapılır:
-- (reason, ref) tekil olduğu için satır dururken aynı soru numarası bir daha
-- ödenemez ve kullanıcı o fal için kalıcı kilitlenirdi. `refund_free_fal` de
-- aynı deseni kullanır — muhasebe izi yerine yeniden denenebilirlik seçilir.
create or replace function public.release_question(
  p_fortune uuid, p_user uuid, p_ref text
) returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_refunded boolean := false;
begin
  delete from credit_ledger
    where user_id = p_user and ref = p_ref and reason = 'question';
  if found then
    update profiles set credits = credits + 1 where id = p_user;
    v_refunded := true;
  end if;

  update fortunes set questions_used = greatest(questions_used - 1, 0)
    where id = p_fortune and user_id = p_user;

  return v_refunded;
end;
$$;

-- ============================================================ reklam ödülü
-- Günlük sınır artık BURADA, Europe/Istanbul gününe göre hesaplanır.
--
-- Eski hesap Deno tarafındaydı:
--   new Date(new Date().toLocaleDateString("en-US", { timeZone: "Europe/Istanbul" }))
-- `toLocaleDateString` "7/31/2026" üretir, `new Date()` bunu SUNUCU saat
-- diliminde (UTC) ayrıştırır. İstanbul 00:00–03:00 arasında eşik geleceğe
-- düşer, `gte` filtresi hiç satır döndürmez ve sınır devre dışı kalır. O
-- aralıkta kazanılan haklar gün boyu da sayaca girmezdi.
--
-- Dönüş: 'granted' | 'duplicate' (aynı transaction_id) | 'capped' (günlük sınır)
drop function if exists public.grant_free_fal(uuid, text);

create or replace function public.grant_free_fal(
  p_user uuid, p_ref text, p_daily_cap int default 2
) returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_today int;
begin
  if p_daily_cap is not null then
    select count(*) into v_today
      from credit_ledger
      where user_id = p_user
        and reason = 'reward_ad'
        and created_at >= (
          date_trunc('day', now() at time zone 'Europe/Istanbul')
            at time zone 'Europe/Istanbul'
        );
    if v_today >= p_daily_cap then
      return 'capped';
    end if;
  end if;

  insert into credit_ledger (user_id, delta, reason, ref)
    values (p_user, 0, 'reward_ad', p_ref)
    on conflict do nothing;
  if not found then
    return 'duplicate';
  end if;

  update profiles set bonus_free_fal = bonus_free_fal + 1 where id = p_user;
  return 'granted';
end;
$$;

-- ============================================================ takılan fal kurtarma
-- read-fortune / read-tarot istemciden `unawaited` tetiklenir ve edge function
-- duvar saati sınırına takılabilir (Opus + ElevenLabs zinciri uzun). Sonuç:
--   · `pending`    → üretim hiç başlamadı (invoke ulaşmadı). Ödeme alınmadı.
--   · `processing` → ödeme alındı, teslim edilmedi.
-- Hiçbir şey bu satırları kurtarmıyordu; kullanıcı sonsuza dek dönen bir
-- göstergeye bakıyor, kredisi geri gelmiyordu.
--
-- `grant_credit` (reason,ref) üzerinde idempotent olduğu için iade iki kez
-- yazılmaz; `refund_free_fal` eşleşen satır yoksa sessizce false döner.
create or replace function public.recover_stuck_fortunes(p_minutes int default 15)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row record;
  v_count int := 0;
begin
  for v_row in
    select id, user_id
      from fortunes
      where status in ('pending', 'processing')
        and created_at < now() - make_interval(mins => p_minutes)
      order by created_at
      for update skip locked
  loop
    if exists (
      select 1 from credit_ledger
        where user_id = v_row.user_id
          and ref = v_row.id::text
          and reason = 'fal'
    ) then
      perform grant_credit(v_row.user_id, 1, 'refund', v_row.id::text);
    end if;

    perform refund_free_fal(v_row.user_id, v_row.id::text);

    update fortunes
      set status = 'failed',
          error_reason = coalesce(error_reason, 'timeout')
      where id = v_row.id;

    v_count := v_count + 1;
  end loop;

  return v_count;
end;
$$;

-- ============================================================ medya saklama
-- Kahve fincanı fotoğrafları ve ses kayıtları yalnızca hesap silinince
-- temizleniyordu — süresiz saklama hem depolama maliyeti hem KVKK/GDPR riski.
-- Bayrak kolonu, temizliği idempotent ve indekslenebilir kılar; asıl silme
-- `purge-old-media` edge function'ında Storage API ile yapılır (SQL'den
-- storage.objects silmek S3 tarafında yetim dosya bırakır).
alter table public.fortunes
  add column if not exists media_purged_at timestamptz;

create index if not exists fortunes_media_purge_idx
  on public.fortunes (created_at)
  where media_purged_at is null;

-- ============================================================ yetkiler
revoke execute on function public.claim_question from public, anon, authenticated;
revoke execute on function public.release_question from public, anon, authenticated;
revoke execute on function public.grant_free_fal from public, anon, authenticated;
revoke execute on function public.recover_stuck_fortunes from public, anon, authenticated;

grant execute on function public.claim_question to service_role;
grant execute on function public.release_question to service_role;
grant execute on function public.grant_free_fal to service_role;
grant execute on function public.recover_stuck_fortunes to service_role;

-- ============================================================ zamanlama
-- 5 dakikada bir tara; 15 dakikadan eski takılmış satırları kurtar. pg_cron
-- yoksa migration BAŞARISIZ OLMAZ — fonksiyon yerinde kalır, iş elle kurulur.
do $$
begin
  create extension if not exists pg_cron;

  if exists (select 1 from cron.job where jobname = 'recover-stuck-fortunes')
  then
    perform cron.unschedule('recover-stuck-fortunes');
  end if;

  perform cron.schedule(
    'recover-stuck-fortunes',
    '*/5 * * * *',
    $cron$select public.recover_stuck_fortunes(15);$cron$
  );
exception when others then
  raise notice 'pg_cron zamanlaması atlandı (%): kurtarma işi elle kurulmalı', sqlerrm;
end;
$$;
