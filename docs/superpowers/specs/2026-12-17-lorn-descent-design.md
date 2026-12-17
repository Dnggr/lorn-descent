# Lorn Descent: design

Approved 2026-12-17.

## Intent
Players descend through an endless, dead megastructure looking for a utopia. The feeling is
tiny, lost and drawn downward. Moving through the space is the game; combat is not.
Inspirations: BLAME! (mood and scale), Lorn's Lure (climbing, following a signal, retro 3D),
VHOLUME (momentum parkour, ghosts).

## Goals
- First person. Moves chain: sprint, wall-run, leap, grapple, swing, release, catch the wall with picks.
- **Grapple:** aim at a surface in range, swing with real momentum, reel in and out, release to fling.
- **Picks:** climb most concrete and metal, limited by stamina.
- **Parkour:** sprint, slide, mantle, wall-run. Momentum is preserved.
- **Falls:** hard falls hurt, very hard falls kill. Failure restarts quickly at the last terminal.
- **The signal:** a flicker only the player sees, leading down. It replaces map markers.
- **Three connected layers:** giant corridors and stairwells; a bottomless shaft with a scrap
  settlement; a Builder construction zone. A sealed gate at the bottom hints at the utopia.
- **Terminals:** tell the story, unlock the way down, act as checkpoints.
- **Builders:** huge spider-like machines that ignore players unless attacked.
- **Look:** retro 3D, low-resolution concrete and rusted steel, 10-15 reusable modular pieces,
  black fog, harsh white light, no visible sky.
- **Sound:** low hums, distant clanks, wind, echoing footsteps.
- **Runs:** hidden shortcuts and a timed run per layer against your own best ghost.
- Solo or with friends on one server. PC, mobile and controller.

## Non-goals and anti-goals
- No endless or random layers. No combat focus.
- No names, characters or designs copied from the inspirations.
- It fails if movement is not fun in an empty grey room.

## Approaches
- **Fixed descent or endless:** fixed, for atmosphere and a real ending.
- **Custom controller or Roblox's Character Controller Library:** custom, client-run. The library's
  custom abilities need a Studio beta, and this game needs full control of momentum. The cost is
  no built-in anti-cheat, which is acceptable because nothing is competitive beyond personal ghosts.
- **Map from code or built by hand:** from code, so the repo can rebuild the world.

## Build order
1. Movement test area  2. Models and textures  3. Three layers  4. Story, sound, ghost runs

## Changes after the first playtest (2026-12-17)
- **Feedback:** descending was too easy, the player did not feel small, and it was too dark.
- **Colour over darkness:** the game opens on a sunset roof and moves into coloured lights with depth.
  This replaces the original "black fog, harsh white light, no visible sky".
- **Chapters:** depth zones with their own title card, palette and mood.
- **Surface language:** smooth megastructure rejects hook and picks; rust, decking and broken concrete hold.

## Changes after the second playtest
- Every chapter is now a separate place with its own structure, joined by a slide at the bottom: shaft, hanging column, street canyon, fogbound pillars.
- Climbing picks are gone. The game is grapple and parkour only.
- Difficulty rises by chapter: wider gaps, smaller landings, chained swings and wall-runs, fewer checkpoints.

## Changes after the third playtest
The whole game could be finished in three minutes by hooking bare walls on the way down.
- The hook only bites lit steel (parts marked `Hook`), and tears out when falling faster than `HookTearSpeed`.
- Chapters II to IV have about twice the route, with longer chains and one more checkpoint each.
- Chapter I lost the wires that cut whole corners.

## Changes after the fourth playtest (2026-12-18)
The structures had no visible purpose, surfaces flickered, and nothing moved.

- Every place has a use that can be read from afar: freight lift, coolant pumps, lived-in street, machine yard.
- Every chapter has a task taken from that use. Tasks run per player; the server stores which are done.
- Remnants talk, and say something else once their chapter's task is done.
- Five viewing scopes fly the camera through a place, with the haze thinned so the far side shows.
- Big machinery moves on the shared server clock: lifts, pistons, fans, freight trains, a street crane, hanging giants.
- A tremor every 42 seconds shakes the camera, drops dust and shifts towers and collars. Shake never turns the
  player's aim, and is cut to 15% when the device asks for reduced motion.
- Moving parts never block the player, and their paths stay clear of the route.
- The map builder separates overlapping surfaces, so nothing flickers.

## Changes after the fifth playtest (2026-12-18)
Asked for: tight spaces, an eerie and more beautiful place, 12 to 15 minutes per chapter, and 150 to 200 fps.

- Each chapter is three halls instead of one, twelve in all. Halls are data; most routes are generated from a seed inside ranges the hand-made routes proved.
- A warren of tight spaces joins every two halls. It slows the player down, hides the next hall until it opens up, and keeps far halls out of sight and unloaded.
- Eerie by suggestion, never by attack: tired lamps, knocking, rooms set out for nobody, figures at the end of a corridor that are gone when the player comes close.
- Every hall has its own task, scope, remnant and logs, so the added length has something in it.
- Nothing but the roof is permanently loaded. Far lamps are off, and shadows are off below the sunlight.
