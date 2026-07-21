-- Fal türü: premium (sesli, uzun, 3 soru) vs düz (yazılı, kısa, 1 soru).
-- İstemci insert ederken belirler; ödeme ve üretim read-fortune'da bu bayrağa
-- göre yürür (premium → kredi + TTS; düz → günlük ücretsiz + yalnız metin).
alter table public.fortunes
  add column is_premium boolean not null default false;
