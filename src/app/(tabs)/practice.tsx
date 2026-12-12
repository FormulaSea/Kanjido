import { useEffect, useMemo, useRef, useState } from 'react';
import { PanResponder, Pressable, View, useWindowDimensions } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import Svg, { Circle, Line, Path } from 'react-native-svg';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { statusOf, useApp } from '@/store/app';
import { getKanji, kanjiOfLevel, meaningOf, strokesOf } from '@/data';
import { judgeStroke, samplePath, type Pt } from '@/lib/svgPath';
import { T } from '@/components/T';
import { KanjiStrokes } from '@/components/KanjiStrokes';
import { AppHeader, Button, Screen, Segmented } from '@/components/ui';

type Mode = 'watch' | 'guided' | 'free';
const toD = (pts: Pt[]) => (pts.length ? 'M' + pts.map((p) => `${p.x.toFixed(1)} ${p.y.toFixed(1)}`).join(' L') : '');
const REASON: Record<string, string> = { direction: 'Yön ters', position: 'Başlangıç ya da bitiş yeri farklı', shape: 'Biçim farklı' };

export default function Practice() {
  const t = useTheme();
  const params = useLocalSearchParams<{ k?: string; set?: string }>();
  const { level, cards, session, touchDay, completeStep } = useApp();
  const { width } = useWindowDimensions();
  const size = Math.min(width - 60, 360);

  const queue = useMemo(() => {
    if (params.set) return [...params.set];
    if (params.k) return [params.k];
    const base = session.kanji.length ? session.kanji : kanjiOfLevel(level).filter((k) => statusOf(cards, k.c) !== 'learned').slice(0, 6).map((k) => k.c);
    return base.filter((c) => strokesOf(c));
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [params.set, params.k, level]);

  const [idx, setIdx] = useState(0);
  const char = queue[idx] ?? '日';
  const k = getKanji(char);
  const data = strokesOf(char);
  const [mode, setMode] = useState<Mode>('guided');
  const [done, setDone] = useState<Pt[][]>([]);
  const [live, setLive] = useState<Pt[]>([]);
  const [miss, setMiss] = useState<{ pts: Pt[]; reason: string } | null>(null);
  const [hint, setHint] = useState(false);
  const [play, setPlay] = useState(0);
  const livePts = useRef<Pt[]>([]);

  useEffect(() => {
    setDone([]);
    setMiss(null);
    setHint(false);
    if (mode === 'watch') setPlay((p) => p + 1);
  }, [char, mode]);

  const total = data?.p.length ?? 0;
  const complete = done.length >= total && total > 0;
  const expected = data && !complete ? data.p[done.length] : undefined;
  const expectedPts = useMemo(() => (expected ? samplePath(expected) : []), [expected]);

  const stateRef = useRef({ expected, complete, scale: 109 / size });
  stateRef.current = { expected, complete, scale: 109 / size };

  const responder = useMemo(
    () =>
      PanResponder.create({
        onStartShouldSetPanResponder: () => !stateRef.current.complete,
        onMoveShouldSetPanResponder: () => !stateRef.current.complete,
        onPanResponderTerminationRequest: () => false,
        onPanResponderGrant: (e) => {
          const s = stateRef.current.scale;
          livePts.current = [{ x: e.nativeEvent.locationX * s, y: e.nativeEvent.locationY * s }];
          setLive(livePts.current);
          setMiss(null);
        },
        onPanResponderMove: (e) => {
          const s = stateRef.current.scale;
          livePts.current = [...livePts.current, { x: e.nativeEvent.locationX * s, y: e.nativeEvent.locationY * s }];
          setLive(livePts.current);
        },
        onPanResponderRelease: () => {
          const pts = livePts.current;
          setLive([]);
          const exp = stateRef.current.expected;
          if (!exp || pts.length < 2) return;
          const verdict = judgeStroke(pts, exp);
          if (verdict.ok) {
            setDone((d) => [...d, pts]);
            setHint(false);
          } else setMiss({ pts, reason: REASON[verdict.reason ?? 'shape'] });
        },
      }),
    [],
  );

  useEffect(() => {
    if (complete) touchDay();
  }, [complete, touchDay]);

  const next = () => {
    if (idx < queue.length - 1) setIdx(idx + 1);
    else {
      if (params.set) completeStep(1);
      router.navigate(params.set ? '/session' : '/');
    }
  };

  return (
    <Screen header={<AppHeader />}>
      <View style={{ flexDirection: 'row', alignItems: 'flex-end', gap: 12 }}>
        <View style={{ flex: 1 }}>
          <T v="label">{queue.length > 1 ? `Bu set · ${idx + 1} / ${queue.length}` : 'Tek kanji'}</T>
          <T v="page" accessibilityRole="header" style={{ marginTop: 6 }}>Yazılış</T>
        </View>
        <T v="mono" tone="muted">
          <T style={{ fontFamily: FONTS.kanji, fontSize: 18 }}>{char}</T>
          {k ? ` · ${meaningOf(k).split(',')[0]} · ${total} çizgi` : ''}
        </T>
      </View>

      <View style={{ marginTop: 14 }}>
        <Segmented<Mode> label="Çalışma biçimi" value={mode} onChange={setMode} options={[{ value: 'watch', label: 'İzle' }, { value: 'guided', label: 'Kılavuzlu' }, { value: 'free', label: 'Serbest' }]} />
      </View>

      <View style={{ marginTop: 14, alignSelf: 'center', width: size, height: size, borderWidth: 1, borderColor: t.line2, borderRadius: 10, backgroundColor: t.paper, overflow: 'hidden' }}>
        {mode === 'watch' ? (
          <KanjiStrokes char={char} size={size - 2} guides numbers playKey={play} strokeWidth={5} />
        ) : (
          <View style={{ flex: 1 }} {...responder.panHandlers} accessibilityLabel={`Yazma alanı. ${done.length} / ${total} çizgi yazıldı`}>
            <Svg width={size - 2} height={size - 2} viewBox="0 0 109 109" pointerEvents="none">
              <Line x1={54.5} y1={0} x2={54.5} y2={109} stroke={t.line} strokeWidth={0.4} strokeDasharray="1.6 1.6" />
              <Line x1={0} y1={54.5} x2={109} y2={54.5} stroke={t.line} strokeWidth={0.4} strokeDasharray="1.6 1.6" />
              {mode === 'guided' && data
                ? data.p.map((d, i) => <Path key={i} d={d} fill="none" stroke={t.surface2} strokeWidth={6} strokeLinecap="round" strokeLinejoin="round" />)
                : null}
              {done.map((pts, i) => (
                <Path key={i} d={toD(pts)} fill="none" stroke={t.ink} strokeWidth={4.6} strokeLinecap="round" strokeLinejoin="round" />
              ))}
              {(mode === 'guided' || hint) && expected ? (
                <>
                  <Path d={expected} fill="none" stroke={t.accent} strokeWidth={hint ? 2.2 : 1} strokeDasharray={hint ? undefined : '2.5 2.5'} strokeLinecap="round" />
                  <Circle cx={expectedPts[0]?.x} cy={expectedPts[0]?.y} r={2.4} fill={t.accent} />
                </>
              ) : null}
              {miss ? <Path d={toD(miss.pts)} fill="none" stroke={t.bad} strokeWidth={4} strokeLinecap="round" opacity={0.6} /> : null}
              {live.length ? <Path d={toD(live)} fill="none" stroke={t.ink} strokeWidth={4.6} strokeLinecap="round" strokeLinejoin="round" /> : null}
            </Svg>
          </View>
        )}
      </View>

      <View style={{ marginTop: 14, flexDirection: 'row', alignItems: 'center', gap: 10, minHeight: 20 }}>
        <View style={{ flexDirection: 'row', gap: 4, flexWrap: 'wrap', flexShrink: 1 }} accessibilityLabel={`${total} çizgiden ${done.length}`}>
          {Array.from({ length: total }, (_, i) => (
            <View key={i} style={{ width: total > 12 ? 10 : 18, height: 4, borderRadius: 2, backgroundColor: i < done.length ? t.ink : i === done.length ? t.accent : t.line }} />
          ))}
        </View>
        {miss ? <T v="meta" tone="bad">{miss.reason}</T> : complete ? <T v="meta" tone="ok">Tamam</T> : null}
      </View>

      {mode !== 'watch' ? (
        <View style={{ marginTop: 14, flexDirection: 'row', gap: 8 }}>
          <Button kind="outline" icon="undo" label="Geri al" onPress={() => { setDone((d) => d.slice(0, -1)); setMiss(null); }} />
          <Button kind="outline" label="Temizle" onPress={() => { setDone([]); setMiss(null); }} />
          <Button style={{ flex: 1 }} label={complete ? (idx < queue.length - 1 ? 'Sonraki kanji' : 'Bitir') : 'İpucu'} onPress={complete ? next : () => setHint(true)} />
        </View>
      ) : (
        <Button style={{ marginTop: 14 }} icon="play" label="Tekrar oynat" onPress={() => setPlay((p) => p + 1)} />
      )}

      {queue.length > 1 ? (
        <View style={{ marginTop: 18, borderTopWidth: 1, borderTopColor: t.line, paddingTop: 12, flexDirection: 'row', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
          <T v="label" style={{ marginRight: 4 }}>Set</T>
          {queue.map((c, i) => (
            <Pressable
              key={c + i}
              accessibilityRole="button"
              accessibilityLabel={c}
              accessibilityState={{ selected: i === idx }}
              onPress={() => setIdx(i)}
              style={{ width: 44, height: 44, borderWidth: i === idx ? 1.5 : 1, borderColor: i === idx ? t.ink : t.line, borderRadius: 8, backgroundColor: t.paper, alignItems: 'center', justifyContent: 'center' }}
            >
              <T style={{ fontFamily: FONTS.kanji, fontSize: 22, lineHeight: 28 }}>{c}</T>
            </Pressable>
          ))}
        </View>
      ) : null}
    </Screen>
  );
}
