# No towers: new ways down and new scenery

The owner played on 2026-12-18 and said: "im not fan of the desing (the giant building then descending in circular
motion)". Asked, they chose: a different shape for each hall that circled a tower, no route round a tower; the huge
plain towers go; scenery of four kinds (a stacked lived-in city, heavy industry that moves, ruin taken back by
nature, strange vast things); many smaller human-sized things passed close to with a few huge things far off, any
giant that stays covered in detail, and a little tighter.

A designer wrote the design below; a skeptic argued against it from the code. The director's rulings come first
and override the design where they differ.

## Rulings
- All fourteen of the skeptic's amendments are accepted. The ones that change the design most: no timed plunge
  (every rope descent hooks on the lip, as the game teaches); the Works floors step along and do not stack, so they
  are not a square spiral; the Heart is passed through mid-hall and is not the hall's spine; no long slide without
  a slide toggle; a cap of the baseline part count plus a fifth on new dressing per hall; GPU is measured with the
  shadow count pinned, because the lamp budget otherwise hides any cost.
- "No route round a tower" is the owner's rule, so it also covers the Yard's spiral round the gate tower and the
  shaft's lap. They are redone after the five tower halls; the owner sees the proof hall first.
- Order of work is the skeptic's: baseline; delete the giant columns and dress the piers; hall 3 as a one-sided
  street with houses close by and one room passed through, with no new moves, for the owner to judge; only then
  the test strip for new moves, then halls 8, 11, 4, 6, then the vistas, the Yard and the shaft.
- Saves: three pads a hall in route order so indices keep their meaning; bests of changed halls are cleared.

## Baseline
Taken at 2e82224 with `tools/measure.luau` (its header says how to run it), in Studio on the development machine,
60 fps cap. GPU: the mean and the worst of 24 views' means, looking round a little down from each hall's first pad;
**pinned** is one shadow lamp and the lens off (`PinShadows`, read by `LightClient` in Studio only), unpinned is the
game's own frame budget, with the shadow lamps it kept after the sweep (most at any moment). The bot column is left
empty: the owner stopped bot runs at this stage, so chapter times are not part of this baseline. Parts: route is anything
under a `Route` folder; dressing is the other opaque parts. Repeat sweeps at one pad differ by about 0.1 to 0.2 ms.

| Hall | instances | route | dressing | neon | lights | GPU pinned mean / worst | GPU unpinned mean / worst | shadow lamps | bot s |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 6542 | (own) | 5445 | 716 | 205 | 4.06 / 4.43 | 4.44 / 5.70 | 0 (most 2) |  |
| 2 | 4064 | 460 | 2876 | 368 | 158 | 5.44 / 6.18 | 4.93 / 5.82 | 0 (most 1) |  |
| 3 | 2627 | 341 | 1682 | 424 | 76 | 5.14 / 5.52 | 4.96 / 5.52 | 1 (most 1) |  |
| 4 | 846 | 255 | 365 | 79 | 83 | 5.53 / 6.50 | 5.03 / 6.14 | 0 (most 1) |  |
| 5 | 3055 | 286 | 2449 | 105 | 98 | 5.54 / 6.00 | 5.02 / 5.93 | 0 (most 1) |  |
| 6 | 1562 | 270 | 997 | 137 | 82 | 5.41 / 5.83 | 4.95 / 5.78 | 0 (most 1) |  |
| 7 | 5494 | 644 | 2761 | 1213 | 499 | 5.61 / 6.20 | 4.78 / 6.13 | 0 (most 0) |  |
| 8 | 2745 | 491 | 1633 | 398 | 127 | 5.12 / 6.10 | 4.72 / 5.58 | 0 (most 1) |  |
| 9 | 9089 | 738 | 6016 | 1095 | 656 | 5.53 / 6.21 | 4.95 / 6.04 | 0 (most 1) |  |
| 10 | 4093 | 355 | 3339 | 154 | 108 | 5.40 / 5.86 | 4.64 / 5.96 | 0 (most 1) |  |
| 11 | 3612 | 334 | 2920 | 163 | 87 | 5.52 / 6.06 | 4.81 / 5.73 | 0 (most 0) |  |
| 12 | 2080 | (own) | 1439 | 445 | 105 | 5.40 / 6.30 | 4.99 / 5.85 | 0 (most 1) |  |

No hall has transparent parts or emitters yet (hall 1 has 2 emitters or beams, hall 12 has 5). Always loaded (the gorge, the giants and every hall's far ends, the roof not counted):
**1 015 parts**, the most of them `GiantColumn` 148, giants' glows 117, `GorgeWall` 112, `PierFace` 88, the Ossuary's
`RibFar` 64, `PistonRail` 64. With one shadow lamp held, every hall but 1, 3 and 8 is already over 5.5 ms mean at its
first pad: the budget holds them under by giving up that lamp, which is what the skeptic warned of.

---

# The design

# Lorn Descent: no towers, no circling. Level design for the five well halls and the gorge

Design only. Based on the code at c0441e7 plus the working tree. Nothing here has been built or measured.

## 1. What exists

| # | Hall | Ch | Builder | Route as played | Tower and circling? | Giant plain masses in view |
|---|---|---|---|---|---|---|
| 1 | Freight Lift 7 | I | Shaft | Down the four inner walls of a 640-wide square shaft, one side per checkpoint, then the lift | Goes round inside a shaft, not round a tower | Shaft walls; the roof skyline |
| 2 | The Arrivals | I | Canyon | 7 runs back and forth down a slot between two blades | No | `Blade`/`BladeFar` from the top haze to the bottom haze |
| **3** | **The Stacks** | I | **Well**, `core="tower"` | 32 seeded hops **circling a 96-wide tower** (`RouteBuilder.spiral`, radius from `Routes.ringFor`) | **Yes** | `CoreNear`/`CoreFar` 96x96 from haze to haze; facades with turning collars |
| **4** | **The Column** | II | **Well**, `core="column"`, `route="Veins"` | 25 hand-made hops **circling the pump column** | **Yes** | Column + `CoreFar`; 8 `PistonRail`s from haze to haze; mains |
| 5 | The Gallery | II | Canyon | 5 runs, works walls | No | Blades |
| **6** | **The Second Heart** | II | **Well**, `core="column"` | 24 seeded hops **circling a column** | **Yes** | Column, pistons, rails, tender posts |
| 7 | Lantern Rows | III | Canyon | 5 hand-made runs, houses | No | Blades |
| **8** | **The Tenement** | III | **Well**, `core="tower"` | 24 seeded hops **circling a tower of windows** | **Yes** | Tower core haze to haze |
| 9 | Low Street | III | Canyon | 5 runs, houses | No | Blades |
| 10 | The Nave | IV | Canyon | 5 runs, arcades | No | Blades |
| **11** | **The Ossuary** | IV | **Well**, `core="tower"`, `hanging` | 24 seeded hops **circling a tower**, with 12 hanging towers on jibs | **Yes** | Tower core; hanging towers 200 to 620 long |
| 12 | The Yard | IV | Yard | `Routes.Still` on `spiral(250, 138)` **spirals inward** round the gate tower (340 tall) in a fog room | Half yes: it circles, but toward a destination | Slanted monoliths, hung machines |

In every chapter `Void.giants` adds 9 `GiantColumn`s (80 to 180 thick, the full height of the gorge), 4 `GiantBridge`s (1 800 long), 7 `GiantViaduct`s and 8 `GiantBlock`s with window strips, all plain `Mega`/`Panel`. Each warren is a plain pier (`PierSide`, `PierMass`, `PierStem` down into the haze).

**What the complaint covers:** halls 3, 4, 6, 8 and 11 (Well), plus every `GiantColumn` and core, since the owner also dislikes the plain towers themselves. The Yard (12) circles too, but toward the gate. I leave its route alone and only re-dress it; **the owner should be asked about it** when they see the proof hall. The shaft (1) goes round inside walls and is not covered.

## 2. A new way down for each tower hall

New moves need new hop kinds (section 4). Plunge, slide, mantle and crawl hops do not exist yet. Today crawl is only in warrens, and slide is only on chutes.

### Hall 3 THE STACKS: "The Face" (ch I). A sideways descent along a cliff of homes
On arrival you come out of the pier onto a balcony. To your left a cliff of homes runs ahead and out of sight: door, door, door, balconies stacked forty high, stairs zig-zagging between them, washing strung across the gaps. It is all empty, all made up and waiting, and the sunset still shows faintly through the haze. On your right there is nothing but the gorge, and on its far wall the same city again, small. You travel **along** the face and down it: balcony to balcony, along the house fronts, rolling down a washing line, never turning back. Twice the route goes **through** the face: you land inside one room (bed made, a cup on the table, the door number lit) and leave by its window. **The one moment:** the room with your things in it, as log 3 describes; this time you walk through it. **Moves:** wall-run (house fronts are the plates), mantle (up onto a balcony lip after a short jump), wire (washing lines), jump, swing on stair-landing arms. **Theme:** stacked city, empty. **Bottomless:** the face carries on below as rows of dark balconies and a few lit windows until the haze takes them; the far wall's city does the same. **Keeps** its name, line, scope, Marrow and three fuses.

### Hall 4 THE COLUMN becomes PUMP HOUSE ONE (ch II). Down through a hung works
You step onto the top floor of a works: seven open, broken floors hung one under another on chains and girders, each about 140 x 110 with ragged edges, 30 to 40 studs apart. A ceiling is always overhead, which gives the "little bit tighter" feel. On each floor you make a short run between machines: past a turbine, under a conveyor (crawl), along a boiler (wall-run). Then you go down through a hole: abseil from a crane hook, or step off the edge and hook the arm under it (plunge). Each floor turns 90 degrees from the one above, so through the hole you always see the next floor, lit. **The one moment:** the abseil past the furnace mouth on floor 4, with orange light on your hands and sparks rising past you. **Moves:** abseil, plunge, crawl, wall-run, pillars across tank tops. **Theme:** heavy industry. **Bottomless:** under the last floor the chains carry on down, and two more floors show dimly below in the haze (far and plain). The player leaves by the chute before reaching them. **Changes:** the name (the column is gone); the tender's second line becomes "Three valves, on the floors below. Turn them and it drains."; the `gauge` set piece and the tender's cabin go on the top floor. Line and scope stay.

### Hall 6 THE SECOND HEART (ch II). In through the heart, out underneath, down its chains
You arrive on a gantry facing the spare heart: a pump the size of a chapel (about 90 x 120 x 90), every face covered in ribs, valves, gauges and red slits that pulse. Four colossal chains hold it up out of the haze above, and four go on below it into the dark. You swing out to it from the lit girders on its flanks and go in at a service hatch. Inside are three chambers, one above another: tight, red and beating. You crawl down a valve duct and wall-run round a chamber wall, then leave by the outlet at the bottom. Outside you step onto a chain link the size of a bus with nothing under it, and go down the chain link by link: abseils, and plunges onto the lit bolts. **The one moment:** being inside the heart when the 42-second tremor comes. The chamber beats (its slits flare, the plates `Shift` and the camera shakes). **Moves:** swing, crawl, wall-run, plunge (the long drop caught by the rope), abseil. **Themes:** strange and vast, and industry. **Bottomless:** the lower chains vanish into the haze, and you never see what they hold. **Keeps** everything. The valves go inside the chambers, which fits "Drain this one gently". `tended="full"` puts the tender's walkway on the heart's outer gallery.

### Hall 8 THE TENEMENT (ch III). Underneath an upside-down street
You come out under a street hung **upside down**: a road 60 wide runs away from you overhead, and houses hang from it roof-down. Their windows are lit and their doors open onto nothing. Someone has built a way along underneath: cages, porches and plank landings hung on cables below the houses. You swing from house to house (the lit steel is their foundation beams) and fling across missing blocks. Wires run between porches. At the end you drop onto the roofs of an ordinary right-way-up row below it and reach the hatch. **The one moment:** the fling across the gap where a whole block has fallen out. For one second the lit upside-down windows pass overhead and there is nothing under you. **Moves:** fling, swings, wire, jump. **Themes:** strange and vast, and a lived-in city. **Bottomless:** below the hanging way there is only open gorge. The upright row at the end is a ledge whose lower floors fall away into the haze. **Keeps** everything: log 2 ("There is no floor above me") becomes literally true. Oren's line changes to "Light the three lamps on the porches."

### Hall 11 THE OSSUARY (ch IV). A gallery that fell over
You stand at the top of a long gallery that has broken loose and lies tilted 18 to 22 degrees down along the gorge, cracked into four sections. Its shelves still hold the sorted arms. Roots have come through the cracks, vines hang from the shelf rails, and at the second crack a waterfall pours through from somewhere far above. A shaft of pale light falls through the broken roof. You slide down the tilted floors, jump the cracks off their broken lips, crawl under fallen shelving, and mantle up a buckled step. **The one moment:** the long slide down the third section with the rows of arms flicking by, off the broken end through the waterfall's mist, and the rope catching on a lit beam. **Moves:** slide, crawl, mantle, plunge, jump. **Themes:** ruin and nature, and strange. **Bottomless:** the waterfall has no foot; it falls past and the haze takes it. The gallery's lower end hangs broken over nothing. **Keeps** everything. `hanging` and its 12 hanging towers go; roots take their place.

**Coverage of moves across the twelve:** swing (all), fling (8, and the swings in the streets), wall-run (3, 4, 6, streets), slide (11, chutes), mantle (3, 11), wire (3, 8, streets), long drop caught by the rope (4, 6, 11), crawl (4, 6, 11, warrens).

## 3. Scenery

**Themes by hall** (keeps each chapter's mood):
- **I Last Light, warm and abandoned.** 1: industry, as now. 2: strange (a train wedged across the gorge ahead, "two minutes away"). 3: stacked city, empty.
- **II Rust Veins, hot.** 4: industry. 5: industry and ruin (coolant falls down the works walls, mist). 6: strange and industry.
- **III Lantern Rows, lived in.** 7: city. 8: strange and city. 9: city taken over by ruin (vines on the lower houses, a dead lamp row).
- **IV The Still, bare.** 10: strange (cathedral rib arches over the street, a kneeling statue at its end). 11: ruin and nature. 12: strange and ruin (moss on the pillars, a root curtain on the gate tower, statues in the fog).

**The middle and far distance.** In `Void.giants`, delete the 9 `GiantColumn`s per chapter. Replace the bridges, viaducts and blocks with each chapter's own vista, at the same 180-stud clearance and at most 90 persistent parts per chapter:
- **I:** wall districts (blocks stepped in three, with lit rows) on both gorge walls; the **wedged train** far down the gorge.
- **II:** two **colossal chains** from haze to haze; furnace glows (strips only) on the wall districts.
- **III:** **inhabited bridges** (a viaduct with houses on top), and wall districts with dense windows.
- **IV:** three **giant statues** in the haze, and two **waterfall ribbons** down the gorge walls.

The cores go with the wells. Each canyon `BladeFar` gets six features per outer face (cornice bands and lit strips) so it is not plain.

**Set pieces.** Cost classes: **A** = near the route, streamed, 40 parts or fewer, no light. **B** = middle distance, streamed, 150 parts or fewer, at most 1 light. **C** = far and persistent, 60 parts or fewer, no light, no transparency. Every one has CastShadow off, and CanCollide and CanQuery off unless walked on.

| Set piece | Made of (about how many parts) | Moves | Lights | Where | Class |
|---|---|---|---|---|---|
| Balcony stack | 6 units x (front, slab, 2 rails, door, window glow, awning) ≈ 48 | no | 0 (1 per 3 stacks) | near and middle | A/B |
| Stair spine | `Detail.stairs` ≈ 20 | no | 0 | near | A |
| Washing line | `Kit:sag` 8 + 6 Cloth ≈ 14 | Sway | 0 | near (hookable when it is a `wire` hop) | A |
| Shop-sign cluster | 3 `Detail.sign` + brackets ≈ 9 | no | 0 (neon only) | near | A |
| Lit room (through-room) | walls, ceiling, bed, table, cup, door ≈ 25 | no | 1 | on the route | A |
| Furnace mouth | housing 6, door frame 4, inner neon 1, sparks emitter (rate 6) | doors `Shift` each tremor | 1 | near | B |
| Turbine | `Mover.fan` + housing ≈ 12 | Spin | 0 | near and middle | A |
| Gantry crane | `Detail.truss` ≈ 20 + trolley and hook 4 | Drift | 0 to 1 | middle | B |
| Conveyor | belt 1, 10 rollers, 4 crates | crates Drift | 0 | near (the crawl goes under it) | A |
| Steam vents | 3 pipes, valve, emitter (`smoke_main`, rate 3, life 4) | bursts on the tremor | 0 | near, at most 3 in view | A |
| Tank farm | 3 cylinders, bands, ladder ≈ 15 | no | 0 | near and middle | A/B |
| Colossal chain | far: flat link (4 boxes) alternating with edge-on link (1 slab), 24 links ≈ 60; near (hall 6): links are decks plus lit bolts | no | 0 | far and in hall 6 | C/B |
| Wedged train | far: 8 cars x 2 + 4 window strips ≈ 20 | no | 0 | far, ch I | C |
| Inverted house | house, roof, door, 2 window glows, hung porch 4 ≈ 10 | Sway on the porch | 0 (1 per 4) | on the route in hall 8 | A |
| Inhabited bridge | slab + 6 houses + 6 strips ≈ 13 | no | 0 | far, ch III | C |
| Root curtain | 6 to 10 Wood beams + 20 vines (0.4 x 6 to 20 trim, LeafyGrass colour) ≈ 30 | no | 0 | near | A |
| Waterfall | near: 2 ribbon parts (Transparency 0.15) + a `Beam` with `smoke_main`, TextureSpeed 1.5 so it visibly runs + a mist emitter at the break. Far: 1 ribbon | the beam scrolls | 0 | near (hall 11) and far (ch IV) | B/C |
| Mist pool | an emitter on an invisible box, `smoke_main`, size 20 to 40, rate 2, life 10, transparency 0.85 | drifts | 0 | near, at most 2 per hall | A |
| Light shaft | existing `Mover.searchlight` beam | no | 0 | middle, at most 2 per hall | B |
| Giant statue | far: kneeling figure ≈ 14 blocks + 1 glow eye. Near (Nave): ≈ 60, with cracks and roots | no | 0 | far ch IV; near in hall 10 | C/B |
| Cathedral rib | 2 beams + a keystone, repeated every 40 studs | no | 0 | over the Nave | B |

**Honest limits.** Water is not simulated. A waterfall is a pale ribbon plus one scrolling beam; there is no splash, which suits a gorge with no bottom. Mist is sprites, not volume: it shows as soft blobs when the camera is inside it, so keep it below or beside the route, never on it. Vines are stiff sticks; only porch and washing `Sway` moves. Every emitter and beam is a transparent overdraw cost, so each hall gets at most 6.

## 4. How to build it here

**Builders.** Add `Build/Face.luau` (hall 3), `Build/Works.luau` (4), `Build/Heart.luau` (6), `Build/Under.luau` (8) and `Build/Tilt.luau` (11), and register them in `BUILDERS` in `LayerOne.luau`. Each keeps the contract `(layer, context, door, hall) -> Vector3` (where the chute ends) and ends with `kit:chute`, `Quest.hatch`, `Quest.panel`, `Quest.lookout` and two `context.addNode`, the way `Well` does. `Well.luau` is deleted once all five have moved.

**Routes.** `Routes.of` already gives every non-canyon, non-Yard hall a single list (`Routes.well(seed, chapter, hops)`), and `furnish` places 3 tasks and 2 extra checkpoints. Keep that. What is missing:
- **Paths:** `RouteBuilder.polyline(points)`, which maps distance to position and direction along straight legs (used by Face, Under and Tilt). Works and Heart lay one polyline leg per floor or chamber and call `RouteBuilder.build` once per leg with `start` set, the way `Canyon` chains its runs.
- **Hop kinds** in `RouteBuilder` `HOPS`, `Routes.span`/`fall`, `LEVELS`/`BAG` and `tools/bot.luau` `brainFor`:
  - **plunge:** an anchor 3 below the leaving lip and 6 out. The bot walks off and fires once its fall speed is over 35 and under 60, then lets go past the bottom of the swing. `HookTearSpeed` 70 caps the free fall at about 22 studs (70² / 2·110), so the anchor must sit within 20 below the lip.
  - **slide:** a ramp deck with `step.tilt`. `RouteBuilder.build` makes the deck frame pitched, and the angle must be steeper than `SlideSlopeY` 0.94 (about 20°). The bot holds crouch from the top and jumps at the lip.
  - **mantle:** the landing is 3 to 6 above the take-off (inside `MantleMaxHeight` 4.2 above a root at `HoverHeight` 3). The bot jumps and holds forward.
  - **fling:** one anchor, a gap of 120 to 140, and a landing level with the take-off. The bot jumps off the rope (`GrappleJumpBoost`) on the rise.
  - **crawl:** `step.low` adds a `CrawlLid` 3.5 above a long deck. The bot holds crouch along it.
  
  Hand-make the proof hall's route (`Routes.Faces`), as `Veins` was, and only seed the later halls once the bot has proved ranges for each new kind.
- **Survey** (`Build/Survey.luau`) must learn:
  - the new shells in `NOT_SET` (`FaceShell`, `WorksShell`, `HeartShell`, `UnderShell`, `TiltShell`);
  - the walked surfaces in `WALKED` (`Balcony`, `Porch`, `WorksFloor`, `ChainLink`, `Ramp`, `RoomFloor`);
  - `CrawlLid` in `WELCOME`;
  - furnaces and chain links in `LOOSE`.

  Checks 3 and 4 already catch a vine or root in a hop's way. Add **check 6, cost:** per hall at most N lights, at most 6 emitters and beams, and the instance count compared with a recorded baseline.
- **Tests.** `Bottomless_Test`'s `flat()` rejects any slab 200 x 200 or more: works floors stay at or under 180 in one dimension, and the inverted road is 60 wide. `Void_Test` moves from giants to vistas. `Routes_Test` drops `ringFor` and gains `polyline` and the new `span`/`fall`.

**Void.** Rewrite `Void.giants` as `Void.vista(layer, chapter, spans, x, seed)`. Keep `clear()`/`placed` and the persistent model name `Giants<n>` so `Void.keeps` still holds. Delete the `CoreNear`/`CoreFar` code with `Well`. Each new builder writes its own far ends to `Void.far`: the cliff's continuation and the chains, plain but with strips, at 40 parts or fewer.

**Depth and saves.**
- Every new hall changes its own drop, so `LayerOne` will report `chapter N top should be …` and `gateDepth should be …`. Copy them into `Chapters` (`top` ×3, `gateDepth`) and rebuild until there are no notes.
- **Keep exactly 3 checkpoints per hall** (the start + the 2 from `furnish`). Then the total stays at 39 = `#Story` = `Readout.total`, and saved `checkpoint` and `heard` indices still point at the same hall's pads and logs. A saved player resumes on the same-numbered pad in its new place.
- A 4th pad would shift every later index and mismatch `heard` logs, so don't add one.
- The board's speed check compares pad distances: longer halls only make old runs easier, so `Progress_v5` and `BestDescent_v1` need no bump.
- The straight Face hall is about 2 000 studs long in Z against about 900 before. `LayerOne`'s spans grow by themselves; check that the gorge stays under about 200 parts.

**Order of work.** Every task ends with a rebuild that reports "layer built" with no notes, Survey 0, the bot landing every hop of the changed hall and its warren, unit tests green, and GPU at or under 5.5 ms mean at three spots.
1. **Baseline.** Bot seconds per hall, GPU per hall, persistent part count. No code changes.
2. **`RouteBuilder.polyline`** and the Survey/test plumbing. No visible change.
3. **Test strip in `TestArea`:** plunge first (riskiest, because of the tear speed), then mantle, slide, crawl, fling. Record their ranges in `LEVELS`.
4. **★ Hall 3, The Stacks, as the proof** (Face builder, hand-made `Routes.Faces`, balcony stacks, through-room), plus the ch I vista (train, wall districts, no columns). **The owner plays it before anything else is built.**
5. Hall 8 Tenement (fling).
6. Hall 4 Pump House One (plunge, crawl, furnace).
7. Hall 6 Second Heart (chain, interior).
8. Hall 11 Ossuary (slide, waterfall). Then delete `Well.luau`.
9. Vistas for II to IV, and the dressed `BladeFar`.
10. Re-dress the streets and the Yard with their themes.
11. A full bot run for chapter times; README, docs, `Story` and `Tasks` wording.

**Why hall 3 first:** it is the first tower the player meets. It shows three of the owner's asks at once: no tower, small human-sized things close by, a big vista. Its moves are mostly proven (jump, wall-run, wire, swing, plus mantle). And chapter I is where the time margin is thinnest, so its length gets tested early.

## 5. Doubts: how this most likely fails, and the early sign

1. **Too costly to draw.** Hundreds of small parts by the route, emitters, beams and a lit room. *Early sign:* after task 4, GPU above 5.5 ms mean, or draw calls above 30, on the hall 3 balcony looking along the face.
2. **Routes the bot cannot land.** Plunge sits against `HookTearSpeed`; slide depends on `SlideFriction` on a ramp; mantle has 2.8 reach. *Early sign:* the task 3 strip lands fewer than 9 in 10 tries. If so, plunge falls back to "abseil from the lip".
3. **Sameness under a new skin.** Face (3) and Under (8) are both "along +Z past houses", like the canyon streets. *Early sign:* show the owner three frames, one each from halls 3, 7 and 8. If they can't tell which is which, fail. The open side (3) and the overhead street (8) must dominate the frame.
4. **Losing the one huge place.** With no columns or cores, halls become small things floating in haze. *Early sign:* from each hall's first pad, fewer than 3 vista pieces in view within 1 500 studs, or the owner saying "empty" about the hall 3 gorge.
5. **Chapters drop under 10 minutes.** Pump House One is compact and vertical, slides are fast, and chapter I is already at 10.5. *Early sign:* any new hall's bot seconds below its baseline from task 1. Add floors, porches or sections until it is back.


---

# The skeptic

# Critique of "no towers, no circling"

Checked against the code at c0441e7 plus the working tree. I ran one 2D simulation of `Motion.rope` (scratchpad `sim/fling2.py`). Studio was not used.

## 1. Does it answer the complaint?
- **Face (3), Under (8), Tilt (11): yes.** All three run straight along the gorge, with no core.
- **Works (4) is a hidden helix.** "Each floor turns 90 degrees from the one above", over 7 stacked floors, is a square spiral round a vertical hole. The shaft (hall 1) has the same shape. The owner will say "round again".
- **Heart (6) is still "a giant thing, then down it".** The heart is 90 wide (the tower core was 96, `Well.luau` 286); the route goes in, then straight down its chain. Its "wall-run round a chamber wall" circles too.
- **Circling stays in the first and last halls.** Hall 1 laps a square shaft (`Shaft.luau`, one checkpoint a side). Hall 12 "spirals in on the tower that holds the gate" (`Yard.luau` 2, 146), 340 tall (89-93): the complaint word for word. Ask now, not after the proof.
- **The plain giants stay.** Each street hall has two plain `Blade`/`BladeFar` slabs from haze to haze (`Canyon.luau` 264-271); houses fill only `floor` to `top-56`. Each warren is a plain `PierMass` 300 up and `PierStem` `Void.reach` down (`Void.pier` 112-114; 6 500 in chapter I): eleven plain towers, named and then left. The Face's far end (2 600 wide, 6 500 tall, strips only) is a bigger plain mass than the core it replaces.

## 2. Can it be played?
- **Plunge.** The tear check runs once, when the hook arrives (`Controller:updateRope` 361). From rest that leaves 70/110 = **0.64 s** (22.3 studs); off a 20° slide at 75 it is **0.39 s** (18.9 studs). The aim must be within 8° (`SnapAngle`, no wider on touch), in first person (`LayerOne` 208), on a hold rushing up past the eye. The bot sets its camera exactly (`bot.luau` 57-62), so its pass rate says nothing about people. It also **contradicts the game's teaching**: README 58 ("you can't drop and catch yourself"), the urgent lesson "Hook before the drop, not in it" (`Lessons.luau` 23), and hall 4's own log (`Story.luau` 23). `fireGrapple` works on the ground, so a player who learned the lesson turns every plunge into an abseil anyway.
- **Fling, 120 to 140 level.** Proven single swings stop at 94 with a 14 drop (`Lanterns`, `Still`). In my simulation 90/14 lands over a 17-stud spread of release points; a level 130 lands only with the anchor 57 up, at the 85 `GrappleRange` limit, over a **3-stud** spread (16 with a 10 drop). The bot lets go 14 to 21 past the anchor (`bot.luau` 103); a fling needs about 48. And `attempt` aborts when the body goes 14 below the landing (214); a level fling dips about 20, so every fling would be logged FAIL.
- **Slide.** `SlideSlopeY` 0.94 is 19.9°, so hall 11's 18 to 19° floors do not start a slide from rest. A slide lasts only while C is **held** (`stepGround` 498), with no toggle in `Controls`: the long slide is the Shift complaint again. It ends "through the waterfall's mist", against the design's own rule.
- **Mantle.** `tryMantle` runs only in the air, and a jump rises 8 studs, so a 3 to 6 rise is a plain jump. A real mantle (8 to 13) makes `Routes.jumpRange` take a negative square root (275) and breaks `Routes_Test`.
- **Face wall-runs.** `tryWallRun` takes any wall within 2.6 without `NoWallRun` (set only on smooth surfaces), so a balcony jump beside a front becomes an unmeasured wall-run. `HOPS.wallRun`'s second plate at side -15 hangs in the open air.
- **Floors under floors (Works, chain, hall 8's lower row).** A 35-stud drop lands at 88 speed: 48% damage, not death. Players drop through the stack and skip hops, and they see floors, against the spec's anti-goal. Sizing pieces under 200 to pass `Bottomless_Test.flat()` passes the test, not the rule.
- **Hall 8's anchors are hidden.** `Controller:aim` rejects a hold with something in front of it (260-262), and a beam above a house hung roof-down is behind that house.
- **Holding keys.** An abseil is Q held at 22 studs a second (3 s for 66). Halls 4 and 6 chain them.

## 3. Can it be drawn?
- **The pass mark cannot fail.** `Lamps.budget` sheds shadow lamps until the mean is under 5.5 (`Lamps.luau` 73-80), so "≤ 5.5 ms mean" holds by construction and new geometry is paid for in lost shadow pools, the eerie look. Halls 11 and 12 already hold none (README 69): **hall 11 has nothing left to shed**, and it gets the waterfall, mist, roots and vines.
- **The Face has no total.** 32 chapter I hops measure about 2 600 studs and drop about 790. Balcony units of 20×12 at 8 parts: 130 columns × 40 rows ≈ **41 600 parts**, twice the whole layer's 21 000; even ±60 studs round the route is 10 400, and streaming loads about 2 000 studs of it at once. A cap per piece means nothing without a cap per hall.
- **Particles.** `WeatherClient`'s `FogBank` already holds about 115 sprites of 60 to 95 studs; mist pools are small beside it. Mist the camera passes through fills the screen, and hall 11 is built round that moment.
- **Fine:** vistas at ≤ 90 persistent parts a chapter (today about 85); flat-link chains; CastShadow off.

## 4. Can this code build it?
- **`RouteBuilder.line` already exists.** Canyon chains runs with `start` (`Canyon.luau` 245). Face and Under are single straight lines, so `polyline` is barely needed.
- **Really new:** pitched decks (every deck is a level `CFrame.lookAlong`); rising hops; bot brains for slide, fling and plunge, and the `attempt` fix; a Works route maker, since a chapter II swing (82 to 88 plus a deck) or wire (104 to 116 plus a deck) does not fit a 140×110 floor.
- **Well.luau:** about 60 of 347 lines survive (chute/hatch/panel tail, `buildPiece`, `tend`). The spiral, `ringFor`, cores, `buildTower`, hanging towers and the lookout views on the circle (333-338) go.
- **Survey check 4** is a straight 4×6 box from `from` to `to`; it misses anything under a swing's or fling's dip.

## 5. Saves and times
- **Right:** 5 (shaft) + 10 × 3 + 4 (Yard and gate) = 39 = `#Story`; three pads a hall keeps the `checkpoint`, `heard` and `Tasks.key` indices.
- **Missing:** `context.checkpoint` numbers pads in build order (`LayerOne` 47); a builder that makes floors or chambers out of route order renumbers them.
- **Wrong about the bests:** the speed check (`Timing.reach`, 330 studs a second) is beside the point. Hall bests and `BestDescent_v1` were set on routes that will be gone. `Funnel.luau` says the place is not yet published; if so, nothing is needed. Once published, clear the changed halls' bests and use `BestDescent_v2`. Renaming hall 4 renames Funnel step 6.

## 6. Time
Bot seconds (240 = 10 minutes): I 252, II 295, III 331, IV 335.
- **Chapter I:** 12 s margin; the Face holds only with 32 hops of the same kinds (through-rooms and mantles are short).
- **Chapter II is at risk.** Pump House One drops 210 to 280 against Veins' about 720, in short hops only; at half Veins' time chapter II is about 245, and Heart's abseils are quick.
- **The 2.5 is a guess.** The owner has played: ask how long chapter I took.

## 7. Order of work
- **Hall 3 is the right hall** (first tower met, fewest new moves, tightest chapter), built the expensive way.
- **The cheap taste test:** `build = "Canyon", runs = 1, reach ≈ 2000, walls = "houses"`. `Routes.canyon` accepts one run (the `assert` wants only an odd count), and `buildHouses` already makes doors, signs, washing and lit windows. Add a flag that drops one blade and set `NoWallRun` on the fronts: no tower, small things close, the open gorge, with no new hop, Survey rule or brain.
- **Also first:** deleting `place(9, …GiantColumn)` in `Void.giants` is one block, seen everywhere. The test strip for new moves should come after the owner approves, not before.

## 8. Also wrong about the code
- Lights are not 0.7 ms each: `Kit:glow` lights have `Shadows` off, and `LightClient` shadows at most 5.
- `furnish` runs only on seeded routes. `Routes.Faces` must place its own pads and tasks, as `Veins` does.
- Replacing hall 4 throws away `Veins`, the one route written to teach.

## Amendments (each can be taken or refused)
1. **Cut the timed plunge.** Every rope descent hooks on the lip (abseil or swing), so the teaching stays true.
2. **Flings drop at least 10, or span no more than 100**, proven on the strip, with their own bot release and the `attempt` dip allowed.
3. **No slide over about 2 s unless `Controls` gains a slide toggle.** Tilt 22° or more; no mist at a slide's exit.
4. **Mantle hops rise 8 to 13**, with `jumpRange` fixed for rises; otherwise call them jumps.
5. **Face:** `NoWallRun` on every front but the plates; decks 3 or more from the face; one-sided wall-runs.
6. **Works:** no floor under another. Floors step along +Z by a floor's length and turn +90 then -90; no floors below, no ceilings; at least 3 chapter II hops a floor.
7. **Heart:** passed through mid-hall, not the hall's spine; at most a third of the hops on the chain; the chains become vista.
8. **Hall 8:** anchors stand clear of the house bodies, so the hook can see them.
9. **A cap on new dressing per hall:** no more than the baseline count plus 20%. Dense only within ±40 studs of the route line. Beyond `NEAR`, strips only.
10. **Measure GPU with the shadow count pinned** (1 lamp, lens off) and log how many shadow lamps each hall holds. Hall 11 must not get dearer than today.
11. **Dress `PierStem`/`PierMass` and `BladeFar`, and delete the GiantColumns,** in the same step as the first vista, not in step 9.
12. **Ask the owner now about the Yard's spiral round the gate tower and the shaft's lap,** and how long chapter I took them.
13. **Saves:** 3 pads per hall, made in route order. Clear the changed halls' bests. Use `BestDescent_v2` if the place is published.
14. **Survey:** add an arc check for rope hops (the pendulum path from anchor and rope length).

## Corrected order of work
1. Ask the owner (amendment 12). Take the baseline: bot seconds, instances and pinned-shadow GPU per hall.
2. Delete the GiantColumns and strip the piers and blade-fars. Rebuild and measure.
3. **Hall 3 as a one-sided Canyon** with denser houses near the route and one through-room. Owner plays it, then decides on taste.
4. Only if approved: the test strip for slide, rising mantle and fling (no plunge), plus the arc check in Survey.
5. Hall 8, then 11 (pinned budget), 4 (stepped floors), 6.
6. Vistas II to IV. The Yard and shaft as the owner decides. Full bot run and README.

## Built so far
**1. Baseline** (c4795f8): above.

**2. The plain giants go.** The nine `GiantColumn`s a chapter are deleted from `Void.giants`. What stays plain in the
middle and far distance is dressed with few parts, since it is always loaded (`Void.dress`): bands round it at
widening steps away from the route (30, 90, 170, 280, 430, 640, 920 studs: storeys, not stripes), a lit row of
windows in the first gaps on the faces a hall looks at, and ribs down the near 1 500 studs. Each pier stem has seven
bands, two rows and four ribs; each pier mass two bands; each street's far blades three or four bands and a row or
two. Always loaded: 1 015 parts before, 1 200 after (148 columns out, 333 dressing in: 18% over, inside the fifth).
GPU with one shadow lamp, pads 6 to 36: within 0.1 to 0.2 ms of the baseline either way (halls 3 and 10 measured
twice: 5.11 and 5.06, 5.46 and 5.50, against 5.14 and 5.40). The roof (hall 1) cannot be compared: two sweeps one
after the other at pad 1 gave 3.78 and 6.12, so `PinShadows` now holds the sun's shadows off as well. Looking out
from pads 12, 24 and 33 toward where the nearest column stood: the column is gone; at 24 the gorge is now empty haze
there, which is the design's doubt 4 ("losing the one huge place") until the vistas are built.

**2b. Muted** (the owner: "why its so color full, like this game is post apocalyptic"). The lit rows in the chapter's
colours are now rows of dead windows (`FarWindows`, dark); only a pier stem keeps one short run lit, in `Void.EMBER`,
an old dim warm bulb. `Void_Test` checks that glow is dim and near grey. No saturated colour is added out there; the
33 glows in chapter colours that remain in the far ends are the pier doorways' frames, older than this work. Always
loaded: 1 211 (19% over the baseline). Pinned GPU from pads 9, 21 and 30: 3.09, 5.65, 5.57 ms mean (`Measure.at`,
not the sweep). The bot was not run for this step, at the owner's word.
