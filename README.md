# Cinderborn — A Borrowed Name

A solo action RPG about Ash, an exile carrying a dead noble's signet and a
forbidden flame. Explore a continuous world, fight in real time, complete quests,
find equipment, gain levels and carry your promises through a four-chapter campaign.

## Play

```sh
npm ci
npm run dev -- --host 127.0.0.1 --port 5178 --strictPort
```

Open http://127.0.0.1:5178/ in a desktop browser. The default entry is the RPG.
The title screen offers New Game, Continue when a local save exists, and How to
Play. The first journey tracks Rook and shows short prompts for moving, talking,
targeting, steel and dodge. Before the first road fight, a paused lesson covers
Tab, Space and Veilstep. Dismissing a prompt is remembered in the save.
`trial.html` retains the hex tactical trial; `conclave.html` retains the
original Conclave campaign. Each uses its own save namespace, and both modes
link back to the RPG title screen.

- **WASD / arrows:** move. **Click ground:** walk there. **Click enemy:** engage.
- **Space / 1:** steel. **2:** Firebrand. **3:** Mend. **4:** Veilstep dodge.
- **7 / 8 / 9:** Riposte, Pyre and Ashen Ward after talent rank 2.
- **5:** Cinderwake after Chapter II. **6:** Nameward after Chapter III.
- **E:** interact. **Q:** healing draught. **Tab:** cycle nearby targets.
- **C / I:** character and inventory. **J:** journal. **M:** world map.
- **H:** how to play. **Escape:** pause/close menu. **F:** fullscreen. Sound defaults off.

Begin at Emberrest, follow the tracked quest to Rook, then take the eastern road. Iona and Sable provide useful
side activities. Vesper offers her seal in exchange for rescuing two prisoners;
refusing requires defeating the Seal Warden. Both paths lead to the Arbiter
and the Conclave road. Continue east to Cinderreach, the Veiled Fen and the
Crownless Citadel. Earlier regions remain accessible through roads and discovered
hearths; existing RPG characters can continue from the causeway ending.

Levels grant talent points. Rank 2 unlocks a path skill; rank 4 transforms Steel,
Firebrand or Mend. Equip weapons and armor in Character and compare unique
effects before switching. Sable in Emberrest can refund talents. Read enemy
red attack areas, move or Veilstep out before impact, and manage regenerating
focus and cooldowns. Bosses brace for reduced damage, then expose a 2.4-second
opening after each attack that takes 50% extra damage. Their marked sweeps and
eruptions alternate in the March; the Arbiter speeds up and adds a lane below
half health. Hearths and waystones are sanctuaries that break pursuit.
Later encounters add furnace lanes to sidestep and hollow tides with a safe
center. The First Judge attacks twice before exposing its recovery window.
Campaign bosses can mark a ranged attacker, so distance alone is not immunity.

Click a side quest in the tracker or journal to follow its next objective and
turn-in. Rescuing Mara improves Veilstep to 8 focus and a 2.6-second cooldown;
Brann improves draughts to 65 healing. Vesper previews these rewards before the
choice. Finished conversations show check marks. Rest at a hearth to restore health and three draughts.
Discovered hearths unlock fast travel outside combat. Defeat preserves progress.

## The expanded campaign

- **I — A Borrowed Name:** Emberrest, Vesper's bargain, the prisoners and the
  causeway. Keep your word or take a seal by force.
- **II — The Price of Iron:** free Cinderreach's furnaces from the Brass Bailiff.
  Choose workers' control or Vorthos patronage. Help Anja, craft Edda's sword or
  flame lantern, and decide whether Oryn's deserters deserve mercy.
- **III — The Names Beneath:** recover the stolen census in the Veiled Fen,
  confront the Drowned Archivist, and publish the truth or bargain with it.
  Heal Syla's people, uncover Iona's family history, and solve the covenant bells.
- **IV — A Name of Your Own:** break the house beacons, face the First Judge,
  then burn the Roll, claim its crown or rewrite the covenant. The third ending
  requires three independent allies; the journal and Herald explain the sources.

Recovered records remain readable in the journal. Six new equipment rewards,
Cinderwake's area attack, Nameward's five-second shield, and seven ranks per
combat talent extend build progression. Chapters carry their decisions into a
personalized epilogue. After the ending, finish old promises or challenge the
First Judge's three rotating echo trials. Sable at the Citadel can refund your
talent ranks for 40 crowns; Edda can forge your other weapon for 100 crowns.
The original story choice stays saved. Kargan and Torin meet you beside their
defeated bosses, and optional quest items can be delivered on the first visit.

## Persistence and scope

`cinderborn-rpg-v1` saves position, health, levels, XP, equipment, talents, quests,
collectibles, enemies, cooldowns and dismissed tutorial prompts. It saves every
second, after transactions and when leaving the page. Reload does not award
completed quests twice. Older saves without tutorial data keep their progress
and skip the opening prompts if the journey has already begun. Invalid saves
recover to a new journey; unavailable storage is visibly reported.

This is a four-region solo campaign with MMORPG-inspired exploration, questing and
progression. It has no live multiplayer, accounts or server dependency. Desktop
Chromium is the verified target; narrow layouts are checked, but mobile support
is not claimed. See `RPG_DESIGN.md` for the gameplay decisions and story mapping.
Earlier tactical design and controls are documented in `TACTICAL_TRIAL.md`.

## Check and publish

```sh
npm run typecheck
npm run build
npm run lint:paths
npm test
```

The historical `typecheck` script validates JavaScript syntax. Rule tests cover
combat, movement, navigation, progression, story requirements and persistence.
Built-browser journeys exercise both story routes through normal game inputs,
as well as legacy modes. The bundled web-game client provides additional
movement/combat screenshots and state inspection.

Push to `main` to publish through the existing shared GitHub deployment workflow.
It builds all three entries, runs canonical portal ingest and opens an auto-merging
portal PR. Verify the resulting manifest/assets and production journey. Never
copy `dist` directly into the portal. Vite `base: "./"` remains required.

## Code

`src/rpg/data.js` defines characters/items, `world.js` terrain and navigation,
`regions.js` regional landmarks, `campaign-story.js` later quests and epilogues,
`state.js` saves/progression, `story.js` opening quests/dialogue, `engine.js` real-time
simulation, `render.js` canvas artwork, `ui.js` panels, and `main.js` input/loop.
`render_game_to_text` exposes observable state and `advanceTime(ms)` steps the same
simulation for controlled tests. Calling `advanceTime` pauses the wall clock until
`resumeTime()` is called, so slow automation cannot move targets between inputs.
No runtime dependencies were added.

## Illustrated world and animation

The four regions use an ashen, ember-lit presentation: original cracked-earth
terrain, CC0 sprite artwork, local lighting, fog, particles, hit feedback,
four-direction warrior animation, physical quest objects, flowing water and
spell effects. Ash gains an armored silhouette when equipped; bosses wind up
and strike, creatures react to damage, and defeated enemies briefly fade.
Foreground roofs and trees fade around Ash. Decorative motion respects
reduced-motion preferences. Interface emblems scale cleanly and dialogue
includes portraits.

See [ART_DIRECTION.md](ART_DIRECTION.md) for the resource comparison and visual
architecture, [ASSETS.md](ASSETS.md) for licenses, and [RESEARCH.md](RESEARCH.md)
for the comparable-game study and expansion roadmap. In-game Art credits link
to Pixel Frog's original CC0 Tiny Swords release and the exact provenance of
the shipped files. No paid packs or new runtime dependencies were added.
