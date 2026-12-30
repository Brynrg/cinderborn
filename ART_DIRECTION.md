# Cinderborn art and animation

The main RPG is a real-time 3D diorama. The camera sits above and behind Ash, slightly isometric, and looks across an ashen world lit by hearths and forbidden fire.

## What ships

- Terrain, water, roads, bridges, buildings, tents, trees, rocks, and props are 3D models or original meshes.
- Ash, companions, and every enemy use rigged models with idle, locomotion, attack, cast, dodge, hit, and death clips.
- Bosses are scaled up and carry distinct weapons or a crown. The Arbiter is the large crowned commander.
- Lighting is dynamic: a cool sky fill, a warm sun, hearth and player lights, fog, drifting embers, and bloom on fire.
- Ability effects are separate: steel slash, Riposte, Guardbreak, Firebrand, Chainbrand, Pyre, Cinderwake, Nameward, and Ashen Ward.
- Ground telegraphs use the same hit shapes as combat. Click-to-move, targeting, markers, and name labels project through the 3D camera.
- Trees and roofs between the camera and Ash fade so Ash stays visible.
- The title screen, HUD, menus, and portraits use the same ink, brass, and ember palette as the world.
- If WebGL is unavailable, a simple 2D fallback draws the same world without the old sprite pack.

## Assets

Models are Quaternius CC0. The title painting, terrain shading, effects, and interface are original to this game. Sources and licenses are in [ASSETS.md](ASSETS.md) and `public/art/credits.html`.

The tactical trial and the original Conclave keep their own canvas art. They are separate from the main RPG.
