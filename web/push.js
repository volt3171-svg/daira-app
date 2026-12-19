/* دايرة: ربط إشعارات المتصفح. التسجيل نفسه في push-sw.js. */
(function () {
  var VAPID = 'BMEal5udldEtOo1eLs_TiRoZ36cnFnZO4rJvwG2n8kiMwYQSWyjMc5SeV3QWSgX23xCyL3j3okPBeh3nHKdt3To';

  function supported() {
    return typeof navigator !== 'undefined' && 'serviceWorker' in navigator && 'PushManager' in window && 'Notification' in window;
  }
  function isIOS() {
    return /iPad|iPhone|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  }
  function standalone() {
    try {
      return (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) || window.navigator.standalone === true;
    } catch (e) {
      return false;
    }
  }
  function b64(base64) {
    var pad = '='.repeat((4 - (base64.length % 4)) % 4);
    var s = (base64 + pad).replace(/-/g, '+').replace(/_/g, '/');
    var raw = atob(s);
    var arr = new Uint8Array(raw.length);
    for (var i = 0; i < raw.length; i++) arr[i] = raw.charCodeAt(i);
    return arr;
  }
  async function reg() {
    if (!window.__dairaSw) {
      window.__dairaSw = await navigator.serviceWorker.register('push-sw.js', { scope: './' });
    }
    await navigator.serviceWorker.ready;
    return window.__dairaSw;
  }
  async function state() {
    if (isIOS() && !standalone()) return 'need_install';
    if (!supported()) return 'unsupported';
    if (Notification.permission === 'denied') return 'denied';
    try {
      var r = await navigator.serviceWorker.getRegistration();
      if (r) {
        var s = await r.pushManager.getSubscription();
        if (s) return 'subscribed';
      }
    } catch (e) {}
    return Notification.permission === 'granted' ? 'granted' : 'default';
  }
  async function enable(sbUrl, anonKey, token, uid) {
    if (isIOS() && !standalone()) return 'need_install';
    if (!supported()) return 'unsupported';
    var perm = await Notification.requestPermission();
    if (perm !== 'granted') return perm === 'denied' ? 'denied' : 'default';
    var r = await reg();
    var sub = await r.pushManager.getSubscription();
    if (!sub) {
      sub = await r.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: b64(VAPID) });
    }
    var j = sub.toJSON();
    var res = await fetch(sbUrl + '/rest/v1/web_push_subs', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        apikey: anonKey,
        Authorization: 'Bearer ' + token,
        Prefer: 'resolution=merge-duplicates,return=minimal',
      },
      body: JSON.stringify({
        user_id: uid,
        endpoint: j.endpoint,
        p256dh: j.keys.p256dh,
        auth: j.keys.auth,
        ua: navigator.userAgent.slice(0, 180),
      }),
    });
    if (!res.ok) return 'error_' + res.status;
    return 'subscribed';
  }
  async function disable(sbUrl, anonKey, token) {
    try {
      var r = await navigator.serviceWorker.getRegistration();
      var sub = r && (await r.pushManager.getSubscription());
      if (sub) {
        var ep = sub.endpoint;
        await fetch(sbUrl + '/rest/v1/web_push_subs?endpoint=eq.' + encodeURIComponent(ep), {
          method: 'DELETE',
          headers: { apikey: anonKey, Authorization: 'Bearer ' + token },
        });
        await sub.unsubscribe();
      }
    } catch (e) {}
    return 'default';
  }
  window.DairaPush = { supported: supported, state: state, enable: enable, disable: disable, isIOS: isIOS, standalone: standalone };
})();
