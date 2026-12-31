// تغيير إيميل الحساب: رسالة تأكيد منسّقة على الإيميل القديم، والتغيير مبيحصلش غير لما التوكن يتستخدم.
// الأسرار: GMAIL_USER, GMAIL_APP_PASSWORD (وSUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY موجودين افتراضياً)
import { createClient } from 'npm:@supabase/supabase-js@2';
import nodemailer from 'npm:nodemailer@6';

const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
const GMAIL_USER = Deno.env.get('GMAIL_USER') ?? '';
const GMAIL_PASS = Deno.env.get('GMAIL_APP_PASSWORD') ?? '';
// العنوان اللي بيظهر للمستخدم كمرسل؛ لو مش متظبط بيبقى نفس حساب الإرسال.
const MAIL_FROM = Deno.env.get('MAIL_FROM') ?? GMAIL_USER;
const mailReady = !!(GMAIL_USER && GMAIL_PASS);

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...cors, 'Content-Type': 'application/json' } });

// كل إرسال بيتسجل: عشان نقدر نثبت إن الرسالة خرجت ولا لأ، ومن غير ما نعطّل التغيير.
const logSend = async (admin: any, kind: string, to: string, ok: boolean, detail: string, extra: Record<string, unknown> = {}) => {
  try {
    await admin.from('email_send_log').insert({ kind, to_addr: to, ok, detail: detail.slice(0, 600), ...extra });
  } catch { /* التسجيل عمره ما يوقف التغيير */ }
};
async function sha(v: string): Promise<string> {
  const d = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(v));
  return [...new Uint8Array(d)].map((x) => x.toString(16).padStart(2, '0')).join('');
}

/// توكن عشوائي ٣٢ بايت (٢٥٦ بت) بصيغة آمنة في الرابط
function newToken(): string {
  const b = new Uint8Array(32);
  crypto.getRandomValues(b);
  return btoa(String.fromCharCode(...b)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

const LOGO_B64 = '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';

// listUsers افتراضيًا أول ٥٠ مستخدم بس — لازم نصفح عشان مانقولش إن إيميل متاح وهو مستخدم.
async function allUsers(admin: any, limitPages = 20): Promise<any[]> {
  const out: any[] = [];
  for (let page = 1; page <= limitPages; page++) {
    const { data, error } = await admin.auth.admin.listUsers({ page, perPage: 1000 });
    if (error) break;
    const users = data?.users ?? [];
    out.push(...users);
    if (users.length < 1000) break;
  }
  return out;
}

// أي قيمة جاية من المستخدم بتتحط في HTML لازم تتـescape (الإيميل ممكن يحتوي < >).
function esc(s: string): string {
  return String(s ?? '')
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;').replace(/'/g, '&#39;');
}

function card(title: string, line1: string, body: string, footer = 'Daira · دايرة'): string {
  const cream = '#F5EFE2', soft = '#9AA3B2', cardBg = '#0E1119', inner = '#161B28', mint = '#63D9B0';
  return `<!doctype html><html dir="rtl" lang="ar"><head><meta charset="utf-8"><meta name="color-scheme" content="light dark"><meta name="supported-color-schemes" content="light dark"></head>
<body style="margin:0;padding:24px 12px;background:#EEF0F4;">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="border-collapse:collapse;">
<tr><td align="center">
<table role="presentation" width="480" cellpadding="0" cellspacing="0" style="width:480px;max-width:100%;border-collapse:separate;background:${cardBg};border-radius:22px;padding:0;">
<tr><td align="center" style="padding:28px 24px 6px 24px;">
  <img src="cid:dairalogo" width="72" height="72" alt="Daira" style="display:block;border:0;outline:none;width:72px;height:72px;border-radius:18px;">
</td></tr>
<tr><td align="center" style="padding:14px 24px 0 24px;font-family:Tahoma,Arial,sans-serif;color:${cream};font-size:19px;font-weight:bold;">${title}</td></tr>
<tr><td align="center" style="padding:6px 24px 0 24px;font-family:Tahoma,Arial,sans-serif;color:${soft};font-size:13px;line-height:1.7;">${line1}</td></tr>
<tr><td align="center" style="padding:20px 24px 0 24px;">
  <table role="presentation" cellpadding="0" cellspacing="0" style="border-collapse:separate;background:${inner};border-radius:16px;"><tr><td style="padding:4px;">
  <a href="${body}" style="display:inline-block;padding:14px 30px;border-radius:12px;background:${mint};color:#08110D;font-family:Tahoma,Arial,sans-serif;font-size:15px;font-weight:bold;text-decoration:none;">أكّد تغيير الإيميل</a>
  </td></tr></table>
</td></tr>
<tr><td align="center" style="padding:16px 24px 0 24px;font-family:Tahoma,Arial,sans-serif;color:${soft};font-size:12.5px;">الرابط صالح ساعة واحدة · استخدام مرة واحدة</td></tr>
<tr><td align="center" style="padding:18px 26px 0 26px;"><div style="height:1px;background:#232A3A;line-height:1px;font-size:0;">&nbsp;</div></td></tr>
<tr><td align="center" style="padding:16px 26px 0 26px;font-family:Tahoma,Arial,sans-serif;color:${cream};font-size:13.5px;line-height:1.8;">لو مش انت اللي طلبت، متعملش حاجة: إيميلك القديم هيفضل هو اللي بتدخل بيه ومش هيتغير حاجة.</td></tr>
<tr><td align="center" style="padding:18px 24px 26px 24px;font-family:Tahoma,Arial,sans-serif;color:#5F6B80;font-size:11.5px;">${footer}</td></tr>
</table>
</td></tr></table></body></html>`;
}

/// إشعار بعد ما التغيير يتم فعلاً — بيروح للعنوان الجديد
function noticeCard(newEmail: string, oldEmail: string): string {
  const cream = '#F5EFE2', soft = '#9AA3B2', cardBg = '#0E1119', inner = '#161B28', mint = '#63D9B0';
  return `<!doctype html><html dir="rtl" lang="ar"><head><meta charset="utf-8"><meta name="color-scheme" content="light dark"></head>
<body style="margin:0;padding:24px 12px;background:#EEF0F4;"><table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="border-collapse:collapse;"><tr><td align="center">
<table role="presentation" width="480" cellpadding="0" cellspacing="0" style="width:480px;max-width:100%;border-collapse:separate;background:${cardBg};border-radius:22px;">
<tr><td align="center" style="padding:28px 24px 6px 24px;"><img src="cid:dairalogo" width="72" height="72" alt="Daira" style="display:block;border:0;width:72px;height:72px;border-radius:18px;"></td></tr>
<tr><td align="center" style="padding:14px 24px 0 24px;font-family:Tahoma,Arial,sans-serif;color:${cream};font-size:19px;font-weight:bold;">إيميلك في دايرة اتغيّر</td></tr>
<tr><td align="center" style="padding:10px 26px 0 26px;font-family:Tahoma,Arial,sans-serif;color:${cream};font-size:13.5px;line-height:1.9;">الإيميل ده بقى إيميل حسابك في دايرة بدل <span dir="ltr" style="color:${mint};">${esc(oldEmail)}</span>.</td></tr>
<tr><td align="center" style="padding:14px 26px 0 26px;font-family:Tahoma,Arial,sans-serif;color:${soft};font-size:13px;line-height:1.8;">من دلوقتي بتدخل بالإيميل الجديد ده. لو مش انت اللي عملت التغيير، كلّمنا على طول.</td></tr>
<tr><td align="center" style="padding:20px 24px 26px 24px;font-family:Tahoma,Arial,sans-serif;color:#5F6B80;font-size:11.5px;">Daira · دايرة</td></tr>
</table></td></tr></table></body></html>`;
}

function transport() {
  return nodemailer.createTransport({ host: 'smtp.gmail.com', port: 465, secure: true, auth: { user: GMAIL_USER, pass: GMAIL_PASS } });
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  let body: Record<string, string> = {};
  try { body = await req.json(); } catch { return json({ ok: false, reason: 'bad_request' }, 400); }
  const action = body.action ?? 'request';

  // ---------- طلب تغيير ----------
  if (action === 'request') {
    const auth = req.headers.get('Authorization') ?? '';
    const jwt = auth.replace(/^Bearer\s+/i, '');
    const { data: who } = await admin.auth.getUser(jwt);
    const user = who?.user;
    if (!user) return json({ ok: false, reason: 'unauthorized' }, 401);

    const newEmail = (body.email ?? '').trim().toLowerCase();
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(newEmail)) return json({ ok: false, reason: 'bad_email' }, 400);
    const oldEmail = (user.email ?? '').toLowerCase();
    if (newEmail === oldEmail) return json({ ok: false, reason: 'same_email' }, 400);
    if (!mailReady) {
      await logSend(admin, 'confirm_request', oldEmail, false, 'mail_not_configured', { user_id: user.id, new_email: newEmail });
      return json({ ok: false, reason: 'mail_not_configured' }, 500);
    }

    // حد أقصى ٣ طلبات في الساعة
    const since = new Date(Date.now() - 60 * 60 * 1000).toISOString();
    const { count } = await admin.from('email_changes').select('id', { count: 'exact', head: true })
      .eq('user_id', user.id).gte('created_at', since);
    if ((count ?? 0) >= 3) return json({ ok: true, sent: true });   // مش بنقول حاجة عن السبب

    // لو العنوان الجديد مستخدم بالفعل: منبعتش ومنقولش — الرد واحد في كل الحالات
    let taken = false;
    const { data: prof } = await admin.from('profiles').select('id').ilike('email', newEmail).limit(1);
    if ((prof ?? []).length > 0) taken = true;
    if (!taken) {
      const users = await allUsers(admin);
      taken = users.some((u) => (u.email ?? '').toLowerCase() === newEmail && u.id !== user.id);
    }
    if (taken) return json({ ok: true, sent: true });

    // إبطال أي طلب قديم لسه مفتوح
    await admin.from('email_changes').update({ used_at: new Date().toISOString() })
      .eq('user_id', user.id).is('used_at', null);

    const token = newToken();
    const { error } = await admin.from('email_changes').insert({
      user_id: user.id, old_email: oldEmail, new_email: newEmail,
      token_hash: await sha(token), expires_at: new Date(Date.now() + 60 * 60 * 1000).toISOString(),
    });
    if (error) return json({ ok: false, reason: 'db_error' }, 500);

    const link = `com.daira.app://confirm?t=${token}`;
    try {
      const info = await transport().sendMail({
        from: `Daira <${MAIL_FROM}>`, to: oldEmail, subject: 'تأكيد تغيير إيميلك في دايرة',
        text: `انت طلبت تغيّر إيميل حسابك في دايرة.\nمن: ${oldEmail}\nإلى: ${newEmail}\nافتح الرابط ده خلال ساعة عشان نكمّل التغيير:\n${link}\n\nلو مش انت اللي طلبت، متعملش حاجة: إيميلك القديم هيفضل هو اللي بتدخل بيه ومش هيتغير حاجة.\n\nدايرة · Daira`,
        html: card('تأكيد تغيير إيميلك في دايرة', `من: <span dir="ltr" style="unicode-bidi:isolate;">${esc(oldEmail)}</span><br>إلى: <span dir="ltr" style="unicode-bidi:isolate;">${esc(newEmail)}</span>`, link),
        attachments: [{ filename: 'daira.png', content: LOGO_B64, encoding: 'base64', cid: 'dairalogo' }],
      });
      await logSend(admin, 'confirm_request', oldEmail, true, String((info as any)?.response ?? 'accepted'), { user_id: user.id, new_email: newEmail, message_id: String((info as any)?.messageId ?? '') });
    } catch (e) {
      console.error('email_change_send_failed', String(e));
      await logSend(admin, 'confirm_request', oldEmail, false, String(e), { user_id: user.id, new_email: newEmail });
      return json({ ok: false, reason: 'send_failed' }, 500);
    }
    return json({ ok: true, sent: true });
  }

  // ---------- تأكيد بالتوكن ----------
  if (action === 'confirm') {
    const token = (body.token ?? '').trim();
    if (token.length < 20) return json({ ok: false, reason: 'invalid' }, 400);
    const h = await sha(token);
    const now = new Date().toISOString();

    // الخطوة ١: اللينك اللي راح للإيميل القديم. مش بنغيّر حاجة هنا —
    // بنبعت لينك تاني للإيميل الجديد، والتغيير بيحصل بس لما التاني يتفتح.
    const { data: step1 } = await admin.from('email_changes').select('*')
      .eq('token_hash', h).is('used_at', null).gte('expires_at', now).limit(1);
    const first = (step1 ?? [])[0];
    if (first) {
      if (!mailReady) return json({ ok: false, reason: 'mail_not_configured' }, 500);
      const t2 = newToken();
      await admin.from('email_changes')
        .update({
          old_ok_at: now,
          token_hash: null,
          token2_hash: await sha(t2),
          expires_at: new Date(Date.now() + 60 * 60 * 1000).toISOString(),
        })
        .eq('id', first.id);
      const link2 = `com.daira.app://confirm?t=${t2}`;
      try {
        await transport().sendMail({
          from: `Daira <${MAIL_FROM}>`, to: first.new_email, subject: 'أكّد إيميلك الجديد في دايرة',
          text: `انت طلبت تحوّل حسابك في دايرة للإيميل ده.\nافتح الرابط خلال ساعة عشان نكمّل التغيير:\n${link2}\n\nلو مش انت، تجاهل الرسالة وإيميلك القديم هيفضل زي ما هو.\n\nدايرة · Daira`,
          html: card('أكّد إيميلك الجديد', `افتح الرابط ده عشان نكمّل تحويل حسابك من <span dir="ltr">${esc(first.old_email)}</span> للإيميل الجديد.`, link2),
          attachments: [{ filename: 'daira.png', content: LOGO_B64, encoding: 'base64', cid: 'dairalogo' }],
        });
        await logSend(admin, 'change_verify_new', first.new_email, true, 'sent', { user_id: first.user_id });
      } catch (e) {
        console.error('email_change_step2_send_failed', String(e));
        await logSend(admin, 'change_verify_new', first.new_email, false, String(e), { user_id: first.user_id });
        return json({ ok: false, reason: 'send_failed' }, 500);
      }
      return json({ ok: true, step: 'verify_new' });
    }

    // الخطوة ٢: لينك الإيميل الجديد — هنا بس بنغيّر.
    const { data: step2 } = await admin.from('email_changes').select('*')
      .eq('token2_hash', h).not('old_ok_at', 'is', null).is('used_at', null).gte('expires_at', now).limit(1);
    const row = (step2 ?? [])[0];
    if (!row) {
      const { data: old } = await admin.from('email_changes').select('id,expires_at,used_at,token_hash,token2_hash')
        .or(`token_hash.eq.${h},token2_hash.eq.${h}`).limit(1);
      const seen = (old ?? [])[0];
      if (seen?.used_at) return json({ ok: false, reason: 'already_used' });
      if (seen) return json({ ok: false, reason: 'expired' });
      return json({ ok: false, reason: 'invalid' });
    }

    // قفل ذرّي: أول طلب بس اللي بياخد الصف، فمينفعش نفس اللينك يتستخدم مرتين.
    // الحجز بيحصل قبل أي تغيير في auth أو identities أو profiles.
    const { data: claimed } = await admin.from('email_changes')
      .update({ used_at: new Date().toISOString() })
      .eq('id', row.id).is('used_at', null).select('id');
    if (!claimed || claimed.length === 0) return json({ ok: false, reason: 'already_used' });

    // الإيميل الجديد ممكن يكون مسجّل كـ identity قديمة على نفس الحساب، وساعتها
    // GoTrue بيرفض التحديث من غير رسالة واضحة. بنشيل التعارض الأول وبعدين بنحدّث.
    try {
      await admin.from('identities')
        .update({ identity_data: { email: row.old_email } })
        .eq('user_id', row.user_id).eq('provider', 'email');
    } catch { /* تجاهل */ }

    let { error } = await admin.auth.admin.updateUserById(row.user_id, { email: row.new_email, email_confirm: true });
    if (error) {
      try {
        await admin.from('identities')
          .update({ identity_data: { email: row.old_email } })
          .eq('user_id', row.user_id).eq('provider', 'email');
      } catch { /* تجاهل */ }
      const retry = await admin.auth.admin.updateUserById(row.user_id, { email: row.new_email, email_confirm: true });
      error = retry.error;
    }
    if (error) {
      console.error('email_change_update_failed', error.message);
      await logSend(admin, 'change_confirm', row.new_email, false, `update_failed: ${error.message}`, { user_id: row.user_id });
      // الحجز بيترجع عشان اللينك يفضل صالح لو التحديث نفسه فشل (مفيش أي تغيير اتعمل).
      await admin.from('email_changes').update({ used_at: null }).eq('id', row.id);
      return json({ ok: false, reason: 'update_failed' }, 500);
    }
    try {
      await admin.from('identities')
        .update({ identity_data: { email: row.new_email } })
        .eq('user_id', row.user_id).eq('provider', 'email');
    } catch { /* تجاهل */ }
    await admin.from('profiles').update({ email: row.new_email }).eq('id', row.user_id);

    if (!mailReady) {
      await logSend(admin, 'change_notice', row.new_email, false, 'mail_not_configured', { user_id: row.user_id });
    }
    try {
      const info2 = await transport().sendMail({
        from: `Daira <${MAIL_FROM}>`, to: row.new_email, subject: 'إيميلك في دايرة اتغيّر',
        text: `الإيميل ده بقى إيميل حسابك في دايرة بدل ${row.old_email}. من دلوقتي بتدخل بيه.\nلو مش انت اللي عملت التغيير، كلّمنا على طول.\n\nدايرة · Daira`,
        html: noticeCard(row.new_email, row.old_email),
        attachments: [{ filename: 'daira.png', content: LOGO_B64, encoding: 'base64', cid: 'dairalogo' }],
      });
      await logSend(admin, 'change_notice', row.new_email, true, String((info2 as any)?.response ?? 'accepted'), { user_id: row.user_id, message_id: String((info2 as any)?.messageId ?? '') });
    } catch (e) { await logSend(admin, 'change_notice', row.new_email, false, String(e), { user_id: row.user_id }); }

    return json({ ok: true, changed: true });
  }

  return json({ ok: false, reason: 'bad_action' }, 400);
});
