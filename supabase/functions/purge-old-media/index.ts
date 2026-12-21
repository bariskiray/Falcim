import { adminClient } from "../_shared/clients.ts";
import { jsonResponse } from "../_shared/cors.ts";

/**
 * Eski fal medyasını (fincan fotoğrafları + ses kayıtları) siler.
 *
 * Neden: bu dosyalar yalnızca hesap silinince temizleniyordu. Kahve fincanı
 * fotoğrafı ve kullanıcının SES KAYDI süresiz saklanıyordu — hem depolama
 * maliyeti hem KVKK/GDPR açısından gereksiz risk.
 *
 * Falın METNİ silinmez: geçmiş ekranı çalışmaya devam eder, yalnız fotoğraf ve
 * ses gider. `audio_path` null olunca oynatıcı zaten metne düşer
 * (bkz. fal_player_view).
 *
 * Silme Storage API üzerinden yapılır — SQL'den `storage.objects` silmek S3
 * tarafında yetim dosya bırakır. `media_purged_at` bayrağı işi idempotent kılar.
 *
 * Kimlik: Authorization: Bearer $PURGE_TOKEN. verify_jwt=false ile deploy edilir.
 *
 * Zamanlama (harici cron / Supabase Scheduled Function, günlük):
 *   curl -X POST "$SUPABASE_URL/functions/v1/purge-old-media" \
 *        -H "Authorization: Bearer $PURGE_TOKEN"
 */

/// Varsayılan 30 gün — STORE.md §4'te App Store "App Privacy" ve Play "Data
/// Safety" formları için "fotoğraflar 30 gün içinde silinir" diye BEYAN
/// EDİLDİĞİ için. Bu değeri büyütürsen mağaza beyanını da güncelle; aksi halde
/// gizlilik formunda yanlış bilgi verilmiş olur.
const RETENTION_DAYS = Number(Deno.env.get("MEDIA_RETENTION_DAYS") ?? "30");

/** Tek çağrıda işlenecek fal sayısı — edge function süre sınırında kalmak için. */
const BATCH = 200;

Deno.serve(async (req) => {
  const expected = Deno.env.get("PURGE_TOKEN");
  const got = req.headers.get("Authorization");
  if (!expected || got !== `Bearer ${expected}`) {
    return jsonResponse({ error: "unauthorized" }, 401);
  }

  const db = adminClient();
  const cutoff = new Date(Date.now() - RETENTION_DAYS * 86_400_000)
    .toISOString();

  const { data: rows, error } = await db
    .from("fortunes")
    .select("id, user_id, photo_paths")
    .is("media_purged_at", null)
    .lt("created_at", cutoff)
    .order("created_at", { ascending: true })
    .limit(BATCH);
  if (error) {
    console.error("purge-old-media sorgu hatası:", error.message);
    return jsonResponse({ error: "query_failed" }, 500);
  }
  if (!rows || rows.length === 0) {
    return jsonResponse({ ok: true, purged: 0, remaining: false });
  }

  let purged = 0;
  let failed = 0;

  for (const row of rows) {
    try {
      // 1) Fincan fotoğrafları — yollar satırda kayıtlı.
      const photos = (row.photo_paths as string[] | null) ?? [];
      if (photos.length > 0) {
        const { error: photoErr } = await db.storage
          .from("fincan-photos")
          .remove(photos);
        if (photoErr) throw photoErr;
      }

      // 2) fal-audio/{uid}/{fortune_id}/ altındaki her şey: falın sesi, soru
      //    kayıtları (q_*.m4a) ve cevap sesleri (a_*.mp3).
      const prefix = `${row.user_id}/${row.id}`;
      const { data: files, error: listErr } = await db.storage
        .from("fal-audio")
        .list(prefix, { limit: 1000 });
      if (listErr) throw listErr;
      const audioPaths = (files ?? [])
        .filter((f) => f.id !== null)
        .map((f) => `${prefix}/${f.name}`);
      if (audioPaths.length > 0) {
        const { error: audioErr } = await db.storage
          .from("fal-audio")
          .remove(audioPaths);
        if (audioErr) throw audioErr;
      }

      // 3) Satırı işaretle ve ölü yolları temizle. Bayrak EN SON yazılır —
      //    silme yarıda kalırsa bir sonraki çalıştırma aynı satırı tekrar alır.
      const { error: updErr } = await db
        .from("fortunes")
        .update({
          media_purged_at: new Date().toISOString(),
          photo_paths: [],
          audio_path: null,
          char_timestamps: null,
        })
        .eq("id", row.id);
      if (updErr) throw updErr;

      await db
        .from("fortune_messages")
        .update({ audio_path: null })
        .eq("fortune_id", row.id);

      purged++;
    } catch (err) {
      failed++;
      console.error(`purge-old-media (${row.id}) hata:`, err);
    }
  }

  return jsonResponse({
    ok: true,
    purged,
    failed,
    retention_days: RETENTION_DAYS,
    // Parti doldu → çağıran tekrar tetiklemeli.
    remaining: rows.length === BATCH,
  });
});
