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
