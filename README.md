# Lorn Descent

A first-person Roblox game about descending through an endless, dead megastructure in search of a utopia.
Sprint, slide, wall-run and swing on a physics grapple.

**Status:** four chapters, playable from the sunset roof to the sealed gate.

Each chapter is its own place, with a task that opens the way down:

| Chapter | Place | Task | Built by |
| --- | --- | --- | --- |
| I Last Light | Sunset roof and a freight lift shaft | Set 3 fuses, ride the lift | `Build/Shaft.luau` |
| II The Rust Veins | The city's coolant pumps | Open 3 valves, drain the hatch | `Build/Veins.luau` |
| III Lantern Rows | The last street with people on it | Light 3 lamps for the remnants | `Build/Lanterns.luau` |
| IV The Still | The yard where dead machines hang | Wake 3 beacons, open the gate | `Build/Still.luau` |

Remnants along the way talk. A board at each exit sends players back to anything they missed.
**Viewing scopes** fly the camera through a place, to take in its size.
Every 42 seconds the city **moves**: the ground shakes, dust falls and parts of the structure shift.

The jumps, swings and difficulty of chapters II to IV are data in `Build/Routes.luau`.
Titles, colours and moods are in `src/ReplicatedStorage/World/Chapters.luau`.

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

## Working on it
1. Run `python tools/serve.py`.
2. In Studio, allow the HTTP domain `localhost` for the assistant and run `tools/rebuild.luau` in Edit mode. It syncs the scripts and rebuilds the map.

Tasks and what remnants say are in `World/Tasks.luau`. What the structures look like is in `Build/Detail.luau`.
Moving machinery is made with `Build/Mover.luau` and timed by `World/Movers.luau`; fog and dust are in `WeatherClient`.
After each build, `Build/Settle.luau` separates overlapping surfaces that would flicker and reports any it can't.

Terminal texts are in `World/Story.luau`, sounds and music in `World/Soundscape.luau`.
Progress is saved per player in the `Progress_v3` data store under `User_<id>`.
Every movement number is in `src/ReplicatedStorage/Movement/Config.luau`.
`tools/bot.luau` plays every hop of chapters II to IV and reports the ones it can't land; its header says how to run it.
Unit tests: during Play, on the server, run `require(game.ServerStorage.UnitTest.RunUnitTest)()`.

Design and plans are in `docs/superpowers`.
