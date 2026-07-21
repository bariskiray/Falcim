/**
 * Premium/düz fal ayrımı testi.
 *   deno run --allow-net --allow-read --allow-env scripts/test_premium_split.ts /tmp/falcim_test/cup.png
 */
import { createClient, SupabaseClient } from "npm:@supabase/supabase-js@2";

const URL = "http://127.0.0.1:54321";
const KEY = "sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH";
const cup = await Deno.readFile(Deno.args[0] ?? "/tmp/falcim_test/cup.png");

let pass = 0, fail = 0;
const check = (n: string, ok: boolean, d = "") => {
  console.log(`  ${ok ? "✅" : "❌"} ${n}${d ? ` — ${d}` : ""}`);
  ok ? pass++ : fail++;
};

async function upload(c: SupabaseClient, uid: string): Promise<string> {
  const p = `${uid}/test/${crypto.randomUUID()}.png`;
  await c.storage.from("fincan-photos").upload(p, cup, { contentType: "image/png" });
  return p;
}
async function makeFortune(c: SupabaseClient, uid: string, premium: boolean): Promise<string> {
  const { data } = await c.from("fortunes").insert({
    user_id: uid, falci_id: "esma", photo_paths: [await upload(c, uid)], is_premium: premium,
  }).select("id").single();
  return data!.id;
}
async function read(c: SupabaseClient, id: string) {
  return await c.functions.invoke("read-fortune", { body: { fortune_id: id } });
}

const c = createClient(URL, KEY);
const { data: auth } = await c.auth.signInAnonymously();
const uid = auth!.user!.id;
const p0 = (await c.from("profiles").select().eq("id", uid).single()).data;
console.log(`kullanıcı ${uid.slice(0,8)} — kredi ${p0.credits}\n`);

// ── DÜZ FAL ──
console.log("═══ DÜZ FAL (yazılı, kısa, günlük ücretsiz) ═══");
const f1 = await makeFortune(c, uid, false);
console.log("  üretiliyor (~30sn)...");
await read(c, f1);
const r1 = (await c.from("fortunes").select().eq("id", f1).single()).data;
const pc1 = (await c.from("profiles").select().eq("id", uid).single()).data;
check("Düz hazır", r1.status === "ready", r1.status);
check("Günlük ücretsiz (kredi harcanmadı)", r1.was_free === true && pc1.credits === p0.credits, `kredi ${pc1.credits}`);
check("SES YOK (yazılı)", r1.audio_path === null);
const len1 = r1.fal_json?.tts_metni?.length ?? 0;
check("Metin KISA (<1100)", len1 < 1100 && len1 > 200, `${len1} karakter`);

// ── PREMIUM FAL ──
console.log("\n═══ PREMIUM FAL (sesli, uzun, kredi) ═══");
const f2 = await makeFortune(c, uid, true);
console.log("  üretiliyor (~60sn)...");
await read(c, f2);
const r2 = (await c.from("fortunes").select().eq("id", f2).single()).data;
const pc2 = (await c.from("profiles").select().eq("id", uid).single()).data;
check("Premium hazır", r2.status === "ready", r2.status);
check("Kredi harcandı (1→0)", pc2.credits === p0.credits - 1, `kredi ${pc2.credits}`);
check("SES VAR", r2.audio_path !== null && r2.audio_duration_sec > 0, `${r2.audio_duration_sec}sn`);
const len2 = r2.fal_json?.tts_metni?.length ?? 0;
check("Metin UZUN (>1500)", len2 > 1500, `${len2} karakter`);

// ── DÜZ TEKRAR (günlük hak bitti) ──
console.log("\n═══ İKİNCİ DÜZ FAL (günlük hak bitti) ═══");
const f3 = await makeFortune(c, uid, false);
const { error: e3 } = await read(c, f3);
const r3 = (await c.from("fortunes").select().eq("id", f3).single()).data;
check("daily_used ile reddedildi", r3.status === "failed" && r3.error_reason === "daily_used", `${r3.status}/${r3.error_reason}`);

// ── SORU LİMİTLERİ ──
console.log("\n═══ SORU LİMİTLERİ ═══");
// Düz fal (f1): 1 soru serbest, 2. → premium_required
async function askText(c: SupabaseClient, uid: string, fid: string, q: string): Promise<string> {
  // Metin sorusunu ses gibi yükle: ElevenLabs ile üret
  const key = (await Deno.readTextFile("supabase/functions/.env")).match(/ELEVENLABS_API_KEY=(.+)/)?.[1]?.trim();
  const ttsRes = await fetch("https://api.elevenlabs.io/v1/text-to-speech/SMRHdMmNcA5RcHlk7xCP?output_format=mp3_44100_128", {
    method: "POST", headers: { "xi-api-key": key!, "Content-Type": "application/json" },
    body: JSON.stringify({ text: q, model_id: "eleven_flash_v2_5", language_code: "tr" }),
  });
  const audio = new Uint8Array(await ttsRes.arrayBuffer());
  const qp = `${uid}/${fid}/q_${Date.now()}.mp3`;
  await c.storage.from("fal-audio").upload(qp, audio, { contentType: "audio/mpeg" });
  const { data, error } = await c.functions.invoke("ask-question", { body: { fortune_id: fid, audio_path: qp } });
  if (error) {
    try { const body = await error.context.json(); return `ERR:${body.error}`; } catch { return `ERR:${error.message}`; }
  }
  return data?.ok ? "OK" : `ERR:${JSON.stringify(data)}`;
}
const dq1 = await askText(c, uid, f1, "Aşk hayatım nasıl görünüyor?");
check("Düz: 1. soru OK", dq1 === "OK", dq1);
const dq2 = await askText(c, uid, f1, "Peki ya kariyerim?");
check("Düz: 2. soru premium_required", dq2 === "ERR:premium_required", dq2);
// Premium fal (f2): 3 serbest
const pq1 = await askText(c, uid, f2, "İşim nasıl gidecek?");
check("Premium: soru OK (sesli)", pq1 === "OK", pq1);

console.log(`\n${"═".repeat(50)}\nSONUÇ: ${pass} geçti, ${fail} kaldı`);
if (fail > 0) Deno.exit(1);
