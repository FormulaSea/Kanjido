import { useState } from 'react';
import { Pressable, View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import * as Speech from 'expo-speech';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { useApp } from '@/store/app';
import { getKanji, kanjiOfLevel, meaningOf, sentencesFor, strokesOf, wordsFor } from '@/data';
import { T } from '@/components/T';
import { Icon } from '@/components/Icon';
import { KanjiStrokes } from '@/components/KanjiStrokes';
import { Button, IconButton, Screen, SectionHeader, SubHeader } from '@/components/ui';

export default function KanjiDetail() {
  const t = useTheme();
  const { char, session } = useLocalSearchParams<{ char: string; session?: string }>();
  const k = getKanji(char);
  const [play, setPlay] = useState(0);
  const sessionKanji = useApp((s) => s.session.kanji);
  const completeStep = useApp((s) => s.completeStep);
  if (!k) return <Screen header={<SubHeader title="Kanji" />}><T>Bulunamadı.</T></Screen>;

  const list = kanjiOfLevel(k.lv);
  const strokes = strokesOf(k.c);
  const words = wordsFor(k.c).slice(0, 6);
  const sentenceCount = sentencesFor(k.c).length;
  const inSession = session === '1';
  const sIdx = sessionKanji.indexOf(k.c);
  const nextInSession = inSession && sIdx >= 0 ? sessionKanji[sIdx + 1] : undefined;

  return (
    <Screen
      header={
        <SubHeader
          title="Kanji detayı"
          right={
            <View style={{ flexDirection: 'row', alignItems: 'center' }}>
              <T v="mono" tone="muted" style={{ fontSize: 11 }}>{`N${k.lv} · ${list.findIndex((x) => x.c === k.c) + 1} / ${list.length}`}</T>
              <IconButton icon="volume" label="Okunuşu dinle" onPress={() => Speech.speak(k.kun[0]?.replace(/-/g, '') || k.on[0] || k.c, { language: 'ja-JP' })} />
            </View>
          }
        />
      }
    >
      <View style={{ flexDirection: 'row', gap: 16 }}>
        <View style={{ width: 150, height: 150, borderWidth: 1, borderColor: t.line2, borderRadius: 10, backgroundColor: t.paper, overflow: 'hidden' }}>
          <KanjiStrokes char={k.c} size={148} numbers guides playKey={play} strokeWidth={4.6} />
        </View>
        <View style={{ flex: 1, gap: 8, justifyContent: 'center' }}>
          <T v="kicker">{`N${k.lv} · ${k.st} çizgi`}</T>
          <T v="big" accessibilityRole="header">{meaningOf(k)}</T>
          <View style={{ gap: 2 }}>
            <View style={{ flexDirection: 'row', gap: 10, alignItems: 'baseline' }}>
              <T v="mono" tone="muted" style={{ fontSize: 11, width: 26 }}>On</T>
              <T v="jp" style={{ flex: 1 }}>{k.on.join('・') || '—'}</T>
            </View>
            <View style={{ flexDirection: 'row', gap: 10, alignItems: 'baseline' }}>
              <T v="mono" tone="muted" style={{ fontSize: 11, width: 26 }}>Kun</T>
              <T v="jp" style={{ flex: 1 }}>{k.kun.slice(0, 4).join('・') || '—'}</T>
            </View>
          </View>
        </View>
      </View>

      {strokes ? (
        <View accessibilityLabel={`${k.c} yazılış sırası, adım adım`} style={{ marginTop: 18, flexDirection: 'row', flexWrap: 'wrap', gap: 8 }}>
          {strokes.p.map((_, i) => (
            <View key={i} style={{ width: 56, height: 56, borderWidth: 1, borderColor: t.line, borderRadius: 8, backgroundColor: t.paper }}>
              <KanjiStrokes char={k.c} size={54} upto={i + 1} strokeWidth={6.5} />
            </View>
          ))}
        </View>
      ) : (
        <T v="meta" style={{ marginTop: 18 }}>Bu seviyenin yazılış verisi sonraki sürümde eklenecek.</T>
      )}

      <View style={{ marginTop: 16, flexDirection: 'row', gap: 8 }}>
        <Button icon="play" label="Animasyonu oynat" style={{ flex: 1 }} onPress={() => setPlay((p) => p + 1)} />
        <Button kind="outline" label="Kendin yaz" onPress={() => router.navigate({ pathname: '/practice', params: { k: k.c } })} />
      </View>

      {words.length ? (
        <>
          <SectionHeader title="Kelimeler" jp="言葉" style={{ marginTop: 24 }} />
          <View style={{ marginTop: 4 }}>
            {words.map((w, i) => (
              <Pressable
                key={w.id}
                accessibilityRole="button"
                accessibilityLabel={`${w.w}, ${w.r}, ${w.tr}. Dinle`}
                onPress={() => Speech.speak(w.r, { language: 'ja-JP' })}
                style={{ flexDirection: 'row', alignItems: 'center', gap: 12, paddingVertical: 8, borderTopWidth: i ? 1 : 0, borderTopColor: t.line, borderBottomWidth: i === words.length - 1 ? 1 : 0, borderBottomColor: t.line }}
              >
                <View style={{ flex: 1 }}>
                  <T style={{ fontFamily: FONTS.kanji, fontSize: 20, lineHeight: 27 }}>
                    {[...w.w].map((ch, j) => (
                      <T key={j} style={{ fontFamily: FONTS.kanji, fontSize: 20, color: ch === k.c ? t.accent : t.ink }}>{ch}</T>
                    ))}
                  </T>
                  <T v="jp" tone="muted" style={{ fontSize: 12, lineHeight: 17 }}>{w.r}</T>
                </View>
                <T style={{ flexShrink: 1, textAlign: 'right' }}>{w.tr}</T>
              </Pressable>
            ))}
          </View>
        </>
      ) : null}

      {sentenceCount ? (
        <Pressable accessibilityRole="link" onPress={() => router.push(`/sentences/${k.c}`)} style={{ marginTop: 12, minHeight: 44, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
          <T v="strong">Örnek cümleler</T>
          <View style={{ flexDirection: 'row', alignItems: 'center', gap: 6 }}>
            <T v="mono" tone="muted">{String(sentenceCount)}</T>
            <Icon name="chevronRight" size={18} color={t.muted} />
          </View>
        </Pressable>
      ) : null}

      {inSession ? (
        <Button
          big
          style={{ marginTop: 12 }}
          label={nextInSession ? `Sıradaki: ${nextInSession}` : 'Yeni kanjiler bitti'}
          onPress={() => {
            if (nextInSession) router.replace({ pathname: '/kanji/[char]', params: { char: nextInSession, session: '1' } });
            else {
              completeStep(0);
              router.navigate('/session');
            }
          }}
        />
      ) : null}
    </Screen>
  );
}
