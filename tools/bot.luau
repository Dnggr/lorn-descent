-- Plays every hop and warren of halls 2 to 12 with the real movement controller and reports which ones it lands.
-- 1. In Edit mode, copy this file into a ModuleScript called ReplicatedStorage.DevBot (serve.py offers it at /bot).
-- 2. On the server during Play:  workspace:SetAttribute("Hops", game.ServerStorage.RouteHops.Value)
-- 3. On the client:  require(game.ReplicatedStorage.DevBot)   Delete DevBot afterwards. Results collect in shared.bot.log; shared.bot.done turns true at the end.
-- Set shared.only = { [12] = true } first to replay chosen hops.
-- shared.bot.seconds adds up the time of landed hops per hall, for the length of each chapter.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
player:SetAttribute("Menu", false) -- past the main menu
local character = player.Character
local root = character.HumanoidRootPart
local Controller = require(ReplicatedStorage.Movement.Controller)

-- Take over from the player's own controller
player.PlayerScripts.MovementClient.Enabled = false
pcall(function() RunService:UnbindFromRenderStep("MovementCamera") end)
for _, child in root:GetChildren() do
	if child:IsA("AlignOrientation") or child:IsA("VectorForce") or child.Name == "MoveAttachment" then child:Destroy() end
end
if character:FindFirstChild("BodyCollider") then character.BodyCollider:Destroy() end

local held, signals, actions = { Sprint = true }, {}, {}
for _, name in { "Jump", "Sprint", "Slide", "Grapple", "ReelIn", "ReelOut" } do
	local pressed, released = Instance.new("BindableEvent"), Instance.new("BindableEvent")
	signals[name] = pressed
	actions[name] = { Pressed = pressed.Event, Released = released.Event, GetState = function() return held[name] == true end }
end
local controller = Controller.new(character, actions)
local move = { MoveDirection = Vector3.zero }
controller.humanoid = move

local function vec(list): Vector3 return Vector3.new(list[1], list[2], list[3]) end
local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end
local look = Vector3.zAxis
local think = nil
local connection = RunService.PreSimulation:Connect(function(dt)
	if root.Anchored then return end
	if think then think(dt) end
	workspace.CurrentCamera.CFrame = CFrame.lookAlong(root.Position + Vector3.yAxis * 2, look)
	controller:step(dt)
end)

local function jump() controller.jumpPressedAt = controller.time end
local function steer(target: Vector3, stop: number?)
	local d = flat(target - root.Position)
	move.MoveDirection = if d.Magnitude < (stop or 1.5) then Vector3.zero else d.Unit
	if d.Magnitude > 0.1 then look = d.Unit end
end
local function fire(target: Vector3): boolean
	local eye = root.Position + Vector3.yAxis * 2
	look = (target - eye).Unit
	workspace.CurrentCamera.CFrame = CFrame.lookAlong(eye, look)
	controller:fireGrapple()
	return controller.rope ~= nil
end
local function grounded(): boolean return controller.state == "Ground" end
local function edgeAhead(dir: Vector3): boolean
	return not workspace:Raycast(root.Position + dir * 1.6, Vector3.yAxis * -6, controller.params)
end

-- Each brain is called every frame until the hop ends.
local function brainFor(hop)
	local from, to, deck = vec(hop.from), vec(hop.to), vec(hop.deck)
	local dir = flat(to - from).Unit
	local side = dir:Cross(Vector3.yAxis)
	local function along(): number return flat(root.Position - from):Dot(dir) end
	local length = flat(to - from).Magnitude
	local landing = to + flat(deck - to).Unit * math.min(hop.len / 2, 8)
	local stage = 1

	if hop.kind == "jump" or hop.kind == "pillars" or hop.kind == "ledges" then
		local targets = {}
		for _, pad in hop.pads or {} do table.insert(targets, vec(pad)) end
		table.insert(targets, landing)
		return function()
			local target = targets[stage]
			if grounded() and stage < #targets and flat(root.Position - target):Dot(dir) > -5 and root.Position.Y < target.Y + 4.5 then
				stage += 1
				target = targets[stage]
			end
			steer(target)
			-- Ledges are close together and far down: run off them, don't jump
			if hop.kind ~= "ledges" and grounded() and edgeAhead(flat(target - root.Position).Unit) then jump() end
		end
	elseif hop.kind == "swing" or hop.kind == "swings" then
		return function()
			local anchor = hop.anchors[stage] and vec(hop.anchors[stage])
			steer(landing)
			if grounded() then
				if along() < 5 and edgeAhead(dir) then jump() end
			elseif anchor and not controller.rope then
				if controller.velocity.Y < 25 then fire(anchor) end
			elseif anchor and controller.rope.length then
				local past = flat(root.Position - anchor):Dot(dir)
				if past > 14 and (controller.velocity.Y > 20 or past > 21) then
					stage += 1
					-- The last swing of a chain arrives fast enough without the extra jump
					if hop.kind == "swings" and stage > #hop.anchors then controller:releaseGrapple() else jump() end
				end
			end
		end
	elseif hop.kind == "abseil" then
		local anchor = vec(hop.anchors[1])
		return function()
			if stage == 1 then
				if fire(anchor) then stage = 2 end
			elseif stage == 2 then
				steer(from + dir * 9)
				held.ReelOut = root.Position.Y < from.Y + 1
				if root.Position.Y - to.Y < 7 then
					held.ReelOut = false
					controller:releaseGrapple()
					stage = 3
				end
			else
				steer(landing)
			end
		end
	elseif hop.kind == "wire" then
		local a, b = vec(hop.wire[1]), vec(hop.wire[2])
		return function()
			if stage == 1 then
				steer(landing)
				if along() > -3 then
					move.MoveDirection = Vector3.zero
					if fire(a:Lerp(b, 0.16)) then stage = 2 end
				end
			elseif stage == 2 then
				steer(landing)
				if along() > length - 1 then
					controller:releaseGrapple()
					stage = 3
				end
			else
				steer(landing)
			end
		end
	elseif hop.kind == "wallRun" then
		return function()
			local plate = hop.plates[stage] and vec(hop.plates[stage])
			if not plate then
				steer(landing)
				return
			end
			local lateral = (plate - from):Dot(side)
			local face = if lateral > 0 then lateral - 2.6 else lateral + 2.6
			local here = (root.Position - from):Dot(side)
			move.MoveDirection = (dir + side * math.clamp((face - here) * 0.25, -0.5, 0.5)).Unit
			look = dir
			local stop = (plate - from):Dot(dir) + 22
			if grounded() then
				if along() < 5 and edgeAhead(dir) then jump() end
			elseif controller.state == "WallRun" and along() > stop - 4 then
				stage += 1
				jump()
			end
		end
	elseif hop.kind == "warren" then
		return function()
			local target = if hop.points[stage] then vec(hop.points[stage]) else landing
			if hop.points[stage] and flat(target - root.Position).Magnitude < 2.2 then
				stage += 1
			end
			held.Slide = stage > 1 and hop.crawls[stage - 1] == true
			steer(target, 0.5)
		end
	end
	return nil
end

local hops = HttpService:JSONDecode(workspace:GetAttribute("Hops"))
local bot = { log = {}, done = false, count = #hops, seconds = {} }
shared.bot = bot
bot.finish = function() connection:Disconnect() end

local function attempt(hop): (boolean, string, number?)
	local from, to = vec(hop.from), vec(hop.to)
	local dir = flat(to - from).Unit
	local start = vec(hop.start) + Vector3.yAxis * 3.1
	think = nil
	move.MoveDirection = Vector3.zero
	held.ReelOut, held.Slide = false, false
	controller:teleport(start)
	root.Anchored = true
	-- Asked for in its own thread: deep in the map the request has been seen never to come back
	task.spawn(pcall, player.RequestStreamAroundAsync, player, to, 5)
	local waited = 0
	while waited < 6 and not (workspace:Raycast(start, Vector3.yAxis * -8, controller.params)
		and workspace:Raycast(to + dir * 4 + Vector3.yAxis * 4, Vector3.yAxis * -8, controller.params)) do
		waited += task.wait()
	end
	root.Anchored = false
	controller:teleport(start)
	task.wait(0.35)
	think = brainFor(hop)
	local began, low, top = os.clock(), math.huge, 0
	local health = 100
	while os.clock() - began < (if hop.kind == "warren" then 120 else 16) do
		task.wait()
		health = math.min(health, controller.health)
		top = math.max(top, flat(root.Position - from):Dot(dir))
		local past = flat(root.Position - to):Dot(dir)
		if controller.state == "Ground" and past > -0.5 and math.abs(root.Position.Y - 3 - to.Y) < 2.5 then
			return true, string.format("%.1fs health %d grip %d", os.clock() - began, health, controller.stamina), os.clock() - began
		end
		if root.Position.Y < to.Y - 14 or controller.state == "Dead" then
			break
		end
	end
	local p = root.Position
	return false, string.format("ended %s at along %.0f/%.0f up %.0f (deck %.0f) furthest %.0f health %d", controller.state,
		flat(p - from):Dot(dir), flat(to - from).Magnitude, p.Y - from.Y, to.Y - from.Y, top, health)
end

task.spawn(function()
	for i, hop in hops do
		if shared.only and not shared.only[i] then continue end
		local ok, why, seconds
		for try = 1, 2 do
			ok, why, seconds = attempt(hop)
			if ok then break end
		end
		if ok and hop.hall then
			bot.seconds[hop.hall] = (bot.seconds[hop.hall] or 0) + seconds
		end
		table.insert(bot.log, string.format("%02d %s %s %s: %s", i, ok and "ok  " or "FAIL", hop.place, hop.kind, why))
	end
	think = nil
	move.MoveDirection = Vector3.zero
	bot.done = true
end)
return "bot started on " .. #hops .. " hops"
