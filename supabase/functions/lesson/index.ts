// «درس جديد»: بيستخرج نص الدرس (PDF) أو يقرا الصورة، بيشرحه بالعربي،
// بيطلع أهم ٥ أفكار، ٥ أسئلة، وبيصحح إجابات الطالب ويقول نقاط ضعفه.
// المزوّدين والحدود اليومية نفس بتوع المساعد (ai_providers / ai_reserve).
import { createClient } from 'npm:@supabase/supabase-js@2';
import { extractText, getDocumentProxy } from 'npm:unpdf@0';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } });

type Provider = { id: number; name: string; base_url: string; model: string; secret_name: string; supports_images: boolean; priority: number; tier?: string };

async function providerKey(db: any, p: Provider): Promise<string> {
  try {
    const { data } = await db.rpc('ai_provider_key', { p_id: p.id });
    const stored = typeof data === 'string' ? data.trim() : '';
    if (stored) return stored;
  } catch { /* fall back to the function secret */ }
  return (Deno.env.get(p.secret_name) ?? '').trim();
}

async function callProvider(p: Provider, key: string, messages: any[], maxTokens = 2000, timeout = 45000) {
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), timeout);
  try {
    const r = await fetch(`${p.base_url.replace(/\/$/, '')}/chat/completions`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: p.model,
        messages,
        max_tokens: maxTokens,
        temperature: 0.3,
        response_format: { type: 'json_object' },
      }),
      signal: ctrl.signal,
    });
    const text = await r.text();
    if (!r.ok) return { ok: false as const, status: r.status, error: text.slice(0, 300) };
    const data = JSON.parse(text);
    const content = data?.choices?.[0]?.message?.content ?? '';
    return { ok: true as const, content: String(content) };
  } catch (e) {
    return { ok: false as const, status: 0, error: String(e).slice(0, 300) };
  } finally {
    clearTimeout(timer);
  }
}


/// base64 على دفعات — String.fromCharCode(...) على ملف كبير بيرمي الستاك.
function b64(bytes: Uint8Array): string {
  let s = '';
  const chunk = 0x8000;
  for (let i = 0; i < bytes.length; i += chunk) {
    s += String.fromCharCode(...bytes.subarray(i, i + chunk));
  }
  return btoa(s);
}

/// PDF ممسوح (زي CamScanner) مفيهوش نص، بس فيه صورة JPEG لكل صفحة.
/// بنطلّعهم بترتيبهم في الملف (اللي غالبًا = ترتيب الصفحات) عشان نقدر نقرا
/// أكتر من صفحة ونتخطى الفهرس، مش أكبر صورة واحدة بس.
function extractJpegs(bytes: Uint8Array, max = 10, minLen = 40_000, maxLen = 6_000_000): Uint8Array[] {
  const found: Uint8Array[] = [];
  let i = 0;
  while (i < bytes.length - 3) {
    if (bytes[i] === 0xFF && bytes[i + 1] === 0xD8 && bytes[i + 2] === 0xFF) {
      let j = i + 2;
      while (j < bytes.length - 1 && !(bytes[j] === 0xFF && bytes[j + 1] === 0xD9)) j++;
      if (j < bytes.length - 1) {
        const len = j + 2 - i;
        if (len >= minLen && len <= maxLen) found.push(bytes.subarray(i, j + 2));
        i = j + 2;
        continue;
      }
    }
    i++;
  }
  return found.slice(0, max);
}

function parseJson(raw: string): any | null {
  const t = raw.trim().replace(/^```(?:json)?/i, '').replace(/```$/, '').trim();
  try { return JSON.parse(t); } catch { /* try the outermost object */ }
  const a = t.indexOf('{'), b = t.lastIndexOf('}');
  if (a >= 0 && b > a) { try { return JSON.parse(t.slice(a, b + 1)); } catch { return null; } }
  return null;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  let body: any = {};
  try { body = await req.json(); } catch { return json({ ok: false, error: 'bad_body' }, 400); }

  const url = Deno.env.get('SUPABASE_URL')!;
  const anon = Deno.env.get('SUPABASE_ANON_KEY')!;
  const service = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
  const auth = req.headers.get('Authorization') ?? '';
  const userClient = createClient(url, anon, { global: { headers: { Authorization: auth } }, auth: { persistSession: false } });
  const { data: who } = await userClient.auth.getUser();
  const uid = who?.user?.id;
  if (!uid) return json({ ok: false, error: 'auth' }, 401);
  const db = createClient(url, service, { auth: { persistSession: false } });

  const { data: providers } = await db.rpc('ai_providers_for_run');
  const list = (providers ?? []) as Provider[];
  if (!list.length) return json({ ok: false, error: 'no_provider', message_ar: 'المساعد مش متاح دلوقتي.' }, 503);

  const action = String(body.action ?? 'explain');

  // ---------------------------------------------------------------- تصحيح الإجابات
  if (action === 'grade') {
    const lessonId = Number(body.lesson_id ?? 0);
    const answers = Array.isArray(body.answers) ? body.answers : [];
    const { data: lesson } = await db.from('lessons').select('*').eq('id', lessonId).eq('user_id', uid).maybeSingle();
    if (!lesson) return json({ ok: false, error: 'not_found' }, 404);

    const { data: res } = await db.rpc('ai_reserve', { p_user: uid, p_kind: 'grade', p_cost: 2 });
    if (!res || res.ok !== true) return json({ ok: false, error: res?.error ?? 'limit', message_ar: 'وصلت لحد رسايل النهاردة، الحد بيتجدد بكرة.' }, 429);
    const gUsage = Number(res.usage_id ?? 0) || null;

    const qs = lesson.questions ?? [];
    const prompt = [
      { role: 'system', content: 'أنت مصحح امتحان عربي. ردّك JSON فقط.' },
      { role: 'user', content: `الأسئلة: ${JSON.stringify(qs)}\nإجابات الطالب: ${JSON.stringify(answers)}\n
صحّح كل إجابة. ردّ بـJSON بالشكل:
{"results":[{"id":1,"correct":true,"note":"سطر قصير"}],"score":0,"total":5,
"weak":["نقطة ضعف بالعربي"],"next":["حاجة يراجعها بعد كده"]}
الملاحظات بالعربي الفصيح البسيط. weak و next من ١ لـ٣ عناصر.` },
    ];

    for (const p of list) {
      const key = await providerKey(db, p);
      if (!key) continue;
      let r = await callProvider(p, key, prompt, 1200, 30000);
      if (!r.ok && (r.status === 503 || r.status === 429)) {
        await new Promise((ok) => setTimeout(ok, 1500));
        r = await callProvider(p, key, prompt, 1200, 30000);
      }
      if (!r.ok) continue;
      const data = parseJson(r.content);
      if (!data || !Array.isArray(data.results)) continue;
      const total = Number(data.total ?? qs.length);
      const score = Number(data.score ?? data.results.filter((x: any) => x.correct).length);
      await db.from('lesson_attempts').insert({
        lesson_id: lessonId, user_id: uid, answers,
        results: data.results, score, total,
        weak: data.weak ?? [], next_steps: data.next ?? [],
      });
      if (gUsage) await db.rpc('ai_finish', { p_usage: gUsage, p_provider: p.name, p_status: 'ok', p_attempts: 1 });
      return json({ ok: true, score, total, results: data.results, weak: data.weak ?? [], next: data.next ?? [] });
    }
    return json({ ok: false, error: 'model', message_ar: 'مقدرتش أصحح دلوقتي، جرّب تاني.' }, 502);
  }

  // ---------------------------------------------------------------- شرح درس جديد
  // الـbucket ثابت على lessons، والمسار لازم يكون جوه فولدر صاحب الطلب.
  // الدالة بتشتغل بمفتاح service role (بتتخطى كل السياسات) وبتنزّل وتمسح،
  // فمينفعش ناخد bucket/path من العميل زي ما هما.
  const bucket = 'lessons';
  const path = String(body.path ?? '').trim();
  const title = String(body.title ?? '').trim() || 'درس جديد';
  const persona = String(body.persona ?? '').trim();
  if (!path) return json({ ok: false, error: 'no_file' }, 400);
  if (!path.startsWith(`${uid}/`) || path.includes('..')) {
    return json({ ok: false, error: 'forbidden' }, 403);
  }

  const { data: blob, error: dlErr } = await db.storage.from(bucket).download(path);
  if (dlErr || !blob) {
    console.error('lesson_download_failed', String(dlErr?.message ?? ''));
    return json({ ok: false, error: 'download' }, 400);
  }
  const bytes = new Uint8Array(await blob.arrayBuffer());
  if (bytes.length > 12 * 1024 * 1024) return json({ ok: false, error: 'too_large', message_ar: 'الملف كبير، ارفع جزء أصغر.' }, 413);

  const isPdf = blob.type.includes('pdf') || path.toLowerCase().endsWith('.pdf');
  let text = '';
  let pages = 0;
  if (isPdf) {
    try {
      const pdf = await getDocumentProxy(bytes);
      const out = await extractText(pdf, { mergePages: true });
      text = String(out.text ?? '').trim();
      pages = out.totalPages ?? 0;
    } catch (e) {
      return json({ ok: false, error: 'pdf_read', detail: String(e).slice(0, 200) }, 422);
    }
  }

  // الملف الممسوح: مفيش نص، فبنبعت صور صفحاته (بترتيبها) للموديل اللي بيشوف.
  const maxPages = Math.max(1, Math.min(10, Number(body.max_pages ?? 8) || 8));
  const fromPage = Math.max(1, Number(body.page_from ?? 1) || 1);
  const toPage = Math.max(fromPage, Number(body.page_to ?? (fromPage + maxPages - 1)) || (fromPage + maxPages - 1));
  let shots: Uint8Array[] = [];
  if (isPdf && text.length < 40) {
    const all = extractJpegs(bytes, Math.max(toPage, maxPages));
    shots = all.slice(fromPage - 1, Math.min(all.length, toPage));
    if (shots.length === 0 && all.length > 0) shots = all.slice(0, maxPages);
  }
  if (isPdf && text.length < 40 && shots.length === 0) {
    return json({ ok: false, error: 'pdf_empty', message_ar: 'الملف صور مش نص ومقدرتش أطلع منه صفحة واضحة، جرّب تصوّر الدرس وتبعته صورة.' }, 422);
  }

  const kind = (isPdf && shots.length === 0) ? 'pdf' : 'image';
  const { data: res } = await db.rpc('ai_reserve', { p_user: uid, p_kind: kind, p_cost: kind === 'pdf' ? 12 : 6 });
  if (!res || res.ok !== true) return json({ ok: false, error: res?.error ?? 'limit', message_ar: 'وصلت لحد رسائلك النهاردة، الحد بيتجدد بكرة.' }, 429);
  const usageId = Number(res.usage_id ?? 0) || null;

  const instruction = `الدرس (${title})${persona ? ` — اشرحه بأسلوب: ${persona}` : ''}.`;
  const schema = `رجّع JSON فقط بالشكل ده:
{"is_lesson":true,"why_not":"",
 "title":"اسم الدرس من الكتاب",
 "main_idea":"الفكرة الأساسية للدرس في سطرين",
 "sections":[
   {"heading":"عنوان الجزء",
    "body":"شرح مفصّل بالمصري، ٦-١٢ سطر، نقطة نقطة وكل نقطة مشروحة مش مسمّاة بس",
    "example":"مثال من الحياة أو من نص الدرس",
    "must_keep":["حاجة لازم يحفظها","حاجة تانية"],
    "mistakes":["غلط شائع والصح إيه"],
    "questions":[{"type":"mcq","q":"سؤال على الجزء ده","options":["أ","ب","ج","د"],"answer":"أ","why":"ليه"},
                 {"type":"open","q":"سؤال مفتوح على الجزء ده","answer":"الإجابة النموذجية"}]}
 ],
 "questions":[{"id":1,"type":"mcq","q":"سؤال على الدرس كله","options":["أ","ب","ج","د"],"answer":"أ","why":"ليه"},
              {"id":5,"type":"open","q":"سؤال مفتوح","answer":"الإجابة النموذجية"}]}

قواعد لازم تلتزم بيها:
١) لو الصفحات مش درس حقيقي (غلاف/فهرس/مقدمة/إعلان/صور بس) رجّع {"is_lesson":false,"why_not":"السبب في سطر"} وبس، وما تخترعش شرح.
٢) اتجاهل صفحات الغلاف والفهرس والمقدمة وأي إعلان. اشرح صفحات الدرس الفعلية بس.
٣) ممنوع كلام عام عن الكتاب أو المنهج زي «ينقسم الكتاب إلى ثلاث وحدات» — ده ملخص فهرس مش شرح. اشرح المضمون نفسه.
٤) الشرح بالمصري البسيط زي مدرس بيفهم الطالب، والمصطلحات بعربيها الفصيح.
٥) من ٣ لـ٥ أقسام على حسب الدرس، وكل قسم مفصّل مش سطرين.
٦) أسئلة كل قسم ٢-٣ أسئلة على الجزء ده بس.
٧) في الآخر ٥ أسئلة على الدرس كله: ٤ اختيار من متعدد + ١ مفتوح.
٨) الأرقام عربية (١٢٣) في النصوص. راجع لغتك قبل ما ترد.`;

  const messages: any[] = [{ role: 'system', content: 'أنت مدرّس عربي مصري بتشرح منهج البكالوريا. ردّك JSON فقط بدون أي كلام حواليه.' }];
  if (shots.length > 0) {
    messages.push({
      role: 'user',
      content: [
        { type: 'text', text: `${instruction}\n\nدي ${shots.length} صفحات من كتاب ممسوح (PDF صور) — اقراها كلها كويس.\n\n${schema}` },
        ...shots.map((img) => ({ type: 'image_url', image_url: { url: `data:image/jpeg;base64,${b64(img)}` } })),
      ],
    });
  } else if (isPdf) {
    messages.push({ role: 'user', content: `${instruction}\n\nنص الدرس:\n${text.slice(0, 24000)}\n\n${schema}` });
  } else {
    messages.push({
      role: 'user',
      content: [
        { type: 'text', text: `${instruction}\n\nاقرا الصورة (درس/صفحة كتاب) واشرحها.\n\n${schema}` },
        { type: 'image_url', image_url: { url: `data:${blob.type || 'image/jpeg'};base64,${b64(bytes.subarray(0, Math.min(bytes.length, 6 * 1024 * 1024)))}` } },
      ],
    });
  }

  for (const p of list) {
    if (messages.length && (shots.length > 0 || !isPdf) && !p.supports_images) continue;
    const key = await providerKey(db, p);
    if (!key) continue;
    let data: any = null;
    for (let attempt = 0; attempt < 2 && !data; attempt++) {
      let r = await callProvider(p, key, messages, 6000, 120000);
      // 503/429 من المزود = ازدحام مؤقت: محاولة تانية سريعة.
      if (!r.ok && (r.status === 503 || r.status === 429)) {
        await new Promise((ok) => setTimeout(ok, 2000));
        r = await callProvider(p, key, messages, 6000, 120000);
      }
      if (!r.ok) break;
      const parsed = parseJson(r.content);
      // رد مش JSON سليم: محاولة تانية قبل ما ننقل لمزود تاني.
      if (parsed && (parsed.is_lesson === false || parsed.main_idea || parsed.explanation)) data = parsed;
    }
    if (!data) continue;
    if (data.is_lesson === false) {
      if (usageId) await db.rpc('ai_finish', { p_usage: usageId, p_provider: p.name, p_status: 'skip', p_attempts: 1 });
      return json({ ok: false, error: 'not_lesson', message_ar: `الصفحات دي مش درس — ${String(data.why_not ?? '').trim() || 'غلاف أو فهرس'}. ارفع صفحات الدرس نفسه.` }, 422);
    }
    // مراجعة إملائية/نحوية سريعة (نص بس من غير صور) قبل الحفظ.
    try {
      const pr = await callProvider(p, key, [
        { role: 'system', content: 'أنت مدقّق لغوي عربي. بتصلّح الأخطاء الإملائية والنحوية بس، من غير ما تغيّر المعنى ولا الأسلوب ولا الترتيب. ردّك JSON فقط.' },
        { role: 'user', content: 'صلّح الإملاء والنحو في البيانات دي ورجّع نفس الشكل بالظبط (نفس المفاتيح ونفس عدد العناصر):\n' +
          JSON.stringify({ main_idea: data.main_idea ?? '', sections: data.sections ?? [], questions: data.questions ?? [] }) },
      ], 5000, 60000);
      if (pr.ok) {
        const fixed = parseJson(pr.content);
        const okSections = Array.isArray(fixed?.sections) && fixed.sections.length === (data.sections ?? []).length &&
          fixed.sections.every((x: any, i: number) => x && x.body && x.heading && (data.sections?.[i]?.must_keep === undefined || x.must_keep !== undefined));
        if (okSections) {
          data.main_idea = String(fixed.main_idea ?? data.main_idea ?? '');
          data.sections = fixed.sections;
          if (Array.isArray(fixed.questions) && fixed.questions.length === (data.questions ?? []).length) data.questions = fixed.questions;
        }
      }
    } catch { /* لو فشلت المراجعة نكمّل بالنص الأصلي */ }

    const sections = Array.isArray(data.sections) ? data.sections : [];
    // لو الموديل ساب الفكرة الأساسية فاضية، ناخدها من أول قسم بدل ما تطلع فاضية في الشات.
    const mainIdea = String(data.main_idea ?? '').trim() ||
      String(sections[0]?.body ?? '').split(/[.؟!\n]/).map((x: string) => x.trim()).filter(Boolean)[0]?.slice(0, 180) || '';
    const full = [
      mainIdea,
      ...sections.map((s: any) => `\n\n**${String(s.heading ?? '').trim()}**\n${String(s.body ?? '').trim()}` +
        (s.example ? `\nمثال: ${String(s.example).trim()}` : '') +
        (Array.isArray(s.must_keep) && s.must_keep.length ? `\nلازم تحفظ: ${s.must_keep.join(' · ')}` : '') +
        (Array.isArray(s.mistakes) && s.mistakes.length ? `\nأخطاء شائعة: ${s.mistakes.join(' · ')}` : '')),
    ].join('').trim();
    const explanation = String(data.explanation ?? '').trim() || full;
    const ideas = Array.isArray(data.ideas) && data.ideas.length
      ? data.ideas
      : sections.flatMap((s: any) => (Array.isArray(s.must_keep) ? s.must_keep : [])).slice(0, 5);
    const { data: row, error: insErr } = await db.from('lessons').insert({
      user_id: uid, title, bucket, path, source_kind: kind, pages,
      content: text.slice(0, 200000),
      explanation,
      ideas,
      questions: Array.isArray(data.questions) ? data.questions : [],
      sections,
      is_lesson: true,
    }).select().single();
    if (insErr) return json({ ok: false, error: 'save', detail: insErr.message }, 500);
    // الملف اتخزن شرحه في الداتا، فمش محتاجينه في الستوريدج تاني (توفير مساحة، ومنع أورفانز).
    try { await db.storage.from(bucket).remove([path]); } catch { /* مش مشكلة لو فشل */ }
    if (usageId) await db.rpc('ai_finish', { p_usage: usageId, p_provider: p.name, p_status: 'ok', p_attempts: 1 });
    return json({ ok: true, lesson: row });
  }
  return json({ ok: false, error: 'model', message_ar: 'مقدرتش أشرح الدرس دلوقتي، جرّب تاني.' }, 502);
});
