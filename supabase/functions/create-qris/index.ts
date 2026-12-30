// ============================================================================
// ARTHANIA'S STORE — SUPABASE EDGE FUNCTION: create-qris
// ============================================================================
// Menerima POST JSON:
//   { "order_code": "ART-...", "amount": 25000, "customer_email": "a@b.com" }
//
// Secrets (set di Supabase Dashboard / CLI — JANGAN taruh di kode Flutter!):
//   - PAYMENT_GATEWAY_URL        : Endpoint create QRIS dinamis payment gateway
//   - PAYMENT_GATEWAY_SERVER_KEY : Server key / secret key payment gateway
//   - ALLOWED_ORIGINS (opsional) : Daftar origin dipisah koma
//                                  (default mengizinkan arthania.com & localhost)
//
// Mengembalikan JSON:
//   {
//     "mode": "dynamic" | "static_fallback",
//     "qr_string"?: "000201...",
//     "qr_image_url"?: "https://...",
//     "expires_at"?: "ISO-8601",
//     "amount": 25000,
//     "order_code": "ART-...",
//     "notice"?: "..."
//   }
// ============================================================================

interface CreateQrisRequest {
  order_code?: string;
  amount?: number;
  customer_email?: string;
}

interface CreateQrisResponse {
  mode: "dynamic" | "static_fallback";
  qr_string?: string;
  qr_image_url?: string;
  expires_at?: string;
  amount: number;
  order_code: string;
  notice?: string;
}

const DEFAULT_ALLOWED_ORIGINS = [
  "https://arthania.com",
  "https://www.arthania.com",
];

function isOriginAllowed(origin: string | null): boolean {
  if (!origin) return true;
  // Izinkan Chrome / Flutter Web lokal saat development
  if (/^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/i.test(origin)) {
    return true;
  }
  const configured = (Deno.env.get("ALLOWED_ORIGINS") ?? "")
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean);
  const allowList = configured.length > 0 ? configured : DEFAULT_ALLOWED_ORIGINS;
  return allowList.includes("*") || allowList.includes(origin);
}

function corsHeaders(origin: string | null): Record<string, string> {
  const allowedOrigin = isOriginAllowed(origin)
    ? origin ?? "*"
    : "https://arthania.com";
  return {
    "Access-Control-Allow-Origin": allowedOrigin,
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Allow-Headers":
      "authorization, x-client-info, apikey, content-type",
    "Vary": "Origin",
  };
}

function jsonResponse(
  body: CreateQrisResponse | { error: string },
  status: number,
  origin: string | null,
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders(origin),
      "Content-Type": "application/json; charset=utf-8",
    },
  });
}

function extractGatewayFields(raw: Record<string, unknown>): {
  qrString?: string;
  qrImageUrl?: string;
  expiresAt?: string;
} {
  const nested =
    raw.data && typeof raw.data === "object"
      ? (raw.data as Record<string, unknown>)
      : undefined;

  const pickString = (...values: unknown[]): string | undefined => {
    for (const v of values) {
      if (typeof v === "string" && v.trim().length > 0) return v.trim();
    }
    return undefined;
  };

  return {
    qrString: pickString(
      raw.qr_string,
      raw.qrString,
      raw.qris_string,
      nested?.qr_string,
      nested?.qrString,
      nested?.qris_string,
    ),
    qrImageUrl: pickString(
      raw.qr_image_url,
      raw.qrImageUrl,
      raw.qr_url,
      nested?.qr_image_url,
      nested?.qrImageUrl,
      nested?.qr_url,
    ),
    expiresAt: pickString(
      raw.expires_at,
      raw.expiresAt,
      raw.expiry_time,
      nested?.expires_at,
      nested?.expiresAt,
      nested?.expiry_time,
    ),
  };
}

Deno.serve(async (req: Request): Promise<Response> => {
  const origin = req.headers.get("origin");

  // Preflight CORS
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders(origin) });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed. Gunakan POST." }, 405, origin);
  }

  let payload: CreateQrisRequest;
  try {
    payload = await req.json();
  } catch {
    return jsonResponse({ error: "Body JSON tidak valid." }, 400, origin);
  }

  const orderCode = (payload.order_code ?? "").toString().trim();
  const amount = Math.round(Number(payload.amount ?? 0));
  const customerEmail = (payload.customer_email ?? "").toString().trim();

  if (!orderCode) {
    return jsonResponse({ error: "Field order_code wajib diisi." }, 400, origin);
  }
  if (!Number.isFinite(amount) || amount <= 0) {
    return jsonResponse(
      { error: "Field amount harus berupa angka lebih dari 0." },
      400,
      origin,
    );
  }

  // Secrets disimpan di Supabase Edge Function environment (bukan di klien Flutter!)
  const gatewayUrl = (Deno.env.get("PAYMENT_GATEWAY_URL") ?? "").trim();
  const serverKey = (Deno.env.get("PAYMENT_GATEWAY_SERVER_KEY") ?? "").trim();

  // Mode lokal / preview jika secret payment gateway belum diisi
  if (!gatewayUrl || !serverKey) {
    return jsonResponse(
      {
        mode: "static_fallback",
        amount,
        order_code: orderCode,
        notice:
          "PAYMENT_GATEWAY_SERVER_KEY / PAYMENT_GATEWAY_URL belum diset. " +
          "Menampilkan mode fallback QRIS Statis — cek nominal manual di e-wallet/bank.",
      },
      200,
      origin,
    );
  }

  // Panggil payment gateway dari server dengan timeout aman
  const abortController = new AbortController();
  const timeoutId = setTimeout(() => abortController.abort(), 12000);

  try {
    const gatewayResp = await fetch(gatewayUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Authorization": `Bearer ${serverKey}`,
      },
      body: JSON.stringify({
        order_code: orderCode,
        amount,
        customer_email: customerEmail || undefined,
      }),
      signal: abortController.signal,
    });

    if (!gatewayResp.ok) {
      return jsonResponse(
        {
          mode: "static_fallback",
          amount,
          order_code: orderCode,
          notice:
            "Payment gateway sedang tidak merespons. Silakan gunakan QRIS statis sementara " +
            "dan pastikan nominal transfer sesuai total pesanan.",
        },
        200,
        origin,
      );
    }

    const gatewayJson = (await gatewayResp.json()) as Record<string, unknown>;
    const { qrString, qrImageUrl, expiresAt } = extractGatewayFields(gatewayJson);

    if (!qrString && !qrImageUrl) {
      return jsonResponse(
        {
          mode: "static_fallback",
          amount,
          order_code: orderCode,
          notice:
            "Respons payment gateway belum memuat qr_string atau qr_image_url. " +
            "Menggunakan fallback QRIS statis.",
        },
        200,
        origin,
      );
    }

    return jsonResponse(
      {
        mode: "dynamic",
        qr_string: qrString,
        qr_image_url: qrImageUrl,
        expires_at: expiresAt,
        amount,
        order_code: orderCode,
      },
      200,
      origin,
    );
  } catch {
    return jsonResponse(
      {
        mode: "static_fallback",
        amount,
        order_code: orderCode,
        notice:
          "Koneksi ke payment gateway gagal. Gunakan QRIS statis sementara " +
          "dan pastikan nominal transfer sesuai total pesanan.",
      },
      200,
      origin,
    );
  } finally {
    clearTimeout(timeoutId);
  }
});
