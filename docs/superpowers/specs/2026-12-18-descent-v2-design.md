# Descent v2: the structure is the way down

After playing a second time on 2026-12-18 the owner said (their words):
1. "why all of them hall have same entrance and exit? also then have the same thight space inside the entrance?"
2. "why its so color full, like this game is post apocalyptic"
3. "the plaform, wall climb walls, (what i want from them is they ARE part of the structure, not some generic obby game design)"
4. "i want the user / player to have many ways to descent (ex. chap1 i want to have 4-5 different ways to descent in that hole, more on running and grapling, the 'ways' should be branching, merging, etc...) with this type of platform we are creating the scenery it self and the user can see the 'megastructure'"
5. "remove the people make them like 'logs' from the past that will give the info about the player. so the more we descent the more we understan the 'lorn' (megastructure)"
6. "i want each chapter SETTINGS have specific doing / relevance to the 'lorn' megasturcture"
They also asked that the bot not be run for now.

A designer wrote the design below; a skeptic argued against it from the code. The director's rulings come first
and override the design where they differ. This replaces the order of work in the no-towers redesign.

## Rulings
- The skeptic's amendments are accepted. In short: the structure is placed by hand and comes first, and the ways
  down are found on it; a generator only fills repeats (the design's "pick steps, then put building under them" is
  today's obstacle course with new surfaces). At least four ways down from every meeting point, with ways that
  cross between meeting points. Every way is at least 70% running or grappling. Slide and lowering on the rope
  become taps, so nothing is held. Pads get their own table, numbered by depth, apart from the logs. Each edge is
  proved by a static test from the movement numbers, not by long bot runs.
- Each chapter is a part of the Lorn with a job (owner's point 6). Working proposal, for the owner to change: the
  Lorn is one production line met backwards from its mouth: Dispatch (what was sent up), the Works (power and
  coolant), the Proving Rows (copy streets where each batch of residents was tried), the Still (where things are
  made and unmade). Each chapter's exit is the thing that carried its product upward.
- First proof, built by hand: the top of chapter I from the roof's edge to the first meeting point. From the edge
  four ways down are seen at once; one crossover; structural pieces only; holds told by shape; the muted palette;
  no people; two logs; tap to slide. The owner plays it and says yes or no to the direction before more is built.
- Frame cost is judged with shadows pinned, against today's real figures (5.4 to 5.6 ms), not a bar below them.
- Defaults taken where only the owner can decide, until they say otherwise: holds are found by shape plus small
  white dots on the HUD that can be switched off; the lift is a ride and the other chapter ends are played;
  tight crawlspaces are one short optional shortcut a chapter; the logs build to the player being a copy the
  Lorn made.

---

# The design

# Lorn Descent v2: one hole per chapter, many ways down

Level design, from the code in the working tree on `2026-12-18-body-and-effects` (2b30b79 plus edits). I have not built or measured anything here. Note: `Build/Cliff.luau` shows as untracked in git status but is not on disk now, while `Halls[3].cliff = true` still points at it. Someone is changing hall 3 at this moment.

---

## 1. The owner's five points, answered from the code

### (1) Why every hall has the same door and the same tight space inside it
Every hall ends, and the next one begins, with the same three pieces of code:
- **Exit:** `Kit:chute(edge)` (`Kit.luau` 297). It is always 30 wide, drops `ChuteDrop` 150 over `ChuteRun` 240, and has the same walls, roof and 18 lit strips. `Canyon` (line 284), `Well` and `Yard` call it on a `MouthDeck`. `Quest.hatch` puts two striped leaves over it and `Quest.panel` puts the "exit control" next to it.
- **Entrance:** `LayerOne` (line 92) calls `buildWarren` between every two halls. `Warren.luau` always starts with the same `LOBBY` room, 30×32×26 (line 16). The `repeat … until` at lines 260-263 forces its first tube to be the `hall` kind (8 wide, 9.5 high). After that come 4 or 5 folded lanes 100 wide (`REACH` 50, `PITCH` 30), picked from crawl, stairs, squeeze and drop, and then the same lobby again. `Void.pier` wraps the whole thing in the same plain pier.

What this was for. Each job still has to be done some other way:
1. **The task lock.** The hatch is a `TaskDoor`. It stays shut until `Together` sets `Open<n>`.
2. **The change of chapter.** `LayerOne` sets `Top<i> = door.Y + ChuteDrop - 10`, and the mood fades over `FADE` 120 studs on the slide. `Halls.at(y)` uses those `Top` values to tell which hall a height is in (objective, timing, HUD).
3. **A fixed hand-off.** Every builder keeps the contract `(layer, context, door, hall) -> Vector3`, so `LayerOne` can chain twelve builders that know nothing about each other.
4. **Loading and pacing.** The warren folds a long walk into a box about 140 wide that is cheap to load. It also spaces the halls about 900 apart along Z, so the next hall streams in while the player crawls.
5. **Dread.** `DreadClient.insideWarren` reads the `Warren<i>` boxes. Inside one it dims the shade to 0.5, makes lamps flicker and shows the Watchers.
6. **The first pad.** It sits just past the lobby. That is where the hall's clock starts (`Timing.startOf`) and where Funnel counts the hall as reached.

### (2) Where the colour comes from
| Source | Where | What it is for |
|---|---|---|
| Chapter `colors.main` and `accent` | `Chapters.luau`. III is magenta 255,92,178 with cyan 70,214,255; IV is red 255,76,56 with blue 150,196,255 | `Kit:glow` uses them by default, so they colour almost every neon part and light in the map |
| Gameplay glows | `RouteBuilder` 141 (a line on every deck's leaving edge), `Styles` (a glow on every deck, the top cap and strip of every plate, every anchor and post), `Kit:checkpoint` strip, `Canyon` crossings | They say "jump here", "hook here", "run here". This is the obby look |
| Hall `lamp` overrides | `Halls`: 255,172,92; 255,64,50; 70,214,255 | Tell two halls of one kind apart |
| House paint | `Styles.PAINTS`: teal 150,196,190, salmon 222,168,140, lilac 196,190,214 | Houses, roof decks, ch III plates, washing |
| Task lights | `Quest` `OFF` red 255,70,50 turning to the accent colour; red valve wheels (`Detail` 152) | Show what is on and what is off |
| The signal | `SignalClient` `GREEN` 110,255,130, 7 neon shards and a light | The way on, node by node |
| People | Remnant scarves and staffs in chapter colours; neon eyes | Who to talk to |
| Builders, Yard | eyes `PALE`, belly 255,170,90; Yard `RED`, `GREEN`, `GOLD` | Machine mood |
| Weather motes | `WeatherClient` 18-21: amber, orange, **pink 255,150,220**, blue | Air |
| Mood | `Saturation` **+0.15, +0.12, +0.25**, 0; strongly tinted `AirColor` (III is violet 132,88,170); purple `Ambient` in III and IV | Each chapter's tone. Positive saturation pushes colour up on top of everything else |
| Bloom | `Intensity` 0.9, `Threshold` 1 | Every neon part blooms |
| Surface base colours | `Kit.SURFACES` 196 to 240: near-white concrete | Clean, bright stone that takes on whatever colour the light has |

### (3) What is "obby" about the platforms and walls
Every deck is a loose rectangle from `Styles.DECKS[chapter]`: Platform, Block on a Mega foot, RoofHouse, Capital on a stem. It is held up by one `brace` beam to the nearest blade (`Canyon` 25) and has a glowing line where you leave it. Pads (`PADS`) zigzag ±2 or ±3 studs at even gaps. A wall-run is a `RunPlate`, a free slab 2×44×44 at side 5.6 or -15 (`RouteBuilder` 74), with a neon cap and a neon strip. An anchor is a 5×5×5 cube over a lit plate. Holds are known by name (`Kit` `HOOKS`: Anchor, Wire, SwingGirder, AbseilArm, HookWeight, plus Builder parts) and get the `Hook` attribute that `Controller:aim` reads. The rhythm comes from `Routes` `dealer`: one bag of 8 hop kinds, shuffled, with the same ranges (`LEVELS`) in every hall. Nothing on the route belongs to the building around it.

### (4) Branching
None. `RouteNodes` is one ordered list, `SignalClient` walks it in order, and `context.hops` is one line. Lines that would pass each other in a canyon are kept apart by `Routes.Crossing`. The only ways off the line are accidents, such as a wall-run on any wall that lacks `NoWallRun`.

### (5) People
- **Remnants with a `who`.** There are 15 (`Tasks.Remnants`: porter, tenant, tender, welder, twin, counter, neighbour, verger, sorter, listener, keeper, child, vane, edge, liftman). Each has a Talk prompt and lines before and after the task. **They are the only thing that explains a task** (where the fuses are, why the hatch is shut), and two of them teach (Oda: "Hook only what is lit"). The game depends on them for this.
- **Decoration.** Three people on every crossing in the lived streets (`Canyon` 235). Rooms of people facing the wall (`Warren` 173). Watchers at the ends of corridors (`Warren` 301; `DreadClient` makes them vanish and fires the `Dread` sound).
- **Lived-in places with nobody in them.** The tender's post (`Detail.tenderPost`) and the camp (`Detail.camp`). The Listener stands at the Yard's start.
- **Lessons** do not depend on anyone: `Lessons.luau` teaches by doing.
- **Lore** sits in the 39 terminals, one at every pad (`Story`, `Kit:terminal`).

---

## 2. The new shape of a chapter

**A chapter is one hole, and there are no towers in it.** Each hole is a rift that slants down and along +Z, about 600 to 900 wide. Its walls are the megastructure cut open, so the player sees it in section: floors, rooms and machines. One wall breaks open in places onto the gorge beyond (`Void.gorge` stays). Lines run down the rift's length and across it. None of them goes round anything.

**Inside the code a hall becomes a "stretch".** The twelve entries in `Halls` stay: three stretches to a chapter, each running from one **hub** to the next. This is a deliberate challenge to "stop being twelve halls". The player never sees a hall, but `Timing`, `Funnel`, `Badges`, `Tasks.key`, `Halls.at` and the board all keep their shape.

**Nodes:**
- **Hubs.** Shared, always passed. Each has a pad, a log and a task item.
- **Merges.** Shared places in the middle of a stretch.
- **Stands.** On one line. Some have a pad of their own.

**Edges**, each with the numbers it must meet (Config and the proved `LEVELS`, chapter I):
| Edge | Rule | Limit |
|---|---|---|
| run-jump | gap 14 to 16, drop 6 to 8 | `jumpRange(6)` = 26.6: 40% spare |
| drop-down | 15 or less | `SafeImpact` 62 allows 17.5 |
| wall-run | real wall 44 long or more, 14 drop, landing 12 or less out | 1.7 s × 30 = 51; `WallJumpOut` 26 |
| swing | gap 76 to 82, hold 40 above the edge, drop 13 | `GrappleRange` 85 |
| wire | 94 to 104 long, drop 0.39 × length | proved |
| abseil | 48 to 50 | Q held 2.3 s at `ReelOutSpeed` 22 (see doubts) |
| slide | slab steeper than 21°, 2 s or less | `SlideSlopeY` 0.94 = 19.9°; no slide toggle |
| crawl | lid 3.5 high | stays down by itself |
| fling | span 100 or less, drop 10 or more, only once the test strip has proved it | skeptic amendment 2 |

**There is no climb move.** "Down a pipe rack" means drop-downs of 15 or less between its tiers, or an abseil off its top.

### The five lines (each chapter dresses them its own way)
- **R, runners.** Gantries, beam grids, slabs, long wall-runs. Quick, small hops.
- **H, rope.** Crane arms, hook blocks, chains, cables, out over the middle of the hole. Swings and wires. Long views.
- **E, exposed.** Down the faces: balconies, ledges, facades. Slow, with the most to look at, and most of the logs.
- **T, tight.** Inside the wall: service stairs, ducts, crawls. Made by the `Warren` tube generator. Dark, with `DreadClient`'s dread. This is where the warrens go: one line, not a gate everyone passes.
- **X, hidden.** Short and hard: behind the lift guide rails, under an overhang. A long wire, a swing at the edge of its range, and chains. Off-line logs.

### Chapter I, "Last Light": one hole from the roof to the lift
Depth: from the roof lip (-40) to the lift landing (about -2 550), then the lift down 300 through the lid. Length: about 3 000 in Z. The top 400 is the freight shaft's mouth, as now; below it the hole breaks open into the rift. Its strata give the old hall names: stretch 1 **Freight Lift 7** (the shaft cut open, freight offices on its faces), stretch 2 **The Arrivals** (station platforms in section, a train hanging nose-down into the hole), stretch 3 **The Stacks** (homes in section, the cliff of doors).

Stretch 1: drop 840, Z 1 000, 3 shared nodes, about 60 stands and 75 edges.

```
H0  ROOF LIP  y -40   pad 1, log 1         (first hook over the plinths, as now)
 |-R- service gantry -> 2 wall-runs on shaft panels between ribs -> slab slide 40 @ 23deg -> drop 14 --+
 |-E- freight-office balconies (jumps 15) -> stair fragment 60/40 -> facade ledges x4 (13 each) ------+
 |-H- crane jib: swing 80 -> hook block -> wire 100 down the lift cables -> swing 78 -----------------+
                                                                                                      v
M1  THE CROSS-GIRDER  y -420   pad 2, log 2, fuse 1   (all three meet: a lattice girder spanning the rift)
 |-R- I-beam grid (jumps 14, eye-bolts) -> fallen slab -------------------------+
 |-T- door in the girder's pier -> service stair -> duct crawl -> stair -------+--> M2 y -640 (R, T, E join)
 |-E- facade ledges -> balcony row ---------------------------------------------+        |
 |-H- lift cables, wires 2 x 100 -----------------------------------------------------+   |-R- gantry -> wall-run --+
 |      \-X- behind the guide rails: counterweight chain, swing 82 at the range        |   |-E- balcony row --------+
 |           limit, wire 104 into the dark, log (off-line) -------------------+-------+                           v
H1  THE LID GIRDER  y -880   pad 3, log 3, scope  <---------------------------+---------------------------------------+
```

How each line measures up in stretch 1 (bot seconds are estimates: chapter I bot pace is about 23 studs a second, a player 2.5 times slower):
| Line | Path (studs) | Edges | Bot s (est.) |
|---|---|---|---|
| R | 1 900 | 34 | 85 |
| E | 1 600 | 26 | 90 |
| H | 1 400 | 14 | 65 |
| T (M1 to M2, in place of R's 800) | 500 | 12 | 40 |
| X (M1 to H1) | 420 | 4 | 25 |

Stretches 2 and 3 have the same structure: 5 lines, 2 merges, about 75 edges each.
- Chapter I in all: about 225 edges and about 9 pads, against roughly 100 hops today.
- Fastest mix of lines: about 230 bot seconds, which is 9.6 minutes. The fastest combination has to be lengthened to 240 or more before it ships.
- Typical mix: about 255 bot seconds, which is 10.6 minutes.

**What replaces the chute and the crawl.** Every chapter ends at one throat, and each throat is a different kind of passage. The task lock lives there and only there:
- **Roof to I:** the lip, as now.
- **I to II:** **Freight Lift 7** (`Quest.lift` already exists). Three fuses power it, and it sinks 300 through the lid into the pump works; the mood fades on the ride. Line X can ride the counterweight down the same shaft once power runs.
- **II to III:** **the drain.** Three valves empty the main. Its end cap opens, and you go down inside the tilted pipe: slides of 2 s or less between ring flanges, about 300 down, out of a broken mouth over the street.
- **III to IV:** **the night car.** Lighting the three lamps powers a gondola (`Mover`). It rides a cable 700 across open gorge and 350 down into the Still's fog.
- **IV to the gate:** the ledge, reached straight. The Yard's spiral goes.

**Chapter II, The Rust Veins.** The hole is a hung works, and its fabric is industry that moves. The coolant mains are 20 to 40 thick and run along the rift like roads. Gantry cranes cross it on rails. Pistons (`Mover`, on the 42-second move), chains, furnace mouths. The spare heart hangs in the middle and is passed through, never circled.
- R runs on the tops of the mains (a grating plank on each).
- H swings from crane hooks, one of them on a moving trolley; a moving hold already works (Builders).
- E follows the works galleries: control rooms, and the tender's post with no tender in it.
- T goes through a dry main and the heart's chambers.
- X rides down the piston rails, timed to the move.
- Palette: oxide, steel, verdigris; furnace orange only at furnaces and vents.

**Chapter III, Lantern Rows.** The hole is a rift through a stacked city: streets hung one under another and cut open, with bridges, washing and outside stairs.
- R runs along roofs and real gable walls (the wall-runs).
- H takes lamp cables and washing lines as wires, plus a street crane.
- E goes through houses and rooms (the Tenement's windows).
- T takes drains and back stairs.
- X runs under an upside-down street, with holds that stand clear of the houses (skeptic amendment 8).
- The only warm colour is the lanterns the people hung before they left.

**Chapter IV, The Still.** Ruin, nature and strange vast things. The hole is a fallen nave and ossuary: arches tilted over, ribs, roots, a ribbon of waterfall, and **dead Builders** stilled on the walls, whose legs are beams and whose joints are holds.
- R slides down the tilted arches (2 s or less each).
- H swings on the dead Builders and the ribs.
- E follows the arcade galleries in section.
- T crawls through root-choked shelving.
- X goes down the waterfall's wet wall: wall-runs on stone.
- The gate is seen far below from the first hub, and the way to it is straight.

---

## 3. Structure as route: the kit
**Rules for the whole kit:**
- `Kit:part` sets `NoWallRun` on everything; only `RunWall` parts clear it, which flips today's default.
- `Hook` goes only on the hold piece itself.
- Every piece is given its `holder` (wall, column or beam). It must touch that holder within `TOUCH` 4 or bring its own hanger (chain, strut or rebar) up to one.

| Piece | Player does | Parts (rough) | How it reads, without colour |
|---|---|---|---|
| Broken floor slab | runs; jumps off the torn lip | 8: 2 or 3 stepped slab pieces, 5 rebar ends | torn, jagged lip with rebar against the haze |
| Rebar beam | runs along it, 4 wide | 5 | spalled end, rebar showing |
| I-beam grid | runs the flanges; hooks the eye-bolts at crossings | 24 for 8 beams (web and two flanges) plus 4 bolts | the beam's profile; rings at the crossings |
| Pipe rack | runs the top tier; drops tier to tier, 12 each | 20, with a grating plank over the pipes | grating; drip stains |
| Gantry and rail | runs it (`Kit:catwalk`, `Kit:rail`) | 15 | handrail and posts; a worn strip |
| Balcony row | jumps balcony to balcony | 8 a balcony | rails and doors: human scale |
| Stair fragment | walks down, jumps the missing flight | 30 (steps at 1.2, hidden ramp) | steps |
| Lift guide rails | X line; the counterweight's shackle is a hold | 20 | twin T-rails with brackets every 20 |
| Cable bundle | hook and roll down (`Kit:wire`) | 12: wire, 3 sag cables, clamps, pulley | a taut cable with a pulley at its high end |
| Crane arm | swings from the hook block; stands on the cab | 35 (`Detail.truss` and a hook block of 4) | **the hook block is the hold** |
| Duct | walks or crawls inside (T) | 6 a segment plus ribs | an opening into dark |
| Fallen slab at a tilt | slides | 6 | 22 to 26°, still bonded at its broken end |
| Facade with ledges | walks the sills; **wall-runs the blank party wall** | 30 for 50×40 | ledges; the run wall is plain, 50 long, with a pipe at hip height and black scuffs |
| Tank and ladder | stands on top; drops 12 to a ring walk | 14 | the ladder is a sign only (there is no climb move) |
| Chain | hook a shackle, swing or lower | 4 a link | big links; shackles |

**Holds without lit steel.** A hold is a **shape**: an eye-bolt (a ring of 4 boxes round a dark hole), a crane hook block, a shackle or a pulley. It carries a **worn bright patch**: the metal lighter in value (150,146,140 on rust 92,64,48), not a different hue. On the rope lines, every second or third hold has a caged work lamp hanging under it: a real lamp, warm, that marks the hold without tinting it. The **HUD ring** (`Hud` 187-191, snapping in `Controller:aim`) stays as the honest signal, red when the hook would tear. Wording changes from "lit steel" to "hooks and rings" in `Lessons` (hook), `Story` log 13, the README and Oda's line.

**Wall-run walls are real walls**: a party wall, a shaft panel between two ribs (ribs every 128, which leaves 94 of panel), a gable end, a tank side. Every one is 44 or longer, with a landing at its end and scuff streaks where others ran.

**Nothing floats.** Every piece hangs from something that hangs from something, up into the haze. Survey proves it (section 6).

---

## 4. Palette and light for a dead place
| Ch | Colours (RGB) | Accent, only where the world has it |
|---|---|---|
| I | concrete 118,112,104 · rust 92,64,48 · soot 38,36,34 · dust 150,128,108 | sodium work lamps 255,176,96; the last sun above |
| II | oxide 86,52,38 · steel 70,72,74 · verdigris stain 78,96,88 · steam 120,96,84 | furnace 255,110,40 at furnaces and vents only |
| III | damp plaster 104,100,92 · tar 44,42,40 · mould 70,82,58 · haze 88,90,96 | lanterns 255,200,120, and a few windows |
| IV | bone 140,138,130 · ash 72,72,74 · lichen 96,104,90 · fog 112,120,128 | cold warning light 170,200,230; **the green at the gate, the only saturated colour in the game** |

**Mood (`Chapters`):**
| Ch | Saturation | Contrast | Tint | Ambient | AirColor / Decay |
|---|---|---|---|---|---|
| I | -0.15 | 0.12 | 255,244,232 | 120,108,104 (Outdoor 140,124,116) | 196,164,136 / 110,84,72 |
| II | -0.2 | 0.14 | 255,238,226 | 110,92,84 | 150,112,92 / 92,62,52 |
| III | -0.25 | 0.14 | 242,244,246 | 84,86,92 | 104,104,110 / 60,62,70 |
| IV | -0.35 | 0.16 | 232,238,244 | 90,96,104 | 128,136,142 / 78,86,96 |

Bloom: `Intensity` 0.5, `Threshold` 1.4, so only real lamps bloom. The grade takes colour out of the dark and leaves the lamps warm.

**What happens to each colour source:**
- **Removed:** every gameplay glow (deck lines, anchor, plate, post and checkpoint strips, crossing glows); remnant scarves and eyes; the pink motes.
- **Muted:** `colors.main` and `accent` become the accent lamp colour; `PAINTS` become faded tints within 15 of grey; `SURFACES` base colours drop to 120 to 160; hall `lamp` overrides go.
- **Kept:** the Builders' eyes; furnaces; task lamps (they become the world's own lamp, off and then lit, with no red); the launcher lamp.
- **Changed:** the signal (below).

**Finding the way without markers:**
- Each hub is the brightest place in view: one working lamp with a shadow, the place `LightClient` spends its budget.
- Every split is composed: from the split point, each line's first piece is lit from behind against the haze or a facade.
- Worn paths: lighter strips and chalk arrows left by earlier descenders. These are also logs (section 5).
- The green signal stops leading hop by hop. `RouteNodes` holds hubs only, so the green flicker is seen far below, waiting at the next hub: rare, and it means something.

---

## 5. Logs, not people
**Removed as living things:** all 15 remnants, the people on the crossings, the rooms of people facing the wall, and the Watchers. `Quest.remnant` goes. `DreadClient` keeps the flicker, the dim and the `Dread` sting, set off by sound: footsteps ahead that stop.

**What takes over each job:**
- **Lessons:** already `Lessons`. Oda's "hook only what is lit" goes.
- **Tasks:** each task is something the place needs, told by a find at the hub.
  - Chapter I: a maintenance card on the lift car reads "LIFT 7 · NO POWER · FUSES OUT: CROSS-GIRDER, PLATFORM 4, ROOM 1". The fuses sit at the three hubs.
  - Chapter II: a pressure readout gives the valves.
  - Chapter III: the lamplighter's list.
  - Chapter IV: the beacons' schematic.
  - The objective line at the top left stays. The board at the throat sends players back to whatever they missed (`TaskSpots`).
- **Lore:** the logs.

**What a log is.** A recorder (voice), a maintenance record, a child's chalk drawing, a notice, carved marks, or a machine readout. Each one is a small object with a "Listen" or "Read" prompt. 38 logs plus the gate make 39, spread over the chapters as 9, 10, 10 and 9. Each chapter has 3 at hubs, at least one on each line, and 2 on its X line. `Readout.total` stays `#Story`. A test holds that every `Story` entry has exactly one `LogItem` in the built map, so "logs n/39" stays honest.

**The arc (10 beats).**
1. Somebody climbed up first. Above is only more city. "Somewhere green below."
2. The Lorn builds itself. Freight sheets show deliveries to floors nobody ordered. The Builders were never told to stop.
3. Homes came before people: two million made beds, names already on the doors.
4. It is alive enough. Coolant is blood, and there is a spare heart. The tools in the works fit hands nobody has.
5. Why they went down: a notice reading "EVACUATION DOWNWARD. LOWER LEVELS PREPARED."
6. Why they stopped: each lower street was the same as the one above. A child's drawing shows the same family on every floor.
7. The records find "Resident issue 41: identical to issue 1." The Lorn makes the people too.
8. The Still: Builders come to stop here. In the ossuary, a shelf of arms "that are neither". The launcher on your forearm fits it.
9. The player: footprints exactly as far apart as yours; a log already in your handwriting; "You do not have enough legs".
10. The gate: every earlier log was yours, from earlier issues of you. You can go down because you were made to go down. It asks what you will leave behind.

**Samples.**
- I (machine readout): "FREIGHT 7 · MANIFEST · 400 BEDS, 400 CUPS, 1 RESIDENT. DELIVER TO: NEXT FLOOR DOWN. ORDERED BY: NO ONE."
- I (recorded voice): "Last of the sunlight. I stood in it until it moved. From here on it is lamps." (kept)
- II (maintenance record): "Valve key does not fit any hand on the crew. Fits the Builders' second joint. Logged, again."
- II (notice): "EVACUATION DOWNWARD. LOWER LEVELS PREPARED. TAKE NOTHING. EVERYTHING IS ALREADY THERE."
- III (child's drawing, chalk): "A house, a lamp, four people. Under it the same house, the same four. Under that the same. It goes down the wall out of sight."
- III (recorded voice, Pim's line re-voiced): "Are you a Builder? You do not have enough legs. ...Mother, it's the one from the drawing."
- IV (carved marks): "Tally marks, in fives, down the pillar. The last group has four. The scratches are fresh, and the same width as your hook."
- IV (sorting label): "LEFT. RIGHT. NEITHER. Issue 1 to issue 40: returned. Issue 41: still descending."

**What happens to the existing texts:**
- **Kept**, as recorded voices of earlier descenders: every `Story` log except the four below. They already carry the arc: the cups (9), the door numbers (10), the room with my things (11), the doubles (27, 28), the footprints (32), the empty shelf (33), "no hunger" (34), the log in my hand (35), and the gate.
- **Rewritten:**
  - log 8, "people standing in the corridors": the Watchers go;
  - log 13, "The hook only bites lit steel";
  - log 18, "I asked Sable";
  - log 20, "they are only people" (re-voiced as fear of voices that turn out to be recordings).
- **Remnant lines become logs:**
  - the porter becomes the station's announcement ("Welcome. You are the first.");
  - the liftman becomes the lift card;
  - Sable becomes the tender's log;
  - Marrow becomes a note on Room 1's door;
  - Hask becomes the weld log;
  - Oren becomes carved tallies;
  - the neighbour becomes a note pinned to your own door ("You went past not an hour ago");
  - the verger becomes a notice;
  - the sorter becomes the sorting labels;
  - the Listener becomes a recording at the abandoned camp (`Detail.camp` stays, with nobody in it);
  - Iro, Pim and Vane become recordings along the lamp street.
- **Tasks:** `KINDS` keeps its texts; `OWN[7]`, "for the remnants", is rewritten.

---

## 6. How to build it here, and what it costs
**Honest answer: it rewrites the route makers and keeps everything else.**

**Kept:**
- `Kit` (default changed to `NoWallRun`), `Detail`, `Mover`, `Settle`, `Survey` (extended), `Void` (gorge, dress, far set), `Warren`'s node and tube code (as the T line), `Builders`.
- `Quest` items, panel, lift and lookout.
- Streaming, `Lamps`, `LightClient`.
- `Progress`, `Together`, `Team`, `Saves`, `Timing`, `Funnel`, `Badges`, `Lessons`.
- The controller, and `RouteBuilder.build`'s hop records, which the bot reads.

**Replaced:**
- `Canyon`, `Well`, `Yard`'s route, `Shaft`'s lap (`PATTERNS`, `Kit:corner`), `Styles` (`DECKS`, `PADS`, `plate`), `Routes.well`, `canyon`, `furnish`, `ringFor` and `RouteBuilder.spiral`.
- `Kit:chute` and the warren as a gate.

**Data: `World/Network.luau`** (pure, read by the builders, the bot and the tests):
```lua
Network[1] = { stretches = {
  { hall = 1, nodes = {
      H0 = { at = V(0,-40,0),      kind = "hub",   pad = true, log = 1 },
      M1 = { at = V(60,-420,480),  kind = "merge", pad = true, log = 2, task = 1, piece = "crossGirder" },
      H1 = { at = V(-40,-880,1000), kind = "hub",  pad = true, log = 3, scope = true } },
    legs = {
      { line = "R", from = "H0", to = "M1", via = { V(-260,-150,200) }, bag = "runner", seed = 1101 },
      { line = "X", from = "M1", to = "H1", bag = "hidden", seed = 1105, logs = { 4 } }, ... } } } }
```
- **`Routes.between(leg, chapter)`** deals steps from the line's bag until the leg's measured length and drop are nearly used up. It then closes with an adjusting abseil or ledges for the drop and a longer deck for the length, and asserts that every step stays inside its range.
- **`RouteBuilder.polyline(points)`** gives the path. `RouteBuilder.build` runs once per leg, with `start` set at the from-node.
- **`Build/Fabric.luau`** puts the structural piece under each step, chosen by the line and the step kind, in place of `style.deck`.
- **`Build/Hole.luau`** builds one chapter (three stretches, the rift's walls and its throat) and is registered per chapter in `LayerOne`.
- Hop records gain `line` and `leg`.

**Proofs:**
- The bot already plays each hop from its own `start`, so branching costs it no new logic, only more time: about 4 times today's 303 hops. Run it one chapter at a time with `shared.only`.
- New in the bot: per-line seconds (`shared.bot.lines`) and the fastest and slowest combination per stretch.
- A pure test walks `Network` and checks:
  - every line reaches the stretch's end hub;
  - every edge is inside Config;
  - pad indices are ordered;
  - #logs = #Story - 1.
- **Survey check 7, held up:**
  - It builds a touch graph (parts within `TOUCH` 4) and walks it from the roots: `GorgeWall`, the rift-wall masses and anything that reaches the haze.
  - Any route or fabric part it cannot reach floats.
  - It runs in Edit mode on about 15 000 parts a chapter; that is slow but fine.
- **Check 6, cost:** caps per stretch, listed below.

**Saves and systems on a network:**
- **Pads.** Each stretch numbers its hub first, then its merges and line pads. Reaching any of them is "more than" the stretch above, so `index > state.checkpoint` (`Progress` 371), `Saves` max-merge, "go to the deepest" and falls all still work.
- **Logs** come off the pads. A `LogSpots` folder is checked by `heard` (`Progress` 410, today it uses `spotFor(index)`).
- **The HUD** drops "CHECKPOINT i/39" for the stretch name and the depth.
- **Times** stay per stretch (hub to hub), so lines race each other for one best. That is a reason to replay.
- **The descent's time and the board** are unchanged: every line passes every hub, so `inOrder` holds.
- **Store versions.** The place is not published (`Funnel` 25), so bump to `Progress_v6` and start bests afresh.
- **The task lock.**
  - Only the chapter's throat locks. Hubs never lock, because a lock on one of several ways out locks nothing.
  - `Tasks[last stretch of chapter].need = 3`, with the items placed at the three hubs. The other stretches have need 0.
  - `Together` and `Team` are unchanged.
  - Co-op: hubs are where seven players spread over five lines meet again.
- **Mood:** `Chapters.top` sits on each throat (lift, drain, car).

**Part budget:**
- **Per stretch:** 5 500 parts or fewer (route 1 500, fabric 3 500, hubs 500); 120 neon or fewer; 40 PointLights or fewer.
  - Today a hall has 79 to 1 213 neon and 76 to 656 lights. Most of that is the gameplay glows this design removes, and that saving pays for the denser structure.
- **What is loaded at once:** a stretch is about 1 000 × 800 × 840, so a radius of 1 024 holds about one and a half stretches. That is about 8 000 parts, against 9 089 instances in hall 9 today.
- **Always loaded:** 1 400 or fewer (today 1 200). The rift walls beyond the streaming radius are banded slabs (`Void.dress`).
- **GPU bar** (pinned, as in the baseline): 5.4 ms or less at H0, M1 and H1, looking across the hole with every line in view.

**Order of work (smallest risky thing first):**
1. **Palette and people, on today's map.**
   - Mood numbers, darker `SURFACES`, strip the gameplay glows, mute the paints and the motes.
   - Remove the remnants and Watchers; for now their lines become notes at their spots.
   - Ring only. Bot plus GPU.
   - This answers points 2 and 5 in days and tests "readable in the dark" before anything is rebuilt.
2. Holds as shapes (eye-bolts, hook blocks, worn patches) on today's anchors. `NoWallRun` by default. New lesson wording.
3. `Network` data, the validator and tests. `Routes.between` and the polyline. `LogSpots`, `Readout`, `Progress_v6`.
4. `Fabric`: the 8 pieces stretch 1 needs.
5. Survey checks 6 and 7.
6. ★ **Proof: stretch 1 of chapter I**, built in place of `Shaft`'s lap (the roof, the shell, the Builders and the lift are kept).
   - Lines R, E and H split at the lip, meet at the cross-girder, split again and meet at the lid girder.
   - Structural pieces only, the new palette, two logs (lip and cross-girder), no people.
   - From H1 the old lift and tunnel carry on into the Arrivals for now.
   - **The owner plays it.** Thrown away at this step: `PATTERNS`, the sides, `Kit:corner`, Oda and the liftman.
7. Lines T and X into stretch 1.
8. Stretches 2 and 3 (Arrivals and Stacks as strata), with the lift as the throat. Thrown away: halls 2 and 3 of `Canyon`/`Cliff`, warrens 2 and 3, `Kit:chute` in chapter I.
9. Chapters II, III and IV, one at a time: throat, bot, Survey, GPU, owner. Thrown away: `Well`, then `Canyon`, the Yard's spiral, `Styles`, the dealer's old entry points.
10. The whole log arc, `Tasks` texts, README, and a full bot run for chapter times.

---

## 7. Doubts: how this fails, and the early sign
1. **It reads as a mess with no clear way.**
   - Early sign: in the proof, a first-time player stands at the lip more than 20 seconds, or cannot say afterwards which way they went.
   - Fix: each line its own material (R steel, E masonry, H rope and cranes), a lit first piece at every split, and fewer crossings in view.
2. **Branching multiplies the work and the bot's time.**
   - Chapter I goes from about 100 hops to about 225 edges.
   - Early sign: the proof stretch takes more than twice as long to build as one hall did, or one chapter's bot run takes more than 20 minutes.
   - Fix: T and X as part-lines only, and legs dealt, not placed by hand.
3. **Holds without colour can't be read in the dark.**
   - Early sign, after step 1: the first hook in hall 1 takes a tester more than twice as long as before, or wires are missed.
   - Fallback: a caged lamp under every hold on the H line, and the ring.
4. **The frame budget.** Dense fabric could eat what the removed glows saved.
   - Early sign: pinned GPU above 5.4 ms at H0, looking across with all three lines in view.
   - Watch `Lamps.budget` hiding the cost.
5. **Chapter time.** Players take the fastest line, so the fastest mix sets the length.
   - Early sign: the bot's fastest line through stretch 1 under 80 seconds, a third of 240.
6. **Losing what already works.**
   - Pads that are no longer one line; logs off the pads; `Badges.forHeard`; the menu's count; go-to landing a player on line X; the abseil's held Q (2.3 s; better, an abseil hold that lowers the player by itself, a small change in `Controller`); and long slides, which need either the same treatment or to stay at 2 s or less.
   - Early sign: `Timing_Test`, `Saves` and `Together` tests fail after step 3. Keep the twelve "halls" as stretches precisely so they don't.


---

# The skeptic

# Descent v2: the skeptic's case

Checked against HEAD 2b30b79. Note first: `Build/Cliff.luau` is gone and HEAD's `Halls[3]` is `build = "Well"` with no `cliff` flag, so the design's line about `Halls[3].cliff = true` is out of date. Nothing else in section 1 is wrong. The diagnosis (chute, lobby, the dealer's bag, glows, remnants) is accurate and well sourced.

## 1. The six points: answered or not

**(1) Same entrance and exit.** These are what a player meets from the roof to the gate: the lip; hubs H0, H1, H2… (each is "a pad, a log and a task item, the brightest place, one working lamp"); merges; and the throats: lift, drain, night car, ledge. The chute and the lobby really go. Three repeats creep back in:
- **The hub formula.** Each hub has the same three objects under the same single lamp. Twelve hubs with one recipe is the lobby again, built in the open air. Every hub needs its own shape and a different object holding its task (a girder's pier, a platform's end, a crane cab).
- **The drain is the chute in a pipe.** The II-to-III throat is "slides of 2 s or less between ring flanges, about 300 down" inside a tube: enclosed, tight, and every slide is C held. That is the complaint "the same tight space" once more.
- **Two of the four throats are rides (lift, gondola).** They are passive and gated in the same way. The owner asked for "more on running and grappling", and 700 studs of gondola is neither.

**(2) Colour.** The palette and mood table are right: negative saturation, bloom threshold 1.4, the paints gone. What still reads as colour or as a marker:
- **The green.** `SignalClient` `GREEN` 110,255,130 is neon with a light. The design says the gate's green is "the only saturated colour in the game" and also keeps the green signal at every hub. Decide: either the signal is the gate's green seen early (fine, and say so) or it changes.
- **Pads.** `Kit:checkpoint` strips are removed, but the design never says what a pad looks like. With about 36 of them it needs a world form, such as a lamp someone left switched on.
- **The HUD.** It stays monochrome (`Hud` 1). The ring turns red only when the hook would tear. That is honest and fine.
- **Builders' eyes, furnaces, task lamps.** These are kept, and correctly: they belong to the world.
- **Chalk arrows** are markers by another name. If they show only at splits they read as an obby's arrows. Keep them to the logs.

**(3) Part of the structure.** The kit table is the right idea. The way it is built undoes it: `Routes.between` "deals steps from the line's bag", and then `Fabric` "puts the structural piece under each step". The route comes first and the building is fitted under it. That is today's dealer with new skins, and the owner will feel it: the gaps will be 14 to 16 every time, the rhythm even, and the girder there because the hop needed one. Specific leftovers:
- **The tank ladder "is a sign only".** A ladder the player cannot use breaks a promise. Cut it, or make its rungs mantle ledges: `MantleMaxHeight` 4.2 above a root at `HoverHeight` 3 lets the player climb a stack of lips 6 to 7 apart with the existing mantle.
- **"A closing adjusting abseil or ledges"** is filler a generator adds to make the numbers come out. It reads as filler too.
- **Holds** as eye-bolts and hook blocks: right.

**(4) Many ways, branching and merging.** The design does not deliver 4 to 5 ways "in that hole" at the top. Stretch 1 starts with three lines (R, E, H); T exists only from M1 to M2 and X only from M1 to H1. Worse, every line collapses into the same node at every merge, so the result is a braid: parallel lanes tied at knots, with no line meeting another mid-way and no crossing. The owner said "branching, merging, etc.", meaning crossovers too (a swing from the runners' gantry onto the crane line, a drop from a balcony onto a beam).

The lines differ, which is good, but two of the five do not do what was asked:
- **E** is mostly walking and drop-downs ("facade ledges ×4 (13 each)", jumps of 15).
- **T** is the warren generator: crawls, stairs and dread. That is the old tight space made optional, and nobody asked for it.

The owner asked for running and grappling. Of stretch 1's about 75 edges, only R and H (about 48) are mostly that.

**Seeing the others.** The rift is 600 to 900 wide, and lines "down the length and across it" will be in view. That part is answered.

**(5) People into logs.** Every person goes. Builders are machines, which is correct. The 10-beat arc is concrete and delivers "info about the player" (beats 9 and 10). One weakness: the logs keep the voices of "earlier descenders" plus "every earlier log was yours". Give each chapter the one log that turns the reveal a step further, so that "the more we descend, the more we understand" can be checked log by log.

**(6) Each chapter has a job in the Lorn.** Scored against the owner's new point, chapter by chapter:
- **I** is three things: a freight shaft, a station and homes. Its function is unclear: is it delivery, arrival or housing?
- **III** is homes again ("stacked city"), so housing is split across I and III.
- **II** states a job (coolant, the spare heart), but its pieces (pistons, gantry cranes) and its exit (a drain) do not say what the coolant was for.
- **IV** is "ruin, nature and strange vast things": a mood, plus "where Builders stop".

Tasks I, II and IV follow from their settings. III's lamp list does not, beyond "it's dark". So it is half scenery with names. See amendment 1.

## 2. Readable in the dark without colour

`Controller:aim` needs only the `Hook` attribute. It raycasts 85 studs, else takes the nearest `Hook` part within `SnapAngle` 8° of the look line (`GetPartBoundsInRadius` 97). Shape costs nothing to the mechanics. The problem is discovery. The ring (`Hud` 185-192) appears only once the player is already looking within 8° of a hold in range, which is a circle about 12 studs wide at 85. It confirms a hold; it never finds one. With ambient at 0.6, light in pools and the budget at "0 (most 1)" shadow lamps in every hall (baseline table), a dark eye-bolt 2 studs wide against dark rust at 60 studs is invisible. A value patch of 150 against 92 helps only where light falls on it.

**The least colourful thing that works** is a HUD aid with no world colour. Draw a small white dot (2 px, 60% transparent) on every `Hook` part that is on screen and within `GrappleRange`, at most 6, and let the ring snap to one as now. The cost is one loop over `self.holds`, which `aim` already gathers every 0.2 s. The world stays dead, and holds are found by the HUD, the same way the stamina line is. Keep the caged work lamps only where the world would have them (crane cabs, hubs).

**Test with the owner, in one sitting.** Ship the first proof with a menu switch "hold hints: dots / lamps / none" and ask the owner to play the top of the proof three times, once with each. Note the seconds from landing on a deck to firing at the next hold. Their choice settles it.

## 3. Moves

- **Climb: none.** Correct. The owner did not ask to climb. The design's own "there is no climb move" is the right call; drop the ladder (see 1.3).
- **Slide.** `stepGround` 498: low only while `held("Slide")`. Any slope from 19.9° (`SlideSlopeY` 0.94) to 45.6° (`MaxSlopeY` 0.7) is still ground, so without C the player simply runs down a 23° slab at 30. Every "slide" edge is therefore a run edge unless C is held, and chapter IV's R line is "slides down the tilted arches". The cheapest honest answer is a tap-to-slide: C latches low until speed drops under `SlideEndSpeed` or jump is pressed. That is about 15 lines in `Controller`, plus a `Controls` setting in the pattern `RUN` already uses. Until that exists, call these edges runs.
- **Abseil.** `ReelOut` is Q held at 22 a second, so 48 is 2.2 s, or 3 s for the 66 the earlier critique noted. Latch Q the same way (tap pays out, tap again or landing stops). Or use abseils only as a single closing step. The owner did not ask for them.
- **Crawl.** Low stays on by itself under a 3.5 lid once low (`self.low and not canStand`), but the player must press C at the mouth. That is fine, but it is the T line, which should shrink.
- **Hook.** Held LMB by default; `Controls.HOOK` "click" exists. Swings of 1 to 3 s are fine.
- **Edge mix.** "More on running and grappling" means every line should be at least 70% run, wall-run, jump, swing or wire, with drop-downs, crawls and abseils as seasoning. Today's plan meets that on R, H and X only.

## 4. Size of the work and what it silently breaks

- **Builders replaced:** Canyon 357, Well 347, Styles 113, most of Routes 279, the Yard route (about 150), Shaft's lap (about 250) and part of LayerOne's chaining. That is about 1 500 of Build's 4 697 lines.
- **Instances:** halls 2 to 12 hold about 39 000 of the 45 800 baseline instances. Nearly all of them go.
- **Tests:** about 60 of 228 assert the old shape directly: Timing 13, Routes 9, Funnel 7, Readout 7, Badges 6, Tasks 6, Void 6, Bottomless 5, plus parts of Lessons and Survey.

**The hidden coupling the design misses: pads are logs.** `Story.hallOf[index]` maps pad to hall. `#Story` is the gate's index in `Timing` (GATE), `Funnel` (GATE) and `Progress` (`LAST_CHECKPOINT`). `heard` validates a log by `nearSpot(index, 260)` on the checkpoint spot (`Progress` 410). Once "logs come off the pads" and chapter I has "about 9 pads" while the game has 39 logs, the gate index, every `hallOf`, `Badges.forWalk`, `Funnel.forCheckpoint`, the menu's and board's `#Story` counts and `Readout.checkpoint` all need a separate `Pads` table. "The twelve halls keep their shape" holds only after that split. It is real work in step 3, not a footnote.

Other breaks on a network:
- **Pad numbering.** "Hub first, then its merges and line pads" breaks `index > state.checkpoint` (`Progress` 371). A line pad numbered after M1 but placed before it means reaching M1 saves nothing and respawns the player up-line. The numbering must be topological by depth, with parallel line pads between two merges sharing one band.
- **Skipping.** A player can skip a line's pads; the loop at 373 credits them, which is fine. `inOrder` (`Timing` 94) holds only because hubs are each stretch's first pad, so every hub must be unavoidable (assert it in the Network test). The speed floor uses `descent.last` and `padDistance`, which work across lines.
- **The task lock.** `Tasks.count` loops `1..need` keyed `hall.index`, and the objective is chosen by `Halls.at(y)`. With `need = 0` on stretches 1 and 2 and the fuses at their hubs, the objective line in stretch 1 says nothing while the player stands at a fuse. Key tasks by chapter.
- **Signal.** `SignalClient` sorts `RouteNodes` by `Name` as strings (`"10" < "2"`). That is harmless with hubs only, but pad the names.
- **Falls.** `FallWatch` counts a death by arrival at a back spot, which works.
- **Dread.** Reads `Warren<i>` boxes, so it needs boxes for the T pieces.

## 5. Cost

The design's GPU bar, "5.4 ms pinned with every line in view", is below today. Pinned means at the first pads are 5.41 to 5.61 in nine of twelve halls, and step 2b measured 5.65 and 5.57 after muting. Muting did not move GPU, so removing glows will not "pay for" denser fabric; neon is a bloom cost, not a per-part one. 8 000 loaded parts is about hall 9 (9 089 instances, 5.53 ms). The bar must be "no worse than today's pinned figure at the same height ±0.1", measured at H0, M1 and H1, and `Lamps.budget` must be pinned off for the measurement, as the earlier critique warned.

Per stretch, 5 500 parts and 40 lights is affordable. Five lines of full fabric is not, if "fabric" means facades of 30 parts per 50×40 down 840 studs. Thin it like this:
- Full detail only within about 40 studs of a line.
- Facades between lines as banded slabs (`Void.dress`).
- The far wall always loaded, at no more than 1 400.

At H0 looking down to H1 (about 1 300 away) the next hub is outside radius 1 024. Mark each hub model `Persistent`, at about 150 parts, so the green waits over something.

## 6. Authoring

Hand-write the structure; keep the generator for filling only. A place feels designed when the girder, the crane and the facade are placed first and the line is found on them. Write `Network` as hand-placed pieces (`{ piece = "craneArm", at = …, holds = … }`) and derive the edges between consecutive pieces. Use the generator only for repeats (balcony rows, beam grids).

Prove each edge statically from Config, with no bot:
- **Jump:** t = (42 + √(42² + 220·d)) / 110, reach = 30·t (26.6 at d = 6 checks out), with margin of 25% or more.
- **Wall-run:** at most 51 long (1.7 s × 30).
- **Swing:** anchor within 85 of the take-off, with the pendulum arc clear (the earlier critique's amendment 14).
- **Wire:** at most `MaxRope` 110.
- **Drop:** at most 17.

These go in one pure test over `Network`. The bot then runs one stretch once before the owner plays, not at every step.

## 7. Time

A chapter's floor is the fastest mix: 230 bot s, which is 9.6 minutes, and X makes it shorter. That is fine *if* the rule is stated as "a first-time player's usual line is 10 to 15 minutes". Hidden short lines are a reward for replay, and per-stretch bests (the design's "lines race") make that a feature. Do not lengthen the fastest mix by padding X.

## 8. The first proof

Step 1, "palette and people on today's map", puts the old circling halls in front of an owner who has rejected that shape twice. They will judge the shape, not the colour. Fold the palette and people work into the proof instead.

**Smallest yes/no build:** H0 to M1 only, the top third of stretch 1 (about 400 down, 3 to 4 minutes), hand-placed, on today's roof. It must contain:
- 4 ways down from the lip that the owner can see at once from it;
- one mid-way crossover;
- running and grappling at 70% or more;
- the new mood and bloom game-wide (one `Chapters` edit);
- no people in chapter I;
- holds as shapes with the three-way hint switch;
- two logs;
- a hub M1 that is not a lobby (the girder's pier);
- tap-to-slide.

From M1 the old route carries on.

## 9. Not asked for, cut

- the T line as a line (keep one short interior shortcut per chapter);
- the 700-stud gondola ride;
- per-line bot seconds now;
- chalk arrows as wayfinding;
- the drain as a tube.

## Amendments

1. **Chapters as one machine, read backwards.** Each chapter is a stage of the Lorn's production line. Each exit is the conveyance that carried that chapter's product up, ridden down:
   - **I, Dispatch:** finished goods and new residents are sent up to new floors (freight lift, arrival platforms, homes in stock). Tasks: fuses for the lift. Exit: Freight Lift 7, down the supply shaft.
   - **II, the Works:** power and coolant for the making (mains, the heart, cranes moving stock). Tasks: valves. Exit: down a drained feed main, played as runs on its outside and grapples between its hangers, not as a tube.
   - **III, Proving Rows:** replica streets where each issue of residents is fitted and tried ("the same family on every floor"). Tasks: switch the street to "occupied", meaning its lamps. Exit: the resident line, run along its track and grappled between its pylons, not ridden.
   - **IV, the Still:** where Builders and residents are made and unmade; the gate is the source. Tasks: beacons.

   By the bottom the player knows the Lorn is a factory for a city and its people, and that they are one of its issues. Chapter I loses its homes to III.
2. Lines are found on hand-placed structure; `Routes.between` fills only repeats.
3. At least 4 lines from every hub and at least one crossover per stretch. T stops being a line.
4. Every line is at least 70% run or grapple.
5. Each hub has its own shape and task holder; no hub recipe.
6. HUD hold dots are the default aid, with a menu switch.
7. Tap-to-slide and tap-to-lower are added before any slide or abseil edge is longer than 1 s.
8. A separate `Pads` table from `Story`, with topological numbering, hubs asserted unavoidable, and tasks keyed by chapter.
9. The GPU bar is relative to the baseline, with the budget pinned off; hubs are `Persistent`.
10. Edges are proved by a static test over Config; the bot runs once per stretch.
11. No usable-looking thing the player cannot use (ladders).

## Corrected order

1. **Proof (owner plays):** H0 to M1 as in section 8.
2. Owner verdict on the direction and the hold aid.
3. The `Pads`/`Story` split, the `Network` format and the static edge test.
4. The rest of stretch 1, then stretches 2 and 3 and the lift. Remnants and Watchers go game-wide here.
5. Chapters II to IV, one at a time, each played by the owner.
6. The arc, Tasks text, README, one bot run for times.

## Questions only the owner can answer

1. **How do you find what to hook in the dark?** (a) small white dots on screen, (b) a work lamp at holds, (c) shape only. *Default: (a), switchable.*
2. **What should the logs reveal about you?** That you are (a) a copy the Lorn made, one of many earlier "issues", or (b) a person who came down before and forgot. *Default: (a).*
3. **Should each chapter end with a ride (lift, cable car) or a run you play?** *Default: the lift in chapter I is a ride, and the rest are played.*
4. **Should there be crawlspaces and tight interiors at all?** (a) none, (b) one short optional shortcut per chapter, (c) a whole way down. *Default: (b).*
