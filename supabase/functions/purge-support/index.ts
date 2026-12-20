// purge-support: بيمسح محادثات شات البلاغات بعد ٦ ساعات من آخر رسالة (رسايل + صور).
// البلاغ نفسه بيفضل في اللوحة للمراجعة، وصورة دليل الحظر مبتتمسحش.
import { createClient } from "npm:@supabase/supabase-js@2";

const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { "Content-Type": "application/json" } });

Deno.serve(async () => {
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  const cutoff = new Date(Date.now() - 6 * 3600 * 1000).toISOString();

  // ١) رسايل محادثات الدعم
  const { data: convs } = await db.from("ai_conversations").select("id").eq("kind", "support");
  const ids = (convs || []).map((c: any) => c.id);
  let msgs = 0;
  for (let i = 0; i < ids.length; i += 150) {
    const chunk = ids.slice(i, i + 150);
    const { count } = await db.from("ai_messages")
      .delete({ count: "exact" }).lt("created_at", cutoff).in("conversation_id", chunk);
    msgs += count || 0;
  }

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
