-- Yeni Supabase sürümleri public şemada varsayılan DML grant'i vermiyor;
-- rol yetkilerini açıkça tanımla. (RLS politikaları zaten kısıtlıyor —
-- grant'ler yalnızca kapıyı açar, satır erişimini RLS belirler.)

-- profiles: istemci okur; kredi dışı kolonları günceller
grant select on public.profiles to authenticated;
grant update (display_name, birth_date, gender, relationship_status, focus_topics)
  on public.profiles to authenticated;
grant select, insert, update, delete on public.profiles to service_role;

-- falcilar: herkese okuma
grant select on public.falcilar to anon, authenticated;
grant select, insert, update, delete on public.falcilar to service_role;

-- fortunes: istemci okur + pending insert eder; geçişler service_role
grant select, insert on public.fortunes to authenticated;
grant select, insert, update, delete on public.fortunes to service_role;

-- fortune_messages: istemci okur; yazan service_role
grant select on public.fortune_messages to authenticated;
grant select, insert, update, delete on public.fortune_messages to service_role;

-- credit_ledger: istemci okur; yazan yalnız definer fonksiyonları/service_role
grant select on public.credit_ledger to authenticated;
grant select, insert on public.credit_ledger to service_role;
grant usage, select on all sequences in schema public to service_role;
