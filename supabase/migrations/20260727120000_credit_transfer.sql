-- Falcım — mağaza hesabı taşındığında harcanmamış krediyi kurtarır.
--
-- Neden: anonim oturum yalnızca cihazda yaşar. Kullanıcı uygulamayı silip
-- yeniden kurarsa yeni bir `uid` doğar; ÖDENMİŞ krediler eski profilde kalır
-- ve ulaşılamaz olur. Consumable satın almalar webhook'ta `rc:${event.id}`
-- ile bir kez yazıldığı için "Geri Yükle" de onları geri getirmez.
--
-- RevenueCat bu durumda TRANSFER olayı gönderir: aynı mağaza hesabının
-- satın almaları eski app_user_id'den yenisine taşınmıştır. Kimlik bağlama
-- (Apple/Google/e-posta) bu senaryoyu zaten önler — `uid` değişmez — ama
-- kimliğini bağlamamış kullanıcılar için bu son güvenlik ağıdır.

-- 'transfer_out' / 'transfer_in' = hesaplar arası bakiye taşıma muhasebesi
alter table public.credit_ledger drop constraint if exists credit_ledger_reason_check;

alter table public.credit_ledger add constraint credit_ledger_reason_check
  check (reason in (
    'welcome','purchase','reward_ad','daily_free','bonus_free',
    'fal','question','refund','subscription',
    'transfer_out','transfer_in'
  ));

-- Kaynak hesaptaki TÜM harcanmamış bakiyeyi (kredi + reklam hakkı) hedefe
-- taşır. Taşınan kredi adedini döner; taşınacak bir şey yoksa 0.
--
-- Idempotency: her iki bacak da aynı `p_ref` ile yazılır; (reason, ref) tekil
-- indeksi sayesinde RevenueCat olayı iki kez gelse bile bakiye bir kez taşınır.
-- Atomiklik: tek fonksiyon = tek işlem; iki profil satırı DAİMA uuid sırasına
-- göre kilitlenir, böylece karşılıklı transferler kilitlenmeye (deadlock)
-- düşmez.
create or replace function public.transfer_credits(
  p_from uuid, p_to uuid, p_ref text
) returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_credits int;
  v_bonus int;
begin
  if p_from is null or p_to is null or p_from = p_to then
    return 0;
  end if;

  -- Sabit kilit sırası (küçük uuid önce) — deadlock önlemi.
  if p_from < p_to then
    perform 1 from profiles where id = p_from for update;
    perform 1 from profiles where id = p_to for update;
  else
    perform 1 from profiles where id = p_to for update;
    perform 1 from profiles where id = p_from for update;
  end if;

  select credits, bonus_free_fal into v_credits, v_bonus
    from profiles where id = p_from;
  if not found then
    return 0; -- kaynak hesap silinmiş
  end if;

  perform 1 from profiles where id = p_to;
  if not found then
    return 0; -- hedef hesap yok
  end if;

  if v_credits = 0 and v_bonus = 0 then
    return 0; -- taşınacak bakiye yok
  end if;

  insert into credit_ledger (user_id, delta, reason, ref)
    values (p_from, -v_credits, 'transfer_out', p_ref)
    on conflict do nothing;
  if not found then
    return 0; -- aynı olay daha önce işlenmiş
  end if;
  insert into credit_ledger (user_id, delta, reason, ref)
    values (p_to, v_credits, 'transfer_in', p_ref);

  update profiles
    set credits = credits - v_credits,
        bonus_free_fal = bonus_free_fal - v_bonus
    where id = p_from;
  update profiles
    set credits = credits + v_credits,
        bonus_free_fal = bonus_free_fal + v_bonus
    where id = p_to;

  return v_credits;
end;
$$;

revoke execute on function public.transfer_credits from public, anon, authenticated;
grant execute on function public.transfer_credits to service_role;
