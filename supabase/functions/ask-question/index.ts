import Anthropic from "@anthropic-ai/sdk";
import { adminClient, getUserId } from "../_shared/clients.ts";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";
import {
  guardrailsPrompt,
  normalizeLocale,
  personaSystem,
  qaContext,
  qaPrompt,
} from "../_shared/falci_prompt.ts";
import { speechToText, textToSpeech } from "../_shared/elevenlabs.ts";

const FREE_QUESTIONS_PREMIUM = 3;
const FREE_QUESTIONS_PLAIN = 1;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const userId = await getUserId(req);
  if (!userId) return jsonResponse({ error: "unauthorized" }, 401);

  const { fortune_id, audio_path } = await req.json().catch(() => ({}));
  if (!fortune_id || !audio_path) {
    return jsonResponse({ error: "fortune_id ve audio_path gerekli" }, 400);
  }
  // Yol sahiplik kontrolü: kullanıcı yalnız kendi klasöründen soru gönderebilir
  if (!(audio_path as string).startsWith(`${userId}/`)) {
    return jsonResponse({ error: "forbidden" }, 403);
  }

  const db = adminClient();

  const { data: fortune } = await db
    .from("fortunes")
    .select()
    .eq("id", fortune_id)
    .eq("user_id", userId)
    .eq("status", "ready")
    .single();
  if (!fortune) return jsonResponse({ error: "fal bulunamadı" }, 404);

  const premium = fortune.is_premium === true;
  const locale = normalizeLocale(fortune.locale);
  const kind = (fortune.kind ?? "coffee") as "coffee" | "tarot";
  const freeLimit = premium ? FREE_QUESTIONS_PREMIUM : FREE_QUESTIONS_PLAIN;
  const questionNo = (fortune.questions_used as number) + 1;
  const needsCredit = fortune.questions_used >= freeLimit;
  let paid = false;

  try {
    // 1) Ücret: premium'da 3 soru dahil + kredi ile uzatma; düz falda 1 soru,
    //    ekstra soru yok (kredi ile uzatma yalnız premium'a özel).
    if (needsCredit) {
      if (!premium) {
        return jsonResponse({ error: "premium_required" }, 403);
      }
      const { data: spendOk } = await db.rpc("spend_credit", {
        p_user: userId,
        p_amount: 1,
        p_reason: "question",
        p_ref: `${fortune_id}:q${questionNo}`,
      });
      if (spendOk !== true) return jsonResponse({ error: "no_credit" }, 402);
      paid = true;
    }

    // 2) Soru sesini indir → STT
    const { data: audioBlob, error: dlErr } = await db.storage
      .from("fal-audio")
      .download(audio_path);
    if (dlErr || !audioBlob) throw new Error("soru sesi indirilemedi");
    const questionText = await speechToText(
      new Uint8Array(await audioBlob.arrayBuffer()),
      audioBlob.type || "audio/mp4",
      locale,
    );
    if (!questionText) throw new Error("soru çözümlenemedi");

    // 3) Bağlam: falcı, geçmiş sorular
    const [{ data: falci }, { data: history }] = await Promise.all([
      db.from("falcilar").select().eq("id", fortune.falci_id).single(),
      db.from("fortune_messages")
        .select("role, text")
        .eq("fortune_id", fortune_id)
        .order("created_at", { ascending: true }),
    ]);
    if (!falci) throw new Error("falcı kaydı yok");

    // Dile göre persona ve ses (İngilizce yoksa Türkçe varsayılana düşülür).
    const persona = locale === "en"
      ? (falci.persona_prompt_en ?? falci.persona_prompt)
      : falci.persona_prompt;
    const voiceId = locale === "en"
      ? (falci.voice_id_en ?? falci.voice_id)
      : falci.voice_id;

    const falJson = fortune.fal_json as {
      tts_metni: string;
      semboller: { sembol: string; konum: string; anlam: string }[];
    };

    const messages: Anthropic.MessageParam[] = [
      ...(history ?? []).map((m) => ({
        role: (m.role === "falci" ? "assistant" : "user") as
          | "assistant"
          | "user",
        content: m.text as string,
      })),
      { role: "user", content: questionText },
    ];

    // 4) Claude — cevap üret
    const anthropic = new Anthropic({
      apiKey: Deno.env.get("ANTHROPIC_API_KEY")!,
    });
    const response = await anthropic.messages.create({
      model: "claude-opus-4-8",
      max_tokens: 2048,
      thinking: { type: "adaptive" },
      output_config: { effort: "low" },
      system: [
        { type: "text", text: personaSystem(locale, persona) },
        { type: "text", text: guardrailsPrompt(locale) },
        { type: "text", text: qaContext(locale, falJson.tts_metni, falJson.semboller, kind) },
        { type: "text", text: qaPrompt(locale, kind) },
      ],
      messages,
    });

    if (response.stop_reason === "refusal") {
      throw new Error("model_refusal");
    }
    const textBlock = response.content.find((b) => b.type === "text");
    if (!textBlock || textBlock.type !== "text") {
      throw new Error("model metin döndürmedi");
    }
    const answerText = textBlock.text.trim();

    // 5) TTS yalnızca PREMIUM falda; düz falda cevap metinle döner.
    let answerAudioPath: string | null = null;
    if (premium) {
      try {
        const tts = await textToSpeech(answerText, voiceId, locale);
        answerAudioPath = `${userId}/${fortune_id}/a_${Date.now()}.mp3`;
        const { error: upErr } = await db.storage
          .from("fal-audio")
          .upload(answerAudioPath, tts.audioBytes, {
            contentType: "audio/mpeg",
          });
        if (upErr) {
          console.error("cevap sesi yüklenemedi:", upErr);
          answerAudioPath = null;
        }
      } catch (ttsErr) {
        console.error("TTS hatası, cevap metinle dönüyor:", ttsErr);
      }
    }

    // 6) Kaydet
    await db.from("fortune_messages").insert([
      {
        fortune_id,
        user_id: userId,
        role: "user",
        text: questionText,
        audio_path,
      },
      {
        fortune_id,
        user_id: userId,
        role: "falci",
        text: answerText,
        audio_path: answerAudioPath,
      },
    ]);
    await db.from("fortunes").update({ questions_used: questionNo }).eq(
      "id",
      fortune_id,
    );

    // Path döndürülür; istemci kendi oturumuyla imzalar (fal sesiyle tutarlı;
    // sunucu-imzalı URL lokalde iç kong:8000 hostname'i üretir).
    return jsonResponse({
      ok: true,
      question_text: questionText,
      answer_text: answerText,
      answer_audio_path: answerAudioPath,
      questions_used: questionNo,
      free_questions: freeLimit,
    });
  } catch (err) {
    console.error("ask-question hata:", err);
    if (paid) {
      await db.rpc("grant_credit", {
        p_user: userId,
        p_amount: 1,
        p_reason: "refund",
        p_ref: `${fortune_id}:q${questionNo}`,
      });
    }
    return jsonResponse({ error: "internal" }, 500);
  }
});
