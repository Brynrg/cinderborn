# Cinderborn Godot slice — asset pipeline

All slice art, models, animation, textures, VFX inputs, and sound are generated in this repo. There are no paid packs and no third-party model libraries.

The live Canvas game is unchanged. This pipeline only feeds `godot/`.

## Art direction

The concept paintings set mood, palette, and lighting: dusk, ash ground, warm fire against a cool forest, a three-quarter camera. They are not a detail target. Models use chunky silhouettes and flat, limited colors. The Arbiter reads as a boss through scale, plate mass, a crimson cloak, and a greatsword, not through spikes or filigree.

## Rebuild

```sh
pipeline/build_assets.sh
scripts/build_godot_web.sh
```

`build_assets.sh` writes:

| Output | Source |
|---|---|
| `godot/assets/models/*.glb` | Blender 5.2, headless Python |
| `godot/assets/textures/*.png` | `pipeline/textures/generate_textures.py` |
| `godot/assets/audio/*.wav` | `pipeline/audio/synthesize.py` |

Godot 4.8 imports the GLBs. Character clips are `idle`, `run`, `attack_windup`, `attack_strike`, `cast`, `dodge`, `hit`, and `death`.

## Modeling

`pipeline/blender/lib.py` builds meshes, flat Principled materials, armatures, nearest-bone weights, and NLA clips, then exports GLB.

`pipeline/blender/build_characters.py` builds Ash, Rook, Iona, Sable, a road reaver, a jailer, the ash wolf, and the Arbiter. Humanoids share one rig. Cloaks are a single mass. Hoods are a simple peak. The Arbiter is a larger plate body with a plain helm, one cloak, and a thick sword.

`pipeline/blender/build_environment.py` builds tents, the lean-to, campfire, pines, rocks, barrels, crates, pillars, the bridge, stumps, and logs.

## Textures and materials

Textures are flat value bands with large shapes, not noise. The terrain shader blends ash ground and cobble by world position so the camp shelf, road, and arena read as stone. Water, fire, sky, and telegraphs are Godot shaders. Fire, embers, and hit feedback use meshes, `GPUParticles3D`, and unshaded materials. The web export uses the Compatibility renderer, which has no glow pass, so fire brightness comes from emission and lights.

## Audio

`pipeline/audio/synthesize.py` writes mono 22.05 kHz WAVs: sword, hit, Firebrand, Mend, Veilstep, footstep, UI, growl, telegraph, death, a campfire loop, and a wind loop.

## What is still weak

Characters read as chunky hooded figures at gameplay distance and stay blocky up close. The Arbiter reads through scale, plate mass, a crimson cloak, and a greatsword, not through armor detail. Wolf bodies are readable, but the legs are still plain boxes. The Firebrand bolt is a thick unshaded bar. Painted portraits and a title illustration were not generated; the title uses the live camp.

If a painted title or portrait pass is added later, keep the same simplified direction. Example prompts:

- Title: "Wide dusk camp in a pine wood, one warm fire, ash ground, simple canvas tents, cool fog, limited palette of charcoal, ash brown, and ember orange. Bold shapes, no filigree, no ornate armor, no busy texture."
- Ash: "Full-body game portrait of a hooded traveler in one dark cloak, blunt hood, short plain blade, one ember-lit hand. Flat colors, strong silhouette, no straps, no layered capes, no ornament."
- Arbiter: "Huge armored judge, broad shoulders, plain block helm, one crimson cloak, thick greatsword. Reads by scale and shape. No spikes, no engraved trim, no filigree."
