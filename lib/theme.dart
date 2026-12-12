import 'package:flutter/material.dart';

/// Tek bir temanın tüm renkleri (General Academic belirteçleri + Japon temaları).
class Palette {
  const Palette({
    required this.id,
    required this.name,
    required this.kanji,
    required this.dark,
    required this.bg,
    required this.surface2,
    required this.paper,
    required this.line,
    required this.line2,
    required this.ink,
    required this.ink2,
    required this.muted,
    required this.sl,
    required this.onPrimary,
    required this.heat1,
    this.fixedAccent,
    this.accentName,
    this.accents = const [],
  });

  final String id, name, kanji;
  final bool dark;
  final Color bg, surface2, paper, line, line2, ink, ink2, muted, sl, onPrimary, heat1;
  final Color? fixedAccent;
  final String? accentName;
  final List<(String, Color)> accents;

  Color get ok => dark ? const Color(0xFF6FCB91) : const Color(0xFF2F6E3F);
  Color get okSoft => dark ? const Color(0xFF17291E) : const Color(0xFFE3EBDA);
  Color get warn => dark ? const Color(0xFFE7B24E) : const Color(0xFF93530A);
  Color get warnSoft => dark ? const Color(0xFF2D2413) : const Color(0xFFF2E3C8);
  Color get bad => dark ? const Color(0xFFF28A7E) : const Color(0xFFA6301F);
  Color get badSoft => dark ? const Color(0xFF321B18) : const Color(0xFFF2DED6);
}

/// Seçili vurgu rengiyle çözülmüş tema.
class Kt {
  Kt(this.p, int accentIndex) : accent = p.fixedAccent ?? p.accents[_safe(accentIndex, p.accents.length)].$2;
  static int _safe(int i, int len) => i < 0 ? 0 : (i >= len ? len - 1 : i);
  final Palette p;
  final Color accent;
  Color get accentSoft => Color.lerp(p.bg, accent, 0.14)!;
  Color get brandFold => p.dark ? accent : Color.lerp(accent, Colors.white, 0.3)!;
}

const _light = [
  ('Kil', Color(0xFFC4410C)),
  ('Kızıl', Color(0xFFB4233C)),
  ('Mavi', Color(0xFF2456C7)),
  ('Mor', Color(0xFF6B3FC2)),
  ('Camgöbeği', Color(0xFF0E7480)),
  ('Kehribar', Color(0xFF8A5A00)),
];
const _ivory = [
  ('Kil', Color(0xFFB4471B)),
  ('Kızıl', Color(0xFFA3263A)),
  ('Mavi', Color(0xFF245BB8)),
  ('Mor', Color(0xFF663DB0)),
  ('Camgöbeği', Color(0xFF0B6B75)),
  ('Kehribar', Color(0xFF7E5300)),
];
const _night = [
  ('Kor', Color(0xFFF0894A)),
  ('Gül', Color(0xFFFF8FA3)),
  ('Gök', Color(0xFF7FA8FF)),
  ('Leylak', Color(0xFFB9A0FF)),
  ('Nane', Color(0xFF4CC9C0)),
  ('Altın', Color(0xFFE8C25A)),
];

const themes = <Palette>[
  Palette(
    id: 'light', name: 'Açık', kanji: '白', dark: false,
    bg: Color(0xFFFAF9F7), surface2: Color(0xFFF0EEE9), paper: Color(0xFFFFFFFF), line: Color(0xFFE7E4DD), line2: Color(0xFFD4D0C7),
    ink: Color(0xFF141414), ink2: Color(0xFF34322E), muted: Color(0xFF6A665E), sl: Color(0xFF57534C), onPrimary: Color(0xFFFAF9F7), heat1: Color(0xFFB5AFA4),
    accents: _light,
  ),
  Palette(
    id: 'ivory', name: 'Fildişi', kanji: '紙', dark: false,
    bg: Color(0xFFF3EDE1), surface2: Color(0xFFE9E1D1), paper: Color(0xFFFCF9F2), line: Color(0xFFE1D8C6), line2: Color(0xFFCDC2AD),
    ink: Color(0xFF1E1A15), ink2: Color(0xFF3A342B), muted: Color(0xFF655C4E), sl: Color(0xFF5A5245), onPrimary: Color(0xFFF3EDE1), heat1: Color(0xFFA99C86),
    accents: _ivory,
  ),
  Palette(
    id: 'night', name: 'Gece', kanji: '夜', dark: true,
    bg: Color(0xFF111110), surface2: Color(0xFF1D1C1A), paper: Color(0xFF191917), line: Color(0xFF2A2926), line2: Color(0xFF3B3934),
    ink: Color(0xFFF1EEE8), ink2: Color(0xFFD5D1C8), muted: Color(0xFFA19C92), sl: Color(0xFFBDB7AC), onPrimary: Color(0xFF111110), heat1: Color(0xFF5E5A52),
    accents: _night,
  ),
  Palette(
    id: 'sakura', name: 'Sakura', kanji: '桜', dark: false, fixedAccent: Color(0xFFB03A5B), accentName: 'sakura pembesi',
    bg: Color(0xFFF7ECEC), surface2: Color(0xFFEEDCDD), paper: Color(0xFFFDF7F6), line: Color(0xFFE8D3D4), line2: Color(0xFFD6B9BB),
    ink: Color(0xFF2A1A1E), ink2: Color(0xFF4A3339), muted: Color(0xFF6E5459), sl: Color(0xFF634A50), onPrimary: Color(0xFFF7ECEC), heat1: Color(0xFFC9A0A9),
  ),
  Palette(
    id: 'matcha', name: 'Matcha', kanji: '茶', dark: false, fixedAccent: Color(0xFF4F6B1E), accentName: 'matcha yeşili',
    bg: Color(0xFFEEF0E2), surface2: Color(0xFFE1E5CF), paper: Color(0xFFF8F9F0), line: Color(0xFFD9DEC4), line2: Color(0xFFC2C9A6),
    ink: Color(0xFF1D2415), ink2: Color(0xFF3A4430), muted: Color(0xFF59614A), sl: Color(0xFF4F573F), onPrimary: Color(0xFFEEF0E2), heat1: Color(0xFFA5B183),
  ),
  Palette(
    id: 'aizome', name: 'Aizome', kanji: '藍', dark: true, fixedAccent: Color(0xFFE8A15B), accentName: 'kaki turuncusu',
    bg: Color(0xFF14213A), surface2: Color(0xFF1E2D4A), paper: Color(0xFF1A2842), line: Color(0xFF2A3A5A), line2: Color(0xFF3A4C70),
    ink: Color(0xFFEEF0F6), ink2: Color(0xFFD3D9E6), muted: Color(0xFFA9B3C8), sl: Color(0xFFBCC4D6), onPrimary: Color(0xFF14213A), heat1: Color(0xFF4A5E85),
  ),
  Palette(
    id: 'sumi', name: 'Sumi', kanji: '墨', dark: true, fixedAccent: Color(0xFFE8604F), accentName: 'shu kırmızısı',
    bg: Color(0xFF161514), surface2: Color(0xFF23211F), paper: Color(0xFF1C1B19), line: Color(0xFF2E2C29), line2: Color(0xFF45423D),
    ink: Color(0xFFEDE8DF), ink2: Color(0xFFD2CCC1), muted: Color(0xFFA59E92), sl: Color(0xFFBEB7AB), onPrimary: Color(0xFF161514), heat1: Color(0xFF57524B),
  ),
  Palette(
    id: 'momiji', name: 'Momiji', kanji: '紅', dark: false, fixedAccent: Color(0xFFA3261E), accentName: 'momiji kızılı',
    bg: Color(0xFFF6E7DC), surface2: Color(0xFFEDD7C8), paper: Color(0xFFFDF6F0), line: Color(0xFFE7D1C1), line2: Color(0xFFD4B7A2),
    ink: Color(0xFF2A1710), ink2: Color(0xFF4A3127), muted: Color(0xFF6E4F40), sl: Color(0xFF634638), onPrimary: Color(0xFFF6E7DC), heat1: Color(0xFFC9A38C),
  ),
];

Palette paletteById(String id) => themes.firstWhere((t) => t.id == id, orElse: () => themes[1]);

/// Yazı tipi aileleri.
class F {
  static const sans = 'Inter';
  static const display = 'InterTight';
  static const mono = 'JetBrainsMono';
  static const serif = 'SourceSerif4';
  static const kanji = 'KleeOne';
  static const jp = 'BIZUDPGothic';
  static const mincho = 'NotoSerifJP';
  static const fallback = ['BIZUDPGothic', 'KleeOne'];
}

/// Tasarımdaki metin stilleri.
class S {
  static TextStyle page(Color c) => TextStyle(fontFamily: F.display, fontWeight: FontWeight.w500, fontSize: 26, height: 1.08, letterSpacing: -0.65, color: c, fontFamilyFallback: F.fallback);
  static TextStyle big(Color c) => TextStyle(fontFamily: F.display, fontWeight: FontWeight.w500, fontSize: 28, height: 1.15, letterSpacing: -0.56, color: c, fontFamilyFallback: F.fallback);
  static TextStyle section(Color c) => TextStyle(fontFamily: F.display, fontWeight: FontWeight.w500, fontSize: 22, height: 1.2, letterSpacing: -0.33, color: c);
  static TextStyle sub(Color c) => TextStyle(fontFamily: F.display, fontWeight: FontWeight.w500, fontSize: 18, height: 1.3, letterSpacing: -0.18, color: c);
  static TextStyle body(Color c) => TextStyle(fontFamily: F.sans, fontSize: 13.5, height: 1.45, color: c, fontFamilyFallback: F.fallback);
  static TextStyle strong(Color c) => TextStyle(fontFamily: F.sans, fontWeight: FontWeight.w600, fontSize: 13.5, height: 1.45, color: c, fontFamilyFallback: F.fallback);
  static TextStyle meta(Color c) => TextStyle(fontFamily: F.sans, fontWeight: FontWeight.w500, fontSize: 13, height: 1.45, color: c, fontFamilyFallback: F.fallback);
  static TextStyle label(Color c) => TextStyle(fontFamily: F.sans, fontWeight: FontWeight.w500, fontSize: 12, height: 1.4, color: c, fontFamilyFallback: F.fallback);
  static TextStyle nav(Color c, bool on) => TextStyle(fontFamily: F.sans, fontWeight: on ? FontWeight.w600 : FontWeight.w500, fontSize: 11, height: 1.15, color: c);
  static TextStyle kicker(Color c) => TextStyle(fontFamily: F.mono, fontWeight: FontWeight.w500, fontSize: 12, height: 1.4, letterSpacing: 0.48, color: c);
  static TextStyle mono(Color c, {double size = 12, bool bold = false}) =>
      TextStyle(fontFamily: F.mono, fontWeight: bold ? FontWeight.w600 : FontWeight.w500, fontSize: size, height: 1.4, color: c);
  static TextStyle serif(Color c) => TextStyle(fontFamily: F.serif, fontSize: 17, height: 1.6, color: c);
  static TextStyle serifItalic(Color c) => TextStyle(fontFamily: F.serif, fontStyle: FontStyle.italic, fontSize: 14.5, height: 1.45, color: c);
  static TextStyle jp(Color c, {double size = 15, bool bold = false}) =>
      TextStyle(fontFamily: F.jp, fontWeight: bold ? FontWeight.w700 : FontWeight.w400, fontSize: size, height: 1.45, color: c);
  static TextStyle kanji(Color c, double size) => TextStyle(fontFamily: F.kanji, fontWeight: FontWeight.w600, fontSize: size, height: 1.25, color: c);
  static TextStyle mincho(Color c, {double size = 12}) => TextStyle(fontFamily: F.mincho, fontWeight: FontWeight.w600, fontSize: size, height: 1.3, color: c);
}
