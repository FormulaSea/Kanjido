import { useState } from 'react';
import { Pressable, TextInput, View } from 'react-native';
import { router } from 'expo-router';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { useApp, type AvatarKind, type Tint } from '@/store/app';
import { T } from '@/components/T';
import { Avatar, AVATAR_INFO, TINTS } from '@/components/Avatar';
import { Button, Screen, SectionHeader, SubHeader } from '@/components/ui';

const SCENES: AvatarKind[] = ['fuji', 'kyoto', 'miyajima', 'hokkaido', 'okinawa', 'tokyo'];
const CULTURE: AvatarKind[] = ['tsuru', 'koi', 'daruma', 'chochin', 'sakura', 'seigaiha'];
const FAVS = ['道', '夢', '和', '心', '力', '空'];

export default function AvatarPicker() {
  const t = useTheme();
  const saved = useApp((s) => s.avatar);
  const setApp = useApp((s) => s.set);
  const [sel, setSel] = useState(saved);
  const [input, setInput] = useState('');

  const pick = (kind: AvatarKind) => setSel((s) => ({ ...s, kind }));
  const isKanji = sel.kind === 'kanji';
  const info = isKanji ? null : AVATAR_INFO[sel.kind as Exclude<AvatarKind, 'kanji'>];

  const Grid = ({ items }: { items: AvatarKind[] }) => (
    <View style={{ marginTop: 12, flexDirection: 'row', flexWrap: 'wrap', rowGap: 12 }}>
      {items.map((kind) => {
        const on = sel.kind === kind;
        const i = AVATAR_INFO[kind as Exclude<AvatarKind, 'kanji'>];
        return (
          <Pressable key={kind} accessibilityRole="radio" accessibilityState={{ selected: on }} accessibilityLabel={i.name} onPress={() => pick(kind)} style={{ width: '33.33%', alignItems: 'center', gap: 6 }}>
            <View style={{ padding: 3, borderRadius: 50, borderWidth: 2, borderColor: on ? t.ink : 'transparent' }}>
              <Avatar kind={kind} size={80} />
            </View>
            <View style={{ alignItems: 'center' }}>
              <T style={{ fontFamily: FONTS.sansSemi, fontSize: 13 }}>{i.short}</T>
              <T v="jp" tone="muted" style={{ fontSize: 11, lineHeight: 15 }}>{i.jp}</T>
            </View>
          </Pressable>
        );
      })}
    </View>
  );

  return (
    <Screen
      header={<SubHeader close title="Profil fotoğrafı" />}
      footer={
        <View style={{ paddingHorizontal: 16, paddingTop: 12, paddingBottom: 24, borderTopWidth: 1, borderTopColor: t.line }}>
          <Button big label="Kaydet" onPress={() => { setApp({ avatar: sel }); router.back(); }} />
        </View>
      }
    >
      <View style={{ alignItems: 'center', gap: 4, paddingBottom: 8 }}>
        <View style={{ padding: 4, borderRadius: 70, borderWidth: 1, borderStyle: 'dashed', borderColor: t.line2 }}>
          <Avatar kind={sel.kind} kanji={sel.kanji} tint={sel.tint} size={120} />
        </View>
        <T v="sub" style={{ marginTop: 6, fontSize: 20 }}>{isKanji ? `Kanji mührü: ${sel.kanji}` : info!.name}</T>
        <T v="jp" tone="muted" style={{ fontSize: 13 }}>{isKanji ? '好きな漢字' : info!.sub}</T>
      </View>

      <SectionHeader title="Manzaralar" jp="風景" style={{ marginTop: 20 }} />
      <Grid items={SCENES} />
      <SectionHeader title="Kültür" jp="文化" style={{ marginTop: 24 }} />
      <Grid items={CULTURE} />

      <SectionHeader title="Sevdiğin kanji" jp="好きな漢字" style={{ marginTop: 24 }} />
      <View style={{ marginTop: 12, flexDirection: 'row', justifyContent: 'space-between' }}>
        {FAVS.map((k) => {
          const on = isKanji && sel.kanji === k;
          return (
            <Pressable key={k} accessibilityRole="radio" accessibilityState={{ selected: on }} accessibilityLabel={`Kanji avatarı ${k}`} onPress={() => setSel((s) => ({ ...s, kind: 'kanji', kanji: k }))} style={{ padding: 2, borderRadius: 30, borderWidth: 2, borderColor: on ? t.ink : 'transparent' }}>
              <Avatar kind="kanji" kanji={k} tint={sel.tint} size={46} />
            </Pressable>
          );
        })}
      </View>
      <View style={{ marginTop: 14, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
        <T style={{ fontFamily: FONTS.sansMedium }}>Kendi kanjini yaz</T>
        <TextInput
          value={input}
          placeholder="字"
          placeholderTextColor={t.muted}
          accessibilityLabel="Kendi kanjini yaz"
          onChangeText={(v) => {
            const last = Array.from(v).pop() ?? '';
            setInput(last);
            if (last) setSel((s) => ({ ...s, kind: 'kanji', kanji: last }));
          }}
          style={{ width: 64, height: 48, borderWidth: 1, borderColor: t.line2, borderRadius: 8, backgroundColor: t.paper, color: t.ink, textAlign: 'center', fontFamily: FONTS.kanji, fontSize: 26 }}
        />
      </View>
      <View style={{ marginTop: 14, flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between' }}>
        <T style={{ fontFamily: FONTS.sansMedium }}>Mühür rengi</T>
        <View accessibilityRole="radiogroup" accessibilityLabel="Mühür rengi" style={{ flexDirection: 'row' }}>
          {(Object.keys(TINTS) as Tint[]).map((id) => {
            const on = sel.tint === id;
            return (
              <Pressable key={id} accessibilityRole="radio" accessibilityLabel={TINTS[id].name} accessibilityState={{ selected: on }} onPress={() => setSel((s) => ({ ...s, tint: id, kind: 'kanji' }))} style={{ width: 44, height: 44, alignItems: 'center', justifyContent: 'center' }}>
                <View style={{ width: 32, height: 32, borderRadius: 16, borderWidth: on ? 2 : 0, borderColor: t.ink, alignItems: 'center', justifyContent: 'center' }}>
                  <View style={{ width: 26, height: 26, borderRadius: 13, backgroundColor: TINTS[id].bg, borderWidth: 1, borderColor: on ? t.bg : t.line2 }} />
                </View>
              </Pressable>
            );
          })}
        </View>
      </View>
    </Screen>
  );
}
