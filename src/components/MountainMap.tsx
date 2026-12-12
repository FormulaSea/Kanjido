import { useMemo } from 'react';
import { useWindowDimensions } from 'react-native';
import { SvgXml } from 'react-native-svg';
import type { Theme } from '@/theme/themes';

const STATIONS = [
  { lv: 5, x: 64, y: 198, lx: 72, ly: 205 },
  { lv: 4, x: 118, y: 166, lx: 88, ly: 152 },
  { lv: 3, x: 150, y: 128, lx: 120, ly: 113 },
  { lv: 2, x: 174, y: 92, lx: 144, ly: 77 },
  { lv: 1, x: 190, y: 48, lx: 198, ly: 30 },
];
const SEGMENTS = [
  'M64 198 C92 190 108 180 118 166',
  'M118 166 C128 152 158 146 150 128',
  'M150 128 C142 112 168 106 174 92',
  'M174 92 C180 78 186 62 190 48',
];
const SEG_LEN = [74, 50, 42, 46];

function buildXml(t: Theme, level: number, pct: number) {
  const idx = STATIONS.findIndex((s) => s.lv === level);
  const solid = SEGMENTS.map((d, i) => {
    if (i < idx) return `<path d="${d}" fill="none" stroke="${t.accent}" stroke-width="2.4" stroke-linecap="round"/>`;
    if (i === idx && pct > 0)
      return `<path d="${d}" fill="none" stroke="${t.accent}" stroke-width="2.4" stroke-linecap="round" stroke-dasharray="${(SEG_LEN[i] * pct).toFixed(1)} 400"/>`;
    return '';
  }).join('');
  const stations = STATIONS.map((s, i) => {
    const current = i === idx;
    const passed = i < idx;
    const dot = current
      ? `<circle cx="${s.x}" cy="${s.y}" r="11" fill="${t.accent}" opacity="0.25"/><circle cx="${s.x}" cy="${s.y}" r="6.5" fill="${t.accent}"/>`
      : `<circle cx="${s.x}" cy="${s.y}" r="5" fill="${passed ? t.accent : t.paper}" stroke="${passed ? t.accent : t.ink}" stroke-width="1.4"/>`;
    return `${dot}<rect x="${s.lx}" y="${s.ly}" width="24" height="14" rx="3" fill="${t.paper}"/><text x="${s.lx + 5}" y="${s.ly + 10}" fill="${current ? t.accent : t.ink}" font-family="JetBrainsMono_600SemiBold" font-size="9">N${s.lv}</text>`;
  }).join('');
  return `<svg viewBox="0 0 358 230" xmlns="http://www.w3.org/2000/svg">
<defs><linearGradient id="fuji" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${t.sl}"/><stop offset="0.55" stop-color="${t.heat1}"/><stop offset="1" stop-color="${t.line}"/></linearGradient></defs>
<rect width="358" height="230" fill="${t.paper}"/>
<g fill="none" stroke="${t.line}" stroke-width="0.8" stroke-linecap="round"><path d="M12 22 C40 18 58 30 92 24"/><path d="M118 12 C140 16 150 8 178 14"/><path d="M226 30 C238 26 250 34 262 28"/><path d="M30 70 C44 66 52 74 70 70"/></g>
<circle cx="292" cy="56" r="26" fill="${t.accent}" opacity="0.88"/>
<g fill="none" stroke="${t.ink2}" stroke-width="1.3" stroke-linecap="round"><path d="M236 80 q5 -5 10 0 q5 -5 10 0"/><path d="M258 94 q4 -4 8 0 q4 -4 8 0"/></g>
<path d="M0 150 L30 132 L58 142 L92 120 L126 138 L150 128 L150 230 L0 230 Z" fill="${t.surface2}"/>
<path d="M230 140 L262 122 L296 136 L330 118 L358 130 L358 230 L230 230 Z" fill="${t.surface2}"/>
<path d="M28 222 C96 176 150 78 182 44 L198 44 C230 78 284 176 352 222 Z" fill="url(#fuji)"/>
<path d="M182 44 L198 44 C205 52 212 60 220 70 L212 66 L205 74 L197 64 L189 74 L181 66 L170 72 C175 62 178 54 182 44 Z" fill="${t.paper}"/>
<rect x="-10" y="146" width="150" height="12" rx="6" fill="${t.paper}" opacity="0.88"/>
<rect x="214" y="118" width="160" height="11" rx="5.5" fill="${t.paper}" opacity="0.88"/>
<rect x="250" y="176" width="120" height="10" rx="5" fill="${t.paper}" opacity="0.8"/>
<path d="M0 230 L0 202 C60 188 120 198 180 212 C240 226 300 220 358 206 L358 230 Z" fill="${t.ink2}"/>
<g fill="${t.accent}"><path d="M24 186 Q35 182 48 186 L48 189 L24 189 Z"/><rect x="27" y="191" width="18" height="2"/><rect x="29" y="188" width="2.6" height="15"/><rect x="40.4" y="188" width="2.6" height="15"/></g>
<path d="M64 198 C92 190 108 180 118 166 C128 152 158 146 150 128 C142 112 168 106 174 92 C180 78 186 62 190 48" fill="none" stroke="${t.paper}" stroke-width="1.6" stroke-dasharray="3 4" stroke-linecap="round"/>
${solid}
${stations}
</svg>`;
}

export function MountainMap({ theme, level, pct }: { theme: Theme; level: number; pct: number }) {
  const { width } = useWindowDimensions();
  const w = Math.min(width - 34, 520);
  const xml = useMemo(() => buildXml(theme, level, pct), [theme, level, pct]);
  return <SvgXml xml={xml} width={w} height={(w * 230) / 358} accessibilityLabel={`Seviye haritası: şu an N${level} durağındasın`} />;
}
