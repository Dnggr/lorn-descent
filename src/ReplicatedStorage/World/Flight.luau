-- A smooth camera flight through a list of points, each with something to look at.
local Flight = {}

-- A curve through the points; alpha runs from 0 at the first to 1 at the last.
function Flight.curve(points: { Vector3 }, alpha: number): Vector3
	local legs = #points - 1
	local at = math.clamp(alpha, 0, 1) * legs
	local leg = math.min(math.floor(at), legs - 1)
	local t = at - leg
	local b, c = points[leg + 1], points[leg + 2]
	local a, d = points[leg] or b, points[leg + 3] or c
	return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
end

function Flight.at(points: { Vector3 }, targets: { Vector3 }, alpha: number): CFrame
	local eased = alpha * alpha * (3 - 2 * alpha)
	return CFrame.lookAt(Flight.curve(points, eased), Flight.curve(targets, eased))
end

return Flight
