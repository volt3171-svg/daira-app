import { createClient } from "npm:@supabase/supabase-js@2.45.4";
import webpush from "npm:web-push@3.6.7";

// CORS: النطاقات بتاعة دايرا بس. التطبيق الأصلي مش بيبعت Origin فمش محتاج CORS،
// والمتصفحات مش هتقدر تقرا الرد ولا تعدي الـpreflight من أي نطاق تاني.
const ALLOWED_ORIGINS = new Set([
  "https://dayra-link.surge.sh",
  "https://dayra-admin.surge.sh",
]);
const CORS = {
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-push-secret",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
};
const corsFor = (req: Request) => {
  const o = req.headers.get("origin") ?? "";
  return ALLOWED_ORIGINS.has(o) ? { ...CORS, "Access-Control-Allow-Origin": o } : CORS;
};
const enc = new TextEncoder();

function json(obj: unknown, status = 200, req?: Request) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { ...(req ? corsFor(req) : CORS), "Content-Type": "application/json" },
  });
}

// مقارنة أسرار بزمن ثابت: الفرق في وقت المقارنة ميسرّبش السر حرف حرف.
function timingSafeEqual(a: string, b: string): boolean {
  const x = new TextEncoder().encode(a);
  const y = new TextEncoder().encode(b);
  let diff = x.length ^ y.length;
  const n = Math.max(x.length, y.length);
  for (let i = 0; i < n; i++) diff |= (x[i] ?? 0) ^ (y[i] ?? 0);
  return diff === 0;
}


function b64url(input: string | Uint8Array) {
  const bytes = typeof input === "string" ? enc.encode(input) : input;
  let s = "";
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

async function accessToken(sa: any) {
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }))}.${b64url(
    JSON.stringify({
      iss: sa.client_email,
      scope: "https://www.googleapis.com/auth/firebase.messaging",
      aud: sa.token_uri,
      iat: now,
      exp: now + 3600,
    }),
  )}`;
  const pem = sa.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = new Uint8Array(await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, enc.encode(unsigned)));
  const jwt = `${unsigned}.${b64url(sig)}`;
  const res = await fetch(sa.token_uri, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${jwt}`,
  });
  const body = await res.json();
  if (!body.access_token) throw new Error("token_failed " + JSON.stringify(body).slice(0, 200));
  return body.access_token;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    const o = req.headers.get("origin") ?? "";
    if (o && !ALLOWED_ORIGINS.has(o)) return new Response("forbidden", { status: 403, headers: CORS });
    return new Response("ok", { headers: corsFor(req) });
  }
  try {
    const secret = Deno.env.get("PUSH_SECRET") ?? "";
    if (!secret || !timingSafeEqual(req.headers.get("x-push-secret") ?? "", secret)) {
      return json({ error: "forbidden" }, 403, req);
    }

    const payload = await req.json().catch(() => ({}));
    const userIds: string[] = Array.isArray(payload.user_ids) ? payload.user_ids.filter((x: any) => typeof x === "string" && x) : [];
    // مفيش إرسال للكل بالغلط: لازم broadcast صريح، وإلا الطلب بيترفض.
    if (userIds.length === 0 && payload.broadcast !== true) return json({ error: "user_ids_required" }, 400, req);
    const title = String(payload.title ?? "");
    const bodyText = String(payload.body ?? "");
    const data = payload.data ?? {};

    const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

    // الأندرويد: توكنات FCM. الويب: اشتراكات Web Push. الاتنين تحت نفس قواعد الإشعارات.
    let query = db.from("device_tokens").select("token, user_id");
    if (userIds.length) query = query.in("user_id", userIds);
    const { data: rows, error } = await query;
    if (error) {
      console.error("push_tokens_query_failed", error.message);
      return json({ error: "db_error" }, 500, req);
    }

    // اشتراكات الويب بتتحسب كمان لو المستخدم مالوش توكن FCM (مستخدم ويب بس).
    let subsQuery = db.from("web_push_subs").select("id, user_id, endpoint, p256dh, auth");
    if (userIds.length) subsQuery = subsQuery.in("user_id", userIds);
    const { data: subsAll } = await subsQuery;

    const ids = [
      ...new Set([
        ...(rows ?? []).map((r: any) => r.user_id),
        ...(subsAll ?? []).map((s: any) => s.user_id),
      ]),
    ];
    const { data: profs } = await db
      .from("profiles")
      .select("id, notif_enabled, quiet_hours")
      .in("id", ids.length ? ids : ["00000000-0000-0000-0000-000000000000"]);
    const hour = new Date(Date.now() + 2 * 3600 * 1000).getUTCHours();
    const quietNow = hour >= 22 || hour < 8;
    const allowed = new Set(
      (profs ?? [])
        .filter((p: any) => p.notif_enabled !== false && !(p.quiet_hours !== false && quietNow))
        .map((p: any) => p.id),
    );

    const tokens = [...new Set((rows ?? []).filter((r: any) => allowed.has(r.user_id)).map((r: any) => r.token))];
    let sent = 0;
    let failed = 0;
    const errors: any[] = [];

    if (tokens.length) {
      const sa = JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT") ?? "{}");
      if (!sa.client_email || !sa.private_key) return json({ error: "no_service_account" }, 500, req);
      const at = await accessToken(sa);
      const strData: Record<string, string> = {};
      for (const [k, v] of Object.entries(data)) strData[k] = String(v);
      const isCall = strData["kind"] === "call";
      if (isCall) {
        // المكالمة بتبعت data-only عشان الـ isolate الخلفي يبني إشعار بشاشة كاملة.
        strData["call_title"] = title;
        strData["call_body"] = bodyText;
      }
      for (const t of tokens) {
        const msg: any = { token: t, data: strData };
        if (!isCall) msg.notification = { title, body: bodyText };
        else msg.android = { priority: "high", ttl: "45s" };
        const r = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
          method: "POST",
          headers: { Authorization: `Bearer ${at}`, "Content-Type": "application/json" },
          body: JSON.stringify({ message: msg }),
        });
        if (r.ok) {
          sent++;
        } else {
          failed++;
          const txt = await r.text();
          errors.push({ status: r.status, body: txt.slice(0, 200) });
          if (r.status === 404 || txt.includes("UNREGISTERED")) await db.from("device_tokens").delete().eq("token", t);
        }
      }
    }

    // الويب: نفس الشروط، بس الاشتراك مربوط بالمتصفح مش بالجهاز.
    let webSent = 0;
    let webFailed = 0;
    const webErrors: any[] = [];
    const vapidPublic = Deno.env.get("VAPID_PUBLIC") ?? "";
    const vapidPrivate = Deno.env.get("VAPID_PRIVATE") ?? "";
    if (vapidPublic && vapidPrivate) {
      webpush.setVapidDetails(Deno.env.get("VAPID_SUBJECT") ?? "mailto:admin@daira.app", vapidPublic, vapidPrivate);
      const subs = subsAll ?? [];
      const strData: Record<string, string> = {};
      for (const [k, v] of Object.entries(data)) strData[k] = String(v);
      const bodyJson = JSON.stringify({ title, body: bodyText, data: strData });
      for (const s of subs ?? []) {
        if (!allowed.has(s.user_id)) continue;
        try {
          await webpush.sendNotification(
            { endpoint: s.endpoint, keys: { p256dh: s.p256dh, auth: s.auth } },
            bodyJson,
            { TTL: 3600 },
          );
          webSent++;
        } catch (e: any) {
          webFailed++;
          webErrors.push({ status: e?.statusCode ?? 0, body: String(e?.body ?? e?.message ?? "").slice(0, 160) });
          if (e?.statusCode === 404 || e?.statusCode === 410) await db.from("web_push_subs").delete().eq("id", s.id);
        }
      }
    }

    return json({
      sent,
      failed,
      errors: errors.slice(0, 3),
      web_sent: webSent,
      web_failed: webFailed,
      web_errors: webErrors.slice(0, 3),
    });
  } catch (e) {
    console.error("push_failed", String(e).slice(0, 300));
    return json({ error: "server_error" }, 500, req);
  }
});
