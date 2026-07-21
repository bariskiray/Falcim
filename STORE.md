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
| Konum / kişiler / mesajlar | **Hayır** | — | — |

**Önemli beyanlar:**
- Kullanıcı anonim başlar (e-posta/şifre zorunlu değil); veri kimliğe bağlı değildir.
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
- [ ] RevenueCat gerçek API anahtarları + offering'ler (3/10/25 kredi ürünleri)
- [ ] RevenueCat webhook URL + `REVENUECAT_WEBHOOK_TOKEN` (Supabase secret)
- [ ] AdMob SSV callback URL = admob-ssv fonksiyonu (rewarded birim ayarında)
- [ ] ElevenLabs ücretli plan + gerçek `voice_id`'ler (falcilar tablosu)
- [ ] Supabase üretim projesi (şu an lokal) + fonksiyonlar deploy
- [ ] Gizlilik Politikası + Kullanım Koşulları sayfaları yayında (URL'ler yukarıda)
- [ ] Uygulama ikonu + splash (bkz. flutter_launcher_icons yapılandırması)
- [ ] Ekran görüntüleri (6.7" + 5.5" iPhone, 7" + 10" tablet)
- [ ] App Store: "Hesap Silme" yolu belirtildi (Profil → Hesabımı Sil)
```
