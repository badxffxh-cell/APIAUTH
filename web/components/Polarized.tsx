'use client';

import { useMemo, useRef } from 'react';
import { gsap } from 'gsap';
import { useGSAP } from '@gsap/react';
import { pairPath } from '@/lib/outlines';
import { removeSegment } from '@/lib/rig';
import { MEDIA, scrubSegment } from '@/lib/scroll';

const W = 1600;
const H = 900;
const HORIZON = 560;
const SUN = { x: 1060, y: 300 };
const PAIR_SCALE = 420;

function waves() {
  const rows: Array<{ d: string; o: number; w: number }> = [];
  for (let i = 0; i < 18; i++) {
    const y = HORIZON + 10 + i * i * 1.05 + i * 4;
    const amp = 1.5 + i * 0.55;
    const len = 60 + i * 9;
    let d = `M0 ${y.toFixed(1)}`;
    for (let x = 0; x <= W; x += 20) d += `L${x} ${(y + Math.sin((x + i * 37) / len) * amp).toFixed(1)}`;
    rows.push({ d, o: 0.35 + i * 0.03, w: 1 + i * 0.22 });
  }
  return rows;
}

export default function Polarized() {
  const ref = useRef<HTMLElement>(null);
  const svg = useRef<SVGSVGElement>(null);
  const clip = useRef<SVGPathElement>(null);
  const frame = useRef<SVGGElement>(null);
  const pair = useMemo(() => pairPath('block', PAIR_SCALE), []);
  const rows = useMemo(waves, []);

  useGSAP(
    () => {
      const pos = { x: 760, y: 420, k: 1 };
      const apply = () => {
        const t = `translate(${pos.x.toFixed(1)} ${pos.y.toFixed(1)}) scale(${pos.k.toFixed(3)})`;
        clip.current!.setAttribute('transform', t);
        frame.current!.setAttribute('transform', t);
      };
      const visibleWidth = () => {
        const r = ref.current!.getBoundingClientRect();
        return Math.min(W, (H * r.width) / Math.max(1, r.height));
      };
      const fit = () => {
        pos.k = Math.min(1, (visibleWidth() * 0.6) / (PAIR_SCALE * 1.5));
        apply();
      };
      fit();
      window.addEventListener('resize', fit);

      const mm = gsap.matchMedia();
      mm.add(MEDIA, (ctx) => {
        const { reduce } = ctx.conditions as Record<string, boolean>;
        const seg = scrubSegment(
          'lookIn',
          { y: 1.8, s: 0.55, rx: 0.7, rz: 0.5, shadow: 0 },
          { trigger: ref.current, start: 'top bottom', end: 'top 30%' },
          reduce,
        );
        return () => removeSegment(seg);
      });

      // Fine pointers steer the pair; touch screens get a slow drift instead.
      mm.add('(hover: hover) and (pointer: fine)', () => {
        const xTo = gsap.quickTo(pos, 'x', { duration: 0.7, ease: 'power3', onUpdate: apply });
        const yTo = gsap.quickTo(pos, 'y', { duration: 0.7, ease: 'power3', onUpdate: apply });
        const move = (e: PointerEvent) => {
          const m = svg.current!.getScreenCTM();
          if (!m) return;
          const p = new DOMPoint(e.clientX, e.clientY).matrixTransform(m.inverse());
          xTo(p.x);
          yTo(p.y);
        };
        const el = ref.current!;
        el.addEventListener('pointermove', move);
        return () => el.removeEventListener('pointermove', move);
      });
      mm.add('(hover: none) and (prefers-reduced-motion: no-preference)', () => {
        const span = visibleWidth() * 0.22;
        // Portrait screens: keep the pair below the copy, over the horizon.
        const portrait = ref.current!.clientHeight > ref.current!.clientWidth;
        const [yA, yB] = portrait ? [545, 615] : [380, 470];
        gsap
          .timeline({ repeat: -1, yoyo: true, defaults: { ease: 'sine.inOut' }, onUpdate: apply })
          .fromTo(pos, { x: W / 2 - span }, { x: W / 2 + span, duration: 5 }, 0)
          .fromTo(pos, { y: yA }, { y: yB, duration: 2.5, repeat: 1, yoyo: true }, 0);
      });

      return () => window.removeEventListener('resize', fit);
    },
    { scope: ref },
  );

  return (
    <section ref={ref} className="look" data-theme="white" id="look">
      <svg ref={svg} className="look__art" viewBox={`0 0 ${W} ${H}`} preserveAspectRatio="xMidYMid slice" aria-hidden="true">
        <defs>
          <linearGradient id="glareSky" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0" stopColor="#ffffff" />
            <stop offset="0.7" stopColor="#ffe7e3" />
            <stop offset="1" stopColor="#ffd3cc" />
          </linearGradient>
          <radialGradient id="glareHaze" cx={SUN.x} cy={SUN.y} r="950" gradientUnits="userSpaceOnUse">
            <stop offset="0" stopColor="#fff" stopOpacity="1" />
            <stop offset="0.3" stopColor="#fff" stopOpacity="0.85" />
            <stop offset="1" stopColor="#fff" stopOpacity="0.15" />
          </radialGradient>
          <linearGradient id="polSky" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0" stopColor="#7a0907" />
            <stop offset="0.55" stopColor="#d80f0d" />
            <stop offset="1" stopColor="#ff6a5c" />
          </linearGradient>
          <linearGradient id="polSea" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0" stopColor="#5c0a08" />
            <stop offset="1" stopColor="#260302" />
          </linearGradient>
          <filter id="soft" x="-20%" y="-20%" width="140%" height="140%">
            <feGaussianBlur stdDeviation="18" />
          </filter>
          <clipPath id="lensClip">
            <path ref={clip} d={pair} />
          </clipPath>
        </defs>

        {/* Naked eye: washed out by glare */}
        <rect width={W} height={H} fill="url(#glareSky)" />
        <rect y={HORIZON} width={W} height={H - HORIZON} fill="#ffc4bc" />
        {rows.slice(0, 12).map((r, i) => (
          <path key={i} d={r.d} fill="none" stroke="#ffb1a7" strokeWidth={r.w} opacity={0.5} />
        ))}
        <circle cx={SUN.x} cy={SUN.y} r="110" fill="#fff" />
        <g filter="url(#soft)" fill="#fff">
          {Array.from({ length: 9 }, (_, i) => (
            <ellipse key={i} cx={SUN.x} cy={HORIZON + 30 + i * 36} rx={60 + i * 26} ry={12 + i * 2} />
          ))}
        </g>
        <rect width={W} height={H} fill="url(#glareHaze)" />

        {/* Through the lenses: polarized */}
        <g clipPath="url(#lensClip)">
          <rect width={W} height={H} fill="url(#polSky)" />
          <circle cx={SUN.x} cy={SUN.y} r="150" fill="none" stroke="#fff" strokeOpacity="0.3" strokeWidth="2" />
          <circle cx={SUN.x} cy={SUN.y} r="110" fill="#fff3ef" />
          <g fill="none" stroke="#fff" strokeWidth="4" strokeLinecap="round" strokeLinejoin="round">
            <path d="M560 250 l18 14 l18 -14" />
            <path d="M612 228 l12 9 l12 -9" />
            <path d="M650 270 l10 8 l10 -8" />
          </g>
          <rect y={HORIZON} width={W} height={H - HORIZON} fill="url(#polSea)" />
          {rows.map((r, i) => (
            <path key={i} d={r.d} fill="none" stroke="#e8100f" strokeWidth={r.w} opacity={r.o} />
          ))}
          <g fill="#fff">
            {rows.slice(0, 14).map((_, i) => {
              const y = HORIZON + 12 + i * i * 1.05 + i * 4;
              const w = 70 - i * 3 + (i % 3) * 18;
              return <rect key={i} x={SUN.x - w / 2 + ((i * 29) % 40) - 20} y={y} width={w} height={2 + i * 0.4} rx="2" opacity={0.9 - i * 0.04} />;
            })}
          </g>
          <g transform={`translate(390 ${HORIZON})`}>
            <path d="M-46 -4 L46 -4 L34 12 L-32 12 Z" fill="#fff" />
            <path d="M2 -8 L2 -132 L58 -10 Z" fill="#fff" />
            <path d="M-4 -12 L-4 -108 L-44 -14 Z" fill="#ffd9d4" />
          </g>
          <text x="470" y="470" className="look__secret">There was a boat.</text>
          <rect width={W} height={H} fill="#260302" opacity="0.1" />
        </g>

        <g ref={frame} className="look__frame">
          <path d={pair} fill="none" stroke="#5c0a08" strokeWidth="20" strokeLinejoin="round" />
          <path d="M-58 -52 Q0 -92 58 -52" fill="none" stroke="#5c0a08" strokeWidth="20" strokeLinecap="round" />
          <path d={pair} fill="none" stroke="#fff" strokeOpacity="0.35" strokeWidth="3" transform="translate(-3 -4)" />
        </g>
      </svg>

      <div className="look__copy">
        <h2 className="look__title">See what the glare was hiding.</h2>
        <p className="look__body">
          Polarized lenses block light that bounces off water, glass and tarmac.{' '}
          <span className="only-fine">Move the pair across the view to compare.</span>
          <span className="only-touch">Watch the pair cross the view to compare.</span>
        </p>
      </div>
    </section>
  );
}
