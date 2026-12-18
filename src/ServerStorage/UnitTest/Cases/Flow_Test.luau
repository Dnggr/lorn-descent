-- Tests for ReplicatedStorage.Movement.Flow: moves linked without standing still or walking.
return function(t)
	local Flow = require(game:GetService("ReplicatedStorage").Movement.Flow)
	local expect = t.expect

	t.test("the moves that link, and the ones that do not", function()
		expect.equal(Flow.linkOf("Hook", 0), "hook")
		expect.equal(Flow.linkOf("Wire", 0), "wire")
		expect.equal(Flow.linkOf("WallRun", 30), "wall-run")
		expect.equal(Flow.linkOf("Slide", 30), "slide")
		expect.equal(Flow.linkOf("Mantle", 10), "mantle")
		-- letting go is a fling only at speed; a rope that catches is a link only after a long drop
		expect.equal(Flow.linkOf("Slack", Flow.FLING + 1), "fling")
		expect.equal(Flow.linkOf("Slack", Flow.FLING - 1), nil)
		expect.equal(Flow.linkOf("Taut", Flow.CATCH + 1), "catch")
		expect.equal(Flow.linkOf("Taut", Flow.CATCH - 1), nil)
		expect.equal(Flow.linkOf("Jump", 40), nil)
		expect.equal(Flow.linkOf("Fire", 40), nil) -- a miss is not a move
	end)

	t.test("links count up, and the longest is kept", function()
		local chain = Flow.new()
		expect.equal(Flow.link(chain, "hook"), 1)
		Flow.step(chain, 0.5, "Air", 40)
		expect.equal(Flow.link(chain, "fling"), 2)
		Flow.step(chain, 0.5, "Air", 40)
		expect.equal(Flow.link(chain, "wall-run"), 3)
		expect.equal(chain.longest, 3)
	end)

	t.test("the same move twice in a breath is one link", function()
		-- a rope reeled out catches over and over; a slide can stop and start on a bump
		local chain = Flow.new()
		Flow.link(chain, "catch")
		Flow.step(chain, Flow.APART * 0.5, "Air", 40)
		expect.equal(Flow.link(chain, "catch"), nil)
		expect.equal(chain.count, 1)
		Flow.step(chain, Flow.APART, "Air", 40)
		expect.equal(Flow.link(chain, "catch"), 2)
	end)

	t.test("standing still or walking ends the chain; running on does not", function()
		local chain = Flow.new()
		Flow.link(chain, "hook")
		Flow.link(chain, "slide")
		for _ = 1, 20 do
			expect.equal(Flow.step(chain, 0.1, "Ground", 28), nil) -- sprinting between moves keeps it
		end
		expect.equal(Flow.step(chain, Flow.STILL * 0.6, "Ground", 10), nil)
		expect.equal(Flow.step(chain, Flow.STILL * 0.6, "Ground", 10), 2) -- walked too long: over, and it was 2 long
		expect.equal(chain.count, 0)
		expect.equal(chain.longest, 2)
		expect.equal(Flow.step(chain, 5, "Ground", 0), nil) -- nothing to end
	end)

	t.test("a fall ends the chain, and so does too long without a link", function()
		local chain = Flow.new()
		Flow.link(chain, "hook")
		expect.equal(Flow.step(chain, 0.1, "Dead", 0), 1)
		Flow.link(chain, "hook")
		Flow.step(chain, 0.1, "Air", 10)
		Flow.link(chain, "wire")
		expect.equal(Flow.step(chain, Flow.GAP + 0.1, "Air", 60), 2)
	end)

	t.test("the count shows from the third link, and each link sounds a little higher", function()
		expect.falsy(Flow.shown(2))
		expect.truthy(Flow.shown(Flow.SHOW_AT))
		expect.truthy(Flow.pitch(2) > Flow.pitch(1))
		expect.truthy(Flow.pitch(1) >= 1)
		expect.equal(Flow.pitch(200), Flow.pitch(Flow.HIGHEST)) -- it stops rising, so it never squeals
		expect.truthy(Flow.pitch(Flow.HIGHEST) <= 2)
	end)

	t.test("a new descent forgets the longest", function()
		local chain = Flow.new()
		Flow.link(chain, "hook")
		Flow.step(chain, 0.1, "Dead", 0)
		Flow.reset(chain)
		expect.equal(chain.longest, 0)
		expect.equal(chain.count, 0)
	end)
end
