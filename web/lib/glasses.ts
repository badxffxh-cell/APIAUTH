import * as THREE from 'three';
import { mergeVertices } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
import { frameSpec, mirrorX, offsetOutline, translate, type Pt, type StyleId } from './outlines';

export interface Part {
  obj: THREE.Object3D;
  base: THREE.Vector3;
  offset: THREE.Vector3;
}

export interface Materials {
  frame: THREE.MeshPhysicalMaterial;
  metal: THREE.MeshPhysicalMaterial;
  lens: THREE.MeshPhysicalMaterial;
  pad: THREE.MeshPhysicalMaterial;
}

export interface Glasses {
  style: StyleId;
  root: THREE.Group;
  parts: Part[];
  hingeL: THREE.Group;
  hingeR: THREE.Group;
  anchors: Record<string, THREE.Object3D>;
  mats: Materials;
  /** scale that normalises the front to a common width */
  norm: number;
}

export const COMMON_WIDTH = 1.45;

const v2 = (p: Pt) => new THREE.Vector2(p[0], p[1]);

function bend(geo: THREE.BufferGeometry, wrap: number, lens?: { cx: number; k: number }) {
  const pos = geo.attributes.position as THREE.BufferAttribute;
  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i);
    const y = pos.getY(i);
    let z = pos.getZ(i) - wrap * x * x;
    if (lens) {
      const dx = x - lens.cx;
      z -= lens.k * (dx * dx + y * y);
    }
    pos.setZ(i, z);
  }
  pos.needsUpdate = true;
}

/** Weld vertices so extruded shapes shade smoothly instead of faceted. */
function smooth(geo: THREE.BufferGeometry) {
  geo.deleteAttribute('normal');
  geo.deleteAttribute('uv');
  const merged = mergeVertices(geo, 1e-4);
  merged.computeVertexNormals();
  geo.dispose();
  return merged;
}

function extrude(
  outer: Pt[],
  holes: Pt[][],
  depth: number,
  bevel: number,
  wrap: number,
  lens?: { cx: number; k: number },
) {
  const shape = new THREE.Shape(outer.map(v2));
  holes.forEach((h) => shape.holes.push(new THREE.Path(h.map(v2))));
  const geo = new THREE.ExtrudeGeometry(shape, {
    depth,
    bevelEnabled: bevel > 0,
    bevelThickness: bevel,
    bevelSize: bevel * 0.8,
    bevelSegments: 3,
    curveSegments: 16,
  });
  geo.translate(0, 0, -depth / 2);
  bend(geo, wrap, lens);
  return smooth(geo);
}

const bent = (x: number, y: number, z: number, wrap: number) => new THREE.Vector3(x, y, z - wrap * x * x);

function tube(points: THREE.Vector3[], radius: number, closed = false, segments = 180) {
  const curve = new THREE.CatmullRomCurve3(points, closed, 'centripetal');
  return new THREE.TubeGeometry(curve, segments, radius, 12, closed);
}

function templeGeometry(len = 1.28, h0 = 0.085, thick = 0.03) {
  const s = new THREE.Shape();
  s.moveTo(0, h0 / 2);
  s.bezierCurveTo(len * 0.35, h0 / 2, len * 0.6, h0 * 0.32, len * 0.74, h0 * 0.3);
  s.quadraticCurveTo(len * 0.9, h0 * 0.28, len, -0.13);
  s.lineTo(len - 0.035, -0.152);
  s.quadraticCurveTo(len * 0.86, -h0 * 0.12, len * 0.74, -h0 * 0.22);
  s.bezierCurveTo(len * 0.6, -h0 * 0.25, len * 0.35, -h0 / 2, 0, -h0 / 2);
  s.closePath();
  const geo = new THREE.ExtrudeGeometry(s, {
    depth: thick,
    bevelEnabled: true,
    bevelThickness: 0.008,
    bevelSize: 0.007,
    bevelSegments: 3,
    curveSegments: 24,
  });
  geo.translate(0, 0, -thick / 2);
  geo.rotateY(Math.PI / 2); // profile runs back along -z, thickness along x
  return smooth(geo);
}

const WIRE_TEMPLE = [
  [0, 0, 0],
  [0, 0, -0.4],
  [0, -0.006, -0.85],
  [0, -0.03, -1.08],
  [0, -0.12, -1.22],
  [0, -0.17, -1.27],
].map(([x, y, z]) => new THREE.Vector3(x, y, z));

export function makeMaterials(): Materials {
  return {
    frame: new THREE.MeshPhysicalMaterial({
      color: 0xe8100f,
      roughness: 0.2,
      metalness: 0,
      clearcoat: 1,
      clearcoatRoughness: 0.05,
    }),
    metal: new THREE.MeshPhysicalMaterial({ color: 0xd9b46c, roughness: 0.2, metalness: 1, envMapIntensity: 1.25 }),
    lens: new THREE.MeshPhysicalMaterial({
      color: 0x201a1a,
      roughness: 0.03,
      metalness: 0.2,
      clearcoat: 1,
      clearcoatRoughness: 0.02,
      transparent: true,
      opacity: 0.9,
      iridescence: 0,
      iridescenceIOR: 1.8,
      envMapIntensity: 1.5,
    }),
    pad: new THREE.MeshPhysicalMaterial({ color: 0xffffff, roughness: 0.35, transparent: true, opacity: 0.6 }),
  };
}

const pick = (pts: Pt[], score: (p: Pt) => number) => pts.reduce((best, p) => (score(p) > score(best) ? p : best));

export function buildGlasses(style: StyleId): Glasses {
  const spec = frameSpec(style);
  const mats = makeMaterials();
  const root = new THREE.Group();
  const inner = new THREE.Group();
  inner.position.z = 0.42; // pivot sits mid-depth, so turntable spins look centred
  root.add(inner);

  const parts: Part[] = [];
  const anchors: Record<string, THREE.Object3D> = {};
  const front: THREE.Object3D[] = [];

  const add = (
    geo: THREE.BufferGeometry,
    mat: THREE.Material,
    offset: [number, number, number],
    parent: THREE.Object3D = inner,
    isFront = true,
  ) => {
    const mesh = new THREE.Mesh(geo, mat);
    parent.add(mesh);
    if (parent === inner) parts.push({ obj: mesh, base: mesh.position.clone(), offset: new THREE.Vector3(...offset) });
    if (isFront) front.push(mesh);
    return mesh;
  };

  const anchor = (name: string, parent: THREE.Object3D, x: number, y: number, z: number) => {
    const a = new THREE.Object3D();
    a.position.set(x, y, z);
    parent.add(a);
    anchors[name] = a;
  };

  const wrap = spec.wrap;
  const R = style === 'visor' ? spec.outline : translate(spec.outline, spec.cx);
  const L = mirrorX(R);
  let hinge = new THREE.Vector3();

  if (spec.kind === 'acetate') {
    // Rims: thicker along the brow, like a classic acetate front.
    const rimW = (p: Pt) => 0.045 + 0.06 * Math.pow(Math.max(0, p[1] / 0.21), 2);
    const rims: Array<[Pt[], number]> = [
      [R, 1],
      [L, -1],
    ];
    for (const [pts, side] of rims) {
      const outer = offsetOutline(pts, (p) => rimW(p));
      const hole = offsetOutline(pts, -0.01);
      add(extrude(outer, [hole], 0.07, 0.012, wrap), mats.frame, [0, 0, 0]);
      const lensMesh = add(
        extrude(offsetOutline(pts, 0.006), [], 0.012, 0.003, wrap, { cx: side * spec.cx, k: 0.18 }),
        mats.lens,
        [side * 0.1, 0.02, 0.5],
      );
      if (side < 0) anchor('lens', lensMesh, -spec.cx, -0.02, 0.06);
      if (side > 0) {
        const tip = pick(outer, (p) => p[0] + 0.35 * p[1]);
        hinge = bent(tip[0] - 0.02, tip[1] - 0.05, -0.085, wrap);
        anchor('front', inner, spec.cx, -0.22, 0.02 - wrap * spec.cx * spec.cx);
      }
    }
    // Keyhole bridge, kept inside the gap so it never covers the lens openings.
    const w = spec.gap - 0.004;
    const s = new THREE.Shape();
    s.moveTo(-w, 0.19);
    s.lineTo(w, 0.19);
    s.lineTo(w, 0.06);
    s.quadraticCurveTo(0, 0.22, -w, 0.06);
    s.closePath();
    const bridgeGeo = new THREE.ExtrudeGeometry(s, {
      depth: 0.07,
      bevelEnabled: true,
      bevelThickness: 0.012,
      bevelSize: 0.01,
      bevelSegments: 3,
      curveSegments: 16,
    });
    bridgeGeo.translate(0, 0, -0.035);
    bend(bridgeGeo, wrap);
    add(smooth(bridgeGeo), mats.frame, [0, 0.22, 0.12]);

    // Endpieces carry the hinge back from the front.
    for (const side of [1, -1]) {
      const geo = new RoundedBoxGeometry(0.06, 0.1, 0.12, 3, 0.02);
      const m = add(geo, mats.frame, [side * 0.16, 0, -0.05]);
      m.position.set(side * hinge.x, hinge.y, hinge.z + 0.04);
      parts[parts.length - 1].base.copy(m.position);
    }
  } else if (spec.kind === 'wire') {
    const radius = style === 'pilot' ? 0.012 : 0.013;
    for (const [pts, side] of [
      [R, 1],
      [L, -1],
    ] as Array<[Pt[], number]>) {
      const wire = offsetOutline(pts, radius).map(([x, y]) => bent(x, y, 0, wrap));
      add(tube(wire, radius, true, 220), mats.metal, [0, 0, 0]);
      const lensMesh = add(
        extrude(offsetOutline(pts, 0.004), [], 0.01, 0.002, wrap, { cx: side * spec.cx, k: 0.16 }),
        mats.lens,
        [side * 0.1, 0.02, 0.5],
      );
      if (side < 0) anchor('lens', lensMesh, -spec.cx, -0.02, 0.05);
    }
    const inside = R.filter((p) => p[0] < spec.cx);
    const top = pick(inside, (p) => p[1] - 0.6 * p[0]);
    const mid = pick(
      R.filter((p) => p[1] > 0 && p[1] < 0.12),
      (p) => -p[0],
    );

    if (style === 'pilot') {
      const bar = [bent(top[0], top[1], 0, wrap), bent(0, top[1] + 0.012, 0, wrap), bent(-top[0], top[1], 0, wrap)];
      add(tube(bar, 0.011, false, 60), mats.metal, [0, 0.25, 0.1]);
    }
    const lift = style === 'pilot' ? 0.045 : 0.07;
    const arch = [
      bent(mid[0], mid[1], 0, wrap),
      bent(mid[0] * 0.5, mid[1] + lift * 0.8, 0.004, wrap),
      bent(0, mid[1] + lift, 0.006, wrap),
      bent(-mid[0] * 0.5, mid[1] + lift * 0.8, 0.004, wrap),
      bent(-mid[0], mid[1], 0, wrap),
    ];
    add(tube(arch, style === 'pilot' ? 0.012 : 0.016, false, 80), mats.metal, [0, 0.2, 0.12]);

    // Pad arms and silicone pads.
    const padRoot = pick(
      R.filter((p) => p[1] < 0 && p[1] > -0.12),
      (p) => -p[0],
    );
    for (const side of [1, -1]) {
      const a = bent(side * padRoot[0], padRoot[1], 0, wrap);
      const padPos = new THREE.Vector3(a.x - side * 0.03, a.y - 0.04, a.z - 0.07);
      add(tube([a, new THREE.Vector3(a.x - side * 0.01, a.y - 0.03, a.z - 0.05), padPos], 0.006, false, 24), mats.metal, [
        side * 0.02,
        -0.22,
        0.14,
      ]);
      const pad = add(new THREE.SphereGeometry(1, 20, 14), mats.pad, [side * 0.02, -0.22, 0.14]);
      pad.scale.set(0.022, 0.045, 0.01);
      pad.position.copy(padPos);
      pad.rotation.y = side * 0.7;
      parts[parts.length - 1].base.copy(pad.position);
    }

    const tip = pick(R, (p) => p[0] + 0.6 * p[1]);
    hinge = bent(tip[0] + 0.02, tip[1] - 0.01, -0.05, wrap);
    anchor('front', inner, spec.cx, -0.26, -wrap * spec.cx * spec.cx);
    for (const side of [1, -1]) {
      const geo = new RoundedBoxGeometry(0.06, 0.035, 0.08, 2, 0.01);
      const m = add(geo, mats.metal, [side * 0.16, 0, -0.05]);
      m.position.set(side * (hinge.x - 0.015), hinge.y, hinge.z + 0.035);
      parts[parts.length - 1].base.copy(m.position);
    }
  } else {
    // Shield: one lens, a brow bar along its top edge, pads under the notch.
    add(extrude(offsetOutline(R, 0.0), [], 0.014, 0.003, wrap, { cx: 0, k: 0.05 }), mats.lens, [0, 0.02, 0.5]);
    const n = R.length;
    const browPts = R.slice(0, n / 2 + 1)
      .filter((_, i) => i % 2 === 0)
      .map(([x, y]) => bent(x, y + 0.012, 0.012, wrap));
    add(tube(browPts, 0.018, false, 200), mats.frame, [0, 0.24, 0.08]);
    anchor('lens', inner, -0.4, -0.02, 0.06 - wrap * 0.16);
    anchor('front', inner, 0.32, 0.2, 0.04 - wrap * 0.1);
    for (const side of [1, -1]) {
      const pad = add(new THREE.SphereGeometry(1, 20, 14), mats.pad, [side * 0.03, -0.2, 0.14]);
      pad.scale.set(0.022, 0.045, 0.01);
      pad.position.set(side * 0.085, -0.075, -0.05);
      pad.rotation.y = side * 0.7;
      parts[parts.length - 1].base.copy(pad.position);
    }
    const tip = pick(R, (p) => p[0] + 0.3 * p[1]);
    hinge = bent(tip[0] - 0.01, tip[1] + 0.02, -0.06, wrap);
    for (const side of [1, -1]) {
      const geo = new RoundedBoxGeometry(0.05, 0.05, 0.08, 2, 0.012);
      const m = add(geo, mats.frame, [side * 0.16, 0, -0.05]);
      m.position.set(side * hinge.x, hinge.y, hinge.z + 0.035);
      parts[parts.length - 1].base.copy(m.position);
    }
  }

  // Hinges and temples. Each pivot folds around y; both explode outward.
  const pivots: THREE.Group[] = [];
  for (const side of [1, -1]) {
    const pivot = new THREE.Group();
    pivot.position.set(side * hinge.x, hinge.y, hinge.z);
    inner.add(pivot);
    parts.push({ obj: pivot, base: pivot.position.clone(), offset: new THREE.Vector3(side * 0.34, 0.02, -0.12) });
    pivots.push(pivot);

    if (spec.kind === 'wire') {
      add(tube(WIRE_TEMPLE, 0.011, false, 120), mats.metal, [0, 0, 0], pivot, false);
      add(tube(WIRE_TEMPLE.slice(2).map((v) => v.clone()), 0.022, false, 80), mats.frame, [0, 0, 0], pivot, false);
    } else {
      add(templeGeometry(), mats.frame, [0, 0, 0], pivot, false);
    }

    // Five-barrel hinge hardware.
    const barrels = new THREE.Group();
    for (let i = 0; i < 5; i++) {
      const c = new THREE.Mesh(new THREE.CylinderGeometry(0.011, 0.011, 0.014, 16), mats.metal);
      c.position.set(-side * 0.004, -0.04 + i * 0.018, 0.012);
      barrels.add(c);
    }
    pivot.add(barrels);
    if (side > 0) anchor('hinge', barrels, 0, 0.0, 0.012);
    if (side < 0) anchor('temple', pivot, 0, 0.02, -0.7);
  }

  const box = new THREE.Box3();
  front.forEach((m) => box.expandByObject(m));
  const width = box.max.x - box.min.x || COMMON_WIDTH;

  return {
    style,
    root,
    parts,
    hingeR: pivots[0],
    hingeL: pivots[1],
    anchors,
    mats,
    norm: COMMON_WIDTH / width,
  };
}
