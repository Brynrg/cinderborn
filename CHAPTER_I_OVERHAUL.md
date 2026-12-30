# Chapter I overhaul — A Borrowed Name

Design plan for the owner-approved Chapter I gameplay pass. Art direction, tone,
story beats and the opening onboarding stay. Later chapters remain playable.
Existing `cinderborn-rpg-v1` saves migrate in place.

## Why this pass

A live playtest reached level 5, freed Mara and Brann, and died to the Arbiter.
Fights collapsed into one loop: leave the mark, cast Firebrand, heal. Two of six
abilities stayed locked. Talents only changed numbers. The only gear at level 5
was the starting blade and cloak. Both rescues were the same jailer fight. The
jailer had 80 health; the Arbiter had 560. Enemies followed Ash into camp and
onto the Causeway waystone. The camera lost Ash, labels overlapped, and combat
prompts stayed on the death screen.

## Three Chapter I playstyles

Keep the three talent trees so old saves still load. Each tree now unlocks an
active at rank 2 and transforms a core skill at rank 4. Rank 1 still grants the
old stat and suspicion identity, so later chapters keep their numbers.

| Path | Rank 2 active | Rank 4 transformation | Tradeoff | Suspicion |
|---|---|---|---|---|
| Tempered steel | **Riposte** (7): after a dodge, a heavy melee counter that refunds focus | Steel becomes **Guardbreak**: longer reach, interrupts a windup | Must stay close; weaker Firebrand | Steel hits shed suspicion |
| Living flame | **Pyre** (8): spend stored suspicion for a close ring of fire | Firebrand **chains** to a second nearby foe | Incoming hits hurt more while exposed | Casts raise heat faster; Pyre dumps it |
| Unbroken | **Ashen Ward** (9): short damage cut that also cools suspicion | Mend also grants a brief ward | Slower kills | Heat fades faster; Ward is the panic button |

A Chapter I character usually has four points by the Arbiter. Dumping four ranks
into one tree reaches the transformation. Splitting two and two unlocks two
actives without the deeper transform. Hybrid builds work; specializing is
stronger. Sable in Emberrest offers a first free respec, then 15 crowns. Citadel
Sable still retrains for 40.

Cinderwake and Nameward stay Chapter II and III unlocks on keys 5 and 6.

## Gear with unique effects

Gear is earned in Chapter I and compared in Character against the equipped piece.

| Item | How to get | Unique effect |
|---|---|---|
| Roadwarden steel | Sable, 30 crowns | Steel hits restore 2 focus |
| Reaver hook | First road bounty | Firebrand +40 range and +6 damage |
| Jailer manacles | Northwatch jailer | Steel during a windup interrupts, once per 6s |
| Bridgewright hammer | Quarry winch after the south fight | Steel +5, slower swing, knockback |
| Causeway lantern | Vesper’s oath | Firebrand costs 14 focus |
| Worn / Traveller kit | Start | Baseline |
| Mistwood mantle | Hollowfang cache | +22 health, Veilstep recovers 0.25s sooner |
| Iona’s wrap | Silverleaf delivery | Mend +8 and cools 10 suspicion |
| Warden’s coat | Seal Warden | +38 health, 12% less damage above half health |
| Cindersteel | Chapter complete | +8 steel |

Acquiring an item names it in a notice. Character shows slot, unique line, and
the delta versus what Ash is wearing.

## Distinct rescues and a smoother curve

**Mara / Northwatch.** Marksmen watch the cells. The jailer holds the door.
Ash can pick off the overwatch from range, or rush the jailer. Mara can be
freed once the jailer is down, or if the jailer is pulled off the cell; a living
jailer then hunts harder.

**Brann / Broken Quarry.** A reaver flanks the pit. The jailer brands the jammed
winch as well as Ash. After the fight, Ash works the winch, then frees Brann.

Difficulty, before → after:

| Encounter | HP | Attack |
|---|---|---|
| Ash wolf | 48 → 68 | 8 → 8 |
| Road reaver | 46 → 88 | 10 → 12 |
| Northwatch marksman | — → 74 | — → 12 |
| North jailer | 80 → 148 | 12 → 13 |
| South jailer | 80 → 168 | 12 → 15 |
| Hollowfang | 115 → 176 | 15 → 16 |
| Seal Warden | 380 → 400 | 62 → 54 |
| Arbiter | 560 → 640 | 78 → 72 |

A first browser pass left competent fights at 2–9 seconds, so this second
curve keeps early wolves long enough to dodge twice and gives the Arbiter a
real climax. Missed strikes still hurt; perfect play should not melt a jailer
in two seconds.

The Arbiter still braces, opens after a strike, and enrages below half health.
Phase two adds a sidestep lane so the climax asks for more than leaving a circle.

## Presentation and sanctuary fixes

Hearths and waystones are sanctuaries: pursuers break off, return home, and rest
works. The camera keeps Ash inside a safe band above the hotbar, including at
map edges. Nameplates stack instead of covering each other. Death hides combat
cues, tutorials and interact prompts.

## Saves and later chapters

`encounterVersion` becomes 5. Living March foes keep their damage proportion.
Missing new spawns are added. Already-defeated named foes grant their Chapter I
drops. Talent ranks, Cinderwake, Nameward, later gear and campaign flags stay.
