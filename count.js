/* OpenThinRDP website counter (see privacy.html, "This website").
   No cookies and no person: a random id for the visit, kept only in this tab (sessionStorage) and forgotten when the
   tab is closed or after 30 minutes without a page, so one visit of many pages can be told from many single visits.
   No IP address (the PostHog EU project discards it). When the page is left: how many seconds it was in view and how
   far it was read (in %). */
(function () {
  if (location.hostname !== 'openthinrdp.com') return;
  var KEY = 'phc_BEG5o8qxzJmJpuRfKbA9EZ6TvTy35NeDUFGWfbQx2cFx';
  var EP = 'https://eu.i.posthog.com/i/v0/e/';

  function rid() {
    try { return crypto.randomUUID(); } catch (e) { return Date.now().toString(36) + Math.random().toString(36).slice(2); }
  }
  var ref = (document.referrer || '').split(/[?#]/)[0], refHost = '';
  try { refHost = ref ? new URL(ref).hostname : ''; } catch (e) {}
  if (refHost && refHost === location.hostname) refHost = 'internal';
  var from = '';
  try { from = (new URLSearchParams(location.search).get('from') || '').slice(0, 40); } catch (e) {}

  // the visit: a UUIDv7 (PostHog reads the start of the visit from it) and the pages seen in it, in this tab only
  function uuid7() {
    var b = new Uint8Array(16), t = Date.now(), i;
    try { crypto.getRandomValues(b); } catch (e) { for (i = 0; i < 16; i++) b[i] = Math.random() * 256; }
    for (i = 5; i >= 0; i--) { b[i] = t % 256; t = Math.floor(t / 256); }
    b[6] = 0x70 | (b[6] & 15); b[8] = 0x80 | (b[8] & 63);
    var h = Array.prototype.map.call(b, function (x) { return (x + 256).toString(16).slice(1); }).join('');
    return h.slice(0, 8) + '-' + h.slice(8, 12) + '-' + h.slice(12, 16) + '-' + h.slice(16, 20) + '-' + h.slice(20);
  }
  var visit = { id: uuid7(), pages: 0, last: 0 };
  try {
    var kept = JSON.parse(sessionStorage.getItem('otr-visit') || 'null');
    if (kept && kept.id && Date.now() - kept.last < 30 * 60000) visit = kept;
  } catch (e) {}
  function touch() {
    visit.last = Date.now();
    try { sessionStorage.setItem('otr-visit', JSON.stringify(visit)); } catch (e) {}
  }
  visit.pages += 1;
  touch();

  function send(event, extra) {
    var p = {
      $lib: 'openthinrdp-site', $process_person_profile: false,
      $current_url: location.origin + location.pathname, $host: location.hostname, $pathname: location.pathname,
      $referrer: ref || '$direct', $referring_domain: refHost || '$direct',
      $screen_width: screen.width, $browser_language: navigator.language || '',
      $session_id: visit.id, page_in_visit: visit.pages
    };
    if (from) p.from = from;
    for (var k in extra) p[k] = extra[k];
    var body = JSON.stringify({ api_key: KEY, event: event, distinct_id: visit.id, properties: p, timestamp: new Date().toISOString() });
    try { fetch(EP, { method: 'POST', body: body, keepalive: true, headers: { 'Content-Type': 'text/plain' } }); } catch (e) {}
  }

  var view = rid();
  send('$pageview', { view: view });

  // time in view (a tab in the background does not count) and the deepest point read
  var shown = document.visibilityState === 'visible' ? Date.now() : 0, seen = 0, deep = 0, left = false;
  function depth() {
    var h = document.documentElement.scrollHeight - window.innerHeight;
    var d = h > 0 ? Math.round(100 * window.scrollY / h) : 100;
    if (d > deep) deep = Math.min(100, d);
  }
  window.addEventListener('scroll', depth, { passive: true });
  function leave() {
    if (shown) { seen += Date.now() - shown; shown = 0; }
    if (left) return;
    left = true;
    depth();
    touch();
    send('site_leave', { view: view, seconds: Math.round(seen / 1000), scroll: deep });
  }
  document.addEventListener('visibilitychange', function () {
    if (document.visibilityState === 'hidden') leave();
    else if (!shown) shown = Date.now();
  });
  window.addEventListener('pagehide', leave);

  document.addEventListener('click', function (e) {
    var a = e.target && e.target.closest ? e.target.closest('a[href]') : null;
    if (!a) return;
    var h = a.href, what = '';
    if (/github\.com\/OpenThinRdp\/openthinrdp-manager\/releases\/(tag|download)\/assistant-/i.test(h)) what = 'assistant';
    else if (/github\.com\/OpenThinRdp\/openthinrdp-manager\/releases/i.test(h)) what = 'manager';
    else if (/github\.com\/OpenThinRdp\/openthinrdp\/releases|\.iso([?#]|$)/i.test(h)) what = 'iso';
    else if (/^https:\/\/github\.com\/OpenThinRdp\//i.test(h)) what = 'github';
    if (what) send('site_click', { what: what, label: (a.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 60) });
  }, true);
})();
