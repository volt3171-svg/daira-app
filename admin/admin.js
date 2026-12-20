const T = {
 ar:{title:'دايرة · لوحة الإدارة',email:'البريد الإلكتروني',password:'كلمة المرور',login:'دخول',logout:'خروج',dash:'نظرة عامة',users:'المستخدمون',reports:'البلاغات',content:'المحتوى',news:'الإعلانات',staff:'الأدوار',invites:'الدعوات', disable:'إيقاف', usesleft:'المتبقي', by:'عامله مين', joined:'اللي دخلوا', optional:'اختياري',audit:'سجل العمليات',
 u:'مستخدم',msgs:'رسالة',groups:'مجموعة',openrep:'بلاغ مفتوح',search:'بحث...',name:'الاسم',contact:'التواصل',points:'النقاط',status:'الحالة',role:'الدور',actions:'إجراءات',view:'عرض',ban:'حظر',suspend:'إيقاف',activate:'تفعيل',
 reason:'السبب',cancel:'إلغاء',save:'حفظ',amount:'المقدار (سالب للخصم)',adjust:'تعديل النقاط',del:'حذف',resolve:'تم الحل',dismiss:'تجاهل',reopen:'إعادة فتح',reporter:'المُبلّغ',target:'المُبلَّغ عنه',type:'النوع',time:'الوقت',
 text:'النص',sender:'المرسل',convo:'المحادثة',deleted:'محذوف',members:'أعضاء',newpost:'إعلان جديد',ttl:'العنوان',body:'المحتوى',push:'إرسال إشعار',edit:'تعديل',staffhint:'رقم المستخدم (ID) لتعيين دوره',set:'تعيين',
 count:'العدد',maxuses:'عدد الاستخدامات',note:'ملاحظة',gen:'إنشاء أكواد',code:'الكود',uses:'الاستخدام',revoke:'إلغاء الكود',who:'المسؤول',what:'الإجراء',details:'التفاصيل',lang:'English',confirm:'متأكد؟',done:'تم',
 user:'مستخدم',message:'رسالة',group:'مجموعة',open:'مفتوح',resolved:'تم الحل',dismissed:'متجاهَل',active:'نشط',suspended:'موقوف',banned:'محظور',moderator:'مشرف',super_admin:'مدير عام',history:'سجل النقاط',all:'الكل',bad_credentials:'بيانات الدخول غير صحيحة',forbidden:'غير مسموح',negative_balance:'الرصيد لا يمكن أن يكون سالباً'},
 en:{title:'Daira · Admin',email:'Email',password:'Password',login:'Log in',logout:'Log out',dash:'Overview',users:'Users',reports:'Reports',content:'Content',news:'Announcements',staff:'Roles',invites:'Invites', disable:'Disable', usesleft:'Left', by:'Made by', joined:'Joined', optional:'optional',audit:'Audit log',
 u:'users',msgs:'messages',groups:'groups',openrep:'open reports',search:'Search...',name:'Name',contact:'Contact',points:'Points',status:'Status',role:'Role',actions:'Actions',view:'View',ban:'Ban',suspend:'Suspend',activate:'Activate',
 reason:'Reason',cancel:'Cancel',save:'Save',amount:'Amount (negative to deduct)',adjust:'Adjust points',del:'Delete',resolve:'Resolve',dismiss:'Dismiss',reopen:'Reopen',reporter:'Reporter',target:'Reported',type:'Type',time:'Time',
 text:'Text',sender:'Sender',convo:'Conversation',deleted:'deleted',members:'members',newpost:'New announcement',ttl:'Title',body:'Body',push:'Send push notification',edit:'Edit',staffhint:'User ID to set role for',set:'Set',
 count:'Count',maxuses:'Max uses',note:'Note',gen:'Generate codes',code:'Code',uses:'Uses',revoke:'Revoke',who:'Admin',what:'Action',details:'Details',lang:'عربي',confirm:'Sure?',done:'Done',
 user:'user',message:'message',group:'group',open:'open',resolved:'resolved',dismissed:'dismissed',active:'active',suspended:'suspended',banned:'banned',moderator:'moderator',super_admin:'super admin',history:'Points history',all:'All'}};
let lang = localStorage.lang || 'ar', tok = localStorage.atok, user = null, page = 'dash';
const t = k => T[lang][k] || k, root = document.getElementById('root');
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const CFG = window.DAYRA, H = k => ({ apikey: CFG.key, Authorization: 'Bearer ' + (k || CFG.key), 'Content-Type': 'application/json' });
async function rpc(fn, args) {
  const r = await fetch(CFG.url + '/rest/v1/rpc/' + fn, { method: 'POST', headers: H(tok), body: JSON.stringify(args || {}) });
  const j = await r.json().catch(() => null);
  if (r.status === 401) { await refresh(); if (tok) return rpc(fn, args); logout(); throw new Error('unauthorized'); }
  if (!r.ok) { const m = (j && (j.message || j.hint)) || 'error'; const code = ['forbidden', 'not_found', 'negative_balance', 'reason_required'].find(c => m.includes(c)) || m; toast(t(code) || code); throw new Error(code); }
  return j;
}
async function refresh() {
  const rt = localStorage.arefresh; if (!rt) { tok = null; return; }
  const r = await fetch(CFG.url + '/auth/v1/token?grant_type=refresh_token', { method: 'POST', headers: H(), body: JSON.stringify({ refresh_token: rt }) });
  if (!r.ok) { tok = null; return; }
  const j = await r.json(); tok = j.access_token; localStorage.atok = tok; localStorage.arefresh = j.refresh_token;
}
const one = r => Array.isArray(r) ? r[0] : r;
// textareas size to their content so the last line is never cut off
function autoGrow() {
  document.querySelectorAll('main textarea').forEach(t => { t.style.height = 'auto'; t.style.height = Math.min(t.scrollHeight + 6, Math.round(window.innerHeight * 0.6)) + 'px'; });
}
window.addEventListener('resize', () => setTimeout(autoGrow, 120));
// Provider test runs in the edge function, which holds the keys (the dashboard never sees them).
async function aiTest(id) {
  const r = await fetch(CFG.url + '/functions/v1/ai-chat', { method: 'POST', headers: H(tok), body: JSON.stringify({ action: 'test', provider_id: id }) });
  return await r.json().catch(() => ({}));
}
// Same routes the dashboard used before; each one maps to a database function.
async function api(m, p, b) {
  const [path, qs] = p.split('?'); const q = new URLSearchParams(qs || ''); const s = path.split('/').filter(Boolean);
  switch (s[0]) {
    case 'me': return one(await rpc('admin_me'));
    case 'stats': return rpc('admin_stats');
    case 'users':
      if (s.length === 1) return rpc('admin_list_users', { p_q: q.get('q') || '' });
      if (s[2] === 'points') return rpc('admin_adjust_points', { p_id: s[1], p_delta: b.delta, p_reason: b.reason });
      if (s[2] === 'status') return rpc('admin_set_status', { p_id: s[1], p_status: b.status, p_reason: b.reason || '' });
      return rpc('admin_user_detail', { p_id: s[1] });
    case 'reports':
      if (m === 'GET') return rpc('admin_list_reports', { p_status: q.get('status') || null });
      return rpc('admin_resolve_report', { p_id: +s[1], p_status: b.status, p_note: b.note || '' });
    case 'messages':
      if (m === 'DELETE') return rpc('admin_delete_message', { p_id: +s[1] });
      return rpc('admin_search_messages', { p_q: q.get('q') || '' });
    case 'groups':
      if (m === 'DELETE') return rpc('admin_delete_group', { p_id: +s[1] });
      return rpc('admin_list_groups');
    case 'posts':
      if (m === 'GET') return rpc('admin_list_posts');
      if (m === 'POST') return rpc('admin_create_post', { p_title: b.title, p_body: b.body });
      if (m === 'PATCH') return rpc('admin_edit_post', { p_id: +s[1], p_title: b.title, p_body: b.body });
      return rpc('admin_delete_post', { p_id: +s[1] });
    case 'staff':
      if (m === 'GET') return rpc('admin_staff');
      return rpc('admin_set_role', { p_id: b.userId, p_role: b.role });
    case 'invites':
      if (m === 'GET') return rpc('admin_invites_full');
      if (m === 'POST' && s[1] === 'make') return rpc('admin_make_invite', { p_code: b.code || '', p_max: b.max_uses, p_note: b.note || '' });
      if (m === 'POST' && s[2] === 'off') return rpc('admin_set_invite_active', { p_code: decodeURIComponent(s[1]), p_active: false });
      if (m === 'POST') return rpc('admin_create_invites', { p_count: b.count, p_max_uses: b.max_uses, p_note: b.note || '' });
      return rpc('admin_revoke_invite', { p_code: decodeURIComponent(s[1]) });
    case 'pitches':
      if (m === 'GET') return rpc('admin_list_pitches');
      if (m === 'DELETE') return rpc('admin_delete_pitch', { p_id: +s[1] });
      return rpc('admin_save_pitch', { p_id: s[1] ? +s[1] : null, p: b });
    case 'slots':
      if (m === 'GET') return rpc('admin_list_slots', { p_pitch: +s[1] });
      if (m === 'DELETE') return rpc('admin_delete_slot', { p_id: +s[1] });
      return rpc('admin_generate_slots', { p_pitch: +s[1], p_weekdays: b.weekdays, p_from: b.from, p_to: b.to, p_minutes: b.minutes });
    case 'bookings':
      if (m === 'GET') return rpc('admin_list_bookings', { p_status: q.get('status') || null, p_date: q.get('date') || null });
      return rpc('admin_set_booking_status', { p_id: +s[1], p_status: b.status, p_note: b.note || '' });
    case 'events':
      if (m === 'GET' && s.length === 1) return rpc('admin_list_events');
      if (s[2] === 'cancel') return rpc('admin_cancel_event', { p_id: +s[1] });
      if (s[2] === 'regs') return rpc('admin_event_regs', { p_id: +s[1] });
      if (s[2] === 'attend') return rpc('admin_mark_attendance', { p_id: +s[1], p_user: b.user, p_present: b.present });
      if (m === 'POST') return rpc('admin_save_event', { p_id: s[1] ? +s[1] : null, p: b });
      return rpc('admin_list_events');
    case 'challenges':
      if (m === 'GET' && s.length === 1) return rpc('admin_list_challenges');
      if (s[2] === 'hide') return rpc('admin_hide_challenge', { p_id: +s[1] });
      if (s[2] === 'delete') return rpc('admin_delete_challenge', { p_id: +s[1] });
      if (m === 'POST') return rpc('admin_save_challenge', { p_id: s[1] ? +s[1] : null, p: b });
      return rpc('admin_list_challenges');
    case 'spots':
      if (m === 'GET' && s.length === 1) return rpc('admin_list_study_spots');
      if (s[2] === 'hide') return rpc('admin_hide_study_spot', { p_id: +s[1] });
      if (s[2] === 'delete') return rpc('admin_delete_study_spot', { p_id: +s[1] });
      if (s[2] === 'ratings') return rpc('admin_list_spot_ratings', { p_spot: +s[1] });
      if (s[2] === 'rating') return rpc('admin_hide_rating', { p_id: +s[1], p_hidden: !!b.hidden });
      if (s[2] === 'offer') return b && b.text ? rpc('admin_save_spot_offer', { p_spot: +s[1], p_text: b.text, p_code: b.code || '' }) : rpc('admin_delete_spot_offer', { p_spot: +s[1] });
      if (m === 'POST') return rpc('admin_save_study_spot', { p_id: s[1] ? +s[1] : null, p: b });
      return rpc('admin_list_study_spots');
    case 'settings':
      if (m === 'GET') return rpc('admin_get_settings');
      return rpc('admin_set_setting', { p_key: b.key, p_value: String(b.value) });
    case 'ai':
      if (s[1] === 'providers') return m === 'GET' ? rpc('admin_ai_providers') : rpc('admin_ai_save_provider', { p_id: +s[2], p: b });
      if (s[1] === 'settings') return m === 'GET' ? rpc('admin_ai_settings') : rpc('admin_ai_set_setting', { p_key: b.key, p_value: b.value });
      if (s[1] === 'stats') return rpc('admin_ai_stats', { p_days: +(q.get('days') || 7) });
      if (s[1] === 'test') return aiTest(b.provider_id);
      if (s[1] === 'key') return rpc('admin_ai_set_key', { p_id: +s[2], p_secret: b.secret });
      if (s[1] === 'keys') return rpc('admin_ai_key_state');
      break;
    case 'mentors':
      if (m === 'GET') return rpc('admin_list_mentors');
      return rpc('admin_set_mentor_status', { p_id: +s[1], p_status: b.status });
    case 'mentors_pending':
      return rpc('admin_pending_mentors');
    case 'est':
      if (s[1] === 'types') return m === 'GET' ? rpc('admin_est_types') : rpc('admin_est_type_save', { p_id: b.id ? +b.id : null, p: b });
      if (m === 'GET') return rpc('admin_est_list', { p_status: q.get('status') || null });
      return rpc('admin_est_review', { p_id: +s[1], p_ok: !!b.ok, p_note: b.note || '' });
    case 'audit': return rpc('admin_audit');
  }
  throw new Error('route');
}
function toast(m) { const d = document.createElement('div'); d.className = 'toast'; d.textContent = m; document.body.append(d); setTimeout(() => d.remove(), 2600); }
function setLang(l) { lang = l; localStorage.lang = l; document.documentElement.lang = l; document.documentElement.dir = l === 'ar' ? 'rtl' : 'ltr'; document.title = t('title'); render(); }
function logout() { localStorage.removeItem('atok'); localStorage.removeItem('arefresh'); tok = null; user = null; render(); }
function modal(html, onMount) { const m = document.createElement('div'); m.className = 'modal'; m.innerHTML = '<div>' + html + '</div>'; m.onclick = e => { if (e.target === m) m.remove(); }; document.body.append(m); onMount && onMount(m); return m; }
const tag = v => `<span class="tag ${esc(v)}">${esc(t(v))}</span>`;
function loginView() {
  root.innerHTML = `<div class="login"><h1>${esc(t('title'))}</h1><label>${t('email')}<input id="e" type="email" autocomplete="username"></label><label>${t('password')}<input id="p" type="password" autocomplete="current-password"></label><p class="err" id="er"></p><button id="go" style="width:100%">${t('login')}</button><p><a href="#" id="lg" style="color:var(--mut)">${t('lang')}</a></p></div>`;
  document.getElementById('lg').onclick = e => { e.preventDefault(); setLang(lang === 'ar' ? 'en' : 'ar'); };
  const go = async () => {
    const r = await fetch(CFG.url + '/auth/v1/token?grant_type=password', { method: 'POST', headers: H(), body: JSON.stringify({ email: e.value.trim().toLowerCase(), password: p.value }) });
    const j = await r.json().catch(() => ({})); if (!r.ok) return er.textContent = t('bad_credentials');
    tok = j.access_token; localStorage.atok = tok; localStorage.arefresh = j.refresh_token;
    try { const me = one(await rpc('admin_me')); if (!me || !me.role || me.role === 'user') throw 0; user = me; render(); } catch { localStorage.removeItem('atok'); localStorage.removeItem('arefresh'); tok = null; er.textContent = t('forbidden'); }
  };
  document.getElementById("go").onclick = go; document.getElementById('p').onkeydown = ev => ev.key === 'Enter' && go();
}
/* ---------- shell: grouped home + bottom nav ---------- */
const NAV = ['dash', 'tasks', 'users', 'products', 'more'];
const NAVL = { dash: 'الرئيسية', tasks: 'طلبات', users: 'مستخدمون', products: 'منتجات', more: 'المزيد' };
const NAVI = { dash: '▦', tasks: '✓', users: '☰', products: '▤', more: '⚙' };
let gqText = '';

function markNav() {
  const on = NAV.includes(page) ? page : 'more';
  document.querySelectorAll('[data-p]').forEach(a => a.classList.toggle('on', a.dataset.p === on));
}

function paint() {
  const m = document.getElementById('main');
  if (!m || !user) return;
  const cr = document.getElementById('crumbs');
  if (cr) cr.innerHTML = NAV.includes(page) ? '' : '<button class="back" id="bk">‹ رجوع</button>';
  const bk = document.getElementById('bk');
  if (bk) bk.onclick = () => { page = 'dash'; render(); };
  const fn = views[page];
  if (!fn) { m.innerHTML = '<p class="mut">الشاشة دي مش موجودة.</p>'; return; }
  Promise.resolve(fn(m, user.role === 'super_admin'))
    .then(() => { setTimeout(autoGrow, 60); markNav(); })
    .catch(e => { console.error(e); m.innerHTML = '<p class="err">حصل خطأ وأنا بجيب البيانات. جرّب تحدّث الصفحة.</p>'; });
}

let repTimer = null, lastRepCount = null;
function startReportWatch() {
  if (repTimer) return;
  repTimer = setInterval(async () => {
    try {
      const n = Number(await rpc('admin_new_reports_count')) || 0;
      if (lastRepCount !== null && n > lastRepCount) {
        const body = 'عندك ' + n + ' بلاغ محتاج مراجعة';
        if (window.Notification && Notification.permission === 'granted') new Notification('دايرة · بلاغ جديد', { body });
        toast(body);
      }
      lastRepCount = n;
    } catch {}
  }, 60000);
}

async function render() {
  if (!tok) return loginView();
  if (!user) { try { user = await api('GET', '/me'); } catch { return loginView(); } }
  startReportWatch();
  if (!NAV.includes(page) && !views[page]) page = 'dash';
  root.innerHTML = `<div class="app">
    <aside class="side">
      <div class="sbrand"><div class="logo">د</div><div><b>لوحة دايرة</b><small>${esc(user.name)} · ${t(user.role)}</small></div></div>
      <nav class="snav">${NAV.map(k => `<a data-p="${k}" class="${page === k ? 'on' : ''}">${NAVI[k]} ${NAVL[k]}</a>`).join('')}</nav>
      <div class="sfoot"><a id="lg">${lang === 'ar' ? 'English' : 'عربي'}</a><a id="lo">${t('logout')}</a></div>
    </aside>
    <div class="body">
      <header class="topbar">
        <div class="tbrand"><div class="logo">د</div><div><b>لوحة دايرة</b><small>${esc(user.name)} · ${t(user.role)}</small></div></div>
        <div class="search"><svg width="15" height="15" viewBox="0 0 15 15" fill="none"><circle cx="6.5" cy="6.5" r="5" stroke="#6F7C88" stroke-width="1.6"/><path d="M10.6 10.6L14 14" stroke="#6F7C88" stroke-width="1.6" stroke-linecap="round"/></svg><input id="gq" autocomplete="off" placeholder="ابحث عن حساب: اسم، يوزر، تليفون، إيميل" value="${esc(gqText)}"></div>
      </header>
      <div id="crumbs"></div>
      <main id="main"></main>
      <nav class="bnav"><div class="bnavin">${NAV.map(k => `<a data-p="${k}" class="${page === k ? 'on' : ''}"><span class="b">${NAVI[k]}</span>${NAVL[k]}</a>`).join('')}</div></nav>
    </div>
  </div>`;
  root.querySelectorAll('[data-p]').forEach(a => a.onclick = () => { page = a.dataset.p; render(); });
  const lg = document.getElementById('lg'), lo = document.getElementById('lo');
  if (lg) lg.onclick = () => setLang(lang === 'ar' ? 'en' : 'ar');
  if (lo) lo.onclick = logout;
  const gq = document.getElementById('gq');
  let to;
  gq.oninput = () => {
    gqText = gq.value;
    clearTimeout(to);
    to = setTimeout(() => {
      const v = gqText.trim();
      if (v.length >= 2) { if (page !== 'find') page = 'find'; paint(); }
      else if (page === 'find') { page = 'dash'; paint(); }
    }, 320);
  };
  paint();
}

const when = s => esc(s ? new Date(s).toLocaleString('ar-EG', { timeZone: 'Africa/Cairo', day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit' }) : '');
const views = {
  async dash(m) { const s = await api('GET', '/stats'); m.innerHTML = `<h2>${t('dash')}</h2><div class="cards">${[['users', s.users, 'u'], ['messages', s.messages, 'msgs'], ['groups', s.groups, 'groups'], ['open', s.open_reports, 'openrep']].map(c => `<div class="card"><b>${c[1]}</b><span>${t(c[2])}</span></div>`).join('')}</div>`; },
  async users(m, su) {
    m.innerHTML = `<h2>${t('users')}</h2><div class="row"><input id="q" placeholder="${t('search')}"></div><div id="tb"></div>`;
    const load = async () => { const us = await api('GET', '/users?q=' + encodeURIComponent(q.value)); tb.innerHTML = `<table><tr><th>#</th><th>${t('name')}</th>${su ? `<th>${t('contact')}</th>` : ''}<th>${t('points')}</th><th>${t('status')}</th><th>${t('role')}</th><th>${t('actions')}</th></tr>${us.map(u => `<tr><td dir="ltr" style="font-size:10px">${u.id}</td><td>${esc(u.name)}<div class="mut">${esc(u.city)} ${esc(u.school)}</div></td>${su ? `<td dir="ltr">${esc(u.phone || '')}<br>${esc(u.email || '')}</td>` : ''}<td>${u.points}</td><td>${tag(u.status)}</td><td>${t(u.role)}</td><td>${su && u.role === 'user' ? `<button class="sm sec" data-a="pts" data-id="${u.id}">${t('adjust')}</button> ${u.status === 'active' ? `<button class="sm sec" data-a="suspended" data-id="${u.id}">${t('suspend')}</button> <button class="sm danger" data-a="banned" data-id="${u.id}">${t('ban')}</button>` : `<button class="sm" data-a="active" data-id="${u.id}">${t('activate')}</button>`}` : ''} <button class="sm sec" data-a="view" data-id="${u.id}">${t('view')}</button></td></tr>`).join('')}</table>`;
      tb.querySelectorAll('button').forEach(b => b.onclick = () => userAct(b.dataset.a, b.dataset.id, load)); };
    let to; q.oninput = () => { clearTimeout(to); to = setTimeout(load, 250); }; load();
  },
  async reports(m) {
    m.innerHTML = `<h2>${t('reports')}</h2><div class="row"><select id="f" style="max-width:200px"><option value="open">${t('open')}</option><option value="resolved">${t('resolved')}</option><option value="dismissed">${t('dismissed')}</option><option value="">${t('all')}</option></select></div><div id="tb"></div>`;
    let seenAt = null;
    try { seenAt = await rpc('admin_reports_seen'); } catch {}
    const isNew = r => seenAt && r.created_at && new Date(r.created_at) > new Date(seenAt);
    const load = async () => { const rs = await api('GET', '/reports?status=' + f.value); tb.innerHTML = `<table><tr><th>#</th><th>${t('type')}</th><th>${t('target')}</th><th>${t('reason')}</th><th>${t('ai_summary')}</th><th>${t('reporter')}</th><th>${t('time')}</th><th>${t('status')}</th><th>${t('actions')}</th></tr>${rs.map(r => { const s = r.snapshot; const desc = r.target_type === 'message' ? esc(s.text) + (s.image ? ' 📷' : '') : r.target_type === 'user' ? esc(s.name) + ' #' + r.target_id : esc(s.name); return `<tr><td>${r.id}</td><td>${t(r.target_type)}${r.ai_severity ? ' · ' + t('sev_' + r.ai_severity) : ''}</td><td>${desc}${r.target_deleted ? ' <span class="tag">' + t('deleted') + '</span>' : ''}</td><td>${esc(r.reason)}${isNew(r) ? ' <span class="tag">جديد</span>' : ''}</td><td>${r.ai_summary ? esc(r.ai_summary) + (r.ai_new_type ? ` <span class="tag">${t('ai_new')}</span>` : '') + (r.needs_human ? ` <span class="tag">${t('ai_view')}</span>` : '') : `<span class="mut">${t('ai_none')}</span>`}</td><td>${esc(r.reporter)}</td><td>${when(r.created_at)}</td><td>${tag(r.status)}</td><td>${r.status === 'open' ? `<button class="sm" data-s="resolved" data-id="${r.id}">${t('resolve')}</button> <button class="sm sec" data-s="dismissed" data-id="${r.id}">${t('dismiss')}</button>` : `<button class="sm sec" data-s="open" data-id="${r.id}">${t('reopen')}</button>`}${r.target_type === 'message' && !r.target_deleted ? ` <button class="sm danger" data-del="${r.target_id}">${t('del')}</button>` : ''}${r.target_type === 'group' && !r.target_deleted ? ` <button class="sm danger" data-delg="${r.target_id}">${t('del')}</button>` : ''}${r.target_type === 'user' ? ` <button class="sm sec" data-view="${r.target_id}">${t('view')}</button>` : ''}${r.ai_summary || r.ai_reply ? ` <button class="sm sec" data-ai="${r.id}">${t('ai_view')}</button>` : ''}</td></tr>`; }).join('')}</table>`;
      tb.querySelectorAll('button[data-s]').forEach(b => b.onclick = async () => { const note = prompt(t('reason')) ?? ''; await api('POST', '/reports/' + b.dataset.id, { status: b.dataset.s, note }); load(); });
      tb.querySelectorAll('button[data-del]').forEach(b => b.onclick = async () => { if (confirm(t('confirm'))) { await api('DELETE', '/messages/' + b.dataset.del); load(); } });
      tb.querySelectorAll('button[data-delg]').forEach(b => b.onclick = async () => { if (confirm(t('confirm'))) { await api('DELETE', '/groups/' + b.dataset.delg); load(); } });
      tb.querySelectorAll('button[data-ai]').forEach(b => b.onclick = () => {
        const r = rs.find(x => String(x.id) === String(b.dataset.ai)); if (!r) return;
        modal(`<h2>${t('ai_view')} · #${r.id}</h2>
          <p><b>${t('type')}:</b> ${esc(r.ai_type || '-')} · ${esc(r.ai_severity || '-')} · ${esc(r.ai_status || '-')}</p>
          <p><b>${t('ai_summary')}:</b> ${esc(r.ai_summary || '-')}</p>
          <p><b>${t('actions')}:</b> ${esc(r.ai_action || '-')}</p>
          <p><b>${t('reason')}:</b> ${esc(r.reason || '')}</p>
          <h3>${t('ai_view')}</h3><div style="white-space:pre-wrap">${esc(r.ai_reply || '-')}</div>
          ${r.needs_human ? `<p class="mut">${t('ai_needshuman')}</p>` : ''}
          <div class="row"><button class="sec" id="ac">${t('cancel')}</button></div>`, md => { md.querySelector('#ac').onclick = () => md.remove(); });
      });
      tb.querySelectorAll('button[data-view]').forEach(b => b.onclick = () => userAct('view', b.dataset.view, load)); };
    f.onchange = load; load();
  },
  async content(m) {
    m.innerHTML = `<h2>${t('content')}</h2><h3>${t('msgs')}</h3><div class="row"><input id="q" placeholder="${t('search')}"></div><div id="tb"></div><h3>${t('groups')}</h3><div id="gb"></div><h3>${t('news')}</h3><div id="pb"></div>`;
    const load = async () => { const [ms, gs, ps] = await Promise.all([api('GET', '/messages?q=' + encodeURIComponent(q.value)), api('GET', '/groups'), api('GET', '/posts')]);
      tb.innerHTML = `<table><tr><th>#</th><th>${t('sender')}</th><th>${t('convo')}</th><th>${t('text')}</th><th>${t('time')}</th><th></th></tr>${ms.map(x => `<tr><td>${x.id}</td><td>${esc(x.sender)}</td><td>${esc(x.conv)}</td><td>${esc(x.text)}${x.image ? ' 📷' : ''}</td><td>${when(x.created_at)}</td><td>${x.deleted ? tag('deleted') : `<button class="sm danger" data-m="${x.id}">${t('del')}</button>`}</td></tr>`).join('')}</table>`;
      gb.innerHTML = `<table>${gs.map(g => `<tr><td>${g.id}</td><td>${esc(g.name)}</td><td>${g.members} ${t('members')}</td><td>${g.deleted ? tag('deleted') : `<button class="sm danger" data-g="${g.id}">${t('del')}</button>`}</td></tr>`).join('')}</table>`;
      pb.innerHTML = `<table>${ps.map(p => `<tr><td>${p.id}</td><td>${esc(p.title)}</td><td>${p.deleted ? tag('deleted') : `<button class="sm danger" data-p="${p.id}">${t('del')}</button>`}</td></tr>`).join('')}</table>`;
      const wire = (sel, attr, path) => m.querySelectorAll(sel).forEach(b => b.onclick = async () => { if (confirm(t('confirm'))) { await api('DELETE', path + b.dataset[attr]); load(); } });
      wire('button[data-m]', 'm', '/messages/'); wire('button[data-g]', 'g', '/groups/'); wire('button[data-p]', 'p', '/posts/'); };
    let to; q.oninput = () => { clearTimeout(to); to = setTimeout(load, 250); }; load();
  },
  async news(m, su) {
    const ps = await api('GET', '/posts');
    m.innerHTML = `<h2>${t('news')}</h2>${su ? `<div class="row"><button id="np">+ ${t('newpost')}</button></div>` : ''}<table>${ps.map(p => `<tr><td>${p.id}</td><td><b>${esc(p.title)}</b><div class="mut">${esc(p.body).slice(0, 140)}</div></td><td>${when(p.created_at)}</td><td>${p.deleted ? tag('deleted') : `${su ? `<button class="sm sec" data-e="${p.id}">${t('edit')}</button> ` : ''}<button class="sm danger" data-d="${p.id}">${t('del')}</button>`}</td></tr>`).join('')}</table>`;
    const form = p => modal(`<h2>${p ? t('edit') : t('newpost')}</h2><label>${t('ttl')}<input id="mt" maxlength="120" value="${esc(p?.title)}"></label><label>${t('body')}<textarea id="mb" rows="6" maxlength="4000">${esc(p?.body)}</textarea></label>${p ? '' : ``}<div class="row"><button id="ms">${t('save')}</button><button class="sec" id="mc">${t('cancel')}</button></div>`, md => { md.querySelector('#mc').onclick = () => md.remove(); md.querySelector('#ms').onclick = async () => { const b = { title: md.querySelector('#mt').value, body: md.querySelector('#mb').value }; if (p) await api('PATCH', '/posts/' + p.id, b); else await api('POST', '/posts', { ...b, push: false }); md.remove(); render(); }; });
    if (su) np.onclick = () => form(); m.querySelectorAll('[data-e]').forEach(b => b.onclick = () => form(ps.find(x => x.id == b.dataset.e)));
    m.querySelectorAll('[data-d]').forEach(b => b.onclick = async () => { if (confirm(t('confirm'))) { await api('DELETE', '/posts/' + b.dataset.d); render(); } });
  },
  async staff(m) {
    const s = await api('GET', '/staff');
    m.innerHTML = `<h2>${t('staff')}</h2><table><tr><th>#</th><th>${t('name')}</th><th>${t('contact')}</th><th>${t('role')}</th></tr>${s.map(u => `<tr><td>${u.id}</td><td>${esc(u.name)}</td><td dir="ltr">${esc(u.email || u.phone || '')}</td><td>${t(u.role)}</td></tr>`).join('')}</table><h3>${t('set')}</h3><div class="row"><input id="uid" type="text" dir="ltr" placeholder="${t('staffhint')}"><select id="rl" style="max-width:180px"><option value="user">${t('user')}</option><option value="moderator">${t('moderator')}</option><option value="super_admin">${t('super_admin')}</option></select><button id="go">${t('set')}</button></div>`;
    go.onclick = async () => { await api('POST', '/staff', { userId: uid.value.trim(), role: rl.value }); render(); };
  },
  async invites(m) {
    const iv = await api('GET', '/invites');
    const mobile = window.innerWidth < 700;
    const joined = i => ((i.joined || []).map(j => esc(j.name)).join('، ') || '<span class="mut">-</span>');
    const off = i => i.active ? `<button class="sm danger" data-off="${esc(i.code)}">${t('disable')}</button>` : '';
    m.innerHTML = `<h2>${t('invites')}</h2>
      <div class="row"><input id="cc" placeholder="${t('code')} (${t('optional')})" dir="ltr" style="max-width:210px"><input id="mu" type="number" value="5" style="max-width:90px" title="${t('maxuses')}"><input id="nt" placeholder="${t('note')}"><button id="g">${t('gen')}</button></div>
      ${mobile
        ? `<div class="list">${iv.map(i => `<div class="pc"><div class="pt"><b dir="ltr">${esc(i.code)}</b> ${tag(i.active && i.left > 0 ? 'active' : 'dismissed')}</div><div class="mut">${i.left} / ${i.max_uses} ${t('usesleft')} · ${esc(i.by || '')}</div><div class="mut" style="font-size:12.5px">${joined(i)}</div>${i.active ? `<div class="row" style="margin:10px 0 0">${off(i)}</div>` : ''}</div>`).join('') || `<div class="mut">-</div>`}</div>`
        : `<table><tr><th>${t('code')}</th><th>${t('usesleft')}</th><th>${t('by')}</th><th>${t('joined')}</th><th>${t('status')}</th><th></th></tr>${iv.map(i => `<tr><td dir="ltr"><b>${esc(i.code)}</b></td><td>${i.left} / ${i.max_uses}</td><td dir="ltr" class="mut">${esc(i.by || '')}</td><td>${joined(i)}</td><td>${tag(i.active && i.left > 0 ? 'active' : 'dismissed')}</td><td>${off(i)}</td></tr>`).join('')}</table>`}`;
    document.getElementById('g').onclick = async () => {
      await api('POST', '/invites/make', { code: document.getElementById('cc').value.trim(), max_uses: +document.getElementById('mu').value, note: document.getElementById('nt').value });
      render();
    };
    m.querySelectorAll('[data-off]').forEach(b => b.onclick = async () => { await api('POST', '/invites/' + b.dataset.off + '/off', {}); render(); });
  },
  async audit(m) { const a = await api('GET', '/audit'); m.innerHTML = `<h2>${t('audit')}</h2><table><tr><th>${t('time')}</th><th>${t('who')}</th><th>${t('what')}</th><th>${t('target')}</th><th>${t('details')}</th></tr>${a.map(r => `<tr><td>${when(r.created_at)}</td><td>${esc(r.admin)}</td><td dir="ltr">${esc(r.action)}</td><td dir="ltr">${esc(r.target_type || '')} ${esc(r.target_id || '')}</td><td dir="ltr" class="mut">${esc(r.details || '')}</td></tr>`).join('')}</table>`; },
};
async function userAct(a, id, reload) {
  if (a === 'view') { const u = await api('GET', '/users/' + id); modal(`<h2>${esc(u.name)} <small class="mut">#${u.id}</small></h2><p>${tag(u.status)} ${t(u.role)} · ${t('points')}: <b>${u.points}</b></p><p class="mut">${esc(u.bio)}<br>${esc(u.city)} ${esc(u.school)}</p>${u.phone || u.email ? `<p dir="ltr">${esc(u.phone || '')} ${esc(u.email || '')}</p>` : ''}<h3>${t('history')}</h3>${u.points_log.map(p => `<div>${p.delta > 0 ? '+' : ''}${p.delta} · ${esc(p.reason)} <span class="mut">(${esc(p.admin)}, ${when(p.created_at)})</span></div>`).join('') || '-'}<h3>${t('reports')}</h3>${u.reports_against.map(r => `<div>#${r.id} ${esc(r.reason)} ${tag(r.status)}</div>`).join('') || '-'}`); }
  else if (a === 'pts') modal(`<h2>${t('adjust')}</h2><label>${t('amount')}<input id="am" type="number"></label><label>${t('reason')}<input id="rs" maxlength="200"></label><div class="row"><button id="ok">${t('save')}</button><button class="sec" id="no">${t('cancel')}</button></div>`, md => { md.querySelector('#no').onclick = () => md.remove(); md.querySelector('#ok').onclick = async () => { await api('POST', `/users/${id}/points`, { delta: +md.querySelector('#am').value, reason: md.querySelector('#rs').value }); md.remove(); reload(); toast(t('done')); }; });
  else { const reason = prompt(t('reason')); if (reason === null) return; await api('POST', `/users/${id}/status`, { status: a, reason }); reload(); }
}

Object.assign(T.ar, { ai: 'المساعد الذكي', ai_today: 'رسايل النهاردة', ai_users: 'مستخدمين (٧ أيام)', ai_failovers: 'تحويل لمزوّد تاني', ai_fails: 'فشل', ai_providers: 'المزوّدين', ai_settings: 'الإعدادات', ai_limit_free: 'حد المجاني', ai_limit_plus: 'حد البلس', ai_cooldown: 'ثواني بين الرسايل', ai_maxin: 'أقصى طول سؤال', ai_maxout: 'أقصى طول رد', ai_persona: 'شخصية المساعد', ai_appinfo: 'بيانات التطبيق للمساعد', ai_stats: 'إحصائيات', ai_provider: 'المزوّد', ai_ok: 'ناجح', ai_fail: 'فشل', ai_rate: 'نسبة النجاح', ai_model: 'الموديل', ai_priority: 'الأولوية', ai_fails_n: 'فشل متتالي', ai_last_error: 'آخر خطأ', ai_test: 'اختبار', ai_test_ok: 'المزوّد شغال', ai_test_bad: 'المزوّد مش شغال', ai_base: 'العنوان', enabled: 'مفعّل', disabled: 'معطّل', cooling: 'مبرد', mentors: 'المشرفين', pending_mentors: 'طلبات مشرفين مستنية', place: 'المكان', hide: 'إخفاء', ai_requests: 'طلبات', ai_key: 'مفتاح المزوّد', ai_key_saved: 'فيه مفتاح محفوظ — اكتب واحد جديد لو عايز تغيّره', ai_key_empty: 'مفيش مفتاح — الصق المفتاح هنا', ai_key_ok: 'المفتاح اتحفظ', ai_key_clear: 'امسح المفتاح', ai_key_none: 'مفيش مفتاح', ai_summary: 'ملخص', ai_view: 'الرد الآلي', ai_new: 'نوع جديد', sev_low: 'خفيف', sev_normal: 'متوسط', sev_high: 'خطير', ai_auto_reply: 'رد آلي على البلاغات', ai_autoreply_hint: 'لو قفلته، البلاغ بيتسجل ومفيش رد بيوصل للعضو.', ai_send_external: 'إرسال البلاغات للمزوّم الخارجي', ai_send_hint: 'لو قفلته، البلاغ بيتسجل عادي والمراجعة اليدوية شغالة — بس مفيش إرسال بره.', ai_redact: 'إخفاء البيانات الشخصية قبل الإرسال', ai_redact_hint: 'الأرقام والإيميلات والأسماء واللينكات بتتبدل قبل ما النص يخرج. قفله مش بيوقف تسجيل البلاغ.', ai_none: 'لسه مااتقيّمش', ai_needshuman: 'البلاغ ده محتاج قرار من حد من الفريق' });
Object.assign(T.en, { ai: 'AI assistant', ai_today: 'Messages today', ai_users: 'Users (7 days)', ai_failovers: 'Failovers', ai_fails: 'Failures', ai_providers: 'Providers', ai_settings: 'Settings', ai_limit_free: 'Free limit', ai_limit_plus: 'Plus limit', ai_cooldown: 'Seconds between messages', ai_maxin: 'Max question length', ai_maxout: 'Max answer length', ai_persona: 'Assistant persona', ai_appinfo: 'App facts for the assistant', ai_stats: 'Stats', ai_provider: 'Provider', ai_ok: 'OK', ai_fail: 'Failed', ai_rate: 'Success rate', ai_model: 'Model', ai_priority: 'Priority', ai_fails_n: 'Failures in a row', ai_last_error: 'Last error', ai_test: 'Test', ai_test_ok: 'Provider works', ai_test_bad: 'Provider failed', ai_base: 'Base URL', enabled: 'Enabled', disabled: 'disabled', cooling: 'cooling', mentors: 'Mentors', pending_mentors: 'Pending mentor applications', place: 'Place', hide: 'Hide', ai_requests: 'Requests', ai_key: 'Provider key', ai_key_saved: 'A key is saved — type a new one to replace it', ai_key_empty: 'No key — paste it here', ai_key_ok: 'Key saved', ai_key_clear: 'Clear key', ai_key_none: 'No key', ai_summary: 'Summary', ai_view: 'AI reply', ai_new: 'new type', sev_low: 'low', sev_normal: 'normal', sev_high: 'high', ai_auto_reply: 'Auto-reply to reports', ai_autoreply_hint: 'Off keeps reports logged and no reply reaches the member.', ai_send_external: 'Send reports to the external provider', ai_send_hint: 'Off keeps reports logged and manual review working, with nothing sent out.', ai_redact: 'Hide personal data before sending', ai_redact_hint: 'Numbers, emails, names and links are replaced before anything leaves. Off does not stop report logging.', ai_none: 'not triaged', ai_needshuman: 'This one needs a human decision' });
Object.assign(T.ar, { events: 'الفعاليات', newev: 'فعالية جديدة', evtitle: 'العنوان', evtype: 'النوع', ev_tournament: 'دورة كرة', ev_study: 'تحدي دراسة', ev_meetup: 'لقاء', evstart: 'الميعاد', evmax: 'أقصى عدد', evfee: 'الرسوم (ج.م)', evdeadline: 'آخر ميعاد للتسجيل', evloc: 'رابط المكان', evdesc: 'الوصف', regs: 'المسجلين', attend: 'حضر', noshow: 'غياب', awarded: 'نقط', published: 'منشورة', evcancel: 'إلغاء الفعالية', evcancelled: 'اتلغت', waiting: 'في الانتظار', points_awarded: 'نقط اتصرفت', already_awarded: 'النقط اتصرفت قبل كده', no_regs: 'مفيش مسجلين' });
Object.assign(T.en, { events: 'Events', newev: 'New event', evtitle: 'Title', evtype: 'Type', ev_tournament: 'Football tournament', ev_study: 'Study challenge', ev_meetup: 'Meetup', evstart: 'Starts at', evmax: 'Max participants', evfee: 'Fee (EGP)', evdeadline: 'Registration closes', evloc: 'Location link', evdesc: 'Description', regs: 'Registrations', attend: 'Attended', noshow: 'No-show', awarded: 'points', published: 'Published', evcancel: 'Cancel event', evcancelled: 'Cancelled', waiting: 'waiting', points_awarded: 'points awarded', already_awarded: 'points already awarded', no_regs: 'No registrations' });
Object.assign(T.ar, { pitches: 'الملاعب', bookings: 'الحجوزات', newpitch: 'ملعب جديد', pname: 'اسم الملعب', city: 'المدينة', area: 'المنطقة', ptype: 'النوع', price: 'السعر للساعة (ج.م)', phone: 'تليفون', map: 'رابط الخريطة', fac: 'المرافق', lighting: 'إضاءة', showers: 'دش', parking: 'ركنة', desc: 'وصف', visible: 'ظاهر للمستخدمين', slots: 'المواعيد', starter: 'بيانات تجريبية', hidden: 'مخفي', t5: 'خماسي', t7: 'سباعي', t11: 'ملعب 11', gen: 'إنشاء مواعيد', days: 'الأيام', from: 'من', to: 'إلى', mins: 'مدة الموعد (دقيقة)', confirm_b: 'تأكيد', cancel_b: 'إلغاء الحجز', complete_b: 'تم اللعب', pending: 'قيد الانتظار', confirmed: 'مؤكد', cancelled: 'ملغي', completed: 'مكتمل', date: 'التاريخ', player: 'لاعب', cutoff: 'أقصى وقت لإلغاء اللاعب (ساعات قبل الماتش)', ahead: 'أقصى عدد أيام للحجز مقدماً', nobook: 'مفيش حجوزات', created: 'تم', slot_taken: 'الموعد ده اتحجز', bad_transition: 'الحالة دي مينفعش', not_started_yet: 'الماتش لسه ماابتدأش', d1: 'الاثنين', d2: 'الثلاثاء', d3: 'الأربعاء', d4: 'الخميس', d5: 'الجمعة', d6: 'السبت', d7: 'الأحد', vis_public: 'عام', vis_friends: 'أصدقاء', vis_invite: 'بدعوة', deleted_p: 'اتحذف', hidden_p: 'اتخبّى (عليه حجوزات)', save_ok: 'اتحفظ', superonly: 'للمدير العام فقط' });
Object.assign(T.en, { pitches: 'Pitches', bookings: 'Bookings', newpitch: 'New pitch', pname: 'Pitch name', city: 'City', area: 'Area', ptype: 'Type', price: 'Price per hour (EGP)', phone: 'Phone', map: 'Map link', fac: 'Facilities', lighting: 'Lighting', showers: 'Showers', parking: 'Parking', desc: 'Description', visible: 'Visible to users', slots: 'Slots', starter: 'Starter data', hidden: 'Hidden', t5: '5-a-side', t7: '7-a-side', t11: '11-a-side', gen: 'Generate slots', days: 'Days', from: 'From', to: 'To', mins: 'Slot length (minutes)', confirm_b: 'Confirm', cancel_b: 'Cancel booking', complete_b: 'Mark completed', pending: 'Pending', confirmed: 'Confirmed', cancelled: 'Cancelled', completed: 'Completed', date: 'Date', player: 'players', cutoff: 'Player cancel cutoff (hours before match)', ahead: 'Max days to book ahead', nobook: 'No bookings', created: 'Done', slot_taken: 'That slot is already booked', bad_transition: 'Not allowed from this status', not_started_yet: 'The match has not started yet', d1: 'Mon', d2: 'Tue', d3: 'Wed', d4: 'Thu', d5: 'Fri', d6: 'Sat', d7: 'Sun', vis_public: 'Public', vis_friends: 'Friends', vis_invite: 'Invite', deleted_p: 'Deleted', hidden_p: 'Hidden (it has bookings)', save_ok: 'Saved', superonly: 'Super admin only' });

views.ai = async (m, su) => {
  if (!su) { m.innerHTML = `<h2>${t('ai')}</h2><p class="mut">${t('superonly')}</p>`; return; }
  const [prov, st, sg] = await Promise.all([api('GET', '/ai/providers'), api('GET', '/ai/stats?days=7'), api('GET', '/ai/settings')]);
  const num = (k, d) => sg[k] ?? d;
  m.innerHTML = `<h2>${t('ai')}</h2>
  <div class="cards">
    <div class="card"><b>${st.today_requests}</b><span>${t('ai_today')}</span></div>
    <div class="card"><b>${st.users_total}</b><span>${t('ai_users')}</span></div>
    <div class="card"><b>${st.failovers}</b><span>${t('ai_failovers')}</span></div>
    <div class="card"><b>${st.limit_hits}</b><span>${t('ai_fails')}</span></div>
  </div>
  <h3>${t('ai_providers')}</h3>
  <div id="pvbox"></div>
  <h3>${t('ai_settings')}</h3>
  <div class="row"><label>${t('ai_limit_free')}<input id="s1" type="number" value="${num('ai_limit_free', 50)}"></label>
  <label>${t('ai_limit_plus')}<input id="s2" type="number" value="${num('ai_limit_plus', 300)}"></label>
  <label>${t('ai_cooldown')}<input id="s3" type="number" value="${num('ai_cooldown_seconds', 3)}"></label>
  <label>${t('ai_maxin')}<input id="s4" type="number" value="${num('ai_max_input_chars', 6000)}"></label>
  <label>${t('ai_maxout')}<input id="s5" type="number" value="${num('ai_max_output_tokens', 600)}"></label></div>
  <label>${t('ai_persona')}<textarea id="s6" rows="8" maxlength="4000">${esc(num('ai_persona', ''))}</textarea></label>
  <label>${t('ai_appinfo')}<textarea id="s7" rows="8" maxlength="4000">${esc(num('ai_app_info', ''))}</textarea></label>
  <label style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="s8" style="width:auto;margin:0" ${String(num('ai_report_auto_reply', 1)) === '1' ? 'checked' : ''}> ${t('ai_auto_reply')}</label>
  <div class="mut" style="font-size:12px;margin:-2px 0 8px 26px">${t('ai_autoreply_hint')}</div>
  <label style="display:flex;gap:8px;align-items:center;margin-top:2px"><input type="checkbox" id="s9" style="width:auto;margin:0" ${String(num('ai_report_ai_enabled', 1)) === '1' ? 'checked' : ''}> ${t('ai_send_external')}</label>
  <div class="mut" style="font-size:12px;margin:-2px 0 8px 26px">${t('ai_send_hint')}</div>
  <label style="display:flex;gap:8px;align-items:center"><input type="checkbox" id="s10" style="width:auto;margin:0" ${String(num('ai_report_redact', 1)) === '1' ? 'checked' : ''}> ${t('ai_redact')}</label>
  <div class="mut" style="font-size:12px;margin:-2px 0 8px 26px">${t('ai_redact_hint')}</div>
  <div class="row"><button id="sv">${t('save')}</button></div>
  <h3>${t('ai_stats')}</h3>
  <table><tr><th>${t('ai_provider')}</th><th>${t('ai_ok')}</th><th>${t('ai_fail')}</th><th>${t('ai_rate')}</th></tr>${(st.providers || []).map(x => `<tr><td dir="ltr">${esc(x.provider)}</td><td>${x.ok}</td><td>${x.fail}</td><td>${x.success_rate}%</td></tr>`).join('') || `<tr><td colspan="4" class="mut">-</td></tr>`}</table>
  <table style="margin-top:10px"><tr><th>${t('date')}</th><th>${t('ai_ok')}</th><th>${t('ai_fail')}</th></tr>${(st.days || []).map(x => `<tr><td>${esc(x.day)}</td><td>${x.requests}</td><td>${x.failures}</td></tr>`).join('')}</table>`;

  const box = document.getElementById('pvbox');
  const drawPv = () => {
    const mobile = window.innerWidth < 700;
    box.innerHTML = mobile
      ? `<div class="list">${prov.map(p => `<div class="pc">
          <div class="pt"><b dir="ltr">${esc(p.label || p.name)}</b> ${tag(p.status)}</div>
          ${p.has_key ? '' : `<div class="mut" style="font-size:12px">${t('ai_key_none')}</div>`}
          <div class="mut" dir="ltr" style="font-size:13px">${esc(p.model)}</div>
          <div class="mut" style="font-size:12.5px;margin-top:4px">${t('ai_priority')}: ${p.priority} · ${t('ai_fails_n')}: ${p.consecutive_failures}</div>
          ${p.last_error ? `<div class="mut" dir="ltr" style="font-size:11.5px;margin-top:4px">${esc((p.last_error || '').slice(0, 60))}</div>` : ''}
          <div class="row" style="margin:10px 0 0"><button class="sm" data-t="${p.id}">${t('ai_test')}</button> <button class="sm sec" data-e="${p.id}">${t('edit')}</button></div>
        </div>`).join('')}</div>`
      : `<table><tr><th>${t('ai_provider')}</th><th>${t('ai_model')}</th><th>${t('ai_priority')}</th><th>${t('status')}</th><th>${t('ai_fails_n')}</th><th>${t('ai_last_error')}</th><th>${t('actions')}</th></tr>${prov.map(p => `<tr><td dir="ltr"><b>${esc(p.label || p.name)}</b>${p.has_key ? '' : ` <span class="mut" style="font-size:11.5px">${t('ai_key_none')}</span>`}</td><td dir="ltr">${esc(p.model)}</td><td>${p.priority}</td><td>${tag(p.status)}</td><td>${p.consecutive_failures}</td><td dir="ltr" class="mut">${esc((p.last_error || '').slice(0, 60))}</td><td><button class="sm" data-t="${p.id}">${t('ai_test')}</button> <button class="sm sec" data-e="${p.id}">${t('edit')}</button></td></tr>`).join('')}</table>`;
    box.querySelectorAll('[data-t]').forEach(b => b.onclick = async () => { b.disabled = true; const r = await aiTest(+b.dataset.t); b.disabled = false; toast(r.ok ? `${t('ai_test_ok')} · ${r.ms}ms` : `${t('ai_test_bad')}: ${r.error || ''}`); api('GET', '/ai/providers').then(x => { prov.length = 0; prov.push(...x); drawPv(); }); });
    box.querySelectorAll('[data-e]').forEach(b => b.onclick = () => {
      const p = prov.find(x => x.id == b.dataset.e);
      modal(`<h2>${esc(p.label || p.name)}</h2><label>${t('ai_model')}<input id="pm" dir="ltr" value="${esc(p.model)}"></label><label>${t('ai_priority')}<input id="pp" type="number" value="${p.priority}"></label><label>${t('ai_base')}<input id="pb" dir="ltr" value="${esc(p.base_url)}"></label><label style="display:flex;gap:6px;align-items:center"><input type="checkbox" id="pe" style="width:auto;margin:0" ${p.enabled ? 'checked' : ''}> ${t('enabled')}</label><label>${t('ai_key')}<input id="pk" type="password" dir="ltr" autocomplete="new-password" spellcheck="false" placeholder="${p.has_key ? t('ai_key_saved') : t('ai_key_empty')}"></label><div class="mut" style="font-size:12px;margin:-6px 0 8px">${p.has_key ? esc(p.name) + ' · ' + t('ai_key_saved') : t('ai_key_none')}</div><div class="row"><button id="ms">${t('save')}</button><button class="sec" id="mc">${t('cancel')}</button></div>`, md => {
        md.querySelector('#mc').onclick = () => md.remove();
        md.querySelector('#ms').onclick = async () => { await api('POST', '/ai/providers/' + p.id, { model: md.querySelector('#pm').value.trim(), priority: +md.querySelector('#pp').value, base_url: md.querySelector('#pb').value.trim(), enabled: md.querySelector('#pe').checked }); const kv = md.querySelector('#pk').value.trim(); if (kv) { await api('POST', '/ai/key/' + p.id, { secret: kv }); toast(t('ai_key_ok')); } md.remove(); render(); };
      });
    });
  };
  drawPv();
  sv.onclick = async () => {
    const set = async (k, v) => { if (String(v ?? '') !== '') await api('POST', '/ai/settings', { key: k, value: String(v) }); };
    for (const [k, el] of [['ai_limit_free', 's1'], ['ai_limit_plus', 's2'], ['ai_cooldown_seconds', 's3'], ['ai_max_input_chars', 's4'], ['ai_max_output_tokens', 's5']]) await set(k, document.getElementById(el).value.trim());
    await set('ai_persona', s6.value.trim());
    await set('ai_app_info', s7.value.trim());
    await set('ai_report_auto_reply', document.getElementById('s8').checked ? '1' : '0');
    await set('ai_report_ai_enabled', document.getElementById('s9').checked ? '1' : '0');
    await set('ai_report_redact', document.getElementById('s10').checked ? '1' : '0');
    toast(t('save_ok'));
  };
};


views.mentors = async (m, su) => {
  const ms = await api('GET', '/mentors');
  const pend = ms.filter(x => x.status === 'pending').length;
  m.innerHTML = `<h2>${t('mentors')}${pend > 0 ? ` <span class="bdg">${pend}</span>` : ''}</h2>${pend > 0 ? `<p class="mut">${t('pending_mentors')}: <b>${pend}</b></p>` : ''}${su ? '' : `<p class="mut">${t('superonly')}</p>`}<div id="mb"></div>`;
  const box = document.getElementById('mb');
  const draw = () => {
    const mobile = window.innerWidth < 700;
    box.innerHTML = mobile
      ? `<div class="list">${ms.map(x => `<div class="pc"><div class="pt"><b>${esc(x.name)}</b> ${tag(x.status)}</div><div class="mut">${esc(x.headline)}</div><div class="mut" style="font-size:12.5px">${esc(x.area || '')}${x.city ? ' · ' + esc(x.city) : ''} · ${t('ai_requests')}: ${x.requests} (${x.open} ${t('open')})</div><div class="row" style="margin:10px 0 0">${su ? `${x.status !== 'active' ? `<button class="sm" data-s="active" data-id="${x.id}">${t('activate')}</button> ` : ''}${x.status !== 'hidden' ? `<button class="sm danger" data-s="hidden" data-id="${x.id}">${t('hide')}</button>` : ''}` : ''}</div></div>`).join('') || `<div class="mut">-</div>`}</div>`
      : `<table><tr><th>${t('name')}</th><th>${t('ai_model')}</th><th>${t('status')}</th><th>${t('place')}</th><th>${t('ai_requests')}</th><th>${t('actions')}</th></tr>${ms.map(x => `<tr><td><b>${esc(x.name)}</b></td><td>${esc(x.headline)}</td><td>${tag(x.status)}</td><td>${esc(x.area || '')}${x.city ? ' · ' + esc(x.city) : ''}</td><td>${x.requests} (${x.open} ${t('open')})</td><td>${su ? `${x.status !== 'active' ? `<button class="sm" data-s="active" data-id="${x.id}">${t('activate')}</button> ` : ''}${x.status !== 'hidden' ? `<button class="sm danger" data-s="hidden" data-id="${x.id}">${t('hide')}</button>` : ''}` : ''}</td></tr>`).join('')}</table>`;
    box.querySelectorAll('button[data-s]').forEach(b => b.onclick = async () => { await api('POST', '/mentors/' + b.dataset.id, { status: b.dataset.s }); const fresh = await api('GET', '/mentors'); ms.length = 0; ms.push(...fresh); draw(); });
  };
  draw();
};

const cairo = s => new Date(s).toLocaleString(lang === 'ar' ? 'ar-EG' : 'en-GB', { timeZone: 'Africa/Cairo', weekday: 'short', day: 'numeric', month: 'short', hour: '2-digit', minute: '2-digit' });
const money = n => '<span style="white-space:nowrap">' + esc(n) + '\u00A0' + (lang === 'ar' ? 'ج.م' : 'EGP') + '</span>';
views.pitches = async (m, su) => {
  const ps = await api('GET', '/pitches');
  m.innerHTML = `<h2>${t('pitches')}</h2>${su ? `<div class="row"><button id="np">+ ${t('newpitch')}</button></div>` : `<p class="mut">${t('superonly')}</p>`}<div class="list">${ps.map(p => `<div class="pc"><div class="pt"><b>${esc(p.name)}</b> ${p.is_seed ? `<span class="tag">${t('starter')}</span>` : ''} ${p.active ? '' : `<span class="tag banned">${t('hidden')}</span>`}</div><div class="mut">${esc(p.city)} · ${esc(p.area)} · ${t('t' + p.pitch_type)} · ${money(p.price_per_hour)}</div><div class="mut">${(p.facilities || []).map(f => t(f)).join(' · ')} ${p.phone ? '· <span dir="ltr">' + esc(p.phone) + '</span>' : ''}</div><div class="row" style="margin:8px 0 0"><button class="sm sec" data-sl="${p.id}">${t('slots')}</button>${su ? ` <button class="sm sec" data-e="${p.id}">${t('edit')}</button> <button class="sm danger" data-d="${p.id}">${t('del')}</button>` : ''}</div></div>`).join('')}</div>`;
  const form = p => modal(`<h2>${p ? t('edit') : t('newpitch')}</h2><label>${t('pname')}<input id="fn" maxlength="80" value="${esc(p?.name)}"></label><label>${t('city')}<input id="fc" maxlength="60" value="${esc(p?.city)}"></label><label>${t('area')}<input id="fa" maxlength="60" value="${esc(p?.area)}"></label><label>${t('ptype')}<select id="ft">${['5', '7', '11'].map(x => `<option value="${x}" ${p?.pitch_type === x ? 'selected' : ''}>${t('t' + x)}</option>`).join('')}</select></label><label>${t('price')}<input id="fp" type="number" min="0" value="${esc(p?.price_per_hour ?? 250)}"></label><label>${t('phone')}<input id="fh" dir="ltr" maxlength="20" value="${esc(p?.phone)}"></label><label>${t('map')}<input id="fm" dir="ltr" maxlength="300" value="${esc(p?.map_url)}"></label><div>${t('fac')}</div><div class="row">${['lighting', 'showers', 'parking'].map(f => `<label style="display:flex;gap:6px;align-items:center"><input type="checkbox" style="width:auto;margin:0" data-f="${f}" ${p?.facilities?.includes(f) ? 'checked' : ''}> ${t(f)}</label>`).join('')}</div><label>${t('desc')}<textarea id="fd" rows="3" maxlength="500">${esc(p?.description)}</textarea></label><label style="display:flex;gap:6px;align-items:center"><input type="checkbox" id="fv" style="width:auto;margin:0" ${p ? (p.active ? 'checked' : '') : 'checked'}> ${t('visible')}</label><div class="row"><button id="ms">${t('save')}</button><button class="sec" id="mc">${t('cancel')}</button></div>`, md => {
    md.querySelector('#mc').onclick = () => md.remove();
    md.querySelector('#ms').onclick = async () => {
      const b = { name: md.querySelector('#fn').value.trim(), city: md.querySelector('#fc').value.trim(), area: md.querySelector('#fa').value.trim(), pitch_type: md.querySelector('#ft').value, price_per_hour: +md.querySelector('#fp').value, phone: md.querySelector('#fh').value.trim(), map_url: md.querySelector('#fm').value.trim(), description: md.querySelector('#fd').value.trim(), active: md.querySelector('#fv').checked, facilities: [...md.querySelectorAll('[data-f]')].filter(x => x.checked).map(x => x.dataset.f) };
      await api('POST', '/pitches' + (p ? '/' + p.id : ''), b); md.remove(); toast(t('save_ok')); render();
    };
  });
  if (su) { m.querySelector('#np').onclick = () => form(); m.querySelectorAll('[data-e]').forEach(b => b.onclick = () => form(ps.find(x => x.id == b.dataset.e))); }
  m.querySelectorAll('[data-d]').forEach(b => b.onclick = async () => { if (confirm(t('confirm'))) { const r = await api('DELETE', '/pitches/' + b.dataset.d); toast(r === 'hidden' ? t('hidden_p') : t('deleted_p')); render(); } });
  m.querySelectorAll('[data-sl]').forEach(b => b.onclick = () => slotsModal(ps.find(x => x.id == b.dataset.sl), su));
};
async function slotsModal(p, su) {
  const draw = async md => {
    const sl = await api('GET', '/slots/' + p.id);
    const byDay = d => sl.filter(x => x.weekday === d).map(x => `<span class="tag" style="margin:2px">${esc(x.start_time.slice(0, 5))}${x.minutes !== 60 ? ' (' + x.minutes + ')' : ''}${su ? ` <a data-x="${x.id}" style="cursor:pointer;color:var(--red)">×</a>` : ''}</span>`).join('') || '<span class="mut">-</span>';
    md.querySelector('div').innerHTML = `<h2>${esc(p.name)} · ${t('slots')}</h2>${[1, 2, 3, 4, 5, 6, 7].map(d => `<div style="margin-bottom:6px"><b>${t('d' + d)}</b><div>${byDay(d)}</div></div>`).join('')}${su ? `<h3>${t('gen')}</h3><div class="row">${[1, 2, 3, 4, 5, 6, 7].map(d => `<label style="display:flex;gap:4px;align-items:center"><input type="checkbox" style="width:auto;margin:0" data-w="${d}"> ${t('d' + d)}</label>`).join('')}</div><div class="row"><label>${t('from')}<input id="gf" type="time" value="16:00" style="max-width:130px"></label><label>${t('to')}<input id="gt" type="time" value="23:59" style="max-width:130px"></label><label>${t('mins')}<input id="gm" type="number" value="60" min="30" max="240" style="max-width:100px"></label></div><div class="row"><button id="gg">${t('gen')}</button><button class="sec" id="gc">${t('cancel')}</button></div>` : `<div class="row"><button class="sec" id="gc">${t('cancel')}</button></div>`}`;
    md.querySelector('#gc').onclick = () => md.remove();
    md.querySelectorAll('[data-x]').forEach(a => a.onclick = async () => { await api('DELETE', '/slots/' + a.dataset.x); draw(md); });
    const g = md.querySelector('#gg'); if (g) g.onclick = async () => { const w = [...md.querySelectorAll('[data-w]')].filter(x => x.checked).map(x => +x.dataset.w); if (!w.length) return toast(t('days')); await api('POST', '/slots/' + p.id, { weekdays: w, from: md.querySelector('#gf').value, to: md.querySelector('#gt').value, minutes: +md.querySelector('#gm').value }); toast(t('created')); draw(md); };
  };
  const md = modal('<div></div>'); md.querySelector('div').innerHTML = ''; draw(md);
}
views.bookings = async (m, su) => {
  const st = await api('GET', '/settings');
  const sv = k => (st.find(x => x.key === k) || {}).value;
  m.innerHTML = `<h2>${t('bookings')}</h2><div class="row"><select id="f" style="max-width:170px"><option value="">${t('all')}</option>${['pending', 'confirmed', 'completed', 'cancelled'].map(s => `<option value="${s}">${t(s)}</option>`).join('')}</select><input id="fd" type="date" style="max-width:170px"></div><div id="tb"></div>${su ? `<h3>${t('cutoff')}</h3><div class="row"><input id="s1" type="number" min="0" max="72" value="${esc(sv('cancel_cutoff_hours'))}" style="max-width:90px"><button class="sm" id="b1">${t('save')}</button></div><h3>${t('ahead')}</h3><div class="row"><input id="s2" type="number" min="1" max="365" value="${esc(sv('booking_days_ahead'))}" style="max-width:90px"><button class="sm" id="b2">${t('save')}</button></div>` : ''}`;
  const load = async () => {
    const bs = await api('GET', '/bookings?status=' + f.value + '&date=' + fd.value);
    tb.innerHTML = bs.length ? `<div class="list">${bs.map(b => `<div class="pc"><div class="pt"><b>${esc(b.pitch_name)}</b> ${tag(b.status)}</div><div>${cairo(b.starts_at)} · ${b.minutes}m</div><div class="mut">${esc(b.user_name)} · ${b.players} ${t('player')} · ${t('vis_' + b.visibility)} · ${money(Math.ceil(b.price_per_hour * b.minutes / 60 / b.players))}/${t('player')}</div>${b.note ? `<div class="mut">${esc(b.note)}</div>` : ''}${su && (b.status === 'pending' || b.status === 'confirmed') ? `<div class="row" style="margin:8px 0 0">${b.status === 'pending' ? `<button class="sm" data-s="confirmed" data-id="${b.id}">${t('confirm_b')}</button>` : `<button class="sm" data-s="completed" data-id="${b.id}">${t('complete_b')}</button>`} <button class="sm danger" data-s="cancelled" data-id="${b.id}">${t('cancel_b')}</button></div>` : ''}</div>`).join('')}</div>` : `<p class="mut">${t('nobook')}</p>`;
    tb.querySelectorAll('[data-s]').forEach(b => b.onclick = async () => { if (b.dataset.s === 'cancelled' && !confirm(t('confirm'))) return; await api('POST', '/bookings/' + b.dataset.id, { status: b.dataset.s }); load(); });
  };
  f.onchange = load; fd.onchange = load; load();
  if (su) { m.querySelector('#b1').onclick = async () => { await api('POST', '/settings', { key: 'cancel_cutoff_hours', value: s1.value }); toast(t('save_ok')); }; m.querySelector('#b2').onclick = async () => { await api('POST', '/settings', { key: 'booking_days_ahead', value: s2.value }); toast(t('save_ok')); }; }
};
const evLocal = v => { const d = new Date(v); const p = n => String(n).padStart(2, '0'); return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}T${p(d.getHours())}:${p(d.getMinutes())}`; };
function evForm(e) {
  const md = modal(`<h2>${e ? t('edit') : t('newev')}</h2>
    <label>${t('evtitle')}<input id="et" maxlength="120" value="${esc(e?.title)}"></label>
    <label>${t('evtype')}<select id="ey">${['tournament', 'study', 'meetup'].map(x => `<option value="${x}" ${e?.type === x ? 'selected' : ''}>${t('ev_' + x)}</option>`).join('')}</select></label>
    <label>${t('evstart')}<input id="es" type="datetime-local" value="${e ? evLocal(e.starts_at) : ''}"></label>
    <label>${t('area')}<input id="ea" maxlength="60" value="${esc(e?.area)}"></label>
    <label>${t('city')}<input id="ec" maxlength="60" value="${esc(e?.city)}"></label>
    <label>${t('evmax')}<input id="em" type="number" min="1" max="500" value="${e?.max_participants ?? 20}"></label>
    <label>${t('evfee')}<input id="ef" type="number" min="0" value="${e?.fee ?? 0}"></label>
    <label>${t('evdeadline')}<input id="ed" type="datetime-local" value="${e?.reg_deadline ? evLocal(e.reg_deadline) : ''}"></label>
    <label>${t('evloc')}<input id="el" dir="ltr" maxlength="300" value="${esc(e?.location_url)}"></label>
    <label>${t('evdesc')}<textarea id="edesc" rows="4" maxlength="2000">${esc(e?.description)}</textarea></label>
    <div class="row"><button id="ec2" class="sec">${t('cancel')}</button><button id="esave">${t('save')}</button></div>`);
  md.querySelector('#ec2').onclick = () => md.remove();
  md.querySelector('#esave').onclick = async () => {
    const v = id => md.querySelector('#' + id).value.trim();
    const body = { title: v('et'), type: v('ey'), area: v('ea'), city: v('ec'), max_participants: +v('em'), fee: +v('ef'), location_url: v('el'), description: v('edesc') };
    if (v('es')) body.starts_at = new Date(v('es')).toISOString();
    body.reg_deadline = v('ed') ? new Date(v('ed')).toISOString() : '';
    try { await api('POST', '/events' + (e ? '/' + e.id : ''), body); md.remove(); toast(t('save_ok')); render(); }
    catch (x) { toast(t('error')); }
  };
  return md;
}
function regsModal(e, su) {
  const md = modal(`<h2>${esc(e.title)} · ${t('regs')}</h2><div id="rg"></div><div class="row" style="margin-top:12px"><button class="sec" id="rc">${t('cancel')}</button></div>`);
  md.querySelector('#rc').onclick = () => md.remove();
  const draw = async () => {
    const rs = await api('GET', '/events/' + e.id + '/regs');
    const box = md.querySelector('#rg');
    box.innerHTML = rs.length ? rs.map(r => `<div class="pc" style="margin-bottom:8px"><div class="pt"><b>${esc(r.name)}</b> ${tag(r.status === 'registered' ? 'active' : r.status === 'waitlisted' ? 'open' : r.status === 'attended' ? 'resolved' : 'banned')}${r.points ? ` <span class="tag">+${r.points} ${t('awarded')}</span>` : ''}</div><div class="mut">${esc(r.phone || '')}</div>${su ? `<div class="row" style="margin:8px 0 0"><button class="sm" data-a="${r.user_id}">${t('attend')}</button><button class="sm sec" data-n="${r.user_id}">${t('noshow')}</button></div>` : ''}</div>`).join('') : `<p class="mut">${t('no_regs')}</p>`;
    box.querySelectorAll('[data-a]').forEach(b => b.onclick = async () => {
      try { const pts = await api('POST', '/events/' + e.id + '/attend', { user: b.dataset.a, present: true }); toast(pts ? `+${pts} ${t('points_awarded')}` : t('already_awarded')); draw(); }
      catch (x) { toast(t('error')); }
    });
    box.querySelectorAll('[data-n]').forEach(b => b.onclick = async () => {
      try { await api('POST', '/events/' + e.id + '/attend', { user: b.dataset.n, present: false }); draw(); } catch (x) { toast(t('error')); }
    });
  };
  draw();
}
views.events = async (m, su) => {
  const es = await api('GET', '/events');
  m.innerHTML = `<h2>${t('events')}</h2>${su ? `<div class="row"><button id="ne">+ ${t('newev')}</button></div>` : `<p class="mut">${t('superonly')}</p>`}<div class="list">${es.map(e => `<div class="pc">
    <div class="pt"><b>${esc(e.title)}</b> ${tag(e.status === 'cancelled' ? 'banned' : 'active')} ${e.waitlisted ? `<span class="tag open">${e.waitlisted} ${t('waiting')}</span>` : ''}</div>
    <div class="mut">${t('ev_' + e.type)} · ${cairo(e.starts_at)}</div>
    <div class="mut">${esc(e.area || '')} · ${e.taken}/${e.max_participants} · ${e.fee ? e.fee + ' ج.م' : 'مجاناً'}</div>
    <div class="row" style="margin:8px 0 0"><button class="sm sec" data-r="${e.id}">${t('regs')}</button>${su ? `<button class="sm sec" data-e="${e.id}">${t('edit')}</button>` : ''}${su && e.status !== 'cancelled' ? `<button class="sm danger" data-x="${e.id}">${t('evcancel')}</button>` : ''}</div></div>`).join('') || `<p class="mut">${t('no_news')}</p>`}</div>`;
  if (su) m.querySelector('#ne').onclick = () => evForm(null);
  m.querySelectorAll('[data-r]').forEach(b => b.onclick = () => regsModal(es.find(x => x.id == b.dataset.r), su));
  m.querySelectorAll('[data-e]').forEach(b => b.onclick = () => evForm(es.find(x => x.id == b.dataset.e)));
  m.querySelectorAll('[data-x]').forEach(b => b.onclick = async () => { if (confirm(t('confirm'))) { await api('POST', '/events/' + b.dataset.x + '/cancel'); toast(t('done')); render(); } });
};
Object.assign(T.ar, { spots: 'أماكن المذاكرة', newspot: 'مكان جديد', spname: 'اسم المكان', sparea: 'المنطقة', spcity: 'المحافظة', spaddr: 'العنوان', sphours: 'المواعيد', spopen: 'يفتح', spclose: 'يقفل', splat: 'خط العرض', splng: 'خط الطول', spname_en: 'الاسم بالإنجليزي', spaddr_en: 'العنوان بالإنجليزي', spdesc_en: 'الوصف بالإنجليزي', spmap: 'لينك الخريطة', spdesc: 'الوصف', spwifi: 'واي فاي', sppower: 'كهرباء', spnoise: 'الصوت', sp_noise_quiet: 'هادي', sp_noise_moderate: 'متوسط', sp_noise_lively: 'فيه حركة', spprice: 'السعر', sp_free: 'مجاني', sp_cheap: 'رخيص', sp_mid: 'متوسط', sp_high: 'غالي', spratings: 'التقييمات', sprating: 'تقييم', spoffer: 'العرض', spoffertext: 'نص العرض', spcode: 'الكود', sethide: 'إخفاء المكان', setshow: 'إظهار المكان', hidden_spot: 'مخفي', seed: 'بيانات تجريبية', hide_rating: 'إخفاء التقييم', show_rating: 'إظهار التقييم', no_ratings: 'مفيش تقييمات', clear_offer: 'شيل العرض', nooffer: 'مفيش عرض', star: 'نجوم' });
Object.assign(T.en, { spots: 'Study spots', newspot: 'New spot', spname: 'Place name', sparea: 'Area', spcity: 'Governorate', spaddr: 'Address', sphours: 'Hours', spopen: 'Opens', spclose: 'Closes', splat: 'Latitude', splng: 'Longitude', spname_en: 'English name', spaddr_en: 'English address', spdesc_en: 'English description', spmap: 'Map link', spdesc: 'Description', spwifi: 'Wi-Fi', sppower: 'Power sockets', spnoise: 'Noise', sp_noise_quiet: 'Quiet', sp_noise_moderate: 'Moderate', sp_noise_lively: 'Lively', spprice: 'Price', sp_free: 'Free', sp_cheap: 'Cheap', sp_mid: 'Mid', sp_high: 'Expensive', spratings: 'Ratings', sprating: 'ratings', spoffer: 'Offer', spoffertext: 'Offer text', spcode: 'Code', sethide: 'Hide spot', setshow: 'Show spot', hidden_spot: 'hidden', seed: 'demo data', hide_rating: 'Hide rating', show_rating: 'Show rating', no_ratings: 'No ratings', clear_offer: 'Clear offer', nooffer: 'No offer', star: 'stars' });
function spotForm(sp) {
  const md = modal(`<h2>${sp ? t('edit') : t('newspot')}</h2>
    <label>${t('spname')}<input id="sn" maxlength="80" value="${esc(sp?.name)}"></label>
    <label>${t('spname_en')}<input id="snen" dir="ltr" maxlength="80" value="${esc(sp?.name_en)}"></label>
    <label>${t('sparea')}<input id="sa" maxlength="60" value="${esc(sp?.area)}"></label>
    <label>${t('spcity')}<input id="sc" maxlength="60" value="${esc(sp?.city)}"></label>
    <label>${t('spaddr')}<input id="sd" maxlength="200" value="${esc(sp?.address)}"></label>
    <label>${t('spaddr_en')}<input id="sden" dir="ltr" maxlength="200" value="${esc(sp?.address_en)}"></label>
    <div class="row"><label>${t('spopen')}<input id="sopen" type="time" dir="ltr" value="${esc((sp?.opens_at || '').slice(0, 5))}"></label>
    <label>${t('spclose')}<input id="sclose" type="time" dir="ltr" value="${esc((sp?.closes_at || '').slice(0, 5))}"></label></div>
    <div class="row"><label>${t('splat')}<input id="slat" dir="ltr" inputmode="decimal" maxlength="20" value="${esc(sp?.lat)}"></label>
    <label>${t('splng')}<input id="slng" dir="ltr" inputmode="decimal" maxlength="20" value="${esc(sp?.lng)}"></label></div>
    <label>${t('spmap')}<input id="sm" dir="ltr" maxlength="300" value="${esc(sp?.map_url)}"></label>
    <label>${t('spnoise')}<select id="snz">${['quiet', 'moderate', 'lively'].map(x => `<option value="${x}" ${sp?.noise === x ? 'selected' : ''}>${t('sp_noise_' + x)}</option>`).join('')}</select></label>
    <label>${t('spprice')}<select id="spr">${['free', 'cheap', 'mid', 'high'].map(x => `<option value="${x}" ${sp?.price_range === x ? 'selected' : ''}>${t('sp_' + x)}</option>`).join('')}</select></label>
    <label><input id="sw" type="checkbox" ${!sp || sp.wifi ? 'checked' : ''}> ${t('spwifi')}</label>
    <label><input id="sp2" type="checkbox" ${!sp || sp.power ? 'checked' : ''}> ${t('sppower')}</label>
    <label>${t('spdesc')}<textarea id="sdesc" rows="3" maxlength="500">${esc(sp?.description)}</textarea></label>
    <label>${t('spdesc_en')}<textarea id="sdescen" dir="ltr" rows="3" maxlength="500">${esc(sp?.description_en)}</textarea></label>
    <div class="row"><button id="sc2" class="sec">${t('cancel')}</button><button id="ssave">${t('save')}</button></div>`);
  md.querySelector('#sc2').onclick = () => md.remove();
  md.querySelector('#ssave').onclick = async () => {
    const v = id => md.querySelector('#' + id).value.trim();
    const body = { name: v('sn'), name_en: v('snen'), area: v('sa'), city: v('sc'), address: v('sd'), address_en: v('sden'), map_url: v('sm'), noise: v('snz'), price_range: v('spr'),
      opens_at: v('sopen'), closes_at: v('sclose'), lat: v('slat'), lng: v('slng'),
      wifi: md.querySelector('#sw').checked, power: md.querySelector('#sp2').checked,
      description: v('sdesc'), description_en: v('sdescen') };
    try { await api('POST', '/spots' + (sp ? '/' + sp.id : ''), body); md.remove(); toast(t('save_ok')); render(); }
    catch (x) { toast(t('error')); }
  };
  return md;
}
function spotRatings(sp, su) {
  const md = modal(`<h2>${esc(sp.name)} · ${t('spratings')}</h2><div id="rr"></div><div class="row" style="margin-top:12px"><button class="sec" id="rc">${t('cancel')}</button></div>`);
  md.querySelector('#rc').onclick = () => md.remove();
  const draw = async () => {
    const rs = await api('GET', '/spots/' + sp.id + '/ratings');
    const box = md.querySelector('#rr');
    box.innerHTML = rs.length ? rs.map(r => `<div class="pc" style="margin-bottom:8px"><div class="pt"><b>${esc(r.name)}</b> <span class="tag">${r.stars} ★</span>${r.hidden ? ` <span class="tag banned">${t('hidden_spot')}</span>` : ''}</div>${r.comment ? `<div>${esc(r.comment)}</div>` : ''}<div class="mut">${when(r.created_at)}</div>${su ? `<div class="row" style="margin:8px 0 0"><button class="sm ${r.hidden ? '' : 'danger'}" data-h="${r.id}" data-v="${r.hidden ? 0 : 1}">${t(r.hidden ? 'show_rating' : 'hide_rating')}</button></div>` : ''}</div>`).join('') : `<p class="mut">${t('no_ratings')}</p>`;
    box.querySelectorAll('[data-h]').forEach(b => b.onclick = async () => {
      try { await api('POST', '/spots/' + sp.id + '/rating/' + b.dataset.h, { hidden: b.dataset.v === '1' }); toast(t('done')); draw(); } catch (x) { toast(t('error')); }
    });
  };
  draw();
}
function spotOffer(sp, su) {
  const md = modal(`<h2>${esc(sp.name)} · ${t('spoffer')}</h2>
    <label>${t('spoffertext')}<input id="ot" maxlength="200" value="${esc(sp.offer)}"></label>
    <label>${t('spcode')}<input id="oc" dir="ltr" maxlength="40" value=""></label>
    <div class="row"><button id="oc2" class="sec">${t('cancel')}</button><button class="sm danger" id="oclr">${t('clear_offer')}</button><button id="osave">${t('save')}</button></div>`);
  md.querySelector('#oc2').onclick = () => md.remove();
  md.querySelector('#oclr').onclick = async () => { await api('POST', '/spots/' + sp.id + '/offer', {}); md.remove(); toast(t('done')); render(); };
  md.querySelector('#osave').onclick = async () => {
    const tx = md.querySelector('#ot').value.trim();
    if (tx.length < 3) return toast(t('error'));
    await api('POST', '/spots/' + sp.id + '/offer', { text: tx, code: md.querySelector('#oc').value.trim() });
    md.remove(); toast(t('save_ok')); render();
  };
}
views.spots = async (m, su) => {
  const ss = await api('GET', '/spots');
  m.innerHTML = `<h2>${t('spots')}</h2>${su ? `<div class="row"><button id="ns">+ ${t('newspot')}</button></div>` : `<p class="mut">${t('superonly')}</p>`}<div class="list">${ss.map(s => `<div class="pc">
    <div class="pt"><b>${esc(s.name)}</b> ${tag(s.active ? 'active' : 'banned')} ${s.is_seed ? `<span class="tag open">${t('seed')}</span>` : ''}</div>
    <div class="mut">${esc(s.area || '')}${s.city ? ' · ' + esc(s.city) : ''} · ${t('sp_' + s.price_range)} · ${t('sp_noise_' + s.noise)}</div>
    <div class="mut">${[s.wifi ? t('spwifi') : '', s.power ? t('sppower') : ''].filter(Boolean).join(' · ') || '—'} · ${s.ratings ? '★ ' + s.avg_stars + ' (' + s.ratings + ')' : t('no_ratings')}</div>
    <div class="mut">${s.offer ? '🏷 ' + esc(s.offer) : t('nooffer')}</div>
    <div class="row" style="margin:8px 0 0"><button class="sm sec" data-r="${s.id}">${t('spratings')}</button>${su ? `<button class="sm sec" data-e="${s.id}">${t('edit')}</button><button class="sm sec" data-o="${s.id}">${t('spoffer')}</button>${s.active ? `<button class="sm sec" data-h="${s.id}">${t('sethide')}</button>` : ''}<button class="sm danger" data-x="${s.id}">${t('del')}</button>` : ''}</div></div>`).join('') || `<p class="mut">${t('no_news')}</p>`}</div>`;
  if (su) m.querySelector('#ns').onclick = () => spotForm(null);
  m.querySelectorAll('[data-r]').forEach(b => b.onclick = () => spotRatings(ss.find(x => x.id == b.dataset.r), su));
  m.querySelectorAll('[data-e]').forEach(b => b.onclick = () => spotForm(ss.find(x => x.id == b.dataset.e)));
  m.querySelectorAll('[data-o]').forEach(b => b.onclick = () => spotOffer(ss.find(x => x.id == b.dataset.o), su));
  m.querySelectorAll('[data-h]').forEach(b => b.onclick = async () => { if (confirm(t('confirm'))) { await api('POST', '/spots/' + b.dataset.h + '/hide'); toast(t('done')); render(); } });
  m.querySelectorAll('[data-x]').forEach(b => b.onclick = async () => { if (confirm(t('confirm'))) { try { await api('POST', '/spots/' + b.dataset.x + '/delete'); toast(t('done')); render(); } catch (e) { toast(t('error')); } } });
};
Object.assign(T.ar, { challenges: 'التحديات', newch: 'تحدي جديد', chtitle: 'اسم التحدي', chtarget: 'الهدف (ساعة)', chstart: 'البداية', chend: 'النهاية', chmembers: 'مشترك', chhide: 'إخفاء التحدي', chdel: 'حذف التحدي', chdesc: 'الوصف', chhint: 'التقدم بيتحسب من جلسات مؤقت المذاكرة. الهاءدة: ١ ساعة = 60.' });
Object.assign(T.en, { challenges: 'Challenges', newch: 'New challenge', chtitle: 'Challenge name', chtarget: 'Target (hours)', chstart: 'Starts', chend: 'Ends', chmembers: 'joined', chhide: 'Hide challenge', chdel: 'Delete challenge', chdesc: 'Description', chhint: 'Progress is counted from study timer sessions. Note: 1 hour = 60.' });
function chForm(c) {
  const md = modal(`<h2>${c ? t('edit') : t('newch')}</h2>
    <label>${t('chtitle')}<input id="ct" maxlength="120" value="${esc(c?.title)}"></label>
    <label>${t('chdesc')}<textarea id="cd" rows="3" maxlength="500">${esc(c?.description)}</textarea></label>
    <label>${t('chtarget')}<input id="cm" type="number" min="0.5" step="0.5" value="${c ? (c.target_minutes / 60) : 10}"></label>
    <label>${t('chstart')}<input id="cs" type="datetime-local" value="${c ? evLocal(c.starts_at) : ''}"></label>
    <label>${t('chend')}<input id="ce" type="datetime-local" value="${c ? evLocal(c.ends_at) : ''}"></label>
    <p class="mut">${t('chhint')}</p>
    <div class="row"><button id="cc" class="sec">${t('cancel')}</button><button id="csave">${t('save')}</button></div>`);
  md.querySelector('#cc').onclick = () => md.remove();
  md.querySelector('#csave').onclick = async () => {
    const v = id => md.querySelector('#' + id).value.trim();
    const body = { title: v('ct'), description: v('cd'), target_minutes: Math.round(parseFloat(v('cm') || '0') * 60) };
    if (v('cs')) body.starts_at = new Date(v('cs')).toISOString();
    if (v('ce')) body.ends_at = new Date(v('ce')).toISOString();
    try { await api('POST', '/challenges' + (c ? '/' + c.id : ''), body); md.remove(); toast(t('save_ok')); render(); }
    catch (x) { toast(t('error')); }
  };
}
views.challenges = async (m, su) => {
  const cs = await api('GET', '/challenges');
  m.innerHTML = `<h2>${t('challenges')}</h2>${su ? `<div class="row"><button id="nch">+ ${t('newch')}</button></div>` : `<p class="mut">${t('superonly')}</p>`}<div class="list">${cs.map(c => `<div class="pc">
    <div class="pt"><b>${esc(c.title)}</b> ${tag(c.active ? 'active' : 'banned')} ${c.is_seed ? `<span class="tag">${t('seed')}</span>` : ''}</div>
    <div class="mut">${(c.target_minutes / 60)} ${lang === 'ar' ? 'ساعة' : 'h'} · ${cairo(c.starts_at)} → ${cairo(c.ends_at)}</div>
    <div class="mut">${c.members} ${t('chmembers')}</div>
    <div class="row" style="margin:8px 0 0">${su ? `<button class="sm sec" data-e="${c.id}">${t('edit')}</button>${c.active ? `<button class="sm sec" data-h="${c.id}">${t('chhide')}</button>` : ''}<button class="sm danger" data-x="${c.id}">${t('chdel')}</button>` : ''}</div></div>`).join('') || `<p class="mut">${t('no_news')}</p>`}</div>`;
  if (su) m.querySelector('#nch').onclick = () => chForm(null);
  m.querySelectorAll('[data-e]').forEach(b => b.onclick = () => chForm(cs.find(x => x.id == b.dataset.e)));
  m.querySelectorAll('[data-h]').forEach(b => b.onclick = async () => { if (confirm(t('confirm'))) { await api('POST', '/challenges/' + b.dataset.h + '/hide'); toast(t('done')); render(); } });
  m.querySelectorAll('[data-x]').forEach(b => b.onclick = async () => { if (confirm(t('confirm'))) { try { await api('POST', '/challenges/' + b.dataset.x + '/delete'); toast(t('done')); render(); } catch (e) { toast(t('error')); } } });
};
setLang(lang);

// ---------- Plus: subscriptions + settings ----------
Object.assign(T.ar, {setplan:'تحديد خطة حساب',findacc:'دوّر باسم أو يوزر أو رقم أو إيميل',days:'عدد الأيام',makeplus:'خليه بلس',makepro:'خليه برو',makefree:'رجّعه مجاني',noacc:'مفيش حساب بالاسم ده',plan_free:'مجاني',plan_plus:'بلس',plan_pro:'برو',plus:'بلس',pluscfg:'إعدادات بلس',plusreqs:'طلبات الاشتراك',approve:'تفعيل',reject:'رفض',proof:'صورة التحويل',openimg:'افتح الصورة',nopending:'مفيش طلبات مستنية',plus_egp:'جنيه',plus_price_monthly:'سعر الشهري',plus_price_quarterly:'سعر 3 شهور',ai_free_daily:'مجاني/يوم',ai_free_monthly:'مجاني/30 يوم',ai_plus_daily:'بلس/يوم',ai_plus_monthly:'بلس/30 يوم',ai_plus_quarterly:'بلس/90 يوم',plus_pay_vodafone:'رقم فودافون كاش',plus_pay_instapay:'عنوان إنستاباي',kind_monthly:'شهري',kind_quarterly:'3 شهور',method_vodafone:'فودافون كاش',method_instapay:'إنستاباي',until:'لحد',note_required:'لازم سبب للرفض',pending:'مستني',approved:'متفعّل',rejected:'مرفوض'});
Object.assign(T.en, {setplan:'Set an account plan',findacc:'Search name, username, phone or email',days:'Days',makeplus:'Make Plus',makepro:'Make Pro',makefree:'Set to Free',noacc:'No matching account',plan_free:'Free',plan_plus:'Plus',plan_pro:'Pro',plus:'Plus',pluscfg:'Plus settings',plusreqs:'Subscription requests',approve:'Activate',reject:'Reject',proof:'Transfer photo',openimg:'Open photo',nopending:'No pending requests',plus_egp:'EGP',plus_price_monthly:'Monthly price',plus_price_quarterly:'3-month price',ai_free_daily:'Free / day',ai_free_monthly:'Free / 30d',ai_plus_daily:'Plus / day',ai_plus_monthly:'Plus / 30d',ai_plus_quarterly:'Plus / 90d',plus_pay_vodafone:'Vodafone Cash number',plus_pay_instapay:'InstaPay address',kind_monthly:'Monthly',kind_quarterly:'3 months',method_vodafone:'Vodafone Cash',method_instapay:'InstaPay',until:'until',note_required:'A reason is required to reject',pending:'pending',approved:'active',rejected:'rejected'});

async function proofUrl(path) {
  try {
    const r = await fetch(CFG.url + '/storage/v1/object/sign/plus_proofs/' + path, {
      method: 'POST', headers: Object.assign(H(tok), { 'Content-Type': 'application/json' }),
      body: JSON.stringify({ expiresIn: 3600 }) });
    const j = await r.json();
    return j.signedURL ? CFG.url + '/storage/v1' + j.signedURL : null;
  } catch { return null; }
}

views.plus = async function (m, su) {
  const st = await rpc('admin_plus_settings');
  const cfgKeys = ['plus_price_monthly','plus_price_quarterly','ai_free_daily','ai_free_monthly','ai_plus_daily','ai_plus_monthly','ai_plus_quarterly','plus_pay_vodafone','plus_pay_instapay'];
  const fld = k => `<label style="max-width:${k.indexOf('plus_pay') === 0 ? 230 : 150}px">${t(k)}<input data-k="${k}" value="${esc(st[k] == null ? '' : st[k])}" dir="ltr"></label>`;
  m.innerHTML = `<h2>${t('plus')}</h2><h3>${t('pluscfg')}</h3>
    <div class="row" style="flex-wrap:wrap;align-items:end">${cfgKeys.map(fld).join('')}<button id="sv"${su ? '' : ' disabled'}>${t('save')}</button></div>
    <h3>${t('setplan')}</h3>
    <div class="row" style="flex-wrap:wrap;align-items:end"><label style="max-width:300px">${t('findacc')}<input id="pq"></label><button id="pgo">${t('search')}</button></div>
    <div id="pres"></div>
    <h3>${t('plusreqs')}</h3><div id="rq"></div>`;
  const findAcc = async () => {
    const box = m.querySelector('#pres');
    try {
      const rs = await rpc('admin_find_accounts', { p_q: m.querySelector('#pq').value });
      const mobile = window.innerWidth < 700;
      const pl = r => t('plan_' + r.plan) + (r.plan_until ? ' · ' + t('until') + ' ' + String(r.plan_until).slice(0, 10) : '');
      const btns = r => `<button class="sm" data-pp="plus" data-u="${r.id}">${t('makeplus')}</button> <button class="sm sec" data-pp="pro" data-u="${r.id}">${t('makepro')}</button> <button class="sm danger" data-pp="free" data-u="${r.id}">${t('makefree')}</button>`;
      const days = r => `<input type="number" value="30" min="1" max="365" style="width:70px" data-d="${r.id}">`;
      if (!rs.length) box.innerHTML = `<p class="mut">${t('noacc')}</p>`;
      else if (mobile) box.innerHTML = `<div class="list">${rs.map(r => `<div class="pc"><div class="pt"><b>${esc(r.name)}</b> <span class="mut" dir="ltr">${esc(r.username ? '@' + r.username : '')}</span></div><div class="mut" dir="ltr">${esc(r.phone || r.email || '')}</div><div style="margin:6px 0">${pl(r)}</div><div class="row" style="flex-wrap:wrap;align-items:center;margin:0">${days(r)}${btns(r)}</div></div>`).join('')}</div>`;
      else box.innerHTML = `<table><tr><th>${t('name')}</th><th></th><th>${t('plus')}</th><th>${t('days')}</th><th></th></tr>${rs.map(r => `<tr><td><b>${esc(r.name)}</b></td><td class="mut" dir="ltr">${esc(r.username ? '@' + r.username : '')} ${esc(r.phone || r.email || '')}</td><td>${pl(r)}</td><td>${days(r)}</td><td>${btns(r)}</td></tr>`).join('')}</table>`;
      box.querySelectorAll('[data-pp]').forEach(b => b.onclick = async () => {
        if (!confirm(t('confirm'))) return;
        const d = box.querySelector('[data-d="' + b.dataset.u + '"]');
        try { await rpc('admin_set_plan', { p_user: b.dataset.u, p_plan: b.dataset.pp, p_days: +(d && d.value) || 30 }); toast(t('done')); findAcc(); }
        catch { toast(t('error')); }
      });
    } catch { toast(t('error')); }
  };
  m.querySelector('#pgo').onclick = findAcc;
  m.querySelector('#pq').onkeydown = e => { if (e.key === 'Enter') findAcc(); };
  findAcc();
  if (su) m.querySelector('#sv').onclick = async () => {
    const ins = m.querySelectorAll('input[data-k]');
    for (const i of ins) {
      try { await rpc('admin_plus_set_setting', { p_key: i.dataset.k, p_value: i.value }); }
      catch { toast(t('error') + ' ' + i.dataset.k); return; }
    }
    toast(t('done'));
  };
  const load = async (status) => {
    const rs = await rpc('admin_plus_requests', { p_status: status });
    const mobile = window.innerWidth < 700;
    const acts = r => `<button class="sm" data-a="approve" data-id="${r.id}">${t('approve')}</button> <button class="sm danger" data-a="reject" data-id="${r.id}">${t('reject')}</button>`;
    const pr = r => r.proof_path ? `<button class="sm sec" data-p="${esc(r.proof_path)}">${t('openimg')}</button>` : '<span class="mut">-</span>';
    const head = r => `<b>${esc(r.name)}</b> <span class="mut" dir="ltr">${esc(r.username ? '@' + r.username : '')} ${esc(r.phone || '')}</span>`;
    const body = r => `${t('kind_' + r.plan_kind)} · ${r.amount} ${t('plus_egp')} · ${t('method_' + r.method)} <span dir="ltr">${esc(r.ref)}</span>`;
    const when2 = r => when(r.created_at) + (r.current_plan === 'plus' ? ' · ' + t('until') + ' ' + (r.current_until || '').slice(0, 10) : '');
    document.getElementById('rq').innerHTML = rs.length ? (mobile
      ? `<div class="list">${rs.map(r => `<div class="pc"><div class="pt">${head(r)} ${tag(r.status)}</div><div class="mut">${body(r)}</div><div class="mut">${when2(r)}</div><div class="row" style="margin:8px 0 0">${pr(r)}${r.status === 'pending' ? acts(r) : ''}</div></div>`).join('')}</div>`
      : `<table><tr><th>#</th><th>${t('name')}</th><th>${t('plus')}</th><th>${t('proof')}</th><th>${t('time')}</th><th>${t('status')}</th><th></th></tr>${rs.map(r => `<tr><td>${r.id}</td><td>${head(r)}</td><td>${body(r)}</td><td>${pr(r)}</td><td>${when2(r)}</td><td>${tag(r.status)}</td><td>${r.status === 'pending' ? acts(r) : ''}</td></tr>`).join('')}</table>`)
      : `<p class="mut">${t('nopending')}</p>`;
    document.querySelectorAll('#rq [data-p]').forEach(b => b.onclick = async () => {
      const u = await proofUrl(b.dataset.p);
      if (u) window.open(u, '_blank'); else toast(t('error'));
    });
    document.querySelectorAll('#rq [data-a]').forEach(b => b.onclick = async () => {
      try {
        if (b.dataset.a === 'approve') {
          if (!confirm(t('confirm'))) return;
          await rpc('admin_plus_review', { p_id: +b.dataset.id, p_action: 'approve', p_note: null });
        } else {
          const note = prompt(t('note_required')) || '';
          if (note.trim().length < 2) { toast(t('note_required')); return; }
          await rpc('admin_plus_review', { p_id: +b.dataset.id, p_action: 'reject', p_note: note });
        }
        toast(t('done')); load('pending');
      } catch (e) { toast(t('error')); }
    });
  };
  load('pending');
};

// ---------- Establishments: review places + manage types ----------
Object.assign(T.ar, { est: 'المنشآت', est_pending: 'مستنية الموافقة', est_all: 'كل المنشآت', est_types: 'أنواع الأماكن', est_off: 'تعطيل', est_on: 'تفعيل',
  est_owner: 'صاحب المكان', est_hours: 'المواعيد', est_features: 'المميزات', est_none: 'مفيش حاجة هنا',
  est_new_type: 'نوع جديد', est_key: 'الكود', est_label_ar: 'الاسم بالعربي', est_label_en: 'الاسم بالإنجليزي',
  est_sort: 'الترتيب', est_note: 'ملاحظة للمالك', est_hint: 'اكتب ملاحظة توضح للمالك إيه اللي ناقص' });
Object.assign(T.en, { est: 'Places', est_pending: 'Pending approval', est_all: 'All places', est_types: 'Place types', est_off: 'Disable', est_on: 'Enable',
  est_owner: 'Owner', est_hours: 'Hours', est_features: 'Features', est_none: 'Nothing here',
  est_new_type: 'New type', est_key: 'Key', est_label_ar: 'Arabic label', est_label_en: 'English label',
  est_sort: 'Sort', est_note: 'Note to the owner', est_hint: 'Say what the owner needs to fix' });

function estHours(h) {
  if (!h || typeof h !== 'object') return '<span class="mut">-</span>';
  const days = ['sat', 'sun', 'mon', 'tue', 'wed', 'thu', 'fri'];
  const out = days.filter(d => h[d] && h[d].open).map(d => `${d} ${esc(h[d].open)}-${esc(h[d].close || '')}`);
  return out.length ? `<span dir="ltr">${out.join(' · ')}</span>` : '<span class="mut">-</span>';
}

views.est = async function (m, su) {
  m.innerHTML = `<h2>${t('est')}</h2>
    <div class="row" style="margin-bottom:10px">
      <select id="ef"><option value="pending">${t('est_pending')}</option><option value="">${t('est_all')}</option></select>
    </div>
    <div id="el"></div>
    <h3>${t('est_types')}</h3><div id="et"></div>`;
  const draw = async () => {
    const status = document.getElementById('ef').value;
    const rs = await api('GET', '/est' + (status ? '?status=' + encodeURIComponent(status) : ''));
    const mobile = window.innerWidth < 700;
    const acts = r => `<button class="sm" data-ok="${r.id}">${t('approve')}</button> <button class="sm danger" data-no="${r.id}">${t('reject')}</button>`;
    const head = r => `<b>${esc(r.name)}</b> <span class="mut">${esc(r.type_ar || '')}</span>`;
    const body = r => `${esc(r.area || '')}${r.city ? ' · ' + esc(r.city) : ''}${r.phone ? ' · ' + esc(r.phone) : ''}
      <div class="mut">${t('est_owner')}: ${esc(r.owner_name || '')}</div>
      <div class="mut">${t('est_hours')}: ${estHours(r.hours)}</div>
      <div class="mut">${t('est_features')}: ${(r.features || []).map(esc).join('، ') || '-'}</div>
      ${r.review_note ? `<div class="mut">${t('est_note')}: ${esc(r.review_note)}</div>` : ''}`;
    document.getElementById('el').innerHTML = rs.length ? (mobile
      ? `<div class="list">${rs.map(r => `<div class="pc"><div class="pt">${head(r)} ${tag(r.status)}</div><div class="mut">${body(r)}</div><div class="row" style="margin:8px 0 0">${su && r.status === 'pending' ? acts(r) : ''}</div></div>`).join('')}</div>`
      : `<table><tr><th>#</th><th>${t('name')}</th><th>${t('est_hours')}</th><th>${t('time')}</th><th>${t('status')}</th><th></th></tr>${rs.map(r => `<tr><td>${r.id}</td><td>${head(r)}<div class="mut">${body(r)}</div></td><td>${estHours(r.hours)}</td><td>${when(r.created_at)}</td><td>${tag(r.status)}</td><td>${su && r.status === 'pending' ? acts(r) : ''}</td></tr>`).join('')}</table>`)
      : `<p class="mut">${t('est_none')}</p>`;
    document.querySelectorAll('#el [data-ok]').forEach(b => b.onclick = async () => {
      if (!confirm(t('confirm'))) return;
      try { await api('POST', '/est/' + b.dataset.ok, { ok: true, note: '' }); toast(t('done')); draw(); }
      catch (e) { toast(t('error')); }
    });
    document.querySelectorAll('#el [data-no]').forEach(b => b.onclick = async () => {
      const note = prompt(t('est_hint')) || '';
      if (note.trim().length < 2) { toast(t('note_required')); return; }
      try { await api('POST', '/est/' + b.dataset.no, { ok: false, note }); toast(t('done')); draw(); }
      catch (e) { toast(t('error')); }
    });
    const ts = await api('GET', '/est/types');
    document.getElementById('et').innerHTML = `<table><tr><th>${t('est_key')}</th><th>${t('est_label_ar')}</th><th>${t('est_label_en')}</th><th>${t('est_sort')}</th><th>${t('status')}</th><th></th></tr>
      ${ts.map(x => `<tr><td dir="ltr">${esc(x.key)}</td><td><input data-lr="${x.id}" value="${esc(x.label_ar)}" style="max-width:150px"></td>
        <td><input data-le="${x.id}" value="${esc(x.label_en)}" style="max-width:150px" dir="ltr"></td>
        <td><input data-so="${x.id}" type="number" value="${x.sort}" style="max-width:80px"></td>
        <td><button class="sm ${x.active ? 'danger' : ''}" data-tg="${x.id}" data-act="${x.active ? 0 : 1}">${x.active ? t('est_off') : t('est_on')}</button></td>
        <td>${su ? `<button class="sm sec" data-st="${x.id}">${t('save')}</button>` : ''}</td></tr>`).join('')}
      ${su ? `<tr><td><input id="nk" placeholder="key" dir="ltr" style="max-width:110px"></td><td><input id="nar" placeholder="${t('est_label_ar')}" style="max-width:150px"></td>
        <td><input id="nen" placeholder="${t('est_label_en')}" dir="ltr" style="max-width:150px"></td><td><input id="nso" type="number" value="100" style="max-width:80px"></td>
        <td colspan="2"><button class="sm" id="nt">${t('est_new_type')}</button></td></tr>` : ''}</table>`;
    document.querySelectorAll('#et [data-tg]').forEach(b => b.onclick = async () => {
      const id = b.dataset.tg;
      try {
        await api('POST', '/est/types', { id, active: b.dataset.act === '1' });
        toast(t('done')); draw();
      } catch (e) { toast(t('error')); }
    });
    document.querySelectorAll('#et [data-st]').forEach(b => b.onclick = async () => {
      const id = b.dataset.st;
      try {
        await api('POST', '/est/types', { id, label_ar: document.querySelector(`[data-lr="${id}"]`).value,
          label_en: document.querySelector(`[data-le="${id}"]`).value, sort: +document.querySelector(`[data-so="${id}"]`).value });
        toast(t('done')); draw();
      } catch (e) { toast(t('error')); }
    });
    const nt = document.getElementById('nt');
    if (nt) nt.onclick = async () => {
      const key = document.getElementById('nk').value.trim();
      const ar = document.getElementById('nar').value.trim();
      if (!key || !ar) { toast(t('error')); return; }
      try {
        await api('POST', '/est/types', { key, label_ar: ar, label_en: document.getElementById('nen').value.trim() || ar,
          sort: +document.getElementById('nso').value || 100 });
        toast(t('done')); draw();
      } catch (e) { toast(t('error')); }
    };
  };
  document.getElementById('ef').onchange = draw;
  await draw();
};

/* ---------- home ---------- */
views.dash = async function (m) {
  const today = new Date().toLocaleDateString('ar-EG', { timeZone: 'Africa/Cairo', weekday: 'long', day: 'numeric', month: 'long' });
  const rows = [
    ['users', 'المستخدمون والحسابات', 'بحث، خطة مجاني/بلس/برو، إيقاف'],
    ['activities', 'المحتوى والأنشطة', 'بوستات، فعاليات، تحديات، ملاعب، حجوزات'],
    ['est', 'الأماكن وأنواعها', 'اعتماد الأماكن والعروض'],
    ['ai', 'الذكاء الاصطناعي', 'المزوّدين والمفاتيح والحدود'],
    ['plus', 'الاشتراكات وبلس', 'الأسعار وحدود الاستخدام'],
    ['audit', 'سجل التغييرات', 'مين عمل إيه وامتى'],
  ];
  m.innerHTML = `<div class="greet"><h2>أهلاً ${esc((user && user.name) || '')}</h2><p class="mut">${esc(today)}</p></div>
    <h4 class="sec" style="margin-top:16px">محتاج تصرّف منك</h4>
    <div class="acts">
      <button class="act" data-go="tasks"><div class="ic" style="background:rgba(227,184,114,.16);color:#E3B872">★</div><b>طلبات بلس/برو</b><small>تفعيل يدوي بعد التحويل</small><span class="badge" id="b-plus" hidden>0</span></button>
      <button class="act" data-go="tasks"><div class="ic" style="background:rgba(31,163,123,.16);color:#4FD1A5">✓</div><b>طلبات المشرفين</b><small>موافقة أو رفض</small><span class="badge" id="b-men" hidden>0</span></button>
      <button class="act" data-go="reports"><div class="ic" style="background:rgba(255,128,128,.16);color:#FF8080">⚑</div><b>بلاغات جديدة</b><small>محتاجة مراجعة</small><span class="badge" id="b-rep" hidden>0</span></button>
      <button class="act" data-go="est"><div class="ic" style="background:rgba(31,163,123,.16);color:#4FD1A5">⌖</div><b>الأماكن</b><small>اعتماد الأماكن الجديدة</small><span class="badge" id="b-est" hidden>0</span></button>
      <button class="act" data-go="products"><div class="ic" style="background:rgba(157,180,217,.16);color:#9DB4D9">▤</div><b>المنتجات</b><small>إضافة، تعديل، إيقاف</small></button>
    </div>
    <h4 class="sec">إدارة</h4>
    <div class="rows">${rows.map(([k, a, b]) => `<button class="rowcard" data-go="${k}"><div class="nm">${a}<small>${b}</small></div><span class="chev">‹</span></button>`).join('')}</div>
    <h4 class="sec">أرقام</h4>
    <div class="cards" id="dstats"><div class="card"><b>—</b><span>بيتحمّل</span></div></div>`;
  m.querySelectorAll('[data-go]').forEach(b => b.onclick = () => { page = b.dataset.go; render(); });
  const badge = (id, n) => { const e = document.getElementById(id); if (e && n > 0) { e.textContent = n; e.hidden = false; } };
  rpc('admin_plus_requests', { p_status: 'pending' }).then(r => badge('b-plus', (r || []).length)).catch(() => {});
  rpc('admin_list_mentors').then(r => badge('b-men', (r || []).filter(x => x.status === 'pending').length)).catch(() => {});
  rpc('admin_est_list', { p_status: 'pending' }).then(r => badge('b-est', (r || []).length)).catch(() => {});
  rpc('admin_new_reports_count').then(n => badge('b-rep', Number(n) || 0)).catch(() => {});
  if (window.Notification && Notification.permission === 'default') {
    const b = document.createElement('button');
    b.className = 'rowcard';
    b.innerHTML = '<div class="nm">فعّل إشعارات البلاغات<small>إشعار على الجهاز أول ما بلاغ جديد يوصل</small></div><span class="chev">‹</span>';
    b.onclick = () => Notification.requestPermission().then(() => b.remove());
    document.querySelector('.acts')?.after(b);
  }
  try {
    const s = await api('GET', '/stats');
    document.getElementById('dstats').innerHTML = [['المستخدمين', s.users], ['الرسايل', s.messages], ['المجموعات', s.groups], ['بلاغات مفتوحة', s.open_reports]]
      .map(([a, b]) => `<div class="card"><b>${b == null ? '—' : b}</b><span>${a}</span></div>`).join('');
  } catch {
    const box = document.getElementById('dstats');
    if (box) box.innerHTML = '<div class="card"><b>—</b><span>الأرقام مش متاحة دلوقتي</span></div>';
  }
};

/* ---------- unified account search ---------- */
views.find = async function (m) {
  const q = gqText.trim();
  m.innerHTML = `<h2>نتايج البحث</h2><p class="mut" style="margin-bottom:12px">بتدوّر على: <b>${esc(q)}</b></p><div id="fr"><p class="mut">بدوّر…</p></div>`;
  const box = document.getElementById('fr');
  let rs = [];
  try { rs = (await rpc('admin_find_accounts', { p_q: q })) || []; }
  catch { box.innerHTML = '<p class="err">مش قادر أدوّر دلوقتي. جرّب تاني.</p>'; return; }
  if (!rs.length) { box.innerHTML = '<p class="mut">مفيش حساب بالاسم أو الرقم ده.</p>'; return; }
  const pl = r => r.plan_until ? 'لحد ' + String(r.plan_until).slice(0, 10) : '';
  const stl = s => ({ active: 'نشط', suspended: 'موقوف', banned: 'محظور' })[s] || s;
  const ptag = r => r.plan === 'pro' ? '<span class="tag active">برو</span>' : r.plan === 'plus' ? '<span class="tag pending">بلس</span>' : '<span class="tag">مجاني</span>';
  box.innerHTML = `<div class="list">${rs.map(r => `<div class="pc">
      <div class="pt"><b>${esc(r.name || '')}</b> <span class="mut" dir="ltr">${esc(r.username ? '@' + r.username : '')}</span></div>
      <div class="mut" dir="ltr" style="font-size:12px">${esc(r.phone || '')} ${esc(r.email || '')}</div>
      <div style="margin:7px 0">${ptag(r)} ${esc(pl(r))} · <span class="tag ${esc(r.status || '')}">${esc(stl(r.status))}</span></div>
      <div class="qacts" style="align-items:center">
        <input type="number" value="30" min="1" max="365" style="width:76px;margin:0" data-d="${r.id}" title="عدد الأيام">
        <button class="sm" data-pp="plus" data-u="${r.id}">بلس</button>
        <button class="sm sec" data-pp="pro" data-u="${r.id}">برو</button>
        <button class="sm danger" data-pp="free" data-u="${r.id}">مجاني</button>
        <button class="sm sec" data-view="${r.id}">تفاصيل</button>
      </div></div>`).join('')}</div>`;
  const rerun = () => views.find(m);
  box.querySelectorAll('[data-pp]').forEach(b => b.onclick = async () => {
    if (!confirm('تغيير خطة الحساب؟')) return;
    const d = box.querySelector('[data-d="' + b.dataset.u + '"]');
    try {
      await rpc('admin_set_plan', { p_user: b.dataset.u, p_plan: b.dataset.pp, p_days: +(d && d.value) || 30 });
      toast(t('done')); rerun();
    } catch { toast(t('error')); }
  });
  box.querySelectorAll('[data-view]').forEach(b => b.onclick = () => userAct('view', b.dataset.view, rerun));
};

/* ---------- pending queue ---------- */
views.tasks = async function (m) {
  m.innerHTML = `<h2>طلبات مستنية</h2><div id="tq"><p class="mut">بجيب الطلبات…</p></div>`;
  const box = document.getElementById('tq');
  let plus = [], mentors = [], est = [];
  try {
    const r = await Promise.all([
      rpc('admin_plus_requests', { p_status: 'pending' }).catch(() => []),
      rpc('admin_list_mentors').catch(() => []),
      rpc('admin_est_list', { p_status: 'pending' }).catch(() => []),
    ]);
    plus = r[0] || []; mentors = r[1] || []; est = r[2] || [];
  } catch { box.innerHTML = '<p class="err">مش قادر أجيب الطلبات دلوقتي.</p>'; return; }
  const mp = mentors.filter(x => x.status === 'pending');
  const sec = (title, n, inner) => `<div class="queue"><div class="qh">${title}<span class="n">${n}</span></div>${inner}</div>`;
  box.innerHTML =
    sec('طلبات بلس/برو', plus.length, plus.map(r => `<div class="qitem">
        <div class="qt"><b>${esc(r.name || '')}</b> <span class="mut" dir="ltr">${esc(r.username ? '@' + r.username : '')} ${esc(r.phone || '')}</span></div>
        <div class="qs">${esc(t('kind_' + r.plan_kind))} · ${r.amount} جنيه · ${esc(t('method_' + r.method))} <span dir="ltr">${esc(r.ref || '')}</span> · ${when(r.created_at)}</div>
        <div class="qacts">${r.proof_path ? `<button class="sm sec" data-proof="${esc(r.proof_path)}">صورة التحويل</button>` : ''}<button class="sm" data-pa="approve" data-id="${r.id}">تفعيل</button><button class="sm danger" data-pa="reject" data-id="${r.id}">رفض</button></div>
      </div>`).join('') || '<p class="mut">مفيش طلبات مستنية.</p>') +
    sec('طلبات المشرفين', mp.length, mp.map(x => `<div class="qitem">
        <div class="qt"><b>${esc(x.name || '')}</b></div>
        <div class="qs">${esc(x.headline || '')}${x.area ? ' · ' + esc(x.area) : ''}${x.city ? ' · ' + esc(x.city) : ''}</div>
        <div class="qacts"><button class="sm" data-ms="active" data-id="${x.id}">موافقة</button><button class="sm danger" data-ms="hidden" data-id="${x.id}">رفض</button></div>
      </div>`).join('') || '<p class="mut">مفيش طلبات مشرفين.</p>') +
    sec('أماكن مستنية الاعتماد', est.length, est.map(r => `<div class="qitem">
        <div class="qt"><b>${esc(r.name || '')}</b> <span class="mut">${esc(r.type_ar || '')}</span></div>
        <div class="qs">${esc(r.area || '')}${r.city ? ' · ' + esc(r.city) : ''} · صاحب المكان: ${esc(r.owner_name || '-')}</div>
        <div class="qacts"><button class="sm" data-eo="${r.id}">اعتماد</button><button class="sm danger" data-en="${r.id}">رفض</button></div>
      </div>`).join('') || '<p class="mut">مفيش أماكن مستنية.</p>');
  box.querySelectorAll('[data-proof]').forEach(b => b.onclick = async () => {
    const u = await proofUrl(b.dataset.proof);
    if (u) window.open(u, '_blank'); else toast(t('error'));
  });
  box.querySelectorAll('[data-pa]').forEach(b => b.onclick = async () => {
    try {
      if (b.dataset.pa === 'approve') {
        if (!confirm('تفعيل الاشتراك للحساب ده؟')) return;
        await rpc('admin_plus_review', { p_id: +b.dataset.id, p_action: 'approve', p_note: null });
      } else {
        const note = prompt('سبب الرفض (لازم)') || '';
        if (note.trim().length < 2) { toast(t('note_required')); return; }
        await rpc('admin_plus_review', { p_id: +b.dataset.id, p_action: 'reject', p_note: note });
      }
      toast(t('done')); paint();
    } catch { toast(t('error')); }
  });
  box.querySelectorAll('[data-ms]').forEach(b => b.onclick = async () => {
    if (!confirm('تأكيد القرار؟')) return;
    try { await rpc('admin_set_mentor_status', { p_id: +b.dataset.id, p_status: b.dataset.ms }); toast(t('done')); paint(); }
    catch { toast(t('error')); }
  });
  box.querySelectorAll('[data-eo]').forEach(b => b.onclick = async () => {
    if (!confirm('اعتماد المكان؟')) return;
    try { await api('POST', '/est/' + b.dataset.eo, { ok: true, note: '' }); toast(t('done')); paint(); }
    catch { toast(t('error')); }
  });
  box.querySelectorAll('[data-en]').forEach(b => b.onclick = async () => {
    const note = prompt('اكتب للمالك إيه اللي ناقص (لازم)') || '';
    if (note.trim().length < 2) { toast(t('note_required')); return; }
    try { await api('POST', '/est/' + b.dataset.en, { ok: false, note }); toast(t('done')); paint(); }
    catch { toast(t('error')); }
  });
};

/* ---------- store products ---------- */
const KIND_L = { plus: 'بلس', pro: 'برو', item: 'منتج' };
views.products = async function (m, su) {
  m.innerHTML = `<div class="hd"><h2>المنتجات</h2>${su ? '<button id="np">+ منتج جديد</button>' : ''}</div>
    <p class="mut" style="margin-bottom:12px">ده اللي بيظهر في متجر النقاط جوه التطبيق. السعر بالنقط، والمنتج الموقوف مش بيظهر للمستخدمين.</p>
    <div id="pl"><p class="mut">بيتحمّل…</p></div><h3>آخر الطلبات</h3><div id="ol"></div>`;
  const form = p => modal(`<h2>${p ? 'تعديل منتج' : 'منتج جديد'}</h2>
    <label>الاسم<input id="fn" maxlength="80" value="${esc(p ? p.name : '')}"></label>
    <label>الوصف<input id="fd" maxlength="200" value="${esc(p ? (p.description || '') : '')}"></label>
    <label>السعر بالنقط<input id="fp" type="number" min="0" value="${esc(p ? p.price : 4900)}"></label>
    <label>النوع<select id="fk"><option value="plus"${p && p.kind === 'plus' ? ' selected' : ''}>بلس</option><option value="pro"${p && p.kind === 'pro' ? ' selected' : ''}>برو</option><option value="item"${p && p.kind === 'item' ? ' selected' : ''}>منتج</option></select></label>
    <label>المدة بالأيام<input id="fdy" type="number" min="0" max="3650" value="${esc(p ? p.days : 30)}"></label>
    <label style="display:flex;gap:8px;align-items:center;margin-bottom:10px"><input type="checkbox" id="fa" style="width:auto;margin:0"${!p || p.active ? ' checked' : ''}> ظاهر في المتجر</label>
    <div class="qacts"><button id="fs">حفظ</button><button class="sec" id="fc">إلغاء</button></div>`, md => {
    md.querySelector('#fc').onclick = () => md.remove();
    md.querySelector('#fs').onclick = async () => {
      const name = md.querySelector('#fn').value.trim();
      if (!name) { toast('الاسم مطلوب'); return; }
      const price = +md.querySelector('#fp').value;
      if (!(price >= 0)) { toast('السعر لازم يكون رقم'); return; }
      try {
        await rpc('admin_store_save', {
          p_id: p ? p.id : null, p_name: name, p_description: md.querySelector('#fd').value.trim(),
          p_price: price, p_kind: md.querySelector('#fk').value,
          p_days: +md.querySelector('#fdy').value || 30, p_active: md.querySelector('#fa').checked,
        });
        md.remove(); toast('اتحفظ'); draw();
      } catch { toast(t('error')); }
    };
  });
  const draw = async () => {
    let d = null;
    try { d = await rpc('admin_store_products'); }
    catch { document.getElementById('pl').innerHTML = '<p class="err">مش قادر أجيب المنتجات دلوقتي.</p>'; return; }
    const ps = (d && d.products) || [], os = (d && d.orders) || [];
    const mobile = window.innerWidth < 820;
    const st = p => `<span class="tag ${p.active ? 'active' : 'hidden'}">${p.active ? 'ظاهر' : 'موقوف'}</span>`;
    const acts = p => su ? `<button class="sm sec" data-ed="${p.id}">تعديل</button> <button class="sm sec" data-tg="${p.id}" data-on="${p.active ? 1 : 0}">${p.active ? 'إيقاف' : 'تشغيل'}</button> <button class="sm danger" data-del="${p.id}">حذف</button>` : '';
    document.getElementById('pl').innerHTML = ps.length
      ? (mobile
        ? `<div class="list">${ps.map(p => `<div class="pc"><div class="pt"><b>${esc(p.name)}</b> ${st(p)}</div><div class="mut" style="font-size:12.5px">${esc(p.description || '')}</div><div style="margin:7px 0"><b>${p.price}</b> نقطة · ${KIND_L[p.kind] || esc(p.kind)}${p.days ? ' · ' + p.days + ' يوم' : ''}</div><div class="qacts">${acts(p)}</div></div>`).join('')}</div>`
        : `<table><tr><th>المنتج</th><th>النوع</th><th>السعر (نقطة)</th><th>المدة</th><th>الحالة</th><th></th></tr>${ps.map(p => `<tr><td><b>${esc(p.name)}</b><div class="mut" style="font-size:12px">${esc(p.description || '')}</div></td><td>${KIND_L[p.kind] || esc(p.kind)}</td><td>${p.price}</td><td>${p.days || '-'}</td><td>${st(p)}</td><td>${acts(p)}</td></tr>`).join('')}</table>`)
      : '<p class="mut">مفيش منتجات لسه.</p>';
    document.getElementById('ol').innerHTML = os.length
      ? `<table><tr><th>#</th><th>المستخدم</th><th>المنتج</th><th>النقط</th><th>الوقت</th></tr>${os.map(o => `<tr><td>${o.id}</td><td>${esc(o.user_name || '')}</td><td>${esc(o.product_name || '')}</td><td>${o.price}</td><td>${when(o.created_at)}</td></tr>`).join('')}</table>`
      : '<p class="mut">مفيش طلبات لسه.</p>';
    const find = id => ps.find(x => String(x.id) === String(id));
    document.querySelectorAll('#pl [data-ed]').forEach(b => b.onclick = () => form(find(b.dataset.ed)));
    document.querySelectorAll('#pl [data-tg]').forEach(b => b.onclick = async () => {
      const p = find(b.dataset.tg); if (!p) return;
      try {
        await rpc('admin_store_save', { p_id: p.id, p_name: p.name, p_description: p.description || '', p_price: p.price, p_kind: p.kind, p_days: p.days, p_active: b.dataset.on !== '1' });
        toast('تم'); draw();
      } catch { toast(t('error')); }
    });
    document.querySelectorAll('#pl [data-del]').forEach(b => b.onclick = async () => {
      if (!confirm('حذف المنتج نهائي؟')) return;
      try { await rpc('admin_store_delete', { p_id: +b.dataset.del }); toast('اتحذف'); draw(); }
      catch { toast(t('error')); }
    });
  };
  if (su) document.getElementById('np').onclick = () => form(null);
  await draw();
};

/* ---------- grouped content tabs ---------- */
const ACTS = [['content', 'المحتوى'], ['news', 'الإعلانات'], ['events', 'الفعاليات'], ['challenges', 'التحديات'], ['spots', 'أماكن الدراسة'], ['pitches', 'الملاعب'], ['bookings', 'الحجوزات'], ['mentors', 'المشرفين'], ['reports', 'البلاغات']];
views.activities = async function (m, su) {
  m.innerHTML = `<h2>المحتوى والأنشطة</h2><div class="tabs" id="tabs">${ACTS.map(([k, l], i) => `<a data-t="${k}" class="${i === 0 ? 'on' : ''}">${l}</a>`).join('')}</div><div id="act"></div>`;
  const box = document.getElementById('act');
  const go = async k => {
    m.querySelectorAll('[data-t]').forEach(a => a.classList.toggle('on', a.dataset.t === k));
    box.innerHTML = '<p class="mut">بيتحمّل…</p>';
    try { await views[k](box, su); }
    catch (e) { console.error(e); box.innerHTML = '<p class="err">الشاشة دي مش راضية تتحمّل.</p>'; }
    setTimeout(autoGrow, 60);
  };
  m.querySelectorAll('[data-t]').forEach(a => a.onclick = () => go(a.dataset.t));
  await go(ACTS[0][0]);
};

/* ---------- more ---------- */
views.more = async function (m) {
  const rows = [
    ['plus', 'الاشتراكات وبلس', 'الأسعار، حدود الذكاء الاصطناعي، أرقام الدفع'],
    ['ai', 'الذكاء الاصطناعي', 'المزوّدين والمفاتيح والحدود'],
    ['est', 'الأماكن وأنواعها', 'اعتماد الأماكن وإدارة الأنواع'],
    ['staff', 'الأدوار', 'مين أدمن ومين مشرف'],
    ['invites', 'الدعوات', 'أكواد الدخول'],
    ['audit', 'سجل التغييرات', 'مين عمل إيه وامتى'],
  ];
  m.innerHTML = `<h2>المزيد</h2><div class="rows">${rows.map(([k, a, b]) => `<button class="rowcard" data-go="${k}"><div class="nm">${a}<small>${b}</small></div><span class="chev">‹</span></button>`).join('')}</div>
    <div class="qacts"><button class="sec" id="lg2">${lang === 'ar' ? 'English' : 'عربي'}</button><button class="sec" id="lo2">تسجيل خروج</button></div>`;
  m.querySelectorAll('[data-go]').forEach(b => b.onclick = () => { page = b.dataset.go; render(); });
  document.getElementById('lg2').onclick = () => setLang(lang === 'ar' ? 'en' : 'ar');
  document.getElementById('lo2').onclick = logout;
};

/* ---------- users: cards on phone, table-free ---------- */
views.users = async function (m, su) {
  m.innerHTML = `<h2>المستخدمون</h2>
    <div class="row" style="display:flex;gap:8px;margin-bottom:10px"><input id="uq" placeholder="ابحث بالاسم أو الرقم أو الإيميل" style="margin:0"></div>
    <div id="ul"><p class="mut">بيتحمّل…</p></div>`;
  const box = document.getElementById('ul');
  const q = m.querySelector('#uq');
  const rolel = r => ({ user: 'مستخدم', moderator: 'مشرف', super_admin: 'مدير عام' })[r] || r || '';
  const stl = s => ({ active: 'نشط', suspended: 'موقوف', banned: 'محظور' })[s] || s;
  const load = async () => {
    box.innerHTML = '<p class="mut">بيتحمّل…</p>';
    let us = [];
    try { us = (await api('GET', '/users?q=' + encodeURIComponent(q.value))) || []; }
    catch { box.innerHTML = '<p class="err">مش قادر أجيب المستخدمين دلوقتي.</p>'; return; }
    if (!us.length) { box.innerHTML = '<p class="mut">مفيش نتايج.</p>'; return; }
    box.innerHTML = `<div class="list">${us.map(u => `<div class="pc">
        <div class="pt"><b>${esc(u.name || '')}</b> <span class="tag ${esc(u.status || '')}">${esc(stl(u.status))}</span></div>
        <div class="mut" style="font-size:12px">${esc(u.city || '')}${u.school ? ' · ' + esc(u.school) : ''}${u.role ? ' · ' + esc(rolel(u.role)) : ''}</div>
        <div class="mut" dir="ltr" style="font-size:12px">${u.username ? '@' + esc(u.username) : '<span>مفيش يوزرنيم</span>'}</div>
        <div class="mut" dir="ltr" style="font-size:12px">${esc(u.phone || '')} ${esc(u.email || '')}</div>
        <div style="margin:7px 0">النقط: <b>${u.points == null ? '—' : u.points}</b></div>
        <div class="qacts">
          <button class="sm sec" data-a="view" data-id="${u.id}">تفاصيل</button>
          ${su ? `<button class="sm sec" data-a="pts" data-id="${u.id}">تعديل النقط</button>` : ''}
          ${su && u.role === 'user' ? (u.status === 'active'
            ? `<button class="sm sec" data-a="suspended" data-id="${u.id}">إيقاف</button><button class="sm danger" data-a="banned" data-id="${u.id}">حظر</button>`
            : `<button class="sm" data-a="active" data-id="${u.id}">تفعيل</button>`) : ''}
        </div></div>`).join('')}</div>`;
    box.querySelectorAll('[data-a]').forEach(b => b.onclick = () => userAct(b.dataset.a, b.dataset.id, load));
  };
  let to; q.oninput = () => { clearTimeout(to); to = setTimeout(load, 300); };
  await load();
};
