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

// كل إرسال بيتسجل: عشان نقدر نثبت إن الرسالة خرجت ولا لأ ولأي عنوان.
const logSend = async (admin: any, kind: string, to: string, ok: boolean, detail: string) => {
  try {
    await admin.from('email_send_log').insert({ kind, to_addr: to, ok, detail: String(detail).slice(0, 600) });
  } catch { /* التسجيل عمره ما يوقف التسجيل */ }
};

const APP_LINK = 'com.daira.app://confirm';


/// رسالة تأكيد الإيميل بشكل دايرا: خلفية غامقة، لوجو، كارت، وزرار دهبي.
/// الستايل inline كله لأن عملاء البريد بيعملوا فلترة لـ<style>.
const LOGO = 'https://nwcbwtfwxbiyyqmkcwtk.supabase.co/storage/v1/object/public/brand/logo.png';
function mailHtml(name: string, link: string): string {
  const esc = (v: string) => v.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
  const btn = "display:inline-block;background:#E0A63C;color:#131722;text-decoration:none;" +
    "font-weight:bold;font-size:16px;padding:14px 38px;border-radius:14px;";
  const p = "margin:0 0 12px;font-size:15px;line-height:2;color:#cfcabd;";
  const small = "margin:14px 0 0;font-size:12px;line-height:1.9;color:#7e8290;word-break:break-all;";
  return `<div dir="rtl" style="margin:0;padding:34px 14px 30px;background:#0d1017;font-family:Tahoma,Arial,sans-serif;text-align:center">
  <img src="${LOGO}" width="72" height="72" alt="دايرة" style="display:block;margin:0 auto 14px;border-radius:20px;width:72px;height:72px">
  <div style="font-size:25px;font-weight:bold;color:#F5EFE2;letter-spacing:-0.5px">دايرة</div>
  <div style="font-size:12px;color:#8c8f98;margin:6px 0 24px">مساحتك للمذاكرة وأصحابك</div>
  <div style="background:#151a24;border:1px solid #232936;border-radius:22px;padding:26px 20px 22px;text-align:right">
    <div style="font-size:19px;font-weight:bold;color:#F5EFE2;margin:0 0 14px">تأكيد إيميلك</div>
    <p style="${p}">أهلًا ${esc(name)}،</p>
    <p style="${p}">اضغط على الزرار ده عشان تأكّد إيميلك وتفعّل حسابك على دايرة:</p>
    <div style="text-align:center;margin:6px 0 20px"><a href="${esc(link)}" style="${btn}">تأكيد الإيميل</a></div>
    <p style="${small}">لو الزرار مش شغال، انسخ اللينك ده في المتصفح:<br>${esc(link)}</p>
    <p style="${small}">لو مش إنت اللي سجّلت، تجاهل الرسالة.</p>
  </div>
</div>`;
}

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
  // البحث بالإيميل مباشرة في auth.users بدل listUsers (اللي بيرجّع أول ٢٠٠ بس).
  const { data: found } = await admin.rpc('user_by_email', { p: email });
  const hit = Array.isArray(found) ? found[0] : found;
  const existing = hit ? { id: hit.id, email_confirmed_at: hit.confirmed } : null;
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
  let storedName = '';
  if (existing) {
    const { data: pr } = await admin.from('profiles').select('name').eq('id', existing.id).maybeSingle();
    storedName = String(pr?.name ?? '');
  }
  const displayName = name || storedName.trim() || 'بيك';
  const html = mailHtml(displayName, deep);
  try {
    const info = await tx.sendMail({
      from: `دايرة <${from}>`,
      to: email,
      subject: 'تأكيد إيميلك على دايرة',
      html,
      text: `أكد إيميلك على دايرة: ${deep}`,
    });
    await logSend(admin, 'signup_confirm', email, true,
      `${String((info as any)?.response ?? 'accepted')} | id=${String((info as any)?.messageId ?? '')} | from=${from}`);
  } catch (e) {
    // الحساب اتعمل خلاص — فشل إرسال الإيميل مينفعش يرجّع خطأ للتسجيل.
    // بنقول للتطبيق: الحساب موجود بس الإيميل مطلعش، وهو بيعرض «ابعت تاني».
    console.error('signup mail failed', String(e).slice(0, 300));
    await logSend(admin, 'signup_confirm', email, false, String(e));
    return json({ ok: true, sent: false, mail_failed: true, detail: String(e).slice(0, 200) });
  }
  return json({ ok: true, sent: true });
});
