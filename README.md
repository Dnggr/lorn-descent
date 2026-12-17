# Lorn Descent

A first-person Roblox game about descending through an endless, dead megastructure in search of a utopia.
Sprint, slide, wall-run and swing on a physics grapple.

**Status:** four chapters of three halls each, 11 000 studs deep, playable from the sunset roof to the sealed gate.

| Chapter | Halls | To switch on in each hall |
| --- | --- | --- |
| I Last Light | Freight Lift 7, The Arrivals, The Stacks | 3 fuses |
| II The Rust Veins | The Column, The Gallery, The Second Heart | 3 valves |
| III Lantern Rows | Lantern Rows, The Tenement, Low Street | 3 lamps |
| IV The Still | The Nave, The Ossuary, The Yard | 3 beacons |

Between every two halls is a **warren**: corridors, crawlways, stairs and gaps between pipes, before the next hall opens up.

Remnants along the way talk. A board at each exit sends players back to anything they missed.
**Viewing scopes** fly the camera through a place, to take in its size.
Every 42 seconds the city **moves**: the ground shakes, dust falls and parts of the structure shift.

| Move | Keyboard / mouse | Gamepad |
| --- | --- | --- |
| Sprint | Shift | Full stick, or L3 |
| Jump, wall-jump | Space | A |
| Slide, crouch | C or Ctrl | B |
| Grapple (hold) | Left mouse | R2 |
| Reel in / out | E / Q | R1 / L1 |
| Use, talk, look | F | X |

The hook only bites **lit steel**: anchors, girders, arms and wires. In a fast fall it tears out, so you can't drop and catch yourself.
Hook a **wire** and you roll downhill along it. Builders can be hooked too, until they lose patience.

Touch has on-screen buttons.

## Changing the descent
`World/Halls.luau` lists the halls in order: name, texts, walls, and which builder makes it (`Shaft`, `Well`, `Canyon` or `Yard` in `Build/`).
To add a hall, add an entry, its logs in `World/Story.luau`, and rebuild. The build reports any depth in `World/Chapters.luau` that has to change.

A hall's route is either hand-made in `Build/Routes.luau` or drawn from a `seed`, within that chapter's difficulty in `LEVELS`.
`Build/Warren.luau` makes the tight spaces; `DreadClient` makes them uneasy.

Speed comes from loading only what is near the player. `LightClient` turns off far lamps, and shadows where there is no sun.

Titles, colours and moods are in `src/ReplicatedStorage/World/Chapters.luau`.

## Working on it
1. Run `python tools/serve.py`.
2. In Studio, allow the HTTP domain `localhost` for the assistant and run `tools/rebuild.luau` in Edit mode. It syncs the scripts and rebuilds the map.

Tasks and what remnants say are in `World/Tasks.luau`. What the structures look like is in `Build/Detail.luau`.
Moving machinery is made with `Build/Mover.luau` and timed by `World/Movers.luau`; fog and dust are in `WeatherClient`.
After each build, `Build/Settle.luau` separates overlapping surfaces that would flicker and reports any it can't.

Terminal texts are in `World/Story.luau`, sounds and music in `World/Soundscape.luau`.
Progress is saved per player in the `Progress_v4` data store under `User_<id>`.
Every movement number is in `src/ReplicatedStorage/Movement/Config.luau`.
`tools/bot.luau` plays every hop and warren of halls 2 to 12 and reports the ones it can't land; its header says how to run it.
Unit tests: during Play, on the server, run `require(game.ServerStorage.UnitTest.RunUnitTest)()`.

Design and plans are in `docs/superpowers`.
