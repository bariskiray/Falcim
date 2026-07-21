import { adminClient } from "../_shared/clients.ts";
import { jsonResponse } from "../_shared/cors.ts";

// product_id → verilecek kredi (sunucu otoritesi; istemciye güvenilmez)
const CREDIT_MAP: Record<string, number> = {
  falcim_credits_3: 3,
  falcim_credits_10: 10,
  falcim_credits_25: 25,
};

/**
 * RevenueCat webhook alıcısı.
 * Console → Integrations → Webhooks: URL + Authorization header token.
 * verify_jwt=false (RevenueCat JWT göndermez); kimlik Authorization token'ı ile
 * doğrulanır.
 */
Deno.serve(async (req) => {
  // Paylaşımlı token kontrolü
  const expected = Deno.env.get("REVENUECAT_WEBHOOK_TOKEN");
  const got = req.headers.get("Authorization");
  if (!expected || got !== `Bearer ${expected}`) {
    return jsonResponse({ error: "unauthorized" }, 401);
  }

  let payload: {
    event?: {
      type?: string;
      id?: string;
      app_user_id?: string;
      product_id?: string;
    };
  };
  try {
    payload = await req.json();
  } catch {
    return jsonResponse({ error: "bad_json" }, 400);
  }

  const event = payload.event;
  if (!event?.type || !event.app_user_id) {
    return jsonResponse({ ok: true, skipped: "no_event" });
  }

  const db = adminClient();

  // Consumable satın alma → kredi ekle
  if (
    event.type === "NON_RENEWING_PURCHASE" ||
    event.type === "INITIAL_PURCHASE"
  ) {
    const credits = CREDIT_MAP[event.product_id ?? ""];
    if (!credits) {
      return jsonResponse({ ok: true, skipped: "unknown_product" });
    }
    // event.id → ledger ref (idempotent: aynı event iki kez gelirse tek yazılır)
    const { error } = await db.rpc("grant_credit", {
      p_user: event.app_user_id,
      p_amount: credits,
      p_reason: "purchase",
      p_ref: `rc:${event.id}`,
    });
    if (error) {
      // 500 dön ki RevenueCat yeniden denesin (kullanıcı ödedi, kredi verilmeli)
      console.error("grant_credit hatası:", error.message);
      return jsonResponse({ error: "grant_failed" }, 500);
    }
    return jsonResponse({ ok: true, granted: credits });
  }

  // İade/geri alma → kredi düş (bakiye yetmezse 0'a iner, negatife inmez)
  if (event.type === "CANCELLATION" || event.type === "REFUND") {
    const credits = CREDIT_MAP[event.product_id ?? ""];
    if (credits) {
      const { error } = await db.rpc("spend_credit", {
        p_user: event.app_user_id,
        p_amount: credits,
        p_reason: "refund",
        p_ref: `rc-refund:${event.id}`,
      });
      if (error) {
        console.error("spend_credit (refund) hatası:", error.message);
        return jsonResponse({ error: "revoke_failed" }, 500);
      }
    }
    return jsonResponse({ ok: true, revoked: credits ?? 0 });
  }

  return jsonResponse({ ok: true, skipped: event.type });
});
