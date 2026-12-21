import Anthropic from "@anthropic-ai/sdk";
import { adminClient, getUserId } from "../_shared/clients.ts";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";
import {
  buildTarotContext,
  buildUserContext,
  coreTarotPrompt,
  type DrawnCardContext,
  falciCraftPrompt,
  guardrailsPrompt,
  normalizeLocale,
  personaSystem,
  TAROT_OUTPUT_SCHEMA,
  tarotModeDirective,
  tarotReadingInstruction,
} from "../_shared/falci_prompt.ts";
import {
  cardDisplayName,
  positionLabels,
  spreadName,
  TAROT_CARD_NAMES,
} from "../_shared/tarot_cards.ts";
import { textToSpeech } from "../_shared/elevenlabs.ts";
import {
  type AttemptResult,
  unusableTarotReason,
} from "../_shared/output_guard.ts";

interface DrawnCard {
  id: string;
  reversed: boolean;
  pos: number;
}

interface TarotOutput {
  kartlar: { ad: string; konum: string; yon: string; yorum: string }[];
  sentez: string;
  tavsiye: string;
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
    .eq("kind", "tarot")
    .select()
    .single();
  if (fErr || !fortune) {
    return jsonResponse({ error: "fal bulunamadı ya da zaten işleniyor" }, 409);
  }

  const premium = fortune.is_premium === true;
  const locale = normalizeLocale(fortune.locale);
  const spread = (fortune.spread as string) ?? "three_card";
  const drawn = ((fortune.cards ?? []) as DrawnCard[])
    .slice()
    .sort((a, b) => (a.pos ?? 0) - (b.pos ?? 0));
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
    if (drawn.length === 0) {
      await fail("no_cards", "failed");
      return jsonResponse({ error: "kart yok" }, 400);
    }

    // 1) Ödeme fal türüne göre:
    //    Premium → 1 kredi (sesli, uzun). Standart → günlük ücretsiz hak (yazılı).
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

    // 3) Çekilen kartları prompt bağlamına dök
    const positions = positionLabels(spread, locale);
    const cardCtx: DrawnCardContext[] = drawn.map((c) => ({
      name: TAROT_CARD_NAMES[c.id] ?? c.id,
      displayName: cardDisplayName(c.id, locale),
      position: positions[c.pos] ?? `#${c.pos + 1}`,
      reversed: c.reversed === true,
    }));
    const intention = (fortune.intention as string | null) ?? null;

    // 4) Claude — kartları oku (vision yok, düz metin bağlam)
    const anthropic = new Anthropic({
      apiKey: Deno.env.get("ANTHROPIC_API_KEY")!,
    });

    /** Modeli bir kez çağırır ve çıktının teslim edilebilirliğini karara bağlar. */
    const readCards = async (): Promise<AttemptResult<TarotOutput>> => {
      const stream = anthropic.messages.stream({
        model: "claude-opus-4-8",
        max_tokens: premium ? 8000 : 4000,
        thinking: { type: "adaptive" },
        output_config: {
          effort: premium ? "medium" : "low",
          format: { type: "json_schema", schema: TAROT_OUTPUT_SCHEMA },
        },
        system: [
          { type: "text", text: coreTarotPrompt(locale) },
          { type: "text", text: falciCraftPrompt(locale, "tarot") },
          { type: "text", text: personaSystem(locale, persona, "tarot") },
          { type: "text", text: guardrailsPrompt(locale) },
          { type: "text", text: tarotModeDirective(premium, locale) },
        ],
        messages: [
          {
            role: "user",
            content: [
              {
                type: "text",
                text: `${
                  buildUserContext({
                    displayName: profile?.display_name,
                    birthDate: profile?.birth_date,
                    relationshipStatus: profile?.relationship_status,
                    focusTopics: profile?.focus_topics,
                  }, locale)
                }\n\n${
                  buildTarotContext(
                    spreadName(spread, locale),
                    cardCtx,
                    intention,
                    locale,
                  )
                }\n\n${tarotReadingInstruction(locale)}`,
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
      const out = JSON.parse(textBlock.text) as TarotOutput;

      const problem = unusableTarotReason(out, drawn.length);
      return problem
        ? { kind: "unusable", reason: problem }
        : { kind: "ok", out };
    };

    // Model, şemaya uyan ama alanları boş bir JSON döndürebiliyor
    // (stop_reason=end_turn ile boş tts_metni gözlendi). Kullanıcı bedeli
    // çoktan ödediği için bir kez daha deneriz; yine boşsa fal başarısız
    // sayılır ve catch bloğundaki fail() iadeyi yapar.
    let tarot: TarotOutput | null = null;
    let lastProblem = "bos_fal_ciktisi";
    for (let attempt = 1; attempt <= 2 && tarot === null; attempt++) {
      const res = await readCards();
      if (res.kind === "refusal") {
        await fail("model_refusal", "rejected");
        return jsonResponse({ error: "rejected" }, 200);
      }
      if (res.kind === "unusable") {
        lastProblem = res.reason;
        console.error(
          `kullanılamaz tarot çıktısı (deneme ${attempt}/2): ${res.reason}`,
        );
        continue;
      }
      tarot = res.out;
    }
    if (tarot === null) throw new Error(lastProblem);

    // 5) Çıktıyı ortak fal_json şekline mapla (reading + ask-question tekrar
    //    kullansın). semboller = kart yorumları; sembol adı ve konumu bizim
    //    yerelleştirilmiş desteden gelir (modelin İngilizce adına güvenmeyiz).
    const revSuffix = locale === "en" ? " (reversed)" : " (ters)";
    const semboller = drawn.map((c, i) => ({
      sembol: cardDisplayName(c.id, locale) + (c.reversed ? revSuffix : ""),
      konum: positions[c.pos] ?? `#${c.pos + 1}`,
      anlam: tarot.kartlar[i]?.yorum ?? "",
    }));

    // 6) TTS yalnızca PREMIUM falda; standart fal metinle teslim edilir.
    let audioPath: string | null = null;
    let sentences: unknown = null;
    let durationSec: number | null = null;
    if (premium) {
      try {
        const tts = await textToSpeech(tarot.tts_metni, voiceId, locale);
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

    // 7) Teslim
    await db.from("fortunes").update({
      status: "ready",
      fal_json: {
        semboller,
        sentez: tarot.sentez,
        tavsiye: tarot.tavsiye,
        tts_metni: tarot.tts_metni,
      },
      audio_path: audioPath,
      audio_duration_sec: durationSec,
      char_timestamps: sentences,
      ready_at: new Date().toISOString(),
    }).eq("id", fortune_id);

    return jsonResponse({ ok: true });
  } catch (err) {
    console.error("read-tarot hata:", err);
    await fail(err instanceof Error ? err.message : "unknown", "failed");
    return jsonResponse({ error: "internal" }, 500);
  }
});
