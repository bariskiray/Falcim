// Teslim süzgeci testleri:  deno test supabase/functions/_shared/
import { assertEquals } from "jsr:@std/assert@1";
import {
  MIN_TTS_CHARS,
  unusableFalReason,
  unusableTarotReason,
} from "./output_guard.ts";

const metin = "a".repeat(MIN_TTS_CHARS);

const saglamFal = {
  semboller: [{ sembol: "kuş", konum: "kulp", anlam: "haber" }],
  bolumler: {
    genel: "genel",
    ask: "aşk",
    kariyer_para: "kariyer",
    yakin_gelecek: "yakın gelecek",
  },
  tts_metni: metin,
};

const saglamTarot = {
  kartlar: [
    { ad: "Ay", konum: "Geçmiş", yon: "ters", yorum: "sis dağılıyor" },
    { ad: "Aşıklar", konum: "Şimdi", yon: "düz", yorum: "bir seçim var" },
  ],
  sentez: "sentez",
  tavsiye: "tavsiye",
  tts_metni: metin,
};

Deno.test("sağlam kahve falı teslim edilir", () => {
  assertEquals(unusableFalReason(saglamFal), null);
});

Deno.test("canlıda gözlenen bozukluk: diğer alanlar dolu, tts_metni boş", () => {
  // stop_reason=end_turn ile gelen, şemaya uyan ama okunamaz çıktı.
  assertEquals(
    unusableFalReason({ ...saglamFal, tts_metni: "" }),
    "bos_fal_metni",
  );
});

Deno.test("yalnız boşluktan ibaret metin de elenir", () => {
  assertEquals(
    unusableFalReason({ ...saglamFal, tts_metni: "   \n\t  " }),
    "bos_fal_metni",
  );
});

Deno.test("eşiğin altındaki metin elenir, eşikteki geçer", () => {
  assertEquals(
    unusableFalReason({ ...saglamFal, tts_metni: "a".repeat(MIN_TTS_CHARS - 1) }),
    "bos_fal_metni",
  );
  assertEquals(unusableFalReason(saglamFal), null);
});

Deno.test("boş bölüm adıyla birlikte bildirilir", () => {
  assertEquals(
    unusableFalReason({
      ...saglamFal,
      bolumler: { ...saglamFal.bolumler, ask: "" },
    }),
    "bos_ask",
  );
  assertEquals(
    unusableFalReason({
      ...saglamFal,
      bolumler: { ...saglamFal.bolumler, yakin_gelecek: "  " },
    }),
    "bos_yakin_gelecek",
  );
});

Deno.test("bolumler hiç yoksa çökmez, eksiği bildirir", () => {
  assertEquals(unusableFalReason({ ...saglamFal, bolumler: null }), "bos_genel");
  assertEquals(unusableFalReason({ tts_metni: metin }), "bos_genel");
});

Deno.test("sembolsüz fal elenir", () => {
  assertEquals(unusableFalReason({ ...saglamFal, semboller: [] }), "sembol_yok");
  assertEquals(
    unusableFalReason({ ...saglamFal, semboller: undefined }),
    "sembol_yok",
  );
});

Deno.test("sağlam tarot falı teslim edilir", () => {
  assertEquals(unusableTarotReason(saglamTarot, 2), null);
});

Deno.test("tarot: boş metin ve boş alanlar elenir", () => {
  assertEquals(
    unusableTarotReason({ ...saglamTarot, tts_metni: "" }, 2),
    "bos_fal_metni",
  );
  assertEquals(
    unusableTarotReason({ ...saglamTarot, sentez: "" }, 2),
    "bos_sentez",
  );
  assertEquals(
    unusableTarotReason({ ...saglamTarot, tavsiye: "   " }, 2),
    "bos_tavsiye",
  );
});

Deno.test("tarot: kart sayısı çekilenle uyuşmalı", () => {
  // Yorumlar çekilen kartlarla indis indis eşleşiyor; eksik kart, kullanıcıya
  // yorumsuz kart olarak gider.
  assertEquals(
    unusableTarotReason(saglamTarot, 3),
    "kart_sayisi_uyusmuyor",
  );
  assertEquals(
    unusableTarotReason({ ...saglamTarot, kartlar: undefined }, 2),
    "kart_sayisi_uyusmuyor",
  );
});

Deno.test("tarot: tek bir kartın yorumu boşsa da elenir", () => {
  assertEquals(
    unusableTarotReason({
      ...saglamTarot,
      kartlar: [saglamTarot.kartlar[0], { ...saglamTarot.kartlar[1], yorum: "" }],
    }, 2),
    "bos_kart_yorumu",
  );
});
