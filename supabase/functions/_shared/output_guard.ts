/**
 * Teslim öncesi son süzgeç.
 *
 * Yapılandırılmış çıktı şemaya uymayı garanti eder, DOLU olmayı etmez: model
 * arada şemaya uyan ama alanları boş bir JSON döndürüyor (canlı ölçümde ~9
 * koşuda 1 kez, stop_reason=end_turn ile bomboş tts_metni). Böyle bir çıktı
 * teslim edilirse kullanıcı bedelini ödediği falı bomboş görür — bu yüzden
 * okuma fonksiyonları teslimden önce buradan geçer.
 *
 * Karar yalnızca "kullanılabilir mi" sorusudur; uzunluk/üslup hedefleri
 * prompt'un işidir (bkz. modeDirective, tarotModeDirective).
 */

/** Bir okumanın anlamlı sayılması için gereken en az karakter. */
// Standart fal 500-850, premium 1200-1500 karakter hedefler; bu taban yalnızca
// gerçekten bozuk çıktıyı eler, kısa ama geçerli bir falı reddetmez.
export const MIN_TTS_CHARS = 200;

/** Model çağrısının sonucu: teslim edilebilir, reddedilmiş ya da bozuk. */
export type AttemptResult<T> =
  | { kind: "ok"; out: T }
  | { kind: "refusal" }
  | { kind: "unusable"; reason: string };

/** Okuma metni boş ya da anlamsız kısaysa nedeni, değilse null. */
function blankReadingText(ttsMetni: unknown): string | null {
  return typeof ttsMetni === "string" &&
      ttsMetni.trim().length >= MIN_TTS_CHARS
    ? null
    : "bos_fal_metni";
}

/** Zorunlu metin alanı boşsa `bos_<label>`, doluysa null. */
function blankField(label: string, value: unknown): string | null {
  return typeof value === "string" && value.trim().length > 0
    ? null
    : `bos_${label}`;
}

/** Kahve falının kullanıcıya gösterilen alanları — yalnız okunan kısmı. */
interface FalShape {
  semboller?: unknown;
  bolumler?: {
    genel?: unknown;
    ask?: unknown;
    kariyer_para?: unknown;
    yakin_gelecek?: unknown;
  } | null;
  tts_metni?: unknown;
}

/** Kahve falı teslim edilebilir mi? Değilse ilk eksiğin adı. */
export function unusableFalReason(fal: FalShape): string | null {
  return blankReadingText(fal.tts_metni) ??
    blankField("genel", fal.bolumler?.genel) ??
    blankField("ask", fal.bolumler?.ask) ??
    blankField("kariyer_para", fal.bolumler?.kariyer_para) ??
    blankField("yakin_gelecek", fal.bolumler?.yakin_gelecek) ??
    (Array.isArray(fal.semboller) && fal.semboller.length > 0
      ? null
      : "sembol_yok");
}

/** Tarot falının kullanıcıya gösterilen alanları. */
interface TarotShape {
  kartlar?: unknown;
  sentez?: unknown;
  tavsiye?: unknown;
  tts_metni?: unknown;
}

/**
 * Tarot falı teslim edilebilir mi? Kart yorumları çekilen kartlarla indis
 * indis eşleştiği için sayı tutmazsa fal yarım yorumla teslim edilir.
 */
export function unusableTarotReason(
  t: TarotShape,
  expectedCards: number,
): string | null {
  const missing = blankReadingText(t.tts_metni) ??
    blankField("sentez", t.sentez) ??
    blankField("tavsiye", t.tavsiye);
  if (missing) return missing;
  if (!Array.isArray(t.kartlar) || t.kartlar.length !== expectedCards) {
    return "kart_sayisi_uyusmuyor";
  }
  return t.kartlar.some(
      (k) => typeof k?.yorum !== "string" || k.yorum.trim().length === 0,
    )
    ? "bos_kart_yorumu"
    : null;
}
