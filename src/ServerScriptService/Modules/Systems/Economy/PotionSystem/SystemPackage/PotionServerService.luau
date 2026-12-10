--!strict
const Players = game:GetService("Players")

const DataServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataServerService")
const MultiplierServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/MultiplierSystem/SystemPackage/MultiplierServerService")
const NotificationServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationServerService")
const PotionCatalog = require("@game/ServerScriptService/Modules/Catalogs/PotionCatalog")

const PotionNetwork = require("./PotionNetwork")

const TICK_INTERVAL = 1

local Module = {}

local function onUse(player: Player, potionId: unknown)
	if typeof(potionId) ~= "string" then
		return
	end
	const potion = PotionCatalog.get(potionId)
	if not potion then
		return
	end

	local isUsed = false
	DataServerService:UpdateData(player, function(data)
		if (data.Potions[potionId] or 0) <= 0 then
			return data
		end
		isUsed = true
		const nextData = table.clone(data)
		nextData.Potions = table.clone(data.Potions)
		nextData.Potions[potionId] -= 1
		nextData.Boosts = table.clone(data.Boosts)
		nextData.Boosts[potionId] = (data.Boosts[potionId] or 0) + potion.Duration
		return nextData
	end)

	if isUsed then
		NotificationServerService:Notify(player, `{potion.Name} active: {potion.Multiplier}x {potion.Id}!`, "Success")
	else
		NotificationServerService:Notify(player, `You have no {potion.Name}s`, "Error")
	end
end

-- Boosts count down only while their owner is in the game
local function tickBoosts(player: Player)
	DataServerService:UpdateData(player, function(data)
		if next(data.Boosts) == nil then
			return data
		end
		const nextData = table.clone(data)
		nextData.Boosts = {}
		for potionId, remaining in data.Boosts do
			const left = remaining - TICK_INTERVAL
			if left > 0 then
				nextData.Boosts[potionId] = left
			end
		end
		return nextData
	end)
end

--[[
	Adds potions to a player's inventory, for example from a purchase.
]]
function Module:GrantPotions(player: Player, potions: { [string]: number }): boolean
	return DataServerService:UpdateData(player, function(data)
		const nextData = table.clone(data)
		nextData.Potions = table.clone(data.Potions)
		for potionId, count in potions do
			if PotionCatalog.get(potionId) then
				nextData.Potions[potionId] = (data.Potions[potionId] or 0) + count
			end
		end
		return nextData
	end)
end

function Module:Init()
	MultiplierServerService:RegisterSource("Potions", function(player, stat)
		const data = DataServerService:GetData(player)
		const potion = PotionCatalog.get(stat)
		if not data or not potion or (data.Boosts[stat] or 0) <= 0 then
			return 1
		end
		return potion.Multiplier
	end)
	PotionNetwork.Use.OnServerEvent:Connect(onUse)
end

function Module:Start()
	task.spawn(function()
		while true do
			task.wait(TICK_INTERVAL)
			for _, player in Players:GetPlayers() do
				tickBoosts(player)
			end
		end
	end)
end

return Module
