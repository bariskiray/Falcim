import { adminClient, getUserId } from "../_shared/clients.ts";
import { corsHeaders, jsonResponse } from "../_shared/cors.ts";

/** Hesabı ve tüm verileri kalıcı siler (mağaza zorunluluğu). */
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const userId = await getUserId(req);
  if (!userId) return jsonResponse({ error: "unauthorized" }, 401);

  const db = adminClient();

  try {
    // Depolama dosyalarını sil (DB satırları cascade ile gider)
    for (const bucket of ["fincan-photos", "fal-audio"]) {
      const paths: string[] = [];
      // Kullanıcının klasör ağacını dolaş (fortune alt klasörleri dahil)
      const { data: entries } = await db.storage.from(bucket).list(userId, {
        limit: 1000,
      });
      for (const entry of entries ?? []) {
        if (entry.id === null) {
          // klasör → içeriğini listele
          const { data: subEntries } = await db.storage.from(bucket).list(
            `${userId}/${entry.name}`,
            { limit: 1000 },
          );
          for (const sub of subEntries ?? []) {
            paths.push(`${userId}/${entry.name}/${sub.name}`);
          }
        } else {
          paths.push(`${userId}/${entry.name}`);
        }
      }
      if (paths.length > 0) {
        await db.storage.from(bucket).remove(paths);
      }
    }

    const { error } = await db.auth.admin.deleteUser(userId);
    if (error) throw error;

    return jsonResponse({ ok: true });
  } catch (err) {
    console.error("delete-account hata:", err);
    return jsonResponse({ error: "internal" }, 500);
  }
});
