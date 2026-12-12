import type { ReactNode } from 'react';
import { Pressable, ScrollView, StyleSheet, View, type StyleProp, type ViewStyle } from 'react-native';
import { router } from 'expo-router';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { StatusBar } from 'expo-status-bar';
import Svg, { Path } from 'react-native-svg';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { useApp } from '@/store/app';
import { T } from './T';
import { Icon, type IconName } from './Icon';
import { Avatar } from './Avatar';

/** Tek zemin üzerinde kaydırılabilir sayfa. */
export function Screen({ children, header, scroll = true, footer, pad = 16 }: { children: ReactNode; header?: ReactNode; scroll?: boolean; footer?: ReactNode; pad?: number }) {
  const t = useTheme();
  const insets = useSafeAreaInsets();
  return (
    <View style={{ flex: 1, backgroundColor: t.bg, paddingTop: insets.top }}>
      <StatusBar style={t.dark ? 'light' : 'dark'} />
      {header}
      {scroll ? (
        <ScrollView contentContainerStyle={{ paddingHorizontal: pad, paddingTop: 4, paddingBottom: 24 }} showsVerticalScrollIndicator={false}>
          {children}
        </ScrollView>
      ) : (
        <View style={{ flex: 1, paddingHorizontal: pad, paddingTop: 4 }}>{children}</View>
      )}
      {footer}
    </View>
  );
}

/** Mühür biçimli logo: ink kare, 道, sağ üstte kıvrım. */
export function Logo() {
  const t = useTheme();
  return (
    <View style={{ width: 28, height: 28, borderRadius: 6, backgroundColor: t.ink, alignItems: 'center', justifyContent: 'center', overflow: 'hidden' }}>
      <T v="mincho" style={{ fontSize: 16, lineHeight: 20, color: t.onPrimary }}>道</T>
      <View style={{ position: 'absolute', top: 0, right: 0, width: 0, height: 0, borderTopWidth: 9, borderLeftWidth: 9, borderTopColor: t.brandFold, borderLeftColor: 'transparent' }} />
    </View>
  );
}

export function IconButton({ icon, label, onPress, color, size = 20 }: { icon: IconName; label: string; onPress?: () => void; color?: string; size?: number }) {
  const t = useTheme();
  return (
    <Pressable accessibilityRole="button" accessibilityLabel={label} onPress={onPress} hitSlop={4} style={({ pressed }) => [styles.iconBtn, pressed && { backgroundColor: t.surface2 }]}>
      <Icon name={icon} size={size} color={color ?? t.ink} />
    </Pressable>
  );
}

export function AppHeader() {
  const avatar = useApp((s) => s.avatar);
  return (
    <View style={styles.header}>
      <Logo />
      <View style={{ flex: 1, flexDirection: 'row', alignItems: 'baseline', gap: 6 }}>
        <T style={{ fontFamily: FONTS.displaySemi, fontSize: 18, lineHeight: 22, letterSpacing: -0.54 }}>Kanjidō</T>
        <T v="mincho" style={{ letterSpacing: 1.2 }}>漢字道</T>
      </View>
      <Pressable accessibilityRole="button" accessibilityLabel="Profil" onPress={() => router.push('/profile')} style={styles.iconBtn}>
        <Avatar kind={avatar.kind} kanji={avatar.kanji} tint={avatar.tint} size={30} />
      </Pressable>
    </View>
  );
}

export function SubHeader({ title, right, close, onBack }: { title: string; right?: ReactNode; close?: boolean; onBack?: () => void }) {
  return (
    <View style={[styles.header, { paddingLeft: 4, gap: 4 }]}>
      <IconButton icon={close ? 'close' : 'chevronLeft'} size={close ? 20 : 22} label={close ? 'Kapat' : 'Geri'} onPress={onBack ?? (() => (router.canGoBack() ? router.back() : router.replace('/')))} />
      <T v="sub" style={{ flex: 1 }}>{title}</T>
      {right}
    </View>
  );
}

/** Bölüm başlığı: üstte 1px ink çizgi, başlık ve Japonca etiket. */
export function SectionHeader({ title, jp, style }: { title: string; jp?: string; style?: StyleProp<ViewStyle> }) {
  const t = useTheme();
  return (
    <View style={[{ borderTopWidth: 1, borderTopColor: t.ink, paddingTop: 14, flexDirection: 'row', alignItems: 'baseline', justifyContent: 'space-between' }, style]}>
      <T v="section" accessibilityRole="header">{title}</T>
      {jp ? <T v="mincho">{jp}</T> : null}
    </View>
  );
}

export function PageTitle({ over, title, vertical, right }: { over?: string; title: string; vertical?: string; right?: ReactNode }) {
  const t = useTheme();
  return (
    <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12 }}>
      <View style={{ flex: 1 }}>
        {over ? <T v="label" style={{ marginBottom: 6 }}>{over}</T> : null}
        <T v="page" accessibilityRole="header">{title}</T>
      </View>
      {right}
      {vertical ? <VerticalText text={vertical} color={t.muted} line={t.line} /> : null}
    </View>
  );
}

/** Dikey (tategaki) yazı: karakterleri alt alta dizer. */
export function VerticalText({ text, color, line }: { text: string; color: string; line: string }) {
  return (
    <View accessibilityElementsHidden importantForAccessibility="no-hide-descendants" style={{ borderLeftWidth: 1, borderLeftColor: line, paddingLeft: 8, alignItems: 'center' }}>
      {[...text].map((c, i) => (
        <T key={i} v="mincho" style={{ color, fontSize: 12, lineHeight: 15 }}>{c}</T>
      ))}
    </View>
  );
}

export function Button({ label, onPress, kind = 'primary', icon, style, big }: { label: string; onPress?: () => void; kind?: 'primary' | 'outline' | 'link'; icon?: IconName; style?: StyleProp<ViewStyle>; big?: boolean }) {
  const t = useTheme();
  if (kind === 'link') {
    return (
      <Pressable accessibilityRole="link" onPress={onPress} style={[{ minHeight: 44, justifyContent: 'center' }, style]}>
        <T v="strong" style={{ fontFamily: FONTS.sansMedium, textDecorationLine: 'underline', textDecorationColor: t.line2 }}>{label}</T>
      </Pressable>
    );
  }
  const primary = kind === 'primary';
  return (
    <Pressable
      accessibilityRole="button"
      onPress={onPress}
      style={({ pressed }) => [
        {
          height: big ? 52 : 44,
          paddingHorizontal: 18,
          borderRadius: big ? 10 : 8,
          backgroundColor: primary ? (pressed ? t.ink2 : t.ink) : pressed ? t.surface2 : 'transparent',
          borderWidth: primary ? 0 : 1,
          borderColor: t.line2,
          flexDirection: 'row',
          alignItems: 'center',
          justifyContent: 'center',
          gap: 8,
        },
        style,
      ]}
    >
      {icon ? <Icon name={icon} size={16} color={primary ? t.onPrimary : t.ink} /> : null}
      <T v="body" style={{ fontFamily: FONTS.sansMedium, fontSize: big ? 16 : 15, color: primary ? t.onPrimary : t.ink }}>{label}</T>
    </Pressable>
  );
}

export function Segmented<V extends string | number>({ options, value, onChange, mono, label }: { options: { value: V; label: string }[]; value: V; onChange: (v: V) => void; mono?: boolean; label: string }) {
  const t = useTheme();
  return (
    <View accessibilityRole="radiogroup" accessibilityLabel={label} style={{ backgroundColor: t.surface2, borderRadius: 10, padding: 2, flexDirection: 'row', gap: 2 }}>
      {options.map((o) => {
        const on = o.value === value;
        return (
          <Pressable
            key={String(o.value)}
            accessibilityRole="radio"
            accessibilityState={{ selected: on }}
            onPress={() => onChange(o.value)}
            style={{ flex: 1, minWidth: 44, height: 36, borderRadius: 8, alignItems: 'center', justifyContent: 'center', backgroundColor: on ? t.ink : 'transparent' }}
          >
            <T v={mono ? 'mono' : 'body'} style={{ fontFamily: mono ? FONTS.monoSemi : on ? FONTS.sansSemi : FONTS.sansMedium, color: on ? t.onPrimary : t.ink2 }}>{o.label}</T>
          </Pressable>
        );
      })}
    </View>
  );
}

/** Seri mührü: hafif eğik, vurgu renginde kenarlıklı kare, dikey kanji rakamı + 日. */
export function Hanko({ days }: { days: number }) {
  const t = useTheme();
  const kanjiNum = toKanjiNumber(days);
  const chars = [...(kanjiNum + '日')];
  return (
    <View accessibilityRole="image" accessibilityLabel={`${days} günlük seri`} style={{ width: 40, minHeight: 46, borderWidth: 2, borderColor: t.accent, borderRadius: 5, transform: [{ rotate: '-4deg' }], alignItems: 'center', justifyContent: 'center', paddingVertical: 4 }}>
      {chars.map((c, i) => (
        <T key={i} v="mincho" style={{ color: t.accent, fontSize: chars.length > 3 ? 11 : 15, lineHeight: chars.length > 3 ? 13 : 17 }}>{c}</T>
      ))}
    </View>
  );
}

export function toKanjiNumber(n: number): string {
  const d = ['〇', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
  if (n <= 0) return '〇';
  if (n < 10) return d[n];
  if (n < 100) {
    const tens = Math.floor(n / 10);
    const ones = n % 10;
    return (tens > 1 ? d[tens] : '') + '十' + (ones ? d[ones] : '');
  }
  return String(n);
}

/** Küçük dekoratif fırça izi (anlamın altında). */
export function BrushStroke({ color, width = 140 }: { color: string; width?: number }) {
  return (
    <Svg width={width} height={16} viewBox="0 0 150 20" style={{ position: 'absolute', left: -4, bottom: -4 }}>
      <Path d="M2 12 C40 5 100 3 148 7 C118 11 62 14 6 18 C3 17 1 15 2 12 Z" fill={color} />
    </Svg>
  );
}

export function Kicker({ children }: { children: string }) {
  return <T v="kicker">{children}</T>;
}

export function Card({ children, style, padding = 16 }: { children: ReactNode; style?: StyleProp<ViewStyle>; padding?: number }) {
  const t = useTheme();
  return <View style={[{ backgroundColor: t.paper, borderWidth: 1, borderColor: t.line, borderRadius: 10, padding }, style]}>{children}</View>;
}

export function Dot({ color, hollow }: { color: string; hollow?: boolean }) {
  return <View style={{ width: 7, height: 7, borderRadius: 4, backgroundColor: hollow ? 'transparent' : color, borderWidth: hollow ? 1 : 0, borderColor: color }} />;
}

const styles = StyleSheet.create({
  header: { height: 56, flexDirection: 'row', alignItems: 'center', gap: 10, paddingHorizontal: 16 },
  iconBtn: { width: 44, height: 44, borderRadius: 8, alignItems: 'center', justifyContent: 'center' },
});
