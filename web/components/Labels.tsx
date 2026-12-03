'use client';

import { useEffect, useRef } from 'react';
import { labels } from '@/lib/rig';
import { PARTS } from '@/lib/content';

/** DOM labels pinned to 3D anchors; the stage writes their transforms every frame. */
export default function Labels() {
  const ref = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const els = ref.current!.querySelectorAll<HTMLElement>('[data-anchor]');
    els.forEach((el) => labels.set(el.dataset.anchor!, el));
    return () => els.forEach((el) => labels.delete(el.dataset.anchor!));
  }, []);

  return (
    <div ref={ref} className="labels" aria-hidden="true">
      {PARTS.map((p) => (
        <div key={p.id} className="label" data-anchor={p.id}>
          <span className="label__dot" />
          <span className="label__text">{p.label}</span>
        </div>
      ))}
    </div>
  );
}
