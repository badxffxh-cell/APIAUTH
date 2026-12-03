'use client';

import { useRef } from 'react';
import Lenis from 'lenis';
import { gsap } from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { SplitText } from 'gsap/SplitText';
import { useGSAP } from '@gsap/react';
import { addSegment, removeSegment, whenStageReady } from '@/lib/rig';
import { ORDER, prefersReduced, setHeaderTheme } from '@/lib/scroll';
import Stage from './Stage';
import Header from './Header';
import Hero from './Hero';
import Manifesto from './Manifesto';
import Polarized from './Polarized';
import Anatomy from './Anatomy';
import Collection from './Collection';
import Configurator from './Configurator';
import Specs from './Specs';
import Finale from './Finale';
import Labels from './Labels';

gsap.registerPlugin(ScrollTrigger, SplitText, useGSAP);

export const lenisRef: { current: Lenis | null } = { current: null };

export default function Experience() {
  const root = useRef<HTMLDivElement>(null);

  useGSAP(
    (_ctx, contextSafe) => {
      const reduced = prefersReduced();
      const html = document.documentElement;
      if ('scrollRestoration' in history) history.scrollRestoration = 'manual';
      window.scrollTo(0, 0);

      // ---- Smooth scroll: one loop shared with GSAP ---------------------------
      let lenis: Lenis | null = null;
      const raf = (time: number) => lenis?.raf(time * 1000);
      if (!reduced) {
        lenis = new Lenis({ duration: 1.15, smoothWheel: true });
        lenis.on('scroll', ScrollTrigger.update);
        gsap.ticker.add(raf);
        gsap.ticker.lagSmoothing(0);
        lenis.stop();
        lenisRef.current = lenis;
      }

      const onClick = (e: MouseEvent) => {
        const a = (e.target as HTMLElement).closest<HTMLAnchorElement>('a[href^="#"]');
        const id = a?.getAttribute('href');
        if (!a || !id || id.length < 2) return;
        const found = document.querySelector<HTMLElement>(id);
        if (!found) return;
        e.preventDefault();
        // A pinned section sits fixed at the top while pinned, so aim for its spacer instead.
        const parent = found.parentElement;
        const target = parent?.classList.contains('pin-spacer') ? parent : found;
        if (lenis) lenis.scrollTo(target, { duration: 1.6 });
        else target.scrollIntoView();
      };
      document.addEventListener('click', onClick);

      // ---- Header colour follows whatever sits under it -------------------------
      // A hit test below the header while the page moves. Enter/leave toggles went stale after
      // jumps, and while the scrubbed collection track was still catching up after the scroll.
      let moved = 0;
      const onMove = () => (moved = performance.now());
      const followTheme = () => {
        if (performance.now() - moved > 1600) return;
        const under = document
          .elementsFromPoint(window.innerWidth / 2, 40)
          .find((el) => !el.closest('.header'))
          ?.closest<HTMLElement>('[data-panel-theme], [data-theme]');
        setHeaderTheme(under?.dataset.panelTheme ?? under?.dataset.theme);
      };
      window.addEventListener('scroll', onMove, { passive: true });
      window.addEventListener('resize', onMove);
      gsap.ticker.add(followTheme);
      setHeaderTheme('red');

      // ---- Intro: loader counts, wipes away, the pair flies in and unfolds ------
      const intro = addSegment('intro', ORDER.intro, () =>
        // On phones the wordmark sits above the pair instead of behind it.
        window.innerWidth < 768
          ? { x: 0, y: -0.12, z: 0, rx: 0.12, ry: 0, rz: 0, s: 0.95 }
          : { x: 0, y: 0.03, z: 0, rx: 0.12, ry: 0, rz: 0, s: 1 },
      );
      const unfold = addSegment('unfold', ORDER.unfold, { fold: 0, shadow: 1 });
      const count = { v: 0 };
      const counter = root.current!.querySelector<HTMLElement>('.loader__count')!;
      const render = () => (counter.textContent = String(Math.round(count.v)).padStart(3, '0'));
      const counting = gsap.to(count, { v: 86, duration: reduced ? 0.01 : 1.6, ease: 'power2.out', onUpdate: render });

      const mark = SplitText.create('.hero__word', { type: 'chars', mask: 'chars', charsClass: 'char' });
      gsap.set(mark.chars, { yPercent: reduced ? 0 : 115 });
      gsap.set(['.header', '.hero__cta', '.hero__measure'], { autoAlpha: 0 });

      let cancelled = false;
      // contextSafe: everything created after the await is still reverted on unmount.
      const play = contextSafe!(() => {
        ScrollTrigger.refresh();
        counting.kill();
        // Lines are split only once the real fonts are in, so the breaks are right.
        const line = SplitText.create('.hero__line', { type: 'lines', mask: 'lines' });
        gsap.set(line.lines, { yPercent: reduced ? 0 : 110 });
        const tl = gsap.timeline({
          defaults: { ease: 'expo.out' },
          onComplete: () => {
            html.classList.remove('is-loading');
            lenis?.start();
          },
        });
        if (reduced) {
          tl.to(count, { v: 100, duration: 0.01, onUpdate: render })
            .to('.loader', { autoAlpha: 0, duration: 0.3, ease: 'none' })
            .set([intro, unfold], { t: 1 }, 0)
            .set(['.header', '.hero__cta', '.hero__measure'], { autoAlpha: 1 }, 0);
          return;
        }
        tl.to(count, { v: 100, duration: 0.5, ease: 'power3.inOut', onUpdate: render })
          .to('.loader', { clipPath: 'inset(0% 0% 100% 0%)', duration: 1.1, ease: 'expo.inOut' }, '+=0.05')
          .to(mark.chars, { yPercent: 0, duration: 1.3, stagger: 0.055 }, '-=0.55')
          .to(intro, { t: 1, duration: 2.1, ease: 'expo.out' }, '<0.1')
          .to(unfold, { t: 1, duration: 1.1, ease: 'power3.inOut' }, '-=1.1')
          .to(line.lines, { yPercent: 0, duration: 1.1, stagger: 0.08 }, '<')
          .fromTo('.header', { autoAlpha: 0, y: -16 }, { autoAlpha: 1, y: 0, duration: 0.9 }, '<0.1')
          .fromTo('.hero__cta', { autoAlpha: 0, y: 24 }, { autoAlpha: 1, y: 0, duration: 0.9 }, '<0.1')
          .fromTo('.hero__measure', { autoAlpha: 0 }, { autoAlpha: 1, duration: 1.2, ease: 'power1.out' }, '<0.2');
      });
      Promise.all([
        document.fonts.ready,
        whenStageReady(),
        new Promise((r) => setTimeout(r, reduced ? 0 : 900)),
      ]).then(() => !cancelled && play());

      return () => {
        cancelled = true;
        document.removeEventListener('click', onClick);
        window.removeEventListener('scroll', onMove);
        window.removeEventListener('resize', onMove);
        gsap.ticker.remove(followTheme);
        gsap.ticker.remove(raf);
        lenis?.destroy();
        lenisRef.current = null;
        removeSegment(intro);
        removeSegment(unfold);
      };
    },
    { scope: root },
  );

  return (
    <div ref={root} className="site">
      <div className="loader" aria-hidden="true">
        <p className="loader__note">Polishing the lenses</p>
        <p className="loader__count">000</p>
      </div>
      <Stage />
      <Labels />
      <Header />
      <main>
        <Hero />
        <Manifesto />
        <Polarized />
        <Anatomy />
        <Collection />
        <Configurator />
        <Specs />
        <Finale />
      </main>
    </div>
  );
}
