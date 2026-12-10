--!strict
const Players = game:GetService("Players")

-- Crit multiplies like the rest; the chance of a crit is its total minus 1
export type Stat = "Power" | "Coins" | "Luck" | "Distance" | "RuneLuck" | "Crit"
export type Source = (player: Player, stat: Stat) -> number

const STATS: { Stat } = { "Power", "Coins", "Luck", "Distance", "RuneLuck", "Crit" }
-- How often each player's totals are copied to attributes for the UI
const PUBLISH_INTERVAL = 1

const sources: { [string]: Source } = {}

local Module = {}

--[[
	Adds a named source of multipliers. Every source is asked for every stat and
	the answers multiply together, so a source returns 1 for stats it leaves
	alone. Registering a name again replaces the earlier source.
]]
function Module:RegisterSource(name: string, source: Source)
	sources[name] = source
end

function Module:Get(player: Player, stat: Stat): number
	local total = 1
	for _, source in sources do
		total *= source(player, stat)
	end
	return total
end

function Module:Start()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				for _, stat in STATS do
					player:SetAttribute(`{stat}Multiplier`, Module:Get(player, stat :: Stat))
				end
			end
			task.wait(PUBLISH_INTERVAL)
		end
	end)
end

return Module
