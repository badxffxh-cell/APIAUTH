'use client';

import { useRef } from 'react';
import { gsap } from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { useGSAP } from '@gsap/react';
import { PARTS } from '@/lib/content';
import { addSegment, removeSegment } from '@/lib/rig';
import { MEDIA, ORDER, scrubSegment } from '@/lib/scroll';

export default function Anatomy() {
  const ref = useRef<HTMLElement>(null);

  useGSAP(
    () => {
      const mm = gsap.matchMedia();
      mm.add(MEDIA, (ctx) => {
        const { isDesktop, reduce } = ctx.conditions as Record<string, boolean>;
        const section = ref.current!;
        const layer = document.querySelector<HTMLElement>('.labels')!;
        const steps = gsap.utils.toArray<HTMLElement>('.step');
        const labelEls = gsap.utils.toArray<HTMLElement>('.label', layer);

        let active = -1;
        const setActive = (i: number) => {
          if (i === active) return;
          active = i;
          steps.forEach((s, k) => s.classList.toggle('is-active', k === i));
          labelEls.forEach((l) => l.classList.toggle('is-active', l.dataset.anchor === PARTS[i]?.id));
        };
        setActive(0);

        const segs = [
          scrubSegment(
            'anatomyIn',
            isDesktop
              ? { x: 0.27, y: -0.04, z: 0, s: 0.9, rx: 0.2, ry: -0.35, rz: 0, shadow: 0.5 }
              : { x: 0, y: 0.14, z: 0, s: 0.8, rx: 0.2, ry: -0.35, rz: 0, shadow: 0 },
            { trigger: section, start: 'top bottom', end: 'top top' },
            reduce,
          ),
        ];

        if (reduce) {
          // Static: exploded pair, every part described at once.
          section.classList.add('is-static');
          const seg = scrubSegment(
            'anatomyA',
            { explode: 1, rx: 0.4, ry: -0.7, x: isDesktop ? 0.5 : 0, s: 0.6, shadow: 0 },
            // Same range as anatomyIn, so both switch together in a single fade.
            { trigger: section, start: 'top bottom', end: 'top top' },
            true,
          );
          segs.push(seg);
          ScrollTrigger.create({
            trigger: section,
            start: 'top 40%',
            end: 'bottom 60%',
            onToggle: (self) => gsap.set(layer, { autoAlpha: self.isActive ? 1 : 0 }),
          });
          return () => {
            section.classList.remove('is-static');
            segs.forEach(removeSegment);
          };
        }

        const tl = gsap.timeline({
          defaults: { ease: 'power2.inOut' },
          scrollTrigger: {
            trigger: section,
            start: 'top top',
            end: '+=340%',
            pin: true,
            scrub: 1,
            onUpdate: (self) => setActive(Math.min(PARTS.length - 1, Math.floor(self.progress * 4.6 - 0.3))),
            onToggle: (self) => !self.isActive && gsap.to(layer, { autoAlpha: 0, duration: 0.3, overwrite: true }),
          },
        });

        // These two are driven by the pinned timeline rather than their own triggers.
        const explode = addSegment('anatomyA', ORDER.anatomyA, { explode: 1, rx: 0.45, ry: -0.78, s: isDesktop ? 0.76 : 0.6, shadow: 0 });
        const settle = addSegment('anatomyB', ORDER.anatomyB, { explode: 0, rx: 0.1, ry: 0.45, s: isDesktop ? 0.95 : 0.72, shadow: isDesktop ? 0.5 : 0 });
        segs.push(explode, settle);

        tl.to(explode, { t: 1, duration: 1.2 }, 0)
          .fromTo(layer, { autoAlpha: 0 }, { autoAlpha: 1, duration: 0.4 }, 0.6)
          .fromTo('.ruler__fill', { scaleX: 0 }, { scaleX: 1, duration: 4.4, ease: 'none' }, 0);

        steps.forEach((step, i) => {
          if (i === 0) return;
          tl.fromTo(steps[i - 1], { autoAlpha: 1, y: 0 }, { autoAlpha: 0, y: -40, duration: 0.35, immediateRender: false }, i)
            .fromTo(step, { autoAlpha: 0, y: 40 }, { autoAlpha: 1, y: 0, duration: 0.35 }, i + 0.15);
        });

        tl.to(layer, { autoAlpha: 0, duration: 0.3 }, 3.55).to(settle, { t: 1, duration: 0.9 }, 3.5);

        return () => segs.forEach(removeSegment);
      });
    },
    { scope: ref },
  );

  return (
    <section ref={ref} className="anatomy" data-theme="white" id="anatomy">
      <div className="anatomy__inner">
        <h2 className="anatomy__title">How a pair is built</h2>
        <div className="anatomy__steps">
          {PARTS.map((p) => (
            <article key={p.id} className="step">
              <h3 className="step__name">{p.label}</h3>
              <p className="step__title">{p.title}</p>
              <p className="step__body">{p.body}</p>
              <p className="step__spec">{p.spec}</p>
            </article>
          ))}
        </div>
        <div className="ruler" aria-hidden="true">
          <div className="ruler__ticks">
            <div className="ruler__fill" />
          </div>
          <div className="ruler__nums">
            <span>0</span>
            <span>50</span>
            <span>100</span>
            <span>145 mm</span>
          </div>
        </div>
      </div>
    </section>
  );
}
