'use client';

import { useEffect, useRef, useState, type CSSProperties } from 'react';
import { gsap } from 'gsap';
import { useGSAP } from '@gsap/react';
import { FRAME_SWATCHES, LENS_SWATCHES, MODELS } from '@/lib/content';
import { choice, hexToRgb, look, removeSegment } from '@/lib/rig';
import { MEDIA, prefersReduced, scrubSegment } from '@/lib/scroll';
import Magnetic from './Magnetic';

export default function Configurator() {
  const ref = useRef<HTMLElement>(null);
  const [model, setModel] = useState(0);
  const [frame, setFrame] = useState(0);
  const [lens, setLens] = useState(0);
  const [added, setAdded] = useState(false);

  const { contextSafe } = useGSAP(
    () => {
      const mm = gsap.matchMedia();
      mm.add(MEDIA, (ctx) => {
        const { isDesktop, reduce } = ctx.conditions as Record<string, boolean>;
        const section = ref.current!;
        const segs = [
          scrubSegment(
            'configIn',
            () => ({
              x: isDesktop ? -0.47 : 0,
              y: isDesktop ? -0.02 : 0.52,
              z: 0,
              s: isDesktop ? 0.74 : 0.7,
              rx: 0.2,
              ry: 0.42,
              rz: 0,
              explode: 0,
              fold: 0,
              model: choice.model,
              customize: 1,
              shadow: isDesktop ? 1 : 0,
              invert: 0,
            }),
            { trigger: section, start: 'top bottom', end: isDesktop ? 'top top' : 'top 10%' },
            reduce,
          ),
          scrubSegment(
            'configOut',
            { y: -1.9, s: 0.6, rx: -0.5, shadow: 0 },
            { trigger: section, start: 'bottom 85%', end: 'bottom top' },
            reduce,
          ),
        ];
        return () => segs.forEach(removeSegment);
      });
    },
    { scope: ref },
  );

  const duration = () => (prefersReduced() ? 0 : 0.9);

  const pickModel = contextSafe((i: number) => {
    setModel(i);
    gsap.to(choice, { model: i, duration: prefersReduced() ? 0 : 1.4, ease: 'power3.inOut', overwrite: true });
  });
  const pickFrame = contextSafe((i: number) => {
    setFrame(i);
    const s = FRAME_SWATCHES[i];
    gsap.to(look.frame, { ...hexToRgb(s.hex), duration: duration(), ease: 'power2.inOut', overwrite: true });
    gsap.to(look, { clarity: s.clarity, duration: duration(), ease: 'power2.inOut', overwrite: 'auto' });
  });
  const pickLens = contextSafe((i: number) => {
    setLens(i);
    const s = LENS_SWATCHES[i];
    gsap.to(look.lens, { ...hexToRgb(s.hex), duration: duration(), ease: 'power2.inOut', overwrite: true });
    gsap.to(look, { mirror: s.mirror, duration: duration(), ease: 'power2.inOut', overwrite: 'auto' });
  });

  // "Build a Pilot" buttons in the collection land here.
  useEffect(() => {
    const onChoose = (e: Event) => pickModel((e as CustomEvent<number>).detail);
    window.addEventListener('model:choose', onChoose);
    return () => window.removeEventListener('model:choose', onChoose);
  }, [pickModel]);

  useEffect(() => setAdded(false), [model, frame, lens]);

  const m = MODELS[model];
  const f = FRAME_SWATCHES[frame];
  const l = LENS_SWATCHES[lens];
  const price = m.price + (l.mirror ? 20 : 0);
  // Text that changes is keyed by its content. Chrome's page translator swaps text nodes out
  // for its own, so React must remount changed text rather than patch nodes no longer on the page.
  const summary = `${m.name} ${m.lensWidth} in ${f.name.toLowerCase()}, with ${l.name.toLowerCase()} lenses`;
  const bagLabel = added ? 'Added to bag' : 'Add to bag';
  const note = added ? `${m.name} ${m.lensWidth} added. Free shipping and returns.` : 'Free shipping and 30-day returns.';

  const addToBag = () => {
    setAdded(true);
    window.dispatchEvent(new CustomEvent('bag:add'));
  };

  return (
    <section ref={ref} className="config" data-theme="blush" id="configure">
      <div className="config__stage" aria-hidden="true" />
      <div className="config__panel">
        <h2 className="config__title">Build your pair</h2>

        <fieldset className="opt">
          <legend className="opt__legend">Shape</legend>
          <div className="opt__row">
            {MODELS.map((mm, i) => (
              <button
                key={mm.id}
                type="button"
                className="chip"
                translate="no"
                aria-pressed={model === i}
                onClick={() => pickModel(i)}
              >
                {mm.name}
              </button>
            ))}
          </div>
        </fieldset>

        <fieldset className="opt">
          <legend className="opt__legend">
            Frame{' '}
            <span className="opt__value" translate="no">
              {f.name}
            </span>
          </legend>
          <div className="opt__row">
            {FRAME_SWATCHES.map((s, i) => (
              <button
                key={s.id}
                type="button"
                className={`swatch${s.clarity ? ' swatch--clear' : ''}`}
                style={{ '--swatch': s.hex } as CSSProperties}
                aria-pressed={frame === i}
                aria-label={s.name}
                onClick={() => pickFrame(i)}
              />
            ))}
          </div>
        </fieldset>

        <fieldset className="opt">
          <legend className="opt__legend">
            Lens{' '}
            <span className="opt__value" translate="no">
              {l.name}
            </span>
          </legend>
          <div className="opt__row">
            {LENS_SWATCHES.map((s, i) => (
              <button
                key={s.id}
                type="button"
                className={`swatch swatch--lens${s.mirror ? ' swatch--mirror' : ''}`}
                style={{ '--swatch': s.hex } as CSSProperties}
                aria-pressed={lens === i}
                aria-label={s.name}
                onClick={() => pickLens(i)}
              />
            ))}
          </div>
        </fieldset>

        <div className="config__total">
          <p key={summary} className="config__summary">
            <span translate="no">
              {m.name} {m.lensWidth}
            </span>{' '}
            in <span translate="no">{f.name.toLowerCase()}</span>, with{' '}
            <span translate="no">{l.name.toLowerCase()}</span> lenses
          </p>
          <p className="config__price" translate="no">
            ${price}
          </p>
        </div>

        <Magnetic>
          <button type="button" className="btn btn--red" onClick={addToBag}>
            <span key={bagLabel}>{bagLabel}</span>
          </button>
        </Magnetic>
        <p className="config__note" role="status" aria-live="polite">
          <span key={note}>{note}</span>
        </p>
      </div>
    </section>
  );
}
