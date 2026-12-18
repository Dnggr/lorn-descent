-- Where another player's marker sits on the screen, what it says and how much it shows. Pure: MatesClient draws it.
-- A marker is quiet: none for a player near and in plain view, a name and distance for one far off, hidden or off
-- the screen, held at the screen's edge on the side to turn to.
local Readout = require(script.Parent.Readout)

local Markers = {}

Markers.NEAR = 60 -- studs: nearer than this, in plain view, a player needs no marker
local FADE = 20 -- studs over which it fades in, so it never pops

-- "Ash · 42 m"
function Markers.label(name: string, studs: number): string
	return `{name} · {Readout.distance(studs)}`
end

-- Where on a screen of `size` pixels a point sits, given in the camera's own space (x right, y up, -z ahead) and
-- the vertical field of view in degrees; held `margin` pixels inside the edge, or as many as `inset` says on each
-- side (the HUD's lines at the bottom, touch buttons on the right). Returns the spot, and whether it was held at the
-- edge (off the screen, or behind).
export type Inset = { left: number, right: number, top: number, bottom: number }
function Markers.place(point: Vector3, fov: number, size: Vector2, inset: number | Inset): (Vector2, boolean)
	local box: Inset = if type(inset) == "number" then { left = inset, right = inset, top = inset, bottom = inset } else inset
	local centre = size / 2
	local focal = centre.Y / math.tan(math.rad(fov) / 2)
	local direction
	if point.Z < 0 then
		local spot = centre + Vector2.new(point.X, -point.Y) / -point.Z * focal
		if spot.X >= box.left and spot.X <= size.X - box.right and spot.Y >= box.top and spot.Y <= size.Y - box.bottom then
			return spot, false
		end
		direction = spot - centre
	else
		-- Behind: towards the side the player would turn to; right behind, the bottom of the screen
		direction = Vector2.new(point.X, -point.Y)
		if direction.Magnitude < 1e-3 then
			direction = Vector2.new(0, 1)
		end
	end
	local roomX = if direction.X > 0 then centre.X - box.right else centre.X - box.left
	local roomY = if direction.Y > 0 then centre.Y - box.bottom else centre.Y - box.top
	local reachX = if math.abs(direction.X) > 1e-6 then roomX / math.abs(direction.X) else math.huge
	local reachY = if math.abs(direction.Y) > 1e-6 then roomY / math.abs(direction.Y) else math.huge
	return centre + direction * math.min(reachX, reachY), true
end

-- Markers held at the edge can land on one another: each that would moves a line towards the middle of the screen
-- (of `height` pixels) until it is clear. spots are { at: Vector2, edge: boolean }; returns where to draw each.
-- into, if given, is filled and returned instead of a new list (a caller that spreads every frame reuses one).
function Markers.spread(spots: { { at: Vector2, edge: boolean } }, line: number, width: number, height: number, into: { Vector2 }?): { Vector2 }
	local placed = into or {}
	table.clear(placed)
	for i, spot in spots do
		local at = spot.at
		if spot.edge then
			local step = if at.Y > height / 2 then -line else line
			for _ = 1, #spots do
				local clear = true
				for j = 1, i - 1 do
					if math.abs(placed[j].Y - at.Y) < line and math.abs(placed[j].X - at.X) < width then
						clear = false
						break
					end
				end
				if clear then
					break
				end
				at += Vector2.new(0, step)
			end
		end
		placed[i] = at
	end
	return placed
end

-- How much a marker shows, 0 to 1: from the distance in studs, whether something is between, and whether it is
-- held at the edge of the screen.
function Markers.shown(studs: number, blocked: boolean, edge: boolean): number
	if blocked or edge then
		return 1
	end
	return math.clamp((studs - (Markers.NEAR - FADE)) / FADE, 0, 1)
end

return Markers
