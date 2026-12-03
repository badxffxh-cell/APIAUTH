'use client';

import { useRef } from 'react';
import { gsap } from 'gsap';
import { SplitText } from 'gsap/SplitText';
import { useGSAP } from '@gsap/react';
import { MEDIA } from '@/lib/scroll';

gsap.registerPlugin(SplitText);

export default function Manifesto() {
  const ref = useRef<HTMLElement>(null);

  useGSAP(
    () => {
      const mm = gsap.matchMedia();
      mm.add(MEDIA, (ctx) => {
        if (ctx.conditions?.reduce) return;
        const split = SplitText.create('.manifesto__text', { type: 'words' });
        gsap.fromTo(
          split.words,
          { opacity: 0.14 },
          {
            opacity: 1,
            stagger: 0.12,
            ease: 'none',
            scrollTrigger: { trigger: '.manifesto__text', start: 'top 78%', end: 'bottom 55%', scrub: true },
          },
        );
      });
    },
    { scope: ref },
  );

  return (
    <section ref={ref} className="manifesto" data-theme="white" id="about">
      <p className="manifesto__text">
        Most sunglasses are designed to disappear on your face. Ours are designed to be remembered: thick red acetate,
        polished by hand for three days, and lenses dark enough that nobody sees you looking.
      </p>
      <p className="manifesto__sign">Every pair is assembled in our workshop, then checked by hand before it ships.</p>
    </section>
  );
}
