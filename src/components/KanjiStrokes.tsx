import { useEffect, useMemo, useRef, useState } from 'react';
import { Animated, Easing, View } from 'react-native';
import Svg, { Line, Path, Text as SvgText } from 'react-native-svg';
import { strokesOf } from '@/data';
import { pathLength, samplePath } from '@/lib/svgPath';
import { FONTS } from '@/theme/themes';
import { useTheme } from '@/theme/useTheme';
import { T } from './T';

const AnimatedPath = Animated.createAnimatedComponent(Path);

type Props = {
  char: string;
  size: number;
  /** Numaraları göster */
  numbers?: boolean;
  /** Kılavuz artısı ve çerçeve */
  guides?: boolean;
  frame?: boolean;
  /** Arkada ensō fırça dairesi */
  enso?: boolean;
  /** Yalnızca ilk n çizgiyi çiz; son çizgi vurgu renginde (adım adım şerit için) */
  upto?: number;
  /** Değiştiğinde animasyon baştan oynar */
  playKey?: number;
  strokeWidth?: number;
};

/** KanjiVG çizgileriyle kanji. Çizgi verisi olmayan kanjilerde Klee One yazı tipine düşer. */
export function KanjiStrokes({ char, size, numbers, guides, frame, enso, upto, playKey, strokeWidth = 4.2 }: Props) {
  const t = useTheme();
  const data = strokesOf(char);
  const lengths = useMemo(() => (data ? data.p.map((d) => pathLength(samplePath(d))) : []), [data]);
  const progress = useRef<Animated.Value[]>([]);
  const [playing, setPlaying] = useState(false);

  if (data && progress.current.length !== data.p.length) progress.current = data.p.map(() => new Animated.Value(1));

  useEffect(() => {
    if (!data || !playKey) return;
    setPlaying(true);
    progress.current.forEach((v) => v.setValue(0));
    const anim = Animated.sequence(
      progress.current.map((v, i) =>
        Animated.timing(v, { toValue: 1, duration: Math.max(260, lengths[i] * 9), easing: Easing.inOut(Easing.quad), useNativeDriver: false }),
      ),
    );
    anim.start(() => setPlaying(false));
    return () => anim.stop();
  }, [playKey, data, lengths]);

  const box = (
    <>
      {frame ? <View style={{ position: 'absolute', inset: 0, borderWidth: 1, borderColor: t.line2, borderRadius: 10 }} /> : null}
      {guides ? (
        <Svg width={size} height={size} style={{ position: 'absolute' }}>
          <Line x1={size / 2} y1={0} x2={size / 2} y2={size} stroke={t.line} strokeDasharray="4 4" />
          <Line x1={0} y1={size / 2} x2={size} y2={size / 2} stroke={t.line} strokeDasharray="4 4" />
        </Svg>
      ) : null}
    </>
  );

  if (!data) {
    return (
      <View style={{ width: size, height: size, alignItems: 'center', justifyContent: 'center' }} accessibilityLabel={char}>
        {box}
        <T style={{ fontFamily: FONTS.kanji, fontSize: size * 0.7, lineHeight: size * 0.9 }}>{char}</T>
      </View>
    );
  }

  const n = upto ?? data.p.length;
  return (
    <View style={{ width: size, height: size }} accessibilityRole="image" accessibilityLabel={`${char}, ${data.p.length} çizgi`}>
      {box}
      <Svg width={size} height={size} viewBox="0 0 109 109">
        {enso ? (
          <>
            <Path d="M74.9 22.7 A39 39 0 1 0 92.4 46.5" fill="none" stroke={t.ink} strokeWidth={10} strokeLinecap="round" opacity={0.12} />
            <Path d="M78 27 A34 34 0 1 0 88 43" fill="none" stroke={t.ink} strokeWidth={1.4} strokeLinecap="round" strokeDasharray="14 3 6 4" opacity={0.16} />
          </>
        ) : null}
        {data.p.slice(0, n).map((d, i) => {
          const isLast = upto !== undefined && i === n - 1;
          const len = lengths[i] + 2;
          const v = progress.current[i];
          return (
            <AnimatedPath
              key={i}
              d={d}
              fill="none"
              stroke={isLast ? t.accent : t.ink}
              strokeWidth={strokeWidth}
              strokeLinecap="round"
              strokeLinejoin="round"
              strokeDasharray={playing ? `${len} ${len}` : undefined}
              strokeDashoffset={playing ? v.interpolate({ inputRange: [0, 1], outputRange: [len, 0] }) : undefined}
            />
          );
        })}
        {numbers && !playing
          ? data.n.slice(0, n).map(([x, y], i) => (
              <SvgText key={i} x={x} y={y} fill={t.accent} fontSize={8} fontFamily={FONTS.monoSemi}>
                {i + 1}
              </SvgText>
            ))
          : null}
      </Svg>
    </View>
  );
}
