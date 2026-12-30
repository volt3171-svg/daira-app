// purge-support: بيمسح محادثات شات البلاغات بعد ٦ ساعات من آخر رسالة (رسايل + صور).
// البلاغ نفسه بيفضل في اللوحة للمراجعة، وصورة دليل الحظر مبتتمسحش.
import { createClient } from "npm:@supabase/supabase-js@2";

// مقارنة أسرار بزمن ثابت: الفرق في وقت المقارنة ميسرّبش السر حرف حرف.
function timingSafeEqual(a: string, b: string): boolean {
  const x = new TextEncoder().encode(a);
  const y = new TextEncoder().encode(b);
  let diff = x.length ^ y.length;
  const n = Math.max(x.length, y.length);
  for (let i = 0; i < n; i++) diff |= (x[i] ?? 0) ^ (y[i] ?? 0);
  return diff === 0;
}

const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  // الحماية: الدالة بتمسح ملفات، فمينفعش أي حد ينده عليها. السر من الـvault،
  // واللي بيبعته هو الـcron بس (public.triage_secret()).
  const { data: sec } = await db.rpc("triage_secret");
  const given = req.headers.get("x-triage-secret") ?? "";
  if (typeof sec !== "string" || !sec || !timingSafeEqual(given, sec)) return json({ error: "unauthorized" }, 401);
  const cutoff = new Date(Date.now() - 6 * 3600 * 1000).toISOString();

  // ١) رسايل محادثات الدعم (الحذف جوه دالة security definer، لأن RLS بيمنع الحذف المباشر)
  let msgs = 0;
  try {
    const { data: n } = await db.rpc("purge_support_messages");
    msgs = Number(n) || 0;
  } catch { /* لو فشل، الصور بتتمسح لوحدها */ }

  // ٢) صور البلاغات الأقدم من ٦ ساعات، ما عدا أدلة الحظر
  const { data: reps } = await db.from("reports")
    .select("id,snapshot").lt("created_at", cutoff).not("snapshot", "is", null);
  const { data: bans } = await db.from("user_bans").select("evidence_path").not("evidence_path", "is", null);
  const keep = new Set((bans || []).map((b: any) => String(b.evidence_path)));
  const paths: string[] = [];
  for (const r of reps || []) {
    const s: any = r.snapshot || {};
    if (typeof s.image === "string" && s.image && !keep.has(s.image)) paths.push(s.image);
    for (const f of (Array.isArray(s.followups) ? s.followups : [])) {
      if (f && typeof f.image === "string" && f.image && !keep.has(f.image)) paths.push(f.image);
    }
  }
  let imgs = 0;
  for (let i = 0; i < paths.length; i += 100) {
    const { data: rem, error } = await db.storage.from("reports").remove(paths.slice(i, i + 100));
    if (!error) imgs += (rem || []).length;
  }
  return json({ ok: true, messages_deleted: msgs, images_deleted: imgs, cutoff });
});
