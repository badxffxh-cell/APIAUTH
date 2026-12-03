// Pure 2D lens geometry. Shared by the Three.js models and the SVG lens mask.
// Units: 1 unit ≈ 100 mm. Outlines are counter-clockwise, centred on the lens.

export type Pt = [number, number];
export type StyleId = 'block' | 'pilot' | 'orbit' | 'visor';

const sgnPow = (v: number, p: number) => Math.sign(v) * Math.pow(Math.abs(v), p);

function point(style: StyleId, t: number): Pt {
  const c = Math.cos(t);
  const s = Math.sin(t);
  let x = 0;
  let y = 0;

  switch (style) {
    case 'block': {
      // Trapezoid superellipse: wide flat brow, narrower chin.
      const a = 0.265;
      const b = 0.19;
      const e = 2 / 3.6;
      x = a * sgnPow(c, e);
      y = b * sgnPow(s, e);
      x *= 1 + 0.12 * (y / b);
      y += 0.03 * Math.max(0, x / a) * Math.max(0, y / b);
      break;
    }
    case 'pilot': {
      // Teardrop: flat top, deep rounded drop toward the nose.
      const a = 0.29;
      const b = 0.22;
      const e = s > 0 ? 2 / 3.4 : 2 / 2.1;
      x = a * sgnPow(c, e);
      y = b * sgnPow(s, e);
      if (y < 0) {
        const inner = (1 - x / a) / 2;
        y *= 1 + 0.34 * inner;
        x -= 0.045 * (-y / b);
      } else {
        y += 0.018 * (x / a);
      }
      break;
    }
    case 'orbit': {
      const r = 0.245;
      x = r * c;
      y = r * s * 0.97;
      break;
    }
    case 'visor': {
      // One lens, ear to ear, with a nose notch.
      const a = 0.74;
      const b = 0.235;
      const e = 2 / 3.2;
      x = a * sgnPow(c, e);
      y = b * sgnPow(s, e);
      if (y < 0) y += 0.15 * Math.exp(-Math.pow(x / 0.12, 2));
      else y -= 0.02 * Math.exp(-Math.pow(x / 0.25, 2));
      break;
    }
  }
  return [x, y];
}

export function lensOutline(style: StyleId, n = 128): Pt[] {
  const pts: Pt[] = [];
  for (let i = 0; i < n; i++) pts.push(point(style, (i / n) * Math.PI * 2));
  return pts;
}

/** Offset a closed CCW outline along its outward normals. `w` may vary per point. */
export function offsetOutline(pts: Pt[], w: number | ((p: Pt, i: number) => number)): Pt[] {
  const n = pts.length;
  return pts.map((p, i) => {
    const prev = pts[(i - 1 + n) % n];
    const next = pts[(i + 1) % n];
    const tx = next[0] - prev[0];
    const ty = next[1] - prev[1];
    const len = Math.hypot(tx, ty) || 1;
    const d = typeof w === 'number' ? w : w(p, i);
    return [p[0] + (ty / len) * d, p[1] - (tx / len) * d];
  });
}

export const translate = (pts: Pt[], dx: number, dy = 0): Pt[] => pts.map(([x, y]) => [x + dx, y + dy]);

/** Mirror across x = 0 and keep counter-clockwise winding. */
export const mirrorX = (pts: Pt[]): Pt[] => pts.map(([x, y]) => [-x, y] as Pt).reverse();

export interface FrameSpec {
  style: StyleId;
  outline: Pt[];
  /** x of the right lens centre (0 for the single-lens visor) */
  cx: number;
  /** half the bridge gap at its narrowest */
  gap: number;
  /** horizontal wrap: z -= wrap * x² */
  wrap: number;
  kind: 'acetate' | 'wire' | 'shield';
}

const GAP: Record<StyleId, number> = { block: 0.11, pilot: 0.07, orbit: 0.105, visor: 0 };
const WRAP: Record<StyleId, number> = { block: 0.12, pilot: 0.1, orbit: 0.08, visor: 0.34 };
const KIND: Record<StyleId, FrameSpec['kind']> = { block: 'acetate', pilot: 'wire', orbit: 'wire', visor: 'shield' };

export function frameSpec(style: StyleId): FrameSpec {
  const outline = lensOutline(style);
  const minX = Math.min(...outline.map((p) => p[0]));
  const gap = GAP[style];
  const cx = style === 'visor' ? 0 : gap - minX;
  return { style, outline, cx, gap, wrap: WRAP[style], kind: KIND[style] };
}

/** SVG path for a pair of lenses (y flipped for screen space). */
export function pairPath(style: StyleId, scale: number): string {
  const { outline, cx } = frameSpec(style);
  const toPath = (pts: Pt[]) =>
    pts.map(([x, y], i) => `${i ? 'L' : 'M'}${(x * scale).toFixed(1)} ${(-y * scale).toFixed(1)}`).join('') + 'Z';
  const right = translate(outline, cx);
  return toPath(right) + toPath(mirrorX(right));
}
