import { useMemo, useState } from 'react';
import { Pressable, View } from 'react-native';
import { router } from 'expo-router';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { dueChars, previewIntervals, useApp, type Mark } from '@/store/app';
import { getKanji, meaningOf, wordsFor } from '@/data';
import { T } from '@/components/T';
import { AppHeader, Button, PageTitle, Screen } from '@/components/ui';

const MARKS: { mark: Mark; label: string; tone: 'ok' | 'warn' | 'bad' }[] = [
  { mark: 'good', label: 'Bildim', tone: 'ok' },
  { mark: 'hard', label: 'Emin değilim', tone: 'warn' },
  { mark: 'again', label: 'Bilemedim', tone: 'bad' },
];

export default function Review() {
  const t = useTheme();
  const { cards, review, session, completeStep } = useApp();
  // Oturum başında kuyruk sabitlenir; işaretlenen kartlar sona eklenmez.
  const [queue] = useState(() => dueChars(useApp.getState().cards));
  const [pos, setPos] = useState(0);
  const [results, setResults] = useState<Mark[]>([]);
  const [shown, setShown] = useState(false);
  const char = queue[pos];
  const k = char ? getKanji(char) : undefined;
  const word = useMemo(() => (char ? wordsFor(char)[0] : undefined), [char]);
  const intervals = previewIntervals(char ? cards[char] : undefined);

  const mark = (m: Mark) => {
    review(char, m);
    setResults((r) => [...r, m]);
    setShown(false);
    setPos((p) => p + 1);
    if (pos + 1 >= queue.length && session.date) completeStep(2);
  };

  if (!k) {
    const finished = queue.length > 0;
    return (
      <Screen header={<AppHeader />}>
        <PageTitle title="Tekrar" />
        <View style={{ marginTop: 40, alignItems: 'center', gap: 12 }}>
          <T style={{ fontFamily: FONTS.mincho, fontSize: 44, lineHeight: 56, color: t.accent }}>{finished ? '済' : '空'}</T>
          <T v="sub">{finished ? `${queue.length} kart tamamlandı` : 'Şu an tekrar zamanı gelen kart yok'}</T>
          {finished ? <T v="meta">{`Bildim ${results.filter((r) => r === 'good').length} · Emin değilim ${results.filter((r) => r === 'hard').length} · Bilemedim ${results.filter((r) => r === 'again').length}`}</T> : null}
          <Button label={finished && session.date ? 'Bugünkü derse dön' : 'Yeni kanji öğren'} onPress={() => router.navigate('/session')} style={{ marginTop: 8 }} />
        </View>
      </Screen>
    );
  }

  return (
    <Screen header={<AppHeader />}>
      <PageTitle over={`Tekrar zamanı gelen ${queue.length} kart`} title="Tekrar" right={<T v="mono">{`${pos + 1} / ${queue.length}`}</T>} />

      <View style={{ marginTop: 12, flexDirection: 'row', gap: 4 }} accessibilityElementsHidden>
        {queue.map((_, i) => {
          const r = results[i];
          const color = r === 'good' ? t.ok : r === 'hard' ? t.warn : r === 'again' ? t.bad : i === pos ? t.accent : t.line;
          return <View key={i} style={{ flex: 1, height: 4, borderRadius: 2, backgroundColor: color }} />;
        })}
      </View>

      <Pressable
        accessibilityRole="button"
        accessibilityLabel={shown ? `${k.c}: ${meaningOf(k)}` : k.c}
        onPress={() => setShown(true)}
        style={{ marginTop: 14, backgroundColor: t.paper, borderWidth: 1, borderColor: t.line, borderRadius: 10, paddingVertical: 16, paddingHorizontal: 18 }}
      >
        <View style={{ flexDirection: 'row', justifyContent: 'space-between' }}>
          <T v="mono" tone="muted" style={{ fontSize: 11 }}>{`N${k.lv} · KANJİ → ANLAM`}</T>
          <T v="mono" tone="muted" style={{ fontSize: 11 }}>{`${cards[char]?.reps ?? 0}. tekrar`}</T>
        </View>
        <View style={{ alignSelf: 'center', width: 160, height: 160, marginTop: 10, alignItems: 'center', justifyContent: 'center' }}>
          <View style={{ position: 'absolute', left: 80, top: 0, bottom: 0, borderLeftWidth: 1, borderColor: t.line, borderStyle: 'dashed' }} />
          <View style={{ position: 'absolute', top: 80, left: 0, right: 0, borderTopWidth: 1, borderColor: t.line, borderStyle: 'dashed' }} />
          <T style={{ fontFamily: FONTS.kanji, fontSize: 112, lineHeight: 140 }}>{k.c}</T>
        </View>
        {shown ? (
          <View style={{ marginTop: 14, borderTopWidth: 1, borderTopColor: t.line, paddingTop: 14, gap: 8 }}>
            <T v="big" style={{ fontSize: 24, lineHeight: 29 }}>{meaningOf(k)}</T>
            <View style={{ gap: 2 }}>
              <View style={{ flexDirection: 'row', gap: 10 }}>
                <T v="mono" tone="muted" style={{ fontSize: 11, width: 26 }}>On</T>
                <T v="jp">{k.on.join('・') || '—'}</T>
              </View>
              <View style={{ flexDirection: 'row', gap: 10 }}>
                <T v="mono" tone="muted" style={{ fontSize: 11, width: 26 }}>Kun</T>
                <T v="jp">{k.kun.slice(0, 4).join('・') || '—'}</T>
              </View>
            </View>
            {word ? (
              <View style={{ flexDirection: 'row', alignItems: 'baseline', gap: 8 }}>
                <T style={{ fontFamily: FONTS.kanji, fontSize: 18 }}>{word.w}</T>
                <T v="jp" tone="muted" style={{ fontSize: 12 }}>{word.r}</T>
                <T style={{ marginLeft: 'auto' }}>{word.tr}</T>
              </View>
            ) : null}
          </View>
        ) : null}
      </Pressable>

      {!shown ? <Button big label="Cevabı göster" style={{ marginTop: 16 }} onPress={() => setShown(true)} /> : null}
      {shown ? (
      <View accessibilityRole="radiogroup" accessibilityLabel="Kendini değerlendir" style={{ marginTop: 16, flexDirection: 'row', gap: 8 }}>
        {MARKS.map(({ mark: m, label, tone }) => (
          <Pressable
            key={m}
            accessibilityRole="button"
            accessibilityLabel={`${label}, ${intervals[m]} sonra`}
            onPress={() => mark(m)}
            style={({ pressed }) => ({ flex: 1, height: 56, borderRadius: 8, alignItems: 'center', justifyContent: 'center', gap: 2, backgroundColor: t[`${tone}Soft`], opacity: pressed ? 0.8 : 1 })}
          >
            <T style={{ fontFamily: FONTS.sansSemi, fontSize: 14, color: t[tone] }}>{label}</T>
            <T v="mono" style={{ fontSize: 11, color: t[tone] }}>{intervals[m]}</T>
          </Pressable>
        ))}
      </View>
      ) : null}
    </Screen>
  );
}
