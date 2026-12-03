'use client';

import { useRef } from 'react';
import { gsap } from 'gsap';
import { useGSAP } from '@gsap/react';
import { removeSegment } from '@/lib/rig';
import { MEDIA, scrubSegment } from '@/lib/scroll';
import Magnetic from './Magnetic';

export default function Hero() {
  const ref = useRef<HTMLElement>(null);

  useGSAP(
    () => {
      const mm = gsap.matchMedia();
      mm.add(MEDIA, (ctx) => {
        const { isDesktop, reduce } = ctx.conditions as Record<string, boolean>;
        const range = { trigger: ref.current, start: 'top top', end: 'bottom top' };
        const seg = scrubSegment(
          'heroOut',
          isDesktop
            ? { x: 0.5, y: -0.08, s: 0.74, rx: 0.32, ry: -0.8, rz: -0.06, invert: 0 }
            : { x: 0.04, y: 1.7, s: 0.6, rx: 0.32, ry: -0.55, invert: 0 },
          range,
          reduce,
        );
        if (!reduce) gsap.to('.hero__mark', { yPercent: 45, ease: 'none', scrollTrigger: { ...range, scrub: true } });
        // The copy fades out before it reaches the header. With reduced motion it fades without drifting.
        gsap.to(['.hero__foot', '.hero__measure'], {
          yPercent: reduce ? 0 : -40,
          autoAlpha: 0,
          ease: 'none',
          scrollTrigger: { ...range, end: '55% top', scrub: true },
        });
        return () => removeSegment(seg);
      });
    },
    { scope: ref },
  );

  return (
    <section ref={ref} className="hero" data-theme="red" id="top">
      <h1 className="hero__mark" translate="no">
        <span className="hero__word">Rayban</span>
      </h1>
      <div className="hero__foot">
        <p className="hero__line">Acetate, steel and dark glass, built to be noticed from across the street.</p>
        <div className="hero__cta">
          <Magnetic>
            <a className="btn btn--light" href="#collection">
              Shop sunglasses
            </a>
          </Magnetic>
        </div>
      </div>
      <p className="hero__measure">
        <span className="hero__model" translate="no">
          Block 50
        </span>
        <span className="sr-only">Lens 50 mm, bridge 22 mm, temple 145 mm.</span>
        <span aria-hidden="true">50□22 145</span>
      </p>
    </section>
  );
}
