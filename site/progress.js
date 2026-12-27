/* Story stitches and leisure discoveries are independent. Only completed
 * discoveries and counts sync. Drawings and input traces stay on the device. */
(() => {
  if (parent !== window && document.referrer && new URL(document.referrer).origin === location.origin && parent.SeaNeedle) {
    window.SeaNeedle = parent.SeaNeedle;
    return;
  }
  const hosted = !!document.querySelector('meta[name="sea-sync"]');
  let account = null;
  const key = 'seatosix.stitches.v1';
  const extraKey = 'seatosix.exploration.v1';
  const extras = Object.create(null);
  let snapshot = '{}', confirmedExtras = '{}';
  const pending = () => state !== confirmed || snapshot !== confirmedExtras;
  const encode = values => JSON.stringify(values, Object.keys(values).sort());
  function mergeExtras(values) {
    if (!values || typeof values !== 'object') return;
    for (const [name,n] of Object.entries(values)) {
      if (/^(?:[1-6]\.[a-z0-9_]{1,24}|sea(?:0|2|end|time)|(?:taps|pets)\.[a-f0-9]{16})$/.test(name)
          && Number.isInteger(n) && n > 0 && n <= 30) {
        extras[name] = Math.max(extras[name] || 0, n);
      }
    }
  }
  function collect(values) {
    let saved;
    try { saved = localStorage.getItem(extraKey); mergeExtras(JSON.parse(saved)); }
    catch { local = false; }
    mergeExtras(values);
    snapshot = encode(extras);
    if (snapshot !== '{}' && snapshot !== saved) {
      try { localStorage.setItem(extraKey, snapshot); }
      catch { local = false; }
    }
  }
  const valid = bits => Number.isSafeInteger(bits) && bits >= 0 && bits < 2 ** 30;
  let state = 0, confirmed = 0, active = false, timer, local = true, online = false;
  const stored = () => {
    try { const v = Number(localStorage.getItem(key)); return valid(v) ? v : 0; }
    catch { local = false; return 0; }
  };
  function merge(bits) {
    if (!valid(bits)) return;
    const old = stored();
    const prior = state;
    state |= old | bits;
    if (prior !== state) window.dispatchEvent(new CustomEvent('sea:stitches', {detail:state}));
    if (state !== old) {
      try { localStorage.setItem(key, String(state)); local = true; }
      catch { local = false; }
    }
  }
  function schedule(ms = 320) {
    if (!hosted || account === false) return;
    clearTimeout(timer);
    timer = setTimeout(sync, ms);
  }
  async function sync() {
    if (!hosted || account === false || active || !navigator.onLine) return;
    active = true;
    const abort = new AbortController();
    const timeout = setTimeout(() => abort.abort(), 12000);
    try {
      if (account === null) {
        const session = await fetch('/api/session', {cache:'no-store', signal:abort.signal});
        if (!session.ok) throw Error();
        account = (await session.json()).sync === true;
        if (!account) { online = false; return; }
      }
      const response = await fetch('/api/stitches', {
        method: 'POST', credentials: 'same-origin', cache: 'no-store', keepalive: true,
        headers: {'Content-Type':'application/json'}, body: JSON.stringify({bits:state,extras}),
        signal: abort.signal
      });
      if (response.status === 401) account = false;
      if (!response.ok) throw Error();
      const data = await response.json();
      if (!valid(data.bits)) throw Error();
      confirmed = data.bits;
      confirmedExtras = encode(data.extras || {});
      collect(data.extras);
      online = true;
      merge(confirmed);
    } catch { online = false; }
    finally {
      clearTimeout(timeout);
      active = false;
      if (!document.hidden) schedule(!online ? 18000 : (pending() ? 300 : 45000));
    }
  }
  window.SeaNeedle = {
    read: () => state,
    readExtras: () => snapshot,
    addExtras(data) { collect(JSON.parse(data)); schedule(); },
    add(bits) { merge(bits); schedule(); },
    mode: () => hosted && online && navigator.onLine && !pending() ? '已同步' :
      local ? '本机收藏' : '仅本次游玩'
  };
  window.addEventListener('storage', e => {
    if (e.key === key) { merge(stored()); schedule(); }
    if (e.key === extraKey) { collect(); schedule(); }
  });
  window.addEventListener('online', () => schedule(0));
  document.addEventListener('visibilitychange', () => {
    if (document.hidden && pending()) sync();
    else if (!document.hidden) { account = null; schedule(0); }
  });
  merge(stored());
  collect();
  if (hosted) sync();
})();
