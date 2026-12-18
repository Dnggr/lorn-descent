-- Lays a list of route steps along a path. A style draws the pieces, so each chapter looks different:
--   deck(kit, frame, size)    a landing; frame is its top centre, facing along the route (-Z)
--   pad(kit, frame, size)     a small stepping stone
--   plate(kit, frame, size)   a wall to run along
--   anchor(kit, position)     a point to hook
--   post(kit, position)       whatever holds the end of a wire
local Halls = require(game:GetService("ReplicatedStorage").World.Halls)
local Kit = require(script.Parent.Kit)
local Quest = require(script.Parent.Quest)
local Routes = require(script.Parent.Routes)

local UP = Vector3.yAxis

local RouteBuilder = {}

-- A path maps distance to a position (height ignored) and a direction.
function RouteBuilder.line(from: Vector3, direction: Vector3)
	return function(s: number): (Vector3, Vector3)
		return from + direction * s, direction
	end
end

-- Circles the origin from (0, 0, -r0), turning from +X towards +Z while the radius closes in to r1.
function RouteBuilder.spiral(r0: number, r1: number, total: number)
	local STEP = 2
	local angles = { [0] = 0 }
	local function radius(s: number): number
		return r0 + (r1 - r0) * math.clamp(s / total, 0, 1)
	end
	for i = 1, math.ceil(total / STEP) + 60 do
		angles[i] = angles[i - 1] + STEP / radius((i - 0.5) * STEP)
	end
	return function(s: number): (Vector3, Vector3)
		local index = math.clamp(math.floor(s / STEP), 0, #angles - 1)
		local angle = angles[index] + (angles[index + 1] - angles[index]) * (s / STEP - index)
		local r = radius(s)
		return Vector3.new(math.sin(angle) * r, 0, -math.cos(angle) * r), Vector3.new(math.cos(angle), 0, math.sin(angle))
	end
end

local HOPS = {}

function HOPS.start() end
function HOPS.jump() end

function HOPS.swing(hop)
	hop.anchor(hop.at(0, 40, hop.length / 2))
end

-- Let go of one anchor and catch the next before landing.
function HOPS.swings(hop)
	for i = 1, hop.step.count do
		hop.anchor(hop.at(0, 44 - i * 4, 40 + (i - 1) * 71))
	end
end

function HOPS.abseil(hop)
	hop.anchor(hop.at(0, 13, 9))
end

function HOPS.wire(hop)
	local from, to = hop.at(0, 25, -6), hop.at(0, 30 - hop.drop, hop.length + 12)
	hop.kit:wire(from, to)
	hop.style.post(hop.kit, from)
	hop.style.post(hop.kit, to)
	hop.record.wire = { hop.world(from), hop.world(to) }
end

function HOPS.wallRun(hop)
	local p = Routes.Plate
	hop.record.plates = {}
	for i = 1, hop.step.count do
		local forward = p.lead + (i - 1) * (p.length + p.between) + p.length / 2
		local side = if i % 2 == 1 then 5.6 else -15
		local position = hop.at(side, 4 - (i - 1) * p.step, forward)
		hop.style.plate(hop.kit, hop.frame.Rotation + position, Vector3.new(2, 44, p.length))
		table.insert(hop.record.plates, hop.world(position))
	end
end

local function pads(hop)
	local step = hop.step
	hop.record.pads = {}
	for i = 1, step.count do
		local forward = i * step.gap + (i - 0.5) * step.pad
		local side = if step.kind == "ledges" then (if i % 2 == 1 then 3 else -3) else (if i % 2 == 1 then 2 else -2)
		local position = hop.at(side, -i * step.drop, forward)
		hop.style.pad(hop.kit, hop.frame.Rotation + position, Vector3.new(step.pad + 1, 0, step.pad))
		table.insert(hop.record.pads, hop.world(position))
	end
end
HOPS.pillars = pads
HOPS.ledges = pads

-- A step's task is the index of the thing to switch on there; its remnant is who stands there.
-- Builds steps starting at height y. Returns the last deck's frame in the kit's space.
-- start is the edge to leave from when the first step is a hop.
function RouteBuilder.build(parent: Instance, name: string, frame: CFrame, colors, style, path, steps, y: number, context, start: CFrame?): CFrame
	local s = 0
	local edge = start
	local lastLength = 24 -- a given start is a crossing, which is this deep
	local deck = nil
	for index, step in steps do
		local model = Instance.new("Model")
		model.Name = name .. index
		local kit = Kit.new(model, frame, colors)
		s += Routes.span(step)
		local position, direction = path(s + step.len / 2)
		local top = y - Routes.fall(step)
		deck = CFrame.lookAlong(Vector3.new(position.X, top, position.Z), direction)
		local near = deck * Vector3.new(0, 0, step.len / 2)
		if edge then
			local from = edge.Position
			local hopFrame = CFrame.lookAt(from, Vector3.new(near.X, from.Y, near.Z))
			local record = {
				place = name, kind = step.kind, anchors = {}, len = step.len,
				start = context.list(frame * (edge * Vector3.new(0, 0, math.min(11, lastLength - 2.5)))), -- run-up for the bot
				from = context.list(frame * from), to = context.list(frame * near), deck = context.list(frame * deck.Position),
			}
			local hop
			hop = {
				kit = kit, style = style, step = step, frame = hopFrame, record = record,
				drop = Routes.fall(step), length = (Vector3.new(near.X, from.Y, near.Z) - from).Magnitude,
				at = function(side: number, up: number, forward: number): Vector3
					return hopFrame * Vector3.new(side, up, -forward)
				end,
				world = function(point: Vector3)
					return context.list(frame * point)
				end,
				anchor = function(point: Vector3)
					style.anchor(kit, point)
					table.insert(record.anchors, hop.world(point))
				end,
			}
			HOPS[step.kind](hop)
			table.insert(context.hops, record)
		end

		style.deck(kit, deck, Vector3.new(step.width, 0, step.len))
		-- A lit line at the leaving edge says "jump from here"
		local line = kit:glow(deck * Vector3.new(0, 0.05, -step.len / 2 + 0.4), Vector3.new(step.width - 2, 0.2, 0.3))
		line.CFrame = frame * (deck.Rotation + deck * Vector3.new(0, 0.05, -step.len / 2 + 0.4))
		if step.checkpoint then
			local number = context.checkpoint(frame * (deck.Position + UP * 4))
			local onDeck = Kit.new(model, frame * deck, colors)
			onDeck:checkpoint(Vector3.zero, number)
			if not Halls.grey then
				onDeck:terminal(-step.width / 2 + 2.5, 0, 2, number)
			end
		end
		if step.task and not Halls.grey then
			local spot = frame * deck * CFrame.new(math.min(step.width / 2 - 2.5, 9), 0, 0)
			Quest.item(parent, spot * CFrame.Angles(0, math.rad(-90), 0), context.kind, context.chapter, step.task, colors.accent,
				frame * (deck.Position + UP * 4))
		end
		if step.remnant and not Halls.grey then
			Quest.remnant(parent, frame * deck * CFrame.new(step.width / 2 - 4, 0, -step.len / 4) * CFrame.Angles(0, math.pi * 0.85, 0),
				step.remnant, colors.accent)
		end
		context.addNode(frame * (deck.Position + UP * 6))
		model.Parent = parent
		s += step.len
		lastLength = step.len
		y = top
		edge = deck * CFrame.new(0, 0, -step.len / 2)
		task.wait()
	end
	return deck
end

return RouteBuilder
