// توكن مكالمة صوتية لغرفة مذاكرة على LiveKit.
// المفتاح والسر بيقروا من secrets الدالة، ومش بيوصلوا للتطبيق أبداً.
const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });
}

function b64url(bytes: Uint8Array): string {
  let s = '';
  for (const b of bytes) s += String.fromCharCode(b);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function enc(obj: unknown): string {
  return b64url(new TextEncoder().encode(JSON.stringify(obj)));
}

async function signJwt(payload: Record<string, unknown>, secret: string): Promise<string> {
  const head = enc({ alg: 'HS256', typ: 'JWT' });
  const body = enc(payload);
  const key = await crypto.subtle.importKey('raw', new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  const sig = new Uint8Array(await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(`${head}.${body}`)));
  return `${head}.${body}.${b64url(sig)}`;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  try {
    const url = Deno.env.get('SUPABASE_URL')!;
    const anon = Deno.env.get('SUPABASE_ANON_KEY')!;
    const svc = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const auth = req.headers.get('Authorization') ?? '';
    const { createClient } = await import('npm:@supabase/supabase-js@2');
    const userSb = createClient(url, anon, { global: { headers: { Authorization: auth } } });
    const { data: u } = await userSb.auth.getUser();
    const user = u?.user;
    if (!user) return json({ error: 'unauthorized' }, 401);

    const body = await req.json().catch(() => ({}));
    const roomId = Number(body?.room);
    if (!roomId || roomId < 1) return json({ error: 'bad_room' }, 400);

    const db = createClient(url, svc);
    const { data: cfg, error: cfgErr } = await db.from('app_settings').select('value').eq('key', 'voice_live').maybeSingle();
    if (cfgErr) return json({ error: 'db_error', detail: cfgErr.message }, 500);
    if ((cfg?.value ?? '0') !== '1') return json({ error: 'voice_off' }, 503);

    const { data: room, error: roomErr } = await db.from('study_rooms').select('id').eq('id', roomId).maybeSingle();
    if (roomErr) return json({ error: 'db_error', detail: roomErr.message }, 500);
    if (!room) return json({ error: 'not_found' }, 404);

    const { data: mem, error: memErr } = await db.from('study_room_members').select('user_id')
      .eq('room_id', roomId).eq('user_id', user.id).maybeSingle();
    if (memErr) return json({ error: 'db_error', detail: memErr.message }, 500);
    if (!mem) return json({ error: 'not_member' }, 403);

    const { data: prof, error: profErr } = await db.from('profiles').select('name, plan, plan_until').eq('id', user.id).maybeSingle();
    if (profErr) return json({ error: 'db_error', detail: profErr.message }, 500);
    const plan = String(prof?.plan ?? 'free');
    const until = prof?.plan_until ? Date.parse(prof.plan_until) : null;
    const active = plan === 'pro' || (plan === 'plus' && until !== null && until > Date.now());
    if (plan !== 'pro') return json({ error: 'plan_required' }, 402);

    const key = Deno.env.get('LIVEKIT_API_KEY');
    const secret = Deno.env.get('LIVEKIT_API_SECRET');
    const lkUrl = Deno.env.get('LIVEKIT_URL');
    if (!key || !secret || !lkUrl) return json({ error: 'voice_not_configured' }, 503);

    const now = Math.floor(Date.now() / 1000);
    const name = `${roomId}`;
    const token = await signJwt({
      iss: key,
      sub: user.id,
      name: String(prof?.name ?? ''),
      nbf: now - 10,
      exp: now + 7200,
      video: { room: `room-${name}`, roomJoin: true, canPublish: true, canSubscribe: true },
    }, secret);

    return json({ url: lkUrl, token, room: `room-${name}`, plan, active });
  } catch (e) {
    return json({ error: 'server_error', detail: String(e) }, 500);
  }
});
