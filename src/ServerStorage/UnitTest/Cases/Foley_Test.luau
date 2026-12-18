-- Tests for ReplicatedStorage.Movement.Foley: which sounds a move makes and how loud, the rope's kick, the long
-- fall's build-up, the muffle of a hard landing, and the limits that keep sounds from piling up.
return function(t)
	local Movement = game:GetService("ReplicatedStorage").Movement
	local Foley = require(Movement.Foley)
	local C = require(Movement.Config)
	local expect = t.expect

	local function facts(state, speed, extra)
		local f = { state = state, speed = speed, reel = 0, hooked = false, zip = false, zipSpeed = 0 }
		for key, value in extra or {} do
			f[key] = value
		end
		return f
	end

	t.test("every loop has an answer, silent when standing still", function()
		local loops = Foley.loops(facts("Ground", 0))
		for _, name in Foley.LOOPS do
			expect.truthy(loops[name])
			expect.equal(loops[name].volume, 0)
		end
	end)

	t.test("a slide scrapes, louder and higher the faster it goes", function()
		local slow, fast = Foley.loops(facts("Slide", 20)).Scrape, Foley.loops(facts("Slide", 60)).Scrape
		expect.truthy(slow.volume > 0 and fast.volume > slow.volume)
		expect.truthy(fast.pitch > slow.pitch)
		expect.equal(Foley.loops(facts("Slide", 20)).Skim.volume, 0)
		expect.equal(Foley.loops(facts("Ground", 30)).Scrape.volume, 0) -- running is steps, not a scrape
	end)

	t.test("a wall-run skims, lighter than a slide at the same speed", function()
		local loops = Foley.loops(facts("WallRun", 30))
		expect.truthy(loops.Skim.volume > 0)
		expect.truthy(loops.Skim.volume < Foley.loops(facts("Slide", 30)).Scrape.volume)
		expect.equal(loops.Scrape.volume, 0)
	end)

	t.test("reeling whirrs only on a hooked rope, its pitch from how fast it reels", function()
		expect.equal(Foley.loops(facts("Air", 10, { reel = C.ReelInSpeed })).Whirr.volume, 0) -- the hook is still flying
		local reelIn = Foley.loops(facts("Air", 10, { hooked = true, reel = C.ReelInSpeed })).Whirr
		local reelOut = Foley.loops(facts("Air", 10, { hooked = true, reel = -C.ReelOutSpeed })).Whirr
		expect.truthy(reelIn.volume > 0 and reelOut.volume > 0)
		expect.truthy(reelIn.pitch > reelOut.pitch)
		expect.equal(Foley.loops(facts("Air", 10, { hooked = true })).Whirr.volume, 0)
	end)

	t.test("a wire zips with its speed", function()
		local slow = Foley.loops(facts("Air", 10, { hooked = true, zip = true, zipSpeed = 10 })).Zip
		local fast = Foley.loops(facts("Air", 10, { hooked = true, zip = true, zipSpeed = -C.ZipMaxSpeed })).Zip
		expect.truthy(slow.volume > 0 and fast.volume > slow.volume and fast.pitch > slow.pitch)
		expect.equal(Foley.loops(facts("Air", 10, { hooked = true, zip = true, zipSpeed = 0 })).Zip.volume, 0)
		expect.equal(Foley.loops(facts("Air", 10, { zip = true, zipSpeed = 30 })).Zip.volume, 0)
	end)

	t.test("the dead make no sound", function()
		local loops = Foley.loops(facts("Dead", 60, { hooked = true, reel = C.ReelInSpeed, zip = true, zipSpeed = 40 }))
		for _, name in Foley.LOOPS do
			expect.equal(loops[name].volume, 0)
		end
	end)

	t.test("loudness never jumps from one frame to the next, and settles in about a tenth of a second", function()
		local frame = 1 / 60
		local one = Foley.fade(0, 1, frame)
		expect.truthy(one > 0 and one < 0.5)
		local volume = 0
		for _ = 1, 6 do -- 0.1 s
			volume = Foley.fade(volume, 1, frame)
		end
		expect.truthy(volume > 0.9 and volume <= 1)
		for _ = 1, 6 do
			volume = Foley.fade(volume, 0, frame)
		end
		expect.truthy(volume < 0.1)
		expect.equal(Foley.fade(0.0004, 0, frame), 0) -- dies out, never lingers as a whisper
		expect.near(Foley.fade(0.3, 0.8, 1), 0.8, 1e-3) -- a long frame lands on the target, not past it
	end)

	t.test("a rope that catches hard kicks hard; a gentle one not at all", function()
		expect.equal(Foley.catch(0), 0)
		expect.equal(Foley.catch(5), 0)
		local soft, hard = Foley.catch(30), Foley.catch(90)
		expect.truthy(soft > 0 and hard > soft and hard <= 1)
		expect.equal(Foley.catch(1000), 1)
		local shake, pinch = Foley.kick(1)
		expect.truthy(shake > 0 and shake <= 0.5) -- a kick, not a quake
		expect.truthy(pinch > 0 and pinch <= 6) -- degrees of field of view
		local smallShake, smallPinch = Foley.kick(0.2)
		expect.truthy(smallShake < shake and smallPinch < pinch)
		expect.equal(select(1, Foley.kick(0)), 0)
	end)

	t.test("a long fall builds up before the void takes the player, never all at once", function()
		local limit = C.VoidFall
		expect.equal(Foley.fall(0, limit), 0)
		expect.equal(Foley.fall(limit * 0.2, limit), 0) -- an ordinary drop between ledges is nothing
		local last = 0
		for step = 1, 100 do
			local amount = Foley.fall(limit * step / 100, limit)
			expect.truthy(amount >= last and amount - last < 0.1) -- grows, and smoothly
			last = amount
		end
		expect.equal(Foley.fall(limit, limit), 1)
		expect.equal(Foley.fall(limit * 3, limit), 1)
		local quietVolume, quietPitch = Foley.fallTone(0)
		local loudVolume, loudPitch = Foley.fallTone(1)
		expect.equal(quietVolume, 0)
		expect.truthy(loudVolume > 0 and loudVolume <= 1 and loudPitch > quietPitch)
	end)

	t.test("a landing that hurts muffles the ears; one that does not, does not", function()
		expect.equal(Foley.muffle(C.SafeImpact - 1), 0)
		local hurt, worse = Foley.muffle((C.SafeImpact + C.FatalImpact) / 2), Foley.muffle(C.FatalImpact)
		expect.truthy(hurt > 0 and worse > hurt and worse <= 1)
		expect.truthy(Foley.cutoff(0) >= 18000) -- clear
		expect.truthy(Foley.cutoff(1) <= 800) -- as through a wall
		expect.truthy(Foley.cutoff(0.5) < Foley.cutoff(0.2))
	end)

	t.test("others are heard near, fade with distance, and are gone far off", function()
		expect.equal(Foley.hear(0), 1)
		expect.equal(Foley.hear(8), 1)
		expect.truthy(Foley.hear(60) > Foley.hear(100) and Foley.hear(100) > 0)
		expect.equal(Foley.hear(Foley.HEAR_RANGE), 0)
		expect.equal(Foley.hear(Foley.HEAR_RANGE * 4), 0)
	end)

	t.test("only the loudest few of the others get a voice", function()
		local picked = Foley.pick({
			{ key = "a", loudness = 0.2 }, { key = "b", loudness = 0.9 }, { key = "c", loudness = 0 },
			{ key = "d", loudness = 0.5 }, { key = "e", loudness = 0.4 },
		}, 2)
		expect.equal(#picked, 2)
		expect.equal(picked[1], "b")
		expect.equal(picked[2], "d")
		expect.equal(#Foley.pick({ { key = "c", loudness = 0 } }, 3), 0) -- silence takes no voice
		expect.truthy(Foley.OTHER_LOOPS + Foley.OTHER_SHOTS <= 6)
	end)

	t.test("no more than twelve one-shots in any second", function()
		local limit = Foley.limiter(12, 1)
		local allowed = 0
		for i = 0, 59 do -- sixty asked for in one second
			if limit:allow(i / 60) then
				allowed += 1
			end
		end
		expect.equal(allowed, 12)
		expect.truthy(limit:allow(1.05)) -- the next second has room again
		local steady = Foley.limiter(12, 1)
		for i = 0, 29 do -- footsteps a few times a second are never cut
			expect.truthy(steady:allow(i * 0.25))
		end
	end)
end
