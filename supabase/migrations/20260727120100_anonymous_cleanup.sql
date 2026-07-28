-- Falcım — ölü anonim kayıtları temizler.
--
-- Neden: uygulama her yeni kurulumda `signInAnonymously()` çağırır, yani her
-- kurulum bir `auth.users` satırı üretir. Denenip silinen kurulumlar birikir;
-- Supabase de anonim kullanıcıların periyodik temizlenmesini önerir.
--
-- Silme ölçütü BİLEREK muhafazakârdır — hiçbir koşulda değeri olan bir hesap
-- silinmemelidir. Yalnızca "hiç kullanılmamış" kayıtlar gider:
--   · anonim (kimliğini bağlamış kullanıcı zaten anonim değildir)
--   · N günden eski
--   · hiç falı yok
--   · satın alınmış kredisi yok (hoş geldin kredisi hariç), reklam hakkı yok
--   · defterinde 'welcome' dışında hiçbir hareket yok
--   · depolamada dosyası yok (yarım kalmış yükleme sahibi korunur)
--
-- Son ölçüt, zaman damgasına güvenmek zorunda kalmamızı önler:
-- `last_sign_in_at` anonim oturumda jeton yenilemesiyle GÜNCELLENMEZ, dolayısıyla
-- aktif bir kullanıcıyı "hareketsiz" sanma riski taşır. Defteri boş olan hesap
-- ise tanımı gereği hiçbir şey yapmamıştır.

create or replace function public.purge_stale_anonymous_users(p_days int default 30)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_deleted int;
begin
  with victims as (
    select u.id
    from auth.users u
    join public.profiles p on p.id = u.id
    where u.is_anonymous
      and u.created_at < now() - make_interval(days => p_days)
      and u.email is null
      and u.phone is null
      and p.credits <= 1          -- yalnız hoş geldin kredisi
      and p.bonus_free_fal = 0
      and not exists (
        select 1 from public.fortunes f where f.user_id = u.id
      )
      and not exists (
        select 1 from public.credit_ledger l
        where l.user_id = u.id and l.reason <> 'welcome'
      )
      and not exists (
        select 1 from storage.objects o
        where (storage.foldername(o.name))[1] = u.id::text
      )
  )
  delete from auth.users u using victims v where u.id = v.id;

  get diagnostics v_deleted = row_count;
  return v_deleted;
end;
$$;

revoke execute on function public.purge_stale_anonymous_users
  from public, anon, authenticated;
grant execute on function public.purge_stale_anonymous_users to service_role;

-- Günlük çalıştır. pg_cron kurulamıyorsa (ör. eklenti yüklenmemiş bir yerel
-- yığın) migration BAŞARISIZ OLMAZ; fonksiyon yerinde kalır ve iş elle ya da
-- panelden zamanlanabilir.
do $$
begin
  create extension if not exists pg_cron;

  if exists (select 1 from cron.job where jobname = 'purge-stale-anonymous-users')
  then
    perform cron.unschedule('purge-stale-anonymous-users');
  end if;

  perform cron.schedule(
    'purge-stale-anonymous-users',
    '30 3 * * *',
    $cron$select public.purge_stale_anonymous_users(30);$cron$
  );
exception when others then
  raise notice 'pg_cron zamanlaması atlandı (%): temizlik işi elle kurulmalı', sqlerrm;
end;
$$;
