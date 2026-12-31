# Cinderborn Godot slice — asset pipeline

All slice art, models, animation, textures, VFX inputs, and sound are generated in this repo. There are no paid packs and no third-party model libraries.

The live portal build serves this Godot slice at `/games/cinderborn/`. The previous Canvas game is staged at `/games/cinderborn/classic/` by `scripts/build_live.sh`.

## Art direction

The concept paintings set mood, palette, and lighting: dusk, ash ground, warm fire against a cool forest. Models follow classic RuneScape low-poly: faceted humanoids, flat vertex colors, readable gear, and simple props. The Arbiter reads as a boss through scale, plate mass, a crimson cloak, and a greatsword.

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

`pipeline/blender/lib.py` builds lofted meshes, flat per-face vertex colors, armatures, rigid bone weights, and NLA clips, then exports GLB.

`pipeline/blender/build_characters.py` builds Ash, Rook, Iona, Sable, a road reaver, a jailer, the ash wolf, and the Arbiter. Humanoids are tapered low-poly bodies with separate `gear_body`, `gear_legs`, `gear_helm`, `gear_cape`, and `gear_weapon` meshes. Wolves are quadrupeds with a snout, ears, tail, and angled legs. The Arbiter is a larger plated knight with a crimson cape and a greatsword.

`pipeline/blender/build_environment.py` builds tents, the lean-to, campfire stones, pines, oaks, rocks, barrels, crates, pillars, the bridge, stumps, logs, fences, bushes, and grass tufts.

## Textures and materials

Character and prop color comes from vertex colors, not texture maps. The terrain mesh blends grass, dirt paths, camp ash, and arena stone per vertex, with gentle height variation. Water, sky, and telegraphs are Godot shaders. Campfire and Firebrand use unshaded flame meshes plus particles. The web export uses the Compatibility renderer, which has no glow pass, so fire brightness comes from emission and lights.

## Audio

`pipeline/audio/synthesize.py` writes mono 22.05 kHz WAVs: sword, hit, Firebrand, Mend, Veilstep, footstep, UI, growl, telegraph, death, a campfire loop, and a wind loop.

## What is still weak

Characters are readable low-poly figures, but faces, hands, and cloth folds stay simple. The Arbiter reads through scale, plate, a crimson cape, and a greatsword, not through armor detail. Wolves have a quadruped silhouette, though the gait is still stiff. Fire is a cluster of glowing meshes rather than a simulated flame. Painted portraits were not generated; the title uses a composed camp scene.

If a painted title or portrait pass is added later, keep the same simplified direction. Example prompts:

- Title: "Wide dusk camp in a pine wood, one warm fire, ash ground, simple canvas tents, cool fog, limited palette of charcoal, ash brown, and ember orange. Bold shapes, no filigree, no ornate armor, no busy texture."
- Ash: "Full-body game portrait of a hooded traveler in one dark cloak, blunt hood, short plain blade, one ember-lit hand. Flat colors, strong silhouette, no straps, no layered capes, no ornament."
- Arbiter: "Huge armored judge, broad shoulders, plain block helm, one crimson cloak, thick greatsword. Reads by scale and shape. No spikes, no engraved trim, no filigree."
