-- Düzeltilen hataların regresyon testleri.
\set ON_ERROR_STOP on

create or replace function assert(cond boolean, msg text)
returns void language plpgsql as $$
begin
  if not cond then raise exception 'FAIL: %', msg; end if;
  raise notice '  ok — %', msg;
end;
$$;

-- ============================================================ HAZIRLIK
insert into auth.users (id, is_anonymous) values
  ('11111111-1111-1111-1111-111111111111', true);
update profiles set credits = 10 where id = '11111111-1111-1111-1111-111111111111';

insert into fortunes (id, user_id, falci_id, status, photo_paths, is_premium)
values ('aaaaaaaa-0000-0000-0000-000000000001',
        '11111111-1111-1111-1111-111111111111',
        (select id from falcilar order by sort limit 1),
        'ready', '{}', true);

-- ============================================================ TEST 1
-- Ücretli soru patlarsa aynı numara YENİDEN ödenebilmeli.
-- (Eski davranış: harcama satırı ledger'da kalıyor, retry "no_credit" veriyordu.)
do $$
declare
  v_no int; v_ref text; v_ok boolean; v_credits int;
  u uuid := '11111111-1111-1111-1111-111111111111';
  f uuid := 'aaaaaaaa-0000-0000-0000-000000000001';
begin
  raise notice 'TEST 1 — ücretli soru kilitlenmesi';

  -- 3 ücretsiz soru (premium limiti)
  for i in 1..3 loop
    v_no := claim_question(f, u);
    perform assert(v_no = i, format('ücretsiz soru #%s sahiplenildi', i));
  end loop;

  -- 4. soru ücretli
  v_no := claim_question(f, u);
  perform assert(v_no = 4, '4. soru sahiplenildi');
  v_ref := f::text || ':q' || v_no;

  select credits into v_credits from profiles where id = u;
  perform assert(v_credits = 10, 'başlangıç bakiyesi 10');

  v_ok := spend_credit(u, 1, 'question', v_ref);
  perform assert(v_ok, 'ilk deneme ödendi');
  select credits into v_credits from profiles where id = u;
  perform assert(v_credits = 9, 'kredi düştü (9)');

  -- --- burada STT/Claude/TTS patlıyor varsayalım ---
  perform release_question(f, u, v_ref);

  select credits into v_credits from profiles where id = u;
  perform assert(v_credits = 10, 'kredi iade edildi (10)');
  perform assert(
    not exists (select 1 from credit_ledger where ref = v_ref and reason = 'question'),
    'harcama satırı silindi — ref serbest'
  );
  perform assert(
    (select questions_used from fortunes where id = f) = 3,
    'soru sayacı geri alındı (3)'
  );

  -- --- KRİTİK: yeniden dene ---
  v_no := claim_question(f, u);
  perform assert(v_no = 4, 'retry aynı soru numarasını aldı');
  v_ok := spend_credit(u, 1, 'question', f::text || ':q' || v_no);
  perform assert(v_ok, 'RETRY ÖDENEBİLDİ (eski kodda burada kalıcı kilit vardı)');
end $$;

-- ============================================================ TEST 2
-- Ödüllü reklam günlük sınırı Europe/Istanbul gününe göre çalışmalı.
do $$
declare
  u uuid := '22222222-2222-2222-2222-222222222222';
  v_res text;
  v_day_start timestamptz;
begin
  raise notice 'TEST 2 — reklam günlük sınırı (Europe/Istanbul)';
  insert into auth.users (id, is_anonymous) values (u, true);

  v_day_start := date_trunc('day', now() at time zone 'Europe/Istanbul')
                   at time zone 'Europe/Istanbul';

  -- Dünkü ödül sayılmamalı: İstanbul günü başlangıcından 1 saat ÖNCE.
  insert into credit_ledger (user_id, delta, reason, ref, created_at)
    values (u, 0, 'reward_ad', 'dun-1', v_day_start - interval '1 hour');

  v_res := grant_free_fal(u, 'admob:tx1', 2);
  perform assert(v_res = 'granted', 'dünkü ödül sayaca girmiyor → granted');

  v_res := grant_free_fal(u, 'admob:tx2', 2);
  perform assert(v_res = 'granted', 'ikinci ödül → granted');

  -- Sınır doldu
  v_res := grant_free_fal(u, 'admob:tx3', 2);
  perform assert(v_res = 'capped', 'GÜNLÜK SINIR DEVREYE GİRDİ (eski kodda gece 3 saat girmiyordu)');

  -- Aynı transaction_id iki kez sayılmamalı
  v_res := grant_free_fal(u, 'admob:tx1', 5);
  perform assert(v_res = 'duplicate', 'aynı transaction_id tekrar sayılmadı');

  perform assert(
    (select bonus_free_fal from profiles where id = u) = 2,
    'yalnız 2 bonus hak yazıldı'
  );
end $$;

-- ============================================================ TEST 3
-- Takılan fal kurtarma: ücret doğru kaynağa iade edilmeli, iş idempotent olmalı.
do $$
declare
  u uuid := '33333333-3333-3333-3333-333333333333';
  f_paid uuid := 'bbbbbbbb-0000-0000-0000-000000000001';
  f_free uuid := 'bbbbbbbb-0000-0000-0000-000000000002';
  v_n int; v_credits int;
begin
  raise notice 'TEST 3 — takılan fal kurtarma';
  insert into auth.users (id, is_anonymous) values (u, true);
  update profiles set credits = 5 where id = u;

  -- (a) processing'de takılmış, KREDİ harcanmış fal
  insert into fortunes (id, user_id, falci_id, status, photo_paths, is_premium, created_at)
    values (f_paid, u, (select id from falcilar order by sort limit 1),
            'processing', '{}', true, now() - interval '30 minutes');
  perform spend_credit(u, 1, 'fal', f_paid::text);
  perform assert((select credits from profiles where id = u) = 4, 'kredi düştü (4)');

  -- (b) pending'de takılmış, GÜNLÜK ÜCRETSİZ hak harcanmış fal
  insert into fortunes (id, user_id, falci_id, status, photo_paths, is_premium, created_at)
    values (f_free, u, (select id from falcilar order by sort limit 1),
            'pending', '{}', false, now() - interval '30 minutes');
  perform use_daily_free(u, f_free::text);
  perform assert(
    (select last_free_fal_at from profiles where id = u) is not null,
    'günlük hak harcandı'
  );

  -- Yeni bir fal takılmamış olmalı (eşik içinde)
  insert into fortunes (id, user_id, falci_id, status, photo_paths, is_premium)
    values ('bbbbbbbb-0000-0000-0000-000000000003', u,
            (select id from falcilar order by sort limit 1), 'processing', '{}', true);

  v_n := recover_stuck_fortunes(15);
  perform assert(v_n = 2, format('2 takılan fal kurtarıldı (dönen: %s)', v_n));

  perform assert(
    (select status from fortunes where id = f_paid) = 'failed'
      and (select error_reason from fortunes where id = f_paid) = 'timeout',
    'ücretli fal failed/timeout oldu'
  );
  select credits into v_credits from profiles where id = u;
  perform assert(v_credits = 5, format('KREDİ İADE EDİLDİ (%s)', v_credits));

  perform assert(
    (select last_free_fal_at from profiles where id = u) is null,
    'GÜNLÜK ÜCRETSİZ HAK İADE EDİLDİ'
  );

  perform assert(
    (select status from fortunes where id = 'bbbbbbbb-0000-0000-0000-000000000003') = 'processing',
    'eşik içindeki fal dokunulmadan bırakıldı'
  );

  -- İdempotent: ikinci koşu hiçbir şeyi iki kez iade etmemeli
  v_n := recover_stuck_fortunes(15);
  perform assert(v_n = 0, 'ikinci koşu boş döndü');
  perform assert(
    (select credits from profiles where id = u) = 5,
    'ikinci koşu krediyi ikinci kez iade etmedi'
  );
end $$;

-- ============================================================ TEST 4
-- clawback_failed izi ledger kısıtından geçmeli.
do $$
declare u uuid := '44444444-4444-4444-4444-444444444444';
begin
  raise notice 'TEST 4 — clawback_failed izi';
  insert into auth.users (id, is_anonymous) values (u, true);
  insert into credit_ledger (user_id, delta, reason, ref)
    values (u, 0, 'clawback_failed', 'rc-refund:evt_1');
  perform assert(
    exists (select 1 from credit_ledger where reason = 'clawback_failed'),
    'clawback_failed sebebi kabul edildi'
  );
end $$;

\echo ''
\echo '════════ TÜM TESTLER GEÇTİ ════════'
