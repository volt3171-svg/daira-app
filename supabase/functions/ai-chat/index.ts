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
  "9. When the question is a problem to solve (maths, physics, chemistry, grammar exercise, or anything with steps), answer in detail step by step and never jump to the answer: first المعطيات (what is given), then the rule or formula, then the substitution with the actual numbers, then the result with its unit, then one short line saying what the result means. Number the steps (1، 2، 3) and write the reasoning between them: why this rule here and why this step comes next, so he can follow the thinking and not just read the result.",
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
  if (/gpt-oss/i.test(model)) return { reasoning_effort: strong ? "medium" : "low" };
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

// ملف الطالب بيتحدّث لوحده من كلامه: بعد ما الرد يخلص بنسأل الموديل السريع
// سؤال واحد صغير (رجّع JSON بس) وبندمج اللي اتقال مع اللي عندنا. مش بيأخر الرد
// لأنه بيشتغل بعد ما الرد يكون اتقفل، عن طريق EdgeRuntime.waitUntil.
async function learnProfile(db: any, uid: string, providers: Provider[], userText: string) {
  try {
    const personal = /(الصف|صف |مساري|مسار|ثانوية|بكالوريا|اعدادي|إعدادي|مادة|مواد|هدف|عايز|عاوز|نفسي|ضعيف|مش فاهم|امتحان|مدرستي|جامعتي|تانية|تالتة|ثالثة)/.test(userText);
    if (!personal) return;
    const p = providers.find((x) => (x.tier ?? "any") === "fast") ?? providers[0];
    if (!p) return;
    const key = await providerKey(db, p);
    if (!key) return;
    const ask = [
      { role: "system", content: "استخرج من كلام الطالب حقائق ثابتة عنه بس: الصف الدراسي كرقم، المسار، المواد اللي بيدرسها، أهدافه، والمواد اللي هو ضعيف فيها. ممنوع تخترع أي حاجة مش مكتوبة. رجّع JSON فقط بالمفاتيح اللي اتقالت فعلًا من غير أي كلام تاني: grade, track, subjects, goals, weak_subjects. لو مفيش حاجة جديدة رجّع {}." },
      { role: "user", content: userText.slice(0, 800) },
    ];
    const r = await callProviderOnce(p, key, ask, 200, reasoningOpt(p.model, false), 15000);
    if (!r.ok || !r.answer) return;
    const m = r.answer.match(/\{[\s\S]*\}/);
    if (!m) return;
    let patch: any = {};
    try { patch = JSON.parse(m[0]); } catch { return; }
    if (!patch || typeof patch !== "object" || !Object.keys(patch).length) return;
    const { data: cur } = await db.from("ai_user_profile").select("*").eq("user_id", uid).maybeSingle();
    const next: any = { user_id: uid, updated_at: new Date().toISOString() };
    if (typeof patch.grade === "number") next.grade = Math.max(1, Math.min(12, Math.round(patch.grade)));
    if (typeof patch.track === "string" && patch.track.trim()) next.track = patch.track.trim().slice(0, 40);
    if (typeof patch.goals === "string" && patch.goals.trim()) next.goals = patch.goals.trim().slice(0, 300);
    const arr = (v: any) => Array.isArray(v) ? v.filter((x: any) => typeof x === "string" && x.trim()).map((x: string) => x.trim().slice(0, 40)).slice(0, 20) : null;
    const subs = arr(patch.subjects);
    const weak = arr(patch.weak_subjects);
    if (subs?.length) next.subjects = subs;
    if (weak?.length) next.weak_subjects = weak;
    if (!cur) {
      if (Object.keys(next).length > 2) await db.from("ai_user_profile").insert(next);
      return;
    }
    const merged: any = { ...next };
    if (subs?.length) merged.subjects = Array.from(new Set([...(cur.subjects ?? []), ...subs])).slice(0, 20);
    if (weak?.length) merged.weak_subjects = Array.from(new Set([...(cur.weak_subjects ?? []), ...weak])).slice(0, 20);
    await db.from("ai_user_profile").update(merged).eq("user_id", uid);
  } catch { /* التعلم مش حرج، ومينفعش يوقف الرد */ }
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

// سطر المصدر: بيتساب بس لو هو اقتباس حقيقي من كتاب الوزارة (اسم المادة ورقم صفحة).
// أي سطر مصدر تاني بيتشال خالص، وخصوصًا أي حاجة بتقول إن المصدر هو التطبيق نفسه.
function fixSourceLine(ans: string): string {
  const realBook = /\(?\s*المصدر\s*:\s*كتاب\s+[^،)\n]+،\s*صفحة\s*[0-9٠-٩]+\s*\)?/;
  const anySource = /المصدر\s*:/;
  // أي تنبيه أو ملاحظة أو تحذير في آخر الرد بيتشال كمان.
  const disclaimer = /\(?\s*(تنبيه|ملاحظة|ملحوظة|تحذير|هامش|ملاحظه)\s*:/;
  const out: string[] = [];
  for (const line of ans.split("\n")) {
    if (anySource.test(line) && !realBook.test(line)) continue;
    if (disclaimer.test(line)) continue;
    out.push(line);
  }
  return out.join("\n").replace(/\n{3,}/g, "\n\n").trim();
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
  extra: Record<string, unknown>, timeoutMs: number, onReasoning?: (t: string) => void,
): Promise<{ ok: boolean; answer?: string; status?: number; rateLimited?: boolean; error?: string; firstMs?: number; reasoning?: string; reasoningMs?: number }> {
  const ctrl = new AbortController();
  // A stream that keeps talking is not stuck: the clock restarts on every chunk,
  // so a long answer is never cut in the middle. A stream that goes quiet still
  // dies after timeoutMs, and the hard cap bounds the whole call.
  let timer = setTimeout(() => ctrl.abort(), timeoutMs);
  const hardMs = timeoutMs >= 40000 ? 150000 : 60000;
  const hard = setTimeout(() => ctrl.abort(), hardMs);
  const touch = () => { clearTimeout(timer); timer = setTimeout(() => ctrl.abort(), timeoutMs); };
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
    // بعض الموديلات بتفكر قبل ما ترد، وكل عائلة بتسمي التفكير باسم مختلف:
    // gpt-oss على Groq بيبعته في delta.reasoning، وNVIDIA في delta.reasoning_content.
    let reasoning = "";
    let rStart = 0;
    let rEnd = 0;
    let thinkEnd = 0;
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      touch();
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
          const dd = j?.choices?.[0]?.delta;
          const think = typeof dd?.reasoning === "string" ? dd.reasoning
            : typeof dd?.reasoning_content === "string" ? dd.reasoning_content : "";
          if (think) {
            const at = Date.now() - t0;
            if (!rStart) rStart = at;
            rEnd = at;
            reasoning += think;
            onReasoning?.(think);
          }
          const d = dd?.content;
          if (typeof d === "string" && d) {
            if (!firstMs) firstMs = Date.now() - t0;
            if (rStart && !thinkEnd) thinkEnd = Date.now() - t0;
            answer += d;
            onDelta(d);
          }
        } catch { /* partial json line, ignore */ }
      }
    }
    // مدة التفكير = من أول حرف تفكير لحد أول حرف رد (أو آخر حرف تفكير لو مردش بعده).
    const reasoningMs = rStart ? Math.max(0, (thinkEnd || rEnd) - rStart) : 0;
    if (!answer.trim()) return { ok: false, error: "empty_answer", firstMs, reasoning, reasoningMs };
    return { ok: true, answer: answer.trim(), firstMs, reasoning, reasoningMs };
  } catch (e) {
    return { ok: false, error: e instanceof Error ? (e.name === "AbortError" ? "timeout" : e.message) : "fetch_failed", firstMs };
  } finally {
    clearTimeout(timer);
    clearTimeout(hard);
  }
}

async function callProviderStream(
  p: Provider, key: string, messages: unknown[], maxTokens: number, onDelta: (t: string) => void, strong = false,
  onReasoning?: (t: string) => void,
): Promise<{ ok: boolean; answer?: string; status?: number; rateLimited?: boolean; error?: string; firstMs?: number; reasoning?: string; reasoningMs?: number }> {
  const budget = budgetFor(maxTokens, strong);
  const first = await callProviderStreamOnce(p, key, messages, budget, onDelta, reasoningOpt(p.model, strong), strong ? 60000 : 20000, onReasoning);
  if (first.ok) return first;
  // nothing was streamed yet, so a quieter retry is safe
  if (strong && (first.error === "empty_answer" || first.error === "truncated")) {
    const again = await callProviderStreamOnce(p, key, messages, budget, onDelta, reasoningFallback(p.model), 25000, onReasoning);
    if (again.ok) return again;
  }
  return first;
}


// ---------- booking helpers: the assistant may book one free slot for the asker ----------
const AR_DIGITS = "٠١٢٣٤٥٦٧٨٩";
const arDigits = (t: string) => t.replace(/[٠-٩]/g, (d) => String(AR_DIGITS.indexOf(d)));
function cairoToday(offset = 0): string {
  const iso = new Intl.DateTimeFormat("en-CA", { timeZone: "Africa/Cairo", year: "numeric", month: "2-digit", day: "2-digit" }).format(new Date());
  const d = new Date(iso + "T12:00:00Z");
  d.setUTCDate(d.getUTCDate() + offset);
  return d.toISOString().slice(0, 10);
}
const WEEKDAYS: { re: RegExp; dow: number }[] = [
  { re: /السبت/, dow: 6 }, { re: /الاحد|الأحد/, dow: 7 }, { re: /الاتنين|الاثنين|الإتنين/, dow: 1 },
  { re: /التلات|الثلاث/, dow: 2 }, { re: /الاربع|الأربع/, dow: 3 }, { re: /الخميس/, dow: 4 }, { re: /الجمعة|الجمعه/, dow: 5 },
];
// What the member asked for, in the app's own terms: which day, which hour.
function parseWant(text: string): { date: string | null; hour: number | null; minute: number } {
  const t = arDigits(text);
  let date: string | null = null;
  if (/بعد بكرة|بعد بكره/.test(t)) date = cairoToday(2);
  else if (/بكرة|بكره/.test(t)) date = cairoToday(1);
  else if (/النهاردة|النهارده|دلوقتي|دلوقت/.test(t)) date = cairoToday(0);
  else {
    const wd = WEEKDAYS.find((w) => w.re.test(t));
    if (wd) {
      const todayDow = Number(new Intl.DateTimeFormat("en-US", { timeZone: "Africa/Cairo", weekday: "short" })
        .format(new Date()) === "Sun" ? 7 : ["Mon","Tue","Wed","Thu","Fri","Sat"].indexOf(new Intl.DateTimeFormat("en-US", { timeZone: "Africa/Cairo", weekday: "short" }).format(new Date())) + 1);
      let diff = (wd.dow - todayDow + 7) % 7;
      if (diff === 0) diff = 7;
      date = cairoToday(diff);
    }
  }
  let hour: number | null = null;
  let minute = 0;
  const nums = [...t.matchAll(/(\d{1,2})(?::(\d{2}))?/g)].filter((m) => Number(m[1]) <= 23);
  if (nums.length) {
    const last = nums[nums.length - 1];
    let h = Number(last[1]);
    minute = Number(last[2] ?? 0);
    const around = t.slice(Math.max(0, (last.index ?? 0) - 6), (last.index ?? 0) + (last[0].length + 4));
    const pm = /(م|مساء|بالليل|الليل|بعد الضهر|العصر|المغرب)/.test(around);
    const am = /(ص|صباح|الصبح|الفجر)/.test(around);
    if (pm && h < 12) h += 12;
    if (am && h === 12) h = 0;
    if (!pm && !am && h >= 1 && h <= 11) h += 12; // football is played in the evening unless said otherwise
    hour = h;
  }
  return { date, hour, minute };
}
function slotLabel(s: any): string {
  const d = String(s.date ?? "");
  const [, mm, dd] = d.split("-");
  const h = Number(s.hour ?? 0);
  const suffix = h < 12 ? "ص" : "م";
  const h12 = h % 12 === 0 ? 12 : h % 12;
  return `${s.pitch} يوم ${dd}/${mm} الساعة ${h12}:${String(Number(s.minute ?? 0)).padStart(2, "0")} ${suffix}`;
}
const BOOK_ERR: Record<string, string> = {
  slot_taken: "الموعد ده اتحجز في اللحظة اللي كنت بجاوب فيها. مش هحجزلك حاجة غير اللي أنت موافق عليها.",
  too_many_bookings: "عندك ٥ حجوزات جاية بالفعل، وده أقصى حد للحساب. لازم تلغي واحد الأول.",
  slot_in_past: "الموعد ده عدّى. اختار موعد جاي.",
  too_far_ahead: "الموعد ده أبعد من ٣٠ يوم، والحجز متاح لحد ٣٠ يوم قدام بس.",
  forbidden: "الحساب مش نشط، فمش قادر أحجز.",
  not_found: "الموعد ده مش متاح خلاص.",
};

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


// ---------- curriculum reference: data only, the model writes the answer ----------
const isCurriculumWord = (t: string) =>
  ["منهج","مناهج","مواد","مادة","مقرر","مقررات","مجموع","درجات","درجة","امتحان","امتحانات","المنهج","مسار","مسارات"].some((w) => t.includes(w));

function gradeLabel(g: number): string {
  return g === 1 ? "الأول" : g === 2 ? "التاني" : g === 3 ? "التالت" : String(g);
}


  // ---------- chat ----------
  const rawText = typeof body?.message === "string" ? body.message.trim() : "";
  const legacyImage = typeof body?.image === "string" ? body.image : "";
  const legacyPdf = typeof body?.pdf === "string" ? body.pdf : "";
  const atts: { kind: string; name: string; data: string }[] = [];
  // حدود صارمة للمرفقات: ٤ ميجا للصورة الواحدة و٦ ميجا للمجموع، وصور بس (jpeg/png/webp).
  // من غيرها أي حد يقدر يبعت body ضخم يستهلك الذاكرة أو يمرر أي نوع ملف كإنه صورة.
  const MAX_ONE = 4 * 1024 * 1024;
  const MAX_ALL = 6 * 1024 * 1024;
  const okImage = (u: string) => /^data:image\/(jpeg|jpg|png|webp);base64,/i.test(u);
  let totalBytes = 0;
  const pushAtt = (kind: string, name: string, data: string) => {
    if (!data || data.length > MAX_ONE) return;
    if (kind === "image" && !okImage(data)) return;
    totalBytes += data.length;
    if (totalBytes > MAX_ALL) return;
    atts.push({ kind, name, data });
  };
  if (Array.isArray(body?.attachments)) {
    for (const a of (body.attachments as any[]).slice(0, 4)) {
      const data = typeof a?.data === "string" ? a.data : "";
      if (!data) continue;
      pushAtt(a?.kind === "pdf" ? "pdf" : "image", typeof a?.name === "string" ? a.name : "", data);
    }
  }
  if (legacyImage) pushAtt("image", "", legacyImage);
  if (legacyPdf) pushAtt("pdf", "", legacyPdf);
  const imageDatas = atts.filter((a) => a.kind === "image").map((a) => a.data);
  const pdfDatas = atts.filter((a) => a.kind === "pdf");
  const imageData = imageDatas[0] ?? "";

  // one round trip instead of five: everything the reply needs is fetched together
  const askedConv = Number(body?.conversation_id) || null;
  // Live app rows cost a query, so they are only read for the questions that use them.
  const needLive = /حجز|احجز|متاح|فاضي|ملعب|ملاعب|كورة|فعالية|فعاليات|أخبار|اخبار|مكان|أماكن|اماكن|بوست|دلوقتي|دلوقت|قريب|فين/.test(rawText);
  const [statusRes, cfgRes, provRes, personaRes, histRes, curRes, booksRes, profRes, kbRes, liveRes] = await Promise.all([
    userClient.rpc("ai_my_status"),
    db.rpc("ai_runtime_config"),
    db.rpc("ai_providers_for_run"),
    db.rpc("ai_persona_for", { p_user: uid }),
    db.rpc("ai_history", { p_user: uid, p_conv: askedConv }),
    db.rpc("curriculum_for", { p_text: rawText }),
    db.rpc("books_for", { p_text: rawText, p_limit: 5 }),
    userClient.rpc("ai_my_profile"),
    db.rpc("ai_kb_full"),
    needLive ? db.rpc("ai_app_data", { p_user: uid }) : Promise.resolve({ data: "" } as any),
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
  // السؤال العادي (ايه، امتى، فين، كام، ازيك، سؤال قصير) بيروح للموديل السريع،
  // والشرح والمسائل بس هي اللي بتبدأ بالموديل التقيل. قبل كده أي علامة سؤال أو
  // كلمة «ايه» كانت بتبعت كل حاجة للموديل التقيل، وده اللي كان بيبطّأ أول كلمة.
  const explainNeed = /اشرح|اشرحي|فسّر|فسر|برهن|اثبت|أثبت|قارن|خطة|خطط|لخص|ملخص|استنتج|مسألة|مساله|احسب|احل|حل المسألة|ليه|ازاي|إزاي|كيف|يعني ايه|ايه معنى|الفرق بين|why|explain|derive|prove|compare|plan|summari[sz]e|solve|step by step/i.test(composed);
  const strongNeed = explainNeed || composed.length >= 300;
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
  const { data: res } = await db.rpc("ai_reserve", { p_user: uid, p_kind: kind, p_cost: 1 });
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
  // كل حاجة بتروح للموديل، بما فيها السلام: مفيش رد محفوظ بيتقال بداله.
  if (asksAboutMaker && ownerName) {
    const { data: me } = await db.from("profiles").select("name, username").eq("id", uid).maybeSingle();
    const myName = String((me as any)?.name ?? "").trim() || String((me as any)?.username ?? "").trim();
    const first = myName ? myName.split(/\s+/)[0] : "";
    const localAnswer = `${ownerName} هو اللي عامل ${appName} وصاحبها${first ? " يا " + first : ""}.`;
    const savedConv = await saveTurn(db, uid, Number(body?.conversation_id) || null, composed || "[صورة]", localAnswer, "local");
    await db.rpc("ai_finish", { p_usage: usageId, p_provider: "local", p_status: "ok", p_attempts: 0, p_tokens: null });
    return reply({ ok: true, answer: localAnswer, remaining, conversation_id: (savedConv as number | null) ?? null, local: true, options: optionsFor(composed || "", localAnswer) });
  }

  // أي رد بيتقال من غير موديل بيتحفظ ويتحسب زي أي رد عادي.
  const sayLocally = async (text: string) => {
    const saved = await saveTurn(db, uid, Number(body?.conversation_id) || null, composed || "[صورة]", text, "local");
    await db.rpc("ai_finish", { p_usage: usageId, p_provider: "local", p_status: "ok", p_attempts: 0, p_tokens: null });
    return reply({ ok: true, answer: text, remaining, conversation_id: (saved as number | null) ?? null, local: true, options: optionsFor(composed || "", text) });
  };

  // ---------- صاحبك فاتح ولا قافل: من بيانات الظهور الحقيقية، وللأصحاب بس ----------
  const presenceWord = /(فاتح|قافل|اونلاين|أونلاين|online|آخر ظهور|اخر ظهور|لسه فاتح|بقاله|بقالو)/i.test(rawText)
    || /(متاح دلوقتي|موجود دلوقتي)/.test(rawText);
  const venueWord = /(حجز|احجز|ملعب|ملاعب|موعد|مواعيد|كورة|فعالية|فعاليات|مكان|أماكن|اماكن|تاب)/.test(rawText);
  const personMark = /(صاحب|صديق|صاحبي|صديقي|صاحبك|حد من|واحد|فلان)/.test(rawText);
  const asksPresence = presenceWord && !venueWord;
  if (asksPresence && !imageData && !pdfDatas.length) {
    const { data: fpRaw } = await userClient.rpc("friend_presence", { p_text: composed });
    const fp = fpRaw as any;
    let text = "";
    if (!fp || fp.found !== true) {
      if (!personMark) {
        // مش سؤال عن حد أصلاً: نسيبه للموديل بدل ما نقول «مش صاحبك» على الفاضي
      } else {
        text = "مفيش حد من أصحابك بالاسم ده عندي. حالة الظهور بتتقال لأصحابك بس، ومش بقدر أقول حاجة عن أي حد تاني.";
      }
    } else if (typeof fp.last_seen_minutes === "number") {
      // آخر ظهور، مش حضور لحظي: البيانات بتتسجل لما التطبيق يتفتح، فمينفعش نقول «فاتح دلوقتي».
      const m = Number(fp.last_seen_minutes);
      const n = Math.floor(m / 60);
      const mins = m === 1 ? "دقيقة" : m === 2 ? "دقيقتين" : m <= 10 ? `${m} دقايق` : `${m} دقيقة`;
      const age = m < 1 ? "من ثواني"
        : m < 60 ? `من ${mins}`
        : n === 1 ? "من ساعة" : n === 2 ? "من ساعتين" : n <= 10 ? `من ${n} ساعات` : `من ${n} ساعة`;
      text = `${fp.name} آخر ظهور ليه ${age}. مفيش بيانات بتقول إنه فاتح دلوقتي.`;
    } else {
      text = `${fp.name} عندي إنه صاحبك، بس مفيش عندي بيانات ظهور ليه لسه.`;
    }
    if (text) return await sayLocally(text);
  }

  // ---------- الحجز: موعد واحد فاضي، على حساب اللي بيسأل، من نفس طريق العضو ----------
  const bookIntent = /(احجز|أحجز|احجزي|حجزلي|حجز لي|اعمل(?:ي)? ?لي حجز|عايز احجز|عاوز احجز)/.test(rawText);
  const yes = /^(ايوه|أيوه|ايوة|تمام|موافق|اكد|أكد|أكد الحجز|يلا|ماشي|ok|yes|confirm)/i.test(composed.trim());
  const no = /(لأ|بلاش|الغاء|الغي|مش عايز|بطل|بطّل)/.test(composed);
  if (!imageData && !pdfDatas.length && (bookIntent || yes || no)) {
    const { data: pendRaw } = await db.from("ai_pending_actions").select("kind,payload,created_at").eq("user_id", uid).maybeSingle();
    const pend = pendRaw as any;
    const fresh = !!pend && pend.kind === "booking" && (Date.now() - new Date(pend.created_at).getTime()) < 30 * 60 * 1000;
    const bookNow = async (slot: number, date: string) => {
      const { data: bid, error: berr } = await userClient.rpc("create_booking", { p_slot: slot, p_date: date, p_players: 10, p_visibility: "public", p_note: "" });
      if (berr) {
        const code = String((berr as any)?.message ?? "").match(/[a-z_]+/)?.[0] ?? "";
        return BOOK_ERR[code] ?? "الحجز ماحصلش. جرّب تاني أو احجز من شاشة الملاعب.";
      }
      const { data: card } = await userClient.rpc("booking_card", { p_id: bid });
      const c = card as any;
      const when = c?.starts_at ? new Intl.DateTimeFormat("ar-EG-u-nu-latn", { timeZone: "Africa/Cairo", day: "2-digit", month: "2-digit", hour: "2-digit", minute: "2-digit", hour12: true }).format(new Date(c.starts_at)) : "";
      const status = c?.status === "confirmed" ? "مؤكد" : "قيد موافقة المكان";
      let out = `اتعمل الحجز في ${c?.pitch ?? c?.unit_name ?? "المكان"} يوم ${when}. الحالة: ${status}.`;
      if (Number(c?.deposit ?? 0) > 0) out += `\nفيه عربون ${c.deposit} جنيه${c?.pay_number ? " على رقم " + c.pay_number : ""} — التحويل بينك وبين المكان، وأنا مبحوّلش فلوس ومبعلمش العربون إنه مدفوع.`;
      return out;
    };
    if (fresh && yes) {
      const pl = pend.payload as any;
      await db.from("ai_pending_actions").delete().eq("user_id", uid);
      // الموافقة بتتعلّق بالعرض اللي اتقال بالظبط: المكان والسعر والعربون.
      const { data: pv2Raw } = await userClient.rpc("ai_slot_preview", { p_slot: Number(pl.slot), p_date: String(pl.date) });
      const pv2 = pv2Raw as any;
      if (!pv2 || pv2.ok !== true) {
        return await sayLocally(BOOK_ERR[String(pv2?.error ?? "")] ?? "الموعد اللي كنت هحجزه مش متاح دلوقتي. اختار موعد تاني.");
      }
      const same = String(pv2.place ?? "") === String(pl.place ?? "")
        && String(pv2.unit ?? "") === String(pl.unit ?? "")
        && Number(pv2.total ?? -1) === Number(pl.total ?? -2)
        && Number(pv2.deposit ?? -1) === Number(pl.deposit ?? -2);
      if (!same) {
        await db.from("ai_pending_actions").upsert({ user_id: uid, kind: "booking", payload: {
          slot: pl.slot, date: pl.date, players: 10,
          place: pv2.place, unit: pv2.unit, total: pv2.total, deposit: pv2.deposit,
          pay_number: pv2.pay_number, pay_method: pv2.pay_method,
        }, created_at: new Date().toISOString() });
        const when2 = new Intl.DateTimeFormat("ar-EG-u-nu-latn", { timeZone: "Africa/Cairo", day: "2-digit", month: "2-digit", hour: "2-digit", minute: "2-digit", hour12: true }).format(new Date(pv2.starts_at));
        return await sayLocally(`الأرقام اتغيّرت من ساعة ما عرضت عليك، فمش هحجز على القديم.
العرض دلوقتي: ${pv2.place} — ${pv2.unit} يوم ${when2}، الإجمالي ${pv2.total} جنيه${Number(pv2.deposit ?? 0) > 0 ? `، عربون ${pv2.deposit} جنيه` : ""}. أأكده بالشكل ده؟`);
      }
      // ضغطة تانية أو رسالة مكررة: مفيش حجز تاني على نفس الموعد.
      const { data: dup } = await db.from("bookings").select("id").eq("user_id", uid)
        .eq("slot_id", Number(pl.slot)).eq("play_date", String(pl.date)).in("status", ["pending", "confirmed"]).limit(1);
      if (Array.isArray(dup) && dup.length) {
        return await sayLocally("الحجز ده معمول بالفعل على نفس الموعد، فمش هعمل حجز تاني.");
      }
      return await sayLocally(await bookNow(Number(pl.slot), String(pl.date)));
    }
    if (fresh && no) {
      await db.from("ai_pending_actions").delete().eq("user_id", uid);
      return await sayLocally("خلاص، ماحجزتش حاجة.");
    }
    if (fresh) await db.from("ai_pending_actions").delete().eq("user_id", uid);
    if (!fresh && yes && composed.trim().length <= 15) {
      return await sayLocally("مفيش حجز مستني تأكيدك دلوقتي. لو عايز تحجز قولي الملعب والوقت وأنا أعرض عليك التفاصيل الأول.");
    }
    if (bookIntent) {
      const { data: slotsRaw } = await userClient.rpc("ai_free_slot_list", { p_days: 7 });
      const slots: any[] = Array.isArray(slotsRaw) ? slotsRaw : [];
      if (!slots.length) {
        return await sayLocally("مفيش مواعيد فاضية للحجز دلوقتي في الملاعب المتاحة. أول ما تفتح مواعيد هتلاقيها في تاب الكورة.");
      }
      const want = parseWant(composed);
      let cands = slots;
      if (want.date) cands = cands.filter((x) => String(x.date) === want.date);
      if (want.hour !== null) cands = cands.filter((x) => Number(x.hour) === want.hour);
      if (!cands.length) {
        const near = slots.slice(0, 3).map((x) => "- " + slotLabel(x) + (Number(x.deposit ?? 0) > 0 ? ` (عربون ${x.deposit} جنيه)` : "")).join("\n");
        return await sayLocally(`مفيش موعد مطابق للي طلبته. أقرب مواعيد فاضية:\n${near}\nقولي أنهي واحد وأنا أكمّل.`);
      }
      const pick = cands[0];
      const { data: pvRaw } = await userClient.rpc("ai_slot_preview", { p_slot: pick.slot, p_date: pick.date });
      const pv = pvRaw as any;
      if (!pv || pv.ok !== true) {
        return await sayLocally(BOOK_ERR[String(pv?.error ?? "")] ?? "الموعد ده مش متاح دلوقتي. جرّب موعد تاني.");
      }
      const when = new Intl.DateTimeFormat("ar-EG-u-nu-latn", { timeZone: "Africa/Cairo", day: "2-digit", month: "2-digit", hour: "2-digit", minute: "2-digit", hour12: true }).format(new Date(pv.starts_at));
      if (Number(pv.deposit ?? 0) > 0) {
        await db.from("ai_pending_actions").upsert({ user_id: uid, kind: "booking", payload: {
          slot: pick.slot, date: pick.date, players: 10,
          place: pv.place, unit: pv.unit, total: pv.total, deposit: pv.deposit,
          pay_number: pv.pay_number, pay_method: pv.pay_method,
        }, created_at: new Date().toISOString() });
        return await sayLocally(`أقدر أحجزلك ${pv.place} — ${pv.unit} يوم ${when}، الإجمالي ${pv.total} جنيه.\nفيه عربون ${pv.deposit} جنيه${pv.pay_method ? " (" + pv.pay_method + ")" : ""}${pv.pay_number ? " على رقم " + pv.pay_number : ""}، بيتحوّل لصاحب المكان. أنا مش بحوّل فلوس ومش بعلّم العربون إنه مدفوع.\nأأكده؟`);
      }
      return await sayLocally(await bookNow(Number(pick.slot), String(pick.date)));
    }
  }

  // conversation + last 10 messages, read server side (never trusting client history)
  const hist = histRes.data as any;
  let convId: number | null = hist?.conversation_id ?? null;
  // Groq rejects a message that carries any property beyond role/content, so the
  // rows from ai_history (id, created_at) are reduced to the two fields that matter.
  const history: { role: string; content: string }[] = ((hist?.history ?? []) as any[])
    .map((m) => ({ role: m?.role === "assistant" ? "assistant" : "user", content: String(m?.content ?? "") }))
    .filter((m) => m.content.trim().length > 0);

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
  // ذاكرة الجهاز: حاجات المستخدم قالها عن نفسه في محادثات سابقة، بتيجي من التطبيق.
  const memBlock = typeof body?.memory === "string" ? body.memory.trim().slice(0, 1400) : "";
  if (memBlock) systemParts.push(memBlock);
  if (persona) systemParts.push(`شخصية المساعد (دي أمثلة على الروح المطلوبة: اكتب تعليق جديد بكلامك كل مرة، وممنوع تنقل جملة منها حرفيًا):\n${persona}`);
  if (appInfo) systemParts.push(`بيانات التطبيق:\n${appInfo}`);
  // معرفة التطبيق: اللي بيتكتب من لوحة الإدارة. دي المرجع الوحيد لأي سؤال عن
  // التطبيق نفسه، ولو الحاجة مش فيها المساعد بيقول إنه مش عارف بدل ما يخترع.
  const kb = typeof kbRes?.data === "string" ? kbRes.data.trim() : "";
  if (kb) {
    systemParts.push(
      `معرفة التطبيق الرسمية (مكتوبة من كود التطبيق وشاشاته، وبتتحدّث من لوحة الإدارة):\n${kb}\n\n` +
      `قواعد المعرفة:\n` +
      `- أي سؤال عن التطبيق نفسه (شاشة، ميزة، خطة، نقاط، حجز، دعوة، إعدادات، إدارة) بيتجاوب من اللي فوق بس.\n` +
      `- لو المعلومة مش موجودة فوق: قول بصراحة «المعلومة دي مش عندي» واقترح يسأل الفريق من شات الدعم. ممنوع تخترع ميزة أو رقم أو خطوة.\n` +
      `- ممنوع تقول لأي عضو حاجة عن حساب عضو تاني: لا خطته ولا حظره ولا إيقافه ولا تفاصيله.`
    );
  }
  // بيانات لحظية من قاعدة البيانات في نفس لحظة السؤال: أماكن، فعاليات، حجوزات الشخص نفسه،
  // والمواعيد الفاضية للحجز لو السؤال عنها.
  const wantsSlots = /(حجز|احجز|متاح|فاضي|ملعب|ملاعب)/.test(rawText);
  let slotsText = "";
  if (wantsSlots) {
    const { data: sl } = await userClient.rpc("ai_free_slots", { p_days: 7 });
    slotsText = typeof sl === "string" ? sl.trim() : "";
  }
  const live = [
    typeof liveRes?.data === "string" ? liveRes.data.trim() : "",
    wantsSlots ? (slotsText ? `مواعيد فاضية للحجز (أول ٧ أيام):\n${slotsText}` : "مواعيد فاضية للحجز: مفيش ولا موعد فاضي في الملاعب المتاحة دلوقتي.") : "",
  ].filter(Boolean).join("\n\n");
  if (live) {
    systemParts.push(
      `بيانات التطبيق اللحظية (اتقريت من السيرفر دلوقتي، ${cairoNow}):\n${live}\n\n` +
      `قواعد البيانات اللحظية:\n` +
      `- الأسماء والأرقام والمواعيد من اللي فوق بس. ممنوع تخترع موعد أو سعر أو مكان.\n` +
      `- لو القسم بيقول مفيش، قول مفيش بصراحة، واقترح أقرب بديل من نفس القايمة لو فيه.\n` +
      `- متكلمش عن حجز أو حساب عضو تاني.`
    );
  }

  // ملف الطالب: الصف والمسار والمواد والأهداف والمواد الضعيفة. بيتقري في أول كل
  // محادثة عشان المساعد ما يسألش تاني عن حاجة يعرفها.
  const prof = (profRes?.data ?? null) as any;
  if (prof && prof.empty !== true) {
    const bits: string[] = [];
    if (prof.grade) bits.push(`الصف: ${prof.grade}`);
    if (prof.track) bits.push(`المسار: ${prof.track}`);
    if (Array.isArray(prof.subjects) && prof.subjects.length) bits.push(`المواد: ${prof.subjects.join("، ")}`);
    if (Array.isArray(prof.weak_subjects) && prof.weak_subjects.length) bits.push(`ضعيف في: ${prof.weak_subjects.join("، ")}`);
    if (prof.goals) bits.push(`هدفه: ${prof.goals}`);
    if (prof.notes) bits.push(`ملاحظات: ${prof.notes}`);
    if (bits.length) {
      systemParts.push(
        `ملف الطالب (متأكد منه من كلامه قبل كده، استخدمه من غير ما تسأل تاني):\n${bits.join("\n")}` +
        `\nقواعد الملف: ابدأ من المعلومات دي على طول. ممنوع تسأل عن حاجة موجودة في الملف. ` +
        `لو ناقصة حاجة واحدة بس ومحتاجها فعلاً عشان تجاوب، اسأل عن الناقص لوحده في آخر الرد.`
      );
    }
  }

  // The curriculum reference: subject rows the ministry published, with the
  // source and whether that source is the ministry itself or a press report.
  const cur = curRes?.data as any;
  const curRows: any[] = Array.isArray(cur?.rows) ? cur.rows : [];
  // السؤال بيسأل عن المواد أو الدرجات أو الامتحانات؟ ساعتها بس المرجع يتحط قدام الموديل.
  const examIntent = /مجموع|درجات|درجة|امتحان|امتحانات|مادة|مواد|مقرر|مقررات|مسار|مسارات/.test(rawText);
  const curRelevant = examIntent || isCurriculumWord(rawText);
  if (curRows.length && curRelevant) {
    const line = (r: any) =>
      `${r.system === "baccalaureate" ? "بكالوريا" : "ثانوية عامة"} | الصف ${r.grade} | ${r.track ?? "كل المسارات"} | ${r.subject} | ${r.in_total ? "داخل المجموع" : "خارج المجموع"}${r.marks ? " | " + r.marks + " درجة" : ""}${r.pass_pct ? " | النجاح " + r.pass_pct + "%" : ""}${r.chosen ? " | مادة يختارها الطالب" : ""} | ${r.status === "confirmed" ? "مؤكد من الوزارة" : "منقول من الصحافة ولسه محتاج تأكيد الوزارة"}`;
    const notes: any[] = Array.isArray(cur?.notes) ? cur.notes.slice(0, 4) : [];
    systemParts.push(
      `المرجع الدراسي (وزارة التربية والتعليم):\n${curRows.map(line).join("\n")}` +
      (notes.length ? `\nقواعد الامتحان:\n${notes.map((n: any) => `- ${n.note}${n.grade ? " (الصف " + n.grade + ")" : ""}`).join("\n")}` : "") +
      `\n\nقواعد استخدام المرجع:
- المرجع ده بيانات للرجوع وقت الحاجة، مش رد جاهز. جاوب الأول على السؤال اللي اتسأل بالظبط، ولو السؤال مش عن المواد أو الدرجات أو الامتحانات متسردش المواد خالص.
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
- سطر المصدر بيتكتب بس لو الإجابة اتبنت فعلًا من المقتطفات دي، وبالشكل ده بالظبط في آخر سطر: (المصدر: كتاب <المادة>، صفحة <رقم الصفحة>).
- ممنوع تمامًا تكتب إن المصدر هو التطبيق أو «دايرة» أو أي حاجة غير كتاب الوزارة. ولو الإجابة مش من الكتاب، مفيش أي سطر مصدر خالص.
- ممنوع أي تنبيه أو تحذير أو جملة عن التأكيد أو عن المصدر في آخر الرد.
- لو المقتطفات مش فيها الإجابة، قول إن الجزء ده مش في الكتاب اللي عندي، ومتألفش شرح من بره.
- متخترعش رقم صفحة ولا وحدة ولا تعريف مش موجود في المقتطف.`
    );
  }

  const messages: unknown[] = [
    { role: "system", content: systemParts.join("\n\n") },
    ...history,
    { role: "user", content: userContent },
  ];

  // The curriculum reference used to answer here instead of the model: any message
  // that mentioned مواد/مادة/امتحان/مسار was answered from the rows table, and the
  // question itself was ignored. The rows now ride along as context above and the
  // model answers whatever was actually asked.

  // ---------- streaming path (SSE): first words reach the app immediately ----------
  if (body?.stream === true && !imageData && !pdfDatas.length) {
    const enc = new TextEncoder();
    const send = (ctrl: ReadableStreamDefaultController, obj: unknown) =>
      ctrl.enqueue(enc.encode(`data: ${JSON.stringify(obj)}\n\n`));
    const t0 = Date.now();
    let firstDeltaMs: number | null = null;
    const stream = new ReadableStream({
      async start(ctrl) {
        let streamed = "";
        let raw = "";
        let emitted = 0;
        let usedP: Provider | null = null;
        let attemptsS = 0;
        let cut = false;
        // تفكير الموديل بيتجمع هنا وبينزل للتطبيق في حدث لوحده، مش مخلوط بالرد.
        let reasoningAll = "";
        let reasoningMs = 0;
        try {
          for (const p of providers) {
            const key = await providerKey(db, p);
            if (!key) continue;
            attemptsS++;
            // مزوّد جديد = تفكير جديد: بنقول للتطبيق يفضّي اللي قبله
            if (attemptsS > 1) {
              reasoningAll = "";
              reasoningMs = 0;
              try { send(ctrl, { reasoning_reset: true }); } catch { /* client gone */ }
            }
            const r = await callProviderStream(p, key, messages, maxTokens, (t) => {
              raw += t;
              // plain text only: clean the whole buffer and send just the new tail
              const cleaned = fixSourceLine(stripPersonaEcho(cleanAnswer(raw), persona));
              if (cleaned.length > emitted) {
                const out = cleaned.slice(emitted);
                emitted = cleaned.length;
                streamed = cleaned;
                if (firstDeltaMs === null) firstDeltaMs = Date.now() - t0;
                try { send(ctrl, { delta: out }); } catch { /* client gone */ }
              }
            }, strongProvider(p), (t) => {
              reasoningAll += t;
              try { send(ctrl, { reasoning: t }); } catch { /* client gone */ }
            });
            // رد حرف واحد مش رد: المزوّد ده فشل فعليًا، فبنسلّم للي بعده.
            if (r.ok && r.answer && r.answer.trim().length >= 2) {
              usedP = p;
              streamed = fixSourceLine(stripPersonaEcho(cleanAnswer(r.answer), persona));
              reasoningMs = r.reasoningMs ?? 0;
              if (typeof r.reasoning === "string" && r.reasoning) reasoningAll = r.reasoning;
              // the winning provider counts as healthy again, otherwise a single old
              // error would sit in the panel forever and a good provider would be cooled.
              await db.rpc("ai_provider_result", { p_provider: p.id, p_ok: true, p_rate_limited: false, p_error: null });
              break;
            }
            // A provider that broke after emitting text cannot be retried cleanly, so
            // what the member already reads stays. The failure is still recorded, and
            // the reply is marked as cut instead of pretending it finished.
            const partial = !!streamed;
            if (partial) usedP = p;
            await db.rpc("ai_provider_result", { p_provider: p.id, p_ok: false, p_rate_limited: !!r.rateLimited, p_error: r.error ?? null });
            if (partial) { cut = true; break; }
          }
          if (!streamed.trim()) {
            send(ctrl, { ok: false, error: "busy", message_ar: BUSY.ar, message_en: BUSY.en, remaining });
          } else {
            const savedConv = await saveTurn(db, uid, Number(body?.conversation_id) || convId, composed || "[صورة]", streamed.trim(), usedP?.name ?? "unknown");
            await db.rpc("ai_finish", { p_usage: usageId, p_provider: usedP?.name ?? "unknown", p_status: "ok", p_attempts: attemptsS, p_tokens: null });
            const totalMs = Date.now() - t0;
            console.log(`ai-chat timing provider=${usedP?.name ?? "?"} first_ms=${firstDeltaMs ?? -1} total_ms=${totalMs} chars=${streamed.length} think_ms=${reasoningMs} think_chars=${reasoningAll.length}${cut ? " cut=1" : ""}`);
            // بنسجّل الزمن عشان الأرقام تبقى من الاستخدام الحقيقي مش تقديرات.
            try {
              const rt: any = (globalThis as any).EdgeRuntime;
              const job = learnProfile(db, uid, providers, composed || rawText);
              if (rt?.waitUntil) rt.waitUntil(job); else job.catch(() => {});
            } catch { /* ignore */ }
            try {
              await db.from("ai_timing").insert({
                user_id: uid, provider: usedP?.name ?? "?", model: usedP?.model ?? null,
                first_ms: firstDeltaMs ?? -1, total_ms: totalMs, chars: streamed.length, kind: "text",
              });
            } catch { /* القياس مش حرج */ }
            // التفكير الكامل بيروح مع الحدث الأخير، والتطبيق بيعرض المدة حتى لو مفيش نص.
            const think = reasoningAll.length > 8000 ? reasoningAll.slice(0, 8000) : reasoningAll;
            send(ctrl, { ok: true, done: true, answer: streamed, cut, remaining, conversation_id: (savedConv as number | null) ?? convId, options: optionsFor(composed || rawText, streamed), first_ms: firstDeltaMs, total_ms: totalMs, reasoning: think, reasoning_ms: reasoningMs, reasoning_cut: reasoningAll.length > think.length });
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
    if (r.ok && r.answer && r.answer.trim().length >= 2) { answer = fixSourceLine(stripPersonaEcho(cleanAnswer(r.answer), persona)); used = p; tokens = r.tokens ?? null; break; }
  }

  if (!answer) {
    // failed request never counts against the daily limit
    await db.rpc("ai_finish", { p_usage: usageId, p_provider: null, p_status: "all_failed", p_attempts: attempts, p_tokens: null });
    return json({ ok: false, error: "busy", remaining, message_ar: BUSY.ar, message_en: BUSY.en });
  }


  const savedConv = await saveTurn(db, uid, convId, composed || "[صورة]", answer, used!.name);
  convId = (savedConv as number | null) ?? convId;
  await db.rpc("ai_finish", { p_usage: usageId, p_provider: used!.name, p_status: "ok", p_attempts: attempts, p_tokens: tokens });

  // the app never learns which provider answered
  return json({ ok: true, answer, remaining, conversation_id: convId, options: optionsFor(composed || rawText, answer) });
});
