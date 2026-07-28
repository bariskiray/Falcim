/**
 * Tarot falı uçtan uca testi (standart + premium).
 *   deno run --allow-net --allow-read --allow-env scripts/test_read_tarot.ts
 * Not: fonksiyonlar env ile servis edilmeli:
 *   supabase functions serve --env-file supabase/functions/.env --no-verify-jwt
 */
import { createClient, SupabaseClient } from "npm:@supabase/supabase-js@2";

const URL = "http://127.0.0.1:54321";
const KEY = "sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH";

let pass = 0, fail = 0;
const check = (n: string, ok: boolean, d = "") => {
  console.log(`  ${ok ? "✅" : "❌"} ${n}${d ? ` — ${d}` : ""}`);
  ok ? pass++ : fail++;
};

interface Card {
  id: string;
  reversed: boolean;
  pos: number;
}

async function makeTarot(
  c: SupabaseClient,
  uid: string,
  opts: { premium: boolean; spread: string; cards: Card[]; intention?: string },
): Promise<string> {
  const { data, error } = await c.from("fortunes").insert({
    user_id: uid,
    falci_id: "zuhal",
    kind: "tarot",
    spread: opts.spread,
    cards: opts.cards,
    intention: opts.intention ?? null,
    is_premium: opts.premium,
    locale: "tr",
  }).select("id").single();
  if (error) throw new Error(`insert: ${error.message}`);
  return data!.id;
}

async function read(c: SupabaseClient, id: string) {
  return await c.functions.invoke("read-tarot", { body: { fortune_id: id } });
}

const c = createClient(URL, KEY);
const { data: auth } = await c.auth.signInAnonymously();
const uid = auth!.user!.id;
const p0 = (await c.from("profiles").select().eq("id", uid).single()).data;
console.log(`kullanıcı ${uid.slice(0, 8)} — kredi ${p0.credits}\n`);

// ── STANDART TAROT (Üç Kart, yazılı) ──
console.log("═══ STANDART TAROT (Üç Kart · yazılı · günlük ücretsiz) ═══");
const f1 = await makeTarot(c, uid, {
  premium: false,
  spread: "three_card",
  intention: "İşimde yeni bir yola girmeli miyim?",
  cards: [
    { id: "the_tower", reversed: true, pos: 0 },
    { id: "the_star", reversed: false, pos: 1 },
    { id: "the_sun", reversed: false, pos: 2 },
  ],
});
console.log("  üretiliyor (~30sn)...");
await read(c, f1);
const r1 = (await c.from("fortunes").select().eq("id", f1).single()).data;
const pc1 = (await c.from("profiles").select().eq("id", uid).single()).data;
check("Standart hazır", r1.status === "ready", `${r1.status}${r1.error_reason ? "/" + r1.error_reason : ""}`);
check("Günlük ücretsiz (kredi harcanmadı)", r1.was_free === true && pc1.credits === p0.credits, `kredi ${pc1.credits}`);
check("SES YOK (yazılı)", r1.audio_path === null);
const semb1 = r1.fal_json?.semboller ?? [];
check("3 kart yorumu", semb1.length === 3, `${semb1.length} kart`);
check("Kart adları + ters işareti", semb1[0]?.sembol?.includes("ters") === true, semb1.map((s: {sembol: string}) => s.sembol).join(", "));
check("Konum etiketleri (Geçmiş/Şimdi/Gelecek)", semb1[0]?.konum === "Geçmiş" && semb1[2]?.konum === "Gelecek", semb1.map((s: {konum: string}) => s.konum).join(" · "));
check("Her kartta yorum var", semb1.every((s: {anlam: string}) => (s.anlam?.length ?? 0) > 20));
check("Sentez var", (r1.fal_json?.sentez?.length ?? 0) > 30);
check("Tavsiye var", (r1.fal_json?.tavsiye?.length ?? 0) > 15);
const len1 = r1.fal_json?.tts_metni?.length ?? 0;
check("Metin KISA (200-1100)", len1 > 200 && len1 < 1100, `${len1} karakter`);
console.log(`\n  ── tts_metni önizleme ──\n  ${(r1.fal_json?.tts_metni ?? "").slice(0, 240)}...\n`);

// ── PREMIUM TAROT (Aşk, sesli, ters kart) ──
console.log("═══ PREMIUM TAROT (Aşk · sesli · kredi) ═══");
const f2 = await makeTarot(c, uid, {
  premium: true,
  spread: "love",
  cards: [
    { id: "the_lovers", reversed: false, pos: 0 },
    { id: "the_moon", reversed: true, pos: 1 },
    { id: "wheel_of_fortune", reversed: false, pos: 2 },
  ],
});
console.log("  üretiliyor (~60sn)...");
await read(c, f2);
const r2 = (await c.from("fortunes").select().eq("id", f2).single()).data;
const pc2 = (await c.from("profiles").select().eq("id", uid).single()).data;
check("Premium hazır", r2.status === "ready", `${r2.status}${r2.error_reason ? "/" + r2.error_reason : ""}`);
check("Kredi harcandı (1→0)", pc2.credits === p0.credits - 1, `kredi ${pc2.credits}`);
check("SES VAR", r2.audio_path !== null && r2.audio_duration_sec > 0, `${r2.audio_duration_sec}sn`);
check("Altyazı cümleleri var", (r2.char_timestamps?.length ?? 0) > 3, `${r2.char_timestamps?.length ?? 0} cümle`);
const semb2 = r2.fal_json?.semboller ?? [];
check("Aşk konumları (Sen/Partnerin/İlişki)", semb2[0]?.konum === "Sen", semb2.map((s: {konum: string}) => s.konum).join(" · "));
const len2 = r2.fal_json?.tts_metni?.length ?? 0;
check("Metin UZUN (>1400)", len2 > 1400, `${len2} karakter`);

// ── İKİNCİ STANDART (günlük hak bitti; kahve ile paylaşılır) ──
console.log("\n═══ İKİNCİ STANDART TAROT (günlük hak bitti) ═══");
const f3 = await makeTarot(c, uid, {
  premium: false,
  spread: "single",
  cards: [{ id: "the_world", reversed: false, pos: 0 }],
});
await read(c, f3);
const r3 = (await c.from("fortunes").select().eq("id", f3).single()).data;
check("daily_used ile reddedildi", r3.status === "failed" && r3.error_reason === "daily_used", `${r3.status}/${r3.error_reason}`);

console.log(`\n${"═".repeat(50)}\nSONUÇ: ${pass} geçti, ${fail} kaldı`);
if (fail > 0) Deno.exit(1);
