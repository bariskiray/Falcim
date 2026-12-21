import { adminClient } from "../_shared/clients.ts";
import { jsonResponse } from "../_shared/cors.ts";

/**
 * AdMob Server-Side Verification (SSV) callback alıcısı.
 *
 * Reklam gerçekten izlenince AdMob bu URL'yi imzalı bir GET isteğiyle çağırır.
 * Google'ın açık anahtarıyla ECDSA imzasını DOĞRULARIZ — böylece kredi yalnızca
 * meşru bir reklam görüntülemesinde verilir. İstemciye asla güvenilmez.
 *
 * AdMob Console → Rewarded ad unit → Server-side verification → bu URL.
 * verify_jwt=false ile deploy edilir (Google JWT göndermez; kimlik imzayla
 * doğrulanır).
 *
 * Callback parametreleri: ad_network, ad_unit, custom_data (=user_id),
 * reward_amount, reward_item, timestamp, transaction_id, signature, key_id.
 */

const VERIFIER_KEYS_URL =
  "https://gstatic.com/admob/reward/verifier-keys.json";

const DAILY_AD_CAP = 2;

interface VerifierKey {
  keyId: number;
  base64: string; // DER (SPKI) açık anahtar
}

let keyCache: { at: number; keys: Map<number, VerifierKey> } | null = null;

async function getVerifierKeys(): Promise<Map<number, VerifierKey>> {
  // 24 saat önbellek
  if (keyCache && Date.now() - keyCache.at < 86_400_000) return keyCache.keys;
  const res = await fetch(VERIFIER_KEYS_URL);
  if (!res.ok) throw new Error(`verifier keys ${res.status}`);
  const data = await res.json() as { keys: VerifierKey[] };
  const map = new Map(data.keys.map((k) => [k.keyId, k]));
  keyCache = { at: Date.now(), keys: map };
  return map;
}

function b64ToBytes(b64: string): Uint8Array {
  const bin = atob(b64);
  return Uint8Array.from(bin, (c) => c.charCodeAt(0));
}

function b64urlToBytes(s: string): Uint8Array {
  return b64ToBytes(s.replace(/-/g, "+").replace(/_/g, "/"));
}

/** ECDSA imzasını ASN.1 DER'den Web Crypto'nun beklediği ham r||s'e çevirir. */
function derToP1363(der: Uint8Array): Uint8Array {
  // SEQUENCE(0x30) len, INTEGER(0x02) rlen r, INTEGER(0x02) slen s
  let i = 0;
  if (der[i++] !== 0x30) throw new Error("bad der seq");
  if (der[i] & 0x80) i += der[i] & 0x7f; // uzun form uzunluk baytları
  i++;
  const readInt = (): Uint8Array => {
    if (der[i++] !== 0x02) throw new Error("bad der int");
    let len = der[i++];
    let bytes = der.slice(i, i + len);
    i += len;
    // baştaki 0x00 dolgu baytlarını at
    while (bytes.length > 0 && bytes[0] === 0x00) bytes = bytes.slice(1);
    return bytes;
  };
  const r = readInt();
  const s = readInt();
  const out = new Uint8Array(64);
  out.set(r, 32 - r.length);
  out.set(s, 64 - s.length);
  return out;
}

async function verifySignature(
  content: string,
  signatureB64url: string,
  keyId: number,
): Promise<boolean> {
  const keys = await getVerifierKeys();
  const vk = keys.get(keyId);
  if (!vk) return false;

  const publicKey = await crypto.subtle.importKey(
    "spki",
    b64ToBytes(vk.base64) as BufferSource,
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["verify"],
  );

  const signature = derToP1363(b64urlToBytes(signatureB64url));
  return crypto.subtle.verify(
    { name: "ECDSA", hash: "SHA-256" },
    publicKey,
    signature as BufferSource,
    new TextEncoder().encode(content) as BufferSource,
  );
}

Deno.serve(async (req) => {
  const url = new URL(req.url);
  const query = url.search.startsWith("?") ? url.search.slice(1) : url.search;

  // İmzalanan içerik: sorgu dizesinin "&signature=" öncesindeki kısmı
  const sigMarker = "&signature=";
  const sigIdx = query.indexOf(sigMarker);
  if (sigIdx < 0) return jsonResponse({ error: "no_signature" }, 400);
  const content = query.slice(0, sigIdx);

  const params = url.searchParams;
  const signature = params.get("signature");
  const keyId = Number(params.get("key_id"));
  const userId = params.get("custom_data") ?? params.get("user_id");
  const txId = params.get("transaction_id");

  if (!signature || !keyId || !userId || !txId) {
    return jsonResponse({ error: "missing_params" }, 400);
  }

  try {
    const valid = await verifySignature(content, signature, keyId);
    if (!valid) return jsonResponse({ error: "invalid_signature" }, 403);
  } catch (e) {
    console.error("SSV doğrulama hatası:", e);
    return jsonResponse({ error: "verify_failed" }, 400);
  }

  const db = adminClient();

  // Ödül KREDİ DEĞİL, ekstra STANDART (yazılı) fal hakkıdır.
  // 1 kredi = 1 sesli fal ≈ $0.48 COGS; ödüllü reklam geliri ≈ $0.01 →
  // reklam başına kredi vermek izleme başına ~-$0.47 zarardı. Standart fal
  // ≈ $0.08: huniyi besleyen kabul edilebilir sübvansiyon.
  //
  // Günlük sınır + idempotency (transaction_id) artık TEK ATOMİK ÇAĞRIDA,
  // veritabanında. Buradaki eski JS hesabı günün başlangıcını
  //   new Date(new Date().toLocaleDateString("en-US", { timeZone: ... }))
  // ile buluyordu; `toLocaleDateString` "7/31/2026" üretir ve `new Date()`
  // bunu SUNUCU saat diliminde ayrıştırır. İstanbul 00:00–03:00 arasında eşik
  // geleceğe düşüyor, sorgu hiç satır döndürmüyor ve sınır her gece üç saat
  // boyunca tamamen devre dışı kalıyordu.
  const { data: outcome, error } = await db.rpc("grant_free_fal", {
    p_user: userId,
    p_ref: `admob:${txId}`,
    p_daily_cap: DAILY_AD_CAP,
  });
  if (error) {
    // 500 → AdMob SSV callback'i yeniden dener
    console.error("grant_free_fal (reward_ad) hatası:", error.message);
    return jsonResponse({ error: "grant_failed" }, 500);
  }

  // 'granted' | 'duplicate' | 'capped' — hepsi başarılı yanıt; AdMob'un
  // yeniden denemesine gerek yok.
  return jsonResponse({ ok: true, outcome });
});
