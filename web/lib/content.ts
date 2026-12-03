import type { StyleId } from './outlines';

export interface ModelInfo {
  id: StyleId;
  name: string;
  lensWidth: string;
  /** Box measurement printed inside the temple: lens □ bridge, temple */
  measure: string;
  price: number;
  blurb: string;
  theme: 'red' | 'white' | 'blush';
  look: { frame: string; lens: string; metal: string; mirror: number; clarity: number };
}

export const MODELS: ModelInfo[] = [
  {
    id: 'block',
    name: 'Block',
    lensWidth: '50',
    measure: '50□22 145',
    price: 189,
    blurb: 'Thick acetate with a flat, heavy brow. The pair people ask about.',
    theme: 'red',
    look: { frame: '#e8100f', lens: '#201a1a', metal: '#d9b46c', mirror: 0, clarity: 0 },
  },
  {
    id: 'pilot',
    name: 'Pilot',
    lensWidth: '58',
    measure: '58□14 140',
    price: 209,
    blurb: 'Gold wire, teardrop lenses and a double bridge. Built light for long days.',
    theme: 'white',
    look: { frame: '#f4efe9', lens: '#2c3a2b', metal: '#d9b46c', mirror: 0, clarity: 0 },
  },
  {
    id: 'orbit',
    name: 'Orbit',
    lensWidth: '49',
    measure: '49□21 145',
    price: 179,
    blurb: 'Round lenses on a keyhole bridge. Small on the face, hard to miss.',
    theme: 'blush',
    look: { frame: '#5c0a08', lens: '#a8324a', metal: '#cfd2d6', mirror: 0, clarity: 0 },
  },
  {
    id: 'visor',
    name: 'Visor',
    lensWidth: '140',
    measure: '140 130',
    price: 229,
    blurb: 'One sweep of mirrored lens from ear to ear. Nothing between you and the light.',
    theme: 'red',
    look: { frame: '#ffffff', lens: '#3a3236', metal: '#e9e9ea', mirror: 1, clarity: 0 },
  },
];

export const FRAME_SWATCHES = [
  { id: 'signal', name: 'Signal red', hex: '#e8100f', clarity: 0 },
  { id: 'paper', name: 'Paper white', hex: '#f6f2ee', clarity: 0 },
  { id: 'oxblood', name: 'Oxblood', hex: '#5c0a08', clarity: 0 },
  { id: 'crystal', name: 'Crystal', hex: '#ffd9d4', clarity: 1 },
];

export const LENS_SWATCHES = [
  { id: 'smoke', name: 'Smoke, polarized', hex: '#201a1a', mirror: 0 },
  { id: 'bottle', name: 'Bottle green', hex: '#2c3a2b', mirror: 0 },
  { id: 'rose', name: 'Rose gradient', hex: '#a8324a', mirror: 0 },
  { id: 'flash', name: 'Red flash mirror', hex: '#e8100f', mirror: 1 },
];

export const PARTS = [
  {
    id: 'front',
    label: 'Frame front',
    title: 'One block of acetate',
    body: 'Each front is milled from a single 6 mm sheet, then tumbled in wood chips for three days so it shines without any paint.',
    spec: '6 mm acetate',
  },
  {
    id: 'hinge',
    label: 'Hinge',
    title: 'Five barrels, riveted',
    body: 'Interlocking steel barrels are riveted through the frame, not glued. In testing they open and close 20,000 times.',
    spec: '5-barrel steel',
  },
  {
    id: 'lens',
    label: 'Lens',
    title: 'Glass that cuts glare',
    body: 'A polarizing film sits between two layers of mineral glass, so light bouncing off water and tarmac never reaches your eyes.',
    spec: '2.2 mm, 7 layers',
  },
  {
    id: 'temple',
    label: 'Temple',
    title: 'Steel inside the arm',
    body: 'A wire core runs through each temple. Any optician can warm it and bend it to sit exactly on your ears.',
    spec: '145 mm, wire core',
  },
] as const;
