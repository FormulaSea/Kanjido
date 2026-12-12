import { useMemo } from 'react';
import { Pressable, TextInput, View } from 'react-native';
import { router } from 'expo-router';
import { useTheme } from '@/theme/useTheme';
import { FONTS, THEMES, resolveTheme } from '@/theme/themes';
import { dueChars, statusOf, streak, today, useApp } from '@/store/app';
import { KANJI } from '@/data';
import { T } from '@/components/T';
import { Icon } from '@/components/Icon';
import { Avatar } from '@/components/Avatar';
import { Screen, SectionHeader, Segmented, SubHeader, VerticalText } from '@/components/ui';

export default function Profile() {
  const t = useTheme();
  const app = useApp();
  const learned = KANJI.filter((k) => statusOf(app.cards, k.c) === 'learned').length;
  const due = dueChars(app.cards).length;
  const def = THEMES.find((x) => x.id === app.theme)!;

  const cells = useMemo(() => {
    const out: number[] = [];
    const d = new Date();
    d.setDate(d.getDate() - 139);
    for (let i = 0; i < 140; i++) {
      const n = app.days[today(d)] ?? 0;
      out.push(n === 0 ? 0 : n < 4 ? 1 : n < 10 ? 2 : 3);
      d.setDate(d.getDate() + 1);
    }
    return out;
  }, [app.days]);
  const heat = [t.line, t.heat1, t.sl, t.ink];

  return (
    <Screen header={<SubHeader title="Profil" />}>
      <View style={{ flexDirection: 'row', alignItems: 'center', gap: 14 }}>
        <Pressable accessibilityRole="button" accessibilityLabel="Profil fotoğrafını değiştir" onPress={() => router.push('/avatar')}>
          <Avatar kind={app.avatar.kind} kanji={app.avatar.kanji} tint={app.avatar.tint} size={52} />
          <View style={{ position: 'absolute', right: -2, bottom: -2, width: 20, height: 20, borderRadius: 10, backgroundColor: t.ink, borderWidth: 2, borderColor: t.bg, alignItems: 'center', justifyContent: 'center' }}>
            <Icon name="pen" size={11} color={t.onPrimary} strokeWidth={2.4} />
          </View>
        </Pressable>
        <View style={{ flex: 1 }}>
          <TextInput
            value={app.name}
            onChangeText={(name) => app.set({ name })}
            accessibilityLabel="Adın"
            style={{ fontFamily: FONTS.display, fontSize: 22, color: t.ink, padding: 0 }}
          />
          <T v="meta">{`Şu an N${app.level}`}</T>
        </View>
        <VerticalText text="記録" color={t.muted} line={t.line} />
      </View>

      <View style={{ marginTop: 12, flexDirection: 'row', borderTopWidth: 1, borderBottomWidth: 1, borderColor: t.line }}>
        {[
          { n: learned, l: 'kanji öğrenildi' },
          { n: streak(app.days), l: 'gün seri', flame: true },
          { n: due, l: 'tekrar bekliyor' },
        ].map((s, i) => (
          <View key={i} style={{ flex: 1, paddingVertical: 10, paddingLeft: i ? 14 : 2, borderLeftWidth: i ? 1 : 0, borderLeftColor: t.line }}>
            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 4 }}>
              <T v="big">{String(s.n)}</T>
              {s.flame ? <Icon name="flame" size={18} color={t.accent} /> : null}
            </View>
            <T v="label">{s.l}</T>
          </View>
        ))}
      </View>

      <T v="label" style={{ marginTop: 14 }}>Son 20 hafta</T>
      <View accessibilityLabel="Son 20 haftanın çalışma takvimi" style={{ marginTop: 8, height: 7 * 12 + 6 * 3, flexDirection: 'column', flexWrap: 'wrap', gap: 3 }}>
        {cells.map((c, i) => (
          <View key={i} style={{ width: 13, height: 12, borderRadius: 2, backgroundColor: heat[c] }} />
        ))}
      </View>

      <SectionHeader title="Ayarlar" jp="設定" style={{ marginTop: 20 }} />

      <T v="label" style={{ marginTop: 10 }}>Tema</T>
      <View accessibilityRole="radiogroup" accessibilityLabel="Tema" style={{ marginTop: 8, flexDirection: 'row', flexWrap: 'wrap', gap: 8 }}>
        {THEMES.map((th) => {
          const on = th.id === app.theme;
          const preview = resolveTheme(th.id, 0);
          return (
            <Pressable
              key={th.id}
              accessibilityRole="radio"
              accessibilityState={{ selected: on }}
              accessibilityLabel={`${th.name} teması`}
              onPress={() => app.set({ theme: th.id, accent: 0 })}
              style={{ width: '22.5%', gap: 4 }}
            >
              <View style={{ height: 40, borderRadius: 8, backgroundColor: th.bg, borderWidth: on ? 2 : 1, borderColor: on ? t.ink : t.line2, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', paddingHorizontal: 8 }}>
                <T style={{ fontFamily: FONTS.kanji, fontSize: 18, lineHeight: 24, color: th.ink }}>{th.kanji}</T>
                <View style={{ width: 10, height: 10, borderRadius: 5, backgroundColor: preview.accent }} />
              </View>
              <T v="label" tone="ink" style={{ fontFamily: on ? FONTS.sansSemi : FONTS.sansMedium }}>{th.name}</T>
            </Pressable>
          );
        })}
      </View>

      <View style={{ marginTop: 10, borderTopWidth: 1, borderTopColor: t.line, minHeight: 52, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', gap: 8 }}>
        <T>Vurgu rengi</T>
        {def.accents ? (
          <View accessibilityRole="radiogroup" accessibilityLabel="Vurgu rengi" style={{ flexDirection: 'row' }}>
            {def.accents.map(([name, color], i) => {
              const on = app.accent === i;
              return (
                <Pressable key={name} accessibilityRole="radio" accessibilityLabel={name} accessibilityState={{ selected: on }} onPress={() => app.set({ accent: i })} style={{ width: 40, height: 44, alignItems: 'center', justifyContent: 'center' }}>
                  <View style={{ width: on ? 30 : 24, height: on ? 30 : 24, borderRadius: 15, borderWidth: on ? 2 : 0, borderColor: t.ink, alignItems: 'center', justifyContent: 'center' }}>
                    <View style={{ width: 24, height: 24, borderRadius: 12, backgroundColor: color, borderWidth: on ? 2 : 0, borderColor: t.bg }} />
                  </View>
                </Pressable>
              );
            })}
          </View>
        ) : (
          <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
            <T v="meta">{def.accentName}</T>
            <View style={{ width: 20, height: 20, borderRadius: 10, backgroundColor: t.accent }} />
          </View>
        )}
      </View>

      <View style={{ borderTopWidth: 1, borderTopColor: t.line, paddingVertical: 8, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
        <T>Günlük yeni kanji</T>
        <View style={{ width: 150 }}>
          <Segmented label="Günlük yeni kanji" mono value={app.dailyNew} onChange={(v) => app.set({ dailyNew: v })} options={[{ value: 3, label: '3' }, { value: 5, label: '5' }, { value: 10, label: '10' }]} />
        </View>
      </View>

      <Pressable
        accessibilityRole="switch"
        accessibilityState={{ checked: app.furigana }}
        onPress={() => app.set({ furigana: !app.furigana })}
        style={{ borderTopWidth: 1, borderBottomWidth: 1, borderColor: t.line, paddingVertical: 10, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}
      >
        <T>
          <T style={{ fontFamily: FONTS.jp }}>ふりがな</T> göster
        </T>
        <View style={{ width: 44, height: 26, borderRadius: 13, backgroundColor: app.furigana ? t.ink : t.line2, justifyContent: 'center', paddingHorizontal: 3 }}>
          <View style={{ width: 20, height: 20, borderRadius: 10, backgroundColor: t.bg, alignSelf: app.furigana ? 'flex-end' : 'flex-start' }} />
        </View>
      </Pressable>

      <SectionHeader title="Hakkında" jp="出典" style={{ marginTop: 24 }} />
      <View style={{ marginTop: 8, gap: 6 }}>
        <T v="meta">Yazılış sırası verisi: KanjiVG © Ulrich Apel, CC BY-SA 3.0</T>
        <T v="meta">Kanji bilgileri: KANJIDIC © EDRDG, CC BY-SA 4.0 (kanji-data üzerinden)</T>
        <T v="meta">JLPT seviyeleri: Jonathan Waller, JLPT Resources, CC BY</T>
        <T v="meta">Türkçe anlamlar ve örnek cümleler: Kanjidō</T>
        <T v="meta">Seslendirme: cihazın Japonca metin okuma sesi</T>
      </View>
    </Screen>
  );
}
