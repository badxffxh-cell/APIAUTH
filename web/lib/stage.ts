import * as THREE from 'three';
import { buildGlasses, COMMON_WIDTH, type Glasses } from './glasses';
import { MODELS } from './content';
import { composePose, hexToRgb, labels, look, START_POSE, type RGB } from './rig';

export interface Stage {
  warm(): Promise<void>;
  tick(time: number, dt: number): void;
  resize(): void;
  dispose(): void;
}

const smoothstep = (a: number, b: number, x: number) => {
  const t = Math.min(1, Math.max(0, (x - a) / (b - a)));
  return t * t * (3 - 2 * t);
};
const RED: RGB = hexToRgb('#e8100f');
const WHITE: RGB = { r: 0.97, g: 0.95, b: 0.93 };
/** Pull reds toward white when the pair sits on a red section; other colours stay put. */
const whitenReds = (c: RGB, amount: number) => {
  const d = Math.hypot(c.r - RED.r, c.g - RED.g, c.b - RED.b);
  const w = amount * (1 - smoothstep(0.12, 0.45, d));
  if (w > 0) mix(c, c, WHITE, w);
  return c;
};
const mix = (out: RGB, a: RGB, b: RGB, t: number) => {
  out.r = a.r + (b.r - a.r) * t;
  out.g = a.g + (b.g - a.g) * t;
  out.b = a.b + (b.b - a.b) * t;
  return out;
};

/** A studio of soft boxes plus a red bounce panel: the lenses reflect the page they sit on. */
function makeEnvironment(renderer: THREE.WebGLRenderer) {
  const env = new THREE.Scene();
  const disposables: Array<{ dispose(): void }> = [];
  const room = new THREE.Mesh(
    new THREE.BoxGeometry(12, 12, 12),
    new THREE.MeshBasicMaterial({ color: 0x575555, side: THREE.BackSide }),
  );
  env.add(room);
  disposables.push(room.geometry, room.material);

  const panel = (w: number, h: number, hex: number, power: number, pos: [number, number, number]) => {
    const mat = new THREE.MeshBasicMaterial({ color: new THREE.Color(hex).multiplyScalar(power), side: THREE.DoubleSide });
    const mesh = new THREE.Mesh(new THREE.PlaneGeometry(w, h), mat);
    mesh.position.set(...pos);
    mesh.lookAt(0, 0, 0);
    env.add(mesh);
    disposables.push(mesh.geometry, mat);
  };
  panel(7, 1.6, 0xffffff, 7, [0, 5, 1.5]);
  panel(1.4, 6, 0xffffff, 5, [-5.5, 0.6, 2]);
  panel(1.4, 6, 0xffffff, 3.5, [5.5, 0.4, -1]);
  panel(4, 1.2, 0xffffff, 2.5, [0, 1.6, 5.5]);
  panel(9, 2.2, 0xe8100f, 0.9, [0, -4.6, 3.5]);

  const pmrem = new THREE.PMREMGenerator(renderer);
  const rt = pmrem.fromScene(env, 0.035);
  pmrem.dispose();
  disposables.forEach((d) => d.dispose());
  return rt;
}

export function createStage(canvas: HTMLCanvasElement, opts: { reduced: boolean }): Stage {
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
  renderer.setClearColor(0x000000, 0);
  renderer.toneMapping = THREE.NeutralToneMapping;
  renderer.toneMappingExposure = 1.05;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.VSMShadowMap;

  const scene = new THREE.Scene();
  const envRT = makeEnvironment(renderer);
  scene.environment = envRT.texture;

  const camera = new THREE.PerspectiveCamera(30, 1, 0.1, 60);
  camera.position.set(0, 0, 6);

  // Key light casts a real silhouette shadow onto an invisible plane behind the pair,
  // so the glasses appear to throw their shadow onto the web page itself.
  const key = new THREE.DirectionalLight(0xffffff, 1.6);
  key.castShadow = true;
  key.shadow.mapSize.set(1024, 1024);
  key.shadow.radius = 9;
  key.shadow.blurSamples = 16;
  key.shadow.bias = -0.0004;
  scene.add(key, key.target);
  const keyOffset = new THREE.Vector3(-1.2, 1.8, 4);

  const shadowPlane = new THREE.Mesh(
    new THREE.PlaneGeometry(1, 1),
    new THREE.ShadowMaterial({ color: 0x3a0404, opacity: 0.3, transparent: true }),
  );
  shadowPlane.receiveShadow = true;
  scene.add(shadowPlane);

  const root = new THREE.Group();
  scene.add(root);

  const models: Glasses[] = MODELS.map((m) => buildGlasses(m.id));
  const defaults = MODELS.map((m) => ({
    frame: hexToRgb(m.look.frame),
    lens: hexToRgb(m.look.lens),
    metal: hexToRgb(m.look.metal),
    mirror: m.look.mirror,
    clarity: m.look.clarity,
  }));
  models.forEach((g) => {
    g.root.traverse((o) => {
      if ((o as THREE.Mesh).isMesh) o.castShadow = true;
    });
    root.add(g.root);
  });

  const pose = { ...START_POSE };
  const target = { ...START_POSE };
  const POSE_KEYS = Object.keys(START_POSE) as Array<keyof typeof START_POSE>;
  const tilt = { x: 0, y: 0, tx: 0, ty: 0 };
  const view = { w: 1, h: 1, halfW: 1, halfH: 1, base: 1 };
  const tmp: RGB = { r: 0, g: 0, b: 0 };
  const v = new THREE.Vector3();

  const onPointer = (e: PointerEvent) => {
    tilt.ty = (e.clientX / view.w - 0.5) * 0.55;
    tilt.tx = (e.clientY / view.h - 0.5) * 0.3;
  };
  if (!opts.reduced) window.addEventListener('pointermove', onPointer, { passive: true });

  function resize() {
    const w = canvas.clientWidth || window.innerWidth;
    const h = canvas.clientHeight || window.innerHeight;
    view.w = w;
    view.h = h;
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, w < 768 ? 2 : 1.75));
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    camera.updateProjectionMatrix();
    view.halfH = camera.position.z * Math.tan(THREE.MathUtils.degToRad(camera.fov / 2));
    view.halfW = view.halfH * camera.aspect;
    const frac = camera.aspect < 0.8 ? 0.86 : 0.5;
    view.base = Math.min((frac * 2 * view.halfW) / COMMON_WIDTH, (0.62 * 2 * view.halfH) / 0.6);
  }

  function applyLook(g: Glasses, i: number, c: number, invert: number) {
    const d = defaults[i];
    const mirror = d.mirror + (look.mirror - d.mirror) * c;
    const clarity = d.clarity + (look.clarity - d.clarity) * c;
    whitenReds(mix(tmp, d.frame, look.frame, c), invert);
    g.mats.frame.color.setRGB(tmp.r, tmp.g, tmp.b, THREE.SRGBColorSpace);
    const transparent = clarity > 0.01;
    if (g.mats.frame.transparent !== transparent) {
      g.mats.frame.transparent = transparent;
      g.mats.frame.needsUpdate = true;
    }
    g.mats.frame.opacity = 1 - 0.55 * clarity;
    g.mats.frame.roughness = 0.2 - 0.14 * clarity;

    whitenReds(mix(tmp, d.metal, look.frame, c * 0.8), invert);
    g.mats.metal.color.setRGB(tmp.r, tmp.g, tmp.b, THREE.SRGBColorSpace);

    mix(tmp, d.lens, look.lens, c);
    g.mats.lens.color.setRGB(tmp.r, tmp.g, tmp.b, THREE.SRGBColorSpace);
    g.mats.lens.metalness = 0.2 + 0.72 * mirror;
    g.mats.lens.iridescence = 0.9 * mirror;
    g.mats.lens.opacity = 0.9 + 0.08 * mirror;
  }

  // Reduced motion: the pair never travels. When the scroll asks for a new pose, the layer
  // fades out, the pose swaps while nothing shows, and it fades back in. Labels hide during
  // the fade out, so they never point at the old pose.
  let fade = 1;
  let fading: 'out' | 'in' | null = null;
  const setFade = (o: number) => {
    fade = o;
    canvas.style.opacity = o.toFixed(3);
    const l = (fading === 'out' ? 0 : o).toFixed(3);
    labels.forEach((el) => (el.style.opacity = l));
  };
  if (opts.reduced) setFade(0);
  const moved = () => POSE_KEYS.some((k) => Math.abs(target[k] - pose[k]) > 1e-3);

  function crossfade(dt: number) {
    if (fading !== 'out' && moved()) fading = 'out';
    if (fading === 'out') {
      setFade(Math.max(0, fade - dt / 0.2));
      if (fade > 0) return;
      Object.assign(pose, target);
      fading = 'in';
    } else if (fading === 'in') {
      setFade(Math.min(1, fade + dt / 0.45));
      if (fade === 1) fading = null;
    }
  }

  function tick(time: number, dt: number) {
    if (opts.reduced) {
      composePose(target);
      crossfade(dt);
    } else composePose(pose);
    const k = 1 - Math.exp(-dt * 3.5);
    tilt.x += (tilt.tx - tilt.x) * k;
    tilt.y += (tilt.ty - tilt.y) * k;
    const idle = opts.reduced ? 0 : 1;

    const sc = pose.s * view.base;
    root.position.set(pose.x * view.halfW, pose.y * view.halfH + Math.sin(time * 1.1) * 0.025 * idle, pose.z);
    root.rotation.set(
      pose.rx + tilt.x,
      pose.ry + pose.spin * Math.PI * 2 + tilt.y,
      pose.rz + Math.sin(time * 0.7) * 0.018 * idle,
    );
    root.scale.setScalar(sc);

    const f = Math.floor(pose.model);
    const eff = f + smoothstep(0.2, 0.8, pose.model - f);
    models.forEach((g, i) => {
      const w = Math.max(0, 1 - Math.abs(eff - i));
      const e = w * w * (3 - 2 * w);
      g.root.visible = e > 0.002;
      if (!g.root.visible) return;
      g.root.scale.setScalar(g.norm * e);
      g.root.rotation.y = (i - eff) * 1.8;
      for (const p of g.parts) p.obj.position.copy(p.base).addScaledVector(p.offset, pose.explode * 0.62);
      const open = pose.fold * 1.52 - (1 - pose.fold) * 0.035;
      g.hingeR.rotation.y = open;
      g.hingeL.rotation.y = -open;
      g.hingeL.position.z -= 0.04 * pose.fold;
      applyLook(g, i, pose.customize, pose.invert);
    });

    const shadow = Math.max(0, Math.min(1, pose.shadow));
    shadowPlane.visible = shadow > 0.01 && sc > 0.01;
    renderer.shadowMap.autoUpdate = shadowPlane.visible;
    if (shadowPlane.visible) {
      shadowPlane.position.set(root.position.x, root.position.y, root.position.z - 1.7 * sc);
      shadowPlane.scale.set(7 * sc, 5 * sc, 1);
      (shadowPlane.material as THREE.ShadowMaterial).opacity = 0.26 * shadow;
      key.target.position.copy(root.position);
      key.position.copy(root.position).addScaledVector(keyOffset, sc);
      const cam = key.shadow.camera;
      cam.left = cam.bottom = -1.8 * sc;
      cam.right = cam.top = 1.8 * sc;
      cam.near = 0.1;
      cam.far = 12 * sc;
      cam.updateProjectionMatrix();
    }

    renderer.render(scene, camera);

    if (labels.size) {
      const g = models[0];
      labels.forEach((el, name) => {
        const a = g.anchors[name];
        if (!a) return;
        a.getWorldPosition(v).project(camera);
        const x = (v.x * 0.5 + 0.5) * view.w;
        const y = (-v.y * 0.5 + 0.5) * view.h;
        el.style.transform = `translate3d(${x.toFixed(1)}px, ${y.toFixed(1)}px, 0)`;
      });
    }
  }

  async function warm() {
    resize();
    // Compile every model's shaders up front so morphs never hitch.
    models.forEach((g) => (g.root.visible = true));
    await renderer.compileAsync(scene, camera);
    tick(0, 0);
  }

  function dispose() {
    window.removeEventListener('pointermove', onPointer);
    scene.traverse((o) => {
      const mesh = o as THREE.Mesh;
      if (mesh.isMesh) {
        mesh.geometry.dispose();
        const m = mesh.material;
        (Array.isArray(m) ? m : [m]).forEach((mm) => mm.dispose());
      }
    });
    envRT.dispose();
    renderer.dispose();
  }

  return { warm, tick, resize, dispose };
}
