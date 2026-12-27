// تسجيل بإيميل تأكيد: بيعمل المستخدم من السيرفر، بيولّد توكن تأكيد،
// وبيبعت اللينك على نفس الـSMTP بتاع استعادة كلمة السر (GMAIL_*).
import { createClient } from 'npm:@supabase/supabase-js@2';
import nodemailer from 'npm:nodemailer@6';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } });

const APP_LINK = 'com.daira.app://confirm';

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  let body: Record<string, unknown> = {};
  try {
    body = await req.json();
  } catch {
    return json({ ok: false, error: 'bad_body' }, 400);
  }
  const email = String(body.email ?? '').trim().toLowerCase();
  const password = String(body.password ?? '');
  const name = String(body.name ?? '').trim();
  const invite = String(body.invite ?? '').trim();
  const resend = body.resend === true;
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) return json({ ok: false, error: 'bad_email' }, 400);
  if (!resend && password.length < 6) return json({ ok: false, error: 'weak_password' }, 400);

  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
    auth: { persistSession: false },
  });

  // 1) المستخدم: يتعمل مرة واحدة، ولو موجود ومتأكد نرفض.
  const { data: list } = await admin.auth.admin.listUsers({ page: 1, perPage: 200 });
  const existing = list?.users?.find((u) => (u.email ?? '').toLowerCase() === email);
  if (existing?.email_confirmed_at) return json({ ok: false, error: 'already_confirmed' }, 409);
  if (!existing) {
    if (!invite) return json({ ok: false, error: 'invite_required' }, 400);
    // كود الدعوة لازم يكون صح — مش أي نص (التطبيق بيتحقق، والسيرفر كمان).
    const { data: inv, error: invErr } = await admin.rpc('check_invite', { p_code: invite });
    if (invErr || inv !== true) return json({ ok: false, error: 'invalid_invite' }, 400);
    const { error } = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: false,
      user_metadata: { name, invite, rules: true },
    });
    if (error) return json({ ok: false, error: error.message }, 400);
  }

  // 2) توكن التأكيد + لينك التطبيق.
  const { data: link, error: lerr } = await admin.auth.admin.generateLink({
    type: 'signup',
    email,
    password: password || undefined,
    options: { redirectTo: APP_LINK },
  });
  if (lerr) return json({ ok: false, error: lerr.message }, 400);
  const props = (link as any)?.properties ?? {};
  const tokenHash = props.hashed_token ?? '';
  if (!tokenHash) return json({ ok: false, error: 'no_token' }, 500);
  // اللينك اللي بيتبعت لازم يبقى https: جيميل مش بيفعّل روابط السكيم (com.daira.app://).
  // سوبابيز بتتحقق من التوكن وترجّع 303 على com.daira.app://confirm#access_token=...
  // والتطبيق بيقرا التوكن من الـfragment ويدخّل المستخدم.
  const deep = props.action_link || `${APP_LINK}?token_hash=${encodeURIComponent(tokenHash)}&type=signup`;

  // 3) الإيميل على نفس Gmail اللي بيبعت منه استعادة كلمة السر.
  const user = Deno.env.get('GMAIL_USER')!;
  const pass = Deno.env.get('GMAIL_APP_PASSWORD')!;
  const from = Deno.env.get('MAIL_FROM') ?? user;
  const tx = nodemailer.createTransport({ host: 'smtp.gmail.com', port: 465, secure: true, auth: { user, pass } });
  // في «ابعت تاني» الاسم مش بييجي في الطلب، فبناخده من بيانات المستخدم.
  const displayName = name || String((existing?.user_metadata as any)?.name ?? '').trim() || 'بيك';
  const html = `<div dir="rtl" style="font-family:Tahoma,Arial,sans-serif;font-size:16px;line-height:1.9">
  <p>أهلًا ${displayName}،</p>
  <p>اضغط على الزرار ده عشان تأكّد إيميلك وتفعّل حسابك على دايرة:</p>
  <p><a href="${deep}" style="display:inline-block;background:#E0A63C;color:#14171F;padding:12px 22px;border-radius:12px;text-decoration:none;font-weight:bold">تأكيد الإيميل</a></p>
  <p style="color:#666;font-size:13px">لو الزرار مش شغال، انسخ اللينك ده في المتصفح:<br>${deep}</p>
  <p style="color:#666;font-size:13px">لو مش إنت اللي سجلت، تجاهل الرسالة.</p>
  </div>`;
  try {
    await tx.sendMail({
      from: `دايرة <${from}>`,
      to: email,
      subject: 'تأكيد إيميلك على دايرة',
      html,
      text: `أكد إيميلك على دايرة: ${deep}`,
    });
  } catch (e) {
    return json({ ok: false, error: 'mail_failed', detail: String(e).slice(0, 200) }, 502);
  }
  return json({ ok: true, sent: true });
});
