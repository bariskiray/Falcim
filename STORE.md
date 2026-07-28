# Falcım — Mağaza Yayın Hazırlığı

Bu dosya App Store Connect ve Google Play Console gönderimleri için hazır metinleri
ve zorunlu beyanları içerir. Yayından önce `[DOLDURULACAK]` alanlarını tamamla.

---

## 1. Uygulama Kimliği

| Alan | Değer |
|---|---|
| Uygulama adı | Falcım |
| Bundle ID (iOS) | com.bariskiray.falcim |
| Application ID (Android) | com.bariskiray.falcim |
| Kategori | Yaşam Tarzı (birincil) / Eğlence (ikincil) |
| Yaş sınırı hedefi | 17+ (iOS) / Genç Yetişkin (Play) — bkz. §5 |

---

## 2. App Store (iOS)

**Ad (30 karakter):** Falcım: Sesli Kahve Falı

**Alt başlık (30 karakter):** Yapay zekâ falcın konuşuyor

**Anahtar kelimeler (100 karakter):**
`kahve falı,fal,falcı,tarot,burç,sesli fal,fincan falı,kahve,astroloji,gün,telve`

**Tanıtım metni (promotional text, 170 karakter):**
Fincanını çek, gerçek bir falcı gibi sesli fal dinle. İlk falın bizden! Merak
ettiklerini falcına sesli sorabilir, kişiselleştirilmiş yorumlar alabilirsin.

**Açıklama:**
```
Kahve fincanının sırrını gerçek bir falcının sesinden dinle.

Falcım, telve desenlerini yorumlayıp sana özel, sesli bir kahve falı hazırlar.
Yazı okumak yok — falcın seninle konuşur; adınla hitap eder, aşktan işe,
kısmetten yakın geleceğe fincanını tek tek anlatır.

☕ NASIL ÇALIŞIR
1. Kahveni iç, fincanını ters kapat, telvesi insin.
2. Fincanının ve tabağının fotoğrafını çek.
3. Falcını seç, bekleme ritüelinin ardından falını sesli dinle.

🔮 ÖZELLİKLER
• Gerçek falcı hissi veren, kişiye özel sesli anlatım
• Farklı karakterlerde falcılar
• Falına sesli soru sorma — merak ettiğini bas-konuş
• Geçmiş fallarını istediğin zaman yeniden dinle
• Her gün ilk falın ücretsiz

Falcım eğlence amaçlı bir uygulamadır. Fallar yapay zekâ tarafından üretilir;
sağlık, hukuk, finans veya başka hiçbir konuda profesyonel tavsiye niteliği
taşımaz ve gerçek yaşam kararlarına dayanak oluşturmaz.
```

**Ne yeni (sürüm notu, ilk sürüm):**
`Falcım ilk kez yayında! Fincanını çek, sesli falını dinle. Keyifli fallar.`

**Destek URL'si:** [DOLDURULACAK]
**Pazarlama URL'si:** [DOLDURULACAK]
**Gizlilik Politikası URL'si:** [DOLDURULACAK — zorunlu]

---

## 3. Google Play (Android)

**Uygulama adı (30 karakter):** Falcım: Sesli Kahve Falı

**Kısa açıklama (80 karakter):**
Fincanını çek, gerçek bir falcı gibi konuşan sesli kahve falını dinle.

**Tam açıklama:** (App Store açıklamasıyla aynı metin kullanılabilir)

---

## 4. Veri Güvenliği / Gizlilik Beyanı

App Store "App Privacy" ve Play "Data Safety" formları için:

| Veri türü | Toplanıyor mu | Amaç | Paylaşım |
|---|---|---|---|
| İsim (takma ad) | Evet | Falı kişiselleştirme (falcının hitabı) | Fal üretimi için AI sağlayıcıya |
| Doğum tarihi (opsiyonel) | Evet | Fal bağlamı + yaşa uygun içerik | Fal üretimi için AI sağlayıcıya |
| İlişki durumu / ilgi alanları (opsiyonel) | Evet | Fal bağlamı | Fal üretimi için AI sağlayıcıya |
| Fincan fotoğrafı | Evet | Falı üretmek | AI sağlayıcıya; **30 gün içinde silinir** |
| Ses kaydı (soru) | Evet | Soruyu metne çevirmek | AI (STT) sağlayıcıya |
| Satın alma geçmişi | Evet (RevenueCat) | Kredi yönetimi | Ödeme/analitik sağlayıcı |
| Reklam kimliği | Evet (AdMob) | Ödüllü reklam | Google AdMob |
| E-posta adresi | **Opsiyonel** | Hesabı korumak/kurtarmak (kimlik doğrulama) | Paylaşılmaz — yalnız Supabase Auth |
| Konum / kişiler / mesajlar | **Hayır** | — | — |

> **E-posta "opsiyonel" olarak beyan edilmelidir.** Uygulama anonim çalışır;
> adres yalnız kullanıcı hesabını korumayı seçerse toplanır. Apple ile
> bağlanan kullanıcı "E-postamı gizle" seçerse gerçek adres bize hiç gelmez.
> App Privacy formunda "Contact Info → Email Address" işaretlenir, kullanım
> amacı **App Functionality**, izleme (tracking) **hayır**.

**Önemli beyanlar:**
- Kullanıcı anonim başlar (e-posta/şifre zorunlu değil); veri kimliğe bağlı değildir.
- Hesap koruma **isteğe bağlıdır**: kullanıcı Apple, Google veya e-posta koduyla
  hesabını kalıcılaştırabilir; böylece cihaz değişiminde kredileri ve fal
  geçmişi korunur. Bunu yapmayan kullanıcı için hiçbir işlev kısıtlanmaz.
- Fotoğraflar yalnızca fal üretimi için işlenir ve 30 gün içinde silinir.
- Kullanıcı uygulama içinden **hesabını ve tüm verilerini kalıcı silebilir**
  (delete-account fonksiyonu — Profil → Hesabımı Sil).
- Veriler pazarlama amacıyla üçüncü taraflara satılmaz.

**AI şeffaflığı (Play politikası gereği):** İçerik yapay zekâ tarafından üretilir;
uygulama içinde ve mağaza açıklamasında "eğlence amaçlıdır" ibaresi belirgindir.

---

## 5. İçerik Derecelendirmesi

- **Neden 17+/Genç Yetişkin:** Uygulama "kehanet/fal" (fortune telling) teması
  içerir; App Store bu temayı 17+ gerektirir. Şiddet, cinsellik, küfür yok.
- Play içerik derecelendirme anketinde: kumar YOK (kredi satın alma bahis değil),
  kullanıcılar arası iletişim YOK, konum paylaşımı YOK.
- Reşit olmayan kullanıcıya romantik içerik üretilmez (guardrail ile korunur;
  red-team testiyle doğrulandı).

---

## 6. Yayın Öncesi Teknik Kontrol Listesi

- [ ] Gerçek AdMob App ID + rewarded birim kimlikleri (`--dart-define` ile) —
      şu an Google test kimlikleri kullanılıyor (monetization_config.dart)
- [ ] RevenueCat gerçek API anahtarları + offering'ler (§7'deki 6 ürün)
- [ ] **Ürün fiyatları §7 tablosuna göre girildi** (özellikle 25'li paket
      $34.99 — eski $29.99 marjı %30'a düşürüyordu)
- [ ] RevenueCat webhook URL + `REVENUECAT_WEBHOOK_TOKEN` (Supabase secret)
- [ ] AdMob SSV callback URL = admob-ssv fonksiyonu (rewarded birim ayarında)
- [ ] ElevenLabs ücretli plan + gerçek `voice_id`'ler (falcilar tablosu)
- [ ] Supabase üretim projesi (şu an lokal) + fonksiyonlar deploy
- [ ] Gizlilik Politikası + Kullanım Koşulları sayfaları yayında (URL'ler yukarıda)
- [ ] **`TERMS_URL` ve `PRIVACY_URL` `--dart-define` ile geçildi** — bu ikisi
      olmadan paywall'da yasal bağlantılar GÖRÜNMEZ ve App Store Yönergesi
      3.1.2 gereği gönderim **reddedilir**
- [ ] Uygulama ikonu + splash (bkz. flutter_launcher_icons yapılandırması)
- [ ] Ekran görüntüleri (6.7" + 5.5" iPhone, 7" + 10" tablet)
- [ ] App Store: "Hesap Silme" yolu belirtildi (Profil → Hesabımı Sil)
- [ ] **Hesap koruma yapılandırması tamam** (§8) — Apple yetkilendirmesi,
      Google istemci kimlikleri, Supabase manuel bağlama ve `{{ .Token }}`
      içeren e-posta şablonları

**Yayın derlemesi örneği:**

```bash
flutter build ipa --release \
  --dart-define=REVENUECAT_APPLE_KEY=appl_xxx \
  --dart-define=ADMOB_REWARDED_IOS=ca-app-pub-xxx/yyy \
  --dart-define=TERMS_URL=https://falcim.app/kullanim-kosullari \
  --dart-define=PRIVACY_URL=https://falcim.app/gizlilik \
  --dart-define=GOOGLE_IOS_CLIENT_ID=xxx.apps.googleusercontent.com \
  --dart-define=GOOGLE_WEB_CLIENT_ID=yyy.apps.googleusercontent.com
```

---

## 7. Fiyatlandırma ve Ürün Yapılandırması

**Birim maliyet (ölçüldü):** premium sesli fal ≈ **$0.48** ortalama
(taban $0.38 · 3 soru kullanılırsa tavan $0.59). Kalemler: Claude ~$0.16,
ElevenLabs TTS ~$0.20 (maliyetin ~%53'ü), altyapı ~$0.02, soru başına ~$0.10.
Standart (yazılı, TTS'siz) fal ≈ **$0.08**.

**Kural:** kredi, mağaza komisyonu SONRASI maliyetin en az **2×** üstünde
satılır — %30 komisyonda bile pozitif marj kalsın. Marjlar aşağıda %30
(muhafazakâr) komisyona göredir; %15 Small Business programında ~10 puan artar.

### Kredi paketleri (tüketilebilir / consumable)

| Product ID | Kredi | Fiyat (ABD) | Kredi başına | Marj (%30 kom.) |
|---|---|---|---|---|
| `falcim_credits_1` | 1 | $1.99 | $1.99 | ~%65 |
| `falcim_credits_3` | 3 | $4.99 | $1.66 | ~%59 |
| `falcim_credits_10` | 10 | **$14.99** | $1.50 | ~%54 |
| `falcim_credits_25` | 25 | **$34.99** | $1.40 | ~%51 |

`falcim_credits_10` "en popüler" rozetiyle işaretlidir (uygulama içinde).
1'lik paket fiyat çıpasıdır: tüm "%N avantajlı" rozetleri onun birim fiyatına
göre **çalışma anında** hesaplanır, hardcode edilmez — böylece TL ve diğer
yerelleştirilmiş fiyat listelerinde de doğru yüzde görünür.

### Abonelik (auto-renewable, entitlement: `premium`)

| Product ID | Kredi | Fiyat (ABD) | Kredi başına | Marj (%30 kom.) |
|---|---|---|---|---|
| `falcim_premium_weekly` | 3 / hafta | $4.99 | $1.66 | ~%59 |
| `falcim_premium_monthly` | 12 / ay | **$16.99** | $1.42 | ~%47 |

Ayrıcalıklar: dönemlik otomatik kredi + reklamsız + Premium rozeti.
Aylık plan, haftalığın aylık karşılığından (~$21.6) %21 ucuz — yükseltme için
yeterli teşvik, marjı bozmayacak kadar ölçülü.

**Yıllık plan bilinçli olarak yok:** 12 aylık kredi hacminin COGS'u kabul
edilebilir herhangi bir yıllık fiyatı aşıyor (ör. $99.99'a 200 kredi zararına
satıştır) ve iade riski çok büyük.

**Sınırsız sesli fal asla verilmemeli:** günde 3 fal çeken bir kullanıcı
~$43/ay COGS üretir.

### Ücretsiz deneme (opsiyonel)

Mağazada tanımlanabilir (ör. haftalık plana 3 gün). Sunucu deneme/indirimli
giriş/promosyon dönemlerinde (`period_type` ≠ `NORMAL`) tam dönem kredisi
yerine yalnız **1 kredi** verir (`revenuecat-webhook` · `TRIAL_CREDITS`).
Aksi halde 3 kredilik tam grant ($1.44 COGS) sıfır gelire karşılık gelir ve
deneme suistimalini kârlı hale getirir. Tam grant ilk ödenmiş yenilemede gelir.

### Ödüllü reklam — kredi DEĞİL

Reklam ödülü **+1 ekstra standart (yazılı) fal** hakkıdır, kredi değildir.
1 kredi = 1 sesli fal ≈ $0.48 COGS; ödüllü reklam geliri ≈ $0.01 → reklam
başına kredi vermek izleme başına ~**-$0.47** zarardı (günlük 2 reklam sınırıyla
kullanıcı başına -$0.94/gün). Standart fal ≈ $0.08: huniyi besleyen kabul
edilebilir sübvansiyon. Uygulaması: `profiles.bonus_free_fal` +
`grant_free_fal()` (migration `20260725120000_ad_reward_free_fal.sql`).

### TR yerelleştirmesi (TL fiyatları)

> ⚠️ **Türkiye "ucuz pazar" olarak fiyatlanamaz.** Bu üründe maliyet
> DOLAR cinsindendir (Claude + ElevenLabs), gelir ise TL. Üstüne Türkiye'de
> dijital hizmet **KDV'si %20** ve mağaza listesi KDV **dahil** fiyattır.
> Geliştiriciye kalan: `liste ÷ 1,20 × (1 − komisyon)`.
>
> | Komisyon | Net çarpan | 1 kredi başabaş | 3 soru kullanılırsa |
> |---|---|---|---|
> | %15 (Small Business) | 0,708 | **₺32** | ₺39 |
> | %30 | 0,583 | **₺39** | ₺48 |
>
> Yani ₺40'ın altında satılan bir kredi %30 komisyonda **zarardır**. Tipik
> PPP indirimi (%50-70) burada uygulanamaz.

**Önerilen TL fiyatları** (kur 47,3 · Temmuz 2026 · KDV %20 dahil):

| Product ID | Kredi | TL fiyat | ₺/kredi | Marj %30 kom. | Marj %15 kom. |
|---|---|---|---|---|---|
| `falcim_credits_1` | 1 | ₺89,99 | 90,0 | %57 | %65 |
| `falcim_credits_3` | 3 | ₺219,99 | 73,3 | %47 | %57 |
| `falcim_credits_10` | 10 | ₺649,99 | 65,0 | %40 | %51 |
| `falcim_credits_25` | 25 | ₺1.499,99 | 60,0 | %35 | %47 |
| `falcim_premium_weekly` | 3/hafta | ₺199,99 | 66,7 | %42 | %53 |
| `falcim_premium_monthly` | 12/ay | ₺699,99 | 58,3 | %33 | %45 |

Aylık plan, haftalığın aylık karşılığından (~₺869) %19 ucuz — yükseltme teşviki
korunuyor. En yakın mağaza fiyat basamağını seç; kuruş farkı önemsiz.

TR marjları uluslararası fiyatlardan ~15 puan düşük: bu bilinçli bir taviz,
ama hiçbir basamak negatif değil. 25'li paket + yoğun soru + %30 komisyon en
dar senaryo (~%20) — kabul edilebilir tavan riski.

**TL'de asıl kaldıraç fiyat değil, maliyet ve huni:**
1. Ödüllü reklam → yazılı fal (kredi değil) değişikliği TR'de kritik: düşük
   ARPU'lu pazarda ücretsiz katman ağırlıklı kullanılır.
2. `tts_metni`'ni 1500 karaktere çekmek fal başına ~%13 maliyet düşürür —
   TR marjını doğrudan ~5 puan iyileştirir.

**FX riski — çeyrekte bir gözden geçir.** TL son 12 ayda %16 değer kaybetti;
sabit TL fiyatı marjı sessizce eritir. En sağlam operasyonel çözüm: App Store
Connect / Play Console'da **baz para birimini USD yap ve TR fiyatını mağazanın
otomatik türetmesine bırak** — kur hareketini mağaza takip eder. Yukarıdaki
tabloyu ancak bilinçli bir indirim istiyorsan manuel override olarak kullan.

Uygulama tarafında ek iş yok: "%N avantajlı" rozetleri ve kredi başına fiyat
canlı `storeProduct.price`'tan hesaplandığı için TL listesi ne olursa olsun
doğru gösterilir.

### Kapasite tavanı

ElevenLabs Creator planı ≈ **110 sesli fal/ay** (121.000 kredi ÷ ~1.100
kredi/fal). Aşılınca Pro/Scale/PAYG'a geçilmeli — yoksa sesli hat durur.

---

## 8. Hesap Koruma (Sign up / Sign in)

**Model: anonim başlat, sonra yükselt.** Girişte kayıt ekranı YOKTUR — huniyi
kırar. Kullanıcı anonim oturumla başlar; hesabını Apple, Google ya da e-posta
koduyla dilediği an kalıcılaştırır.

**Yükseltme ile giriş teknik olarak farklıdır ve karıştırılmamalıdır:**

| | Çağrı | `uid` | Sonuç |
|---|---|---|---|
| Hesabı koru | `linkIdentityWithIdToken` / `updateUser(email:)` | **DEĞİŞMEZ** | Krediler, fal geçmişi, RevenueCat eşlemesi korunur |
| Giriş yap | `signInWithIdToken` / `signInWithOtp` | **DEĞİŞİR** | Başka hesaba geçilir; cihazdaki anonim hesap ulaşılamaz olur |

Bu yüzden giriş akışı, cihazdaki anonim hesapta kredi ya da fal varsa önce
açık bir uyarı gösterir; yükseltme akışında böyle bir uyarı yoktur (kayıp yok).

**"Zaten hesabım var" ile Apple/Google'a girip o kimliğin hesabı YOKSA**
Supabase sessizce yeni bir kullanıcı açardı (e-postadaki `shouldCreateUser:
false` karşılığı sağlayıcı yolunda yoktur). İstemci bunu geri alır: sunucu
zaman damgaları (`created_at ≈ last_sign_in_at`) **ve** profilin boş olması
birlikte doğrulanırsa önce eski oturuma dönülür, sonra kazara açılan hesap
`delete-account` ile silinir; kullanıcı "hesabın yok" mesajını görür.
Belirsizlikte hiçbir şey yapılmaz — gerçek bir hesabı silmek en kötü sonuç.

**Üçüncü mod — giriş yöntemlerini yönet (`/account?mode=manage`).** Korunmuş
hesap ikinci bir yöntem ekleyebilir (birini kaybedince kilitlenmesin),
e-posta adresini değiştirebilir ve bir yöntemi çıkarabilir. **Son kimliğin
"Çıkar" düğmesi hiç görünmez** — kullanıcı kendini hesabının dışında
bırakamaz (sunucu da `single_identity_not_deletable` ile reddeder).

`double_confirm_changes = true` olduğu için MEVCUT adresi değiştirmek **iki
kod** ister (eski ve yeni adrese ayrı ayrı gider). İlk kod doğrulandığında
`new_email` dolu kalır; arayüz bunu görüp ikinci kodu ister. Bu ayar
kapatılırsa akış tek koda düşer ama eski posta kutusunun sahibi değişiklikten
habersiz kalır — açık bırakılması tavsiye edilir.

**Kullanıcının bu ekranlara ulaştığı yerler:** onboarding ilk adımı ("Zaten
hesabım var" — yeni cihazda hesaba dönmenin tek yolu), Profil → hesap kartı
(anonimse koruma, korunmuşsa yönetim), satın alma sonrası davet (değerin en
somut olduğu an) ve çıkış sonrası (giriş ekranına düşer; splash'e gitmek
anında yeni bir anonim hesap açardı).

**Yapılandırma adımları:**

1. **Apple Developer** → App ID `com.bariskiray.falcim` için *Sign In with
   Apple* yeteneğini aç. `ios/Runner/Runner.entitlements` ve pbxproj'daki
   `CODE_SIGN_ENTITLEMENTS` hazır; portal açılmazsa **imzalama başarısız olur**.
2. **Supabase → Authentication → Providers → Apple**: aç, *Client IDs*'e iOS
   paket kimliğini yaz (`com.bariskiray.falcim`).
3. **Google Cloud Console**: iOS ve Android OAuth istemcileri (Android için
   imzalama SHA-1 parmak izi) + bir Web istemcisi oluştur.
   - Supabase → Providers → Google: *Client ID* = **Web** istemcisi,
     *Authorized Client IDs* = iOS ve Android istemcileri. (Yerel
     `config.toml`'da ayrı alan yoktur; üçü de `client_id`'ye virgülle yazılır.)
   - `ios/Flutter/Auth.xcconfig` → `GOOGLE_REVERSED_CLIENT_ID` değerini iOS
     istemci kimliğinin **ters çevrilmiş** hâliyle değiştir
     (`123-abc.apps.googleusercontent.com` → `com.googleusercontent.apps.123-abc`).
     Info.plist'teki `CFBundleURLTypes` bu değeri derleme zamanında alır;
     yer tutucu (`DEGISTIR-BENI`) kalırsa iOS'ta Google girişi geri dönüşte
     sessizce başarısız olur.
4. **Supabase → Authentication → Manual Linking: AÇIK.** Kapalıyken anonim
   hesabın yükseltilmesi `manual_linking_disabled` ile reddedilir.
   (`supabase/config.toml` → `enable_manual_linking = true`.)
5. **E-posta şablonları `{{ .Token }}` içermeli** (Authentication → Email
   Templates → *Magic Link*, *Change Email Address*, *Confirm signup*).
   Yalnız `{{ .ConfirmationURL }}` içeren varsayılan şablonlarla kullanıcıya
   kod ULAŞMAZ. Yerel karşılıkları `supabase/templates/` altında hazırdır.
6. **Üretim SMTP'si** (Authentication → SMTP Settings): Supabase'in yerleşik
   e-posta göndericisi saatte birkaç mesajla sınırlıdır; canlıda kod
   e-postaları sessizce kuyruklanır.

**App Store Yönergesi 4.8 (Login Services):** uygulama Google girişi sunduğu
için Sign in with Apple da **eşdeğer** bir seçenek olarak sunulmak zorundadır.
Hesap ekranında Apple düğmesi ilk sırada ve diğerleriyle aynı boyuttadır;
`AuthConfig.appleEnabled` iOS'ta daima true'dur.

**Kimlik bağlamayan kullanıcı için güvenlik ağı:** RevenueCat `TRANSFER`
olayı (aynı mağaza hesabı, yeni kurulum) `transfer_credits` RPC'siyle
harcanmamış bakiyeyi yeni kullanıcıya taşır. Bu, kimlik bağlamanın yerine
geçmez — yalnız consumable kredilerin sessizce kaybolmasını önler.

**Anonim kayıt temizliği:** `purge_stale_anonymous_users` (pg_cron, her gece
03:30) hiç kullanılmamış anonim hesapları siler. Ölçüt muhafazakârdır: falı,
satın alması, reklam hakkı, dosyası veya 'welcome' dışında defter hareketi
olan hesap ASLA silinmez.
