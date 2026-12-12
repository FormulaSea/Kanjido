import { View } from 'react-native';
import { SvgXml } from 'react-native-svg';
import type { AvatarKind, Tint } from '@/store/app';
import { FONTS } from '@/theme/themes';
import { AVATAR_SVGS } from './avatarSvgs';
import { T } from './T';

export const TINTS: Record<Tint, { name: string; bg: string; ink: string; ring: string }> = {
  washi: { name: 'Washi', bg: '#F3EDE1', ink: '#1E1A15', ring: '#CDC2AD' },
  shu: { name: 'Shu kırmızısı', bg: '#B4471B', ink: '#FCF9F2', ring: '#E9A07E' },
  ai: { name: 'Ai çividi', bg: '#14213A', ink: '#EEF0F6', ring: '#3A4C70' },
  matcha: { name: 'Matcha', bg: '#4F6B1E', ink: '#F8F9F0', ring: '#7E9450' },
  sumi: { name: 'Sumi mürekkebi', bg: '#1E1A15', ink: '#F3EDE1', ring: '#45423D' },
};

export const AVATAR_INFO: Record<Exclude<AvatarKind, 'kanji'>, { short: string; jp: string; name: string; sub: string }> = {
  fuji: { short: 'Fuji', jp: '富士山', name: 'Fuji dağı', sub: '富士山 · Yamanashi / Shizuoka' },
  kyoto: { short: 'Kyoto', jp: '京都', name: 'Kyoto pagodası', sub: '京都 · Kansai' },
  miyajima: { short: 'Miyajima', jp: '宮島', name: 'Miyajima', sub: '宮島 · Hiroshima' },
  hokkaido: { short: 'Furano', jp: '富良野', name: 'Furano', sub: '富良野 · Hokkaido' },
  okinawa: { short: 'Okinawa', jp: '沖縄', name: 'Okinawa kıyısı', sub: '沖縄 · Ryūkyū adaları' },
  tokyo: { short: 'Tokyo', jp: '東京', name: 'Tokyo gecesi', sub: '東京 · Kantō' },
  tsuru: { short: 'Turna', jp: '折鶴', name: 'Origami turna', sub: '折鶴 · orizuru' },
  koi: { short: 'Koi', jp: '鯉', name: 'Koi balığı', sub: '鯉 · koi' },
  daruma: { short: 'Daruma', jp: 'だるま', name: 'Daruma', sub: 'だるま · dilek bebeği' },
  chochin: { short: 'Fener', jp: '提灯', name: 'Chōchin feneri', sub: '提灯 · chōchin' },
  sakura: { short: 'Sakura', jp: '桜', name: 'Sakura dalı', sub: '桜 · sakura' },
  seigaiha: { short: 'Dalga', jp: '青海波', name: 'Seigaiha dalgası', sub: '青海波 · seigaiha' },
};

export function Avatar({ kind, kanji = '道', tint = 'washi', size = 48 }: { kind: AvatarKind; kanji?: string; tint?: Tint; size?: number }) {
  if (kind === 'kanji') {
    const c = TINTS[tint];
    return (
      <View accessibilityRole="image" accessibilityLabel={`Kanji avatarı ${kanji}`} style={{ width: size, height: size, borderRadius: size / 2, backgroundColor: c.bg, alignItems: 'center', justifyContent: 'center' }}>
        <View style={{ position: 'absolute', top: size * 0.07, left: size * 0.07, right: size * 0.07, bottom: size * 0.07, borderRadius: size, borderWidth: 1, borderColor: c.ring }} />
        <T style={{ fontFamily: FONTS.kanji, fontSize: size * 0.5, lineHeight: size * 0.62, color: c.ink }}>{kanji}</T>
      </View>
    );
  }
  return (
    <View accessibilityRole="image" accessibilityLabel={AVATAR_INFO[kind].name} style={{ width: size, height: size, borderRadius: size / 2, overflow: 'hidden' }}>
      <SvgXml xml={AVATAR_SVGS[kind]} width={size} height={size} />
    </View>
  );
}
