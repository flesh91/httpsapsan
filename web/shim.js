// The desktop page of the demo has no phone to talk to over the network: its requests go to the
// made-up core inside the phone beside it, in this same browser.
(() => {
  const core = () => new Promise((done) => {
    const look = () => {
      let f = null;
      try { f = parent.sapsanPhone(); } catch { /* not loaded yet */ }
      if (f) done(f); else setTimeout(look, 150);
    };
    look();
  });
  const nap = (ms) => new Promise((r) => setTimeout(r, ms));
  const bytes = (b64) => Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
  const json = (v, status = 200) => new Response(JSON.stringify(v), { status, headers: { 'content-type': 'application/json' } });
  const real = window.fetch.bind(window);
  window.fetch = async (input, opts = {}) => {
    const url = String(input), method = opts.method || 'GET';
    if (!url.startsWith('/api/')) return real(input, opts);
    const path = url.split('?')[0];
    if (path === '/api/login') return json({ token: 'demo' });
    if (path === '/api/logout') return new Response(null, { status: 204 });
    const gone = () => { if (opts.signal && opts.signal.aborted) throw new DOMException('Aborted', 'AbortError'); };
    const call = await core();
    gone();
    const ask = async () => JSON.parse(await call(method, url, typeof opts.body === 'string' ? opts.body : ''));
    let a = await ask();
    gone();
    if (path === '/api/intercept/wait') {
      const since = new URLSearchParams(url.split('?')[1]).get('since');
      for (let i = 0; i < 100 && since !== null && a.body.generation === +since; i++) { await nap(200); gone(); a = await ask(); }
    }
    if (a.body === null || a.body === undefined) return new Response(null, { status: a.status });
    if (a.status === 200 && path.includes('/body/')) {
      return new Response(bytes(a.body.bytes), { headers: { 'content-type': 'application/octet-stream', 'x-body-content-type': a.body.type, 'x-body-decoded': '0', 'x-body-truncated': '0' } });
    }
    if (a.status === 200 && /^\/api\/steps\/\d+\/(before|after)$/.test(path)) return new Response(bytes(a.body.bytes), { headers: { 'content-type': 'application/octet-stream' } });
    if (a.status === 200 && path.endsWith('/curl')) return new Response(a.body.text);
    return json(a.body, a.status);
  };
  addEventListener('DOMContentLoaded', () => setTimeout(() => {
    document.getElementById('foot-host').textContent = '192.168.1.24:8899';
    document.getElementById('logout-btn')?.remove(); // there is nobody to sign out from
  }));
})();
