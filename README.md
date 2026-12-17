# Lorn Descent

A first-person Roblox game about descending through an endless, dead megastructure in search of a utopia.
Sprint, wall-run, climb with picks and swing on a physics grapple.

**Status:** layer one, "The Drop", playable from the sunset roof to the sealed gate.

**Chapters:** I Last Light, II The Rust Veins, III Lantern Rows, IV The Still.
Titles, colours and moods are in `src/ReplicatedStorage/World/Chapters.luau`.

| Move | Keyboard / mouse | Gamepad |
| --- | --- | --- |
| Sprint | Shift | Full stick, or L3 |
| Jump, wall-jump | Space | A |
| Slide, crouch | C or Ctrl | B |
| Grapple (hold) | Left mouse | R2 |
| Reel in / out | E / Q | R1 / L1 |
| Climbing picks (hold) | Right mouse | L2 |
| Listen to a terminal | F | X |

Hook a **wire** and you roll downhill along it. Builders can be hooked too, until they lose patience.

Touch has on-screen buttons.

## Working on it
1. Run `python tools/serve.py`.
2. In Studio, allow the HTTP domain `localhost` for the assistant and run `tools/sync.luau` in Edit mode.
3. Rebuild the map with `require(game.ServerStorage.Build.LayerOne)()`. `Build.TestArea` is the grey movement test room.

Terminal texts are in `World/Story.luau`, sounds and music in `World/Soundscape.luau`.
Progress is saved per player in the `Progress_v1` data store under `User_<id>`.
Every movement number is in `src/ReplicatedStorage/Movement/Config.luau`.
Unit tests: during Play, on the server, run `require(game.ServerStorage.UnitTest.RunUnitTest)()`.

Design and plans are in `docs/superpowers`.
