--!strict
const Players = game:GetService("Players")

const DataServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataServerService")
const MultiplierServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/MultiplierSystem/SystemPackage/MultiplierServerService")
const NotificationServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationServerService")
const RuneCatalog = require("@game/ServerScriptService/Modules/Catalogs/RuneCatalog")

const RuneNetwork = require("./RuneNetwork")

-- The multiplier stat each rune stat feeds
const STAT_SOURCES: { [MultiplierServerService.Stat]: RuneCatalog.RuneStat } = {
	Power = "Power",
	Coins = "Coins",
	RuneLuck = "RuneLuck",
	Distance = "Distance",
	Luck = "PetLuck",
	Crit = "Crit",
}
-- New runes from this tier up are announced to the whole server
const ANNOUNCE_FROM_TIER = 5

const random = Random.new()
const repCounts: { [Player]: number } = {}

local Module = {}

local function roll(player: Player, benchIndex: number)
	const data = DataServerService:GetData(player)
	if not data then
		return
	end
	const rune = RuneCatalog.roll(benchIndex, MultiplierServerService:Get(player, "RuneLuck"), random)
	const isNew = not data.Runes[rune.Id]
	if isNew then
		DataServerService:UpdateData(player, function(current)
			const nextData = table.clone(current)
			nextData.Runes = table.clone(current.Runes)
			nextData.Runes[rune.Id] = true
			return nextData
		end)
	end
	RuneNetwork.Rolled:FireClient(player, rune.Id, isNew)

	if isNew and rune.Tier.Order >= ANNOUNCE_FROM_TIER then
		for _, other in Players:GetPlayers() do
			NotificationServerService:Notify(
				other,
				`{player.DisplayName} found the {rune.Tier.Name} {rune.Name}!`,
				"Success"
			)
		end
	end
end

--[[
	Counts a rep on a bench; every few reps rolls one of that bench's runes.
]]
function Module:CountRep(player: Player, benchIndex: number)
	const count = (repCounts[player] or 0) + 1
	repCounts[player] = count
	if count % RuneCatalog.REPS_PER_ROLL == 0 then
		roll(player, benchIndex)
	end
end

function Module:Init()
	MultiplierServerService:RegisterSource("Runes", function(player, stat)
		const runeStat = STAT_SOURCES[stat]
		const data = DataServerService:GetData(player)
		if not runeStat or not data then
			return 1
		end
		return 1 + (RuneCatalog.totals(data.Runes)[runeStat] or 0)
	end)
	Players.PlayerRemoving:Connect(function(player)
		repCounts[player] = nil
	end)
end

return Module
