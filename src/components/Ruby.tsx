import { View } from 'react-native';
import type { Segment } from '@/data';
import { FONTS } from '@/theme/themes';
import { useTheme } from '@/theme/useTheme';
import { T } from './T';

type Props = {
  segments: Segment[];
  size?: number;
  furigana?: boolean;
  /** Bu kanjiyi vurgu rengiyle göster */
  highlight?: string;
  /** Bu segmentin altını çiz */
  underline?: number;
  /** Bu segmenti boşluk olarak göster (okunuşu üstte kalır) */
  blank?: number;
  blankFill?: string;
  blankColor?: string;
};

/** Furiganalı cümle: her segment üstte okunuş, altta yazı. Karakter karakter sarılır. */
export function Ruby({ segments, size = 19, furigana = true, highlight, underline, blank, blankFill, blankColor }: Props) {
  const t = useTheme();
  const rtSize = Math.round(size * 0.52);
  const base = { fontFamily: FONTS.kanji, fontSize: size, lineHeight: size * 1.35 };
  return (
    <View style={{ flexDirection: 'row', flexWrap: 'wrap', alignItems: 'flex-end' }} accessibilityLabel={segments.map((s) => s.t).join('')}>
      {segments.map((seg, i) => {
        if (!seg.r) {
          // Kana/noktalama: karakter karakter (satır sarmasına izin verir)
          return [...seg.t].map((ch, j) => (
            <View key={`${i}-${j}`}>
              {furigana ? <T style={{ fontSize: rtSize, lineHeight: rtSize * 1.3 }}> </T> : null}
              <T style={base}>{ch}</T>
            </View>
          ));
        }
        const isBlank = blank === i;
        const under = underline === i;
        return (
          <View key={i} style={{ alignItems: 'center' }}>
            {furigana || isBlank ? (
              <T style={{ fontFamily: FONTS.jp, fontSize: rtSize, lineHeight: rtSize * 1.3, color: isBlank ? t.accent : t.muted }}>{seg.r}</T>
            ) : null}
            <View style={{ borderBottomWidth: under || isBlank ? 2 : 0, borderBottomColor: t.accent, minWidth: isBlank ? size * 1.2 : undefined, alignItems: 'center' }}>
              {isBlank ? (
                <T style={[base, { color: blankColor ?? t.ink }]}>{blankFill ?? '　'}</T>
              ) : (
                <T style={base}>
                  {[...seg.t].map((ch, j) => (
                    <T key={j} style={[base, ch === highlight ? { color: t.accent } : null]}>{ch}</T>
                  ))}
                </T>
              )}
            </View>
          </View>
        );
      })}
    </View>
  );
}
