# Lorn Descent

A first-person Roblox game about descending through an endless, dead megastructure in search of a utopia.
Run, slide, wall-run and swing on a physics grapple.

**Status:** four chapters of three halls each, 11 000 studs deep, playable from the sunset roof to the sealed gate.
The halls stand in one gorge 1 800 studs wide with no floor anywhere: every look down ends in haze.

**Dressed.** `Halls.grey` in `World/Halls.luau` is off: every hall has three things to switch on, terminals, remnants,
a scope, and a hatch at its exit that opens once the three are done. Turned on again, it builds halls 2 to 12 as bare
shapes, routes and warrens with every way down open. Halls stand in the open gorge, so the wells have no rings of
rooms round them any more: the tower halls keep the rooms on their own core, the pump halls their pistons and mains.

| Chapter | Halls | To switch on in each hall |
| --- | --- | --- |
| I Last Light | Freight Lift 7, The Arrivals, The Stacks | 3 fuses |
| II The Rust Veins | The Column, The Gallery, The Second Heart | 3 valves |
| III Lantern Rows | Lantern Rows, The Tenement, Low Street | 3 lamps |
| IV The Still | The Nave, The Ossuary, The Yard | 3 beacons |

Between every two halls is a **warren**: corridors, crawlways, stairs and gaps between pipes, before the next hall opens up.
Each warren is inside a pier that stands in the gorge.

There are no floors to land on. A fall of 200 studs with nothing held ends at the last checkpoint (`VoidFall` in `Movement/Config.luau`).
The server counts falls itself, one count for every kind of death: a jump far faster than the body could move that lands near a checkpoint (a long drop put back, or a landing that killed on the pad itself), and the client's word that it died, paced and never counted twice (`World/FallWatch`). The no-fall badge reads that count, not the client's.
Before the first pad, on the roof by the spawn, a lit girder hangs over two plinths: the first hook is over a floor (`Build/Shaft`).
A solo server skips the menu, so its panel of best descents and logs found opens on B / Select, and by itself for a while after the first terminal heard (`BoardClient`); on touch that is how it is seen.
On touch the buttons sit clear of the depth line and Roblox's jump button, the lesson moves to the empty key-hint line in two lines, and markers keep 300 px off the right edge. Checked by working out each box at 844x390 (a snippet, not on a phone): no overlaps.

Remnants along the way talk. A board at each exit sends players back to anything they missed.
**Viewing scopes** fly the camera through a place, to take in its size.
Every 42 seconds the city **moves**: the ground shakes, dust falls and parts of the structure shift.

| Move | Keyboard / mouse | Gamepad |
| --- | --- | --- |
| Run | Nothing to hold: you run. Shift held walks | Full stick, or L3 |
| Jump, wall-jump | Space | A |
| Slide, crouch (stays down under a low roof) | C or Ctrl | B |
| Grapple (hold, or click and click again) | Left mouse | R2 |
| Reel in / out | E / Q | R1 / L1 |
| Use, talk, look | F | X |
| Mark a point for the others | G | D-pad up |
| Best descents and logs found | B | Select |
| Go to the deepest player (at a terminal) | T | Y |
| How Shift runs: always / tap to switch / hold to run | R | (menu) |
| How the hook is held: hold / click | H | D-pad down |

Running is the normal way to move, so nothing is held to do it: by default Shift held walks, for edges. Two settings,
changed in the main menu or with R and H at any time, and named in the key hint line (`Movement/Controls`): **running**
"always" (the default), "tap" (Shift switches between run and walk and stays; it does not switch back by itself when
you stop, since stopping is what you do at an edge) or "hold" (the old way); and the **hook**, "hold" (the default:
letting go at the right moment is the skill) or "click" (a click hooks, the next lets go). A stick runs when pushed
fully, whatever the setting. They are kept in the save (`controls`, the one changed last wins: `World/Saves`).
Sprinting never cost anything (stamina is only spent on the rope), so running by default empties nothing; every jump
in the routes was measured at the run speed (`Build/Routes`), which is what the default gives.
Crouch needs C only to get down: under a roof too low to stand, the body stays down by itself until there is room.

The hook only bites **lit steel**: anchors, girders, arms and wires. In a fast fall it tears out, so you can't drop and catch yourself.
The hook **snaps**: aim within 8 degrees of a hold with nothing in the way and it takes that hold; the ring on screen sits on the hold it would take (`SnapAngle` in `Movement/Config`).
Hook a **wire** and you roll downhill along it.

You see your own body in first person, from the neck down, with the grapple launcher strapped to the right forearm; the rope leaves its barrel.
`Movement/Pose` works out how the body is held from a few numbers (state, speed, stride, where the hook is), `Movement/Body` puts that on the character's joints and builds the launcher, and `Movement/Effects` adds dust, sparks, a flash at the launcher and streaks of air at speed. All three are built on each client and take any character, so other players' bodies use them too.

**Multiplayer** is co-op with shared progress. Each game tells the others how its body is held and where its hook is twelve times a second (`Movement/Wire`, passed on by `BodyRelay`), and every client draws the others' bodies, launchers and ropes from that (`Movement/Others`). Players find each other by quiet markers (name and metres) over anyone far, hidden or off the screen, held at the screen's edge, and by ticks on the depth line (`World/Markers`, `MatesClient`); G (D-pad up, or PING on touch) marks a point for everyone for six seconds. At any terminal (T) or in the menu a player can **go to** whoever is at the deepest pad: the server gives that pad and puts them on it. What is switched on is the **server's, one set for everyone** in the server (`ServerScriptService/Together`, `World/Team`): whoever lights a thing, it is lit and saved for all, the others get a line, and the exit opens for everyone; a player who joins brings what their save lit. The hall 1 lift is still moved by each client for whoever rides it, opened by the shared state. The **main menu** offers solo play (a private server of your own; in Studio it just starts) or multiplayer (the server you are in). Set the most players per server to 7 in the place's settings on the Roblox website: a script cannot. Tests and tools pass the menu with `player:SetAttribute("Menu", false)`.

The camera's shake (`World/Shake`) drifts in slow swells and never jumps between frames; no two jolts are alike, and while the city moves things rattle at no set beat.

**Light.** Under the lid the dark is deep and the lamps are strong, so they make pools of light. The nearest lamps throw shadows and show as cones in the haze (`World/Lamps`, `LightClient`). How many throw shadows is settled while playing by how long the graphics card takes over a frame (`Stats.RenderGPUFrameTime`; `PerformanceStats` is closed to game scripts): the mean held under 5.5 ms and the slowest tenth of frames under 7, so 150 frames a second hold whichever way the player looks. A shadow costs about 0.7 ms (its map is drawn and filtered), so one is given up at once when frames run over and one more is tried only when it would fit, after calm; a try that fails waits twice as long before the next. None on a weak machine, up to five on a strong one, and only then a lens blur on far things (2.3 ms). In Studio on the development machine the halls hold one shadow lamp where they can, none for most of halls 11 and 12. The launcher carries a small lamp, and the corners of the view fall away into dark.

`Halls.standIns = true` asks Roblox to draw unloaded halls in the distance as cheap stand-ins. Turn it on only after the place is published with Team Create on, then rebuild; before that it only fills the log with failed downloads. Builders can be hooked too, until they lose patience.

Touch has on-screen buttons.

## Changing the descent
`World/Halls.luau` lists the halls in order: name, texts, walls, and which builder makes it (`Shaft`, `Well`, `Canyon` or `Yard` in `Build/`).
To add a hall, add an entry, its logs in `World/Story.luau`, and rebuild. The build reports any depth in `World/Chapters.luau` that has to change.

Two halls of one kind are told apart by their own `lamp` colour, a set `piece` seen from the first pad with a `sign` naming it, and for streets how many windows are `lit` (`World/Halls.luau`; built in `Build/Well` and `Build/Canyon`).
A hall's route is either hand-made in `Build/Routes.luau` or drawn from a `seed`, within that chapter's difficulty in `LEVELS`.
A made route is as long as the hall asks: `hops` for a hall round a core, `runs` (odd) and `reach` for a street.

`Build/Void.luau` makes the big structure: the gorge's walls and its caps beyond the haze, the piers, and the
viaducts and window blocks in the middle distance. No column stands the height of the gorge; far masses are banded
by storeys with rows of dead windows, a few dimly lit (`Void.dress`). Its header says how far each chapter's air can be seen through.
Halls build only what is near their route; what goes on above and below is a plain "far end".
`Build/Warren.luau` makes the tight spaces; `DreadClient` makes them uneasy.

Speed comes from loading only what is near the player; only the roof's skyline, the gorge, the giants and the far ends are always loaded. `LightClient` turns off far lamps, and shadows where there is no sun. On the roof the sun's shadows (about 0.9 ms) are kept only while the frame budget has room for them (`Lamps.sun`).

Titles, colours and moods are in `src/ReplicatedStorage/World/Chapters.luau`.

## The Mouth (the new descent, a proof)
As of 2026-12-19 the Mouth is chapter I whole: about 1450 studs deep in four stages, with no door or connector
between them, and 156 proved edges.
- Stage 1, the apron to the freight quay (ways A to D). Stage 2, the quay to the pump house at -520 (E to H).
  Stage 3, the pump house to the feed's drive floor at -930 (I to L, `Build/MouthDeep`). Stage 4, the drive floor to
  the intake floor at -1450 through the Works proper: exchangers, the turbine hall, the cathedral of switchgear,
  the throat (ways M, N, P, Q, R, with short links U to Z between them, `Build/MouthWorks`). Each stage ends at a pad.
- The light is black and white; red is the one colour, and only on what the Lorn still runs (panel lamps, bus
  bars, live marks). Stage 4's light is turned up to see by, so `Build/Proof` tones its pale paint, worn steel,
  riveted sheet and grating darker, or they burn to white.
- `DepthClient` takes the Mouth's small dressing out of the world by bands of height far above or below the player.
  It never takes anything stood on, hooked, lit or moving.
- Rules learned from play, now in `Movement/Reach`: a slab run onto from a deck must begin at the deck's edge, not
  under it (`Reach.tucked`); a lowering must land even when the key is let go late and the pay-out taps come with
  gaps (`Reach.lower`, `Reach.TAP_GAPS`), and come down clear of the far edge.
- Rebuild and check: run `tools/sync.luau`, then `tools/mouth.luau`, in Edit. The report's CHECK and SURVEY lines
  must have nothing under them. If Studio serves an old `Reach`, clone it and delete the old one first.
- Played with real keys, one way per stage: about 33 s each for stages 1 to 3 and 60 to 67 s for stage 4, so near 3
  minutes for a bot and perhaps 7 for a first-time player. Not checked: the ways not timed, phones and pads, and
  more than one player at once.
The paragraphs below describe the first stage as first built; where they differ, the ones above are right.
The top of chapter I built the new way, away from the map at X 8000: a dispatch works cut open around a pit, with
four ways down (crane line, pipe racks, freight floors, offices) that meet on a freight quay. The menu's third
entry, THE MOUTH, takes the player there; in Studio, set the place's attribute `StartInMouth` to true to start there.
- `Build/MouthWays.luau` is the table: every place stood on (a box), every hold (a point), every edge between them
  (run, jump, drop, wall-run, slide, swing, lower), and the two logs' words.
- `Build/Works.luau` is the kit (racks, trays, floors with torn edges and columns, fallen slabs, cranes, loads, a
  cage, offices, davits, lamps); `Build/Proof.luau` places it by hand from the table. LayerOne builds it too; on its
  own, run `require(game.ServerStorage.Build.Proof)()` in Edit.
- `Movement/Reach.luau` flies an edge with the game's own numbers (gravity, jump, rope, wall-run, fall damage) and
  a margin. `MouthWays_Test` proves every edge; `Build/MouthCheck.luau` flies them again through what was built and
  looks from the edge at each way's first piece; `Survey.mouth` finds any part not held back to the walls or roof.
- A second pass (`works.dressing` in `Build/Proof`) builds what the ways hang in: the store's frame round the freight
  floors with pieces of floor and wall still on it (`Works:frame`), the rooms the cut went through and the pipes on
  all four walls (`Works:cells`, `Works:services`), two dead cranes and two transfer bridges lower in the well.
  Nothing solid of it is built within 4 studs of a flight or over a place stood on (`keeper` in `Build/Proof`), and
  whatever that leaves held by nothing is taken away (`prune`).
- Lamps: about ninety work lamps (on the ways, on the frame's columns, in rooms still lit); a lit room's back wall
  glows, and lower down only the glow is left. Lamps of range 40 and over show as cones in the haze.
- It has its own light, inside it only (`Chapters.proof`); `proof.deep` is what it fades to by the quay. The ambient
  is high on purpose: the works' materials are dark, and with less the shade is black. Holds are things a hook takes (hook blocks, shackles,
  eyes), with the `Hook` attribute and no glow; the HUD's dots show those in reach.

## Working on it
1. Run `python tools/serve.py`.
2. In Studio, allow the HTTP domain `localhost` for the assistant and run `tools/rebuild.luau` in Edit mode. It syncs the scripts and rebuilds the map.

Tasks and what remnants say are in `World/Tasks.luau`. What the structures look like is in `Build/Detail.luau`.
Someone still lives with the pumps: `tended` in `World/Halls.luau` puts a tender's post (cabin, lit control room, hatches, walkway) on the Second Heart's column blocks and one cabin on the Column's; the Yard has the Listener's camp by the gate.
Moving machinery is made with `Build/Mover.luau` and timed by `World/Movers.luau`; fog and dust are in `WeatherClient`.
After each build, `Build/Settle.luau` separates overlapping surfaces that would flicker and reports any it can't.
`Build/Survey.luau` looks over a built map for set pieces that float, things to use with no floor, and dressing
through a deck or in a hop's way, and lamps (neon) with nothing solid within 1.5 studs; `Survey_Test` fails while it finds any.

Terminal texts are in `World/Story.luau`, sounds and music in `World/Soundscape.luau`.
**Playing well** is counted quietly: moves linked without standing or walking make a chain (`Movement/Flow`), shown as a small number under the reticle from the third link, each link a soft tone a little higher. The server times each hall from its first pad to the next hall's first, and the descent from the first pad to the gate, in seconds played (`World/Timing`); a hall's end shows its time and best, the gate's ending the whole descent with falls and the longest chain.
Progress is saved per player in the `Progress_v5` data store under `User_<id>`, with the descent's time, falls and longest chain (`descent`) and the bests (`bests`). Every write is an UpdateAsync that merges with what is stored (`World/Saves`: the newer run wins, within one run the furthest of everything; what was heard, learned and the bests are always kept), retried with growing waits on leaving and on shutdown, which waits for them; every 90 s, and before a solo teleport. A session whose save could not be read plays on and is merged in at its first write.
The board takes a descent only if every hall's first pad was reached in order and no pad came faster than the distance at 1.5 times falling speed; a descent with a go-to in it has no whole time. Go-to from the menu is only open in the two minutes after it closes and before the first pad.

**Badges and the board.** The server gives a badge for each chapter reached, the gate, a descent from the roof to the gate without a fall, and every log heard (`World/Badges`, `ServerScriptService/Records`). A badge is only given once its id is in `World/Badges.luau`; until then nothing is asked of Roblox. The owner must make these seven on the Roblox website (Creator Hub, the experience, Monetization or Engagement, Badges, Create a Badge; each needs an image), then paste each badge's id over the `0` on its line in `src/ReplicatedStorage/World/Badges.luau`:

| key | Name | Description |
| --- | --- | --- |
| chapter1 | Last Light | Stood on the first pad of the descent, on the sunset roof. |
| chapter2 | The Rust Veins | Reached the second chapter, under the lid, where the pipes still breathe. |
| chapter3 | Lantern Rows | Reached the third chapter, where someone still keeps the lamps burning. |
| chapter4 | The Still | Reached the fourth chapter. No houses. No voices. |
| gate | The Gate | Reached the gate at the bottom of the first layer. |
| unbroken | Nothing Held, Nothing Lost | Went from the roof to the gate without one fall. |
| logs | Every Voice | Heard every log on the way down, the gate's included. |

Best descent times go to the OrderedDataStore `BestDescent_v1` under `User_<id>`, in whole seconds, written by the server at the gate from its own clock. The main menu's third panel shows the ten best (names from Roblox), the player's own place and time, and the logs they have heard; a solo server skips the menu, so solo players see only the logs, on the ending. Data stores and badges do not work in Studio: there the board is empty and no badge is sent, and the game plays on.
Every movement number is in `src/ReplicatedStorage/Movement/Config.luau`.
`tools/bot.luau` plays every hop and warren of halls 2 to 12 and reports the ones it can't land, then switches on every
hall's three things and checks its exit opens; its header says how to run it.
It also adds up seconds per hall, which is how the length of a chapter is measured.
In Studio, `player:SetAttribute("DevWarp", Vector3.new(...))` on the client puts the player anywhere, as a checkpoint would.
Unit tests: during Play, on the server, run `require(game.ServerStorage.UnitTest.RunUnitTest)()`.

Design and plans are in `docs/superpowers`.
