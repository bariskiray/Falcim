/** ElevenLabs TTS (karakter zaman damgalı) ve Scribe STT sarmalayıcıları. */

const ELEVEN_BASE = "https://api.elevenlabs.io/v1";

export interface SentenceTiming {
  start: number;
  end: number;
  text: string;
}

export interface TtsResult {
  audioBytes: Uint8Array;
  sentences: SentenceTiming[];
  durationSec: number;
}

/**
 * Metni sese çevirir; altyazı senkronu için cümle bazlı zamanlamaları
 * karakter hizalamasından türetir.
 */
export async function textToSpeech(
  text: string,
  voiceId: string,
  languageCode = "tr",
): Promise<TtsResult> {
  const res = await fetch(
    `${ELEVEN_BASE}/text-to-speech/${voiceId}/with-timestamps?output_format=mp3_44100_128`,
    {
      method: "POST",
      headers: {
        "xi-api-key": Deno.env.get("ELEVENLABS_API_KEY")!,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        text,
        model_id: "eleven_flash_v2_5",
        language_code: languageCode,
        voice_settings: { stability: 0.5, similarity_boost: 0.75 },
      }),
    },
  );
  if (!res.ok) {
    throw new Error(`ElevenLabs TTS ${res.status}: ${await res.text()}`);
  }

  const data = await res.json();
  const audioBytes = Uint8Array.from(
    atob(data.audio_base64),
    (c) => c.charCodeAt(0),
  );

  const alignment = data.alignment as {
    characters: string[];
    character_start_times_seconds: number[];
    character_end_times_seconds: number[];
  } | null;

  const durationSec = alignment
    ? Math.ceil(
      alignment.character_end_times_seconds[
        alignment.character_end_times_seconds.length - 1
      ] ?? 0,
    )
    : 0;

  return {
    audioBytes,
    sentences: alignment ? sentenceTimings(text, alignment) : [],
    durationSec,
  };
}

/** Cümle sınırlarını bulup her cümlenin ses içindeki başlangıç/bitişini hesaplar. */
function sentenceTimings(
  text: string,
  alignment: {
    characters: string[];
    character_start_times_seconds: number[];
    character_end_times_seconds: number[];
  },
): SentenceTiming[] {
  const sentences: SentenceTiming[] = [];
  // Cümle sonu: . ! ? … ardından boşluk ya da metin sonu
  const regex = /[^.!?…]+[.!?…]+(\s+|$)|[^.!?…]+$/g;
  let cursor = 0;
  for (const match of text.matchAll(regex)) {
    const raw = match[0];
    const startIdx = cursor;
    const endIdx = Math.min(
      cursor + raw.length - 1,
      alignment.characters.length - 1,
    );
    const trimmed = raw.trim();
    if (trimmed.length > 0 && startIdx < alignment.characters.length) {
      sentences.push({
        start: alignment.character_start_times_seconds[startIdx] ?? 0,
        end: alignment.character_end_times_seconds[endIdx] ?? 0,
        text: trimmed,
      });
    }
    cursor += raw.length;
  }
  return sentences;
}

/** Scribe ile ses → metin (dil koduna göre). */
export async function speechToText(
  audioBytes: Uint8Array,
  mimeType: string,
  languageCode = "tr",
): Promise<string> {
  const form = new FormData();
  form.append("model_id", "scribe_v1");
  form.append("language_code", languageCode);
  form.append(
    "file",
    new Blob([audioBytes as BlobPart], { type: mimeType }),
    "question.m4a",
  );

  const res = await fetch(`${ELEVEN_BASE}/speech-to-text`, {
    method: "POST",
    headers: { "xi-api-key": Deno.env.get("ELEVENLABS_API_KEY")! },
    body: form,
  });
  if (!res.ok) {
    throw new Error(`ElevenLabs STT ${res.status}: ${await res.text()}`);
  }
  const data = await res.json();
  return (data.text as string | undefined)?.trim() ?? "";
}
