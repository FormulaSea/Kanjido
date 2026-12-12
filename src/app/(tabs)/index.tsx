import { useMemo } from 'react';
import { Pressable, View } from 'react-native';
import { router } from 'expo-router';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { dueChars, statusOf, streak, today, useApp } from '@/store/app';
import { KANJI, LEVELS, getKanji, kanjiOfLevel, meaningOf, sentencesFor } from '@/data';
import { T } from '@/components/T';
import { Icon } from '@/components/Icon';
import { AppHeader, BrushStroke, Button, Hanko, Screen } from '@/components/ui';
import { MountainMap } from '@/components/MountainMap';
import { KanjiStrokes } from '@/components/KanjiStrokes';
import { Ruby } from '@/components/Ruby';

const DAYS = ['Pazar', 'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi'];
const MONTHS = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];

export default function Today() {
  const t = useTheme();
  const { name, level, cards, days, dailyNew, furigana } = useApp();
  const now = new Date();
  const due = dueChars(cards).length;
  const levelKanji = kanjiOfLevel(level);
  const learned = levelKanji.filter((k) => statusOf(cards, k.c) === 'learned').length;
  const pct = levelKanji.length ? learned / levelKanji.length : 0;
  const nextLevel = LEVELS.find((l) => l.lv === level - 1);

  // Günün kanjisi: seviyede henüz öğrenilmemiş olanlardan, tarihe göre sabit seçim.
  const daily = useMemo(() => {
    const pool = levelKanji.filter((k) => statusOf(cards, k.c) !== 'learned');
    const list = pool.length ? pool : levelKanji;
    const seed = [...today()].reduce((a, c) => a + c.charCodeAt(0), 0);
    return list[seed % list.length] ?? KANJI[0];
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [level, today()]);
  const sentence = sentencesFor(daily.c)[0];
  const k = getKanji(daily.c)!;

  return (
    <Screen header={<AppHeader />}>
      <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12 }}>
        <View style={{ flex: 1 }}>
          <T v="label">{`${DAYS[now.getDay()]}, ${now.getDate()} ${MONTHS[now.getMonth()]}`}</T>
          <T v="page" accessibilityRole="header" style={{ marginTop: 6, fontSize: 24, lineHeight: 26 }}>
            {`Tekrar hoş geldin, ${name}`}
          </T>
        </View>
        <Hanko days={streak(days)} />
      </View>

      <Pressable
        accessibilityRole="button"
        onPress={() => router.push('/session')}
        style={({ pressed }) => ({ marginTop: 14, minHeight: 64, borderRadius: 12, backgroundColor: pressed ? t.ink2 : t.ink, flexDirection: 'row', alignItems: 'center', gap: 12, paddingLeft: 12, paddingRight: 14 })}
      >
        <View style={{ width: 40, height: 40, borderRadius: 20, backgroundColor: t.accent, alignItems: 'center', justifyContent: 'center' }}>
          <Icon name="play" size={16} color="#FCF9F2" />
        </View>
        <View style={{ flex: 1 }}>
          <T style={{ fontFamily: FONTS.sansSemi, fontSize: 15, lineHeight: 20, color: t.onPrimary }}>Bugünkü çalışmaya başla</T>
          <T v="label" style={{ color: t.line2 }}>{`${dailyNew} yeni · ${due} tekrar · ~15 dk`}</T>
        </View>
        <Icon name="chevronRight" color={t.onPrimary} />
      </Pressable>

      <View style={{ marginTop: 12, borderWidth: 1, borderColor: t.line, borderRadius: 16, backgroundColor: t.paper, overflow: 'hidden' }}>
        <MountainMap theme={t} level={level} pct={pct} />
        <View style={{ borderTopWidth: 1, borderTopColor: t.line, paddingHorizontal: 16, paddingVertical: 10, flexDirection: 'row', alignItems: 'center', gap: 12 }}>
          <View style={{ flex: 1 }}>
            <T v="strong">{`N${level} durağındasın · %${Math.round(pct * 100)}`}</T>
            {nextLevel ? <T v="meta">{`Sıradaki durak: N${nextLevel.lv} · ${nextLevel.name}`}</T> : <T v="meta">Zirvedesin</T>}
          </View>
          <Pressable accessibilityRole="link" onPress={() => router.navigate('/levels')} style={{ minHeight: 44, flexDirection: 'row', alignItems: 'center', gap: 4 }}>
            <T style={{ fontFamily: FONTS.sansMedium }}>Seviyeler</T>
            <Icon name="chevronRight" size={18} color={t.ink} />
          </Pressable>
        </View>
      </View>

      <View style={{ marginTop: 12, backgroundColor: t.paper, borderWidth: 1, borderColor: t.line, borderRadius: 16, paddingTop: 18, paddingHorizontal: 20, paddingBottom: 20, gap: 12 }}>
        <T v="kicker">{`Günün kanjisi · N${k.lv}`}</T>
        <View style={{ flexDirection: 'row', gap: 16, alignItems: 'center' }}>
          <Pressable accessibilityRole="link" accessibilityLabel={`${k.c} kanji detayı`} onPress={() => router.push(`/kanji/${k.c}`)}>
            <KanjiStrokes char={k.c} size={100} numbers enso strokeWidth={6} />
          </Pressable>
          <View style={{ flex: 1, gap: 4 }}>
            <Pressable onPress={() => router.push(`/kanji/${k.c}`)} style={{ alignSelf: 'flex-start' }}>
              <BrushStroke color={t.accentSoft} />
              <T v="big" style={{ fontSize: 24, lineHeight: 28 }}>{meaningOf(k)}</T>
            </Pressable>
            <T v="jp" style={{ fontSize: 13.5, lineHeight: 20 }}>
              <T v="jpBold" tone="accent" style={{ fontSize: 13.5 }}>音 </T>
              {k.on.join('・') || '—'}
              {'\n'}
              <T v="jpBold" tone="accent" style={{ fontSize: 13.5 }}>訓 </T>
              {k.kun.slice(0, 3).join('・') || '—'}
            </T>
            <T v="meta">{`${k.st} çizgi`}</T>
          </View>
        </View>
        {sentence ? (
          <View style={{ borderTopWidth: 1, borderTopColor: t.line, paddingTop: 10 }}>
            <Ruby segments={sentence.s} size={18} highlight={k.c} furigana={furigana} />
            <T v="serifItalic" tone="muted" style={{ fontSize: 14 }}>{sentence.tr}</T>
          </View>
        ) : null}
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 16 }}>
          <Button label="Yazılışı çalış" onPress={() => router.navigate({ pathname: '/practice', params: { k: k.c } })} />
          <Button kind="link" label="Diğer örnek cümleler" onPress={() => router.push(`/sentences/${k.c}`)} />
        </View>
      </View>
    </Screen>
  );
}
