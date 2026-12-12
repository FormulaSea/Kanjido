import { useMemo, useState } from 'react';
import { Pressable, View } from 'react-native';
import { router, useLocalSearchParams } from 'expo-router';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { useApp } from '@/store/app';
import { buildQuiz } from '@/data';
import { T } from '@/components/T';
import { Icon } from '@/components/Icon';
import { Ruby } from '@/components/Ruby';
import { Button, Card, Screen, SubHeader } from '@/components/ui';

const LETTERS = ['A', 'B', 'C', 'D'];

export default function Quiz() {
  const t = useTheme();
  const { level: lvParam } = useLocalSearchParams<{ level?: string }>();
  const myLevel = useApp((s) => s.level);
  const session = useApp((s) => s.session);
  const completeStep = useApp((s) => s.completeStep);
  const touchDay = useApp((s) => s.touchDay);
  const level = Number(lvParam ?? myLevel);
  const questions = useMemo(() => buildQuiz(level, 10), [level]);
  const [i, setI] = useState(0);
  const [picked, setPicked] = useState<string | null>(null);
  const [score, setScore] = useState(0);
  const q = questions[i];
  const finished = i >= questions.length;

  const finish = () => {
    touchDay();
    if (session.date) completeStep(3);
    router.back();
  };

  if (finished || !q) {
    return (
      <Screen header={<SubHeader close title={`N${level} testi`} />}>
        <View style={{ marginTop: 48, alignItems: 'center', gap: 12 }}>
          <T style={{ fontFamily: FONTS.mincho, fontSize: 48, lineHeight: 60, color: t.accent }}>{score >= questions.length * 0.8 ? '合格' : '練習'}</T>
          <T v="big">{`${score} / ${questions.length}`}</T>
          <T v="meta">{score >= questions.length * 0.8 ? 'Geçtin' : 'Biraz daha çalışalım'}</T>
          <Button big label="Bitir" style={{ alignSelf: 'stretch', marginTop: 16 }} onPress={finish} />
        </View>
      </Screen>
    );
  }

  const answered = picked !== null;
  const correct = picked === q.answer;
  const choose = (o: string) => {
    if (answered) return;
    setPicked(o);
    if (o === q.answer) setScore((s) => s + 1);
  };

  return (
    <Screen
      header={
        <>
          <SubHeader close title={`N${level} testi`} right={<T v="mono">{`${i + 1} / ${questions.length}`}</T>} onBack={finish} />
          <View style={{ height: 2, backgroundColor: t.line }}>
            <View style={{ width: `${((i + 1) / questions.length) * 100}%`, height: 2, backgroundColor: t.ink }} />
          </View>
        </>
      }
    >
      <View style={{ paddingTop: 16 }}>
        <T v="monoStrong" tone="accent">
          {`S${i + 1} `}
          <T v="kicker">{q.type === 'reading' ? '· Okunuş' : '· Kanji seçimi'}</T>
        </T>

        <Card style={{ marginTop: 10, paddingHorizontal: 18 }}>
          <T v="serif">{q.type === 'reading' ? 'Altı çizili kelime nasıl okunur?' : 'Boşluğa hangi kanji gelmeli?'}</T>
          <View style={{ marginTop: 10 }}>
            {q.type === 'reading' ? (
              <Ruby segments={q.sentence.s} size={23} furigana={false} underline={q.target} />
            ) : (
              <Ruby
                segments={q.sentence.s}
                size={23}
                furigana={false}
                blank={q.target}
                blankFill={answered ? q.answer : undefined}
                blankColor={answered ? t.ok : undefined}
              />
            )}
          </View>
          <T v="serifItalic" tone="ink2" style={{ marginTop: 4 }}>{q.sentence.tr}</T>
        </Card>

        <View accessibilityRole="radiogroup" accessibilityLabel="Seçenekler" style={q.type === 'kanji' ? { marginTop: 16, flexDirection: 'row', flexWrap: 'wrap', gap: 8 } : { marginTop: 16, gap: 8 }}>
          {q.options.map((o, j) => {
            const isRight = answered && o === q.answer;
            const isWrong = answered && o === picked && !isRight;
            const border = isRight ? t.ok : isWrong ? t.bad : t.line2;
            const bg = isRight ? t.okSoft : isWrong ? t.badSoft : t.paper;
            const letterColor = isRight ? t.ok : isWrong ? t.bad : t.accent;
            return (
              <Pressable
                key={o}
                accessibilityRole="radio"
                accessibilityState={{ selected: picked === o }}
                accessibilityLabel={`${LETTERS[j]}: ${o}${isRight ? ', doğru cevap' : isWrong ? ', yanlış' : ''}`}
                onPress={() => choose(o)}
                style={
                  q.type === 'kanji'
                    ? { width: '48.5%', height: 88, borderWidth: 1, borderColor: border, backgroundColor: bg, borderRadius: 10, alignItems: 'center', justifyContent: 'center' }
                    : { height: 54, borderWidth: 1, borderColor: border, backgroundColor: bg, borderRadius: 8, flexDirection: 'row', alignItems: 'center', gap: 14, paddingHorizontal: 16 }
                }
              >
                <T style={[{ fontFamily: FONTS.monoSemi, fontSize: 13, color: letterColor }, q.type === 'kanji' ? { position: 'absolute', top: 8, left: 10 } : null]}>{LETTERS[j]}</T>
                {q.type === 'kanji' ? (
                  <T style={{ fontFamily: FONTS.kanji, fontSize: 44, lineHeight: 54 }}>{o}</T>
                ) : (
                  <T style={{ flex: 1, fontFamily: isRight ? FONTS.jpBold : FONTS.jp, fontSize: 18, lineHeight: 24 }}>{o}</T>
                )}
                {isRight ? (
                  <View style={q.type === 'kanji' ? { position: 'absolute', top: 8, right: 8 } : undefined}>
                    <Icon name="check" color={t.ok} strokeWidth={2} />
                  </View>
                ) : null}
                {isWrong ? (
                  <View style={q.type === 'kanji' ? { position: 'absolute', top: 8, right: 8 } : undefined}>
                    <Icon name="x" color={t.bad} strokeWidth={2} />
                  </View>
                ) : null}
              </Pressable>
            );
          })}
        </View>

        {answered ? (
          <View style={{ marginTop: 16, borderTopWidth: 1, borderTopColor: t.line, paddingTop: 12, gap: 6 }}>
            <T v="strong" tone={correct ? 'ok' : 'bad'}>{correct ? 'Doğru.' : `Doğru cevap: ${q.answer}`}</T>
            {q.type === 'kanji'
              ? q.notes.map((n) => (
                  <View key={n.c} style={{ flexDirection: 'row', alignItems: 'baseline', gap: 10 }}>
                    <T style={{ fontFamily: FONTS.kanji, fontSize: 18, width: 22, color: n.c === q.answer ? t.ok : t.ink }}>{n.c}</T>
                    <T v="jp" tone="muted" style={{ fontSize: 13, width: 92 }} numberOfLines={1}>{n.r}</T>
                    <T style={{ flex: 1 }} numberOfLines={1}>{n.m}</T>
                  </View>
                ))
              : null}
          </View>
        ) : null}

        <Button
          big
          label={i < questions.length - 1 ? 'Sonraki soru' : 'Sonucu gör'}
          style={{ marginTop: 20, opacity: answered ? 1 : 0.4 }}
          onPress={() => {
            if (!answered) return;
            setPicked(null);
            setI(i + 1);
          }}
        />
        <Button kind="link" label="Testi bitir" style={{ alignSelf: 'center', marginTop: 4 }} onPress={finish} />
      </View>
    </Screen>
  );
}
