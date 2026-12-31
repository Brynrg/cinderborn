# Phase 2 — port the campaign onto the Godot slice

Phase 1 is a vertical slice: Emberrest, Mistwood Road, and the Arbiter. The live game remains the Canvas build at `speedrungames.net/games/cinderborn/`. Phase 2 replaces that build only after the owner accepts the Godot slice.

## Campaign port

Keep the current rules as the source of truth: `src/rpg/data.js`, `engine.js`, `encounters.js`, `telegraphs.js`, `story.js`, `campaign-story.js`, `state.js`, and `regions.js`.

1. Rebuild the Ashen March to the current map: Vesper, Mara, Brann, the Seal Warden, Hollowfang, both bridges, Northwatch, and the quarry. Slice quest text already points at the Arbiter; restore the full Chapter I objective chain.
2. Add Cinderreach, the Veiled Fen, and the Crownless Citadel as separate streamed scenes with the current hearths, roads, and bosses.
3. Port talents, gear effects, rescues, chapter choices, endings, and the echo trials.
4. Keep ground telegraphs matched to hit tests: circle, lane, and ring, with the same padding rule as `telegraphs.js`.
5. Carry suspicion, sanctuaries, boss guard, and the 2.4-second opening.

## Saves

The live key is `cinderborn-rpg-v1`. The Godot build should read and write that JSON through the browser `localStorage` bridge, including encounter version, region caches, quests, gear, and tutorial flags. Invalid saves still start a new journey. The slice currently does not save.

## Swap the live game

Do not hand-copy files into the portal.

1. Keep `vite` building the Canvas game until the swap.
2. Change the portal build so the published `index.html` is the Godot web export, still with relative URLs and Vite `base` rules if a thin wrapper remains.
3. Use the single-threaded export. Do not require COOP/COEP headers.
4. Update `game.manifest.json` only when the Godot build is the one players should load. Leave `deploy.yml` as the publish path.
5. Run the existing journey checks against the new build: title, Rook, road fight, Arbiter, save reload.
6. Keep the Canvas sources in the repo for one release so a revert is a manifest change, not a rewrite.

## RuneScape-style character building

The owner already approved use-based growth. Phase 2 should add it without dropping the current talent trees until both can be compared in play.

- **Use-based skills.** Steel, flame, warding, and survival rise when used. A skill level raises the matching action. Combat still uses focus, cooldowns, and telegraphs.
- **Trades.** Gathering and crafting sit beside combat: ashwood, ore, herbs, hides, cooking, smithing. Emberrest and later camps hold the stations. Crafted gear has visible tiers.
- **Combat styles and gear tiers.** A style favors a weapon family and armor weight. Tiers are readable on the body: travel cloth, road leathers, mail, plate. Switching style changes the silhouette.
- **Character creation.** New Game starts with a short creation step: body, cloak color, and a starting trade. Equipped weapon and armor show on Ash immediately.
- **Saves.** Skill XP, trade levels, and worn gear join `cinderborn-rpg-v1` with a version bump and a migration from the current talent save.

## Slice gaps to close first

Click-to-move, keyboard movement, targeting, Steel, Firebrand, Mend, Veilstep, focus, suspicion, Rook, the tracked quest, wolf packs, and the Arbiter pattern are in the slice. Saves, the rest of Chapter I, later regions, and character building are not.
