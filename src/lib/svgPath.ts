// KanjiVG çizgi yollarını (SVG `d`) nokta dizisine çevirir: animasyon uzunluğu ve çizim kontrolü için.
export type Pt = { x: number; y: number };

const cubic = (p0: Pt, p1: Pt, p2: Pt, p3: Pt, t: number): Pt => {
  const u = 1 - t;
  return {
    x: u * u * u * p0.x + 3 * u * u * t * p1.x + 3 * u * t * t * p2.x + t * t * t * p3.x,
    y: u * u * u * p0.y + 3 * u * u * t * p1.y + 3 * u * t * t * p2.y + t * t * t * p3.y,
  };
};

export function samplePath(d: string, stepsPerCurve = 12): Pt[] {
  const tokens = d.match(/[a-zA-Z]|-?\d*\.?\d+(?:e-?\d+)?/g) ?? [];
  const pts: Pt[] = [];
  let i = 0;
  let cmd = '';
  let cur: Pt = { x: 0, y: 0 };
  let start: Pt = { x: 0, y: 0 };
  let lastCtrl: Pt | null = null;
  const num = () => parseFloat(tokens[i++]);
  while (i < tokens.length) {
    if (/[a-zA-Z]/.test(tokens[i])) cmd = tokens[i++];
    const rel = cmd === cmd.toLowerCase();
    const o = rel ? cur : { x: 0, y: 0 };
    switch (cmd.toLowerCase()) {
      case 'm': {
        cur = { x: o.x + num(), y: o.y + num() };
        start = cur;
        pts.push(cur);
        cmd = rel ? 'l' : 'L';
        lastCtrl = null;
        break;
      }
      case 'l': {
        cur = { x: o.x + num(), y: o.y + num() };
        pts.push(cur);
        lastCtrl = null;
        break;
      }
      case 'h': {
        cur = { x: (rel ? cur.x : 0) + num(), y: cur.y };
        pts.push(cur);
        lastCtrl = null;
        break;
      }
      case 'v': {
        cur = { x: cur.x, y: (rel ? cur.y : 0) + num() };
        pts.push(cur);
        lastCtrl = null;
        break;
      }
      case 'c': {
        const c1 = { x: o.x + num(), y: o.y + num() };
        const c2 = { x: o.x + num(), y: o.y + num() };
        const end = { x: o.x + num(), y: o.y + num() };
        for (let s = 1; s <= stepsPerCurve; s++) pts.push(cubic(cur, c1, c2, end, s / stepsPerCurve));
        lastCtrl = c2;
        cur = end;
        break;
      }
      case 's': {
        const c1 = lastCtrl ? { x: 2 * cur.x - lastCtrl.x, y: 2 * cur.y - lastCtrl.y } : cur;
        const c2 = { x: o.x + num(), y: o.y + num() };
        const end = { x: o.x + num(), y: o.y + num() };
        for (let s = 1; s <= stepsPerCurve; s++) pts.push(cubic(cur, c1, c2, end, s / stepsPerCurve));
        lastCtrl = c2;
        cur = end;
        break;
      }
      case 'z': {
        cur = start;
        pts.push(cur);
        break;
      }
      default:
        i++;
    }
  }
  return pts;
}

export function pathLength(pts: Pt[]): number {
  let len = 0;
  for (let k = 1; k < pts.length; k++) len += Math.hypot(pts[k].x - pts[k - 1].x, pts[k].y - pts[k - 1].y);
  return len;
}

/** Noktaları yay uzunluğuna göre eşit aralıklı `n` noktaya yeniden örnekler. */
export function resample(pts: Pt[], n = 24): Pt[] {
  if (pts.length < 2) return Array.from({ length: n }, () => pts[0] ?? { x: 0, y: 0 });
  const total = pathLength(pts);
  const out: Pt[] = [pts[0]];
  const step = total / (n - 1);
  let acc = 0;
  let k = 1;
  let prev = pts[0];
  while (out.length < n - 1 && k < pts.length) {
    const seg = Math.hypot(pts[k].x - prev.x, pts[k].y - prev.y);
    if (acc + seg >= step && seg > 0) {
      const t = (step - acc) / seg;
      prev = { x: prev.x + (pts[k].x - prev.x) * t, y: prev.y + (pts[k].y - prev.y) * t };
      out.push(prev);
      acc = 0;
    } else {
      acc += seg;
      prev = pts[k];
      k++;
    }
  }
  while (out.length < n) out.push(pts[pts.length - 1]);
  return out;
}

export type StrokeVerdict = { ok: boolean; reason?: 'direction' | 'shape' | 'position' };

/** Kullanıcının çizdiği çizgiyi beklenen KanjiVG çizgisiyle karşılaştırır (109×109 koordinatında). */
export function judgeStroke(user: Pt[], expectedD: string): StrokeVerdict {
  if (user.length < 2) return { ok: false, reason: 'shape' };
  const exp = resample(samplePath(expectedD), 24);
  const got = resample(user, 24);
  const d = (a: Pt, b: Pt) => Math.hypot(a.x - b.x, a.y - b.y);
  const startOk = d(got[0], exp[0]) < 26;
  const endOk = d(got[23], exp[23]) < 26;
  const reversed = d(got[0], exp[23]) < 20 && d(got[23], exp[0]) < 20;
  if (reversed && !(startOk && endOk)) return { ok: false, reason: 'direction' };
  let mean = 0;
  for (let k = 0; k < 24; k++) mean += d(got[k], exp[k]);
  mean /= 24;
  if (!startOk || !endOk) return { ok: false, reason: 'position' };
  if (mean > 17) return { ok: false, reason: 'shape' };
  return { ok: true };
}
