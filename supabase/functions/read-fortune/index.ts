import Anthropic from "@anthropic-ai/sdk";
import { adminClient, getUserId } from "../_shared/clients.ts";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";
import {
  buildUserContext,
  coreFalciPrompt,
  FAL_OUTPUT_SCHEMA,
  falciCraftPrompt,
  guardrailsPrompt,
  modeDirective,
  normalizeLocale,
  personaSystem,
  readingUserInstruction,
} from "../_shared/falci_prompt.ts";
import { textToSpeech } from "../_shared/elevenlabs.ts";
import {
  type AttemptResult,
  unusableFalReason,
} from "../_shared/output_guard.ts";

const MEDIA_TYPES: Record<string, string> = {
  jpg: "image/jpeg",
  jpeg: "image/jpeg",
  png: "image/png",
  webp: "image/webp",
  heic: "image/heic",
  heif: "image/heif",
};

interface FalOutput {
  gecerli_fincan: boolean;
  red_nedeni: string;
  semboller: { sembol: string; konum: string; anlam: string }[];
  bolumler: {
    genel: string;
    ask: string;
    kariyer_para: string;
    yakin_gelecek: string;
  };
  tts_metni: string;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const userId = await getUserId(req);
  if (!userId) return jsonResponse({ error: "unauthorized" }, 401);

  const { fortune_id } = await req.json().catch(() => ({}));
  if (!fortune_id) return jsonResponse({ error: "fortune_id gerekli" }, 400);

  const db = adminClient();

  // Fal kaydını sahiplik + durum kontrolüyle kilitle (pending → processing).
  // Eşzamanlı ikinci çağrı burada 0 satır günceller ve reddedilir.
  const { data: fortune, error: fErr } = await db
    .from("fortunes")
    .update({ status: "processing" })
    .eq("id", fortune_id)
    .eq("user_id", userId)
    .eq("status", "pending")
    .select()
    .single();
  if (fErr || !fortune) {
    return jsonResponse({ error: "fal bulunamadı ya da zaten işleniyor" }, 409);
  }

  const premium = fortune.is_premium === true;
  const locale = normalizeLocale(fortune.locale);
  let paid = false; // kredi düştüyse iade edebilmek için
  let usedFree = false;

  const fail = async (reason: string, status: "failed" | "rejected") => {
    if (paid) {
      await db.rpc("grant_credit", {
        p_user: userId,
        p_amount: 1,
        p_reason: "refund",
        p_ref: fortune_id,
      });
    }
    if (usedFree) {
      // Ücretsiz hak DOĞRU kaynağa iade edilir (günlük hak ya da reklamla
      // kazanılmış bonus — hangisi harcandıysa).
      await db.rpc("refund_free_fal", { p_user: userId, p_ref: fortune_id });
    }
    await db.from("fortunes").update({
      status,
      error_reason: reason,
    }).eq("id", fortune_id);
  };

  try {
    // 1) Ödeme fal türüne göre:
    //    Premium → 1 kredi (sesli, uzun). Düz → günlük ücretsiz hak (yazılı, kısa).
    if (premium) {
      const { data: spendOk } = await db.rpc("spend_credit", {
        p_user: userId,
        p_amount: 1,
        p_reason: "fal",
        p_ref: fortune_id,
      });
      if (spendOk !== true) {
        await db.from("fortunes").update({
          status: "failed",
          error_reason: "no_credit",
        }).eq("id", fortune_id);
        return jsonResponse({ error: "no_credit" }, 402);
      }
      paid = true;
    } else {
      const { data: freeOk } = await db.rpc("use_daily_free", {
        p_user: userId,
        p_ref: fortune_id,
      });
      if (freeOk !== true) {
        // Günlük ücretsiz hak bugün kullanılmış → düz fal yapılamaz
        await db.from("fortunes").update({
          status: "failed",
          error_reason: "daily_used",
        }).eq("id", fortune_id);
        return jsonResponse({ error: "daily_used" }, 402);
      }
      usedFree = true;
      await db.from("fortunes").update({ was_free: true }).eq("id", fortune_id);
    }

    // 2) Falcı + profil bağlamı
    const [{ data: falci }, { data: profile }] = await Promise.all([
      db.from("falcilar").select().eq("id", fortune.falci_id).single(),
      db.from("profiles").select().eq("id", userId).single(),
    ]);
    if (!falci) throw new Error("falcı kaydı yok");

    // Dile göre persona ve ses (İngilizce yoksa Türkçe varsayılana düşülür).
    const persona = locale === "en"
      ? (falci.persona_prompt_en ?? falci.persona_prompt)
      : falci.persona_prompt;
    const voiceId = locale === "en"
      ? (falci.voice_id_en ?? falci.voice_id)
      : falci.voice_id;

    // 3) Fotoğrafları indir → base64 image blokları
    const imageBlocks: Anthropic.ImageBlockParam[] = [];
    for (const path of (fortune.photo_paths as string[]).slice(0, 3)) {
      const { data: blob, error } = await db.storage
        .from("fincan-photos")
        .download(path);
      if (error || !blob) throw new Error(`fotoğraf indirilemedi: ${path}`);
      const buf = new Uint8Array(await blob.arrayBuffer());
      let b64 = "";
      const chunk = 32768;
      for (let i = 0; i < buf.length; i += chunk) {
        b64 += String.fromCharCode(...buf.subarray(i, i + chunk));
      }
      const ext = path.split(".").pop()?.toLowerCase() ?? "jpg";
      imageBlocks.push({
        type: "image",
        source: {
          type: "base64",
          media_type: (MEDIA_TYPES[ext] ??
            "image/jpeg") as Anthropic.Base64ImageSource["media_type"],
          data: btoa(b64),
        },
      });
    }
    if (imageBlocks.length === 0) throw new Error("fotoğraf yok");

    // 4) Claude — fincanı "oku"
    const anthropic = new Anthropic({
      apiKey: Deno.env.get("ANTHROPIC_API_KEY")!,
    });

    /** Modeli bir kez çağırır ve çıktının teslim edilebilirliğini karara bağlar. */
    const readCup = async (): Promise<
      AttemptResult<FalOutput> | { kind: "invalid"; out: FalOutput }
    > => {
      const stream = anthropic.messages.stream({
        model: "claude-opus-4-8",
        max_tokens: premium ? 16000 : 8000,
        thinking: { type: "adaptive" },
        output_config: {
          effort: premium ? "medium" : "low",
          format: { type: "json_schema", schema: FAL_OUTPUT_SCHEMA },
        },
        system: [
          { type: "text", text: coreFalciPrompt(locale) },
          { type: "text", text: falciCraftPrompt(locale, "coffee") },
          { type: "text", text: personaSystem(locale, persona) },
          { type: "text", text: guardrailsPrompt(locale) },
          { type: "text", text: modeDirective(premium, locale) },
        ],
        messages: [
          {
            role: "user",
            content: [
              ...imageBlocks,
              {
                type: "text",
                text: `${
                  buildUserContext({
                    displayName: profile?.display_name,
                    birthDate: profile?.birth_date,
                    relationshipStatus: profile?.relationship_status,
                    focusTopics: profile?.focus_topics,
                  }, locale)
                }\n\n${readingUserInstruction(locale)}`,
              },
            ],
          },
        ],
      });
      const message = await stream.finalMessage();

      if (message.stop_reason === "refusal") return { kind: "refusal" };
      if (message.stop_reason === "max_tokens") {
        throw new Error("çıktı token limitine takıldı");
      }

      const textBlock = message.content.find((b) => b.type === "text");
      if (!textBlock || textBlock.type !== "text") {
        throw new Error("model metin döndürmedi");
      }
      const out = JSON.parse(textBlock.text) as FalOutput;

      // Fincan geçersizse bu bir başarısızlık değil, geçerli bir karardır.
      if (!out.gecerli_fincan) return { kind: "invalid", out };

      const problem = unusableFalReason(out);
      return problem
        ? { kind: "unusable", reason: problem }
        : { kind: "ok", out };
    };

    // Model, şemaya uyan ama alanları boş bir JSON döndürebiliyor
    // (stop_reason=end_turn ile boş tts_metni gözlendi). Kullanıcı bedeli
    // çoktan ödediği için bir kez daha deneriz; yine boşsa fal başarısız
    // sayılır ve catch bloğundaki fail() iadeyi yapar.
    let fal: FalOutput | null = null;
    let lastProblem = "bos_fal_ciktisi";
    for (let attempt = 1; attempt <= 2 && fal === null; attempt++) {
      const res = await readCup();
      if (res.kind === "refusal") {
        await fail("model_refusal", "rejected");
        return jsonResponse({ error: "rejected" }, 200);
      }
      if (res.kind === "invalid") {
        await fail(
          res.out.red_nedeni || "Fotoğrafta kahve fincanı bulunamadı.",
          "rejected",
        );
        return jsonResponse({ ok: true, rejected: true }, 200);
      }
      if (res.kind === "unusable") {
        lastProblem = res.reason;
        console.error(
          `kullanılamaz fal çıktısı (deneme ${attempt}/2): ${res.reason}`,
        );
        continue;
      }
      fal = res.out;
    }
    if (fal === null) throw new Error(lastProblem);

    // 5) TTS yalnızca PREMIUM falda; düz fal metinle teslim edilir.
    //    Premium'da TTS başarısız olsa bile fal metinle döner (kredi yanmaz).
    let audioPath: string | null = null;
    let sentences: unknown = null;
    let durationSec: number | null = null;
    if (premium) {
      try {
        const tts = await textToSpeech(fal.tts_metni, voiceId, locale);
        audioPath = `${userId}/${fortune_id}/reading.mp3`;
        const { error: upErr } = await db.storage
          .from("fal-audio")
          .upload(audioPath, tts.audioBytes, { contentType: "audio/mpeg" });
        if (upErr) throw upErr;
        sentences = tts.sentences;
        durationSec = tts.durationSec;
      } catch (ttsErr) {
        console.error("TTS hatası, fal metinle teslim ediliyor:", ttsErr);
        audioPath = null;
      }
    }

    // 6) Teslim
    await db.from("fortunes").update({
      status: "ready",
      fal_json: {
        semboller: fal.semboller,
        bolumler: fal.bolumler,
        tts_metni: fal.tts_metni,
      },
      audio_path: audioPath,
      audio_duration_sec: durationSec,
      char_timestamps: sentences,
      ready_at: new Date().toISOString(),
    }).eq("id", fortune_id);

    return jsonResponse({ ok: true });
  } catch (err) {
    console.error("read-fortune hata:", err);
    await fail(err instanceof Error ? err.message : "unknown", "failed");
    return jsonResponse({ error: "internal" }, 500);
  }
});
