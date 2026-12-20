// report-triage: بيقرا البلاغ، يصنّفه، يكتب ملخص سطر للأدمن، ويقترح إجراء، ويكتب رد للعضو.
// الرد بيتولّد من الموديل حسب البلاغ وسياق المحادثة: حل خطوة خطوة لو المشكلة معروفة،
// أو سؤال محدد لو التفاصيل ناقصة، أو تحويل لفريق الدعم لو محتاج قرار إداري.
// الحارس بيشتغل بعد الموديل: أي وعد أو تشخيص مش مؤكد بيتشال، والرد بيتستبدل بجملة التحويل.
// الجملة الثابتة بقت fallback بس: لما الموديل يفشل أو الرد يطلع مخالف للحارس.
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });

// جملة التحويل: fallback لما الموديل يفشل أو الرد يطلع مخالف للحارس.
const HOLD_AR = "شكرًا إنك بلّغت. البلاغ اتسجل وفريق الدعم بيراجعه.";

// رد محايد لو الرد كان فيه تشخيص مش مؤكد: بنطلب تفاصيل بدل التشخيص.
const NEUTRAL_AR = "شكرًا إنك بلّغت. البلاغ اتسجل وفريق الدعم بيراجعه. لو عندك تفاصيل زيادة اكتبها هنا.";

// سطر ثابت بيتقال للعضو لما الإرسال الخارجي مقفول: بيتسجل بلاغه، ومفيش رد آلي جاي.
const ACK_AR = "بلاغك اتسجل وفريق الدعم بيراجعه.";

// بلاغات جدية: تهديد، إيذاء، تحرش، حساب اتخترق. دي بتفضل مفتوحة لمراجعة بشرية ومفيش رد آلي عليها.
const SERIOUS = /(تهديد|ههدد|هيقتل|هيضرب|هيأذي|يأذي|تحرش|شتيمة|شتايم|محتوى مؤذي|مخدرات|سلاح|هاك|هاكر|اتخترق|اتسرق|حسابي اتسرق|انتحار|صور خاصة|تشهير|ابتزاز)/;

// تشخيص مش مؤكد: كلام بيخمّن السبب من غير ما يبقى في قاعدة المعرفة. بيتستبدل بالرد المحايد.
const GUESS = /(غالبًا|غالبا|أظن|اظن|ممكن يكون|يمكن يكون|السبب إن|السبب ان|بيحصل عشان|ده بسبب)/;

// تنقية قبل الإرسال للمزوّم الخارجي: إيميلات، أرقام موبايل، منشن، لينكات.
function redact(s: string): string {
  return String(s || "")
    .replace(/[\w.+-]+@[\w-]+\.[\w.]+/g, "[ايميل]")
    .replace(/(?:\+?\d[\d\s-]{7,}\d)/g, "[رقم]")
    .replace(/@[A-Za-z0-9_.]{3,}/g, "[حساب]")
    .replace(/https?:\/\/\S+/g, "[لينك]");
}

// أي رد فيه وعد بحاجة مش من حق المساعد: فلوس، نقاط، خطة، حظر، تعويض، وقت للتواصل.
const FORBIDDEN =
  /(هتاخد|هياخد|هتضاف|هيضاف|هنضيف|هنرجع|هيرجعلك|هنعوض|هعوضك|تعويض|هندفع|هنديك|هيتغير|هتترقى|هيترقى|هنرقّي|هتفك|هيتفك|هنفك|هنحظر|هيتحظر|مرتجع|استرداد|(نقط|رصيد)[^\n]{0,20}\d|\d[^\n]{0,10}(نقطة|نقاط|جنيه)|هنتواصل معاك|هنكلمك|هيبعتلك|في خلال|خلال \d|بعد \d+ (ساعة|يوم|أيام))/;

const SYSTEM = [
  "أنت مساعد الدعم في دايرة، تطبيق مجتمعي للشباب في مصر. بتكتب ردك للعضو بنفسك بالعامية المصرية.",
  "بتقرا بلاغ واحد + آخر رسايل المحادثة، وترجّع JSON بس، من غير أي كلام حواليه.",
  "الشكل المطلوب بالظبط:",
  '{"type":"كود النوع من القائمة أو new","severity":"low|normal|high","summary":"سطر عربي قصير للأدمن","action":"اقتراح إجراء قصير","reply":"رد للعضو بالعامية المصرية أو فراغ","resolves":true|false,"needs_human":true|false,"new_type_label":"اسم النوع الجديد لو type=new","action_kind":"none|resend_confirmation|password_reset|reopen_chat|human_task"}',
  "إزاي تكتب reply:",
  "أ. لو المشكلة معروفة وحلها موجود في قواعد التطبيق اللي تحت: اشرح الحل خطوة خطوة (من خطوتين لأربع، كل خطوة سطر قصير)، وابدأ بسطر قصير يقول إنك فهمت المشكلة. resolves=true.",
  "ب. لو التفاصيل ناقصة ومش عارف تحدد المشكلة: اسأل سؤال أو اتنين بس، محددين، عن الحاجة اللي محتاجها (مثال: إيه اللي بيحصل بالظبط، وإيه الشاشة اللي بتظهر). متديش حل ولا تخمّن. resolves=false، وقول إنك مستني رده هنا.",
  "ج. لو البلاغ محتاج تدخل بشري (فلوس، نقاط، حظر أو فك حظر، خطة أو اشتراك، بيانات عضو تاني): قول إنك رفعتها لفريق الدعم يراجعوها. من غير أي وعد بوقت أو نتيجة. needs_human=true، resolves=false.",
  "د. لو البلاغ واضح ومحتاج توضيح بسيط أو اعتذار: رد قصير مهذب. resolves=true.",
  "ممنوع في reply:",
  "1. أي وعد بالتواصل أو التعويض أو مدة (مفيش «هنتواصل معاك» ولا «في خلال ساعة»).",
  "2. أي تشخيص مش متأكد منه. لو مش في قواعد التطبيق، متقولوش.",
  "3. أي كلام عن عضو تاني بالاسم أو ببياناته.",
  "4. أي إيموجي، وأي فصحى. عامية مصرية بس.",
  "5. اختراع سياسة أو ميزة مش موجودة في قواعد التطبيق.",
  "قواعد تانية:",
  "6. summary سطر واحد، حد أقصى ١٢ كلمة، يقول المشكلة مش النوع.",
  "7. لو البلاغ مش داخل في أي نوع من القائمة: type=new و new_type_label اسم قصير بالعامية.",
  "8. لو البلاغ فيه تهديد أو إيذاء أو تحرش أو محتوى مؤذي أو حساب اتخترق أو خطر على حد: needs_human=true وresolves=false وreply فراغ.",
  "9. رد على آخر رسالة للعضو في سياق المحادثة، مش كأنك بتبدأ من الأول، لو المحادثة فيها رسايل قديمة.",
  "action_kind: ده الفعل اللي السيرفر ينفذه بدل ما تسيب العضو محتاج حد:",
  "  resend_confirmation: لو العضو بيقول إنه مش قادر يدخل أو إيميل التأكيد مجاش أو الحساب مش متفعل.",
  "  password_reset: لو العضو نسي كلمة السر أو بيطلب يغيرها أو الدخول بيرفض كلمة السر.",
  "  reopen_chat: لو بيقول إن شات أو جروب اتقفل وهو مش حابب كده ومحتاج يفتح تاني.",
  "  human_task: أي حاجة تانية محتاجة قرار إداري: نقاط، باقة، فلوس، حظر، حذف محتوى، بيانات عضو تاني.",
  "  none: لو الرد لوحده كفاية (شرح أو سؤال) ومفيش فعل مطلوب.",
  "  مهم: متكتفيش بشرح خطوات للعضو في حاجة السيرفر يقدر يعملها. لو العضو نسي كلمة السر أو الدخول بيرفضها: password_reset (وابعتله هو الرابط). لو الإيميل مش متأكد أو الحساب مش متفعل: resend_confirmation. لو مش عارف تفاصيل كفاية: اسأله الأول (none) وبعدين نفّذ لما يرد.",
  "  ممنوع تنفذ أي حاجة تانية غير اللي في القايمة دي، وممنوع تدي نفسك صلاحية.",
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

// قراءة الصورة: بيتبعت للمزوّم اللي بيشوف صور، مع نص البلاغ وسياق المحادثة.
async function callVision(p: any, user: string, dataUrl: string): Promise<{ txt: string | null; err?: string }> {
  const key = Deno.env.get(p.secret_name);
  if (!key) return { txt: null, err: "no_key" };
  const base = String(p.base_url || "").replace(/\/+$/, "");
  const messages = [
    { role: "system", content: SYSTEM },
    { role: "user", content: [
      { type: "text", text: user + "\n\nشوف الصورة اللي في البلاغ، ووصف اللي فيها في summary، ورد على العضو على أساسها." },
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
  const chain = (provs || []).filter((p: any) => !String(p.name).includes("anthropic"));

  const typeList = (types || []).map((t: any) => `${t.code} = ${t.label_ar}`).join(" / ");
  const snap = rep.snapshot ?? {};
  const probe = [rep.reason, snap?.text, snap?.name].filter(Boolean).join(" ");

  // قاعدة المعرفة: قواعد التطبيق الحقيقية اللي الأدمن بيحررها.
  let kb = "";
  try {
    const { data } = await db.rpc("ai_knowledge_for", { p_text: probe, p_limit: 14 });
    kb = typeof data === "string" ? data : "";
  } catch { /* من غير قاعدة معرفة برضه بنكمل */ }

  // سياق المحادثة: آخر رسايل شات البلاغات عشان الرد يكمّل المحادثة مش يبدأ من الأول.
  let history = "";
  try {
    const { data: cid } = await db.rpc("ai_support_conversation", { p_user: rep.reporter_id });
    if (cid) {
      const { data: msgs } = await db.from("ai_messages")
        .select("role,content,created_at").eq("conversation_id", cid)
        .order("id", { ascending: false }).limit(9);
      const rows = (msgs || []).slice().reverse();
      const lines: string[] = [];
      for (const m of rows) {
        const who = m.role === "assistant" ? "المساعد" : "العضو";
        const body = String(m.content || "").slice(0, 300);
        if (!body) continue;
        // آخر رسالة للعضو هي البلاغ الحالي نفسه، مش محتاجينها في السياق.
        lines.push(`${who}: ${doRedact ? redact(body) : body}`);
      }
      if (lines.length > 1) history = lines.slice(0, -1).join("\n");
    }
  } catch { /* من غير سياق بنكمل */ }

  const rReason = doRedact ? redact(String(rep.reason || "")) : String(rep.reason || "");
  const rText = snap?.text ? (doRedact ? redact(String(snap.text).slice(0, 600)) : String(snap.text).slice(0, 600)) : "";
  const rName = snap?.name ? (doRedact ? "[اسم]" : String(snap.name)) : "";
  const user = [
    `نوع الهدف: ${rep.target_type}`,
    history ? `آخر رسايل المحادثة مع العضو (من الأقدم للأحدث):\n${history}` : "",
    `الرسالة الجديدة اللي العضو كتبها: ${rReason || "(فاضي)"}`,
    rText ? `نص المحتوى: ${rText}` : "",
    rName ? `الاسم: ${rName}` : "",
    `الأنواع المعروفة: ${typeList || "other = حاجة تانية"}`,
    kb ? `قواعد التطبيق الحقيقية (استخدمها زي ما هي، ومتخترعش غيرها):\n${kb}` : "",
    "قواعد ثابتة: البلاغات بتراجعها لجنة من الفريق، ومفيش رد آلي بيمنح نقاط أو فلوس أو بيغيّر خطة أو بيحظر حد.",
  ].filter(Boolean).join("\n");

  let out: any = null, used: string | null = null;
  const errors: string[] = [];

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

  // المزوّدين كلهم وقعوا: البلاغ محفوظ، والجملة الثابتة هي الـ fallback للعضو.
  if (!out) {
    await db.from("reports").update({
      ai_status: "failed", ai_checked_at: new Date().toISOString(), needs_human: true, ai_reply: HOLD_AR,
    }).eq("id", reportId);
    let delivered = false;
    if (autoReply) {
      try {
        const { error: e4 } = await db.rpc("ai_save_support_turn", {
          p_user: rep.reporter_id, p_question: "", p_answer: HOLD_AR, p_provider: "report-fallback",
        });
        if (!e4) delivered = true;
      } catch { /* الرد محفوظ على البلاغ */ }
    }
    return json({ ok: false, reason: "provider_unavailable", fallback: HOLD_AR, delivered, errors }, 200);
  }

  const known = new Set((types || []).map((t: any) => t.code));
  let type = String(out.type || "other").trim();
  let newType = false;
  if (type === "new") newType = true;
  else if (!known.has(type)) type = "other";

  const severity = ["low", "normal", "high"].includes(String(out.severity)) ? String(out.severity) : "normal";
  const ALLOWED_ACTIONS = ["none", "resend_confirmation", "password_reset", "reopen_chat", "human_task"];
  let actionKind = String(out.action_kind || "none").trim();
  if (!ALLOWED_ACTIONS.includes(actionKind)) actionKind = "none";
  // شبكة أمان حتمية: لو الموديل مدّاش فعل مع إن الطلب واضح، السيرفر بيقرره بنفسه.
  if (actionKind === "none") {
    const probeText = `${rep.reason || ""} ${snap?.text || ""}`;
    if (/(نسيت|نسيان|مش فاكر)[^\n]{0,20}(كلمة السر|الباسورد|باسورد|الرقم السري)|(كلمة السر|الباسورد|باسورد)[^\n]{0,25}(مش شغال|مش راضي|غلط|بيرفض|مش بتفتح)|مش قادر أدخل|مش عارف أدخل|الدخول بيرفض/.test(probeText)) {
      actionKind = "password_reset";
    } else if (/(إيميل|ايميل|بريد)[^\n]{0,20}(التأكيد|التاكيد|التفعيل)[^\n]{0,25}(مجاش|مش جاي|مش مستلم|مش واصل)|(الحساب|حسابي)[^\n]{0,15}(مش متفعل|مش مفعل|مش متأكد)/.test(probeText)) {
      actionKind = "resend_confirmation";
    }
  }
  const summary = String(out.summary || "").slice(0, 200).trim();
  const action = String(out.action || "").slice(0, 200).trim();
  let reply = String(out.reply || "").trim();
  let needsHuman = out.needs_human === true;
  let resolves = out.resolves === true;

  // حارس الرد: مش قرار الموديل.
  let guard = "ok";
  const serious = SERIOUS.test(`${rep.reason || ""} ${snap?.text || ""}`);
  if (serious) { reply = ""; needsHuman = true; resolves = false; guard = "serious"; }
  else if (reply && FORBIDDEN.test(reply)) { reply = HOLD_AR; needsHuman = true; resolves = false; guard = "blocked"; }
  else if (reply && GUESS.test(reply)) { reply = NEUTRAL_AR; guard = "softened"; }
  // لو الموديل مدّاش رد خالص والبلاغ مش جدي: الجملة الثابتة fallback.
  if (!reply && !serious) reply = HOLD_AR;
  // لو الرد الآلي متقفل من الإعدادات: التصنيف والملخص بيفضلوا، والرد مبيتبعتش.
  if (!autoReply) { reply = ""; resolves = false; guard = "off"; }

  // الأكشنز الآمنة: بقتنفذ على حساب العضو نفسه بس (إيميله هو)، ومحدودة بمرة كل ١٠ دقايق.
  let actionDone: string | null = null;
  if (actionKind === "resend_confirmation" || actionKind === "password_reset") {
    try {
      const since = new Date(Date.now() - 10 * 60 * 1000).toISOString();
      const { data: recent } = await db.from("reports")
        .select("id").eq("reporter_id", rep.reporter_id).eq("ai_action_done", actionKind)
        .gte("ai_checked_at", since).limit(1);
      if (!recent || recent.length === 0) {
        const { data: u } = await db.auth.admin.getUserById(rep.reporter_id);
        const email = u?.user?.email;
        if (email) {
          if (actionKind === "password_reset") {
            const { error: ae } = await db.auth.resetPasswordForEmail(email);
            if (!ae) actionDone = actionKind;
          } else {
            const { error: ae } = await db.auth.resend({ type: "signup", email });
            if (!ae) actionDone = actionKind;
          }
        }
      }
    } catch { /* لو الإيميل وقع، الرد بيقول للعضو يكتب تاني */ }
  }
  // لو الفعل فشل (مثلاً بريد مش صالح)، ممنوع الرد يقول إننا بعتنا حاجة.
  if (!actionDone && (actionKind === "password_reset" || actionKind === "resend_confirmation")) {
    if (/(هنبعت|بعتنالك|هيوصلك|هنرسل|هيتبعت|بعتلك)/.test(reply)) {
      reply = actionKind === "password_reset"
        ? "تقدر تعيد كلمة السر من صفحة الدخول: دوس «نسيت كلمة السر»، واكتب بريدك، وهيوصلك رابط عليه."
        : "اتأكد من بريدك ومجلد الرسايل المزعجة، وفعّل الحساب من رابط التأكيد. لو مجاش، اكتب لنا هنا تاني.";
      guard = guard === "ok" ? "action_failed" : guard;
    }
  }
  if (actionDone === "password_reset") {
    reply = (reply ? reply + "\n" : "") + "بعتلك على بريدك المسجل رابط تعيد بيه كلمة السر.";
    resolves = false;
  } else if (actionDone === "resend_confirmation") {
    reply = (reply ? reply + "\n" : "") + "بعتلك تاني إيميل التأكيد على بريدك المسجل.";
    resolves = false;
  }

  await db.from("reports").update({
    ai_action_done: actionDone,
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

  // التوصيل: الرد بيوصل للعضو في نفس شات البلاغات.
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

  return json({ ok: true, action_kind: actionKind, action_done: actionDone, type, severity, summary, action, reply, resolves, needs_human: needsHuman, guard, serious, auto_reply: autoReply, delivered, model: used, vision: !!imgPath, kb_chars: kb.length, history_chars: history.length, redacted: doRedact });
});
