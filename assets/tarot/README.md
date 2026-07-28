# Tarot kart görselleri — Rider–Waite–Smith (1909)

22 Majör Arkana kartının orijinal Rider–Waite–Smith taramaları.

- **Sanatçı:** Pamela Colman Smith (1878–1951), metin: A. E. Waite
- **Yayın:** 1909 (Rider & Company, Londra)
- **Lisans:** Kamu malı (public domain). ABD'de 1929 öncesi yayın; TR/AB'de
  sanatçının ölümünden 70 yıl sonra (2022) süre doldu. Ticari kullanım serbest.
- **Kaynak:** Wikimedia Commons — `File:RWS Tarot NN <Ad>.jpg`
  (ör. https://commons.wikimedia.org/wiki/File:RWS_Tarot_00_Fool.jpg)

## İşlem hattı

Orijinal taramalar ~1110×1920 JPEG. Uygulanan adımlar:

1. Kartın kağıt kenarı ve alttaki İngilizce başlık şeridi kırpıldı — yalnız
   siyah çerçevenin içindeki illüstrasyon kaldı (kart adı uygulamada
   yerelleştirilmiş olarak gösteriliyor, çift başlık istemiyoruz).
2. Tam 1:1.6 orana getirildi (`kTarotCardRatio`).
3. 420×672'ye indirildi (en büyük gösterim 150pt ≈ 450px @3x), hafif
   yumuşatma ile tarama tramı temizlendi.
4. `cwebp -q 76 -m 6 -sharp_yuv` → ~50KB/kart, toplam ~1.1MB.

Dosya adı = `TarotCard.id` (bkz. `lib/core/tarot_deck.dart`), backend'deki
kart kimlikleriyle aynı snake_case.
