'use client';

import { useRef } from 'react';
import { gsap } from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { useGSAP } from '@gsap/react';
import { removeSegment } from '@/lib/rig';
import { MEDIA, scrubSegment } from '@/lib/scroll';
import Magnetic from './Magnetic';

gsap.registerPlugin(ScrollTrigger);

const WORDS = ['Rayban', 'Rayban']; // even count per half keeps the loop seamless

export default function Finale() {
  const ref = useRef<HTMLDivElement>(null);

  useGSAP(
    () => {
      const mm = gsap.matchMedia();
      mm.add(MEDIA, (ctx) => {
        const { isDesktop, reduce } = ctx.conditions as Record<string, boolean>;
        const section = ref.current!.querySelector<HTMLElement>('.finale')!;
        const footer = ref.current!.querySelector<HTMLElement>('.footer')!;
        let footerH = footer.offsetHeight;

        const segs = [
          scrubSegment(
            'finaleIn',
            { x: 0, y: isDesktop ? 0.1 : 0.16, z: 0, s: isDesktop ? 0.95 : 0.84, rx: 0.12, ry: 0, rz: 0, explode: 0, shadow: 1, invert: 1 },
            { trigger: section, start: 'top bottom', end: 'top top' },
            reduce,
          ),
          scrubSegment(
            'finaleClose',
            { fold: 1, rx: 0.5, y: isDesktop ? 0.14 : 0.2, s: isDesktop ? 0.8 : 0.72 },
            { trigger: section, start: 'top top', end: 'bottom bottom' },
            reduce,
          ),
          // Footer pushes the folded pair up the page as if it sat on the section.
          scrubSegment(
            'footerOut',
            () => ({ y: (isDesktop ? 0.14 : 0.2) + (2 * footerH) / window.innerHeight }),
            {
              trigger: footer,
              start: 'top bottom',
              end: 'bottom bottom',
              onRefresh: () => (footerH = footer.offsetHeight),
            },
            reduce,
            'none',
          ),
        ];

        if (!reduce) {
          const track = section.querySelector('.marquee__track');
          const loop = gsap.to(track, { xPercent: -50, duration: 26, ease: 'none', repeat: -1 });
          const skewTo = gsap.quickTo(track, 'skewX', { duration: 0.5, ease: 'power3' });
          const settle = gsap.delayedCall(0.15, () => skewTo(0)).pause();
          ScrollTrigger.create({
            trigger: section,
            start: 'top bottom',
            end: 'bottom top',
            onUpdate: (self) => {
              const v = self.getVelocity();
              skewTo(gsap.utils.clamp(-12, 12, v / -260));
              loop.timeScale(1 + Math.min(6, Math.abs(v) / 500));
              gsap.to(loop, { timeScale: 1, duration: 1.4, ease: 'power2.out', overwrite: true });
              settle.restart(true);
            },
          });
        }
        return () => segs.forEach(removeSegment);
      });
    },
    { scope: ref },
  );

  return (
    <div ref={ref}>
      <section className="finale" data-theme="red" id="finale">
        <div className="finale__sticky">
          <div className="marquee" aria-hidden="true" translate="no">
            <div className="marquee__track">
              {[...WORDS, ...WORDS].map((w, i) => (
                <span key={i} className={i % 2 ? 'marquee__word marquee__word--outline' : 'marquee__word'}>
                  {w}
                </span>
              ))}
            </div>
          </div>
          <div className="finale__copy">
            <h2 className="finale__title">Find a pair you&rsquo;ll be recognized by.</h2>
            <div className="finale__actions">
              <Magnetic>
                <a className="btn btn--light" href="#configure">
                  Find your pair
                </a>
              </Magnetic>
              <a className="link" href="#stores">
                Find a store
              </a>
            </div>
          </div>
        </div>
      </section>

      <footer className="footer" data-theme="ox" id="stores">
        <div className="footer__grid">
          <p className="footer__mark" translate="no">
            Rayban
          </p>
          <nav aria-label="Shop">
            <h3>Shop</h3>
            <a href="#collection">Sunglasses</a>
            <a href="#configure">Build your pair</a>
            <a href="#specs">Prescription lenses</a>
          </nav>
          <nav aria-label="Help">
            <h3>Help</h3>
            <a href="#specs">Warranty</a>
            <a href="#configure">Shipping and returns</a>
            <a href="#stores">Find a store</a>
          </nav>
          <nav aria-label="About">
            <h3>About</h3>
            <a href="#anatomy">How a pair is built</a>
            <a href="#look">Polarized lenses</a>
            <a href="#about">Our workshop</a>
          </nav>
        </div>
        <p className="footer__legal">
          Design concept for a landing page. Not an official site of any eyewear brand; products and prices are
          illustrative.
        </p>
      </footer>
    </div>
  );
}
