import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../state.dart';
import '../theme.dart';

class TintInfo {
  const TintInfo(this.name, this.bg, this.ink, this.ring);
  final String name;
  final Color bg, ink, ring;
}

const tints = <String, TintInfo>{
  'washi': TintInfo('Washi', Color(0xFFF3EDE1), Color(0xFF1E1A15), Color(0xFFCDC2AD)),
  'shu': TintInfo('Shu kırmızısı', Color(0xFFB4471B), Color(0xFFFCF9F2), Color(0xFFE9A07E)),
  'ai': TintInfo('Ai çividi', Color(0xFF14213A), Color(0xFFEEF0F6), Color(0xFF3A4C70)),
  'matcha': TintInfo('Matcha', Color(0xFF4F6B1E), Color(0xFFF8F9F0), Color(0xFF7E9450)),
  'sumi': TintInfo('Sumi mürekkebi', Color(0xFF1E1A15), Color(0xFFF3EDE1), Color(0xFF45423D)),
};

class AvatarInfo {
  const AvatarInfo(this.short, this.jp, this.name, this.sub);
  final String short, jp, name, sub;
}

const avatarInfo = <String, AvatarInfo>{
  'fuji': AvatarInfo('Fuji', '富士山', 'Fuji dağı', '富士山 · Yamanashi / Shizuoka'),
  'kyoto': AvatarInfo('Kyoto', '京都', 'Kyoto pagodası', '京都 · Kansai'),
  'miyajima': AvatarInfo('Miyajima', '宮島', 'Miyajima', '宮島 · Hiroshima'),
  'hokkaido': AvatarInfo('Furano', '富良野', 'Furano', '富良野 · Hokkaido'),
  'okinawa': AvatarInfo('Okinawa', '沖縄', 'Okinawa kıyısı', '沖縄 · Ryūkyū adaları'),
  'tokyo': AvatarInfo('Tokyo', '東京', 'Tokyo gecesi', '東京 · Kantō'),
  'tsuru': AvatarInfo('Turna', '折鶴', 'Origami turna', '折鶴 · orizuru'),
  'koi': AvatarInfo('Koi', '鯉', 'Koi balığı', '鯉 · koi'),
  'daruma': AvatarInfo('Daruma', 'だるま', 'Daruma', 'だるま · dilek bebeği'),
  'chochin': AvatarInfo('Fener', '提灯', 'Chōchin feneri', '提灯 · chōchin'),
  'sakura': AvatarInfo('Sakura', '桜', 'Sakura dalı', '桜 · sakura'),
  'seigaiha': AvatarInfo('Dalga', '青海波', 'Seigaiha dalgası', '青海波 · seigaiha'),
};

class AvatarView extends StatelessWidget {
  const AvatarView({super.key, required this.avatar, this.size = 48});
  final Avatar avatar;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (avatar.kind == 'kanji') {
      final c = tints[avatar.tint] ?? tints['washi']!;
      return Semantics(
        label: 'Kanji avatarı ${avatar.kanji}',
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: c.bg, shape: BoxShape.circle),
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(size * 0.07),
                child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.ring))),
              ),
            ),
            Text(avatar.kanji, style: TextStyle(fontFamily: F.kanji, fontWeight: FontWeight.w600, fontSize: size * 0.5, height: 1.1, color: c.ink)),
          ]),
        ),
      );
    }
    return Semantics(
      label: avatarInfo[avatar.kind]?.name ?? 'Profil resmi',
      child: ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(children: [
            SvgPicture.asset('assets/avatars/${avatar.kind}.svg', width: size, height: size),
            if (avatar.kind == 'chochin')
              Positioned.fill(
                child: Align(
                  alignment: const Alignment(0, 0.08),
                  child: Text('祭', style: TextStyle(fontFamily: F.mincho, fontWeight: FontWeight.w600, fontSize: size * 0.17, color: const Color(0xFFFCF9F2))),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
