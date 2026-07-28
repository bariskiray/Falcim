/**
 * Tarot — backend kanonik kart adları ve açılım pozisyonları.
 *
 * İstemci destesi (lib/core/tarot_deck.dart) görselden ve gösterim adlarından
 * sorumludur; burada yalnız Claude'u temellendirmek için kanonik İngilizce
 * kart adları (Rider-Waite-Smith geleneği) ve pozisyon etiketleri tutulur.
 * `id`'ler iki tarafta AYNI olmalıdır (snake_case).
 */

export type Locale = "tr" | "en";

/** id → kanonik İngilizce ad (Claude Majör Arkana'yı bu adlarla çok iyi bilir). */
export const TAROT_CARD_NAMES: Record<string, string> = {
  the_fool: "The Fool",
  the_magician: "The Magician",
  the_high_priestess: "The High Priestess",
  the_empress: "The Empress",
  the_emperor: "The Emperor",
  the_hierophant: "The Hierophant",
  the_lovers: "The Lovers",
  the_chariot: "The Chariot",
  strength: "Strength",
  the_hermit: "The Hermit",
  wheel_of_fortune: "Wheel of Fortune",
  justice: "Justice",
  the_hanged_man: "The Hanged Man",
  death: "Death",
  temperance: "Temperance",
  the_devil: "The Devil",
  the_tower: "The Tower",
  the_star: "The Star",
  the_moon: "The Moon",
  the_sun: "The Sun",
  judgement: "Judgement",
  the_world: "The World",
};

/** id → gösterim adı (fal metninde kullanıcının diline göre anılır). */
export const TAROT_CARD_NAMES_TR: Record<string, string> = {
  the_fool: "Deli",
  the_magician: "Büyücü",
  the_high_priestess: "Azize",
  the_empress: "İmparatoriçe",
  the_emperor: "İmparator",
  the_hierophant: "Aziz",
  the_lovers: "Aşıklar",
  the_chariot: "Savaş Arabası",
  strength: "Güç",
  the_hermit: "Ermiş",
  wheel_of_fortune: "Kader Çarkı",
  justice: "Adalet",
  the_hanged_man: "Asılan Adam",
  death: "Ölüm",
  temperance: "Denge",
  the_devil: "Şeytan",
  the_tower: "Kule",
  the_star: "Yıldız",
  the_moon: "Ay",
  the_sun: "Güneş",
  judgement: "Mahkeme",
  the_world: "Dünya",
};

/** Açılım pozisyon etiketleri (dile göre). */
const SPREAD_POSITIONS: Record<string, { tr: string[]; en: string[] }> = {
  single: {
    tr: ["Günün Kartı"],
    en: ["Card of the Day"],
  },
  three_card: {
    tr: ["Geçmiş", "Şimdi", "Gelecek"],
    en: ["Past", "Present", "Future"],
  },
  love: {
    tr: ["Sen", "Partnerin", "İlişkinin gidişatı"],
    en: ["You", "Your partner", "Where the relationship is heading"],
  },
};

/** Açılımın okunabilir adı. */
export function spreadName(spread: string, locale: Locale): string {
  const names: Record<string, { tr: string; en: string }> = {
    single: { tr: "Günün Kartı", en: "Card of the Day" },
    three_card: { tr: "Üç Kart açılımı (Geçmiş · Şimdi · Gelecek)", en: "Three-card spread (Past · Present · Future)" },
    love: { tr: "Aşk açılımı", en: "Love spread" },
  };
  const n = names[spread];
  return n ? n[locale] : spread;
}

export function positionLabels(spread: string, locale: Locale): string[] {
  const p = SPREAD_POSITIONS[spread];
  if (!p) return [];
  return locale === "en" ? p.en : p.tr;
}

export function cardDisplayName(id: string, locale: Locale): string {
  if (locale === "en") return TAROT_CARD_NAMES[id] ?? id;
  return TAROT_CARD_NAMES_TR[id] ?? TAROT_CARD_NAMES[id] ?? id;
}
