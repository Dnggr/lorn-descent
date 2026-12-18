# Body, effects, co-op, menu and lighting: short design

Status: approved by the user in conversation on 2026-12-18 ("go ahead"). Part 1 and a first cut of part 2 are built.

## Asked for
A visible first-person body with the grapple launcher and strap on the hand; effects for running, jumping, sliding
and the grapple; multiplayer; a main menu with solo play and multiplayer; graphics and lighting "on par with Red Dead
Redemption 2"; more immersion.

## Decided by the user
- Multiplayer is co-op with shared progress, 6 to 7 players at most.
- The look wins, but at 150 frames a second; distant things become flat, very cheap stand-ins.
- A main menu offers solo play and multiplayer.

## My calls
- Roblox cannot match that game. The aim is its feel: weight in the body, a camera that reacts, warm lamps in deep dark.
- Order: 1 body and gear, 2 movement effects, 3 multiplayer, 4 main menu, 5 lighting. Lighting waits until the user
  has walked the grey pass and the map is dressed, because lighting tuned on grey boxes is redone.
- No animation assets exist, so the body is posed by code on the joints (the way newer avatars require), from a
  handful of numbers. Those numbers are what will be sent to other players in part 3.
- Everything a player sees of themselves is built by code that takes any character, so part 3 reuses it.

## Approaches considered for the body
- Separate floating arms in front of the camera: easiest to make look good, but other players need a second body
  and the legs are never seen. Not taken.
- The real character, shown from the neck down and posed by code: one body for the player and for everyone else.
  Taken.
- Animation assets made in the editor: best motion, but they have to be made and published by the user. Later, if wanted.

## Parts
1. Body and gear (built): `Movement/Pose` (pure, tested), `Movement/Body`, the launcher on the right forearm, the
   rope leaving its barrel, the eye 0.85 studs in front of the face.
2. Movement effects (first cut built): dust on steps, jumps, landings and slides; sparks on slides, walls and where
   the hook bites; a flash and smoke at the launcher; streaks of air above 42 studs a second; the eye riding the stride.
   Not yet: breath and heartbeat when tired, a sagging rope, sounds per surface.
3. Multiplayer: each client sends its pose numbers and hook point a few times a second; every client builds body,
   gear, rope and effects for the others. Progress is already shared by the server.
4. Main menu: solo play (a reserved private server) or multiplayer (public, 7 at most).
5. Lighting: after the map is dressed. Frame rate measured before and after; a low setting kept.

## Built after the user's second message (2026-12-18)
- The user said the "lag" was the camera shake. The old shake wobbled evenly about six times a second and could
  move the view a third of a stud between frames. The new one moved it 0.024 studs at most through a tremor in play.
  Each jolt has its own size, lean and pattern, and things rattle at random while the city moves.
- With the hook out the elbow hangs below the rope, so the arm comes up from the lower right corner.
- Multiplayer: `Wire`, `BodyRelay`, `Others`, `OthersClient`. Looked at with four stand-in bodies on one client
  (running, sliding, hooked with a rope, on a wall). Never run with two real players.
- Main menu: solo or multiplayer. Clicking multiplayer was checked in play. Solo's move to a private server cannot
  run in Studio and has never run.
- Distant stand-ins (SLIM) are wired but off (`Halls.standIns`): turned on in an unpublished place they produced
  only failed downloads.

## Not checked
- Two real players together; a player arriving or leaving mid-game; a far-off player's body loading and unloading.
- Solo play outside Studio.
- The body was looked at standing, running and with the hook out. Sliding, wall-running, climbing and falling poses
  are tested as numbers only, not looked at.
- Avatars other than the one in Studio (other body shapes, layered clothing) have not been tried.
