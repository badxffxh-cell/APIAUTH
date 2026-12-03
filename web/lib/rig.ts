// Shared, framework-free state for the 3D pair.
// Sections never touch Three.js: each one owns a Segment and scrubs its `t` (0..1).
// The stage folds every segment, in order, into one pose per frame. Because each
// segment only ever writes its own `t`, scrubbing back and forth is deterministic.

export interface Pose {
  x: number; // fraction of the visible half-width (-1..1)
  y: number; // fraction of the visible half-height (-1..1)
  z: number;
  rx: number;
  ry: number;
  rz: number;
  s: number; // scale multiplier
  explode: number; // 0 assembled, 1 exploded
  fold: number; // 0 temples open, 1 folded
  model: number; // 0 block, 1 pilot, 2 orbit, 3 visor (fractional = morph)
  customize: number; // 0 model's own colours, 1 configurator colours
  spin: number; // whole turns added to ry
  shadow: number; // contact shadow opacity
  invert: number; // 1 = red frames turn white (for red backgrounds)
}

export const START_POSE: Pose = {
  x: 0,
  y: -1.9,
  z: -1.5,
  rx: 1.1,
  ry: -2.6,
  rz: 0.5,
  s: 0.55,
  explode: 0,
  fold: 1,
  model: 0,
  customize: 0,
  spin: 0,
  shadow: 0,
  invert: 1,
};

export interface Segment {
  id: string;
  order: number;
  t: number;
  pose: Partial<Pose> | (() => Partial<Pose>);
}

const segments = new Map<string, Segment>();
let sorted: Segment[] = [];

export function addSegment(id: string, order: number, pose: Segment['pose']): Segment {
  const seg: Segment = { id, order, t: 0, pose };
  segments.set(id, seg);
  sorted = [...segments.values()].sort((a, b) => a.order - b.order);
  return seg;
}

export function removeSegment(seg: Segment) {
  if (segments.get(seg.id) === seg) segments.delete(seg.id);
  sorted = [...segments.values()].sort((a, b) => a.order - b.order);
}

export function composePose(out: Pose): Pose {
  Object.assign(out, START_POSE);
  for (const seg of sorted) {
    const t = seg.t;
    if (t <= 0) continue;
    const p = typeof seg.pose === 'function' ? seg.pose() : seg.pose;
    for (const k in p) {
      const key = k as keyof Pose;
      out[key] += ((p[key] as number) - out[key]) * t;
    }
  }
  return out;
}

// ---- Configurator state (written only by clicks) ---------------------------

export interface RGB {
  r: number;
  g: number;
  b: number;
}

export const hexToRgb = (hex: string): RGB => {
  const n = parseInt(hex.replace('#', ''), 16);
  return { r: ((n >> 16) & 255) / 255, g: ((n >> 8) & 255) / 255, b: (n & 255) / 255 };
};

export interface Look {
  frame: RGB;
  lens: RGB;
  metal: RGB;
  mirror: number;
  clarity: number;
}

export const look: Look = {
  frame: hexToRgb('#e8100f'),
  lens: hexToRgb('#201a1a'),
  metal: hexToRgb('#d9b46c'),
  mirror: 0,
  clarity: 0,
};

export const choice = { model: 0 };

// ---- Labels projected from 3D anchors --------------------------------------

export const labels = new Map<string, HTMLElement>();

// ---- Stage readiness --------------------------------------------------------

let ready = false;
const waiters: Array<() => void> = [];

export function markStageReady() {
  ready = true;
  waiters.splice(0).forEach((fn) => fn());
}

export function whenStageReady(): Promise<void> {
  return ready ? Promise.resolve() : new Promise((res) => waiters.push(res));
}

