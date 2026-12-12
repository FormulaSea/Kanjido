import { useState } from 'react';
import { FlatList, Pressable, View, useWindowDimensions } from 'react-native';
import { router } from 'expo-router';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { statusOf, useApp } from '@/store/app';
import { LEVELS, kanjiOfLevel, meaningOf, type Level } from '@/data';
import { T } from '@/components/T';
import { AppHeader, Button, Dot, PageTitle, Screen, Segmented } from '@/components/ui';

export default function Levels() {
  const t = useTheme();
  const { cards, level: myLevel, set } = useApp();
  const [lv, setLv] = useState<Level>(myLevel);
  const [showAll, setShowAll] = useState(false);
  const { width } = useWindowDimensions();
  const list = kanjiOfLevel(lv);
  const learned = list.filter((k) => statusOf(cards, k.c) === 'learned').length;
  const pct = list.length ? learned / list.length : 0;
  const name = LEVELS.find((l) => l.lv === lv)!.name;
  const shown = showAll ? list : list.slice(0, 30);
  const tile = (Math.min(width, 560) - 32 - 4 * 8) / 5;

  return (
    <Screen header={<AppHeader />}>
      <PageTitle title="Seviyeler" vertical="漢字表" />
      <View style={{ marginTop: 16 }}>
        <Segmented label="Seviye seç" mono value={lv} onChange={(v) => { setLv(v); setShowAll(false); }} options={LEVELS.map((l) => ({ value: l.lv, label: `N${l.lv}` }))} />
      </View>

      <View style={{ marginTop: 16, gap: 6 }}>
        <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'baseline' }}>
          <T>
            <T v="strong">{name}</T>
            <T v="meta">{` · ${learned} / ${list.length} öğrenildi`}</T>
          </T>
          <T v="mono">{`%${Math.round(pct * 100)}`}</T>
        </View>
        <View style={{ height: 2, backgroundColor: t.line }}>
          <View style={{ width: `${pct * 100}%`, height: 2, backgroundColor: t.ink }} />
        </View>
        <View style={{ flexDirection: 'row', gap: 16 }}>
          <Button kind="link" label={`N${lv} testine başla`} onPress={() => router.push({ pathname: '/quiz', params: { level: String(lv) } })} />
          {lv !== myLevel ? <Button kind="link" label="Bu seviyeyi çalış" onPress={() => set({ level: lv })} /> : null}
        </View>
      </View>

      <View style={{ marginTop: 10, borderTopWidth: 1, borderTopColor: t.ink, paddingTop: 12, flexDirection: 'row', gap: 14 }}>
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 6 }}><Dot color={t.ok} /><T v="label">Öğrenildi</T></View>
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 6 }}><Dot color={t.warn} /><T v="label">Tekrarda</T></View>
        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 6 }}><Dot color={t.sl} hollow /><T v="label">Yeni</T></View>
      </View>

      <FlatList
        scrollEnabled={false}
        data={shown}
        numColumns={5}
        keyExtractor={(k) => k.c}
        style={{ marginTop: 12 }}
        columnWrapperStyle={{ gap: 8 }}
        contentContainerStyle={{ gap: 8 }}
        renderItem={({ item }) => {
          const st = statusOf(cards, item.c);
          return (
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={`${item.c}, ${meaningOf(item)}`}
              onPress={() => router.push(`/kanji/${item.c}`)}
              style={({ pressed }) => ({ width: tile, height: 72, borderWidth: 1, borderColor: t.line, borderRadius: 8, backgroundColor: pressed ? t.surface2 : t.paper, alignItems: 'center', justifyContent: 'center' })}
            >
              <View style={{ position: 'absolute', top: 6, right: 6 }}>
                {st === 'learned' ? <Dot color={t.ok} /> : st === 'review' ? <Dot color={t.warn} /> : <Dot color={t.sl} hollow />}
              </View>
              <T style={{ fontFamily: FONTS.kanji, fontSize: 28, lineHeight: 34 }}>{item.c}</T>
              <T v="nav" tone="muted" numberOfLines={1} style={{ paddingHorizontal: 4 }}>{meaningOf(item).split(',')[0]}</T>
            </Pressable>
          );
        }}
      />
      {!showAll && list.length > 30 ? (
        <Button kind="link" label={`${list.length} kanjinin tümünü göster`} style={{ alignSelf: 'center', marginTop: 8 }} onPress={() => setShowAll(true)} />
      ) : null}
    </Screen>
  );
}
