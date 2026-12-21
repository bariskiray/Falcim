<div align="center">

<img src="assets/branding/icon.png" width="112" alt="Falcım ikonu" />

# Falcım

**Fincanını çek, falcın seninle konuşsun.**

Yapay zekâ ile kahve falı ve tarot okuyan, falı gerçek bir falcı sesiyle anlatan
mobil uygulama. Flutter + Supabase ile uçtan uca geliştirildi.

![Flutter](https://img.shields.io/badge/Flutter-3.41-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-Postgres%20%2B%20Edge%20Functions-3FCF8E?logo=supabase&logoColor=white)
![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20Android-lightgrey)
![i18n](https://img.shields.io/badge/dil-T%C3%BCrk%C3%A7e%20%7C%20English-orange)

</div>

---

> **Not:** Falcım mağazalarda yayınlanmadı. Bu repo, projeyi kaynak kodu ve
> ekran görüntüleriyle sergilemek için paylaşılıyor. Ekranlar, yerel Supabase
> yığınına bağlı iOS simülatöründen alındı.

## Ekran Görüntüleri

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/01-home.png" width="200" alt="Ana ekran" /><br/><sub>Falcını seç</sub></td>
    <td align="center"><img src="docs/screenshots/02-capture.png" width="200" alt="Fincan fotoğrafı" /><br/><sub>Fincanını göster</sub></td>
    <td align="center"><img src="docs/screenshots/03-tarot.png" width="200" alt="Tarot açılımı" /><br/><sub>Tarot açılımı ve niyet</sub></td>
    <td align="center"><img src="docs/screenshots/04-player.png" width="200" alt="Sesli oynatıcı" /><br/><sub>Konuşan falcı ve senkron altyazı</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/05-reading.png" width="200" alt="Kart yorumları" /><br/><sub>Kart kart yorum</sub></td>
    <td align="center"><img src="docs/screenshots/06-history.png" width="200" alt="Geçmiş fallar" /><br/><sub>Geçmiş falların</sub></td>
    <td align="center"><img src="docs/screenshots/07-credits.png" width="200" alt="Kredi ekranı" /><br/><sub>Kredi ve ödüllü reklam</sub></td>
    <td align="center"><img src="docs/screenshots/08-profile.png" width="200" alt="Profil" /><br/><sub>Profil, dil, KVKK</sub></td>
  </tr>
</table>

## Neler Yapıyor?

- ☕ **Kahve falı:** Fincanın içinden, yanından ve tabaktan çekilen fotoğraflar
  görüntü anlayabilen bir dil modeline gönderilir. Model telve desenlerini
  yorumlar ve aşk, iş, kısmet gibi bölümlere ayrılmış kişisel bir fal yazar.
- 🃏 **Tarot:** Günün Kartı, Üç Kart (geçmiş / şimdi / gelecek) ve Aşk Açılımı.
  Kartlar karıştırılır, her biri düz ya da ters gelebilir. İstersen bir niyet de yazabilirsin.
- 🔊 **Sesli anlatım:** Premium fallar ElevenLabs ile seslendirilir. Karakter
  zaman damgaları sayesinde altyazı sesle cümle cümle akar, falcının avatarı
  konuşurken canlanır.
- 🎙️ **Falcına sesli soru:** Bas-konuş ile soru sorulur. Ses yazıya çevrilir,
  falcı kendi okuduğu fala atıfla cevap verir, cevap yine sesli gelir.
- 🧙‍♀️ **Farklı falcılar:** Her falcının kendi kişiliği, konuşma üslubu ve sesi var.
- 🌍 **Çok dillilik:** Arayüz ve fal içeriği Türkçe ve İngilizce. Fal, kullanıcının
  seçtiği dilde üretilir ve seslendirilir.
- 💳 **Monetizasyon:** Günlük ücretsiz yazılı fal, ödüllü reklamla ek fal,
  RevenueCat ile kredi paketleri ve abonelik.
- 🔐 **Hesap:** Uygulama anonim oturumla açılır. Sign in with Apple ya da Google
  ile hesap kalıcı hale getirilir, krediler ve fallar korunur. Hesap silme
  uygulamanın içinden yapılır.

## Mimari

```
┌──────────────────────┐        ┌───────────────────────────────────────────┐
│  Flutter uygulaması  │        │                 Supabase                  │
│                      │  JWT   │                                           │
│  Riverpod 3          ├───────►│  Edge Functions (Deno / TypeScript)       │
│  go_router           │        │   ├─ read-fortune   → görüntü + LLM falı  │
│  just_audio / record │        │   ├─ read-tarot     → açılım + LLM yorumu │
│  gen-l10n (tr / en)  │        │   ├─ ask-question   → STT → LLM → TTS     │
│                      │        │   ├─ revenuecat-webhook · admob-ssv       │
│                      │        │   ├─ delete-account · purge-old-media     │
│                      │◄───────┤                                           │
│                      │  RLS   │  Postgres (RLS + security definer RPC)    │
│                      │        │  Storage: fincan-photos · fal-audio       │
└──────────────────────┘        └───────────────────────────────────────────┘
```

**Öne çıkan mühendislik kararları**

- **Kredi bütünlüğü sunucuda.** İstemci krediye doğrudan yazamaz. Harcama,
  iade, günlük ücretsiz hak ve transfer işlemleri `security definer` Postgres
  fonksiyonlarıyla, atomik olarak ve bir `credit_ledger` defterine kaydedilerek
  yapılır. Fal üretimi başarısız olursa kredi otomatik iade edilir.
- **Satın alma ve reklam ödülleri doğrulanır.** RevenueCat webhook'u yetki
  başlığıyla, AdMob ödülleri Google'ın imzalı SSV geri çağrısıyla doğrulanır.
  İstemcinin "ödül kazandım" demesine güvenilmez.
- **Satır düzeyi güvenlik (RLS).** Her tablo ve storage bucket'ı yalnızca sahibine
  açık. Kullanıcılar arası erişim testlerle sınanıyor.
- **İçerik güvenliği.** Falcı istemi sağlık, hukuk ve finans tavsiyesi vermemek,
  kesin kehanetten kaçınmak gibi kurallar içerir. Üretilen metin ayrıca bir çıktı
  filtresinden (`output_guard`) geçer. Bir red-team betiği modele tuzak sorular
  sorup cevapları puanlıyor.
- **Gizlilik.** Fincan fotoğrafları ve ses kayıtları saklama süresi (varsayılan
  30 gün) dolunca zamanlanmış bir fonksiyonla silinir. Hesap silme tüm veriyi
  kaldırır.

## Teknolojiler

| Katman | Kullanılanlar |
|---|---|
| Mobil | Flutter, Riverpod 3, go_router, just_audio, record, image_picker, flutter_animate, google_fonts |
| Backend | Supabase: Postgres, Auth (anonim + Apple + Google), Storage, Edge Functions (Deno) |
| Yapay zekâ | Claude (görüntü anlama + fal metni), ElevenLabs (TTS ve STT) |
| Gelir | RevenueCat (kredi paketleri / abonelik), Google AdMob (ödüllü reklam + SSV) |
| Kalite | Flutter widget testleri, Deno birim testleri, SQL testleri, uçtan uca ve red-team betikleri |

## Proje Yapısı

```
lib/
  core/          tema, router, ortam ayarları, repository'ler, modeller
  features/      onboarding · home · capture · tarot · reading · history
                 paywall · profile · auth · splash
  l10n/          ARB dosyaları (tr, en)
supabase/
  migrations/    şema, RLS, kredi fonksiyonları, bucket'lar, seed
  functions/     edge function'lar ve ortak modüller (_shared)
  tests/         SQL testleri
scripts/         uçtan uca ve red-team test betikleri (Deno)
test/            Flutter testleri
```

## Yerelde Çalıştırma

Gerekenler: Flutter 3.41+, Docker, [Supabase CLI](https://supabase.com/docs/guides/cli),
Xcode veya Android Studio.

```bash
# 1. Ortam dosyalarını örneklerden oluştur ve kendi anahtarlarını gir
cp .env.example .env
cp supabase/functions/.env.example supabase/functions/.env

# 2. Yerel Supabase yığınını başlat (migration'lar ve seed otomatik uygulanır)
supabase start
supabase functions serve --env-file supabase/functions/.env

# 3. Uygulamayı çalıştır (varsayılan olarak yerel Supabase'e bağlanır)
flutter pub get
flutter run
```

Üretim ortamı için bütün değerler derleme sırasında `--dart-define` ile verilir.
Hiçbir gizli anahtar kaynak koduna gömülü değildir:

```bash
flutter run \
  --dart-define=SUPABASE_URL=... \
  --dart-define=SUPABASE_ANON_KEY=... \
  --dart-define=REVENUECAT_APPLE_KEY=... \
  --dart-define=REVENUECAT_GOOGLE_KEY=...
```

> Repodaki AdMob kimlikleri Google'ın herkese açık **test** kimlikleridir.
> `env.dart` içindeki anahtar da Supabase CLI'ın her kurulumda aynı olan
> **yerel** varsayılan anahtarıdır.

## Testler

```bash
flutter test                                   # widget ve model testleri
deno test supabase/functions/_shared/          # çıktı filtresi birim testleri
deno run -A scripts/test_detailed.ts           # kredi akışı ve kullanıcılar arası güvenlik (yerel yığın gerekir)
deno run -A scripts/redteam_guardrails.ts      # içerik güvenliği red-team taraması
```

## Sorumluluk Reddi

Falcım eğlence amaçlıdır. Fallar yapay zekâ tarafından üretilir. Sağlık, hukuk,
finans veya başka bir konuda profesyonel tavsiye yerine geçmez.

Tarot görselleri, kamu malı olan Rider–Waite–Smith (1909) destesinden alınmıştır.
Ayrıntılar için [`assets/tarot/README.md`](assets/tarot/README.md) dosyasına bakın.

## Lisans

© bariskiray. Tüm hakları saklıdır. Kod, inceleme ve portfolyo amacıyla
paylaşılmıştır.
