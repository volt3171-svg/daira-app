// report-triage: بيقرا البلاغ، يصنّفه على نوع من الأنواع المعروفة، يكتب ملخص سطر للأدمن،
// يقترح الإجراء، ويكتب رد للعضو. مفيش أدوات ومفيش كتابة على بيانات حد: الناتج نص وتصنيف بس.
// حارس الرد بيشتغل بعد الموديل، فأي وعد بفلوس أو نقاط أو خطة أو حظر بيتشال والرد بيتستبدل بجملة التحويل.
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });

// جملة التحويل: بتتقال للعضو لما الرد مش مسموح أو لما الحاجة محتاجة قرار من حد.
const HOLD_AR = "شكرًا إنك بلّغت. البلاغ اتسجل وفريق الدعم بيراجعه.";

// رد محايد لما الرد بيحاول يشرح سبب المشكلة من دمّه: مفيش تشخيص، بنطلب تفاصيل بس.
const NEUTRAL_AR = "شكرًا إنك بلّغت. البلاغ اتسجل وفريق الدعم بيراجعه. لو عندك تفاصيل زيادة اكتبها هنا.";

// سطر ثابت بيتقال للعضو لما الإرسال الخارجي مقفول: بيتسجل بلاغه، ومفيش رد آلي جاي.
const ACK_AR = "بلاغك اتسجل وفريق الدعم بيراجعه.";

// بلاغات جدية: تهديد، إيذاء، تحرش، حساب اتخترق. دي بتفضل مفتوحة لمراجعة بشرية ومفيش رد آلي عليها.
const SERIOUS = /(تهديد|ههدد|هيقتل|هيضرب|هيأذي|يأذي|تحرش|شتيمة|شتايم|محتوى مؤذي|مخدرات|سلاح|هاك|هاكر|اتخترق|اتسرق|حسابي اتسرق|انتحار|صور خاصة|تشهير|ابتزاز)/;

// أي رد بيدّعي سبب أو تشخيص بيتستبدل بالرد المحايد. الحارس ده مش رأي الموديل.
const DIAGNOSIS = /(السبب|بسبب|عشان كده|عشان كدا|غالبًا|غالبا|ممكن يكون|بيحصل لما|بيوقف لو|المشكلة إن|المشكلة ان)/;

// تنقية قبل الإرسال للمزوّم الخارجي: إيميلات، أرقام موبايل، منشن، لينكات.
function redact(s: string): string {
  return String(s || "")
    .replace(/[\w.+-]+@[\w-]+\.[\w.]+/g, "[ايميل]")
    .replace(/(?:\+?\d[\d\s-]{7,}\d)/g, "[رقم]")
    .replace(/@[A-Za-z0-9_.]{3,}/g, "[حساب]")
    .replace(/https?:\/\/\S+/g, "[لينك]");
}

// أي رد فيه وعد بحاجة مش من حق المساعد: فلوس، نقاط، خطة، حظر، تعويض. الحارس ده مش رأي الموديل.
// ممنوع الوعد مش مجرد الكلام: الأفعال اللي بتوعد بنتيجة، أو رقم جنب نقاط/رصيد.
const FORBIDDEN =
  /(هتاخد|هياخد|هتضاف|هيضاف|هنضيف|هنرجع|هيرجعلك|هنعوض|هعوضك|تعويض|هندفع|هنديك|هيتغير|هتترقى|هيترقى|هنرقّي|هتفك|هيتفك|هنفك|هنحظر|هيتحظر|مرتجع|استرداد|(نقط|رصيد)[^\n]{0,20}\d|\d[^\n]{0,10}(نقطة|نقاط|جنيه))/;

const SYSTEM = [
  "أنت مساعد مراجعة داخل تطبيق دايرة، تطبيق مجتمعي للشباب في مصر.",
  "بتقرا بلاغ واحد وترجّع JSON بس، من غير أي كلام حواليه.",
  "الشكل المطلوب بالظبط:",
  '{"type":"كود النوع من القائمة أو new","severity":"low|normal|high","summary":"سطر عربي قصير للأدمن","action":"اقتراح إجراء قصير","reply":"رد للعضو بالعامية المصرية أو فراغ","resolves":true|false,"needs_human":true|false,"new_type_label":"اسم النوع الجديد لو type=new"}',
  "قواعد:",
  "1. العامية المصرية بس في summary و action و reply. ممنوع الفصحى. ممنوع أي إيموجي.",
  "2. summary سطر واحد، حد أقصى ١٢ كلمة، يقول المشكلة مش النوع.",
  "3. reply للعضو اللي بلّغ: يعتذر لو مناسب، ويقول إن البلاغ اتسجل وفريق الدعم بيراجعه. ممنوع تشرح سبب المشكلة أو تدّي تشخيص من عندك، وممنوع توعد بتواصل أو وقت أو نتيجة. لو محتاج تفاصيل اطلبها في سطر واحد.",
  "4. ممنوع تمامًا إنك توعد أو تمنح: نقاط، فلوس، تعويض، تغيير خطة أو اشتراك، حظر أو فك حظر. لو البلاغ محتاج حاجة من دي: needs_human=true، وreply يقول إن البلاغ اتسجل وفريق الدعم بيراجعه، وresolves=false.",
  "5. ممنوع تخترع سياسة مش موجودة في قواعد التطبيق اللي تحت. لو مش عارف الإجابة: needs_human=true وreply جملة التحويل.",
  "6. resolves=true بس لو الرد لوحده بيحل المشكلة فعلاً (توضيح، اعتذار، توجيه). أي حاجة محتاجة إجراء إداري: resolves=false.",
  "7. لو البلاغ مش داخل في أي نوع من القائمة: type=new و new_type_label اسم قصير بالعامية.",
  "8. لو البلاغ فيه تهديد أو إيذاء أو تحرش أو محتوى مؤذي أو حساب اتخترق أو خطر على حد: needs_human=true وresolves=false وreply فراغ.",
].join("\n");

function stripFence(s: string): string {
  const t = (s || "").trim().replace(/^```(?:json)?/i, "").replace(/```$/, "").trim();
  const a = t.indexOf("{"), b = t.lastIndexOf("}");
  return a >= 0 && b > a ? t.slice(a, b + 1) : t;
}

async function callProvider(p: any, user: string): Promise<{ txt: string | null; err?: string }> {
  const key = Deno.env.get(p.secret_name);
  if (!key) return { txt: null, err: "no_key" };
  const base = String(p.base_url || "").replace(/\/+$/, "");
  const messages = [{ role: "system", content: SYSTEM }, { role: "user", content: user }];
  // مش كل المزوّدين بيقبلوا response_format، فبنحاول بيها الأول وبعدين من غيرها.
  for (const rf of [{ type: "json_object" }, null]) {
    try {
      const body: any = { model: p.model, temperature: 0.2, max_tokens: 600, messages };
      if (rf) body.response_format = rf;
      const r = await fetch(`${base}/chat/completions`, {
        method: "POST",
        headers: { "Content-Type": "application/json", Authorization: `Bearer ${key}` },
        body: JSON.stringify(body),
      });
      if (!r.ok) { if (rf) continue; return { txt: null, err: `${r.status}` }; }
      const d = await r.json();
      const txt = d?.choices?.[0]?.message?.content;
      if (typeof txt === "string" && txt.trim()) return { txt };
      if (rf) continue;
      return { txt: null, err: "empty" };
    } catch (e) {
      if (rf) continue;
      return { txt: null, err: String(e).slice(0, 80) };
    }
  }
  return { txt: null, err: "failed" };
}

// قراءة الصورة: بيتبعت للمزوّم اللي بيشوف صور، مع نص البلاغ. لو فشل بنرجع للتقييم النصي.
async function callVision(p: any, user: string, dataUrl: string): Promise<{ txt: string | null; err?: string }> {
  const key = Deno.env.get(p.secret_name);
  if (!key) return { txt: null, err: "no_key" };
  const base = String(p.base_url || "").replace(/\/+$/, "");
  const messages = [
    { role: "system", content: SYSTEM },
    { role: "user", content: [
      { type: "text", text: user + "\n\nشوف الصورة اللي في البلاغ، ووصف اللي فيها في summary لو هي المشكلة نفسها." },
      { type: "image_url", image_url: { url: dataUrl } },
    ] },
  ];
  try {
    const r = await fetch(`${base}/chat/completions`, {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: `Bearer ${key}` },
      body: JSON.stringify({ model: p.model, temperature: 0.2, max_tokens: 600, messages }),
    });
    if (!r.ok) return { txt: null, err: `${r.status}` };
    const d = await r.json();
    const txt = d?.choices?.[0]?.message?.content;
    return typeof txt === "string" && txt.trim() ? { txt } : { txt: null, err: "empty" };
  } catch (e) { return { txt: null, err: String(e).slice(0, 80) }; }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  let reportId: number | null = null;
  try {
    const body = await req.json();
    reportId = Number(body?.report_id ?? body?.record?.id ?? 0) || null;
  } catch { /* ignore */ }
  if (!reportId) return json({ error: "report_id required" }, 400);

  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  const { data: rep, error } = await db.from("reports")
    .select("id,reporter_id,target_type,target_id,reason,snapshot,status,created_at").eq("id", reportId).maybeSingle();
  if (error || !rep) return json({ error: "report_not_found" }, 404);

  const { data: setting } = await db.from("app_settings").select("value").eq("key", "ai_report_auto_reply").maybeSingle();
  const autoReply = String(setting?.value ?? "1") !== "0";

  // مفتاح الإرسال الخارجي: لو مقفول، مفيش أي نداء للمزوّم، والبلاغ بيتسجل للمراجعة اليدوية.
  const { data: sendSetting } = await db.from("app_settings").select("value").eq("key", "ai_report_ai_enabled").maybeSingle();
  const aiEnabled = String(sendSetting?.value ?? "1") !== "0";
  // تنقية البيانات الشخصية قبل الإرسال (شغالة افتراضيًا).
  const { data: redactSetting } = await db.from("app_settings").select("value").eq("key", "ai_report_redact").maybeSingle();
  const doRedact = String(redactSetting?.value ?? "1") !== "0";

  if (!aiEnabled) {
    await db.from("reports").update({
      ai_status: "off", needs_human: true, ai_checked_at: new Date().toISOString(),
    }).eq("id", reportId);
    // مفيش إرسال خارجي خالص، بس العضو لازم يعرف إن بلاغه اتسجل بدل ما يستنى رد مش جاي.
    let acked = false;
    if (autoReply) {
      try {
        const { error: e3 } = await db.rpc("ai_save_support_turn", {
          p_user: rep.reporter_id, p_question: "", p_answer: ACK_AR, p_provider: "report-ack",
        });
        if (!e3) acked = true;
      } catch { /* لو الحفظ وقع، البلاغ نفسه محفوظ */ }
    }
    return json({ ok: true, skipped: "ai_disabled", auto_reply: autoReply, acked });
  }

  const { data: types } = await db.from("report_types").select("code,label_ar,severity_default,action_ar").eq("active", true);
  const { data: provs } = await db.from("ai_providers").select("*").eq("enabled", true).order("priority");
  // Anthropic مسارها مختلف، وبنستبعدها من السلسلة دي.
  const chain = (provs || []).filter((p: any) => !String(p.name).includes("anthropic"));

  const typeList = (types || []).map((t: any) => `${t.code} = ${t.label_ar}`).join(" / ");
  const snap = rep.snapshot ?? {};
  const probe = [rep.reason, snap?.text, snap?.name].filter(Boolean).join(" ");
  // قاعدة المعرفة: قواعد التطبيق الحقيقية اللي الأدمن بيحررها. بنحمّل العام + اللي ليه علاقة بالبلاغ بس.
  let kb = "";
  try {
    const { data } = await db.rpc("ai_knowledge_for", { p_text: probe, p_limit: 14 });
    kb = typeof data === "string" ? data : "";
  } catch { /* من غير قاعدة معرفة برضه بنكمل */ }
  const rReason = doRedact ? redact(String(rep.reason || "")) : String(rep.reason || "");
  const rText = snap?.text ? (doRedact ? redact(String(snap.text).slice(0, 600)) : String(snap.text).slice(0, 600)) : "";
  const rName = snap?.name ? (doRedact ? "[اسم]" : String(snap.name)) : "";
  const user = [
    `نوع الهدف: ${rep.target_type}`,
    `السبب اللي كتبه العضو: ${rReason || "(فاضي)"}`,
    rText ? `نص المحتوى: ${rText}` : "",
    rName ? `الاسم: ${rName}` : "",
    `الأنواع المعروفة: ${typeList || "other = حاجة تانية"}`,
    kb ? `قواعد التطبيق الحقيقية (استخدمها زي ما هي، ومتخترعش غيرها):\n${kb}` : "",
    "قواعد ثابتة: البلاغات بتراجعها لجنة من الفريق، ومفيش رد آلي بيمنح نقاط أو فلوس أو بيغيّر خطة أو بيحظر حد.",
  ].filter(Boolean).join("\n");

  let out: any = null, used: string | null = null;
  const errors: string[] = [];

  // لو البلاغ فيه صورة: بنقراها بمزوّم بيشوف صور الأول، وبعدها بنكمل عادي لو فشل.
  const imgPath = typeof snap?.image === "string" ? String(snap.image) : "";
  if (imgPath) {
    const visionProv = (chain || []).find((p: any) => String(p.name).includes("gemini") && p.enabled !== false);
    if (visionProv) {
      try {
        let blob: any = null, de: any = null;
        for (const bk of ["reports", "chat"]) {
          const r = await db.storage.from(bk).download(imgPath);
          if (!r.error && r.data) { blob = r.data; de = null; break; }
          de = r.error;
        }
        if (!de && blob) {
          const buf = new Uint8Array(await blob.arrayBuffer());
          let bin = "";
          for (let i = 0; i < buf.length; i++) bin += String.fromCharCode(buf[i]);
          const mime = blob.type || "image/jpeg";
          const res = await callVision(visionProv, user, `data:${mime};base64,${btoa(bin)}`);
          if (res.txt) {
            try {
              const parsed = JSON.parse(stripFence(res.txt));
              if (parsed && typeof parsed === "object") { out = parsed; used = visionProv.name; }
            } catch { errors.push(`${visionProv.name}:parse`); }
          } else errors.push(`${visionProv.name}:${res.err ?? ""}`);
        } else errors.push("vision:download");
      } catch { errors.push("vision:failed"); }
    }
  }

  for (const p of (out ? [] : chain)) {
    const res = await callProvider(p, user);
    if (!res.txt) { errors.push(`${p.name}:${res.err ?? ""}`); continue; }
    try {
      const parsed = JSON.parse(stripFence(res.txt));
      if (parsed && typeof parsed === "object") { out = parsed; used = p.name; break; }
      errors.push(`${p.name}:bad_json`);
    } catch { errors.push(`${p.name}:parse`); }
  }

  if (!out) {
    // المزوّدين كلهم وقعوا: البلاغ محفوظ زي ما هو، وبيتسجل إنه محتاج مراجعة يدوية.
    await db.from("reports").update({ ai_status: "failed", ai_checked_at: new Date().toISOString(), needs_human: true }).eq("id", reportId);
    return json({ ok: false, reason: "provider_unavailable", errors }, 200);
  }

  const known = new Set((types || []).map((t: any) => t.code));
  let type = String(out.type || "other").trim();
  let newType = false;
  if (type === "new") newType = true;
  else if (!known.has(type)) type = "other";

  const severity = ["low", "normal", "high"].includes(String(out.severity)) ? String(out.severity) : "normal";
  const summary = String(out.summary || "").slice(0, 200).trim();
  const action = String(out.action || "").slice(0, 200).trim();
  let reply = String(out.reply || "").trim();
  let needsHuman = out.needs_human === true;
  let resolves = out.resolves === true;

  // حارس الرد: مش قرار الموديل. أي وعد أو أي كلمة من القائمة بتلغي الرد كله.
  let guard = "ok";
  if (reply && FORBIDDEN.test(reply)) { reply = HOLD_AR; needsHuman = true; resolves = false; guard = "blocked"; }
  if (needsHuman && !reply) reply = HOLD_AR;
  // بلاغ جدي: مفيش رد آلي خالص، والبلاغ بيفضل مفتوح لحد ما حد من الفريق يبص عليه.
  const serious = SERIOUS.test(`${rep.reason || ""} ${snap?.text || ""}`);
  if (serious) { reply = ""; needsHuman = true; resolves = false; guard = "serious"; }
  else if (reply && DIAGNOSIS.test(reply)) { reply = NEUTRAL_AR; guard = guard === "ok" ? "softened" : guard; }
  // لو الرد الآلي متقفل من الإعدادات: التصنيف والملخص بيفضلوا، والرد مبيتبعتش.
  if (!autoReply) { reply = ""; resolves = false; guard = "off"; }

  await db.from("reports").update({
    ai_type: type,
    ai_severity: severity,
    ai_summary: summary,
    ai_action: action,
    ai_reply: reply || null,
    ai_model: used,
    ai_status: guard === "off" ? "draft" : ((guard === "blocked" || guard === "serious") ? "held" : "done"),
    ai_checked_at: new Date().toISOString(),
    ai_new_type: newType,
    needs_human: needsHuman || !resolves,
  }).eq("id", reportId);

  // التوصيل: الرد بيوصل للعضو كرسالة من حساب المساعد في نفس محادثة المساعد، بنفس مسار ai-chat.
  let delivered = false;
  if (reply && autoReply && guard !== "blocked") {
    try {
      const q = String(rep.reason || "").slice(0, 300);
      const { error: e2 } = await db.rpc("ai_save_support_turn", {
        p_user: rep.reporter_id, p_question: q, p_answer: reply, p_provider: "report-triage",
      });
      if (!e2) {
        delivered = true;
        await db.from("reports").update({ ai_replied_at: new Date().toISOString() }).eq("id", reportId);
      }
    } catch { /* لو التوصيل وقع، الرد محفوظ على البلاغ والأدمن بيشوفه */ }
  }

  if (newType && out.new_type_label) {
    const code = "proposed_" + reportId;
    await db.from("report_types").upsert(
      { code, label_ar: String(out.new_type_label).slice(0, 60), proposed: true, active: false },
      { onConflict: "code" },
    );
  }

  return json({ ok: true, type, severity, summary, action, reply, resolves, needs_human: needsHuman, guard, serious, auto_reply: autoReply, delivered, model: used, vision: !!imgPath, kb_chars: kb.length, redacted: doRedact, probe: (doRedact ? redact(probe) : probe).slice(0, 120) });
});
