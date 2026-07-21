/**
 * AdMob SSV imza doğrulama mantığının bağımsız testi (Docker gerekmez).
 *   deno run --allow-none scripts/test_ssv_verify.ts
 *
 * P-256 anahtar çifti üretir, örnek bir SSV içeriğini DER imzayla imzalar,
 * sonra admob-ssv fonksiyonundaki derToP1363 + verify mantığının:
 *   - geçerli imzayı KABUL,
 *   - kurcalanmış içeriği/imzayı RED
 * ettiğini doğrular.
 */

// admob-ssv/index.ts içindeki mantığın birebir kopyası (import edilemiyor;
// o dosya Deno.serve çağırıyor). Değişirse burada da güncellenmeli.
function derToP1363(der: Uint8Array): Uint8Array {
  let i = 0;
  if (der[i++] !== 0x30) throw new Error("bad der seq");
  if (der[i] & 0x80) i += der[i] & 0x7f;
  i++;
  const readInt = (): Uint8Array => {
    if (der[i++] !== 0x02) throw new Error("bad der int");
    const len = der[i++];
    let bytes = der.slice(i, i + len);
    i += len;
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

const enc = new TextEncoder();

// 1) Anahtar çifti üret (Google'ın verifier anahtarları da ECDSA P-256)
const keyPair = await crypto.subtle.generateKey(
  { name: "ECDSA", namedCurve: "P-256" },
  true,
  ["sign", "verify"],
);

// 2) Örnek SSV içeriği (imzalanan kısım: signature öncesi sorgu dizesi)
const content =
  "ad_network=5450213213286189855&ad_unit=1234&custom_data=user-abc&reward_amount=1&reward_item=credit&timestamp=1700000000000&transaction_id=tx123";

// 3) DER imza üret (Web Crypto ham r||s döner; Google DER gönderdiği için
//    testte ham imzadan DER kurup sonra tekrar P1363'e çevirmeyi doğruluyoruz)
const rawSig = new Uint8Array(
  await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    keyPair.privateKey,
    enc.encode(content),
  ),
);

function p1363ToDer(raw: Uint8Array): Uint8Array {
  const r = raw.slice(0, 32);
  const s = raw.slice(32, 64);
  const trim = (b: Uint8Array) => {
    let x = b;
    while (x.length > 1 && x[0] === 0x00) x = x.slice(1);
    if (x[0] & 0x80) x = Uint8Array.from([0x00, ...x]); // pozitif işaret dolgusu
    return x;
  };
  const rb = trim(r), sb = trim(s);
  const body = Uint8Array.from([0x02, rb.length, ...rb, 0x02, sb.length, ...sb]);
  return Uint8Array.from([0x30, body.length, ...body]);
}

const derSig = p1363ToDer(rawSig);

// 4) admob-ssv'nin yaptığı gibi: DER → P1363 → verify
async function verify(c: string, der: Uint8Array): Promise<boolean> {
  const sig = derToP1363(der);
  return crypto.subtle.verify(
    { name: "ECDSA", hash: "SHA-256" },
    keyPair.publicKey,
    sig,
    enc.encode(c),
  );
}

let pass = 0, fail = 0;
const check = (name: string, ok: boolean) => {
  console.log(`${ok ? "✓" : "✗"} ${name}`);
  ok ? pass++ : fail++;
};

// Geçerli imza kabul edilmeli
check("geçerli imza KABUL", await verify(content, derSig));

// Kurcalanmış içerik reddedilmeli (custom_data değiştirilmiş)
const tampered = content.replace("user-abc", "user-hacker");
check("kurcalanmış içerik RED", !(await verify(tampered, derSig)));

// Kurcalanmış imza reddedilmeli
const badDer = derSig.slice();
badDer[badDer.length - 1] ^= 0xff;
let badRejected = false;
try {
  badRejected = !(await verify(content, badDer));
} catch {
  badRejected = true; // bozuk DER parse hatası da red sayılır
}
check("kurcalanmış imza RED", badRejected);

// derToP1363 çıktısı tam 64 bayt olmalı
check("P1363 çıktısı 64 bayt", derToP1363(derSig).length === 64);

console.log(`\n${pass} geçti, ${fail} başarısız`);
if (fail > 0) Deno.exit(1);
