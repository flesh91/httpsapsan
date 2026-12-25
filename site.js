// The header, the search and the small things of the manuals, the same on every page.
(() => {
  const $ = (id) => document.getElementById(id), root = document.documentElement;
  const keep = (k, v) => { try { localStorage.setItem(k, v); } catch { /* storage is off */ } };

  for (const a of document.querySelectorAll('[data-lang]')) a.addEventListener('click', () => { keep('site.lang', a.dataset.lang); if (location.hash && root.dataset.kind === 'home') a.hash = location.hash; });

  const LOOKS = ['warm', 'dark', 'light'];
  $('look').addEventListener('click', () => {
    root.dataset.look = LOOKS[(LOOKS.indexOf(root.dataset.look) + 1) % LOOKS.length];
    keep('site.look', root.dataset.look);
    dispatchEvent(new Event('sitelook'));
  });

  // ---------- The menu of a phone ----------
  const drawer = $('drawer'), burger = $('burger');
  const open = (on) => { drawer.hidden = !on; burger.setAttribute('aria-expanded', String(on)); root.classList.toggle('still', on); };
  burger.addEventListener('click', () => open(drawer.hidden));
  drawer.addEventListener('click', (e) => { if (e.target.closest('a')) open(false); });
  matchMedia('(min-width: 1001px)').addEventListener('change', (e) => { if (e.matches) open(false); });

  // ---------- Search ----------
  const box = $('search'), q = $('q'), hits = $('hits'), mac = /Mac|iPhone|iPad/.test(navigator.platform);
  $('find-key').textContent = mac ? '⌘ K' : 'Ctrl K';
  let at = 0;
  function ask() {
    open(false);
    if (!box.open) box.showModal();
    q.select();
    if (window.SAPSAN_SEARCH || document.querySelector('script[data-search]')) return show();
    const s = document.createElement('script');
    s.src = `${root.dataset.root}search-${root.lang}.js`;
    s.dataset.search = '';
    s.onload = show;
    document.head.append(s);
    show();
  }
  const fold = (s) => s.toLowerCase().replace(/[’ʼ]/g, "'");
  function find(text) {
    const words = fold(text).split(/\s+/).filter(Boolean), out = [];
    if (!words.length) return null;
    for (const [title, url, head, body] of window.SAPSAN_SEARCH || []) {
      const T = fold(title), H = fold(head), B = fold(body);
      let score = 0;
      for (const w of words) {
        const s = (T.startsWith(w) ? 12 : T.includes(w) ? 8 : 0) * (head ? .5 : 1) + (H.includes(w) ? 9 : 0) + (B.includes(w) ? 2 + Math.min(3, B.split(w).length - 1) : 0);
        if (!s) { score = 0; break; }
        score += s;
      }
      if (score) out.push({ title, url, head, body, score, words });
    }
    return out.sort((a, b) => b.score - a.score).slice(0, 12);
  }
  function mark(el, text, words) {
    const low = fold(text);
    let i = 0;
    while (i < text.length) {
      let next = -1, len = 0;
      for (const w of words) { const n = low.indexOf(w, i); if (n >= 0 && (next < 0 || n < next)) { next = n; len = w.length; } }
      if (next < 0) break;
      const m = document.createElement('mark');
      m.textContent = text.slice(next, next + len);
      el.append(text.slice(i, next), m);
      i = next + len;
    }
    el.append(text.slice(i));
  }
  function show() {
    const list = find(q.value);
    at = 0;
    if (!list || !list.length) {
      const p = document.createElement('p');
      p.textContent = list ? hits.dataset.none : hits.dataset.hint;
      return hits.replaceChildren(p);
    }
    hits.replaceChildren(...list.map((r, n) => {
      const a = document.createElement('a'), b = document.createElement('b'), s = document.createElement('span');
      a.href = root.dataset.root + r.url;
      a.classList.toggle('at', n === 0);
      mark(b, r.head ? `${r.title}: ${r.head}` : r.title, r.words);
      const near = Math.max(0, Math.min(...r.words.map((w) => { const i = fold(r.body).indexOf(w); return i < 0 ? 1e9 : i; })));
      const from = near > 1e8 ? 0 : Math.max(0, near - 40);
      mark(s, (from ? '…' : '') + r.body.slice(from, from + 130) + (r.body.length > from + 130 ? '…' : ''), r.words);
      a.append(b, s);
      a.addEventListener('click', () => box.close());
      return a;
    }));
  }
  $('find').addEventListener('click', ask);
  q.addEventListener('input', show);
  q.addEventListener('keydown', (e) => {
    const all = [...hits.querySelectorAll('a')];
    if (e.key === 'Enter') { e.preventDefault(); all[at]?.click(); }
    if (!all.length || (e.key !== 'ArrowDown' && e.key !== 'ArrowUp')) return;
    e.preventDefault();
    all[at].classList.remove('at');
    at = (at + (e.key === 'ArrowDown' ? 1 : all.length - 1)) % all.length;
    all[at].classList.add('at');
    all[at].scrollIntoView({ block: 'nearest' });
  });
  box.addEventListener('click', (e) => { if (e.target === box) box.close(); });
  addEventListener('keydown', (e) => {
    if (e.code === 'KeyK' && (e.metaKey || e.ctrlKey) && !e.shiftKey && !e.altKey) { e.preventDefault(); ask(); }
    if (e.key === 'Escape' && !drawer.hidden) { open(false); burger.focus(); }
  });

  // ---------- The manuals ----------
  for (const b of document.querySelectorAll('.copy')) {
    const word = b.textContent;
    b.addEventListener('click', async () => {
      try { await navigator.clipboard.writeText(b.previousElementSibling.textContent); } catch { return; }
      b.textContent = '✓';
      setTimeout(() => { b.textContent = word; }, 1200);
    });
  }
  const toc = [...document.querySelectorAll('.toc a')];
  if (toc.length) {
    const heads = toc.map((a) => document.getElementById(decodeURIComponent(a.hash.slice(1))));
    let wait = 0;
    const paint = () => {
      wait = 0;
      let n = heads.findLastIndex((h) => h.getBoundingClientRect().top < 130);
      if (innerHeight + scrollY > document.body.scrollHeight - 4) n = heads.length - 1;
      toc.forEach((a, i) => a.classList.toggle('on', i === Math.max(0, n)));
    };
    addEventListener('scroll', () => { wait ||= requestAnimationFrame(paint); }, { passive: true });
    paint();
  }
})();
