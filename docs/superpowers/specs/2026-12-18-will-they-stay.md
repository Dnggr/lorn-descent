# Will they play, and will they stay?

The owner's question, worked through by a director and a developer. Each question gets an answer from the code
as it stands, then a decision, then the commit that settled it. "Open" means not settled yet.

## What the game does today (developer's reading of the code, 2026-12-18)
| # | Question | Today |
|---|----------|-------|
| 1 | Does a new player learn the grapple in the first minute? | Only a line of key hints, and two remnants if spoken to. Nothing on phones. |
| 2 | Do they know how far they have come? | No depth, percent or checkpoint count anywhere. |
| 3 | Is falling fair and quick? | About 2.5 s back to play, at the last pad. No sound, no word, no count. |
| 4 | Is playing well rewarded? | Nothing is counted. The one timer is wrong after a rejoin and is not saved. |
| 5 | Is there a reason to look around? | Only in hall 1: halls 2 to 12 are grey, with no logs, remnants or tasks. |
| 6 | Is there a reason to come back tomorrow? | Progress resumes. No badges, bests or boards. |
| 7 | Does playing together matter? | Bodies are seen, nothing more. "Shared progress" is not built. |
| 8 | Does every move make a sound? | Slide, wall-run, climb, reel, wire, a taut rope, death, a checkpoint: silent. |
| 9 | Does speed and weight show on screen? | Field of view, streaks, wind. Nothing for a taut rope or a long fall. |
| 10 | Does it work on a phone? | Buttons work. No teaching at all. |
| 11 | Can we tell whether players stay? | No. Nothing is measured. |

## Decisions
The developer's objection stands: eleven grey halls will lose players whatever is laid on top. So the cheap things
that make hall 1 excellent come first, then the halls are dressed, then the reasons to return.

1. A pad that answers and a depth readout (questions 2, 3). Built: a new pad plays a tone and shows "CHECKPOINT n/39 · m"; depth in metres (0.28 m a stud) and a thin roof-to-gate line stay top right; a fall gets a far boom and a word before the fade, counted on the player's "Deaths" attribute (`World/Readout`, `Movement/Hud`).
2. Lessons at the moment they are needed, phones included (1, 10). Built: nine lessons (hook, red ring, reel, fling, wall-run, slide, wire, crawl, grip), one at a time, learned by doing the move and saved as `learned` in Progress_v5 (`World/Lessons`, `Movement/Tutor`); pads and lessons wait for the save 5 s at most.
3. Sound and feel for every move, death and the rope (8, 9). Built: loops for slide, wall-run, reel and wire by speed; a thrum, shake and narrowed view when the rope catches, a snap on letting go, a grab and haul on a ledge; a long fall closes the view's edges and raises a low tone; a hard landing muffles all sound; others are heard where they are, six voices at most; twelve one-shots a second at most (`Movement/Foley`, `World/Soundscape`).
4. Measure the funnel (11). Built: an onboarding funnel of 16 steps sent once per player ever (joined, menu closed with solo or multiplayer, first checkpoint, first hook, halls 2 to 12 named with their chapter, the gate), taken from what the server checks and kept in the save as `funnel`; custom events Fall and Lesson (hall and pad from the save) and Left (deepest pad, session minutes); client reports paced (`World/Funnel`, `ServerScriptService/Analytics`). Seen only as Studio's printed calls; the dashboard needs a published place.
5. Dress halls 2 to 12 (5). Built: grey off; every hall has its three things, terminals, remnants, a scope and a hatch that opens (bot: 33/33 switched on, 11/11 exits open, 303/303 hops); the wells' floating rooms are gone, everything else stands on something (`Build/Survey`, `Survey_Test`).
5b. Frame cost at depth (150 fps). Settled: the shadow budget never ran, because `LightClient` read `Stats.PerformanceStats`, which only plugins may read, and so stayed at its first 2 shadow lamps. Switched off one at a time in halls 4 and 12, only lamp shadows moved the figure (about 0.7 ms each, drawn and filtered; the lens blur 2.3 ms when on); haze, bloom, shafts, guis, weather, effects, neon and giants were within the 0.5 ms noise together. The 15 ms "views" are single frames every ten seconds in which Studio draws a second 2D scene, whichever way the camera looks. The budget now reads `RenderGPUFrameTime`, judges the mean and the slow tenth of frames every half second, gives up at once and adds with patience (`World/Lamps`). Every hall's pad: mean 4.3 to 5.1 ms, no view over 6.5.
6. Playing together: find each other, join a friend, shared tasks (7). Open.
7. Skill counted: chains, hall times, bests (4). Built: a chain of moves (hook, fling, wall-run, fast slide, mantle, wire, a long drop caught) that standing, walking, a fall or 8 s without a link ends; a small count under the reticle from the third link and a soft tone a semitone higher per link (`Movement/Flow`). Time per hall from its first pad to the next hall's first, and the whole descent from pad 1 to the gate, kept by the server in seconds played from the pads it already checks, so a rejoin carries on; bests per hall and per descent, and the descent's falls (from the paced Fell) and longest chain, in Progress_v5 as `descent` and `bests` (`World/Timing`). A hall's end shows "THE COLUMN · 3:42 · best 3:10" or "· new best"; the gate's ending shows time, best, falls and longest chain. The old client "Descent time" is gone.
8. Tomorrow: badges per chapter, a board of best descents (6). Built: seven badges (each chapter reached, the gate, a whole descent without a fall, every log heard) named in `World/Badges` with id 0 until the owner makes them; the server awards only made ones, once a session, failing quietly, and catches up on what a save already shows. A board of best descents in the OrderedDataStore `BestDescent_v1`, keys `User_<id>`, written by the server at the gate from its own time, read every 60 s; the menu's third panel shows the top ten (names from Roblox, cached), the player's place and time, and "logs n/39", which the ending shows too (`World/Board`, `ServerScriptService/Records`). In Studio data stores and badges are closed: the board, the badges and saved bests are unchecked there.
