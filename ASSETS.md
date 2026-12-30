# Cinderborn assets and licenses

All shipped art is either original to this repository or used under a license
that allows redistribution in a browser game. No art from Hades, Diablo,
Path of Exile, Death’s Door, Tunic, CrossCode, Hyper Light Drifter, Children
of Morta, Octopath Traveler, Triangle Strategy, or Final Fantasy Tactics is
included.

## Tiny Swords — Pixel Frog

- Source: [Tiny Swords](https://pixelfrog-assets.itch.io/tiny-swords)
- Pack: **TS_old version_CC0 Licensed**, upload 9428013, Tiny Swords (Update 010)
- License: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)
- Files: `public/art/tiny-swords/*.png` (54 files)
- Provenance and hashes: `public/art/tiny-swords/provenance.json`
- Use: character, NPC, building, tree, terrain, fire, and death sprites
- Not used: the later Free Pack and paid Enemy Pack, which have different terms

## Title illustration — original

- File: `public/art/title-ashen-march.jpg`
- Author: generated for Cinderborn as an original ashen camp scene
- License: original work owned by this project
- Use: title-screen backdrop only
- No third-party game art, logos, or characters appear in the image

## Ashen ground texture — original

- File: `public/art/ashen-ground.jpg`
- Author: generated for Cinderborn as an original cracked ash-and-earth tile
- License: original work owned by this project
- Use: baked terrain underlay for all four chapters, pixelated at draw time
- No third-party game art, logos, or characters appear in the image

## Original code art

These are drawn at runtime or as SVG in this repository and are original:

- Wolf and wisp enemy drawings (`src/rpg/actors.js`)
- Ability beams, slash arcs, telegraphs, particles, lighting (`src/rpg/render.js`, `src/rpg/vfx.js`)
- Interface emblems (`src/rpg/icons.js`)
- HUD, menus, and title layout (`src/rpg/styles.css`, `src/rpg/art.css`)

Kenney’s [Particle Pack](https://kenney.nl/assets/particle-pack) is CC0 and was
reviewed. It is not shipped, so the portal bundle stays small. Combat particles
are original canvas drawings.

## Credits

Player-facing credits: `public/art/credits.html`
