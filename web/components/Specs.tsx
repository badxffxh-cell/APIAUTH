'use client';

import { useRef } from 'react';
import { gsap } from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { useGSAP } from '@gsap/react';

gsap.registerPlugin(ScrollTrigger);

const LAYERS = [
  { name: 'Water-repellent coat', h: 6, c: '#ffb3aa' },
  { name: 'Anti-reflective coat', h: 6, c: '#ff6a5c' },
  { name: 'Mineral glass', h: 26, c: '#e8100f' },
  { name: 'Polarizing film', h: 7, c: '#5c0a08' },
  { name: 'Mineral glass', h: 26, c: '#e8100f' },
  { name: 'Scratch-resistant coat', h: 6, c: '#ff6a5c' },
  { name: 'Anti-reflective coat', h: 6, c: '#ffb3aa' },
];

function LensSection() {
  let y = 92;
  return (
    <svg className="lens-diagram" viewBox="0 0 520 210" role="img" aria-label="Cross-section of a lens showing seven layers">
      {LAYERS.map((l, i) => {
        const top = y;
        y += l.h + 3;
        const mid = top + l.h / 2;
        return (
          <path
            key={i}
            className="lens-diagram__band"
            d={`M24 ${mid + 34} Q260 ${mid - 46} 496 ${mid + 34}`}
            fill="none"
            stroke={l.c}
            strokeWidth={l.h}
            strokeLinecap="round"
          />
        );
      })}
    </svg>
  );
}

export default function Specs() {
  const ref = useRef<HTMLElement>(null);

  useGSAP(
    () => {
      const mm = gsap.matchMedia();
      mm.add('(prefers-reduced-motion: no-preference)', () => {
        const cells = gsap.utils.toArray<HTMLElement>('.spec');
        gsap.set(cells, { clipPath: 'inset(100% 0% 0% 0%)' });
        gsap.set('.lens-diagram__band', { scaleX: 0, transformOrigin: '0% 50%' });
        ScrollTrigger.batch(cells, {
          start: 'top 85%',
          once: true,
          onEnter: (batch) => {
            gsap.to(batch, { clipPath: 'inset(0% 0% 0% 0%)', duration: 1.2, stagger: 0.12, ease: 'expo.out' });
            gsap.from(batch, { y: 60, duration: 1.2, stagger: 0.12, ease: 'expo.out' });
            batch.forEach((cell) => {
              cell.querySelectorAll<HTMLElement>('[data-count]').forEach((el) => {
                const target = Number(el.dataset.count);
                const n = { v: 0 };
                gsap.to(n, {
                  v: target,
                  duration: 1.6,
                  ease: 'power3.out',
                  delay: 0.2,
                  onUpdate: () => (el.textContent = Math.round(n.v).toLocaleString('en-US')),
                });
              });
              const bands = cell.querySelectorAll('.lens-diagram__band');
              if (bands.length) gsap.to(bands, { scaleX: 1, duration: 1.1, stagger: 0.08, ease: 'expo.out', delay: 0.3 });
            });
          },
        });
      });
    },
    { scope: ref },
  );

  return (
    <section ref={ref} className="specs" data-theme="white" id="specs">
      <h2 className="specs__title">What you&rsquo;re paying for</h2>
      <div className="specs__grid">
        <article className="spec spec--lens">
          <LensSection />
          <div>
            <h3 className="spec__head">Seven layers in 2.2 mm</h3>
            <ol className="spec__layers">
              {LAYERS.map((l, i) => (
                <li key={i}>{l.name}</li>
              ))}
            </ol>
          </div>
        </article>
        <article className="spec spec--red">
          <p className="spec__big">UV400</p>
          <p className="spec__text">Blocks all UVA and UVB light, up to 400 nanometres.</p>
        </article>
        <article className="spec spec--line">
          <p className="spec__big">
            <span data-count="3">3</span> days
          </p>
          <p className="spec__text">of tumbling in wood chips before each frame is polished by hand.</p>
        </article>
        <article className="spec spec--ox">
          <p className="spec__big">
            <span data-count="20000">20,000</span>
          </p>
          <p className="spec__text">open-and-close cycles survived by every hinge in testing.</p>
        </article>
        <article className="spec spec--red">
          <p className="spec__big">
            <span data-count="2">2</span> years
          </p>
          <p className="spec__text">of warranty on frames and lenses, with free adjustments at any optician.</p>
        </article>
        <article className="spec spec--wide">
          <p className="spec__big">Rx</p>
          <p className="spec__text">
            Every frame on this page takes prescription lenses, single-vision or progressive, from $90.
          </p>
        </article>
      </div>
    </section>
  );
}
