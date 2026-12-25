#!/usr/bin/env node
// Kanjidō veri hattı.
// Kaynaklar: kanji-data (KANJIDIC + Jonathan Waller JLPT seviyeleri), KanjiVG (çizgi yolları),
// content/ klasöründeki elle yazılmış Türkçe anlamlar, kelimeler ve cümleler.
// Çıktı: src/data/generated/*.json
//
// Kullanım: node scripts/build-data.mjs [--strokes=5,4,3,2,1]   (çizgi verisi indirilecek seviyeler)

import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const CACHE = path.join(ROOT, 'scripts', '.cache');
const OUT = path.join(ROOT, 'assets', 'data');
const KANJI_DATA_URL = 'https://raw.githubusercontent.com/davidluzgouveia/kanji-data/master/kanji.json';
const KANJIVG_URL = (hex) => `https://raw.githubusercontent.com/KanjiVG/kanjivg/master/kanji/${hex}.svg`;

const arg = process.argv.find((a) => a.startsWith('--strokes='));
const STROKE_LEVELS = (arg ? arg.split('=')[1] : '5,4,3,2,1').split(',').map(Number);

fs.mkdirSync(CACHE, { recursive: true });
fs.mkdirSync(path.join(CACHE, 'kanjivg'), { recursive: true });
fs.mkdirSync(OUT, { recursive: true });

async function cachedFetch(url, file) {
  if (fs.existsSync(file)) return fs.readFileSync(file, 'utf8');
  const res = await fetch(url);
  if (!res.ok) throw new Error(`${res.status} ${url}`);
  const text = await res.text();
  fs.writeFileSync(file, text);
  return text;
}

const toKatakana = (s) => s.replace(/[ぁ-ゖ]/g, (c) => String.fromCharCode(c.charCodeAt(0) + 0x60));
const isKanji = (c) => /[一-鿿㐀-䶿]/.test(c);

// ---------- 1. Kanji listesi ----------
const raw = JSON.parse(await cachedFetch(KANJI_DATA_URL, path.join(CACHE, 'kanji.json')));
const trMeanings = JSON.parse(fs.readFileSync(path.join(ROOT, 'content', 'tr-meanings.json'), 'utf8'));
const primaryReadings = JSON.parse(fs.readFileSync(path.join(ROOT, 'content', 'primary-readings.json'), 'utf8'));

const kanji = {};
for (const [ch, v] of Object.entries(raw)) {
  if (!v.jlpt_new) continue;
  kanji[ch] = {
    c: ch,
    lv: v.jlpt_new,
    st: v.strokes,
    fr: v.freq ?? 9999,
    on: (v.readings_on ?? []).map(toKatakana),
    kun: (v.readings_kun ?? []).map((r) => r.replace(/\./g, '')),
    en: (v.meanings ?? []).slice(0, 4),
    tr: trMeanings[ch] ?? null,
    ...(primaryReadings[ch] ? { rd: primaryReadings[ch] } : {}),
  };
}
const levelOf = (ch) => kanji[ch]?.lv ?? 0; // 0 = JLPT dışı

// ---------- 2. Çizgi yolları (KanjiVG) ----------
const strokes = {};
const elements = {};
const targets = Object.values(kanji).filter((k) => STROKE_LEVELS.includes(k.lv));
let done = 0;
await Promise.all(
  Array.from({ length: 8 }, async (_, worker) => {
    for (let i = worker; i < targets.length; i += 8) {
      const k = targets[i];
      const hex = k.c.codePointAt(0).toString(16).padStart(5, '0');
      try {
        const svg = await cachedFetch(KANJIVG_URL(hex), path.join(CACHE, 'kanjivg', `${hex}.svg`));
        const paths = [...svg.matchAll(/<path[^>]*?id="kvg:[0-9a-f]+-s\d+"[^>]*?\sd="([^"]+)"/g)].map((m) => m[1]);
        const nums = [...svg.matchAll(/<text transform="matrix\(1 0 0 1 ([\d.]+) ([\d.]+)\)">(\d+)<\/text>/g)].map((m) => [
          Number(m[1]),
          Number(m[2]),
        ]);
        const els = [...new Set([...svg.matchAll(/kvg:element="([^"]+)"/g)].map((m) => m[1]).filter((e) => e !== k.c))];
        if (paths.length) strokes[k.c] = { p: paths, n: nums };
        elements[k.c] = els;
      } catch (e) {
        console.warn('KanjiVG yok:', k.c, e.message);
      }
      done++;
    }
  }),
);

// ---------- 3. Kelimeler ----------
const problems = [];
const maxLevelInText = (text) => {
  // seviye sayısı küçüldükçe zorlaşır (N5=5 en kolay). Metindeki en zor kanjinin seviyesi.
  let hardest = 5;
  for (const ch of text) {
    if (!isKanji(ch)) continue;
    const lv = levelOf(ch);
    if (lv === 0) return 0;
    hardest = Math.min(hardest, lv);
  }
  return hardest;
};

const words = fs
  .readFileSync(path.join(ROOT, 'content', 'words.tsv'), 'utf8')
  .split('\n')
  .filter((l) => l.trim() && !l.startsWith('#'))
  .map((l, i) => {
    const [w, r, tr] = l.split('\t');
    const lv = maxLevelInText(w);
    if (!lv) problems.push(`Kelime JLPT dışı kanji içeriyor: ${w}`);
    if (!r || !tr) problems.push(`Kelime satırı eksik: ${l}`);
    return { id: i, w, r, tr, lv, k: [...new Set([...w].filter(isKanji))] };
  });

// ---------- 4. Cümleler ----------
// Biçim: [漢字|かな] parçaları + düz metin.
const parseSentence = (src) => {
  const segs = [];
  const re = /\[([^|\]]+)\|([^\]]+)\]/g;
  let last = 0;
  let m;
  while ((m = re.exec(src))) {
    if (m.index > last) segs.push({ t: src.slice(last, m.index) });
    segs.push({ t: m[1], r: m[2] });
    last = m.index + m[0].length;
  }
  if (last < src.length) segs.push({ t: src.slice(last) });
  return segs;
};

const sentences = fs
  .readFileSync(path.join(ROOT, 'content', 'sentences.tsv'), 'utf8')
  .split('\n')
  .filter((l) => l.trim() && !l.startsWith('#'))
  .map((l, i) => {
    const [src, tr] = l.split('\t');
    const segs = parseSentence(src);
    const plain = segs.map((s) => s.t).join('');
    for (const s of segs) {
      if (!s.r && [...s.t].some(isKanji)) problems.push(`Okunuşu verilmemiş kanji: ${s.t} — ${src}`);
    }
    const lv = maxLevelInText(plain);
    if (!lv) problems.push(`Cümle JLPT dışı kanji içeriyor: ${plain}`);
    if (!tr) problems.push(`Çeviri eksik: ${src}`);
    return { id: i, s: segs, tr, lv, k: [...new Set([...plain].filter(isKanji))] };
  });

// ---------- 5. Kontroller ----------
for (const k of Object.values(kanji).filter((k) => k.lv >= 4)) {
  if (!k.tr) problems.push(`Türkçe anlam eksik: ${k.c}`);
  const n = sentences.filter((s) => s.k.includes(k.c)).length;
  if (n < 2) problems.push(`Az örnek cümle (${n}): ${k.c}`);
  if (!words.some((w) => w.k.includes(k.c))) problems.push(`Kelime yok: ${k.c}`);
  if (!strokes[k.c]) problems.push(`Çizgi verisi yok: ${k.c}`);
}
for (const [ch, s] of Object.entries(strokes)) {
  if (kanji[ch].st !== s.p.length) problems.push(`Çizgi sayısı uyuşmuyor: ${ch} (${kanji[ch].st} / ${s.p.length})`);
}

// ---------- 6. Yaz ----------
const order = Object.values(kanji).sort((a, b) => b.lv - a.lv || a.fr - b.fr);
fs.writeFileSync(path.join(OUT, 'kanji.json'), JSON.stringify(order));
fs.writeFileSync(path.join(OUT, 'strokes.json'), JSON.stringify(strokes));
fs.writeFileSync(path.join(OUT, 'elements.json'), JSON.stringify(elements));
fs.writeFileSync(path.join(OUT, 'words.json'), JSON.stringify(words));
fs.writeFileSync(path.join(OUT, 'sentences.json'), JSON.stringify(sentences));

const counts = [5, 4, 3, 2, 1].map((l) => `N${l}: ${order.filter((k) => k.lv === l).length}`).join(' · ');
console.log(`Kanji ${order.length} (${counts}) · çizgi verisi ${Object.keys(strokes).length} · kelime ${words.length} · cümle ${sentences.length}`);
if (problems.length) {
  console.log(`\n${problems.length} sorun:`);
  for (const p of problems) console.log(' - ' + p);
  if (process.argv.includes('--strict')) process.exit(1);
} else {
  console.log('Doğrulama temiz.');
}
