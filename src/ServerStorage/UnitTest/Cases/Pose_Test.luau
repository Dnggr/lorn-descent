-- Tests for ReplicatedStorage.Movement.Pose: how the body holds itself in each kind of movement.
-- A joint's turn is read by what it does to a limb hanging straight down (an arm or a leg at rest).
return function(t)
	local Pose = require(game:GetService("ReplicatedStorage").Movement.Pose)
	local expect = t.expect
	local DOWN = Vector3.new(0, -1, 0)
	local FORWARD = Vector3.new(0, 0, -1)

	local function limb(pose, joint: string): Vector3
		return (pose[joint] or CFrame.identity):VectorToWorldSpace(DOWN)
	end
	local function turn(pose, joint: string): number
		local _, angle = (pose[joint] or CFrame.identity):ToAxisAngle()
		return angle
	end
	local function of(input)
		local full = { state = "Ground", speed = 0, phase = 0, low = false, rise = 0, wall = 0, aim = nil }
		for key, value in input do
			full[key] = value
		end
		return Pose.of(full)
	end

	t.test("standing still, nothing is turned far", function()
		local pose = of({})
		for _, joint in Pose.JOINTS do
			expect.truthy(turn(pose, joint) < 0.3)
		end
	end)

	t.test("running, an arm swings with the leg across from it and against its own side", function()
		local pose = of({ speed = 32, phase = math.pi / 2 })
		local rightArm, leftArm = limb(pose, "RightShoulder"):Dot(FORWARD), limb(pose, "LeftShoulder"):Dot(FORWARD)
		local rightLeg, leftLeg = limb(pose, "RightHip"):Dot(FORWARD), limb(pose, "LeftHip"):Dot(FORWARD)
		expect.truthy(rightLeg > 0.3 and leftLeg < -0.3)
		expect.truthy(rightArm < leftArm)
		expect.truthy(leftArm > 0.2)
		-- half a stride later it is the other way round
		local later = of({ speed = 32, phase = math.pi * 1.5 })
		expect.truthy(limb(later, "RightHip"):Dot(FORWARD) < -0.3)
	end)

	t.test("a slow walk swings less than a sprint", function()
		local walk, sprint = of({ speed = 8, phase = math.pi / 2 }), of({ speed = 32, phase = math.pi / 2 })
		expect.truthy(turn(walk, "RightHip") < turn(sprint, "RightHip"))
		expect.truthy(turn(walk, "RightHip") > 0.05)
	end)

	t.test("sliding, the legs go out in front and the body leans back", function()
		local pose = of({ state = "Slide", low = true, speed = 40 })
		expect.truthy(limb(pose, "RightHip"):Dot(FORWARD) > 0.7)
		expect.truthy(limb(pose, "LeftHip"):Dot(FORWARD) > 0.5)
		local top = pose.Waist:VectorToWorldSpace(Vector3.yAxis)
		expect.truthy(top:Dot(FORWARD) < -0.15)
	end)

	t.test("in the air the arms come away from the body, more when falling", function()
		local rising, falling = of({ state = "Air", rise = 20 }), of({ state = "Air", rise = -60 })
		expect.truthy(limb(rising, "RightShoulder").X > 0.2)
		expect.truthy(limb(rising, "LeftShoulder").X < -0.2)
		expect.truthy(limb(falling, "RightShoulder").X > limb(rising, "RightShoulder").X)
	end)

	t.test("with the hook out, the right forearm lies along the rope and the elbow hangs below it", function()
		for _, aim in { Vector3.new(0.3, 0.8, -0.5).Unit, Vector3.new(-0.4, 0.1, -0.9).Unit, Vector3.new(0, -0.3, -0.95).Unit } do
			local pose = of({ state = "Air", aim = aim })
			local upper = limb(pose, "RightShoulder")
			local forearm = (pose.RightShoulder * pose.RightElbow):VectorToWorldSpace(DOWN)
			expect.truthy(forearm:Dot(aim) > 0.97)
			-- held straight out, the arm would fill the edge of the player's own view
			expect.truthy(upper.Y < aim.Y - 0.15)
			expect.truthy(upper:Dot(aim) < 0.95)
			expect.truthy(limb(pose, "LeftShoulder"):Dot(aim) < 0.9)
		end
	end)

	t.test("on a wall, the arm on the wall's side reaches for it", function()
		local right, left = of({ state = "WallRun", wall = 1, speed = 30 }), of({ state = "WallRun", wall = -1, speed = 30 })
		expect.truthy(limb(right, "RightShoulder").X > 0.6)
		expect.truthy(limb(left, "LeftShoulder").X < -0.6)
	end)

	t.test("climbing a ledge, both arms are up", function()
		local pose = of({ state = "Mantle" })
		expect.truthy(limb(pose, "RightShoulder").Y > 0.5)
		expect.truthy(limb(pose, "LeftShoulder").Y > 0.5)
	end)

	t.test("blend: all of one, all of the other, and halfway between", function()
		local a, b = of({}), of({ state = "Mantle" })
		expect.near(limb(Pose.blend(a, b, 0), "RightShoulder"):Dot(limb(a, "RightShoulder")), 1, 1e-4)
		expect.near(limb(Pose.blend(a, b, 1), "RightShoulder"):Dot(limb(b, "RightShoulder")), 1, 1e-4)
		local half = limb(Pose.blend(a, b, 0.5), "RightShoulder")
		expect.truthy(half:Dot(limb(a, "RightShoulder")) < 0.99 and half:Dot(limb(b, "RightShoulder")) < 0.99)
	end)

	t.test("every pose names only joints the body has", function()
		local known = {}
		for _, joint in Pose.JOINTS do
			known[joint] = true
		end
		for _, state in { "Ground", "Air", "Slide", "WallRun", "Mantle", "Dead" } do
			for joint in of({ state = state, speed = 20, phase = 1, aim = FORWARD }) do
				expect.truthy(known[joint])
			end
		end
	end)
end
