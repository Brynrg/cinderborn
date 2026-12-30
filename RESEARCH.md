# Cinderborn research and expansion roadmap

This is a proposal for the owner. It records what comparable action and tactics
RPGs do well, with source links, and ranks concrete ways to expand Cinderborn.
The visual overhaul on this branch uses the visual lessons below. The gameplay
and content items are recommendations only and are not implemented here.

Cinderborn today is a solo real-time action RPG with four chapters, talent
paths, gear, readable telegraphs, and two campaign choices in Chapter I. The
strongest next gains are combat feel, encounter identity, and build synergy,
then more authored content that uses those systems.

## Games studied

### Hades

Hades keeps action readable for a spectator as well as the player, and it
rewards discovering combinations of tools rather than a single correct loadout.
Greg Kasavin described the goal as action that stays “very readable” while
watching, and designs that let players experiment until a combination clicks,
then nudge them toward a new one.
([GDC plays Hades with Greg Kasavin](https://gameindustrylibrary.com/documents/gdc-plays-hades-with-greg-kasavin))

Supergiant’s FX work gives each Olympian a distinct visual language, so a
boon is recognizable in a split second.
([80.lv, effects in Hades](https://80.lv/articles/a-behind-the-scenes-look-at-the-effects-in-hades),
[GameSpot](https://www.gamespot.com/articles/hades-dev-shows-how-much-work-goes-into-its-gorgeous-visuals/1100-6483008/))

Early Access was used as a feedback loop: ship a slice, watch what players
struggle with, and change it.
([GDC fireside chat with Amir Rao](https://gdcvault.com/play/1027189/LIVE-Fireside-Chat-Amir-Rao))

**For Cinderborn:** keep Firebrand, Steel, and Mend visually distinct; make
talent transforms (Guardbreak, Chainbrand, Pyre) look like a different skill,
not a recolor. Later, add a short “run modifier” or echo that remixes a
cleared road without rewriting the campaign.

### Diablo IV

Blizzard treats combat readability as a first-class art constraint. Loud VFX
are reserved for powerful skills; weaker skills stay quieter. Telegraphs,
damage areas, and skill effects must read in every lighting condition. Animated
payloads move with the swing so the hit volume matches the effect.
([Diablo IV Quarterly Update, December 2021](https://news.blizzard.com/en-us/article/23746639/diablo-iv-quarterly-updatedecember-2021))

The world uses controlled “old masters” lighting and a darker gothic tone,
while still choosing where to add or remove detail so the play space stays
readable. Warm interiors contrast with a hostile exterior.
([Diablo IV Quarterly Update, March 2022](https://news.blizzard.com/en-us/article/23788294/diablo-iv-quarterly-updatemarch-2022))

Atmosphere includes the space between lights: dust, haze, and local contrast.
([Peeling Back the Varnish](https://news.blizzard.com/en-us/article/23964183/peeling-back-the-varnish-the-graphics-of-diablo-iv))

**For Cinderborn:** darken the March so ember light and red telegraphs carry
the scene; keep the brightest effects on boss marks and high-cost skills;
match slash arcs and Firebrand beams to the actual hit.

### Path of Exile

Path of Exile’s depth comes from skills that change behavior when combined
with supports, not from larger numbers alone. GGG designs new skills to open
a playstyle or to fill a progression gap, and support gems alter targeting,
area, and cadence.
([The Design and Development of the 3.1.0 Gems](https://www.pathofexile.com/forum/view-thread/2065769),
[New Skill and Support Gem Interactions](https://www.pathofexile.com/forum/view-thread/2034078))

**For Cinderborn:** Chapter I already has three talent paths and unique gear.
The next build step is pairing rules: a weapon or cloak that changes how a
talent skill behaves (Steel refunds focus on a dodge, Firebrand leaves a
burning patch, Mend grants a short ward). Keep the pairings few and readable.

### Death’s Door

Acid Nerve built combat first. Instant damage felt wrong, so they added a
short delay. Hit feel was treated as essential. Combat stays fast and
reactive; bosses were playtested to remove unfair moves.
([Noclip documentary](https://www.youtube.com/watch?v=CdWHi6t5p8Q))

Getting hit is unmistakable: a brief audio low-pass and a fall animation, so
the player always knows what happened. That is framed as fairness.
([Well Played interview](https://www.well-played.com.au/oddly-enough-deaths-door-started-with-the-concept-of-a-door/))

Enemies are introduced alone so the player can learn a tell, then remixed.
Health reads at a glance.
([Death’s Door design notes](https://www.cartermenary.com/blog/deaths-door-design-sound-of-reaping))

**For Cinderborn:** strengthen hit flash, recoil, screen shake, and a clear
player-hurt cue. Introduce each Chapter I foe with one readable tell before
mixing jailers, marksmen, and wolves.

### Hyper Light Drifter

Alx Preston prioritized color, silhouette, contrast, and atmosphere, and
insisted the game stay readable even at low resolution.
([Automaton interview](https://automaton-media.com/articles/interviewsjp/20170525-47328/),
[PC Gamer](https://www.pcgamer.com/hyper-light-drifter-preview/))

With little text, creature silhouettes and windup animations carry combat
information. Crowds get harder faster than a single foe, so ordinary enemies
stay simple.
([How Hyper Light Drifter balances difficulty with fairness](https://www.gamedeveloper.com/design/how-i-hyper-light-drifter-i-balances-difficulty-with-fairness))

**For Cinderborn:** Ash, wolves, and humanoids need distinct silhouettes and
windups. Keep ordinary foes simple; put complexity on elites and bosses.

### Children of Morta

Dead Mage kept pixel sprites and lit them with high-resolution dynamic lights,
described as a puppet show: pixel puppets, real lights. Smooth combat
animation was playtested against designer intent.
([TechRaptor art interview](https://techraptor.net/gaming/previews/how-dead-mage-created-art-for-children-of-morta),
[Children of Morta postmortem](https://www.gamedeveloper.com/design/postmortem-children-of-morta))

**For Cinderborn:** keep the Tiny Swords pixel base and add a lighting
compositor, local hearth light, and hit flashes rather than replacing the
sprite set.

### Octopath Traveler and Triangle Strategy

Square Enix’s HD-2D work lights pixel characters with modern lights, bloom,
and depth, and adds a point light with combat VFX so the effect changes the
scene.
([Unreal Engine spotlight](https://www.unrealengine.com/en-US/spotlights/octopath-traveler-s-hd-2d-art-style-and-story-make-for-a-jrpg-dream-come-true),
[Unreal Fest HD-2D talk](https://www.youtube.com/watch?v=K6wW0pO08LE))

Triangle Strategy uses the same fusion of pixel characters and lit
environments, with a muted mature palette.
([Triangle Strategy concept](https://www.jp.square-enix.com/trianglestrategy/concept/),
[HD-2D pixel interview](https://www.ndw.jp/trianglestrategy_pixelart-interview/))

**For Cinderborn:** a full 3D HD-2D renderer is unnecessary for this browser
game. The useful lesson is local light, bloom on fire, and a quieter palette.

### CrossCode

CrossCode keeps a 16-bit look and adds modern lighting, alpha, and a wider
view. Combat readability was tuned in public: shock colors were softened
because contrast hurt boss fights, and hostile health bars changed color.
([Game Developer interview](https://www.gamedeveloper.com/design/designing-i-crosscode-i-to-stand-out-in-the-retro-rpg-market),
[CrossQuestion: shock color](https://www.radicalfishgames.com/?p=1916),
[Update #50](https://www.radicalfishgames.com/?p=2218))

**For Cinderborn:** pixel art can take lighting and particles. Tune effect
contrast in real fights, especially the Arbiter.

### Tunic

Tunic uses a fixed isometric view so facing, landmarks, and secrets stay
readable. The fox silhouette tells direction at a glance. Lighting and
restrained detail keep the world parseable.
([Game Developer interview](https://www.gamedeveloper.com/design/designing-content-for-no-one-an-interview-with-the-team-behind-tunic),
[Tunic interview](https://gamerant.com/tunic-interview-andrew-shouldice-development-journey-zelda-inspirations/))

**For Cinderborn:** keep the current camera. Make Ash’s facing, the gold
quest marker, and landmark silhouettes (hearth, bridge, tents) obvious.

### Final Fantasy Tactics

FFT’s job system lets a unit keep learned skills across jobs and fill Action,
Reaction, Support, and Movement slots. Story fights use authored enemy sets;
optional fights exist for growth. Hiroyuki Itou wanted strategy to feel
urgent rather than like bookkeeping.
([1997 developer interview](https://shmuplations.com/fft/),
[Hardcore Gaming 101](https://hardcoregaming101.net/final-fantasy-tactics/))

**For Cinderborn:** the separate tactical trial already explores hex combat.
The main RPG can borrow authored encounter scripts and a small set of
reaction-like talents (riposte already exists) without becoming a tactics
game. See also `FFT_INSPIRATION.md`.

## Ranked roadmap

Gameplay and content items below are proposals. Do not treat this list as
work already done.

1. **Combat readability and hit confirmation.** Keep telegraphs brighter than
   the ground. Give every player hit a flash, recoil, and short shake. Make
   Firebrand, Steel, Mend, and dodge visually distinct. This is the highest
   return for a real-time action RPG and is the focus of the current visual
   pass.

2. **Encounter scripts with one new idea each.** Chapter I already separates
   wolves, jailers, and the Arbiter. Next, give each later-chapter elite a
   signature tell and a recovery window, and introduce that tell alone before
   mixing it into a group. Death’s Door and Hyper Light Drifter both teach
   a pattern, then remix it.

3. **Build pairings, not more isolated stats.** Add a handful of gear–talent
   interactions in the Path of Exile / Hades sense: a piece changes how a
   skill behaves. Show the pairing on the character sheet before the player
   equips it.

4. **Chapter identity in space.** Cinderreach, the Fen, and the Citadel
   should change palette, props, weather, and light, not only enemy numbers.
   Diablo IV’s warm refuge versus hostile exterior is the model for hearths.

5. **Boss arenas with a readable phase change.** The Arbiter needs a clearer
   phase tell, a safe pocket, and a louder but still readable ultimate. Later
   bosses should each own one arena rule (lanes, rings, or adds).

6. **Optional authored challenges.** After a chapter, offer one short echo
   fight with a constraint (no Firebrand, protect a prisoner, low light).
   Hades-style remixing adds replay without a new campaign.

7. **Reaction and support talents.** FFT’s reaction slot maps cleanly onto
   Cinderborn: a talent that triggers on dodge, on low health, or on a
   successful Mend. Keep the list short so the character sheet stays clear.

8. **Side stories that change a later fight.** Chapter I already uses rescue
   choices. Repeat that pattern once per later chapter: a saved NPC removes
   an add, opens a safer lane, or changes a boss line.

9. **A second weapon family with a different rhythm.** One slower heavy
   weapon and one faster light weapon would make Steel builds feel different
   without a full class system.

10. **Presentation extras after the combat loop is strong.** Title
    illustration, journal art, and chapter cards help first impression, but
    they rank below readable fights and distinct builds.

## What this branch takes from the research

The visual overhaul keeps Canvas 2D and the CC0 Tiny Swords pack, then adds
original ashen ground, darker foliage, four-direction warrior animation,
local lighting, fog, particles, hit feedback, stronger ability effects, and
a matching HUD and title screen. Those choices follow Children of Morta,
Octopath, Diablo IV, CrossCode, and Death’s Door: light and contrast on top
of readable sprites, with telegraphs kept loud.

No art from the studied games is used.
