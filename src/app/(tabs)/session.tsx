import { useEffect, useState } from 'react';
import { Pressable, View } from 'react-native';
import { router } from 'expo-router';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { dueChars, useApp } from '@/store/app';
import { T } from '@/components/T';
import { Button, Screen, SubHeader, VerticalText } from '@/components/ui';

const DAYS = ['PAZAR', 'PAZARTESİ', 'SALI', 'ÇARŞAMBA', 'PERŞEMBE', 'CUMA', 'CUMARTESİ'];

export default function Session() {
  const t = useTheme();
  const { level, cards, session, startSession, introduce } = useApp();
  const [kanji, setKanji] = useState<string[]>(session.kanji);
  useEffect(() => setKanji(startSession()), [startSession]);
  const due = dueChars(cards).length;
  const done = session.done;

  const steps = [
    { title: 'Yeni kanjiler', meta: '', min: 3, go: () => { introduce(kanji); if (kanji[0]) router.push({ pathname: '/kanji/[char]', params: { char: kanji[0], session: '1' } }); } },
    { title: 'Yazılış', meta: `Aynı ${kanji.length} kanji, kılavuzlu`, min: 4, go: () => router.navigate({ pathname: '/practice', params: { set: kanji.join('') } }) },
    { title: 'Tekrar', meta: `${due} kart`, min: 5, go: () => router.navigate('/review') },
    { title: 'Test', meta: '10 soru · okunuş ve kanji seçimi', min: 3, go: () => router.push({ pathname: '/quiz', params: { level: String(level) } }) },
  ];
  const current = steps.findIndex((_, i) => !done.includes(i));

  return (
    <Screen header={<SubHeader title="Bugünkü çalışma" right={<T v="mono" tone="muted">~15 dk</T>} />}>
      <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12 }}>
        <View style={{ flex: 1 }}>
          <T v="kicker">{`${DAYS[new Date().getDay()]} · N${level}`}</T>
          <T v="big" accessibilityRole="header" style={{ marginTop: 6 }}>Bugünkü ders</T>
        </View>
        <VerticalText text="今日の稽古" color={t.muted} line={t.line} />
      </View>

      <View style={{ marginTop: 22 }}>
        {steps.map((s, i) => {
          const isCurrent = i === current;
          const isDone = done.includes(i);
          return (
            <View key={i}>
              {i < steps.length - 1 ? (
                <View style={{ position: 'absolute', left: 15, top: 46, bottom: -6, borderLeftWidth: 2, borderColor: t.line2, borderStyle: 'dashed' }} />
              ) : null}
              <Pressable accessibilityRole="button" accessibilityLabel={`${i + 1}. adım: ${s.title}`} onPress={s.go} style={{ flexDirection: 'row', gap: 14, paddingTop: 10, paddingBottom: 18 }}>
                <View
                  style={{
                    width: 32, height: 32, borderRadius: 16, alignItems: 'center', justifyContent: 'center',
                    backgroundColor: isCurrent ? t.accent : isDone ? t.ink : t.paper,
                    borderWidth: isCurrent ? 0 : 1.5, borderColor: t.ink,
                  }}
                >
                  {isCurrent ? <View style={{ position: 'absolute', top: -5, left: -5, width: 42, height: 42, borderRadius: 21, borderWidth: 5, borderColor: t.accentSoft }} /> : null}
                  <T style={{ fontFamily: FONTS.monoSemi, fontSize: 13, color: isCurrent ? '#FCF9F2' : isDone ? t.onPrimary : t.ink }}>{isDone ? '✓' : String(i + 1)}</T>
                </View>
                <View style={{ flex: 1, gap: 4 }}>
                  <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'baseline' }}>
                    <T style={{ fontFamily: FONTS.sansSemi, fontSize: 15 }}>{s.title}</T>
                    <T v="mono" tone="muted">{`${s.min} dk`}</T>
                  </View>
                  {i === 0 ? (
                    <View style={{ flexDirection: 'row', gap: 6, flexWrap: 'wrap' }}>
                      {kanji.length ? (
                        kanji.map((c) => (
                          <View key={c} style={{ width: 36, height: 36, borderWidth: 1, borderColor: t.line, borderRadius: 8, backgroundColor: t.paper, alignItems: 'center', justifyContent: 'center' }}>
                            <T style={{ fontFamily: FONTS.kanji, fontSize: 20, lineHeight: 26 }}>{c}</T>
                          </View>
                        ))
                      ) : (
                        <T v="meta">{`N${level} kanjilerinin hepsine başladın`}</T>
                      )}
                    </View>
                  ) : (
                    <T v="meta">{s.meta}</T>
                  )}
                </View>
              </Pressable>
            </View>
          );
        })}
      </View>

      <Button big icon="play" label={current === -1 ? 'Bugünlük tamam' : 'Başla'} style={{ marginTop: 16 }} onPress={() => (current === -1 ? router.navigate('/') : steps[current].go())} />
      <Button kind="link" label="Yalnızca tekrar yap" style={{ alignSelf: 'center', marginTop: 6 }} onPress={() => router.navigate('/review')} />
    </Screen>
  );
}
