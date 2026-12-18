-- First-person movement state machine. Client only: the player owns their character's physics.
-- States: Ground, Air, Slide, WallRun, Mantle, Dead. The rope works alongside Ground and Air.
local UserInputService = game:GetService("UserInputService")

local C = require(script.Parent.Config)
local Controls = require(script.Parent.Controls)
local Motion = require(script.Parent.Motion)

local UP = Vector3.yAxis
local CROUCH_SPEED = 8
local INPUT = {
	[Enum.PreferredInput.Touch] = "Touch",
	[Enum.PreferredInput.Gamepad] = "Gamepad",
}

local Controller = {}
Controller.__index = Controller

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function unit(v: Vector3): Vector3
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.zero
end

-- controls: how the player runs and holds the hook (Movement/Controls); the game's default when not given.
-- It is shared, not copied, so a change made in the menu reaches the controller at once.
function Controller.new(character: Model, actions, controls)
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	-- Wires are not solid, so the hook uses its own filter.
	local hookParams = RaycastParams.new()
	hookParams.FilterType = Enum.RaycastFilterType.Exclude
	hookParams.FilterDescendantsInstances = { character }
	local hookOverlap = OverlapParams.new()
	hookOverlap.FilterType = Enum.RaycastFilterType.Exclude
	hookOverlap.FilterDescendantsInstances = { character }
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { character }
	overlap.RespectCanCollide = true

	local self = setmetatable({
		character = character,
		root = root,
		humanoid = humanoid,
		actions = actions,
		controls = controls or Controls.new(),
		params = params,
		hookParams = hookParams,
		hookOverlap = hookOverlap,
		muzzle = nil, -- where the rope leaves from, if the body wears a launcher
		holds = nil, -- the holds in reach, as last looked up
		holdsAt = 0,
		holdsFrom = Vector3.zero,
		overlap = overlap,
		connections = {},
		time = 0,
		state = "Air",
		velocity = Vector3.zero,
		correction = Vector3.zero, -- position fixes added on top of momentum
		stamina = C.MaxStamina,
		health = 100,
		hover = C.HoverHeight,
		groundNormal = UP,
		lastGroundedAt = -10,
		jumpPressedAt = -10,
		noGroundUntil = 0,
		noWallUntil = 0,
		lastWallNormal = Vector3.zero,
		lastBoostAt = -10,
		lastHurtAt = -10,
		rope = nil,
		onDeath = nil,
		onLand = nil,
		onEvent = nil, -- called with "Fire", "Hook", "Tear", "Jump", "Mantle", "Slack", or "Taut" and the speed the catch took away
	}, Controller)

	-- The Humanoid only supplies input direction and health; it must not move the body.
	for _, state in Enum.HumanoidStateType:GetEnumItems() do
		if state ~= Enum.HumanoidStateType.Physics and state ~= Enum.HumanoidStateType.None
			and state ~= Enum.HumanoidStateType.Dead then
			humanoid:SetStateEnabled(state, false)
		end
	end
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	humanoid.AutoRotate = false

	local attachment = Instance.new("Attachment")
	attachment.Name = "MoveAttachment"
	attachment.Parent = root

	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.MaxTorque = math.huge
	align.Responsiveness = 200
	align.Parent = root
	self.align = align

	-- Cancels engine gravity; Motion applies its own.
	local lift = Instance.new("VectorForce")
	lift.Attachment0 = attachment
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.ApplyAtCenterOfMass = true
	lift.Parent = root
	self.lift = lift

	local body = Instance.new("Part")
	body.Name = "BodyCollider"
	body.Shape = Enum.PartType.Cylinder
	body.Transparency = 1
	body.Massless = true
	body.CanQuery = false
	body.CanTouch = false
	body.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 1)
	local weld = Instance.new("Weld")
	weld.Part0 = root
	weld.Part1 = body
	weld.Parent = body
	body.Parent = character
	self.body = body
	self.weld = weld
	self:setPosture(false)

	table.insert(self.connections, actions.Jump.Pressed:Connect(function()
		self.jumpPressedAt = self.time
	end))
	table.insert(self.connections, UserInputService.JumpRequest:Connect(function()
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			self.jumpPressedAt = self.time
		end
	end))
	table.insert(self.connections, actions.Sprint.Pressed:Connect(function()
		Controls.sprintPressed(self.controls) -- a tap switches run and walk, in that mode
	end))
	-- Taps: a slide runs its course, a let-out pays out a length (Movement/Controls)
	table.insert(self.connections, actions.Slide.Pressed:Connect(function()
		Controls.slidePressed(self.controls)
	end))
	table.insert(self.connections, actions.ReelOut.Pressed:Connect(function()
		Controls.reelOutPressed(self.controls, self.rope ~= nil and self.rope.length ~= nil)
	end))
	local function hook(event: string)
		local what = Controls.hookAction(self.controls, event, self.rope ~= nil)
		if what == "fire" then
			self:fireGrapple()
		elseif what == "release" then
			self:releaseGrapple()
		end
	end
	table.insert(self.connections, actions.Grapple.Pressed:Connect(function()
		hook("Pressed")
	end))
	table.insert(self.connections, actions.Grapple.Released:Connect(function()
		hook("Released")
	end))
	return self
end

function Controller:destroy()
	for _, connection in self.connections do
		connection:Disconnect()
	end
	self:releaseGrapple(true)
end

function Controller:emit(name: string, amount: number?)
	if self.onEvent then
		self.onEvent(name, amount)
	end
end

function Controller:held(name: string): boolean
	return self.actions[name]:GetState() == true
end

function Controller:setPosture(low: boolean)
	if self.low == low then
		return
	end
	self.low = low
	local bottom, top = -1.7, 2.3
	if low then
		bottom, top = -1, 0.9
	end
	self.hover = if low then C.SlideHoverHeight else C.HoverHeight
	self.body.Size = Vector3.new(top - bottom, 2.2, 2.2)
	self.weld.C0 = CFrame.new(0, (top + bottom) / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
end

function Controller:canStand(): boolean
	return workspace:Spherecast(self.root.Position, 0.9, UP * 2.8, self.params) == nil
end

function Controller:teleport(position: Vector3)
	self:releaseGrapple(true)
	Controls.jumped(self.controls) -- no tapped slide carries over
	self:setPosture(false)
	self.body.CanCollide = true
	self.character:PivotTo(CFrame.new(position) * self.root.CFrame.Rotation)
	self.velocity = Vector3.zero
	self.correction = Vector3.zero
	self.root.AssemblyLinearVelocity = Vector3.zero
	self.health = 100
	self.stamina = C.MaxStamina
	self.state = "Air"
end

function Controller:hurt(amount: number)
	if amount <= 0 or self.state == "Dead" then
		return
	end
	self.health -= amount
	self.lastHurtAt = self.time
	if self.health <= 0 then
		self.health = 0
		self:releaseGrapple(true)
		self.state = "Dead"
		if self.onDeath then
			task.spawn(self.onDeath)
		end
	end
end

-- Grapple ---------------------------------------------------------------------------------------

-- What the hook would hold right now: only parts marked Hook. Falls back to a fat cast so near misses still count.
-- What the hook would take: the hold looked at, or failing that the hold nearest the line of sight within
-- C.SnapAngle of it that nothing stands in front of. Returns Instance and Position, as a raycast does.
function Controller:aim(): { Instance: BasePart, Position: Vector3 }?
	local camera = workspace.CurrentCamera
	local origin, look = camera.CFrame.Position, camera.CFrame.LookVector
	local hit = workspace:Raycast(origin, look * C.GrappleRange, self.hookParams)
	if hit and hit.Instance:GetAttribute("Hook") then
		return hit
	end
	-- The holds in reach are looked up a few times a second, not every frame
	if not self.holds or self.time - self.holdsAt > 0.2 or (origin - self.holdsFrom).Magnitude > 6 then
		local holds = {}
		for _, part in workspace:GetPartBoundsInRadius(origin, C.GrappleRange + 12, self.hookOverlap) do
			if part:GetAttribute("Hook") then
				table.insert(holds, part)
			end
		end
		self.holds, self.holdsAt, self.holdsFrom = holds, self.time, origin
	end
	local points, parts = {}, {}
	for _, part in self.holds do
		if part.Parent then
			table.insert(points, Motion.nearestOnBox(part.CFrame, part.Size, origin, look))
			table.insert(parts, part)
		end
	end
	local cosine = math.cos(math.rad(C.SnapAngle))
	for _ = 1, 4 do -- the nearest may be behind a wall: then the next nearest
		local index = Motion.snap(origin, look, points, C.GrappleRange, cosine)
		if not index then
			return nil
		end
		local point, part = points[index], parts[index]
		local blocked = workspace:Raycast(origin, point - origin, self.hookParams)
		if not blocked or blocked.Instance == part or (blocked.Position - point).Magnitude < 1 then
			return { Instance = part, Position = point }
		end
		table.remove(points, index)
		table.remove(parts, index)
	end
	return nil
end

function Controller:fallingTooFast(): boolean
	return self.velocity.Y < -C.HookTearSpeed
end

function Controller:fireGrapple()
	if self.state == "Dead" or self.state == "Mantle" or self.rope or self.stamina < 5 then
		return
	end
	local hit = self:aim()
	if not hit then
		return
	end
	local hook = Instance.new("Part")
	hook.Name = "GrappleHook"
	hook.Size = Vector3.new(0.5, 0.5, 0.5)
	hook.Color = Color3.new(0.9, 0.9, 0.9)
	hook.Material = Enum.Material.Metal
	hook.Anchored = true
	hook.CanCollide = false
	hook.CanQuery = false
	hook.CanTouch = false
	-- The rope leaves the launcher on the forearm, where there is one
	local from = self.muzzle
	if not from then
		from = Instance.new("Attachment")
		from.Position = Vector3.new(0.9, 0.2, -0.8)
		from.Parent = self.root
	end
	hook.Position = from.WorldPosition
	local to = Instance.new("Attachment")
	to.Parent = hook
	local line = Instance.new("Beam")
	line.Attachment0 = from
	line.Attachment1 = to
	line.Width0 = 0.05
	line.Width1 = 0.09
	line.FaceCamera = true
	line.LightInfluence = 0
	line.Color = ColorSequence.new(Color3.new(0.85, 0.88, 0.9))
	line.Parent = hook
	hook.Parent = workspace

	self.rope = {
		part = hit.Instance,
		localPoint = hit.Instance.CFrame:PointToObjectSpace(hit.Position),
		hook = hook,
		from = from,
		firedAt = self.time,
		travel = (hit.Position - self.root.Position).Magnitude / C.HookSpeed,
		length = nil, -- set when the hook lands
		zip = hit.Instance:GetAttribute("ZipWire") == true,
		zipSpeed = 0,
		anchor = nil,
		taut = false,
	}
	self:emit("Fire")
end

-- quiet: let go without the snap of slack (a respawn, a death), not by the player's hand.
function Controller:releaseGrapple(quiet: boolean?)
	local rope = self.rope
	if not rope then
		return
	end
	self.rope = nil
	Controls.released(self.controls)
	rope.hook:Destroy()
	if rope.from ~= self.muzzle then
		rope.from:Destroy()
	end
	if rope.length and not quiet then
		self:emit("Slack")
	end
end

-- Moves the hook, then limits velocity to the rope.
function Controller:updateRope(dt: number)
	local rope = self.rope
	if not rope then
		return
	end
	if not rope.part:IsDescendantOf(workspace) then
		self:releaseGrapple()
		return
	end
	local anchor = rope.part.CFrame:PointToWorldSpace(rope.localPoint)
	if not rope.length then
		local alpha = if rope.travel > 0 then (self.time - rope.firedAt) / rope.travel else 1
		if alpha < 1 then
			rope.hook.Position = rope.from.WorldPosition:Lerp(anchor, alpha)
			return
		end
		if self:fallingTooFast() then
			self:releaseGrapple()
			self:emit("Tear")
			return
		end
		rope.length = math.clamp((self.root.Position - anchor).Magnitude, C.MinRope, C.MaxRope)
		rope.anchor = anchor
		if rope.zip then
			rope.zipSpeed = self.velocity:Dot(rope.part.CFrame.ZVector)
		end
		self:emit("Hook")
	end
	-- Rolls while the player hangs from it, even on the odd frame the rope goes slack mid-swing.
	if rope.zip and self.state == "Air" and (self.root.Position - anchor).Magnitude > rope.length * 0.85 then
		local wire = rope.part
		local offset, speed = Motion.zip(rope.localPoint.Z, rope.zipSpeed, -wire.CFrame.ZVector.Y, wire.Size.Z / 2, dt)
		rope.localPoint = Vector3.new(0, 0, offset)
		rope.zipSpeed = speed
		anchor = wire.CFrame:PointToWorldSpace(rope.localPoint)
	end
	-- Wires and Builders move the anchor, so the rope limits speed relative to it.
	local drift = (anchor - rope.anchor) / dt
	if drift.Magnitude > 150 then
		drift = Vector3.zero
	end
	rope.anchor = anchor
	rope.hook.Position = anchor

	local reel = Controls.reel(self.controls, self:held("ReelIn"), self:held("ReelOut"), dt)
	if reel < 0 and rope.length >= C.MaxRope then
		Controls.released(self.controls) -- all the rope there is is out
	end
	rope.reel = reel
	local before = self.velocity - drift
	local v, length, correction, taut =
		Motion.rope(self.root.Position, before, anchor, rope.length, reel, dt)
	rope.length = length
	if taut and not rope.taut then
		self:emit("Taut", (before - v).Magnitude) -- how much speed the catch took away
	end
	rope.taut = taut
	if taut and self.state == "Air" and (not rope.zip or reel > 0) then
		self.stamina = Motion.stamina(self.stamina, if reel > 0 then "Reel" else "Rope", dt)
		if self.stamina <= 0 then
			self:releaseGrapple()
		end
	end
	v += drift
	self.velocity = v
	self.correction += correction
	if self.state ~= "Air" and v.Y > 5 then
		self.state = "Air"
		self.noGroundUntil = self.time + 0.1
	end
end

-- Sensing ---------------------------------------------------------------------------------------

function Controller:senseGround(dt: number)
	if self.time < self.noGroundUntil then
		return nil
	end
	local origin = self.root.Position
	local onGround = self.state == "Ground" or self.state == "Slide"
	local reach = self.hover + (if onGround then C.GroundSnap else math.max(0, -self.velocity.Y * dt) + 0.1)
	local hit = workspace:Spherecast(origin, 0.9, UP * -reach, self.params)
	if not hit then
		return nil
	end
	local height = origin.Y - hit.Position.Y
	if height > reach then
		return nil
	end
	local probe = workspace:Raycast(hit.Position + UP * 0.5, UP * -1, self.params)
	local normal = if probe then probe.Normal else hit.Normal
	if normal.Y < C.MaxSlopeY then
		return nil
	end
	return height, normal
end

function Controller:wallAt(direction: Vector3, reach: number): RaycastResult?
	local hit = workspace:Raycast(self.root.Position, direction * reach, self.params)
	if hit and math.abs(hit.Normal.Y) < 0.35 then
		return hit
	end
	return nil
end

function Controller:tryMantle(look: Vector3, forward: number): boolean
	if forward < 0.3 or self.rope or self.velocity.Y > 25 then
		return false
	end
	local origin = self.root.Position
	if not workspace:Raycast(origin - UP * 0.5, look * C.MantleReach, self.params) then
		return false
	end
	for _, reach in { C.MantleReach * 0.6, C.MantleReach } do
		local top = origin + look * reach + UP * (C.MantleMaxHeight + 0.2)
		local ledge = workspace:Raycast(top, UP * -(C.MantleMaxHeight + 1.2), self.params)
		if ledge and ledge.Normal.Y > C.MaxSlopeY then
			local target = ledge.Position + look * 0.8 + UP * C.HoverHeight
			local climb = target.Y - origin.Y
			local pathClear = not workspace:Raycast(origin, UP * math.max(climb, 0.1), self.params)
			local room = #workspace:GetPartBoundsInBox(
				CFrame.new(target + UP * 0.1), Vector3.new(1.8, 4.4, 1.8), self.overlap) == 0
			if pathClear and room then
				self.state = "Mantle"
				self.body.CanCollide = false
				self.mantle = {
					from = origin,
					to = target,
					startedAt = self.time,
					exit = look * math.max(flat(self.velocity).Magnitude, 12),
				}
				self:emit("Mantle")
				return true
			end
		end
	end
	return false
end

-- States ----------------------------------------------------------------------------------------

function Controller:jump(velocity: Vector3)
	self.velocity = velocity
	Controls.jumped(self.controls)
	self.jumpPressedAt = -10
	self.lastGroundedAt = -10
	self.noGroundUntil = self.time + 0.15
	self.state = "Air"
	self:emit("Jump")
end

function Controller:stepGround(dt: number, wish: Vector3, height: number, normal: Vector3, wantsJump: boolean)
	local low = Controls.low(self.controls, self:held("Slide"), flat(self.velocity).Magnitude, normal.Y < C.SlideSlopeY, true)
		or (self.low and not self:canStand())
	self:setPosture(low)
	self.state = if low then "Slide" else "Ground"
	self.lastGroundedAt = self.time
	self.groundNormal = normal
	self.lastWallNormal = Vector3.zero
	self.stamina = Motion.stamina(self.stamina, "Rest", dt)

	local h = flat(self.velocity)
	-- A steep floor starts a slide even from a standstill
	if low and (h.Magnitude > C.SlideEndSpeed or normal.Y < C.SlideSlopeY) then
		if h.Magnitude > C.SlideMinSpeed and not self.sliding then
			self.sliding = true
			if self.time - self.lastBoostAt > C.SlideBoostCooldown then
				self.lastBoostAt = self.time
				h += h.Unit * C.SlideBoost
			end
		end
		local speed = h.Magnitude
		h += wish * 18 * dt
		h = unit(h) * speed
		h = Motion.slide(h, normal, dt)
	else
		self.sliding = false
		local stick = math.min(wish.Magnitude, 1)
		local top = if low then CROUCH_SPEED
			else Controls.top(self.controls, INPUT[UserInputService.PreferredInput] or "Keyboard", self:held("Sprint"), stick)
		h = Motion.ground(h, wish, top * stick, dt)
	end

	local slopeY = -(normal.X * h.X + normal.Z * h.Z) / normal.Y
	if wantsJump and (not low or self:canStand()) then
		self:setPosture(false)
		self.sliding = false
		self:jump(h + UP * (math.max(slopeY, 0) + C.JumpSpeed))
		return
	end
	self.velocity = h + UP * slopeY
	self.correction += UP * math.clamp((self.hover - height) * 18, -25, 40)
end

function Controller:stepAir(dt: number, wish: Vector3, look: Vector3, forward: number, wantsJump: boolean)
	self.sliding = false
	if self.low and self:canStand() then
		self:setPosture(false)
	end
	if wantsJump then
		if self.rope and self.rope.length then
			local v = self.velocity
			self:releaseGrapple()
			self:jump(v + UP * C.GrappleJumpBoost)
			return
		elseif self.time - self.lastGroundedAt < C.CoyoteTime then
			self:jump(flat(self.velocity) + UP * C.JumpSpeed)
			return
		end
	end
	if self:tryMantle(look, forward) or self:tryWallRun(wish) then
		return
	end
	self.velocity = Motion.air(self.velocity, wish, dt)
end

function Controller:tryWallRun(wish: Vector3): boolean
	if self.rope or self.time < self.noWallUntil then
		return false
	end
	local h = flat(self.velocity)
	if h.Magnitude < C.WallRunMinSpeed or wish:Dot(h.Unit) < 0.3 then
		return false
	end
	local side = h.Unit:Cross(UP)
	for _, direction in { side, -side } do
		local hit = self:wallAt(direction, C.WallReach)
		if hit and hit.Normal:Dot(self.lastWallNormal) < 0.9 and not hit.Instance:GetAttribute("NoWallRun") then
			self.state = "WallRun"
			self.wallNormal = hit.Normal
			self.lastWallNormal = hit.Normal
			self.wallUntil = self.time + C.WallRunTime
			self.velocity = Vector3.new(h.X, math.max(self.velocity.Y * 0.3, -8), h.Z)
			return true
		end
	end
	return false
end

function Controller:stepWallRun(dt: number, wish: Vector3, look: Vector3, forward: number, wantsJump: boolean)
	local hit = self:wallAt(-self.wallNormal, C.WallReach * 1.4)
	local h = flat(self.velocity)
	if wantsJump then
		self.noWallUntil = self.time + C.WallRunCooldown
		self:jump(Motion.wallJump(self.velocity, self.wallNormal))
		return
	end
	if not hit or self.time > self.wallUntil or self.rope or h.Magnitude < 5 or wish:Dot(unit(h)) < 0.1 then
		self.noWallUntil = self.time + C.WallRunCooldown
		self.state = "Air"
		return
	end
	if self:tryMantle(look, forward) then
		return
	end
	self.wallNormal = hit.Normal
	self.lastWallNormal = hit.Normal
	self.velocity = Motion.wallRun(self.velocity, hit.Normal, dt)
	self.correction += hit.Normal * math.clamp((1.5 - hit.Distance) * 10, -15, 15)
end

function Controller:stepMantle(dt: number)
	local m = self.mantle
	local alpha = math.min((self.time - m.startedAt) / C.MantleTime, 1)
	if alpha >= 1 then
		self.body.CanCollide = true
		self.state = "Ground"
		self.velocity = m.exit
		return
	end
	-- Up first, then over the edge.
	local rise = math.min(alpha / 0.65, 1)
	local over = math.clamp((alpha - 0.45) / 0.55, 0, 1)
	local goal = Vector3.new(
		m.from.X + (m.to.X - m.from.X) * over,
		m.from.Y + (m.to.Y - m.from.Y) * rise,
		m.from.Z + (m.to.Z - m.from.Z) * over
	)
	local step = (goal - self.root.Position) / dt
	self.velocity = if step.Magnitude > 120 then step.Unit * 120 else step
end

-- Frame -----------------------------------------------------------------------------------------

function Controller:step(frameTime: number)
	local dt = math.clamp(frameTime, 1 / 1000, C.MaxStep)
	self.time += dt
	local root = self.root
	if not root:IsDescendantOf(workspace) then
		return
	end
	self.lift.Force = UP * root.AssemblyMass * workspace.Gravity

	-- If the engine changed our velocity, we hit something: accept the result.
	local actual = root.AssemblyLinearVelocity - self.correction
	if (actual - self.velocity).Magnitude > 1 then
		self.velocity = actual
	end
	self.correction = Vector3.zero

	if self.state == "Dead" then
		self.velocity = Vector3.new(0, self.velocity.Y * 0.9, 0)
		root.AssemblyLinearVelocity = self.velocity
		return
	end

	local camera = workspace.CurrentCamera
	local look = unit(flat(camera.CFrame.LookVector))
	if look == Vector3.zero then
		look = unit(flat(camera.CFrame.UpVector))
	end
	self.align.CFrame = CFrame.lookAlong(Vector3.zero, look)
	local wish = flat(self.humanoid.MoveDirection)
	local forward = wish:Dot(look)
	local wantsJump = self.time - self.jumpPressedAt < C.JumpBuffer

	if self.state == "Mantle" then
		self:stepMantle(dt)
	else
		local height, normal = self:senseGround(dt)
		if height then
			if self.state == "Air" or self.state == "WallRun" then
				local impact = -self.velocity.Y
				if self.onLand then
					self.onLand(impact)
				end
				self:hurt(Motion.fallDamage(impact))
			end
			if self.state ~= "Dead" then
				self:stepGround(dt, wish, height, normal, wantsJump)
			end
		elseif self.state == "WallRun" then
			self:stepWallRun(dt, wish, look, forward, wantsJump)
		else
			self.state = "Air"
			self:stepAir(dt, wish, look, forward, wantsJump)
		end
		self:updateRope(dt)
	end

	-- A fall nobody can survive ends early instead of dropping through the void for ten seconds.
	local doomed = self.state == "Air" and self.velocity.Y < -C.FatalImpact
	self.fallTime = if doomed then (self.fallTime or 0) + dt else 0
	if self.fallTime > C.MaxFallTime then
		self.fallTime = 0
		self:hurt(1000)
	end

	if self.time - self.lastHurtAt > C.HealthRegenDelay then
		self.health = math.min(self.health + C.HealthRegen * dt, 100)
	end
	root.AssemblyLinearVelocity = self.velocity + self.correction
end

return Controller
