export type ThemeId = 'light' | 'ivory' | 'night' | 'sakura' | 'matcha' | 'aizome' | 'sumi' | 'momiji';

export type Palette = {
  bg: string;
  surface2: string;
  paper: string;
  line: string;
  line2: string;
  ink: string;
  ink2: string;
  muted: string;
  sl: string;
  onPrimary: string;
  heat1: string;
  ok: string;
  okSoft: string;
  warn: string;
  warnSoft: string;
  bad: string;
  badSoft: string;
};

export type ThemeDef = Palette & {
  id: ThemeId;
  name: string;
  kanji: string;
  dark: boolean;
  /** Sabit vurgu (Japon temaları). Yoksa kullanıcı `accents` içinden seçer. */
  accent?: string;
  accentName?: string;
  accents?: [string, string][];
};

const lightStatus = {
  ok: '#2F6E3F',
  okSoft: '#E3EBDA',
  warn: '#93530A',
  warnSoft: '#F2E3C8',
  bad: '#A6301F',
  badSoft: '#F2DED6',
};
const darkStatus = {
  ok: '#6FCB91',
  okSoft: '#17291E',
  warn: '#E7B24E',
  warnSoft: '#2D2413',
  bad: '#F28A7E',
  badSoft: '#321B18',
};

export const THEMES: ThemeDef[] = [
  {
    id: 'light', name: 'Açık', kanji: '白', dark: false,
    bg: '#FAF9F7', surface2: '#F0EEE9', paper: '#FFFFFF', line: '#E7E4DD', line2: '#D4D0C7',
    ink: '#141414', ink2: '#34322E', muted: '#6A665E', sl: '#57534C', onPrimary: '#FAF9F7', heat1: '#B5AFA4',
    ...lightStatus,
    accents: [['Kil', '#C4410C'], ['Kızıl', '#B4233C'], ['Mavi', '#2456C7'], ['Mor', '#6B3FC2'], ['Camgöbeği', '#0E7480'], ['Kehribar', '#8A5A00']],
  },
  {
    id: 'ivory', name: 'Fildişi', kanji: '紙', dark: false,
    bg: '#F3EDE1', surface2: '#E9E1D1', paper: '#FCF9F2', line: '#E1D8C6', line2: '#CDC2AD',
    ink: '#1E1A15', ink2: '#3A342B', muted: '#655C4E', sl: '#5A5245', onPrimary: '#F3EDE1', heat1: '#A99C86',
    ...lightStatus,
    accents: [['Kil', '#B4471B'], ['Kızıl', '#A3263A'], ['Mavi', '#245BB8'], ['Mor', '#663DB0'], ['Camgöbeği', '#0B6B75'], ['Kehribar', '#7E5300']],
  },
  {
    id: 'night', name: 'Gece', kanji: '夜', dark: true,
    bg: '#111110', surface2: '#1D1C1A', paper: '#191917', line: '#2A2926', line2: '#3B3934',
    ink: '#F1EEE8', ink2: '#D5D1C8', muted: '#A19C92', sl: '#BDB7AC', onPrimary: '#111110', heat1: '#5E5A52',
    ...darkStatus,
    accents: [['Kor', '#F0894A'], ['Gül', '#FF8FA3'], ['Gök', '#7FA8FF'], ['Leylak', '#B9A0FF'], ['Nane', '#4CC9C0'], ['Altın', '#E8C25A']],
  },
  {
    id: 'sakura', name: 'Sakura', kanji: '桜', dark: false, accent: '#B03A5B', accentName: 'sakura pembesi',
    bg: '#F7ECEC', surface2: '#EEDCDD', paper: '#FDF7F6', line: '#E8D3D4', line2: '#D6B9BB',
    ink: '#2A1A1E', ink2: '#4A3339', muted: '#6E5459', sl: '#634A50', onPrimary: '#F7ECEC', heat1: '#C9A0A9',
    ...lightStatus,
  },
  {
    id: 'matcha', name: 'Matcha', kanji: '茶', dark: false, accent: '#4F6B1E', accentName: 'matcha yeşili',
    bg: '#EEF0E2', surface2: '#E1E5CF', paper: '#F8F9F0', line: '#D9DEC4', line2: '#C2C9A6',
    ink: '#1D2415', ink2: '#3A4430', muted: '#59614A', sl: '#4F573F', onPrimary: '#EEF0E2', heat1: '#A5B183',
    ...lightStatus,
  },
  {
    id: 'aizome', name: 'Aizome', kanji: '藍', dark: true, accent: '#E8A15B', accentName: 'kaki turuncusu',
    bg: '#14213A', surface2: '#1E2D4A', paper: '#1A2842', line: '#2A3A5A', line2: '#3A4C70',
    ink: '#EEF0F6', ink2: '#D3D9E6', muted: '#A9B3C8', sl: '#BCC4D6', onPrimary: '#14213A', heat1: '#4A5E85',
    ...darkStatus,
  },
  {
    id: 'sumi', name: 'Sumi', kanji: '墨', dark: true, accent: '#E8604F', accentName: 'shu kırmızısı',
    bg: '#161514', surface2: '#23211F', paper: '#1C1B19', line: '#2E2C29', line2: '#45423D',
    ink: '#EDE8DF', ink2: '#D2CCC1', muted: '#A59E92', sl: '#BEB7AB', onPrimary: '#161514', heat1: '#57524B',
    ...darkStatus,
  },
  {
    id: 'momiji', name: 'Momiji', kanji: '紅', dark: false, accent: '#A3261E', accentName: 'momiji kızılı',
    bg: '#F6E7DC', surface2: '#EDD7C8', paper: '#FDF6F0', line: '#E7D1C1', line2: '#D4B7A2',
    ink: '#2A1710', ink2: '#4A3127', muted: '#6E4F40', sl: '#634638', onPrimary: '#F6E7DC', heat1: '#C9A38C',
    ...lightStatus,
  },
];

export type Theme = ThemeDef & { accent: string; accentSoft: string; brandFold: string };

/** #RRGGBB rengini zemin üzerine `amount` oranında karıştırır. */
export function mix(fg: string, bg: string, amount: number): string {
  const p = (h: string) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
  const [a, b] = [p(fg), p(bg)];
  return '#' + a.map((v, i) => Math.round(v * amount + b[i] * (1 - amount)).toString(16).padStart(2, '0')).join('');
}

export function resolveTheme(id: ThemeId, accentIndex: number): Theme {
  const def = THEMES.find((t) => t.id === id) ?? THEMES[1];
  const accent = def.accent ?? def.accents?.[accentIndex]?.[1] ?? def.accents![0][1];
  return {
    ...def,
    accent,
    accentSoft: mix(accent, def.bg, 0.14),
    brandFold: def.dark ? accent : mix(accent, '#FFFFFF', 0.7),
  };
}

export const FONTS = {
  sans: 'Inter_400Regular',
  sansMedium: 'Inter_500Medium',
  sansSemi: 'Inter_600SemiBold',
  display: 'InterTight_500Medium',
  displaySemi: 'InterTight_600SemiBold',
  mono: 'JetBrainsMono_500Medium',
  monoSemi: 'JetBrainsMono_600SemiBold',
  serif: 'SourceSerif4_400Regular',
  serifItalic: 'SourceSerif4_400Regular_Italic',
  kanji: 'KleeOne_600SemiBold',
  kanjiRegular: 'KleeOne_400Regular',
  jp: 'BIZUDPGothic_400Regular',
  jpBold: 'BIZUDPGothic_700Bold',
  mincho: 'NotoSerifJP_600SemiBold',
} as const;
