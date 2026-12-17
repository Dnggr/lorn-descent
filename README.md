# Lorn Descent

A first-person Roblox game about descending through an endless, dead megastructure in search of a utopia.
Sprint, slide, wall-run and swing on a physics grapple.

**Status:** four chapters, playable from the sunset roof to the sealed gate.

Each chapter is its own place, and a slide at the bottom leads to the next:

| Chapter | Place | Built by |
| --- | --- | --- |
| I Last Light | Sunset roof and shaft | `Build/Shaft.luau` |
| II The Rust Veins | A hanging column in red haze | `Build/Veins.luau` |
| III Lantern Rows | A canyon of stacked houses | `Build/Lanterns.luau` |
| IV The Still | Pillars and giants in blue fog | `Build/Still.luau` |

The jumps, swings and difficulty of chapters II to IV are data in `Build/Routes.luau`.
Titles, colours and moods are in `src/ReplicatedStorage/World/Chapters.luau`.

| Move | Keyboard / mouse | Gamepad |
| --- | --- | --- |
| Sprint | Shift | Full stick, or L3 |
| Jump, wall-jump | Space | A |
| Slide, crouch | C or Ctrl | B |
| Grapple (hold) | Left mouse | R2 |
| Reel in / out | E / Q | R1 / L1 |
| Listen to a terminal | F | X |

The hook only bites **lit steel**: anchors, girders, arms and wires. In a fast fall it tears out, so you can't drop and catch yourself.
Hook a **wire** and you roll downhill along it. Builders can be hooked too, until they lose patience.

Touch has on-screen buttons.

## Working on it
1. Run `python tools/serve.py`.
2. In Studio, allow the HTTP domain `localhost` for the assistant and run `tools/sync.luau` in Edit mode.
3. Rebuild the map with `require(game.ServerStorage.Build.LayerOne)()`.

Terminal texts are in `World/Story.luau`, sounds and music in `World/Soundscape.luau`.
Progress is saved per player in the `Progress_v3` data store under `User_<id>`.
Every movement number is in `src/ReplicatedStorage/Movement/Config.luau`.
`tools/bot.luau` plays every hop of chapters II to IV and reports the ones it can't land; its header says how to run it.
Unit tests: during Play, on the server, run `require(game.ServerStorage.UnitTest.RunUnitTest)()`.

Design and plans are in `docs/superpowers`.
