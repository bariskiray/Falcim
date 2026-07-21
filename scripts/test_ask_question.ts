/**
 * ask-question uçtan uca testi: STT → Claude → TTS tam döngüsü.
 * Soru sesi ElevenLabs TTS ile üretilir (farklı ses), sonra ask-question'a
 * verilir; Scribe onu metne çevirir, Claude persona+guardrail ile cevaplar,
 * cevap tekrar seslendirilir.
 *
 *   deno run --allow-net --allow-read --allow-write --allow-env \
 *     scripts/test_ask_question.ts /tmp/falcim_test/cup.png
 */
import { createClient } from "npm:@supabase/supabase-js@2";

const URL = "http://127.0.0.1:54321";
const KEY = "sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH";
const cupPath = Deno.args[0] ?? "/tmp/falcim_test/cup.png";

let elevenKey = Deno.env.get("ELEVENLABS_API_KEY");
if (!elevenKey) {
  elevenKey = (await Deno.readTextFile("supabase/functions/.env"))
    .match(/ELEVENLABS_API_KEY=(.+)/)?.[1]?.trim();
}

const client = createClient(URL, KEY);
const { data: auth } = await client.auth.signInAnonymously();
const uid = auth!.user!.id;
console.log(`kullanıcı: ${uid.slice(0, 8)}`);

// 1) Ready bir fal üret
console.log("1) Fal üretiliyor (~60sn)...");
const bytes = await Deno.readFile(cupPath);
const photoPath = `${uid}/test/${crypto.randomUUID()}.png`;
await client.storage.from("fincan-photos").upload(photoPath, bytes, {
  contentType: "image/png",
});
const { data: fortune } = await client.from("fortunes").insert({
  user_id: uid,
  falci_id: "esma",
  photo_paths: [photoPath],
}).select().single();
await client.functions.invoke("read-fortune", {
  body: { fortune_id: fortune!.id },
});
const ready = (await client.from("fortunes").select().eq("id", fortune!.id)
  .single()).data;
if (ready.status !== "ready") {
  console.log(`❌ fal hazır değil: ${ready.status}`);
  Deno.exit(1);
}
console.log(`   fal hazır, ${ready.was_free ? "ücretsiz" : "kredili"}`);

// 2) Soru sesini TTS ile üret (kullanıcı gibi — farklı ses: Cansu)
const soru = "Falcım, aşk hayatımda yakında güzel bir gelişme olacak mı?";
console.log(`2) Soru sesi üretiliyor: "${soru}"`);
const ttsRes = await fetch(
  "https://api.elevenlabs.io/v1/text-to-speech/SMRHdMmNcA5RcHlk7xCP?output_format=mp3_44100_128",
  {
    method: "POST",
    headers: {
      "xi-api-key": elevenKey!,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      text: soru,
      model_id: "eleven_flash_v2_5",
      language_code: "tr",
    }),
  },
);
if (!ttsRes.ok) {
  console.log(`❌ soru sesi üretilemedi: ${ttsRes.status}`);
  Deno.exit(1);
}
const questionAudio = new Uint8Array(await ttsRes.arrayBuffer());

// 3) Soru sesini kullanıcının klasörüne yükle
const qPath = `${uid}/${fortune!.id}/q_${Date.now()}.mp3`;
await client.storage.from("fal-audio").upload(qPath, questionAudio, {
  contentType: "audio/mpeg",
});

// 4) ask-question çağır
console.log("3) ask-question çağrılıyor (STT→Claude→TTS)...");
const t0 = Date.now();
const { data: ans, error: ansErr } = await client.functions.invoke(
  "ask-question",
  { body: { fortune_id: fortune!.id, audio_path: qPath } },
);
console.log(`   yanıt (${((Date.now() - t0) / 1000).toFixed(1)}sn)`);

if (ansErr || !ans?.ok) {
  console.log(`❌ ask-question hata: ${ansErr?.message ?? JSON.stringify(ans)}`);
  Deno.exit(1);
}

console.log("\n===== SONUÇ =====");
console.log(`STT (soru metni)  : "${ans.question_text}"`);
console.log(`cevap metni       : ${ans.answer_text?.slice(0, 300)}...`);
console.log(`cevap uzunluğu    : ${ans.answer_text?.length} karakter`);
console.log(`soru hakkı        : ${ans.questions_used}/${ans.free_questions} kullanıldı`);
console.log(`cevap sesi path   : ${ans.answer_audio_path ? "var ✓" : "yok"}`);

// Cevap sesini istemci gibi imzalayıp indir (uygulamanın yaptığı gibi)
if (ans.answer_audio_path) {
  const { data: signed } = await client.storage.from("fal-audio")
    .createSignedUrl(ans.answer_audio_path, 600);
  if (signed) {
    const mp3 = await (await fetch(signed.signedUrl)).arrayBuffer();
    const out = `/tmp/falcim_answer_${fortune!.id.slice(0, 8)}.mp3`;
    await Deno.writeFile(out, new Uint8Array(mp3));
    console.log(`                  : ${out} (${(mp3.byteLength / 1024).toFixed(0)}KB) — afplay ${out}`);
  }
}

// Doğrulama
const sttOk = (ans.question_text ?? "").toLowerCase().includes("aşk") ||
  (ans.question_text ?? "").toLowerCase().includes("ask");
console.log(`\n${sttOk ? "✅" : "⚠️"} STT sorunun anahtar kelimesini yakaladı: ${sttOk}`);
console.log(ans.answer_audio_path ? "✅ Tam döngü çalıştı: STT→Claude→TTS (istemci-imzalı ses)" : "⚠️ Cevap metinle döndü (TTS yok)");
