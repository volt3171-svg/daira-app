// صفحة المشاركة: بتقرا الكارت من السيرفر من غير حساب.
const CFG = {
  url: 'https://nwcbwtfwxbiyyqmkcwtk.supabase.co',
  key: 'sb_publishable_dvQYtv956hRCxH8eKg99xg_GGqp_zto'
};

const q = new URLSearchParams(location.search);
const kind = (q.get('t') || '').toLowerCase();
const id = q.get('id') || '';
const code = (q.get('c') || '').trim().toUpperCase();
let lang = 'ar';

const T = {
  ar: {
    members: (n) => `${n} عضو`,
    nextEvent: (t) => `فعالية جاية: ${t}`,
    taken: (a, b) => `${a} من ${b} مسجل`,
    area: 'المنطقة', city: 'المحافظة', address: 'العنوان', hours: 'المواعيد',
    rating: (a, n) => `${a} ★ (${n} تقييم)`,
    wifi: 'واي فاي', power: 'كهربا', quiet: 'هادي', moderate: 'متوسط الصوت', lively: 'فيه حركة',
    free: 'مجاني', cheap: 'رخيص', mid: 'متوسط', high: 'غالي',
    school: 'المدرسة', live: 'شوف التفاصيل كاملة جوه التطبيق',
    notFound: 'اللينك ده مش شغال أو المحتوى اتشال.',
    invited: 'انت متدعو على دايرة. نزّل التطبيق من الزرار اللي تحت، واكتب الكود وقت التسجيل.',
    invitedTitle: 'دعوة على دايرة',
    tournament: 'بطولة', study: 'مذاكرة', meetup: 'تجمع', match: 'ماتش', event: 'فعالية', group: 'جروب', spot: 'مكان', profile: 'حساب'
  },
  en: {
    members: (n) => `${n} members`,
    nextEvent: (t) => `Next event: ${t}`,
    taken: (a, b) => `${a} of ${b} joined`,
    area: 'Area', city: 'City', address: 'Address', hours: 'Hours',
    rating: (a, n) => `${a} ★ (${n} ratings)`,
    wifi: 'Wi-Fi', power: 'Power', quiet: 'Quiet', moderate: 'Moderate', lively: 'Lively',
    free: 'Free', cheap: 'Cheap', mid: 'Mid', high: 'Expensive',
    school: 'School', live: 'See the full thing inside the app',
    notFound: 'This link is not working, or the content was removed.',
    invited: "You're invited to Daira. Download the app below, then enter the code when you sign up.",
    invitedTitle: 'Invite to Daira',
    tournament: 'Tournament', study: 'Study', meetup: 'Meetup', match: 'Match', event: 'Event', group: 'Group', spot: 'Place', profile: 'Profile'
  }
};

const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const num = (n) => Number(n || 0).toLocaleString('en-US');

function clock(hms) {
  if (!hms) return '';
  const [h, m] = String(hms).split(':').map(Number);
  if (isNaN(h)) return '';
  const pm = h >= 12;
  let hh = h % 12; if (hh === 0) hh = 12;
  const suf = lang === 'ar' ? (pm ? 'م' : 'ص') : (pm ? 'PM' : 'AM');
  return m ? `${hh}:${String(m).padStart(2, '0')} ${suf}` : `${hh} ${suf}`;
}

function when(iso) {
  const d = new Date(iso);
  if (isNaN(d)) return '';
  const day = `${d.getDate()}/${d.getMonth() + 1}`;
  const pm = d.getHours() >= 12;
  let hh = d.getHours() % 12; if (hh === 0) hh = 12;
  const mm = String(d.getMinutes()).padStart(2, '0');
  const suf = lang === 'ar' ? (pm ? 'م' : 'ص') : (pm ? 'PM' : 'AM');
  return `${day} · ${hh}:${mm} ${suf}`;
}

function pill(text, dim) {
  return text ? `<span class="pill${dim ? ' dim' : ''}">${esc(text)}</span>` : '';
}

function render(d) {
  const t = T[lang];
  const card = document.getElementById('card');
  let head = '';
  let body = '';
  let meta = [];
  if (d.kind === 'group') {
    head = `<h1>${esc(d.name)}</h1>`;
    body = d.description ? `<p>${esc(d.description)}</p>` : '';
    meta.push(pill(t.members(num(d.members))));
    if (d.next_event) meta.push(pill(t.nextEvent(d.next_event.title), true));
  } else if (d.kind === 'event') {
    head = `<h1>${esc(d.name)}</h1>`;
    body = d.description ? `<p>${esc(d.description)}</p>` : '';
    meta.push(pill(t[d.type] || t.event));
    meta.push(pill(when(d.starts_at), true));
    if (d.area) meta.push(pill(d.area, true));
    if (d.max) meta.push(pill(t.taken(num(d.taken), num(d.max)), true));
  } else if (d.kind === 'spot') {
    const name = lang === 'en' && d.name_en ? d.name_en : d.name;
    const desc = lang === 'en' && d.description_en ? d.description_en : d.description;
    head = `<h1>${esc(name)}</h1>`;
    body = desc ? `<p>${esc(desc)}</p>` : '';
    if (d.area || d.city) meta.push(pill([d.area, d.city].filter(Boolean).join(' · '), true));
    const o = clock(d.opens_at), c = clock(d.closes_at);
    if (o && c) meta.push(pill(`${t.hours}: ${o} - ${c}`, true));
    if (Number(d.ratings) > 0) meta.push(pill(t.rating(Number(d.avg_stars).toFixed(1), num(d.ratings))));
    if (d.wifi) meta.push(pill(t.wifi));
    if (d.power) meta.push(pill(t.power));
    if (d.noise) meta.push(pill(t[d.noise] || '', true));
    if (d.price_range) meta.push(pill(t[d.price_range] || '', true));
  } else if (d.kind === 'profile') {
    head = `<h1>${esc(d.name)}</h1>`;
    body = d.username ? `<p dir="ltr">@${esc(d.username)}</p>` : '';
    if (d.city) meta.push(pill(d.city, true));
    if (d.school) meta.push(pill(`${t.school}: ${d.school}`, true));
  }
  // صور الحسابات في مخزن خاص، فبنعرض الحرف الأول بدل ما نكسر صورة.
  const initial = (d.kind === 'profile' && d.name) ? String(d.name).trim().charAt(0) : '';
  const avatar = initial ? `<div class="avatar">${esc(initial)}</div>` : '';
  card.innerHTML = `${avatar}${head}${body}<div class="meta">${meta.join('')}</div>
    <div class="meta" style="margin-top:14px"><span class="pill dim">${esc(t.live)}</span></div>`;
  if (d.kind === 'profile' && d.name) {
    document.title = `${d.name} · دايرة`;
    const m = document.querySelector('meta[property="og:title"]');
    if (m) m.setAttribute('content', `${d.name} على دايرة`);
  } else if (d.name) {
    document.title = `${d.name} · دايرة`;
    const m = document.querySelector('meta[property="og:title"]');
    if (m) m.setAttribute('content', d.name);
  }
}

async function boot() {
  const card = document.getElementById('card');
  if (!kind || !id) {
    // لينك دعوة فيه كود بس (اللي جوه الـ QR): دعوة شغالة، مش رسالة خطأ.
    if (code) {
      card.innerHTML = `<p>${esc(T[lang].invited)}</p>`;
      document.title = `${T[lang].invitedTitle} · دايرة`;
    } else {
      card.innerHTML = `<p class="err">${esc(T[lang].notFound)}</p>`;
    }
    return;
  }
  try {
    const r = await fetch(`${CFG.url}/rest/v1/rpc/share_card`, {
      method: 'POST',
      headers: { apikey: CFG.key, 'Content-Type': 'application/json' },
      body: JSON.stringify({ p_kind: kind, p_id: String(id) })
    });
    if (!r.ok) throw new Error('bad');
    render(await r.json());
  } catch (e) {
    card.innerHTML = `<p class="err">${esc(T[lang].notFound)}</p>`;
  }
}

function applyLang() {
  document.documentElement.lang = lang;
  document.documentElement.dir = lang === 'ar' ? 'rtl' : 'ltr';
  document.querySelectorAll('[data-ar]').forEach((el) => {
    el.textContent = el.getAttribute('data-' + lang) || el.textContent;
  });
  document.getElementById('lang').textContent = lang === 'ar' ? 'EN' : 'ع';
  const open = document.getElementById('open');
  open.href = code ? `dayra://join?code=${encodeURIComponent(code)}` : 'dayra://join';
  const box = document.getElementById('codeBox');
  if (code) { box.hidden = false; document.getElementById('codeVal').textContent = code; } else { box.hidden = true; }
}

document.getElementById('lang').addEventListener('click', () => {
  lang = lang === 'ar' ? 'en' : 'ar';
  applyLang();
  boot();
});

document.getElementById('copyCode').addEventListener('click', async () => {
  try { await navigator.clipboard.writeText(code); document.getElementById('copyCode').textContent = lang === 'ar' ? 'اتنسخ' : 'Copied'; } catch (e) {}
});

applyLang();
boot();
