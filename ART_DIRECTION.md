# Cinderborn art and animation

Art direction: **Ashen Ember**. The March is a dark olive and charcoal
wilderness lit by hearths, forbidden fire, and brass. Pixel sprites stay
readable; lighting, particles, and the HUD carry the tone.

## Resource research

- Selected: [Tiny Swords by Pixel Frog](https://pixelfrog-assets.itch.io/tiny-swords),
  the explicitly labeled **TS_old version_CC0 Licensed**, upload 9428013.
  The downloaded archive is Tiny Swords (Update 010). It supplies real idle,
  walk and attack frames, scenery and effects. The current pack's different
  license and paid enemy pack were not used.
- [Kenney Particle Pack](https://kenney.nl/assets/particle-pack) is CC0 and was
  reviewed. It is not shipped; combat sparks are original canvas drawings so
  the portal bundle stays small.
- [Kenney Tiny Dungeon](https://kenney.nl/assets/tiny-dungeon) is CC0, but its
  16px tiles offer less character detail for this visual direction.
- [LPC character generator](https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator)
  offers extensive customization, with per-piece licensing and credit records.
  No LPC art is included in this release.
- Title backdrop `public/art/title-ashen-march.jpg` is original work made for
  this game. Full license notes are in `ASSETS.md`.

## Implementation

- Original PNGs and provenance live in `public/art/tiny-swords/`; credits ship
  at `art/credits.html`, linked from the title and pause screens.
- `art.js` loads relative local assets and caches color-treated frames.
- `animation.js` and `actors.js` derive idle, walking, attack windup and
  strike, casting, dodge, hit and death presentation from gameplay. Visual
  state never enters saves. Warriors use the pack's side, front and back
  rows for walk, idle, windup and strike. Pawns use the back rows when
  facing away from the camera.
- `scenery.js` bakes original ashen ground, darker foliage, camp braziers,
  fog and region grades for later chapters.
- `vfx.js` adds particles, screen shake, hurt flash and a lighting compositor.
  Telegraphs are drawn after lighting so danger marks stay readable.
- `render.js` draws terrain, sorted actors, effects, then lights, then
  telegraphs and nameplates.
- `icons.js` and `art.css` provide original scalable emblems and the charcoal
  and brass HUD, menus and title screen.
- Pixel edges are preserved with nearest-neighbor sprite rendering. High-DPI
  canvas backing and SVG interface emblems stay sharp on larger displays.
- Reduced motion freezes decorative loops, shake and particles while
  retaining the combat animation needed to understand attacks.

## Renderer choice

The game stays on Canvas 2D. A WebGL or 3D HD-2D renderer would fight the
existing camera helpers, art-load tests and portal size budget. Lighting,
atmosphere and VFX are composited in 2D, following the Children of Morta and
CrossCode lesson: keep the pixel base and light it.

## Validation

Verify asset dimensions/hashes, sprite frame bounds and animation transitions;
inspect desktop and narrow screenshots; complete Chapter I; check live asset
delivery and save continuity.
