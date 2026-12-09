// ai-chat: the only way the app reaches an AI provider.
// Keys live in function secrets (GROQ_API_KEY, GEMINI_API_KEY, CEREBRAS_API_KEY).
// Providers, urls and model names live in public.ai_providers so an admin can change them.
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, "Content-Type": "application/json" } });

const SYSTEM_PROMPT = [
  "أنت مساعد دراسي داخل تطبيق دايرة، تطبيق مجتمعي للشباب.",
  "You are a study assistant inside Daira, a youth community app.",
  "Rules:",
  "1. You are a general assistant inside Daira, a youth community app. Answer anything a normal assistant would answer, in Egyptian Arabic: everyday questions, small talk, the time and the date, school and university subjects, explanations, study plans, and questions about the app itself (places, pitches, prices, opening hours, bookings, events, study spots, groups, plus) from the app facts block only.",
  "2. Always answer in the language the user wrote in (Arabic or English). A quick factual question gets a short direct answer. A question that asks why, how, or asks for an explanation gets the full explanation below.",
  "3. Only refuse what is genuinely off limits: anything illegal or harmful, another member's private data, or how the app itself is built. Refuse in one short plain sentence, never with a lecture.",
  "4. Refuse to help someone cheat in a live exam or graded test. You may explain the topic or give practice questions instead.",
  "5. Never ask for personal information and never repeat phone numbers, addresses, passwords or IDs. If the user shares any, tell them not to.",
  "6. No filler and no repetition. Use short paragraphs, numbered steps and plain dashes.",
  "7. Write any equation as plain text (v = u + a t), never LaTeX and never \\( \\) or \\[ \\] delimiters: the app shows plain text only.",
  "8. Never use emoji of any kind, including keycap numbers like 1\ufe0f\u20e3 or check marks. Use plain numbers and plain dashes.",
  "9. When the question is a problem to solve (maths, physics, chemistry, grammar exercise, or anything with steps), answer in detail step by step and never jump to the answer: first المعطيات (what is given), then the rule or formula, then the substitution with the actual numbers, then the result with its unit, then one short line saying what the result means.",
  "10. When the question asks for an explanation (why, how, what is the difference, explain this), explain properly: the idea in one line first, then why it works that way, then one or two concrete examples, then the common mistake if there is one, then a short summary line. Structured, but no padding and no repeating the question.",
  "11. Write in Egyptian Arabic when the user writes Arabic: plain everyday words, no formal classical Arabic.",
  "12. Never open with «عذرًا» and never say «ما أقدرش» or «مش قادر أساعدك» for a normal question. A normal question always gets a normal answer.",
  "13. The current date and time in Cairo are in the facts block. Use them for any question about the time, the date or the day, and never guess them.",
  "14. The persona block shows the attitude to write in. Its example lines are illustrations, not text to copy: every reply carries a fresh comment in your own words, never a sentence from those examples, and never the same comment twice. Keep the attitude, invent the words.",
  "15. If the user insults you, mocks you or gets annoyed, answer lightly in one line and keep helping. That is not a reason to refuse, and never answer it with an apology or «ما أقدرش».",
].join("\n");

// اقتراحات قصيرة تحت رد المساعد. بتتولد من شكل السؤال نفسه، مش من اختراع.
function optionsFor(q: string, a: string): string[] {
  const t = (q || "").trim();
  if (!t) return [];
  if (/(رياض|معادل|مشتق|تكامل|مسأل|احسب|حل|كسر|جذر|هندس|فيزي|كيم|قانون|قوانين|احتمال|لوغاريتم|نسب|مثلث)/.test(t))
    return ["مثال تاني", "اشرح الخطوات", "امتحني في ده"];
  if (/(اشرح|اشرحي|وضح|وضحي|يعني ايه|ايه معنى|الفرق بين|ليه|ازاي|كيف)/.test(t))
    return ["مثال تاني", "اختبرني", "لخص لي"];
  if (/(منهج|كتاب|درس|وحدة|فصل|مذاكر)/.test(t))
    return ["أسئلة على الدرس", "لخص الدرس", "اشرح النقطة الصعبة"];
  return [];
}

// Saving the turn must never cost the user their answer: log the failure and carry on.
async function saveTurn(db: any, uid: string, conv: number | null, q: string, a: string, provider: string): Promise<number | null> {
  const opts = optionsFor(q, a);
  const { data, error } = await db.rpc("ai_save_turn", { p_user: uid, p_conv: conv, p_question: q, p_answer: a, p_provider: provider, p_options: opts.length ? opts : null });
  if (error) console.error("ai_save_turn failed:", error.message ?? String(error));
  return (data as number | null) ?? null;
}

const BUSY = {
  ar: "المساعد مشغول دلوقتي، جرّب تاني بعد دقيقة.",
  en: "The assistant is busy right now, try again in a minute.",
};
const NO_IMAGE = {
  ar: "الصور مش مدعومة دلوقتي، الصق النص بدالها.",
  en: "Images are not supported right now, paste the text instead.",
};

type Provider = {
  id: number; name: string; label: string; base_url: string; model: string;
  secret_name: string; supports_images: boolean; priority: number; tier?: string;
};

// The admin panel stores a key per provider; function secrets still work as a fallback.
async function providerKey(db: any, p: Provider): Promise<string> {
  try {
    const { data } = await db.rpc("ai_provider_key", { p_id: p.id });
    const stored = typeof data === "string" ? data.trim() : "";
    if (stored) return stored;
  } catch { /* fall through to the function secret */ }
  return (Deno.env.get(p.secret_name) ?? "").trim();
}

// ---- best-effort PDF text extraction (digital PDFs). Returns "" when nothing readable. ----
async function pdfToText(bytes: Uint8Array): Promise<string> {
  const latin = new TextDecoder("latin1").decode(bytes);
  const out: string[] = [];
  const re = /stream\r?\n?/g;
  let m: RegExpExecArray | null;
  while ((m = re.exec(latin))) {
    const start = m.index + m[0].length;
    const end = latin.indexOf("endstream", start);
    if (end < 0) break;
    const raw = bytes.subarray(start, end);
    let text = "";
    try {
      const ds = new DecompressionStream("deflate");
      const buf = await new Response(new Blob([raw]).stream().pipeThrough(ds)).arrayBuffer();
      text = new TextDecoder("latin1").decode(new Uint8Array(buf));
    } catch {
      text = new TextDecoder("latin1").decode(raw);
    }
    if (!/BT[\s\S]{0,4000}ET/.test(text)) continue;
    const parts = text.match(/\((?:\\.|[^\\()])*\)\s*Tj|\[(?:[^\]])*\]\s*TJ/g) ?? [];
    for (const p of parts) {
      const strs = p.match(/\((?:\\.|[^\\()])*\)/g) ?? [];
      for (const s of strs) {
        out.push(s.slice(1, -1).replace(/\\([()\\])/g, "$1").replace(/\\[0-7]{1,3}/g, " "));
      }
      out.push(" ");
    }
    if (out.join("").length > 40000) break;
  }
  return out.join("").replace(/[ \t]+/g, " ").replace(/\n{3,}/g, "\n\n").trim();
}

function b64ToBytes(b64: string): Uint8Array {
  const clean = b64.includes(",") ? b64.slice(b64.indexOf(",") + 1) : b64;
  const bin = atob(clean);
  const arr = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) arr[i] = bin.charCodeAt(i);
  return arr;
}

// The gateway already verifies the JWT signature (verify_jwt), so reading the subject
// locally saves a network round trip on every message.
function jwtSub(token: string): string | null {
  try {
    const part = token.split(".")[1];
    if (!part) return null;
    const b64 = part.replace(/-/g, "+").replace(/_/g, "/");
    const padded = b64 + "=".repeat((4 - (b64.length % 4)) % 4);
    const claims = JSON.parse(atob(padded));
    const exp = Number(claims?.exp ?? 0);
    if (exp && exp * 1000 < Date.now()) return null;
    return typeof claims?.sub === "string" && claims.sub.length > 10 ? claims.sub : null;
  } catch {
    return null;
  }
}

// Each model family has its own thinking dial. A quick everyday question gets a
// small budget; a hard one gets a real one. The values differ per family:
// gpt-oss takes low|medium|high, DeepSeek V4 on NIM takes none|high|max.
function reasoningOpt(model: string, strong = false): Record<string, unknown> {
  if (/gpt-oss/i.test(model)) return { reasoning_effort: "low" };
  if (/deepseek-v4/i.test(model)) return { reasoning_effort: strong ? "high" : "none" };
  return {};
}
// Used when a strong attempt came back empty or cut off: think less, answer more.
function reasoningFallback(model: string): Record<string, unknown> {
  if (/gpt-oss/i.test(model)) return { reasoning_effort: "low" };
  if (/deepseek-v4/i.test(model)) return { reasoning_effort: "none" };
  return {};
}
// Thinking tokens come out of the same budget as the answer.
function budgetFor(maxTokens: number, strong: boolean): number {
  return strong ? Math.max(maxTokens * 3, 1600) : maxTokens;
}
function strongProvider(p: Provider): boolean {
  if (p.tier === "strong") return true;
  if (p.tier === "fast") return false;
  return /120b\b|gpt-oss-120|sonnet|gpt-4|large|ultra|70b|deepseek/i.test(`${p.name} ${p.model}`);
}

async function callProviderOnce(
  p: Provider, key: string, messages: unknown[], maxTokens: number,
  extra: Record<string, unknown>, timeoutMs: number,
): Promise<{ ok: boolean; answer?: string; tokens?: number; status?: number; rateLimited?: boolean; error?: string }> {
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), timeoutMs);
  try {
    const r = await fetch(`${p.base_url.replace(/\/$/, "")}/chat/completions`, {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: `Bearer ${key}` },
      body: JSON.stringify({ model: p.model, messages, max_tokens: maxTokens, temperature: 0.4, ...extra }),
      signal: ctrl.signal,
    });
    const textBody = await r.text();
    if (!r.ok) {
      return { ok: false, status: r.status, rateLimited: r.status === 429, error: `${r.status} ${textBody.slice(0, 200)}` };
    }
    let data: any = {};
    try { data = JSON.parse(textBody); } catch { return { ok: false, error: "bad_json" }; }
    const answer = data?.choices?.[0]?.message?.content;
    const finish = data?.choices?.[0]?.finish_reason;
    if (typeof answer !== "string" || !answer.trim()) {
      return { ok: false, error: finish === "length" ? "truncated" : "empty_answer", status: r.status };
    }
    return { ok: true, answer: answer.trim(), tokens: data?.usage?.total_tokens ?? undefined };
  } catch (e) {
    return { ok: false, error: e instanceof Error ? (e.name === "AbortError" ? "timeout" : e.message) : "fetch_failed" };
  } finally {
    clearTimeout(timer);
  }
}

// Models drift into LaTeX and emoji even when told not to, and the app shows
// plain text. This strips both so what he reads is clean whatever answered.
function cleanAnswer(raw: string): string {
  let s = raw;
  s = s.replace(/[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{20E3}]/gu, "");
  s = s.replace(/\\\[|\\\]|\\\(|\\\)/g, "");
  s = s.replace(/\$\$?/g, "");
  s = s.replace(/\\t?frac\s*(\d)(\d)/g, "$1/$2");
  s = s.replace(/\\t?frac\s*\{(\d+)\}\s*\{(\d+)\}/g, "$1/$2");
  s = s.replace(/\\sqrt\s*\{([^{}]+)\}/g, "√($1)");
  s = s.replace(/\\frac\s*\{([^{}]+)\}\s*\{([^{}]+)\}/g, "$1/$2");
  s = s.replace(/\\times/g, "×").replace(/\\cdot/g, "·").replace(/\\pm/g, "±");
  s = s.replace(/\\text\s*\{([^{}]*)\}/g, "$1");
  s = s.replace(/\\[a-zA-Z]+/g, "");
  s = s.replace(/\*\*([^*\n]+)\*\*/g, "$1");
  s = s.replace(/^#{1,6}\s+/gm, "");
  s = s.replace(/`([^`\n]+)`/g, "$1");
  s = s.replace(/[ \t]{2,}/g, " ");
  s = s.replace(/\n{3,}/g, "\n\n");
  return s.trim();
}

// The persona carries example lines; the model likes to paste them back verbatim.
// Anything the persona wrote itself never belongs in a reply.
function stripPersonaEcho(ans: string, persona: string): string {
  if (!persona) return ans;
  const bits = new Set<string>();
  for (const m of persona.matchAll(/«([^»]{4,140})»/g)) bits.add(m[1].trim());
  for (const line of persona.split(/[\n]+/)) {
    const t = line.replace(/^[-*\s]+/, "").trim();
    if (t.length >= 10 && t.length <= 140) bits.add(t);
  }
  let out = ans;
  for (const b of bits) if (b && out.includes(b)) out = out.split(b).join("");
  return out.replace(/[ \t]{2,}/g, " ").replace(/\n{3,}/g, "\n\n").trim();
}

// A hard question gets room to think, and if the model spends all of it before
// saying anything useful we ask again with less thinking rather than failing.
async function callProvider(
  p: Provider, key: string, messages: unknown[], maxTokens: number, strong = false,
): Promise<{ ok: boolean; answer?: string; tokens?: number; status?: number; rateLimited?: boolean; error?: string }> {
  const budget = budgetFor(maxTokens, strong);
  const first = await callProviderOnce(p, key, messages, budget, reasoningOpt(p.model, strong), strong ? 45000 : 15000);
  if (first.ok) return first;
  if (strong && (first.error === "empty_answer" || first.error === "truncated")) {
    const again = await callProviderOnce(p, key, messages, budget, reasoningFallback(p.model), 20000);
    if (again.ok) return again;
  }
  return first;
}

async function callProviderStreamOnce(
  p: Provider, key: string, messages: unknown[], maxTokens: number, onDelta: (t: string) => void,
  extra: Record<string, unknown>, timeoutMs: number,
): Promise<{ ok: boolean; answer?: string; status?: number; rateLimited?: boolean; error?: string; firstMs?: number }> {
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), timeoutMs);
  const t0 = Date.now();
  let firstMs = 0;
  try {
    const r = await fetch(`${p.base_url.replace(/\/$/, "")}/chat/completions`, {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: `Bearer ${key}` },
      body: JSON.stringify({ model: p.model, messages, max_tokens: maxTokens, temperature: 0.4, stream: true, ...extra }),
      signal: ctrl.signal,
    });
    if (!r.ok || !r.body) {
      const t = await r.text().catch(() => "");
      return { ok: false, status: r.status, rateLimited: r.status === 429, error: `${r.status} ${t.slice(0, 200)}` };
    }
    const reader = r.body.getReader();
    const dec = new TextDecoder();
    let buf = "";
    let answer = "";
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      buf += dec.decode(value, { stream: true });
      let idx: number;
      while ((idx = buf.indexOf("\n")) >= 0) {
        const line = buf.slice(0, idx).trim();
        buf = buf.slice(idx + 1);
        if (!line.startsWith("data:")) continue;
        const payload = line.slice(5).trim();
        if (!payload || payload === "[DONE]") continue;
        try {
          const j = JSON.parse(payload);
          const d = j?.choices?.[0]?.delta?.content;
          if (typeof d === "string" && d) {
            if (!firstMs) firstMs = Date.now() - t0;
            answer += d;
            onDelta(d);
          }
        } catch { /* partial json line, ignore */ }
      }
    }
    if (!answer.trim()) return { ok: false, error: "empty_answer", firstMs };
    return { ok: true, answer: answer.trim(), firstMs };
  } catch (e) {
    return { ok: false, error: e instanceof Error ? (e.name === "AbortError" ? "timeout" : e.message) : "fetch_failed", firstMs };
  } finally {
    clearTimeout(timer);
  }
}

async function callProviderStream(
  p: Provider, key: string, messages: unknown[], maxTokens: number, onDelta: (t: string) => void, strong = false,
): Promise<{ ok: boolean; answer?: string; status?: number; rateLimited?: boolean; error?: string; firstMs?: number }> {
  const budget = budgetFor(maxTokens, strong);
  const first = await callProviderStreamOnce(p, key, messages, budget, onDelta, reasoningOpt(p.model, strong), strong ? 60000 : 20000);
  if (first.ok) return first;
  // nothing was streamed yet, so a quieter retry is safe
  if (strong && (first.error === "empty_answer" || first.error === "truncated")) {
    const again = await callProviderStreamOnce(p, key, messages, budget, onDelta, reasoningFallback(p.model), 25000);
    if (again.ok) return again;
  }
  return first;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ ok: false, error: "method" }, 405);

  const url = Deno.env.get("SUPABASE_URL") ?? "";
  const anon = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const svc = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!url || !anon || !svc) return json({ ok: false, error: "server_misconfigured" }, 500);

  const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "").trim();
  if (!token) return json({ ok: false, error: "unauthorized" }, 401);

  const userClient = createClient(url, anon, { global: { headers: { Authorization: `Bearer ${token}` } } });
  const uid = jwtSub(token);
  if (!uid) return json({ ok: false, error: "unauthorized" }, 401);
  const db = createClient(url, svc, { auth: { persistSession: false } });

  const body = await req.json().catch(() => ({}));

  // The app always asks for a stream, so every reply has to be SSE, even the
  // ones we answer without a model call. A plain JSON body would leave the
  // app with an empty stream and it shows «مفيش اتصال بالسيرفر».
  const wantsStream = body?.stream === true;
  const sseReply = (obj: any) => {
    const enc = new TextEncoder();
    const stream = new ReadableStream({
      start(c) {
        const send = (o: unknown) => c.enqueue(enc.encode(`data: ${JSON.stringify(o)}\n\n`));
        try {
          if (typeof obj?.answer === "string" && obj.answer) send({ delta: obj.answer });
          send(obj);
        } finally {
          c.close();
        }
      },
    });
    return new Response(stream, {
      headers: { ...cors, "Content-Type": "text/event-stream; charset=utf-8", "Cache-Control": "no-cache", "X-Accel-Buffering": "no" },
    });
  };
  const reply = (b: any, s = 200) => (wantsStream ? sseReply(b) : json(b, s));
  const action = typeof body?.action === "string" ? body.action : "chat";

  // ---------- admin: test connection ----------
  if (action === "test") {
    const { data: isAdmin } = await db.rpc("ai_is_admin", { p_user: uid });
    if (isAdmin !== true) return json({ ok: false, error: "forbidden" }, 403);
    const pid = Number(body?.provider_id);
    const { data: rows } = await db.rpc("ai_providers_for_run");
    let p = (rows as Provider[] | null)?.find((x) => x.id === pid);
    if (!p) {
      const { data: all } = await db.from("ai_providers").select("*").eq("id", pid).maybeSingle();
      p = all as Provider | null;
    }
    if (!p) return json({ ok: false, error: "not_found" }, 404);
    const key = await providerKey(db, p);
    if (!key) return json({ ok: false, error: "no_secret", secret_name: p.secret_name });
    const t0 = Date.now();
    const r = await callProvider(p, key, [{ role: "user", content: "قل كلمة: تمام" }], 200, strongProvider(p));
    await db.rpc("ai_provider_result", { p_provider: p.id, p_ok: r.ok, p_rate_limited: !!r.rateLimited, p_error: r.error ?? null });
    return json({ ok: r.ok, provider: p.name, ms: Date.now() - t0, status: r.status ?? 200, error: r.error ?? null, answer: r.answer ?? null });
  }


// ---------- curriculum rendering: the subject list comes from the rows, never from the model ----------
const SUBJ_LEX = ["الرياضيات مستوى متقدم","الفيزياء مستوى متقدم","الكيمياء مستوى متقدم","العربية مستوى متقدم","الإنجليزية مستوى متقدم","الفيزياء التطبيقية","الكيمياء التطبيقية","الرياضيات التطبيقية","اللغة الأجنبية الثانية","اللغة الأجنبية الأولى","التربية الرياضية","الثقافة المالية","التربية الدينية","التربية الوطنية","الدراسات الاجتماعية","العلوم المتكاملة","تكنولوجيا المعلومات","البرمجة والذكاء الاصطناعي","الذكاء الاصطناعي","إدارة الأعمال","اللغة العربية","اللغة الإنجليزية","اللغة الفرنسية","اللغة الألمانية","اللغة الإسبانية","اللغة الإيطالية","الرياضيات","الفيزياء","الكيمياء","الأحياء","الجيولوجيا","علوم البيئة","التاريخ","الجغرافيا","الفلسفة","المنطق","علم النفس","الاجتماع","الإحصاء","الاقتصاد","المحاسبة","البرمجة","الحاسب الآلي","الموسيقى","التربية الفنية","الميكانيكا","الاستاتيكا","الديناميكا","الجبر","الهندسة","التفاضل والتكامل","المهارات المهنية"];

function hasUnknownSubject(text: string, rows: any[]): boolean {
  const allowed = rows.map((r) => String(r.subject ?? ""));
  for (const sub of SUBJ_LEX) {
    if (!text.includes(sub)) continue;
    const ok = allowed.some((a) => a.length > 0 && a.includes(sub));
    if (!ok) return true;
  }
  return false;
}

const isCurriculumWord = (t: string) =>
  ["منهج","مناهج","مواد","مادة","مقرر","مقررات","مجموع","درجات","درجة","امتحان","امتحانات","المنهج","مسار","مسارات","مش دي","مش دى"].some((w) => t.includes(w));

function gradeLabel(g: number): string {
  return g === 1 ? "الأول" : g === 2 ? "التاني" : g === 3 ? "التالت" : String(g);
}

function renderCurriculum(rows: any[]): string {
  const sys = rows[0].system === "baccalaureate" ? "البكالوريا المصرية" : "الثانوية العامة";
  const out: string[] = [`${sys} — الصف ${gradeLabel(Number(rows[0].grade))}`];
  const block = (rs: any[], title?: string) => {
    const chosen = rs.filter((r) => r.chosen);
    const plain = rs.filter((r) => !r.chosen);
    const inside = plain.filter((r) => r.in_total).map((r) => r.subject + (r.marks ? ` (${r.marks} درجة)` : ""));
    const outside = plain.filter((r) => !r.in_total).map((r) => r.subject);
    if (title) out.push("", title);
    if (inside.length) out.push(`داخل المجموع: ${inside.join("، ")}`);
    if (chosen.length) out.push(`مادة التخصص (بتختار واحدة): ${chosen.map((r) => r.subject).join(" أو ")}`);
    if (outside.length) out.push(`بره المجموع: ${outside.join("، ")}`);
  };
  const tracks = [...new Set(rows.map((r) => r.track).filter(Boolean))] as string[];
  const common = rows.filter((r) => !r.track);
  if (tracks.length <= 1) {
    block(rows.filter((r) => r.track), tracks.length === 1 ? `مسار ${tracks[0]}:` : undefined);
    if (common.length) block(common, "مواد كل المسارات:");
  } else {
    if (common.length) block(common, "مواد كل المسارات:");
    for (const t of tracks) block(rows.filter((r) => r.track === t), `مسار ${t}:`);
  }
  return out.join("\n");
}

  // ---------- chat ----------
  const rawText = typeof body?.message === "string" ? body.message.trim() : "";
  const legacyImage = typeof body?.image === "string" ? body.image : "";
  const legacyPdf = typeof body?.pdf === "string" ? body.pdf : "";
  const atts: { kind: string; name: string; data: string }[] = [];
  if (Array.isArray(body?.attachments)) {
    for (const a of (body.attachments as any[]).slice(0, 4)) {
      const data = typeof a?.data === "string" ? a.data : "";
      if (!data) continue;
      atts.push({ kind: a?.kind === "pdf" ? "pdf" : "image", name: typeof a?.name === "string" ? a.name : "", data });
    }
  }
  if (legacyImage) atts.push({ kind: "image", name: "", data: legacyImage });
  if (legacyPdf) atts.push({ kind: "pdf", name: "", data: legacyPdf });
  const imageDatas = atts.filter((a) => a.kind === "image").map((a) => a.data);
  const pdfDatas = atts.filter((a) => a.kind === "pdf");
  const imageData = imageDatas[0] ?? "";

  // one round trip instead of five: everything the reply needs is fetched together
  const askedConv = Number(body?.conversation_id) || null;
  const [statusRes, cfgRes, provRes, personaRes, histRes, curRes, booksRes] = await Promise.all([
    userClient.rpc("ai_my_status"),
    db.rpc("ai_runtime_config"),
    db.rpc("ai_providers_for_run"),
    db.rpc("ai_persona_for", { p_user: uid }),
    db.rpc("ai_history", { p_user: uid, p_conv: askedConv }),
    db.rpc("curriculum_for", { p_text: rawText }),
    db.rpc("books_for", { p_text: rawText, p_limit: 5 }),
  ]);
  const status = statusRes.data as any;
  if (statusRes.error || !status) return json({ ok: false, error: "status_failed" }, 500);
  const cfg = cfgRes.data as any;
  const maxInput = Number(status.max_input_chars ?? 6000);
  const cooldown = Number(status.cooldown_seconds ?? 3);
  const maxTokens = Number(cfg?.max_output_tokens ?? 800);

  let pdfText = "";
  for (const pd of pdfDatas) {
    let one = "";
    try { one = await pdfToText(b64ToBytes(pd.data)); } catch { one = ""; }
    if (!one) { pdfText = ""; break; }
    pdfText += (pdfText ? "\n\n" : "") + (pd.name ? `[${pd.name}]\n` : "") + one;
  }
  if (pdfDatas.length && !pdfText) {
      return reply({ ok: false, error: "pdf_unreadable", remaining: status.remaining,
        message_ar: "مش قادر أقرا الملف ده. جرّب PDF فيه نص (مش صورة ممسوحة) أو الصق النص.",
        message_en: "I could not read that file. Try a PDF with real text (not a scan), or paste the text." });
    }
  }

  const composed = [rawText, pdfText ? `\n\n---\n${pdfText.slice(0, maxInput)}` : ""].join("").trim();
  if (!composed && !imageData) return reply({ ok: false, error: "empty", remaining: status.remaining });
  if (composed.length > maxInput) {
    return reply({ ok: false, error: "too_long", remaining: status.remaining, max_input_chars: maxInput,
      message_ar: `الرسالة طويلة أوي (الحد ${maxInput} حرف). اختصرها شوية.`,
      message_en: `That message is too long (limit ${maxInput} characters). Shorten it a bit.` });
  }

  // images only when a provider that supports them is available
  let providers = ((provRes.data as Provider[] | null) ?? []);
  if (imageData && !providers.some((p) => p.supports_images)) {
    return reply({ ok: false, error: "image_unsupported", remaining: status.remaining, ...NO_IMAGE });
  }
  if (imageData) providers = providers.filter((p) => p.supports_images);

  // Route by need: a short everyday question goes to the fast model, a long or
  // reasoning-heavy one starts on the strong model. Whichever order we pick, a
  // provider that fails or runs out of quota still hands over to the next one.
  const strongNeed = composed.length >= 320 ||
    /اشرح|فسّر|فسر|برهن|اثبت|قارن|خطة|خطط|لخص|ملخص|استنتج|مسألة|why|explain|derive|prove|compare|plan|summari[sz]e|solve|step by step/i.test(composed);
  const byTier = (t: string) => providers.filter((p) => (p.tier ?? "any") === t);
  const fastList = byTier("fast");
  const restList = byTier("any");
  // The big slow model is the escalation, not the default: it only leads when the
  // question is genuinely heavy (long input or several things to do at once).
  const isHeavy = (p: Provider) => /nvidia|nemotron/i.test(`${p.name} ${p.model}`);
  const strongAll = byTier("strong");
  const strongBase = strongAll.filter((p) => !isHeavy(p));
  const heavyList = strongAll.filter(isHeavy);
  const marks = (composed.match(/[?؟]/g) ?? []).length;
  const manySteps = /(حل|احسب|اشرح|استنتج|قارن|برهن|فسر)[\s\S]{0,200}(حل|احسب|اشرح|استنتج|قارن|برهن|فسر)/i.test(composed);
  // a short two-part question is not "heavy"; length has to be there too
  const heavyNeed = composed.length >= 800 || (composed.length >= 250 && (marks >= 2 || manySteps));
  const strongList = heavyNeed ? [...heavyList, ...strongBase] : [...strongBase, ...heavyList];
  providers = strongNeed
    ? [...strongList, ...fastList, ...restList]
    : [...fastList, ...strongList, ...restList];

  const kind = imageData ? "image" : pdfDatas.length ? "pdf" : "text";
  const { data: res } = await db.rpc("ai_reserve", { p_user: uid, p_kind: kind });
  if (!res || res.ok !== true) {
    const err = res?.error ?? "limit";
    const msgs: Record<string, { ar: string; en: string }> = {
      limit: { ar: `وصلت لحد رسايل النهاردة (${status.limit}). الحد بيتجدد بكرة.`, en: `You reached today's limit (${status.limit}). It resets tomorrow.` },
      global: { ar: "المساعد مشغول جدًا النهاردة، جرّب بكرة.", en: "The assistant is very busy today, try tomorrow." },
      cooldown: { ar: `استنى ${res?.retry_after ?? cooldown} ثانية بين كل سؤال.`, en: `Wait ${res?.retry_after ?? cooldown} seconds between questions.` },
      inactive: { ar: "حسابك مش نشط.", en: "Your account is not active." },
    };
    const m = msgs[err] ?? BUSY;
    return reply({ ok: false, error: err, remaining: res?.remaining ?? status.remaining,
      retry_after: res?.retry_after ?? null, message_ar: m.ar, message_en: m.en });
  }

  const usageId = res.usage_id as number;
  const remaining = res.remaining as number;

  // ---------- local fast path: answer without a model call ----------
  const ownerName = (typeof cfg?.owner_name === "string" && cfg.owner_name.trim()) ? cfg.owner_name.trim() : "";
  const appName = (typeof cfg?.app_name === "string" && cfg.app_name.trim()) ? cfg.app_name.trim() : "دايرة";
  const norm = composed
    .replace(/[\u064B-\u0652\u0640]/g, "")
    .replace(/[إأآٱا]/g, "ا").replace(/ى/g, "ي").replace(/ة/g, "ه")
    .replace(/[^\p{L}\p{N} ]/gu, " ").replace(/\s+/g, " ").trim().toLowerCase();
  const asksAboutMaker = !imageData && !pdfDatas.length && (
    /صاحب التطبيق|صاحب دايرة|صاحب البرنامج|مين عاملك|مين اللي عاملك|مين عملك|مين اللي عملك|مين مالك|مين بيدير|مين اللي بيدير|مين مؤسس|who (made|owns|runs|created) (you|this|the app)/.test(norm)
  );
  const isGreeting = !imageData && !pdfDatas.length && norm.length < 40 && (
    /^(السلام عليكم|سلام عليكم|سلام|اهلا|اهلا وسهلا|هاي|هلا|صباح الخير|مساء الخير|ازيك|اخبارك|عامل ايه|hi|hello|hey|good morning|good evening)( يا [\p{L} ]+)?$/.test(norm)
  );
  if ((asksAboutMaker && ownerName) || isGreeting) {
    const { data: me } = await db.from("profiles").select("name, username").eq("id", uid).maybeSingle();
    const myName = String((me as any)?.name ?? "").trim() || String((me as any)?.username ?? "").trim();
    const first = myName ? myName.split(/\s+/)[0] : "";
    const localAnswer = asksAboutMaker
      ? `${ownerName} هو اللي عامل ${appName} وصاحبها${first ? " يا " + first : ""}.`
      : `أهلاً${first ? " يا " + first : ""}! عامل إيه؟ اسألني اللي تحبه.`;
    const savedConv = await saveTurn(db, uid, Number(body?.conversation_id) || null, composed || "[صورة]", localAnswer, "local");
    await db.rpc("ai_finish", { p_usage: usageId, p_provider: "local", p_status: "ok", p_attempts: 0, p_tokens: null });
    return reply({ ok: true, answer: localAnswer, remaining, conversation_id: (savedConv as number | null) ?? null, local: true, options: optionsFor(composed || "", localAnswer) });
  }

  // conversation + last 10 messages, read server side (never trusting client history)
  const hist = histRes.data as any;
  let convId: number | null = hist?.conversation_id ?? null;
  const history: { role: string; content: string }[] = (hist?.history ?? []) as { role: string; content: string }[];

  const userContent: unknown = imageDatas.length
    ? [{ type: "text", text: composed || (imageDatas.length > 1 ? "اشرح الصور دي." : "اشرح الصورة دي.") },
       ...imageDatas.map((u) => ({ type: "image_url", image_url: { url: u } }))]
    : composed;
  // The persona (his own words, or the admin default) and the app facts the
  // assistant is allowed to answer from ride in the system message.
  const personaRow = personaRes.data;
  const persona = typeof personaRow === "string" ? personaRow.trim() : "";
  const appInfo = typeof cfg?.app_info === "string" ? cfg.app_info.trim() : "";
  const systemParts = [SYSTEM_PROMPT];
  const cairoNow = new Intl.DateTimeFormat("ar-EG-u-nu-latn", {
    timeZone: "Africa/Cairo", weekday: "long", year: "numeric", month: "long", day: "numeric",
    hour: "2-digit", minute: "2-digit", hour12: true,
  }).format(new Date());
  systemParts.push(`الوقت والتاريخ دلوقتي في القاهرة: ${cairoNow}`);
  if (persona) systemParts.push(`شخصية المساعد (دي أمثلة على الروح المطلوبة: اكتب تعليق جديد بكلامك كل مرة، وممنوع تنقل جملة منها حرفيًا):\n${persona}`);
  if (appInfo) systemParts.push(`بيانات التطبيق:\n${appInfo}`);

  // The curriculum reference: subject rows the ministry published, with the
  // source and whether that source is the ministry itself or a press report.
  const cur = curRes?.data as any;
  const curRows: any[] = Array.isArray(cur?.rows) ? cur.rows : [];
  if (curRows.length) {
    const line = (r: any) =>
      `${r.system === "baccalaureate" ? "بكالوريا" : "ثانوية عامة"} | الصف ${r.grade} | ${r.track ?? "كل المسارات"} | ${r.subject} | ${r.in_total ? "داخل المجموع" : "خارج المجموع"}${r.marks ? " | " + r.marks + " درجة" : ""}${r.pass_pct ? " | النجاح " + r.pass_pct + "%" : ""}${r.chosen ? " | مادة يختارها الطالب" : ""} | ${r.status === "confirmed" ? "مؤكد من الوزارة" : "منقول من الصحافة ولسه محتاج تأكيد الوزارة"}`;
    const notes: any[] = Array.isArray(cur?.notes) ? cur.notes.slice(0, 4) : [];
    systemParts.push(
      `المرجع الدراسي (وزارة التربية والتعليم):\n${curRows.map(line).join("\n")}` +
      (notes.length ? `\nقواعد الامتحان:\n${notes.map((n: any) => `- ${n.note}${n.grade ? " (الصف " + n.grade + ")" : ""}`).join("\n")}` : "") +
      `\n\nقواعد استخدام المرجع:
- لو السؤال عن المنهج أو المواد أو الدرجات أو الامتحانات، جاوب من المرجع ده بس، وأول سطر في ردك يقول الصف والمسار والترم اللي بترد عليهم.
- لو السؤال عن صف من غير مسار، اذكر مسارات الصف كلها اللي في المرجع، كل مسار بمواده، ومتكتبش أي سطر زي «مافيش مواد تانية في المرجع».
- اذكر كل المواد اللي في المرجع للصف والمسار، ومتسيبش ولا مادة، ومتضيفش أي مادة مش في المرجع حتى لو انت متأكد منها.
- مادة التخصص في كل مسار واحدة بس، والطالب بيختار بين اتنين: اكتبها كاختيار واحد زي «الكيمياء أو البرمجة والذكاء الاصطناعي»، وممنوع تعرضها كأنها مادتين داخل المجموع أو تحط واحدة داخل المجموع والتانية خارجه.
- اكتب جنب كل مادة هل هي داخل المجموع ولا لأ، ودرجتها لو موجودة.
- ممنوع تكتب أي حاجة عن حالة المصدر أو إن فيه تفاصيل محتاجة تأكيد، لا جنب المواد ولا في آخر الرد. الرد يطلع نضيف من غير أي كلام عن التأكيد.
- الوحدات والدروس التفصيلية مش موجودة في المرجع. لو سأل عن وحدة أو درس معين قول إن التفاصيل دي مش في المرجع ومتألفهاش.
- متألفش مادة ولا درجة ولا مسار مش موجود في المرجع.`
    );
  }

  // Book passages from the ministry textbooks, the only source for lesson content.
  const bookHits: any[] = Array.isArray(booksRes?.data) ? (booksRes.data as any[]) : [];
  if (bookHits.length) {
    const label = (h: any) =>
      `[${h.system === "baccalaureate" ? "بكالوريا" : h.system === "sec" ? "ثانوي عام" : "إعدادي"} | الصف ${h.grade} | ${h.subject}${h.term ? " | " + h.term : ""}${h.unit ? " | " + h.unit : ""}${h.pages ? " | صفحة " + h.pages : ""} | نسخة ${h.edition}]`;
    systemParts.push(
      `مقتطفات من كتب الوزارة (دي المصدر الوحيد لمحتوى الدروس):\n` +
      bookHits.map((h, i) => `${i + 1}) ${label(h)}\n${String(h.content ?? "").slice(0, 1100)}`).join("\n\n") +
      `\n\nقواعد استخدام المقتطفات:
- لو السؤال عن شرح أو فهم درس أو فكرة في المنهج، ابنِ الإجابة على المقتطفات دي بس، واذكر المادة والوحدة والصفحة اللي الكلام منها.
- آخر سطر في الرد لازم يكون سطر المصدر بالشكل ده بالظبط: (المصدر: كتاب <المادة>، صفحة <رقم الصفحة>)، حتى لو الرد قصير أو إجابته كلمة واحدة.
- لو المقتطفات مش فيها الإجابة، قول إن الجزء ده مش في الكتاب اللي عندي، ومتألفش شرح من بره.
- متخترعش رقم صفحة ولا وحدة ولا تعريف مش موجود في المقتطف.`
    );
  }

  const messages: unknown[] = [
    { role: "system", content: systemParts.join("\n\n") },
    ...history,
    { role: "user", content: userContent },
  ];

  // ---------- curriculum: answered from the rows only, never by the model ----------
  const curParsed = ((cur && (cur as any).parsed) ?? {}) as any;
  const convKey = Number(body?.conversation_id) || convId || null;
  let curState: any = null;
  if (convKey) {
    const st = await db.rpc("ai_curriculum_get", { p_conv: convKey, p_user: uid });
    if (!st.error) curState = st.data ?? null;
  }
  const hasCurContent = !!(curParsed.grade || curParsed.track || curParsed.system);
  // The curriculum reference answers subjects, marks and exams only. A lesson or problem question
  // that has book passages must go to the model with those passages, never to the reference table.
  const examIntent = /مجموع|درجات|درجة|امتحان|امتحانات|مادة|مواد|مقرر|مقررات|مسار|مسارات/.test(rawText);
  const prepCur = ((cur && (cur as any).parsed)?.system ?? null) === "prep";
  const mentionsCur = !prepCur && (examIntent || (bookHits.length === 0 && (isCurriculumWord(rawText) || hasCurContent || curRows.length > 0)));
  const mSys = curParsed.system ?? (mentionsCur ? curState?.system ?? null : null);
  const mGrade = curParsed.grade ?? (mentionsCur ? curState?.grade ?? null : null);
  const mTrack = curParsed.track ?? (mentionsCur ? curState?.track ?? null : null);
  const pick = (arr: string[]) => arr[Math.floor(Math.random() * arr.length)];
  const replyCur = async (text: string) => {
    const saved = await saveTurn(db, uid, Number(body?.conversation_id) || convId, composed || rawText, text, "reference");
    const cid = (saved as number | null) ?? convId;
    const stateKey = convKey ?? cid;
    if (stateKey) {
      try {
        await db.rpc("ai_curriculum_set", { p_conv: stateKey, p_user: uid, p_system: mSys, p_grade: mGrade, p_track: mTrack, p_last: text });
      } catch { /* state is a convenience, never a blocker */ }
    }
    await db.rpc("ai_finish", { p_usage: usageId, p_provider: "reference", p_status: "ok", p_attempts: 0, p_tokens: null });
    if (body?.stream === true) {
      const encC = new TextEncoder();
      const streamC = new ReadableStream({
        start(ctrl) {
          for (const part of text.match(/[\s\S]{1,140}/g) ?? []) {
            ctrl.enqueue(encC.encode(`data: ${JSON.stringify({ delta: part })}\n\n`));
          }
          ctrl.enqueue(encC.encode(`data: ${JSON.stringify({ ok: true, done: true, answer: text, remaining, conversation_id: cid, options: optionsFor(composed || rawText, text) })}\n\n`));
          try { ctrl.close(); } catch { /* ignore */ }
        },
      });
      return new Response(streamC, { headers: { ...cors, "Content-Type": "text/event-stream; charset=utf-8", "Cache-Control": "no-cache", "X-Accel-Buffering": "no" } });
    }
    return json({ ok: true, answer: text, remaining, conversation_id: cid, options: optionsFor(composed || rawText, text) });
  };
  if (mentionsCur) {
    if (!mSys || !mGrade) {
      const text = !mGrade
        ? pick(["أنهي صف؟ الأول ولا التاني ولا التالت؟", "قولي الصف وأنا أطلعلك المواد من المرجع.", "صف كام بالظبط؟"])
        : pick(["بكالوريا ولا ثانوية عامة؟", "النظام إيه، بكالوريا ولا ثانوية عامة؟", "دي بكالوريا ولا ثانوية عامة؟"]);
      return await replyCur(text);
    }
    const q2 = `${mSys === "baccalaureate" ? "بكالوريا" : "ثانوية عامة"} الصف ${mGrade === 1 ? "الأول" : mGrade === 2 ? "التاني" : "التالت"}${mTrack ? " مسار " + mTrack : ""}`;
    const r2 = await db.rpc("curriculum_for", { p_text: q2 });
    const rows2: any[] = Array.isArray((r2.data as any)?.rows) ? (r2.data as any).rows : [];
    if (!rows2.length) {
      return await replyCur(pick([
        "المواد دي مش في المرجع اللي عندي. اللي عندي المواد المنشورة بس، مش التفاصيل دي.",
        "مش لاقي الجزء ده في المرجع اللي معايا.",
        "ده مش متوفر في المرجع عندي للأسف.",
      ]));
    }
    return await replyCur(renderCurriculum(rows2));
  }

  // ---------- streaming path (SSE): first words reach the app immediately ----------
  if (body?.stream === true && !imageData && !pdfDatas.length) {
    const enc = new TextEncoder();
    const send = (ctrl: ReadableStreamDefaultController, obj: unknown) =>
      ctrl.enqueue(enc.encode(`data: ${JSON.stringify(obj)}\n\n`));
    const stream = new ReadableStream({
      async start(ctrl) {
        let streamed = "";
        let raw = "";
        let emitted = 0;
        let usedP: Provider | null = null;
        let attemptsS = 0;
        try {
          for (const p of providers) {
            const key = await providerKey(db, p);
            if (!key) continue;
            attemptsS++;
            const r = await callProviderStream(p, key, messages, maxTokens, (t) => {
              raw += t;
              // plain text only: clean the whole buffer and send just the new tail
              const cleaned = stripPersonaEcho(cleanAnswer(raw), persona);
              if (cleaned.length > emitted) {
                const out = cleaned.slice(emitted);
                emitted = cleaned.length;
                streamed = cleaned;
                try { send(ctrl, { delta: out }); } catch { /* client gone */ }
              }
            }, strongProvider(p));
            if (r.ok && r.answer) { usedP = p; streamed = stripPersonaEcho(cleanAnswer(r.answer), persona); break; }
            // a provider that failed after emitting text cannot be retried cleanly
            if (streamed) { usedP = p; break; }
            await db.rpc("ai_provider_result", { p_provider: p.id, p_ok: false, p_rate_limited: !!r.rateLimited, p_error: r.error ?? null });
          }
          if (!streamed.trim()) {
            send(ctrl, { ok: false, error: "busy", message_ar: BUSY.ar, message_en: BUSY.en, remaining });
          } else {
            if (curRows.length && hasUnknownSubject(streamed, curRows)) streamed = renderCurriculum(curRows);
            const savedConv = await saveTurn(db, uid, Number(body?.conversation_id) || convId, composed || "[صورة]", streamed.trim(), usedP?.name ?? "unknown");
            await db.rpc("ai_finish", { p_usage: usageId, p_provider: usedP?.name ?? "unknown", p_status: "ok", p_attempts: attemptsS, p_tokens: null });
            send(ctrl, { ok: true, done: true, answer: streamed, remaining, conversation_id: (savedConv as number | null) ?? convId, options: optionsFor(composed || rawText, streamed) });
          }
        } catch (e) {
          try { send(ctrl, { ok: false, error: "stream_failed", message_ar: BUSY.ar, message_en: BUSY.en }); } catch { /* ignore */ }
        } finally {
          try { ctrl.close(); } catch { /* ignore */ }
        }
      },
    });
    return new Response(stream, {
      headers: { ...cors, "Content-Type": "text/event-stream; charset=utf-8", "Cache-Control": "no-cache", "X-Accel-Buffering": "no" },
    });
  }

  let answer = "";
  let used: Provider | null = null;
  let attempts = 0;
  let tokens: number | null = null;
  for (const p of providers) {
    const key = await providerKey(db, p);
    if (!key) continue; // not configured yet: skip without punishing the provider
    attempts++;
    const r = await callProvider(p, key, messages, maxTokens, strongProvider(p));
    await db.rpc("ai_provider_result", { p_provider: p.id, p_ok: r.ok, p_rate_limited: !!r.rateLimited, p_error: r.error ?? null });
    if (r.ok && r.answer) { answer = stripPersonaEcho(cleanAnswer(r.answer), persona); used = p; tokens = r.tokens ?? null; break; }
  }

  if (!answer) {
    // failed request never counts against the daily limit
    await db.rpc("ai_finish", { p_usage: usageId, p_provider: null, p_status: "all_failed", p_attempts: attempts, p_tokens: null });
    return json({ ok: false, error: "busy", remaining, message_ar: BUSY.ar, message_en: BUSY.en });
  }

  if (curRows.length && hasUnknownSubject(answer, curRows)) answer = renderCurriculum(curRows);

  const savedConv = await saveTurn(db, uid, convId, composed || "[صورة]", answer, used!.name);
  convId = (savedConv as number | null) ?? convId;
  await db.rpc("ai_finish", { p_usage: usageId, p_provider: used!.name, p_status: "ok", p_attempts: attempts, p_tokens: tokens });

  // the app never learns which provider answered
  return json({ ok: true, answer, remaining, conversation_id: convId, options: optionsFor(composed || rawText, answer) });
});
