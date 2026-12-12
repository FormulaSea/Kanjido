import kanjiJson from './generated/kanji.json';
import strokesJson from './generated/strokes.json';
import elementsJson from './generated/elements.json';
import wordsJson from './generated/words.json';
import sentencesJson from './generated/sentences.json';

export type Level = 5 | 4 | 3 | 2 | 1;
export type Kanji = {
  c: string;
  lv: Level;
  st: number;
  fr: number;
  on: string[];
  kun: string[];
  en: string[];
  tr: string | null;
};
export type Word = { id: number; w: string; r: string; tr: string; lv: number; k: string[] };
export type Segment = { t: string; r?: string };
export type Sentence = { id: number; s: Segment[]; tr: string; lv: number; k: string[] };
export type Strokes = { p: string[]; n: [number, number][] };

export const KANJI = kanjiJson as Kanji[];
const STROKES = strokesJson as unknown as Record<string, Strokes>;
const ELEMENTS = elementsJson as Record<string, string[]>;
export const WORDS = wordsJson as Word[];
export const SENTENCES = sentencesJson as Sentence[];

const byChar = new Map(KANJI.map((k) => [k.c, k]));

export const LEVELS: { lv: Level; name: string }[] = [
  { lv: 5, name: 'Başlangıç' },
  { lv: 4, name: 'Temel' },
  { lv: 3, name: 'Orta' },
  { lv: 2, name: 'Orta-üst' },
  { lv: 1, name: 'İleri' },
];

export const getKanji = (c: string) => byChar.get(c);
export const kanjiOfLevel = (lv: number) => KANJI.filter((k) => k.lv === lv);
export const strokesOf = (c: string): Strokes | undefined => STROKES[c];
export const meaningOf = (k: Kanji) => k.tr ?? k.en.join(', ').toLowerCase();
export const wordsFor = (c: string) =>
  WORDS.filter((w) => w.k.includes(c)).sort((a, b) => Number(b.w === c) - Number(a.w === c) || Number(b.w.startsWith(c)) - Number(a.w.startsWith(c)) || a.w.length - b.w.length);
export const sentencesFor = (c: string) => SENTENCES.filter((s) => s.k.includes(c));
export const plainText = (s: Sentence) => s.s.map((x) => x.t).join('');

const hira = (s: string) => s.replace(/[ァ-ヶ]/g, (c) => String.fromCharCode(c.charCodeAt(0) - 0x60));
/** Okunuşun yalın hiragana biçimleri (on: katakana→hiragana, kun: tire ve okurigana atılır). */
export function readingKeys(k: Kanji): string[] {
  return [...k.on.map(hira), ...k.kun.map((r) => r.replace(/-/g, ''))];
}

// ---------------- Test soruları ----------------
function shuffle<T>(arr: T[], rnd = Math.random): T[] {
  const a = [...arr];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(rnd() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

export type ReadingQuestion = {
  type: 'reading';
  sentence: Sentence;
  target: number; // segment index
  options: string[];
  answer: string;
  kanji: string[];
};
export type KanjiChoiceQuestion = {
  type: 'kanji';
  sentence: Sentence;
  target: number;
  reading: string;
  options: string[];
  answer: string;
  notes: { c: string; r: string; m: string }[];
};
export type Question = ReadingQuestion | KanjiChoiceQuestion;

const isKanjiChar = (c: string) => /[一-鿿]/.test(c);

function readingQuestion(level: number, used: Set<string>): ReadingQuestion | null {
  const pool = shuffle(SENTENCES.filter((s) => s.lv >= level));
  for (const s of pool) {
    const idxs = shuffle(s.s.map((seg, i) => ({ seg, i })).filter(({ seg }) => seg.r && [...seg.t].filter(isKanjiChar).length >= 2));
    for (const { seg, i } of idxs) {
      const key = 'r:' + seg.t;
      if (used.has(key)) continue;
      const len = seg.r!.length;
      // Önce aynı kanjilerin başka okunuşlarından makul çeldiriciler üret (来月 → らいがつ, らいつき…).
      const parts = [...seg.t].filter(isKanjiChar).map((c) => {
        const k = getKanji(c);
        return k ? [...new Set(readingKeys(k).filter((r) => r.length <= 3))].slice(0, 4) : [];
      });
      let combos: string[] = [''];
      if (parts.every((p) => p.length) && [...seg.t].every(isKanjiChar)) {
        for (const p of parts) combos = combos.flatMap((c) => p.map((r) => c + r)).slice(0, 40);
      } else combos = [];
      const fromCombos = shuffle(combos.filter((c) => c !== seg.r && Math.abs(c.length - len) <= 2));
      const fromWords = shuffle(
        WORDS.filter((w) => w.r !== seg.r && Math.abs(w.r.length - len) <= 1 && [...w.w].some(isKanjiChar)).map((w) => w.r),
      );
      const distractors = [...new Set([...fromCombos.slice(0, 3), ...fromWords])].filter((r) => r !== seg.r).slice(0, 3);
      const options = shuffle([seg.r!, ...distractors]);
      if (options.length < 4) continue;
      used.add(key);
      return { type: 'reading', sentence: s, target: i, options, answer: seg.r!, kanji: [...seg.t].filter(isKanjiChar) };
    }
  }
  return null;
}

function kanjiChoiceQuestion(level: number, used: Set<string>): KanjiChoiceQuestion | null {
  const pool = shuffle(SENTENCES.filter((s) => s.lv >= level));
  const levelKanji = KANJI.filter((k) => k.lv >= level && STROKES[k.c]);
  for (const s of pool) {
    const idxs = shuffle(s.s.map((seg, i) => ({ seg, i })).filter(({ seg }) => seg.r && seg.t.length === 1 && isKanjiChar(seg.t)));
    for (const { seg, i } of idxs) {
      const target = getKanji(seg.t);
      if (!target || used.has('k:' + seg.t)) continue;
      const reading = seg.r!;
      const homophones = levelKanji.filter(
        (k) => k.c !== target.c && readingKeys(k).some((r) => r === reading || r.startsWith(reading)),
      );
      const els = ELEMENTS[target.c] ?? [];
      const lookalikes = levelKanji.filter(
        (k) => k.c !== target.c && ((ELEMENTS[k.c] ?? []).some((e) => els.includes(e)) || (ELEMENTS[k.c] ?? []).includes(target.c) || els.includes(k.c)),
      );
      const picks: Kanji[] = [];
      const add = (list: Kanji[], n: number) => {
        for (const k of shuffle(list)) {
          if (picks.length >= 3 || n <= 0) break;
          if (!picks.includes(k) && k.c !== target.c) {
            picks.push(k);
            n--;
          }
        }
      };
      add(homophones, 2);
      add(lookalikes, 2);
      add(levelKanji, 3);
      if (picks.length < 3) continue;
      used.add('k:' + seg.t);
      const options = shuffle([target, ...picks]);
      return {
        type: 'kanji',
        sentence: s,
        target: i,
        reading,
        options: options.map((k) => k.c),
        answer: target.c,
        notes: options.map((k) => ({ c: k.c, r: readingKeys(k).slice(0, 2).join('・'), m: meaningOf(k) })),
      };
    }
  }
  return null;
}

export function buildQuiz(level: number, count = 10): Question[] {
  const used = new Set<string>();
  const qs: Question[] = [];
  for (let n = 0; n < count * 3 && qs.length < count; n++) {
    const q = qs.length % 2 === 0 ? readingQuestion(level, used) : kanjiChoiceQuestion(level, used);
    if (q) qs.push(q);
  }
  return qs;
}
