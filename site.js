// The page around the demo: puts the phone and the browser side by side, and draws the wire between
// them from what really happens on the made-up phone (sapsanEvent, called by demo_web.dart).
(() => {
  const $ = (id) => document.getElementById(id);
  const root = document.documentElement;
  const TEXT = {
    en: {
      views: 'What to show', stage: 'Demo', phoneTitle: 'HttpSapsan on the phone', deskTitle: 'HttpSapsan in a browser on a computer',
      tryStart: ['Start the capture', 'Press <Start> on the phone. Requests run down the wire and show up in the browser at once.'],
      tryOpen: ['Open a request', 'Tap one on the phone or click it in the browser: headers, formatted JSON, timings.'],
      tryHold: ['Stop one on its way', 'In the browser open <Held> and turn the switch on. The next shop request waits, and you decide.'],
      tryMock: ['Answer for the server', 'Press and hold a request, choose <Create mock>, change the JSON and save. The app gets your version.'],
      tryKeep: ['Keep a whole host', 'In <Hosts> press and hold a host, then choose <Save to collection>. Every endpoint is there.'],
    },
    uk: {
      h1: 'Увесь трафік Android як на долоні',
      lead: 'Це сам застосунок, запущений у вашому браузері. Застосунки, хости й запити вигадані, тож сміливо натискайте будь-що.',
      get: 'Завантажити для Android', views: 'Що показувати', vBoth: 'Разом', vPhone: 'Телефон', vDesk: 'Десктоп', stage: 'Демо',
      phoneTitle: 'HttpSapsan на телефоні', deskTitle: 'HttpSapsan у браузері на комп\'ютері', wait: 'Завантажуємо застосунок, близько 5 МБ',
      cue: 'Натисніть «Старт» на телефоні', tries: 'П\'ять речей, які варто спробувати',
      community: 'Безкоштовна, з відкритим кодом за ліцензією GPL-3.0. Android 10 або новіший, root не обов\'язковий. Без облікового запису, реклами та нашого сервера.',
      getApk: 'Завантажити APK', premium: 'Також обходить SSL pinning. Потрібен root. Ще бета-версія: поки відкриває не всі застосунки, але ми її постійно покращуємо.', how: 'Як отримати',
      foot: 'Усе на цій сторінці вигадане й лишається у вашому браузері. Нічого не перехоплюється і нікуди не надсилається.',
      tryStart: ['Запустіть перехоплення', 'Натисніть <Старт> на телефоні. Запити побіжать дротом і одразу з\'являться в браузері.'],
      tryOpen: ['Відкрийте запит', 'Торкніться його на телефоні або клацніть у браузері: заголовки, форматований JSON, час.'],
      tryHold: ['Зупиніть запит у дорозі', 'У браузері відкрийте <Утримано> й увімкніть перемикач. Наступний запит магазину чекатиме на ваше рішення.'],
      tryMock: ['Дайте відповідь замість сервера', 'Утримуйте запит, виберіть <Створити мок>, змініть JSON і збережіть. Застосунок отримає вашу версію.'],
      tryKeep: ['Збережіть увесь хост', 'У розділі <Хости> утримуйте хост і виберіть <Зберегти в колекцію>. Там будуть усі його ендпоінти.'],
    },
  };
  const store = {
    get(k) { try { return localStorage.getItem(k); } catch { return null; } },
    set(k, v) { try { localStorage.setItem(k, v); } catch { /* storage is off */ } },
  };

  // ---------- Language: the page's, the phone's and the browser's together ----------
  for (const e of document.querySelectorAll('[data-t]')) TEXT.en[e.dataset.t] = e.textContent;
  let lang = store.get('demo.lang') || (navigator.languages.some((l) => /^uk/i.test(l)) ? 'uk' : 'en');
  const TRIES = ['tryStart', 'tryOpen', 'tryHold', 'tryMock', 'tryKeep'];
  const done = new Set();
  const t = (k) => TEXT[lang][k];
  function paintText() {
    root.lang = lang;
    for (const e of document.querySelectorAll('[data-t]')) e.textContent = t(e.dataset.t);
    for (const e of document.querySelectorAll('[data-t-label]')) e.setAttribute('aria-label', t(e.dataset.tLabel));
    for (const e of document.querySelectorAll('[data-t-title]')) e.title = t(e.dataset.tTitle);
    $('lang').textContent = lang === 'uk' ? 'English' : 'Українською';
    $('lang').lang = lang === 'uk' ? 'en' : 'uk';
    $('tries').replaceChildren(...TRIES.map((k) => {
      const li = document.createElement('li'), b = document.createElement('b'), p = document.createElement('p');
      li.id = k;
      li.classList.toggle('done', done.has(k));
      b.textContent = t(k)[0];
      // <…> is the name of a button in the app.
      p.append(...t(k)[1].split(/(<[^>]+>)/).map((s) => {
        if (s[0] !== '<') return s;
        const n = document.createElement('kbd');
        n.textContent = s.slice(1, -1);
        return n;
      }));
      li.append(b, p);
      return li;
    }));
  }
  function load() {
    store.set('hs.lang', lang);
    store.set('hs.theme', 'phone');
    $('wait').classList.remove('done');
    $('cue').classList.remove('gone');
    wire.clear();
    $('phone').src = `phone/index.html?lang=${lang}`;
    $('desk').src = 'web/index.html';
  }
  $('lang').addEventListener('click', () => {
    lang = lang === 'uk' ? 'en' : 'uk';
    store.set('demo.lang', lang);
    paintText();
    load();
  });

  // ---------- Layout ----------
  const stage = $('stage'), narrow = matchMedia('(max-width: 1080px)');
  const PHONE = [432, 936];
  let view = narrow.matches ? 'phone' : 'both';
  function layout() {
    if (narrow.matches && view === 'both') view = 'phone';
    stage.dataset.view = view;
    for (const b of document.querySelectorAll('.views button')) b.setAttribute('aria-pressed', String(b.dataset.view === view));
    const w = stage.clientWidth;
    let h = Math.min(Math.max(innerHeight - 90, 560), 860);
    if (view === 'phone') h = Math.min(h + 40, PHONE[1] * Math.min(1, w / PHONE[0]));
    const put = (box, el, width, height, k) => {
      box.style.width = `${width * k}px`;
      box.style.height = `${height * k}px`;
      el.style.width = `${width}px`;
      el.style.height = `${height}px`;
      el.style.transform = `scale(${k})`;
    };
    const k = h / PHONE[1];
    stage.style.setProperty('--h', `${h}px`);
    put($('phone-box'), document.querySelector('.phone'), ...PHONE, k);
    if (view === 'phone') return;
    // The browser takes the rest, at the largest scale that still gives the page 1080 px of width.
    const lane = view === 'both' ? Math.max(96, Math.min(150, w * .1)) : 0;
    const width = view === 'both' ? w - PHONE[0] * k - lane : w, scale = Math.min(1, width / (w < 760 ? 760 : 1080));
    put($('desk-box'), document.querySelector('.desk'), width / scale, h / scale, scale);
    wire.size();
  }
  for (const b of document.querySelectorAll('.views button')) b.addEventListener('click', () => { view = b.dataset.view; layout(); });

  // ---------- The wire ----------
  const wire = (() => {
    const canvas = $('wire'), ctx = canvas.getContext('2d'), still = matchMedia('(prefers-reduced-motion: reduce)');
    let W = 0, H = 0, colors = {}, packets = [], raf = 0, last = 0, on = false;
    function paint() {
      const css = getComputedStyle(root);
      for (const c of ['line', 'soft', 'fg', 'fg2', 'bg', 'get', 'post', 'put', 'delete', 'hold']) colors[c] = css.getPropertyValue('--' + c).trim();
    }
    function size() {
      const r = canvas.getBoundingClientRect(), d = devicePixelRatio || 1;
      W = r.width; H = r.height;
      canvas.width = W * d; canvas.height = H * d;
      ctx.setTransform(d, 0, 0, d, 0, 0);
      draw();
    }
    // Three strands leave the phone together and reach the browser side by side.
    function strand(n, x) {
      const y0 = H * .46 + (n - 1) * 5, y1 = H * .3 + (n - 1) * 26, s = x * x * (3 - 2 * x);
      return [x * W, y0 + (y1 - y0) * s + Math.sin(x * Math.PI) * (n - 1) * 10];
    }
    function trace(n, a, b) {
      ctx.beginPath();
      for (let i = 0; i <= 16; i++) { const [x, y] = strand(n, a + (b - a) * i / 16); i ? ctx.lineTo(x, y) : ctx.moveTo(x, y); }
      ctx.stroke();
    }
    const disc = (x, y, r) => { ctx.beginPath(); ctx.arc(x, y, r, 0, 7); ctx.fill(); };
    const arc = (x, y, r, a, b) => { ctx.beginPath(); ctx.arc(x, y, r, a, b); ctx.stroke(); };
    // A held request: how long it still waits, in a ring on the middle strand.
    function ring(p) {
      const [x, y] = strand(p.n, .5), left = Math.max(0, p.until - Date.now());
      ctx.fillStyle = colors.bg; disc(x, y, 23);
      ctx.lineWidth = 3;
      ctx.strokeStyle = colors.soft; arc(x, y, 21, 0, 7);
      ctx.strokeStyle = colors.hold; arc(x, y, 21, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.min(1, left / p.total));
      ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
      ctx.fillStyle = colors.fg; ctx.font = '500 15px "JetBrains Mono", monospace'; ctx.fillText(String(Math.ceil(left / 1000)), x, y + 1);
      ctx.fillStyle = colors[p.kind]; ctx.font = '500 12px "JetBrains Mono", monospace'; ctx.fillText(p.method, x, y + 38);
    }
    function draw() {
      ctx.clearRect(0, 0, W, H);
      ctx.lineCap = 'round';
      ctx.strokeStyle = on ? colors.line : colors.soft;
      ctx.lineWidth = 1.5;
      for (let n = 0; n < 3; n++) trace(n, 0, 1);
      for (const p of packets) {
        ctx.globalAlpha = p.alpha;
        ctx.strokeStyle = ctx.fillStyle = colors[p.kind];
        if (p.fall) { const [x, y] = strand(p.n, p.x); disc(x, y + p.fall, 5); }
        else if (!p.held || p.x < .5) { ctx.lineWidth = 4; trace(p.n, Math.max(0, p.x - .2), Math.min(1, p.x)); }
      }
      ctx.globalAlpha = 1;
      for (const p of packets) if (p.held && p.x >= .5) ring(p); // over the ones passing by
    }
    function step(now) {
      raf = 0;
      const dt = Math.min(.05, (now - last) / 1000 || 0);
      last = now;
      for (const p of packets) {
        if (p.fall) { p.fall += p.v * dt; p.v += 900 * dt; p.alpha -= dt * 1.3; }
        else if (p.held) p.x = Math.min(.5, p.x + dt * 1.1);
        else { p.x += dt * 1.1; if (p.x > 1) p.alpha -= dt * 5; }
        p.alpha = Math.max(0, p.alpha);
      }
      packets = packets.filter((p) => p.alpha > 0 && p.x < 1.3);
      draw();
      if (packets.length) raf = requestAnimationFrame(step);
    }
    const run = () => { if (!raf) { last = performance.now(); raf = requestAnimationFrame(step); } };
    return {
      size,
      look() { paint(); draw(); },
      live(v) { on = v; draw(); },
      clear() { packets = []; on = false; paint(); draw(); },
      flow(f) {
        const m = f.method.toLowerCase(), kind = ['get', 'post', 'put', 'delete'].includes(m) ? m : 'fg2';
        const old = packets.find((p) => p.held && p.id === f.id), hold = f.hold != null;
        if (old && hold) { old.until = f.until; old.total = Math.max(old.total, f.until - Date.now()); return; }
        if (old) {
          old.held = false;
          if (f.status == null) { old.fall = 1; old.v = 60; } // dropped: it falls off the wire
          return run();
        }
        if (!hold && (still.matches || document.hidden)) return;
        const waiting = packets.filter((p) => p.held).map((p) => p.n);
        const n = hold ? [1, 0, 2].find((i) => !waiting.includes(i)) ?? 1 : waiting.length ? 0 : f.id % 3;
        packets.push({ id: f.id, n, x: hold && still.matches ? .5 : 0, kind, method: f.method, alpha: 1, held: hold, until: f.until, total: hold ? f.until - Date.now() : 1 });
        run();
      },
    };
  })();

  // ---------- What the phone says ----------
  const tick = (k) => { if (!done.has(k)) { done.add(k); $(k).classList.add('done'); } };
  window.sapsanPhone = () => { try { return $('phone').contentWindow.sapsan || null; } catch { return null; } };
  window.sapsanEvent = (kind, json) => {
    const d = JSON.parse(json);
    if (kind === 'ready') setTimeout(() => $('wait').classList.add('done'), 700);
    else if (kind === 'capture') { wire.live(d.on); $('cue').classList.toggle('gone', d.on); if (d.on) tick('tryStart'); }
    else if (kind === 'flow') wire.flow(d);
    else if (kind === 'look') { root.dataset.look = ['light', 'dark', 'warm'].includes(d.look) ? d.look : 'warm'; wire.look(); ground(); }
    else if (kind === 'opened') tick('tryOpen');
    else if (kind === 'decided') tick('tryHold');
    else if (kind === 'mocked') tick('tryMock');
    else if (kind === 'collected') tick('tryKeep');
  };
  // Flutter leaves its page white; it would show as a hairline at the edge of the scaled screen.
  const ground = () => { const d = $('phone').contentDocument; if (d) d.documentElement.style.background = getComputedStyle(root).getPropertyValue('--bg'); };
  $('phone').addEventListener('load', ground);
  const clock = () => { $('clock').textContent = new Date().toTimeString().slice(0, 5); };
  clock();
  setInterval(clock, 10000);
  addEventListener('resize', layout);
  paintText();
  layout();
  load();
})();
