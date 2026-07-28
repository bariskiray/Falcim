-- Falcım — Tarot falı
-- Mevcut `fortunes` tablosu tekrar kullanılır; yalnız bir `kind` ayracı ve
-- tarota özgü alanlar (spread + çekilen kartlar) eklenir. Kredi/iade/günlük
-- ücretsiz hak, soru-cevap, realtime ve reading akışı AYNEN geçerli kalır.

alter table public.fortunes
  add column kind text not null default 'coffee'
    check (kind in ('coffee', 'tarot')),
  -- Açılım türü: 'single' | 'three_card' | 'love' (istemci belirler).
  add column spread text,
  -- Çekilen kartlar: [{ "id": "the_tower", "reversed": true, "pos": 0 }]
  -- Rastgelelik ritüeli istemcide gerçekleşir; backend yalnız yorumlar.
  add column cards jsonb,
  -- Kullanıcının açılıma odakladığı niyet/soru (opsiyonel).
  add column intention text;

-- Tarotta kahve fincanı fotoğrafı yoktur → photo_paths artık zorunlu değil.
-- (Kahve falı akışı fotoğrafları eskisi gibi göndermeye devam eder.)
alter table public.fortunes
  alter column photo_paths drop not null;
