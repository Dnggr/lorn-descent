-- Tests for ReplicatedStorage.World.Markers: what a marker over another player says, where it sits, how much it shows.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local Markers = require(World.Markers)
	local expect = t.expect
	local SIZE = Vector2.new(1000, 600)

	t.test("a marker says who and how far, in the readout's metres", function()
		expect.equal(Markers.label("Ash", 100), "Ash · 28 m") -- 0.28 m a stud, as the depth readout
		expect.equal(Markers.label("Ash", 8000), "Ash · 2 240 m")
		expect.equal(Markers.label("Ash", 0.5), "Ash · 0 m")
	end)

	t.test("a player straight ahead sits in the middle of the screen", function()
		local at, edge = Markers.place(Vector3.new(0, 0, -50), 70, SIZE, 30)
		expect.near(at.X, 500, 1e-3)
		expect.near(at.Y, 300, 1e-3)
		expect.equal(edge, false)
	end)

	t.test("up and to the right is up and to the right on the screen", function()
		local at, edge = Markers.place(Vector3.new(10, 10, -50), 70, SIZE, 30)
		expect.truthy(at.X > 500 and at.Y < 300)
		expect.equal(edge, false)
		-- the same projection as a camera: half the height at the edge of the field of view
		local top = Markers.place(Vector3.new(0, math.tan(math.rad(35)) * 50, -50), 70, SIZE, 0)
		expect.near(top.Y, 0, 1e-3)
	end)

	t.test("off the side of the screen, the marker is held at the edge on that side", function()
		local at, edge = Markers.place(Vector3.new(400, 0, -50), 70, SIZE, 30)
		expect.equal(edge, true)
		expect.near(at.X, SIZE.X - 30, 1e-3)
		expect.near(at.Y, 300, 1e-3)
	end)

	t.test("behind the camera, the marker goes to the edge it would turn towards", function()
		local right, edge = Markers.place(Vector3.new(5, 0, 40), 70, SIZE, 30)
		expect.equal(edge, true)
		expect.near(right.X, SIZE.X - 30, 1e-3) -- behind and to the right: turn right
		local below = Markers.place(Vector3.new(0, -5, 40), 70, SIZE, 30)
		expect.near(below.Y, SIZE.Y - 30, 1e-3)
		local dead = Markers.place(Vector3.new(0, 0, 40), 70, SIZE, 30) -- right behind: the bottom, not nowhere
		expect.near(dead.Y, SIZE.Y - 30, 1e-3)
	end)

	t.test("held at the bottom, a marker keeps clear of the HUD's lines there", function()
		local below = Markers.place(Vector3.new(0, -5, 40), 70, SIZE, { left = 30, right = 30, top = 30, bottom = 110 })
		expect.near(below.Y, SIZE.Y - 110, 1e-3)
		local above = Markers.place(Vector3.new(0, 5, 40), 70, SIZE, { left = 30, right = 30, top = 30, bottom = 110 })
		expect.near(above.Y, 30, 1e-3)
		-- in view, low on the screen, but over those lines: held above them
		local low, edge = Markers.place(Vector3.new(0, -25, -50), 70, SIZE, { left = 30, right = 30, top = 30, bottom = 110 })
		expect.equal(edge, true)
		expect.near(low.Y, SIZE.Y - 110, 1e-3)
	end)

	t.test("on a touch screen the right edge keeps clear of the buttons there", function()
		local right = Markers.place(Vector3.new(400, 0, -50), 70, SIZE, { left = 90, right = 200, top = 36, bottom = 112 })
		expect.near(right.X, SIZE.X - 200, 1e-3)
		local left = Markers.place(Vector3.new(-400, 0, -50), 70, SIZE, { left = 90, right = 200, top = 36, bottom = 112 })
		expect.near(left.X, 90, 1e-3)
	end)

	t.test("markers that would land on one another at the edge are stacked towards the middle", function()
		local spots = Markers.spread({
			{ at = Vector2.new(500, 490), edge = true },
			{ at = Vector2.new(505, 490), edge = true },
			{ at = Vector2.new(900, 490), edge = true }, -- far enough along: left alone
			{ at = Vector2.new(510, 480), edge = false }, -- in view: drawn where it is
		}, 18, 160, 600)
		expect.equal(spots[1], Vector2.new(500, 490))
		expect.equal(spots[2], Vector2.new(505, 472))
		expect.equal(spots[3], Vector2.new(900, 490))
		expect.equal(spots[4], Vector2.new(510, 480))
	end)

	t.test("a near player in plain view has no marker; far, hidden or off screen they do", function()
		expect.equal(Markers.shown(20, false, false), 0)
		expect.equal(Markers.shown(90, false, false), 1)
		expect.equal(Markers.shown(20, true, false), 1) -- behind something
		expect.equal(Markers.shown(20, false, true), 1) -- off screen, at the edge
		local between = Markers.shown(50, false, false)
		expect.truthy(between > 0 and between < 1) -- fades in, does not pop
	end)
end
