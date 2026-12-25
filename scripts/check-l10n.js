#!/usr/bin/env node
// Checks the translations: every language of the app (app/lib/l10n/app_*.arb) and of the web page
// (the L object in core/web/app.js) has every key of English, the same {placeholders}, the plural
// forms its language needs (CLDR), no empty text and no em dash. Exits 1 on any problem.
// Usage: node scripts/check-l10n.js
'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const ROOT = path.join(__dirname, '..');
const ARB_DIR = path.join(ROOT, 'app/lib/l10n');
const APP_JS = path.join(ROOT, 'core/web/app.js');

// The plural forms each language needs (CLDR cardinal, integers and fractions).
const FORMS = {
  en: ['one', 'other'], uk: ['one', 'few', 'many', 'other'], ru: ['one', 'few', 'many', 'other'],
  pl: ['one', 'few', 'many', 'other'], es: ['one', 'other'], pt: ['one', 'other'], de: ['one', 'other'],
  fr: ['one', 'other'], tr: ['one', 'other'], id: ['other'],
};
const formsOf = (lang) => FORMS[lang.split(/[-_]/)[0]];

let problems = 0;
const bad = (where, msg) => { problems++; console.log(`${where}: ${msg}`); };
const sameSet = (a, b) => a.size === b.size && [...a].every((x) => b.has(x));
const show = (s) => [...s].sort().join(', ') || '-';

function checkText(where, s) {
  if (typeof s !== 'string' || !s.trim()) bad(where, 'empty');
  else if (s.includes('\u2014')) bad(where, 'em dash');
}

// ---- App: ARB (ICU messages) ----
// The {names} of a message: simple placeholders and the variables of plural/select.
function icuNames(s) {
  const names = new Set();
  for (const m of s.matchAll(/\{\s*(\w+)\s*(?:\}|,\s*(?:plural|select)\s*,)/g)) names.add(m[1]);
  return names;
}
// The forms of each plural in a message (top level of the plural only).
function icuPlurals(s) {
  const out = [];
  for (const m of s.matchAll(/\{\s*(\w+)\s*,\s*plural\s*,/g)) {
    let i = m.index + m[0].length, depth = 1; const forms = new Set();
    while (i < s.length && depth > 0) {
      const ch = s[i];
      if (ch === '{') {
        if (depth === 1) { const f = /([\w=]+)\s*$/.exec(s.slice(0, i)); if (f) forms.add(f[1]); }
        depth++;
      } else if (ch === '}') depth--;
      i++;
    }
    if (depth !== 0) out.push({ v: m[1], unbalanced: true });
    out.push({ v: m[1], forms });
  }
  return out;
}

const arbs = fs.readdirSync(ARB_DIR).filter((f) => /^app_.+\.arb$/.test(f));
const read = (f) => JSON.parse(fs.readFileSync(path.join(ARB_DIR, f), 'utf8'));
const en = read('app_en.arb');
const enKeys = Object.keys(en).filter((k) => !k.startsWith('@'));
let appLangs = 0;
for (const f of arbs) {
  const lang = f.slice(4, -4);
  const arb = read(f);
  appLangs++;
  if (arb['@@locale'] !== lang) bad(f, `@@locale is ${arb['@@locale']}`);
  const keys = Object.keys(arb).filter((k) => !k.startsWith('@'));
  for (const k of enKeys) if (!(k in arb)) bad(f, `missing ${k}`);
  for (const k of keys) if (!(k in en)) bad(f, `extra ${k}`);
  for (const k of keys) {
    if (!(k in en)) continue;
    const s = arb[k], where = `${f} ${k}`;
    checkText(where, s);
    if (typeof s !== 'string') continue;
    const a = icuNames(en[k]), b = icuNames(s);
    if (!sameSet(a, b)) bad(where, `placeholders {${show(b)}}, English has {${show(a)}}`);
    const need = formsOf(lang);
    for (const p of icuPlurals(s)) {
      if (p.unbalanced) { bad(where, 'unbalanced braces'); continue; }
      if (!need) continue;
      for (const form of need) if (!p.forms.has(form)) bad(where, `plural {${p.v}} lacks "${form}"`);
    }
    if (icuPlurals(en[k]).length !== icuPlurals(s).length) bad(where, 'plural count differs from English');
  }
}

// ---- Web: the L object of app.js ----
const js = fs.readFileSync(APP_JS, 'utf8');
const m = /\n  const L = (\{[\s\S]*?\n  \});\n/.exec(js);
if (!m) { console.log('app.js: L not found'); process.exit(1); }
const L = vm.runInNewContext('(' + m[1] + ')');
// Two functions of one name on one level: the later one takes the place of the other in silence.
for (const [name, n] of [...js.matchAll(/^  (?:async )?function (\w+)/gm)].reduce((m, x) => m.set(x[1], (m.get(x[1]) || 0) + 1), new Map())) {
  if (n > 1) bad('app.js', `${n} functions are named ${name}`);
}
const braces = (s) => new Set([...s.matchAll(/\{(\w+)\}/g)].map((x) => x[1]));
let webLangs = 0;
for (const [lang, dict] of Object.entries(L)) {
  webLangs++;
  for (const k of Object.keys(L.en)) if (!(k in dict)) bad(`web ${lang}`, `missing ${k}`);
  for (const [k, v] of Object.entries(dict)) {
    const where = `web ${lang} ${k}`;
    if (!(k in L.en)) { bad(where, 'extra'); continue; }
    const ev = L.en[k];
    if (typeof ev === 'string') {
      if (typeof v !== 'string') { bad(where, 'not a text'); continue; }
      checkText(where, v);
      if (!sameSet(braces(ev), braces(v))) bad(where, `placeholders {${show(braces(v))}}, English has {${show(braces(ev))}}`);
    } else {
      if (typeof v !== 'object' || !v) { bad(where, 'not plural forms'); continue; }
      for (const form of formsOf(lang) || ['other']) if (!(form in v)) bad(where, `lacks "${form}"`);
      const want = braces(ev.other);
      for (const [form, s] of Object.entries(v)) {
        checkText(`${where}.${form}`, s);
        if (!sameSet(want, braces(s))) bad(`${where}.${form}`, `placeholders {${show(braces(s))}}, English has {${show(want)}}`);
      }
    }
  }
}

console.log(`app: ${appLangs} files x ${enKeys.length} keys; web: ${webLangs} languages x ${Object.keys(L.en).length} keys; problems: ${problems}`);
process.exit(problems ? 1 : 0);
