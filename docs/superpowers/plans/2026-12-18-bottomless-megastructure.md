# Bottomless Megastructure Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn twelve closed rooms into one enormous gorge whose floor is never seen, as a grey first pass, with every chapter measured at 10 minutes or more.

**Architecture:** Halls lose their own box (walls, ceiling, floor). One stepped gorge, built once after all halls, encloses the whole descent far enough away that its caps are lost in haze. Each hall's own structure (core, street walls) runs far above and below its route; giant plain shapes fill the middle distance; each warren sits inside a pier that rises out of the haze. A fall rule replaces floors.

**Tech Stack:** Luau, Roblox Studio (Edit-mode map builder in `ServerStorage.Build`, synced by `tools/serve.py` + `tools/rebuild.luau`), unit tests in `ServerStorage.UnitTest.Cases` run during Play with `require(game.ServerStorage.UnitTest.RunUnitTest)()`.

**Spec:** `docs/superpowers/specs/2026-12-18-bottomless-megastructure-design.md` (adds to `2026-12-17-lorn-descent-design.md`).

## Global Constraints

- No visible floor, lid or flat fog plane anywhere below the roof. The gate's plaza (Hall 12) is a ledge and stays.
- First pass is grey: no tasks, remnants, logs, scopes, boards, hatches or terminals in halls 2 to 11. Dressing code is switched off, never deleted.
- The descent stays fixed and ends at the gate. No new movement abilities.
- Far shapes are never hookable (no part name from `HOOKS` in `Build/Kit.luau`) and never collide.
- Frame cost no higher than today: gorge is under 150 parts; giants under 40 parts per chapter; no new lights with a range.
- Per chapter: bot seconds x 2.5 >= 600 (the 2.5 is a guess until a person plays it).
- Roblox parts are at most 2048 studs on a side: nothing in this plan makes a part over 2000.
- The layout runs down and toward +Z: every hall is about 900 studs +Z of the one above. Nothing built for one hall may enter another hall's route; the builders check this with `workspace:GetPartBoundsInBox`, as `Well.luau`'s mains already do.
- How to rebuild and test is in `README.md` ("Working on it"). "Rebuild" below means that; "run the tests" means the RunUnitTest line above on the server during Play.

## Review Focus

- **Respawn or teleport into mid-air:** the fall rule must start counting from where the player is put, or they die again at once. (Task 4 test.)
- **Long drops that are not falls** (chute slide, lift ride, abseil at full rope, wire roll, swing release at the top of an arc): none may trip the fall rule. (Task 4 test + Task 9 walk.)
- **Low graphics quality:** at quality 1 far parts are not drawn; if bright sky shows above or below, the gorge has failed. (Task 9 step.)
- **Viewing scopes thin the haze** (`Chapters.clarity`): gorge caps are haze-coloured so they still read as air. Scopes are off in the grey pass; the second pass must re-check. (Task 7 colour rule.)
- **A seeded canyon with an even number of runs, or a well whose route is hand-made (`Veins`):** the exit must still face +Z. (Task 3 tests.)
- **Saved progress:** checkpoint numbers move when routes change length. (Task 9 bumps the data store name.)

---

### Task 1: `Void` module, and how far the haze hides things

**Files:**
- Create: `src/ServerStorage/Build/Void.luau`
- Test: `src/ServerStorage/UnitTest/Cases/Void_Test.luau`

**Interfaces:**
- Produces:
  - `Void.FADE: number` distance at which a wall is indistinguishable from haze in the thinnest chapter mood
  - `Void.RISE = Void.FADE`, `Void.SINK = Void.FADE`, `Void.WIDE: number` (gorge half-width), `Void.MAX = 2000`
  - `Void.chunks(length: number, max: number): (number, number)` returns count and piece length
  - `Void.slab(kit, name: string, surface: string, centre: Vector3, size: Vector3, solid: boolean?): { Part }` one box split into equal pieces no longer than `Void.MAX` on any axis; `solid ~= true` makes them `kit:trim` (no collision, no query, no shadow)
  - `Void.holed(kit, name: string, surface: string, centre: Vector3, size: Vector3, hole: { number }): { Part }` a wall thin in kit Z with a rectangular opening `{ x0, x1, y0, y1 }` in kit space, each piece through `Void.slab(..., true)`

- [ ] **Step 1: Measure the haze.** In Studio Edit mode, for each chapter call `Chapters.apply(y)` with a height inside it, put a 400x400 Mega-surfaced part at 300, 500, 700, 900, 1100 and 1300 studs from the camera, and screenshot. `FADE` is the first distance at which the part cannot be told from the background in **every** chapter, rounded up to the next 100. `WIDE` is the largest distance at which it is still just visible in the densest chapter, capped at 700. Delete the test parts. Record both numbers and the four screenshots' findings in a comment at the top of `Void.luau`.

- [ ] **Step 2: Write the failing tests**

```lua
return function(t)
	local Void = require(game:GetService("ServerStorage").Build.Void)
	local expect = t.expect
	t.test("chunks are equal, no longer than max, and add up", function()
		for _, length in { 10, 2000, 2001, 4350, 12000 } do
			local count, piece = Void.chunks(length, 2000)
			expect.truthy(piece <= 2000)
			expect.truthy(math.abs(count * piece - length) < 0.001)
			expect.truthy(count == math.ceil(length / 2000))
		end
	end)
	t.test("a slab is cut on every axis that is too long", function()
		local model = Instance.new("Model")
		local kit = require(game:GetService("ServerStorage").Build.Kit).new(model, CFrame.identity)
		local parts = Void.slab(kit, "Test", "Mega", Vector3.zero, Vector3.new(20, 4350, 3500))
		expect.truthy(#parts == 6)
		for _, part in parts do
			expect.truthy(part.Size.Y <= 2000 and part.Size.Z <= 2000 and not part.CanCollide)
		end
		model:Destroy()
	end)
	t.test("a holed wall leaves its opening empty", function()
		local model = Instance.new("Model")
		local kit = require(game:GetService("ServerStorage").Build.Kit).new(model, CFrame.identity)
		for _, part in Void.holed(kit, "Test", "Mega", Vector3.zero, Vector3.new(700, 900, 20), { -19, 19, -100, -44 }) do
			local low, high = part.Position - part.Size / 2, part.Position + part.Size / 2
			expect.truthy(high.X <= -19 or low.X >= 19 or high.Y <= -100 or low.Y >= -44)
		end
		model:Destroy()
	end)
	t.test("the gorge is wider than any hall was, and its caps are out of sight", function()
		expect.truthy(Void.WIDE >= 480 and Void.WIDE < Void.FADE)
		expect.truthy(Void.SINK >= Void.FADE and Void.RISE >= Void.FADE)
	end)
end
```

- [ ] **Step 3: Rebuild, run the tests, see `Void_Test` fail** (module missing).
- [ ] **Step 4: Implement `Void.luau`** with the interface above. Adjacent pieces of one slab differ in thickness by 0.2 on the thin axis so their shared edges do not flicker (the trick `Kit:sag` uses).
- [ ] **Step 5: Rebuild, run the tests, all pass.**
- [ ] **Step 6: Commit** `git add -- src/ServerStorage/Build/Void.luau src/ServerStorage/UnitTest/Cases/Void_Test.luau && git commit -m "Add Void: slabs too big for one part, and the haze distances"`

### Task 2: The grey switch

**Files:**
- Modify: `src/ReplicatedStorage/World/Halls.luau`, `src/ServerStorage/Build/RouteBuilder.luau`, `src/ServerStorage/Build/LayerOne.luau`, `src/StarterPlayer/StarterPlayerScripts/TaskClient.client.luau`
- Test: `src/ServerStorage/UnitTest/Cases/Tasks_Test.luau`

**Interfaces:**
- Produces:
  - `Halls.grey: boolean` (set `true`): the one switch for the first pass
  - every hop record in `ServerStorage.RouteHops` carries `hall: number` (index in `Halls`)
  - `workspace:GetAttribute("Grey")` mirrors `Halls.grey` after a build

- [ ] **Step 1: Write the failing test** in `Tasks_Test.luau`: with `Halls.grey == true`, after a rebuild, `#CollectionService:GetTagged("TaskItem") == 0` below `Y = -900`, no `Terminal` part exists in `workspace.LayerOne` outside `Hall1` and `Hall12`, and every decoded hop in `ServerStorage.RouteHops.Value` has a `hall` between 2 and 12.
- [ ] **Step 2: Run the tests, see it fail.**
- [ ] **Step 3: Implement.**
  - `Halls.grey = true`, with a comment that the second pass turns it off.
  - `RouteBuilder.build`: when `Halls.grey`, skip `Quest.item`, `Quest.remnant` and `onDeck:terminal`; the checkpoint pad stays.
  - `LayerOne`: set `workspace:SetAttribute("Grey", Halls.grey)`; after each hall and its warren are built, stamp `hall = i` on every hop added since the previous hall.
  - `TaskClient` line 96: a chapter is open when its task is complete **or** `workspace:GetAttribute("Grey")`. This is what lets the freight lift and the gate work with nothing to switch on.
- [ ] **Step 4: Rebuild, run the tests, pass.**
- [ ] **Step 5: Commit** `-m "Grey first pass: one switch turns off tasks, remnants and terminals"`

### Task 3: Routes that end facing the way down, with a length per hall

**Files:**
- Modify: `src/ServerStorage/Build/Routes.luau`, `src/ReplicatedStorage/World/Halls.luau` (header comment only)
- Test: `src/ServerStorage/UnitTest/Cases/Routes_Test.luau`

**Interfaces:**
- Produces:
  - `Routes.ringFor(steps): number` radius for `RouteBuilder.spiral(r, r, length)` such that the **centre of the last deck** sits at angle pi (straight +Z of the core): `r = (length - lastLen / 2) / (math.pi * m)` for the largest odd `m` giving `r >= 130`
  - `Routes.well(seed, chapter, hops: number?)` (`hops` defaults to the current 24)
  - `Routes.canyon(seed, chapter, runs: number?, reach: number?)` (defaults 5 and 620; `runs` must be odd)
  - `Routes.of(hall)` passes `hall.hops`, `hall.runs`, `hall.reach` through
  - Hall data fields `hops`, `runs`, `reach` documented in the `Halls.luau` header

- [ ] **Step 1: Write the failing tests**

```lua
t.test("a well's route ends straight ahead of the core", function()
	for i = 2, #Halls do
		local hall = Halls[i]
		if hall.build == "Well" then
			local steps = Routes.of(hall)[1]
			local r = Routes.ringFor(steps)
			local angle = (Routes.measure(steps) - steps[#steps].len / 2) / r
			expect.truthy(r >= 130 and r <= 260)
			expect.truthy(math.abs(math.sin(angle)) < 0.001 and math.cos(angle) < 0)
		end
	end
end)
t.test("a hall can ask for a longer route", function()
	expect.truthy(#Routes.well(7, 2, 40) == 41)
	local short, long = Routes.canyon(7, 2), Routes.canyon(7, 2, 7, 900)
	expect.truthy(#long == 7 and #short == 5)
	expect.truthy(Routes.measure(long[1]) > Routes.measure(short[1]))
end)
t.test("a canyon cannot be given an even number of runs", function()
	expect.truthy(not pcall(Routes.canyon, 7, 2, 4))
end)
```

Extend the existing "a canyon's runs stay inside it" test to also loop `runs` in `{ 5, 7 }` and `reach` in `{ 620, 900 }`.

- [ ] **Step 2: Run the tests, see them fail.**
- [ ] **Step 3: Implement** in `Routes.luau`. `CANYON_REACH` and `CANYON_RUNS` become the defaults; the odd-runs rule is an `assert`.
- [ ] **Step 4: Run the tests, pass.**
- [ ] **Step 5: Commit** `-m "Routes: exits face the way down, halls choose their own length"`

### Task 4: Falling into the void ends the fall

**Files:**
- Modify: `src/ReplicatedStorage/Movement/Motion.luau`, `src/ReplicatedStorage/Movement/Config.luau`, `src/StarterPlayer/StarterPlayerScripts/MovementClient.client.luau`
- Test: `src/ServerStorage/UnitTest/Cases/Motion_Test.luau`

**Interfaces:**
- Produces:
  - `Config.VoidFall = 200` studs of free fall below the last hold
  - `Motion.voidFall(holdY: number, y: number, held: boolean, limit: number): (number, boolean)` returns the new `holdY` and whether the player is lost. `held` is true whenever the player is on the ground, on a rope or wire, on a wall, or sliding (read the exact state names in `Movement/Controller.luau`); while held, `holdY` follows `y`.

- [ ] **Step 1: Write the failing tests**

```lua
t.test("a long free fall is lost to the void", function()
	local hold, lost = Motion.voidFall(100, -99, false, 200)
	expect.truthy(hold == 100 and not lost)
	hold, lost = Motion.voidFall(100, -101, false, 200)
	expect.truthy(lost)
end)
t.test("anything held on to is not a fall, however far it goes down", function()
	local hold, lost = 100, false
	for y = 100, -900, -50 do -- a chute, a lift, a rope
		hold, lost = Motion.voidFall(hold, y, true, 200)
		expect.truthy(hold == y and not lost)
	end
end)
```

- [ ] **Step 2: Run the tests, see them fail.**
- [ ] **Step 3: Implement.** In `MovementClient`, keep `holdY` beside the existing `KillY` check (line 149), call `Motion.voidFall` every frame and `controller:hurt(100)` when lost. Set `holdY` to the player's height on spawn, on respawn at a checkpoint, and after every `controller:teleport`. The `KillY` check stays for the Yard.
- [ ] **Step 4: Run the tests, pass.**
- [ ] **Step 5: Commit** `-m "A fall of 200 studs with nothing held ends at the last checkpoint"`

### Task 5: The well without its box

**Files:**
- Modify: `src/ServerStorage/Build/Well.luau`

**Interfaces:**
- Consumes: `Void.slab`, `Void.RISE`, `Void.SINK`, `Routes.ringFor`, `Halls.grey`
- Produces: the builder's signature and return value are unchanged (`(layer, context, door, hall) -> Vector3`, the foot of the chute)

- [ ] **Step 1: Write the failing test** in a new `src/ServerStorage/UnitTest/Cases/Bottomless_Test.luau`:

```lua
-- Nothing below the roof may read as the bottom (or lid) of a space.
return function(t)
	local expect = t.expect
	local layer = workspace:FindFirstChild("LayerOne")
	local function flat(part: BasePart): boolean
		local up = part.CFrame.UpVector
		return math.abs(up.Y) > 0.9 and part.Size.X >= 150 and part.Size.Z >= 150 and part.Size.Y < 60
	end
	t.test("no hall has a floor or a ceiling", function()
		for i = 1, 11 do
			for _, part in layer["Hall" .. i]:GetDescendants() do
				if part:IsA("BasePart") and not layer.Hall1.Roof:IsAncestorOf(part) then
					expect.truthy(part.Name ~= "PlaceFloor" and part.Name ~= "PlaceCeiling" and part.Name ~= "PlaceWall")
					expect.truthy(not flat(part))
				end
			end
		end
	end)
end
```

- [ ] **Step 2: Rebuild, run, see it fail** on every hall.
- [ ] **Step 3: Rebuild the well's shell.**
  - `local ring = Routes.ringFor(steps)`; the frame is `CFrame.new(door.X, 0, door.Z + ring + 180)`; the spiral is `RouteBuilder.spiral(ring, ring, length)`. `HALF`, `RING` and `HOLE` go; the pier from the door to the first block is 180 long as before.
  - Remove `kit:room` and `kit:holedFloor`. Remove `buildSlabs` (the gorge's giants replace it).
  - The core runs from `door.Y + Void.RISE` to `floor - Void.SINK`: `buildColumn` gets those bounds; `TowerCore` is made with `Void.slab(..., true)` (solid).
  - The mouth: the chute starts at `edge = lastDeck position + (0, 0, lastStep.width / 2 + 14)` in the kit's space, at `floor`. One `MouthDeck` Floor part, 30 wide, bridges the last deck to `edge`. Before `kit:chute(edge)`, assert that no route part lies inside the chute's box (`GetPartBoundsInBox`, as `buildWalls` does for mains), with a message naming the hall.
  - When `Halls.grey`: skip `buildPistons`, `buildWalls`, hanging towers, the tower's facades and collars, `Quest.lookout`, `Quest.hatch`, `Quest.panel`. Wrap, do not delete.
  - The two closing `context.addNode` calls and the return use the new `edge`.
- [ ] **Step 4: Rebuild.** The build report must name no failed assertion. Fly the Studio camera through halls 3, 4, 6, 8 and 11: the pier meets the first block, the route circles the core, the last deck joins the chute, nothing is underfoot but haze. Screenshot each.
- [ ] **Step 5: Run the tests.** `Bottomless_Test` now fails only for halls 1, 2, 5, 7, 9, 10.
- [ ] **Step 6: Commit** `-m "Wells stand in the open: no walls, no floor, a core that never ends"`

### Task 6: The canyon without its box

**Files:**
- Modify: `src/ServerStorage/Build/Canyon.luau`

**Interfaces:**
- Consumes: `Void.slab`, `Void.RISE`, `Void.SINK`, `Halls.grey`
- Produces: signature and return unchanged

- [ ] **Step 1: The failing test is `Bottomless_Test`** from Task 5 (halls 2, 5, 7, 9, 10).
- [ ] **Step 2: Rebuild the canyon's shell.**
  - Replace `kit:room` with two solid blades through `Void.slab`: at `x = ±(WALL + 10)`, 20 thick, `halfZ * 2 + 40` long, from `door.Y + Void.RISE` down to `floor - Void.SINK`, named `Blade`, surface `Mega`. Both ends of the street are open to the void. No ceiling.
  - Replace `kit:holedFloor` with one `MouthDeck` Floor part, 30 wide, from the last deck's far edge to the chute's `mouth`. Assert `#runs % 2 == 1` with a message naming the hall.
  - `top` stays `door.Y + 80` for the crane and wall bands.
  - When `Halls.grey`: skip `buildMachines`, `buildHouses`, the facades, washing lines, crossing remnants, `Quest.lookout`, `Quest.hatch`, `Quest.panel`, and the `vane` remnant. Wall bands and sag cables stay (they are the big shapes).
- [ ] **Step 3: Rebuild; fly halls 2, 5, 7, 9, 10;** the street's two walls run out of sight above and below, both ends show haze, the last deck joins the chute. Screenshot each.
- [ ] **Step 4: Run the tests.** `Bottomless_Test` fails only for hall 1.
- [ ] **Step 5: Commit** `-m "Streets are two blades in the void, open at both ends"`

### Task 7: The shaft's bottom, the piers, the gorge and its giants

**Files:**
- Modify: `src/ServerStorage/Build/Shaft.luau`, `src/ServerStorage/Build/Void.luau`, `src/ServerStorage/Build/LayerOne.luau`, `src/ServerStorage/UnitTest/Cases/Bottomless_Test.luau`

**Interfaces:**
- Consumes: Tasks 1, 5, 6
- Produces:
  - `Void.pier(layer: Instance, centre: Vector3, size: Vector3)` clothes one warren (the `Warren<seed>` and `WarrenSize<seed>` attributes `Warren.luau` already sets on the layer): two side slabs 20 thick standing 10 clear of the warren's sides and rising 300 above it, a block of `size.X + 40` by 300 by `size.Z` above its roofs, and a stem of the same plan running `Void.SINK` below it. Model `Pier`, Atomic, surface `Mega`, no collision.
  - `Void.gorge(layer: Instance, spans: { { z0: number, z1: number, top: number, bottom: number } }, x: number)` one Persistent model `Gorge`: for each span two `GorgeWall` slabs at `x ± Void.WIDE` and two `GorgeCap` slabs at `top + Void.RISE` and `bottom - Void.SINK`, plus an end wall at the first `z0` and the last `z1`, and a riser wherever two neighbouring spans' caps differ in height. Caps and risers are SmoothPlastic coloured `Chapters.moodAt(y).AirColor`.
  - `Void.giants(layer: Instance, chapter: number, span, x: number, seed: number)` one Atomic model `Giants<chapter>`: up to 14 columns (80 to 180 thick, the span's full height), 8 bridges (40 to 70 thick, wall to wall across X) and 6 window slabs, each with at most 6 lightless glow strips. A shape is placed only where a box 180 studs larger than it in X and Z holds no part of the layer; after 10 tries it is left out.

- [ ] **Step 1: Add the failing tests** to `Bottomless_Test.luau`:

```lua
t.test("the gorge closes every sight line, out of sight", function()
	local Void = require(game:GetService("ServerStorage").Build.Void)
	local gorge = layer:FindFirstChild("Gorge")
	expect.truthy(gorge and gorge.ModelStreamingMode == Enum.ModelStreamingMode.Persistent)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { gorge }
	for _, node in layer.RouteNodes:GetChildren() do
		local at = node.Value
		if at.Y < -1100 then
			for _, way in { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis } do
				local hit = workspace:Raycast(at, way * 6000, params)
				expect.truthy(hit ~= nil)
				if hit and way.Y ~= 0 then
					expect.truthy(hit.Distance >= Void.FADE)
				end
			end
		end
	end
end)
t.test("far shapes cannot be hooked or stood on", function()
	for _, part in layer:GetDescendants() do
		if part:IsA("BasePart") and part:FindFirstAncestorWhichIsA("Model") and part:FindFirstAncestorWhichIsA("Model").Name:match("^Giants") then
			expect.truthy(not part.CanCollide and not part.CanQuery and part:GetAttribute("Hook") == nil)
		end
	end
end)
```

(The gorge's parts must have `CanQuery = true` for this test and nothing else; they are beyond reach.)

- [ ] **Step 2: Run, see them fail.**
- [ ] **Step 3: The shaft's bottom** (`Shaft.luau`).
  - `DOORWAY` moves to `WELL + Vector3.new(0, -Kit.ChuteDrop, HALF + 60 - WELL.Z)`, so the tunnel leaves the shaft before the first warren starts. The tunnel's columns and windows repeat along its whole new length.
  - The 700 by 700 `holedFloor` becomes a 70 by 70 well-head collar around `WELL` (a kit framed on `WELL.X, WELL.Z` with half 35 and the same 30 by 30 hole) and one `Gangway` Floor part 38 wide from the last corner deck to the collar.
  - `BOTTOM` for the walls, ribs, core and corner pipes becomes `FLOOR - Void.SINK`, built with `Void.slab(..., true)`. The +Z wall below `FLOOR - 40` is `Void.holed` around the tunnel.
- [ ] **Step 4: Piers, gorge and giants** (`Void.luau`, `LayerOne.luau`).
  - After each `buildWarren`, call `Void.pier` with that warren's two attributes.
  - While looping the halls, record each one's door and exit. After the loop, cut the descent into spans 1000 studs long in Z from `Z = 372` (just outside the shaft) to 400 past the gate; a span's `top` and `bottom` are the highest door and lowest exit of the halls and warrens that touch it or its two neighbours. Call `Void.gorge` with `x = -285`.
  - Then for each chapter call `Void.giants` over that chapter's spans. Giants are built last so the overlap check sees everything.
  - The loop that turns Persistent models Atomic leaves `Gorge` alone.
- [ ] **Step 5: Rebuild, run the tests.** All of `Bottomless_Test` passes. The build report's `flicker` note is empty; if `Settle` reports a pair, move the named shape.
- [ ] **Step 6: Commit** `-m "One gorge around the whole descent, piers for the warrens, giants in the haze"`

### Task 8: Depths, light and the bot

**Files:**
- Modify: `src/ReplicatedStorage/World/Chapters.luau`, `tools/bot.luau`, `src/ServerScriptService/Progress.server.luau`, `README.md`

**Interfaces:**
- Produces: `shared.bot.seconds: { [number]: number }` total seconds of landed hops per hall index, filled as the bot runs

- [ ] **Step 1: Depths.** Rebuild; copy every `chapter N top should be ...` and `gateDepth should be ...` from the build report into `Chapters.luau`; rebuild until the report has no such note. `Chapters.lid` becomes the shaft's new lowest lit point only if Step 2 shows sun on anything below the well head.
- [ ] **Step 2: Bot seconds.** In `tools/bot.luau`, `attempt` also returns its duration; the loop adds it to `bot.seconds[hop.hall]` for hops that land.
- [ ] **Step 3: Progress.** Rename the data store `Progress_v4` to `Progress_v5` in `Progress.server.luau` and `README.md`.
- [ ] **Step 4: Run the unit tests** (all pass, including `Chapters_Test`).
- [ ] **Step 5: Commit** `-m "Depths for the new layout; the bot adds up seconds per hall"`

### Task 9: Walk it, time it, stretch it

**Files:**
- Modify: `src/ReplicatedStorage/World/Halls.luau` (`hops`, `runs`, `reach`), `src/ReplicatedStorage/World/Chapters.luau` (depths again), `README.md`, `docs/superpowers/specs/2026-12-18-bottomless-megastructure-design.md`

- [ ] **Step 1: Look.** In Play, at each hall's first checkpoint (halls 1 to 12), look straight down, straight up and along ±X; screenshot each. Pass: no flat surface, no bright sky, no hard edge of fog; at least two far shapes visible. Repeat for halls 2, 6 and 11 with graphics quality at 1. If sky shows at quality 1, make the sky below `Chapters.lid` a plain one in the mood's `AirColor` (in `LightClient`), and re-check.
- [ ] **Step 2: Fall.** In halls 2, 4 and 12, step off the first deck: death and respawn at the checkpoint within about 4 seconds, and no second death on respawn. Ride the lift, one chute, one abseil and one wire: no death.
- [ ] **Step 3: Run the bot** over all hops (its header says how). Every hop lands; fix any that fail before timing means anything. Add `shared.bot.seconds` up per chapter (halls 2-3, 4-6, 7-9, 10-12; hall 1 has no hops and is extra).
- [ ] **Step 4: Stretch.** For every chapter under 240 bot seconds, raise `hops` (wells) and `runs`/`reach` (canyons) on its halls in proportion: `new = ceil(old * 264 / measured)` for a 10% margin, `runs` kept odd. Rebuild, redo Task 8 Step 1, rerun the bot over all hops, and repeat until every chapter is at 240 or more and every hop lands.
- [ ] **Step 5: Frame cost.** In Studio, compare CPU and GPU milliseconds at halls 2, 6 and 11 with the empty-map baseline of 7.1 ms CPU / 4.1 ms GPU and with the figures before this plan (take those on `main` first). Pass: no higher than before.
- [ ] **Step 6: Write it down.** `README.md`: status line (depth, "no floors"), `Halls.grey`, the hall length fields, `Build/Void.luau`. Spec: a "What the first pass measured" section with `FADE`, `WIDE`, bot seconds per chapter, and the open points for the second pass (scopes thin the haze; pistons and facades need the gorge walls).
- [ ] **Step 7: Commit** `-m "Every chapter measured at ten minutes or more; first pass ready to walk"`
