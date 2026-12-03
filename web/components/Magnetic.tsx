'use client';

import { useRef, type ReactNode } from 'react';
import { gsap } from 'gsap';
import { useGSAP } from '@gsap/react';

/** The outer span is a still hit-area; the inner span is pulled toward the pointer. */
export default function Magnetic({ children, strength = 0.4 }: { children: ReactNode; strength?: number }) {
  const outer = useRef<HTMLSpanElement>(null);
  const inner = useRef<HTMLSpanElement>(null);

  useGSAP(
    () => {
      const mm = gsap.matchMedia();
      mm.add('(hover: hover) and (pointer: fine) and (prefers-reduced-motion: no-preference)', () => {
        const el = outer.current!;
        const xTo = gsap.quickTo(inner.current, 'x', { duration: 0.9, ease: 'elastic.out(1, 0.45)' });
        const yTo = gsap.quickTo(inner.current, 'y', { duration: 0.9, ease: 'elastic.out(1, 0.45)' });
        const move = (e: PointerEvent) => {
          const r = el.getBoundingClientRect();
          xTo((e.clientX - (r.left + r.width / 2)) * strength);
          yTo((e.clientY - (r.top + r.height / 2)) * strength);
        };
        const leave = () => {
          xTo(0);
          yTo(0);
        };
        el.addEventListener('pointermove', move);
        el.addEventListener('pointerleave', leave);
        return () => {
          el.removeEventListener('pointermove', move);
          el.removeEventListener('pointerleave', leave);
        };
      });
    },
    { scope: outer },
  );

  return (
    <span ref={outer} className="magnetic">
      <span ref={inner} className="magnetic__inner">
        {children}
      </span>
    </span>
  );
}
