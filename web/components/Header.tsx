'use client';

import { useEffect, useRef, useState } from 'react';
import { gsap } from 'gsap';
import { useGSAP } from '@gsap/react';

export default function Header() {
  const [count, setCount] = useState(0);
  const badge = useRef<HTMLSpanElement>(null);

  useEffect(() => {
    const onAdd = () => setCount((c) => c + 1);
    window.addEventListener('bag:add', onAdd);
    return () => window.removeEventListener('bag:add', onAdd);
  }, []);

  useGSAP(
    () => {
      if (count) gsap.fromTo(badge.current, { scale: 1.8 }, { scale: 1, duration: 0.7, ease: 'back.out(3)' });
    },
    { dependencies: [count] },
  );

  return (
    <header className="header">
      <a className="header__mark" href="#top" aria-label="Rayban, back to top" translate="no">
        Rayban
      </a>
      <nav className="header__nav" aria-label="Primary">
        <a href="#collection">Sunglasses</a>
        <a href="#look">Lenses</a>
        <a href="#anatomy">How it&rsquo;s made</a>
        <a href="#configure">Build yours</a>
      </nav>
      <a className="header__bag" href="#configure" aria-label={`Bag, ${count} items`}>
        Bag
        <span ref={badge} className="header__count" translate="no">
          {count}
        </span>
      </a>
    </header>
  );
}
