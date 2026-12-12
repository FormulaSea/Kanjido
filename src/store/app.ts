import AsyncStorage from '@react-native-async-storage/async-storage';
import { create } from 'zustand';
import { createJSONStorage, persist } from 'zustand/middleware';
import { createEmptyCard, fsrs, Rating, State, type Card, type CardInput, type Grade } from 'ts-fsrs';
import type { ThemeId } from '@/theme/themes';
import { getKanji, KANJI, type Level } from '@/data';

export type AvatarKind =
  | 'fuji' | 'kyoto' | 'miyajima' | 'hokkaido' | 'okinawa' | 'tokyo'
  | 'tsuru' | 'koi' | 'daruma' | 'chochin' | 'sakura' | 'seigaiha' | 'kanji';
export type Tint = 'washi' | 'shu' | 'ai' | 'matcha' | 'sumi';
export type Mark = 'good' | 'hard' | 'again';
export type KanjiStatus = 'new' | 'review' | 'learned';

type StoredCard = CardInput & { due: string; last_review?: string };

type State_ = {
  name: string;
  theme: ThemeId;
  accent: number;
  dailyNew: 3 | 5 | 10;
  furigana: boolean;
  reminder: string;
  level: Level;
  avatar: { kind: AvatarKind; kanji: string; tint: Tint };
  cards: Record<string, StoredCard>;
  days: Record<string, number>;
  session: { date: string; kanji: string[]; done: number[] };

  set: (patch: Partial<Pick<State_, 'name' | 'theme' | 'accent' | 'dailyNew' | 'furigana' | 'reminder' | 'level' | 'avatar'>>) => void;
  introduce: (chars: string[]) => void;
  review: (char: string, mark: Mark) => void;
  touchDay: () => void;
  startSession: () => string[];
  completeStep: (step: number) => void;
};

export const today = (d = new Date()) =>
  `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;

const scheduler = fsrs({ enable_fuzz: true });
const GRADE: Record<Mark, Grade> = { good: Rating.Good, hard: Rating.Hard, again: Rating.Again };

const toStored = (c: Card): StoredCard => ({
  ...c,
  due: c.due.toISOString(),
  last_review: c.last_review ? c.last_review.toISOString() : undefined,
});
const fromStored = (c: StoredCard): Card => ({
  ...(c as unknown as Card),
  due: new Date(c.due),
  last_review: c.last_review ? new Date(c.last_review) : undefined,
});

export const useApp = create<State_>()(
  persist(
    (set, get) => ({
      name: 'Kerem',
      theme: 'ivory',
      accent: 0,
      dailyNew: 5,
      furigana: true,
      reminder: '20:00',
      level: 5,
      avatar: { kind: 'fuji', kanji: '道', tint: 'shu' },
      cards: {},
      days: {},
      session: { date: '', kanji: [], done: [] },

      set: (patch) => set(patch),

      introduce: (chars) =>
        set((s) => {
          const cards = { ...s.cards };
          for (const c of chars) if (!cards[c]) cards[c] = toStored(createEmptyCard(new Date()));
          return { cards };
        }),

      review: (char, mark) =>
        set((s) => {
          const base = s.cards[char] ? fromStored(s.cards[char]) : createEmptyCard(new Date());
          const next = scheduler.next(base, new Date(), GRADE[mark]).card;
          const d = today();
          return { cards: { ...s.cards, [char]: toStored(next) }, days: { ...s.days, [d]: (s.days[d] ?? 0) + 1 } };
        }),

      touchDay: () => set((s) => ({ days: { ...s.days, [today()]: (s.days[today()] ?? 0) + 1 } })),

      startSession: () => {
        const s = get();
        const d = today();
        if (s.session.date === d && s.session.kanji.length) return s.session.kanji;
        const fresh = KANJI.filter((k) => k.lv === s.level && !s.cards[k.c])
          .slice(0, s.dailyNew)
          .map((k) => k.c);
        set({ session: { date: d, kanji: fresh, done: [] } });
        return fresh;
      },

      completeStep: (step) =>
        set((s) => ({ session: { ...s.session, done: [...new Set([...s.session.done, step])] } })),
    }),
    {
      name: 'kanjido',
      storage: createJSONStorage(() => AsyncStorage),
      partialize: ({ set: _a, introduce: _b, review: _c, touchDay: _d, startSession: _e, completeStep: _f, ...rest }) => rest,
    },
  ),
);

// ---------- Türetilmiş değerler ----------
export function statusOf(cards: Record<string, StoredCard>, char: string): KanjiStatus {
  const c = cards[char];
  if (!c) return 'new';
  return c.state === State.Review ? 'learned' : 'review';
}

export function dueChars(cards: Record<string, StoredCard>, now = new Date()): string[] {
  return Object.entries(cards)
    .filter(([, c]) => new Date(c.due) <= now)
    .sort((a, b) => +new Date(a[1].due) - +new Date(b[1].due))
    .map(([ch]) => ch);
}

export function streak(days: Record<string, number>): number {
  let n = 0;
  const d = new Date();
  if (!days[today(d)]) d.setDate(d.getDate() - 1); // bugün henüz çalışılmadıysa dünden say
  while (days[today(d)]) {
    n++;
    d.setDate(d.getDate() - 1);
  }
  return n;
}

/** Bir kartı işaretlersek bir sonraki aralık ne olur (düğmelerin altında gösterilir). */
export function previewIntervals(card: StoredCard | undefined): Record<Mark, string> {
  const base = card ? fromStored(card) : createEmptyCard(new Date());
  const now = new Date();
  const preview = scheduler.repeat(base, now);
  const fmt = (due: Date) => {
    const mins = Math.max(1, Math.round((+due - +now) / 60000));
    if (mins < 60) return `${mins} dk`;
    const hours = Math.round(mins / 60);
    if (hours < 24) return `${hours} sa`;
    const days = Math.round(hours / 24);
    if (days < 31) return `${days} gün`;
    return `${Math.round(days / 30)} ay`;
  };
  return {
    good: fmt(preview[Rating.Good].card.due),
    hard: fmt(preview[Rating.Hard].card.due),
    again: fmt(preview[Rating.Again].card.due),
  };
}

export const kanjiExists = (c: string) => !!getKanji(c);
