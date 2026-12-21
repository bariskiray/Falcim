import { SupabaseClient } from "@supabase/supabase-js";
import { adminClient, getUserId } from "../_shared/clients.ts";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";

/** Storage list/remove çağrı başına sayfa boyutu. */
const PAGE = 100;

/**
 * Bucket'ta verilen ön ek altındaki TÜM dosya yollarını toplar — alt klasörler
 * ve sayfalama dahil.
 *
 * Eski hâli tek `list(..., { limit: 1000 })` çağrısı ve yalnız iki seviyeydi:
 * 1000'den fazla dosyası ya da daha derin bir ağacı olan kullanıcıda sessizce
 * yetim dosya bırakıyordu.
 */
async function listAll(
  db: SupabaseClient,
  bucket: string,
  prefix: string,
): Promise<string[]> {
  const paths: string[] = [];
  const queue: string[] = [prefix];

  while (queue.length > 0) {
    const dir = queue.pop()!;
    let offset = 0;
    while (true) {
      const { data, error } = await db.storage
        .from(bucket)
        .list(dir, { limit: PAGE, offset });
      if (error) throw error;
      const entries = data ?? [];
      for (const entry of entries) {
        // Supabase klasör girdilerini `id: null` ile döner.
        if (entry.id === null) queue.push(`${dir}/${entry.name}`);
        else paths.push(`${dir}/${entry.name}`);
      }
      if (entries.length < PAGE) break;
      offset += PAGE;
    }
  }
  return paths;
}

async function removeAll(
  db: SupabaseClient,
  bucket: string,
  paths: string[],
): Promise<void> {
  for (let i = 0; i < paths.length; i += PAGE) {
    const { error } = await db.storage
      .from(bucket)
      .remove(paths.slice(i, i + PAGE));
    if (error) throw error;
  }
}

/** Hesabı ve tüm verileri kalıcı siler (mağaza zorunluluğu). */
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const userId = await getUserId(req);
  if (!userId) return jsonResponse({ error: "unauthorized" }, 401);

  const db = adminClient();

  try {
    // Depolama dosyalarını sil (DB satırları cascade ile gider).
    //
    // Depolama temizliği EN İYİ ÇABA'dır: burada patlarsak hesabı silmeyi
    // engellemek Apple Yönerge 5.1.1(v) açısından daha kötü bir sonuç olurdu.
    // Hata yutulmaz, gürültüyle loglanır ve yanıtta bildirilir.
    const storageFailures: string[] = [];
    for (const bucket of ["fincan-photos", "fal-audio"]) {
      try {
        const paths = await listAll(db, bucket, userId);
        if (paths.length > 0) await removeAll(db, bucket, paths);
      } catch (err) {
        storageFailures.push(bucket);
        console.error(`delete-account: ${bucket} temizlenemedi`, err);
      }
    }

    const { error } = await db.auth.admin.deleteUser(userId);
    if (error) throw error;

    return jsonResponse({ ok: true, storage_failures: storageFailures });
  } catch (err) {
    console.error("delete-account hata:", err);
    return jsonResponse({ error: "internal" }, 500);
  }
});
