'use client';

import { useRef } from 'react';
import { gsap } from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { SplitText } from 'gsap/SplitText';
import { useGSAP } from '@gsap/react';
import { MODELS } from '@/lib/content';
import { addSegment, removeSegment } from '@/lib/rig';
import { MEDIA, ORDER, scrubSegment, setHeaderTheme } from '@/lib/scroll';

gsap.registerPlugin(ScrollTrigger, SplitText);

export const chooseModel = (i: number) => window.dispatchEvent(new CustomEvent('model:choose', { detail: i }));

export default function Collection() {
  const ref = useRef<HTMLElement>(null);

  useGSAP(
    () => {
      const mm = gsap.matchMedia();
      mm.add(MEDIA, (ctx) => {
        const { isDesktop, reduce } = ctx.conditions as Record<string, boolean>;
        const section = ref.current!;
        const track = section.querySelector<HTMLElement>('.collection__track')!;
        const panels = gsap.utils.toArray<HTMLElement>('.panel');
        const horizontal = isDesktop && !reduce;
        const segs = [
          scrubSegment(
            'collectionIn',
            isDesktop
              ? { x: 0.38, y: -0.02, z: 0, s: 0.86, rx: 0.16, ry: -0.42, rz: 0, explode: 0, shadow: 0.9, invert: 1 }
              : { x: 0, y: 0.44, z: 0, s: 0.8, rx: 0.2, ry: -0.42, rz: 0, explode: 0, shadow: 0, invert: 1 },
            { trigger: section, start: 'top bottom', end: 'top top' },
            reduce,
          ),
        ];

        // Which panel is showing drives the model: a continuous morph, or a hard switch with reduced motion.
        let shown = 0;
        const morph = addSegment('collection', ORDER.collection, () =>
          reduce ? { model: shown, spin: 0 } : { model: MODELS.length - 1, spin: MODELS.length - 1 },
        );
        segs.push(morph);

        if (horizontal) {
          section.classList.add('is-horizontal');
          const distance = () => track.scrollWidth - window.innerWidth;
          const slide = gsap.to(track, {
            x: () => -distance(),
            ease: 'none',
            scrollTrigger: {
              trigger: section,
              start: 'top top',
              end: () => `+=${distance()}`,
              pin: true,
              scrub: 1,
              invalidateOnRefresh: true,
            },
          });
          gsap.to(morph, {
            t: 1,
            ease: 'none',
            scrollTrigger: { trigger: section, start: 'top top', end: () => `+=${distance()}`, scrub: 1 },
          });

          panels.forEach((panel) => {
            const size = panel.querySelector('.panel__size');
            gsap.fromTo(
              size,
              { xPercent: 25 },
              {
                xPercent: -25,
                ease: 'none',
                scrollTrigger: { trigger: panel, containerAnimation: slide, start: 'left right', end: 'right left', scrub: true },
              },
            );
            const name = SplitText.create(panel.querySelector('.panel__name'), { type: 'chars', mask: 'chars' });
            gsap.from(name.chars, {
              yPercent: 110,
              stagger: 0.04,
              duration: 0.9,
              ease: 'expo.out',
              scrollTrigger: {
                trigger: panel,
                containerAnimation: slide,
                start: 'left 65%',
                toggleActions: 'play none none reverse',
              },
            });
            ScrollTrigger.create({
              trigger: panel,
              containerAnimation: slide,
              start: 'left 50%',
              end: 'right 50%',
              onToggle: (self) => self.isActive && setHeaderTheme(panel.dataset.panelTheme),
            });
          });
        } else {
          if (reduce) {
            ScrollTrigger.create({
              trigger: section,
              start: 'top 50%',
              end: 'bottom 50%',
              onUpdate: (self) => (morph.t = self.progress > 0 ? 1 : 0),
              onRefresh: (self) => (morph.t = self.progress > 0 ? 1 : 0),
            });
          } else {
            gsap.to(morph, {
              t: 1,
              ease: 'none',
              scrollTrigger: { trigger: section, start: 'top top', end: 'bottom bottom', scrub: 1 },
            });
          }
          panels.forEach((panel, i) => {
            ScrollTrigger.create({
              trigger: panel,
              start: 'top 40px',
              end: 'bottom 40px',
              onToggle: (self) => {
                if (!self.isActive) return;
                setHeaderTheme(panel.dataset.panelTheme);
                shown = i;
              },
            });
          });
        }

        return () => {
          section.classList.remove('is-horizontal');
          segs.forEach(removeSegment);
        };
      });
    },
    { scope: ref },
  );

  return (
    <section ref={ref} className="collection" id="collection" aria-label="The collection">
      <div className="collection__track">
        {MODELS.map((m, i) => (
          <article key={m.id} className={`panel panel--${m.theme}`} data-panel-theme={m.theme}>
            <p className="panel__size" aria-hidden="true">
              {m.lensWidth}
            </p>
            <div className="panel__copy">
              <p className="panel__count">
                {i + 1} of {MODELS.length}
              </p>
              <h3 className="panel__name" translate="no">
                {m.name}
              </h3>
              <p className="panel__blurb">{m.blurb}</p>
              <dl className="panel__meta">
                <div>
                  <dt>Size</dt>
                  <dd>{m.measure}</dd>
                </div>
                <div>
                  <dt>From</dt>
                  <dd>${m.price}</dd>
                </div>
              </dl>
              <a className="btn btn--line" href="#configure" onClick={() => chooseModel(i)}>
                Build a <span translate="no">{m.name}</span>
              </a>
            </div>
          </article>
        ))}
      </div>
    </section>
  );
}
