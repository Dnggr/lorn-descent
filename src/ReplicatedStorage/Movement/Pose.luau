-- How the body holds itself in each kind of movement. Pure: the same input gives the same pose, on any client,
-- so every player can work out everyone else's body from a few numbers.
-- A pose is a table of joint name -> CFrame, the turn of that joint away from standing straight.
-- Turns: about X, a limb hanging down swings forward (a torso leans back); about Z, it swings out to the right.
local Pose = {}

Pose.JOINTS = {
	"Waist", "Neck", "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "RightHip", "LeftHip", "RightKnee", "LeftKnee",
}

local DOWN = Vector3.new(0, -1, 0)
local function rx(angle: number): CFrame
	return CFrame.Angles(angle, 0, 0)
end
local function rz(angle: number): CFrame
	return CFrame.Angles(0, 0, angle)
end

-- The swing of a stride: arms against legs, a knee bending as its leg comes back.
local function stride(pose, phase: number, amount: number)
	local swing = math.sin(phase)
	pose.RightHip, pose.LeftHip = rx(swing * 0.9 * amount), rx(-swing * 0.9 * amount)
	pose.RightKnee = rx(-(0.25 + 0.75 * math.max(-swing, 0)) * amount)
	pose.LeftKnee = rx(-(0.25 + 0.75 * math.max(swing, 0)) * amount)
	pose.RightShoulder, pose.LeftShoulder = rx(-swing * 0.8 * amount), rx(swing * 0.8 * amount)
	pose.RightElbow, pose.LeftElbow = rx(0.1 + 0.9 * amount), rx(0.1 + 0.9 * amount)
	pose.Waist = rx(-0.14 * amount)
end

-- input: state ("Ground", "Air", "Slide", "WallRun", "Mantle", "Dead"), speed in studs a second, phase of the stride
-- in radians, low (crouched), rise (speed upward), wall (1 if a wall is on the right, -1 on the left, else 0), and
-- aim: the way to the hook from the right shoulder, in the body's own space, while the hook is out.
function Pose.of(input): { [string]: CFrame }
	local pose = {}
	local state = input.state
	if state == "Dead" then
		return pose
	end
	if state == "Slide" or (state == "Ground" and input.low) then
		pose.Waist = rx(0.45)
		pose.Neck = rx(-0.3)
		pose.RightHip, pose.LeftHip = rx(1.35), rx(0.95)
		pose.RightKnee, pose.LeftKnee = rx(-0.15), rx(-0.9)
		pose.RightShoulder, pose.LeftShoulder = rx(-0.5) * rz(0.45), rx(-0.7) * rz(-0.3)
		pose.RightElbow, pose.LeftElbow = rx(0.5), rx(0.3)
	elseif state == "Ground" then
		stride(pose, input.phase, math.clamp(input.speed / 30, 0, 1))
	elseif state == "WallRun" then
		stride(pose, input.phase, 0.8)
		if input.wall > 0 then
			pose.RightShoulder, pose.RightElbow = rz(1.3), rx(0.2)
			pose.Waist = rz(-0.18)
		elseif input.wall < 0 then
			pose.LeftShoulder, pose.LeftElbow = rz(-1.3), rx(0.2)
			pose.Waist = rz(0.18)
		end
	elseif state == "Mantle" then
		pose.RightShoulder, pose.LeftShoulder = rx(2.7), rx(2.7)
		pose.RightElbow, pose.LeftElbow = rx(0.5), rx(0.5)
		pose.RightHip, pose.RightKnee = rx(0.9), rx(-1.1)
		pose.LeftKnee = rx(-0.3)
	else -- Air
		local fall = math.clamp(-input.rise / 60, 0, 1)
		local out = 0.45 + 0.7 * fall
		pose.RightShoulder, pose.LeftShoulder = rx(0.2) * rz(out), rx(0.2) * rz(-out)
		pose.RightElbow, pose.LeftElbow = rx(0.4), rx(0.4)
		pose.RightHip, pose.LeftHip = rx(0.55 - 0.35 * fall), rx(0.1 + 0.2 * fall)
		pose.RightKnee, pose.LeftKnee = rx(-0.95 + 0.5 * fall), rx(-0.45)
		pose.Waist = rx(-0.1 + 0.2 * fall)
	end
	if input.aim then
		-- The launcher is on the right forearm: the forearm lies along the rope, and the elbow hangs below it,
		-- so in the player's own view the arm comes up from the corner and does not fill the edge
		local upper = (input.aim + DOWN * 0.5 + Vector3.new(-0.2, 0, -0.2)).Unit
		pose.RightShoulder = CFrame.fromRotationBetweenVectors(DOWN, upper)
		pose.RightElbow = CFrame.fromRotationBetweenVectors(DOWN, pose.RightShoulder:VectorToObjectSpace(input.aim))
		if state == "Air" then
			pose.RightHip, pose.LeftHip = rx(-0.15), rx(0.25)
			pose.RightKnee, pose.LeftKnee = rx(-0.4), rx(-0.7)
		end
	end
	return pose
end

function Pose.blend(a: { [string]: CFrame }, b: { [string]: CFrame }, alpha: number): { [string]: CFrame }
	local pose = {}
	for _, joint in Pose.JOINTS do
		pose[joint] = (a[joint] or CFrame.identity):Lerp(b[joint] or CFrame.identity, alpha)
	end
	return pose
end

return Pose
