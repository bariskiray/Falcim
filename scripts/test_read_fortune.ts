/**
 * read-fortune uçtan uca testi (lokal Supabase + `supabase functions serve` gerekir).
 *
 * Kullanım:
 *   deno run --allow-net --allow-read --allow-write --allow-env scripts/test_read_fortune.ts
 *     → fincan OLMAYAN 1x1 görselle red + iade yolunu test eder
 *   deno run ... scripts/test_read_fortune.ts /yol/gercek_fincan.jpg
 *     → gerçek fotoğrafla tam falı test eder, mp3'ü /tmp'ye indirir
 */
import { createClient } from "npm:@supabase/supabase-js@2";

const URL = "http://127.0.0.1:54321";
const KEY = "sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH";

// 1x1 kırmızı PNG — "fincan değil" yolunu tetikler
const TINY_PNG = Uint8Array.from(
  atob(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==",
  ),
  (c) => c.charCodeAt(0),
);

const imageArg = Deno.args[0];
const client = createClient(URL, KEY);

console.log("1) Anonim oturum açılıyor...");
const { data: auth, error: authErr } = await client.auth.signInAnonymously();
if (authErr || !auth.user) throw authErr ?? new Error("auth yok");
const uid = auth.user.id;
console.log(`   kullanıcı: ${uid}`);

const { data: profile0 } = await client.from("profiles").select().eq("id", uid)
  .single();
console.log(`   başlangıç kredisi: ${profile0.credits}`);

console.log("2) Fotoğraf yükleniyor...");
const bytes = imageArg ? await Deno.readFile(imageArg) : TINY_PNG;
const ext = imageArg ? (imageArg.split(".").pop() ?? "jpg") : "png";
const photoPath = `${uid}/test/${crypto.randomUUID()}.${ext}`;
const { error: upErr } = await client.storage.from("fincan-photos").upload(
  photoPath,
  bytes,
  { contentType: ext === "png" ? "image/png" : "image/jpeg" },
);
if (upErr) throw upErr;

console.log("3) Fal kaydı açılıyor...");
const { data: fortune, error: insErr } = await client.from("fortunes").insert({
  user_id: uid,
  falci_id: "esma",
  photo_paths: [photoPath],
}).select().single();
if (insErr) throw insErr;
console.log(`   fortune_id: ${fortune.id}`);

console.log("4) read-fortune çağrılıyor (30-90 sn sürebilir)...");
const t0 = Date.now();
const { data: fnData, error: fnErr } = await client.functions.invoke(
  "read-fortune",
  { body: { fortune_id: fortune.id } },
);
console.log(
  `   yanıt (${((Date.now() - t0) / 1000).toFixed(1)} sn):`,
  fnErr ? `HATA: ${fnErr.message}` : JSON.stringify(fnData),
);

const { data: final } = await client.from("fortunes").select().eq(
  "id",
  fortune.id,
).single();
const { data: profile1 } = await client.from("profiles").select().eq("id", uid)
  .single();

console.log("\n===== SONUÇ =====");
console.log(`durum        : ${final.status}`);
console.log(`hata         : ${final.error_reason ?? "-"}`);
console.log(`ücretsiz mi  : ${final.was_free}`);
console.log(`kredi (son)  : ${profile1.credits} (başlangıç ${profile0.credits})`);
if (final.fal_json) {
  const fj = final.fal_json;
  console.log(`semboller    : ${fj.semboller?.map((s: { sembol: string }) => s.sembol).join(", ")}`);
  console.log(`tts uzunluğu : ${fj.tts_metni?.length} karakter`);
  console.log(`--- tts_metni (ilk 400) ---\n${fj.tts_metni?.slice(0, 400)}...`);
}
if (final.audio_path) {
  const { data: signed } = await client.storage.from("fal-audio")
    .createSignedUrl(final.audio_path, 600);
  if (signed) {
    const mp3 = await (await fetch(signed.signedUrl)).arrayBuffer();
    const out = `/tmp/falcim_test_${fortune.id.slice(0, 8)}.mp3`;
    await Deno.writeFile(out, new Uint8Array(mp3));
    console.log(`ses          : ${out} (${final.audio_duration_sec} sn) — dinlemek için: afplay ${out}`);
  }
} else {
  console.log("ses          : yok (TTS atlandı ya da başarısız)");
}

// Doğrulama özetleri
if (!imageArg) {
  const refunded = profile1.credits === profile0.credits &&
    final.status === "rejected";
  console.log(
    refunded
      ? "\n✓ RED YOLU DOĞRU: fal reddedildi ve hak/kredi iade edildi"
      : "\n✗ BEKLENMEDİK: red + iade bekleniyordu",
  );
}
