-- What the HUD says about how far down the player is: depth, the checkpoint line, and the word after a fall.
-- Pure: numbers in, text out.
local Chapters = require(script.Parent.Chapters)
local Story = require(script.Parent.Story)

local METRES_PER_STUD = 0.28 -- Roblox's own rule of thumb for a stud

-- Said when the void takes the player, in turn, so the same words never come twice running
local FALLEN = {
	"Nothing held.",
	"The dark gave you back.",
	"Not that way down.",
	"It is not ready for you yet.",
	"Back to the last lamp.",
}

local Readout = {}

Readout.total = #Story -- one terminal's log for every pad, the gate's included
Readout.fallLines = #FALLEN

-- Whole metres below the roof (y = 0). Above the roof is nought.
function Readout.metres(y: number): number
	return math.floor(math.max(-y, 0) * METRES_PER_STUD)
end

-- 2140 -> "2 140"
function Readout.group(n: number): string
	local text = tostring(math.floor(n))
	local grouped = text:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (grouped:gsub("^ ", ""))
end

function Readout.depth(y: number): string
	return Readout.group(Readout.metres(y)) .. " m"
end

-- A distance in studs, in the same metres: "42 m".
function Readout.distance(studs: number): string
	return Readout.group(math.floor(math.max(studs, 0) * METRES_PER_STUD)) .. " m"
end

function Readout.checkpoint(index: number, y: number): string
	return `CHECKPOINT {index}/{Readout.total} · {Readout.depth(y)}`
end

-- 0 on the roof, 1 at the gate.
function Readout.progress(y: number): number
	return math.clamp(-y / Chapters.gateDepth, 0, 1)
end

-- Whether to tell the server again about the pad the player stands on. The server refuses a pad until it has seen
-- the player near it, which right after a warp it may not have; saved is what it last said it kept (nil: not yet).
local ASK_EVERY = 1
function Readout.askAgain(index: number, saved: number?, asked: number, now: number): boolean
	return index > (saved or 0) and now - asked >= ASK_EVERY
end

-- The line for the player's nth fall this session.
function Readout.fallen(count: number): string
	return FALLEN[(count - 1) % #FALLEN + 1]
end

return Readout
