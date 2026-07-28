-- Falcım — abonelik katmanı
-- Abonelik (RevenueCat premium entitlement) dönemlik kredi grant'i için
-- credit_ledger'a 'subscription' sebebi eklenir. Krediler yine service-role
-- (revenuecat-webhook) tarafından, grant_credit ile idempotent yazılır.
-- Abonelik DURUMU (reklamsızlık/rozet) sunucuda tutulmaz; istemci RevenueCat
-- entitlement'inden okur. Burada yalnızca kredi muhasebesi genişler.

alter table public.credit_ledger drop constraint if exists credit_ledger_reason_check;

alter table public.credit_ledger add constraint credit_ledger_reason_check
  check (reason in (
    'welcome','purchase','reward_ad','daily_free','fal','question','refund','subscription'
  ));
