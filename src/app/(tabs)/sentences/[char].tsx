import { Pressable, View } from 'react-native';
import { useLocalSearchParams } from 'expo-router';
import * as Speech from 'expo-speech';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { useApp } from '@/store/app';
import { getKanji, plainText, sentencesFor } from '@/data';
import { T } from '@/components/T';
import { Card, IconButton, Screen, SubHeader } from '@/components/ui';
import { Ruby } from '@/components/Ruby';

export default function Sentences() {
  const t = useTheme();
  const { char } = useLocalSearchParams<{ char: string }>();
  const furigana = useApp((s) => s.furigana);
  const setApp = useApp((s) => s.set);
  const k = getKanji(char);
  const list = sentencesFor(char);

  return (
    <Screen
      header={
        <SubHeader
          title="Örnek cümleler"
          right={
            <Pressable
              accessibilityRole="switch"
              accessibilityState={{ checked: furigana }}
              accessibilityLabel="Furigana"
              onPress={() => setApp({ furigana: !furigana })}
              style={{ height: 32, paddingHorizontal: 12, borderRadius: 8, justifyContent: 'center', backgroundColor: furigana ? t.ink : 'transparent', borderWidth: furigana ? 0 : 1, borderColor: t.line2 }}
            >
              <T style={{ fontFamily: FONTS.jpBold, fontSize: 13, color: furigana ? t.onPrimary : t.ink }}>ふりがな</T>
            </Pressable>
          }
        />
      }
    >
      <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12, paddingBottom: 12 }}>
        <View style={{ width: 44, height: 44, borderWidth: 1, borderColor: t.line2, borderRadius: 8, backgroundColor: t.paper, alignItems: 'center', justifyContent: 'center' }}>
          <T style={{ fontFamily: FONTS.kanji, fontSize: 26, lineHeight: 32 }}>{char}</T>
        </View>
        <T v="strong">{`${char} geçen ${list.length} cümle`}</T>
      </View>

      <View style={{ gap: 10 }}>
        {list.map((s) => (
          <Card key={s.id} padding={0} style={{ flexDirection: 'row', paddingVertical: 12, paddingLeft: 16, paddingRight: 4 }}>
            <View style={{ flex: 1, gap: 2 }}>
              <Ruby segments={s.s} highlight={k?.c} furigana={furigana} />
              <T v="serifItalic">{s.tr}</T>
              <T v="label" style={{ fontFamily: FONTS.jp }}>{s.k.join(' · ')}</T>
            </View>
            <IconButton icon="volume" label="Cümleyi dinle" color={t.sl} onPress={() => Speech.speak(plainText(s), { language: 'ja-JP', rate: 0.9 })} />
          </Card>
        ))}
      </View>
    </Screen>
  );
}
