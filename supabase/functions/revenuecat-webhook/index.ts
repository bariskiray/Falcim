import { adminClient } from "../_shared/clients.ts";
import { jsonResponse } from "../_shared/cors.ts";

// Tek seferlik (consumable) kredi paketleri: product_id → kredi.
// Sunucu otoritesi; istemciye güvenilmez.
const CREDIT_MAP: Record<string, number> = {
  falcim_credits_1: 1,
  falcim_credits_3: 3,
  falcim_credits_10: 10,
  falcim_credits_25: 25,
};

// Abonelik ürünleri: product_id → her ÖDENMİŞ dönem (period_type NORMAL)
// verilecek kredi. RevenueCat'te "premium" entitlement'i bu ürünlere bağlıdır;
// reklamsızlık ve Premium rozeti istemcide entitlement'ten okunur, krediler
// burada yazılır. İstemcideki subscriptionPlans ile SENKRON tutulmalı.
const SUBSCRIPTION_CREDITS: Record<string, number> = {
  falcim_premium_weekly: 3,
  falcim_premium_monthly: 12,
};

// Ücretsiz deneme / indirimli giriş dönemi / promosyon hediyesi: tam dönem
// kredisi VERİLMEZ. 1 kredi = 1 sesli fal ≈ $0.48 COGS; haftalık planın tam
// grant'i (3 kredi ≈ $1.44) deneme gelirini (0) aşar ve deneme suistimalini
// kârlı hale getirir. Tek kredi "ürünü tattırır", dönüşümü besler, riski
// deneme başına ~$0.48 ile sınırlar. Tam grant ilk ÖDENMİŞ yenilemede gelir.
const TRIAL_CREDITS = 1;

/** Yalnız gerçekten ödenmiş dönem tam grant alır. Alan yoksa (eski RC
 *  sürümleri) NORMAL varsayılır — geriye dönük uyumluluk. */
function isPaidPeriod(periodType: string | undefined): boolean {
  return (periodType ?? "NORMAL") === "NORMAL";
}

/**
 * RevenueCat webhook alıcısı.
 * Console → Integrations → Webhooks: URL + Authorization header token.
 * verify_jwt=false (RevenueCat JWT göndermez); kimlik Authorization token'ı ile
 * doğrulanır.
 *
 * Olay eşlemesi:
 *  - NON_RENEWING_PURCHASE      → consumable kredi paketi (reason 'purchase')
 *  - INITIAL_PURCHASE / RENEWAL → abonelik dönemlik kredisi (reason 'subscription');
 *                                  bilinmeyen ürün consumable'a düşer (geriye dönük)
 *  - CANCELLATION / REFUND      → yalnız consumable paket iadesi geri alınır;
 *                                  abonelik kredileri geri ALINMAZ (kullanılmış sayılır,
 *                                  erişim RevenueCat entitlement'inin bitişine dek sürer)
 *  - TRANSFER                   → satın almalar başka bir app_user_id'ye geçti
 *                                  (aynı mağaza hesabı, yeni kurulum) → harcanmamış
 *                                  bakiye yeni kullanıcıya taşınır
 *
 * Idempotency: her grant `rc:${event.id}` ref'iyle yazılır; grant_credit
 * (reason, ref) üzerinde tekil → aynı olay iki kez gelirse tek işlenir.
 */
Deno.serve(async (req) => {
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
      /** "TRIAL" | "INTRO" | "NORMAL" | "PROMOTIONAL" */
      period_type?: string;
      /** Yalnız TRANSFER olayında dolu — app_user_id bu olayda GELMEZ. */
      transferred_from?: string[];
      transferred_to?: string[];
    };
  };
  try {
    payload = await req.json();
  } catch {
    return jsonResponse({ error: "bad_json" }, 400);
  }

  const event = payload.event;
  if (!event?.type) {
    return jsonResponse({ ok: true, skipped: "no_event" });
  }
  // TRANSFER dışındaki tüm olaylar bir kullanıcıya yazılır; TRANSFER kendi
  // kimliklerini transferred_from/to içinde taşır.
  if (event.type !== "TRANSFER" && !event.app_user_id) {
    return jsonResponse({ ok: true, skipped: "no_user" });
  }

  const db = adminClient();
  const productId = event.product_id ?? "";
  const userId = event.app_user_id ?? "";
  const eventId = event.id ?? "";

  // Kredi ekle; hata olursa 500 dön ki RevenueCat yeniden denesin
  // (kullanıcı ödedi, kredi mutlaka verilmeli).
  const grant = async (amount: number, reason: "purchase" | "subscription") => {
    const { error } = await db.rpc("grant_credit", {
      p_user: userId,
      p_amount: amount,
      p_reason: reason,
      p_ref: `rc:${eventId}`,
    });
    if (error) {
      console.error(`grant_credit (${reason}) hatası:`, error.message);
      return jsonResponse({ error: "grant_failed" }, 500);
    }
    return jsonResponse({ ok: true, granted: amount, reason });
  };

  switch (event.type) {
    // Consumable kredi paketi
    case "NON_RENEWING_PURCHASE": {
      const credits = CREDIT_MAP[productId];
      if (!credits) return jsonResponse({ ok: true, skipped: "unknown_product" });
      return grant(credits, "purchase");
    }

    // Abonelik: ilk alım ve her yenileme → dönemlik kredi.
    // Deneme/indirimli/promosyon döneminde yalnız TRIAL_CREDITS verilir.
    case "INITIAL_PURCHASE":
    case "RENEWAL": {
      const subCredits = SUBSCRIPTION_CREDITS[productId];
      if (subCredits) {
        const amount = isPaidPeriod(event.period_type)
          ? subCredits
          : Math.min(TRIAL_CREDITS, subCredits);
        return grant(amount, "subscription");
      }
      // Geriye dönük: bazı yapılandırmalarda consumable INITIAL_PURCHASE ile gelebilir
      const packCredits = CREDIT_MAP[productId];
      if (packCredits) return grant(packCredits, "purchase");
      return jsonResponse({ ok: true, skipped: "unknown_product" });
    }

    // İade/geri alma → yalnız consumable paket geri alınır; abonelik kredileri kalır
    case "CANCELLATION":
    case "REFUND": {
      const credits = CREDIT_MAP[productId];
      if (!credits) return jsonResponse({ ok: true, skipped: "not_consumable" });
      const { data: revoked, error } = await db.rpc("spend_credit", {
        p_user: userId,
        p_amount: credits,
        p_reason: "refund",
        p_ref: `rc-refund:${eventId}`,
      });
      if (error) {
        console.error("spend_credit (refund) hatası:", error.message);
        return jsonResponse({ error: "revoke_failed" }, 500);
      }
      // `spend_credit` bakiye yetmiyorsa hata DEĞİL false döner. Eskiden yalnız
      // `error` kontrol edildiği için "satın al → harca → iade iste" örüntüsü
      // tamamen görünmezdi. Geri alma yapılamaz (bakiye eksiye düşemez) ama iz
      // bırakılır; yeniden denemek anlamsız olduğu için 200 döneriz.
      if (revoked !== true) {
        console.warn(
          `clawback yapılamadı — bakiye yetersiz: user=${userId} amount=${credits}`,
        );
        const { error: auditErr } = await db.from("credit_ledger").insert({
          user_id: userId,
          delta: 0,
          reason: "clawback_failed",
          ref: `rc-refund:${eventId}`,
        });
        if (auditErr) {
          // Aynı olay ikinci kez geldiyse (reason, ref) tekil indeksi çakışır.
          console.warn("clawback_failed izi yazılamadı:", auditErr.message);
        }
        return jsonResponse({
          ok: true,
          revoked: 0,
          note: "insufficient_balance",
        });
      }
      return jsonResponse({ ok: true, revoked: credits });
    }

    // Aynı mağaza hesabı yeni bir app_user_id'ye bağlandı (tipik olarak:
    // uygulama silinip yeniden kuruldu → yeni anonim uid). Satın almalar
    // RevenueCat'te taşındı; harcanmamış bakiyeyi biz taşırız, yoksa kullanıcı
    // ödediği kredilere ulaşamaz.
    case "TRANSFER": {
      const to = event.transferred_to?.[0];
      const from = event.transferred_from ?? [];
      if (!to || from.length === 0) {
        return jsonResponse({ ok: true, skipped: "incomplete_transfer" });
      }

      let moved = 0;
      for (const source of from) {
        if (source === to) continue;
        // ref'e kaynak da girer: birden çok takma ad varsa her bacak ayrı
        // idempotency anahtarı alır.
        const { data, error } = await db.rpc("transfer_credits", {
          p_from: source,
          p_to: to,
          p_ref: `rc-transfer:${eventId}:${source}`,
        });
        if (error) {
          console.error("transfer_credits hatası:", error.message);
          return jsonResponse({ error: "transfer_failed" }, 500);
        }
        moved += (data as number) ?? 0;
      }
      return jsonResponse({ ok: true, transferred: moved });
    }

    default:
      return jsonResponse({ ok: true, skipped: event.type });
  }
});
