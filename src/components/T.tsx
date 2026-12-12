import { Text, type TextProps, type TextStyle } from 'react-native';
import { FONTS } from '@/theme/themes';
import { useTheme } from '@/theme/useTheme';

export type Variant =
  | 'page' | 'section' | 'sub' | 'big'
  | 'body' | 'strong' | 'meta' | 'label' | 'nav'
  | 'kicker' | 'mono' | 'monoStrong'
  | 'serif' | 'serifItalic'
  | 'jp' | 'jpBold' | 'kanji' | 'mincho';

type Tone = 'ink' | 'ink2' | 'muted' | 'sl' | 'accent' | 'onPrimary' | 'ok' | 'warn' | 'bad';

const V: Record<Variant, TextStyle> = {
  page: { fontFamily: FONTS.display, fontSize: 26, lineHeight: 28, letterSpacing: -0.65 },
  big: { fontFamily: FONTS.display, fontSize: 28, lineHeight: 32, letterSpacing: -0.56 },
  section: { fontFamily: FONTS.display, fontSize: 22, lineHeight: 27, letterSpacing: -0.33 },
  sub: { fontFamily: FONTS.display, fontSize: 18, lineHeight: 23, letterSpacing: -0.18 },
  body: { fontFamily: FONTS.sans, fontSize: 13.5, lineHeight: 19.5 },
  strong: { fontFamily: FONTS.sansSemi, fontSize: 13.5, lineHeight: 19.5 },
  meta: { fontFamily: FONTS.sansMedium, fontSize: 13, lineHeight: 19 },
  label: { fontFamily: FONTS.sansMedium, fontSize: 12, lineHeight: 17 },
  nav: { fontFamily: FONTS.sansMedium, fontSize: 11, lineHeight: 13 },
  kicker: { fontFamily: FONTS.mono, fontSize: 12, lineHeight: 17, letterSpacing: 0.48, textTransform: 'uppercase' },
  mono: { fontFamily: FONTS.mono, fontSize: 12, lineHeight: 17 },
  monoStrong: { fontFamily: FONTS.monoSemi, fontSize: 13, lineHeight: 18 },
  serif: { fontFamily: FONTS.serif, fontSize: 17, lineHeight: 27 },
  serifItalic: { fontFamily: FONTS.serifItalic, fontSize: 14.5, lineHeight: 21 },
  jp: { fontFamily: FONTS.jp, fontSize: 15, lineHeight: 22 },
  jpBold: { fontFamily: FONTS.jpBold, fontSize: 15, lineHeight: 22 },
  kanji: { fontFamily: FONTS.kanji, fontSize: 20, lineHeight: 28 },
  mincho: { fontFamily: FONTS.mincho, fontSize: 12, lineHeight: 16 },
};

const DEFAULT_TONE: Partial<Record<Variant, Tone>> = {
  meta: 'muted',
  label: 'muted',
  kicker: 'accent',
  mincho: 'muted',
};

export function T({ v = 'body', tone, style, ...rest }: TextProps & { v?: Variant; tone?: Tone }) {
  const t = useTheme();
  const color = t[tone ?? DEFAULT_TONE[v] ?? 'ink'];
  return <Text {...rest} allowFontScaling style={[V[v], { color }, style]} />;
}
