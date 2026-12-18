# Bottomless megastructure: design

Approved 2026-12-18 (sixth playtest). Adds to `2026-12-17-lorn-descent-design.md`.

## Intent
The descent felt small: twelve closed rooms stacked in a line, each with a floor that shows where it ends.
The player should feel tiny inside one enormous structure whose bottom is never seen.

## Asked for
- Make it big.
- Build the big structure first, before anything else.
- No bottom: the player never sees a floor. (The game still ends at the gate.)
- At least 10 to 15 minutes of descent per chapter.

## Goals
- **One void per chapter.** Each chapter is a single enormous space, about three times as wide and as tall
  as a hall is now. Its three halls are structures hanging or standing inside it, not separate rooms.
- **No floors.** Nothing the player can see reads as the bottom of a space. Halls end at a mouth in the wall;
  the void goes on below into haze. Falling into it returns the player to the last checkpoint.
- **Scale from afar.** Giant plain shapes far off in the haze (columns, bridges, lit windows), cheap to draw
  and never reachable.
- **Warrens stay** as the tight squeeze between big spaces, so each reveal lands.
- **Length is measured.** The bot times every chapter. Routes are stretched until the bot's time, scaled to a
  player's pace (2.5 times, a guess until a person plays it), is over 10 minutes per chapter.
- **The gate** is still the ending: on a ledge, with the dark going on beneath it.

## First pass: grey structure only
Big shapes, the route, checkpoints and warrens. No tasks, remnants, logs, scopes, boards or anything to
press. The user walks it and approves the size before it is dressed.

## Non-goals
- An endless or random descent. The fixed ending stands.
- New movement abilities.
- Dressing, story and tasks for the new spaces (second pass, after the size is approved).

## Anti-goals
- A visible floor, lid or flat fog plane anywhere below the roof.
- A frame cost above what the twelve halls cost now. Only what surrounds the player is loaded.
- Far shapes that the hook can bite, or that look reachable and are not.

## Approaches
- **One void per chapter with halls inside it (picked).** Reads as one megastructure; keeps the hall
  builders, routes and warrens that already work.
- **Keep twelve rooms, scale each up and remove its floor.** Least work, but still a line of rooms.
- **One void for the whole game.** The biggest feeling, but every chapter's look and light would be
  visible from every other, and nothing could be unloaded.

## What reading the map changed (my calls, 2026-12-18)
- **The haze sets the size.** Anything much past the haze's reach cannot be seen, so "three times as wide" is
  capped by it. The gorge's walls sit where they are only just visible; giants fill the space between.
- **One gorge, not four voids.** Halls already step down and toward +Z, about 900 studs each. A box per chapter
  would overlap the next chapter's box on the same planes and flicker. The gorge is under 150 plain parts and is
  the only thing always loaded; halls still load and unload as before, so the cost named above does not apply.
- **There are caps, out of sight.** Without them the sky would show above and below. They sit beyond the
  haze's reach, are haze-coloured, and the fall rule ends a fall long before them. The player never sees a floor.
- **The freight lift's tunnel is longer** (about 565 studs), so the first warren starts outside the shaft and
  nothing lies under the shaft where its floor used to be.
- **The Yard is unchanged** in the first pass: it already has no floor.

## Left to the builder (my calls, not the user's)
- Exact sizes, and how the existing hall builders are placed inside a chapter's void.
- How falls into the void are caught (a kill height below the haze, never a visible surface).
- What the far shapes are made of and how they stay loaded.
- How the first pass switches off dressing without deleting it.

## What the first pass measured (2026-12-18)
- **How far the air can be seen through** (a wall, and one half as far again behind it): chapter I 6500 studs,
  II 3000, III 2500, IV 2000. Far further than assumed, so the gorge is 1800 wide (three times the old halls) and its
  caps are that chapter's distance above and below the route. In chapter I the top is held at 60 below the roof.
- **Loading stops about 1000 studs out**, well short of the haze, so everything meant to be seen from further is
  always loaded: the gorge (168 parts), the giants (about 85 per chapter) and the halls' far ends.
- **Length**, in bot seconds per chapter (a player is taken to need 2.5 times as long, still a guess):
  I 252 without the lift shaft (10.5 minutes), II 295 (12.3), III 331 (13.8), IV 335 (14.0).
  Chapter I was 202 before The Arrivals got 7 runs and The Stacks 32 hops; the gate is now 11 598 studs down.
- **Every hop lands**: 284 of 284 before lengthening, and all 78 of the two lengthened halls after. The other halls'
  routes did not change, only how deep they sit, and were not replayed.
- **Falling**: stepping off a deck in The Stacks, the fall ended after 221 studs and the player stood at the
  checkpoint again 2.3 seconds later, without dying twice.
- **Frame cost** in Studio, capped at 60 fps: GPU 3.7 to 5.4 ms and 12 to 24 draw calls at the roof and in halls 2, 6
  and 11 (the empty map was 4.1 ms). CPU time could not be read apart from the cap; real fps still needs the Roblox app.

## After the review of the whole change (2026-12-18)
- A warp or respawn more than 200 studs down killed the player once on arrival: the fall was still counted from
  where they had been. It is now counted from where they are put. Checked in play: three long warps, no deaths,
  and stepping off a deck still ends the fall.
- The near part of every core and blade is always loaded too, so the hall below is whole when seen from the hall above.
- Giants keep 180 studs from anything a hall built in every direction, and a test holds them 150 from the route.
- The sight-line test now looks along the gorge and into its corners as well as sideways, up and down.
- One rib in the shaft was left short by mistake and is back.

## Asked for after the first pass (2026-12-18)
The user asked for the hook to snap, reported frame drops, and asked for more bug fixes.
- The hook takes the hold nearest the line of sight within 8 degrees, if nothing stands in front of it. The ring
  on screen moves onto that hold. Checked in play: a hold 68 studs off was taken from 7.5 degrees away and not from 12.
- Frame drops could not be reproduced in Studio, which is capped at 60 frames a second: standing, looking every
  way at five depths, the bot playing 45 hops (1 frame of 9 290 over 24 ms), and flying 11 checkpoints at 90 studs
  a second (5 of 4 479 over 22 ms, longest 28 ms). GPU time was 3.4 to 5 ms everywhere. Where and how the user
  sees them is still to be asked.
- The two roof towers over the gorge stand on its lid now, with a test. The gorge's end walls reach into its side
  walls. A stretch of gorge past the last hall takes the air of the one before. A hook still in flight no longer
  stops a fall being counted.

## Not checked, and open for the second pass
- Turned back on, hatches would sit over a chute with no floor round them, and panels would stand off the deck.
- Graphics quality 1: whether sky shows where far parts are not drawn. It could not be set from the tools.
- A person riding the lift, a chute, a rope and a wire with the fall rule on (the bot plays without it).
- Looked at from the player's eye: the shaft's bottom, hall 2 and hall 3. From the editor's camera: halls 3, 6
  and 10. Halls 4, 5, 7, 8, 9, 11 and 12 have not been looked at since the change.
- Scopes thin the haze: when they come back the caps may show through them.
- The shaft keeps its fuses and terminals; its lift opens without them while the map is grey.
- Pump halls, pistons, house fronts and hanging towers were built against walls and ceilings that are gone. They
  need new places on the blades, the cores and the gorge's walls.
