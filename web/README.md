# Rayban landing page (concept)

Next.js + GSAP (ScrollTrigger, SplitText) + Lenis + Three.js. Static export.

```bash
npm install
npm run dev      # http://localhost:3000
npm run build    # static site in ./out, serve it with any static file server
```

## How it fits together

- `lib/outlines.ts`: lens shapes as pure 2D math. They are shared by the 3D frames and the SVG lens mask.
- `lib/glasses.ts`: four frame styles (Block, Pilot, Orbit, Visor) built from those outlines.
  They are extruded and bevelled acetate, or tube-wire metal, with hinges, pads, explode offsets and label anchors.
- `lib/stage.ts`: a transparent WebGL layer fixed over the page. It has a studio environment map, and the pair casts its
  real silhouette shadow onto an invisible plane, so the shadow lands on the page. It also projects 3D anchors to DOM labels.
- `lib/rig.ts`: the pose of the pair. Each section owns a *segment* and scrubs only its own `t`. The stage folds the
  segments in page order into one pose per frame, so scrolling back and forth always lands in the same state.
- `components/*`: one component per section. Each one sets up its own `useGSAP` + `gsap.matchMedia`
  (desktop, mobile, reduced motion).

Reduced motion turns off Lenis, the pins and scrubbing. The pair never travels: each section switches its pose
past the middle of its range (with a dead band, so it cannot flicker), and the stage fades the pair out and back in.

Brand and product names carry `translate="no"`. Chrome's page translator would otherwise translate single
split letters (the "y" in Rayban) and swap out text nodes that React still updates.
