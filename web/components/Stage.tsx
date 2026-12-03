'use client';

import { useEffect, useRef } from 'react';
import { gsap } from 'gsap';
import { markStageReady } from '@/lib/rig';
import { prefersReduced } from '@/lib/scroll';

/** Fixed, transparent WebGL layer. Pointer-events pass through to the page. */
export default function Stage() {
  const ref = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    let disposed = false;
    let cleanup = () => {};

    import('@/lib/stage')
      .then(async ({ createStage }) => {
        if (disposed || !ref.current) return;
        const stage = createStage(ref.current, { reduced: prefersReduced() });
        await stage.warm();
        if (disposed) {
          stage.dispose();
          return;
        }
        // One loop for everything: GSAP's ticker drives Lenis, ScrollTrigger and WebGL.
        const tick = (time: number, deltaMs: number) => stage.tick(time, deltaMs / 1000);
        gsap.ticker.add(tick);
        const onResize = () => stage.resize();
        window.addEventListener('resize', onResize);
        ref.current?.classList.add('is-live');
        markStageReady();
        cleanup = () => {
          gsap.ticker.remove(tick);
          window.removeEventListener('resize', onResize);
          stage.dispose();
        };
      })
      .catch((err) => {
        console.warn('WebGL stage unavailable', err);
        markStageReady(); // never hold the page hostage to WebGL
      });

    return () => {
      disposed = true;
      cleanup();
    };
  }, []);

  return <canvas ref={ref} className="stage" aria-hidden="true" />;
}
