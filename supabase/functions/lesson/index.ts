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

    const { data: res } = await db.rpc('ai_reserve', { p_user: uid, p_kind: 'text' });
    if (!res || res.ok !== true) return json({ ok: false, error: res?.error ?? 'limit', message_ar: 'وصلت لحد رسايل النهاردة، الحد بيتجدد بكرة.' }, 429);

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
      const r = await callProvider(p, key, prompt, 1200, 30000);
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
      return json({ ok: true, score, total, results: data.results, weak: data.weak ?? [], next: data.next ?? [] });
    }
    return json({ ok: false, error: 'model', message_ar: 'مقدرتش أصحح دلوقتي، جرّب تاني.' }, 502);
  }

  // ---------------------------------------------------------------- شرح درس جديد
  const bucket = String(body.bucket ?? 'lessons');
  const path = String(body.path ?? '');
  const title = String(body.title ?? '').trim() || 'درس جديد';
  const persona = String(body.persona ?? '').trim();
  if (!path) return json({ ok: false, error: 'no_file' }, 400);

  const { data: blob, error: dlErr } = await db.storage.from(bucket).download(path);
  if (dlErr || !blob) return json({ ok: false, error: 'download', detail: String(dlErr?.message ?? '') }, 400);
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
    if (text.length < 40) return json({ ok: false, error: 'pdf_empty', message_ar: 'الملف مش فيه نص مقروء، جرّب صورة للدرس.' }, 422);
  }

  const kind = isPdf ? 'pdf' : 'image';
  const { data: res } = await db.rpc('ai_reserve', { p_user: uid, p_kind: kind });
  if (!res || res.ok !== true) return json({ ok: false, error: res?.error ?? 'limit', message_ar: 'وصلت لحد رسايل النهاردة، الحد بيتجدد بكرة.' }, 429);

  const instruction = `الدرس (${title})${persona ? ` — اشرحه بأسلوب: ${persona}` : ''}.`;
  const schema = `ردّك JSON فقط بالشكل:
{"explanation":"شرح مبسط بالعربي في ٤-٦ سطور",
 "ideas":["فكرة ١","فكرة ٢","فكرة ٣","فكرة ٤","فكرة ٥"],
 "questions":[{"id":1,"type":"mcq","q":"السؤال","options":["أ","ب","ج","د"],"answer":"أ","why":"ليه ده الصح"},
              {"id":5,"type":"open","q":"سؤال مفتوح","answer":"الإجابة النموذجية"}]}
خمسة أسئلة بالظبط: ٤ اختيار من متعدد + ١ مفتوح. عربي فصيح بسيط، أرقام عربية في النص.`;

  const messages: any[] = [{ role: 'system', content: 'أنت مساعد دراسي عربي. ردّك JSON فقط بدون أي كلام حواليه.' }];
  if (isPdf) {
    messages.push({ role: 'user', content: `${instruction}\n\nنص الدرس:\n${text.slice(0, 24000)}\n\n${schema}` });
  } else {
    const b64 = btoa(String.fromCharCode(...bytes.subarray(0, Math.min(bytes.length, 6 * 1024 * 1024))));
    messages.push({
      role: 'user',
      content: [
        { type: 'text', text: `${instruction}\n\nاقرا الصورة (درس/صفحة كتاب) واشرحها.\n\n${schema}` },
        { type: 'image_url', image_url: { url: `data:${blob.type || 'image/jpeg'};base64,${b64}` } },
      ],
    });
  }

  for (const p of list) {
    if (!isPdf && !p.supports_images) continue;
    const key = await providerKey(db, p);
    if (!key) continue;
    const r = await callProvider(p, key, messages, 2600, 60000);
    if (!r.ok) { continue; }
    const data = parseJson(r.content);
    if (!data || !data.explanation || !Array.isArray(data.questions)) continue;
    const { data: row, error: insErr } = await db.from('lessons').insert({
      user_id: uid, title, bucket, path, source_kind: kind, pages,
      content: text.slice(0, 200000),
      explanation: String(data.explanation),
      ideas: data.ideas ?? [],
      questions: data.questions,
    }).select().single();
    if (insErr) return json({ ok: false, error: 'save', detail: insErr.message }, 500);
    return json({ ok: true, lesson: row });
  }
  return json({ ok: false, error: 'model', message_ar: 'مقدرتش أشرح الدرس دلوقتي، جرّب تاني.' }, 502);
});
