import { gsap } from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { addSegment, removeSegment, type Segment } from './rig';

gsap.registerPlugin(ScrollTrigger);

/** Order in which segments fold into the final pose (top of page to bottom). */
export const ORDER = {
  intro: 0,
  unfold: 1,
  heroOut: 10,
  lookIn: 20,
  anatomyIn: 30,
  anatomyA: 31,
  anatomyB: 32,
  collectionIn: 40,
  collection: 41,
  configIn: 50,
  configOut: 51,
  finaleIn: 60,
  finaleClose: 61,
  footerOut: 62,
} as const;

export const MEDIA = {
  isDesktop: '(min-width: 768px)',
  isMobile: '(max-width: 767px)',
  reduce: '(prefers-reduced-motion: reduce)',
};

export const prefersReduced = () =>
  typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;

/**
 * Bind a pose segment to a scroll range. Smooth scrub normally. With reduced motion the
 * segment is simply off or on: it switches past the middle of the range and the stage
 * fades the pair across instead of moving it. The dead band around the middle stops it
 * flipping back and forth when the scroll comes to rest near the switch.
 */
export function scrubSegment(
  id: keyof typeof ORDER,
  pose: Segment['pose'],
  trigger: ScrollTrigger.Vars,
  reduced: boolean,
  ease = 'power2.inOut',
) {
  const seg = addSegment(id, ORDER[id], pose);
  if (reduced) {
    const { onUpdate, onRefresh } = trigger;
    ScrollTrigger.create({
      ...trigger,
      onUpdate: (self) => {
        if (self.progress > 0.6) seg.t = 1;
        else if (self.progress < 0.4) seg.t = 0;
        onUpdate?.(self);
      },
      onRefresh: (self) => {
        seg.t = self.progress >= 0.5 ? 1 : 0;
        onRefresh?.(self);
      },
    });
  } else {
    gsap.to(seg, { t: 1, ease, scrollTrigger: { scrub: 1, ...trigger } });
  }
  return seg;
}

/** Header colours follow whichever section sits under it. */
export function setHeaderTheme(theme: string | undefined) {
  const html = document.documentElement;
  if (theme && html.dataset.header !== theme) html.dataset.header = theme;
}
