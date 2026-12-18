-- Sends what World/Funnel names to Roblox's analytics. Server only: AnalyticsService takes nothing from clients, and
-- sends nothing from Studio or an unpublished place. Every call is wrapped so a refusal never stops the game.
-- In Studio each call is also printed as "[analytics] ...", so the wiring can be checked without a dashboard.
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Funnel = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Funnel"))

local STUDIO = RunService:IsStudio()

local Analytics = {}

local warned = false
local function send(method: string, player: Player, ...)
	if STUDIO then
		local parts = {}
		for _, part in { ... } do
			if type(part) == "table" then
				local fields = {}
				for key, value in part do
					table.insert(fields, `{key}={value}`)
				end
				table.sort(fields)
				part = "{" .. table.concat(fields, ", ") .. "}"
			end
			table.insert(parts, tostring(part))
		end
		print(`[analytics] {method} {player.Name}: {table.concat(parts, " | ")}`)
	end
	local ok, problem = pcall(AnalyticsService[method], AnalyticsService, player, ...)
	if not ok and not STUDIO and not warned then
		warned = true -- once a server: analytics failing is worth a line in the log, not a flood
		warn("Analytics: " .. tostring(problem))
	end
end

-- A step of the first-session funnel, by its number in Funnel.STEPS.
function Analytics.step(player: Player, step: number, fields: { [string]: string }?)
	send("LogOnboardingFunnelStepEvent", player, step, Funnel.STEPS[step], fields)
end

-- A custom event: a name, a number, and up to three fields.
function Analytics.event(player: Player, name: string, value: number, fields: { [string]: string }?)
	send("LogCustomEvent", player, name, value, fields)
end

return Analytics
