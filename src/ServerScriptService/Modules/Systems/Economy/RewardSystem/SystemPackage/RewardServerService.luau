--!strict
const Players = game:GetService("Players")

const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")
const DataServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataServerService")
const NotificationServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationServerService")
const PotionCatalog = require("@game/ServerScriptService/Modules/Catalogs/PotionCatalog")
const RewardCatalog = require("@game/ServerScriptService/Modules/Catalogs/RewardCatalog")

const RewardNetwork = require("./RewardNetwork")

-- Seconds a player waits between code attempts, so codes can't be guessed fast
const CODE_ATTEMPT_COOLDOWN = 2
const MAX_CODE_LENGTH = 30

const lastCodeAttempt: { [Player]: number } = {}

local Module = {}

local function coinsPerThrow(player: Player): number
	const data = DataServerService:GetData(player)
	return BiomeCatalog.forDistance(if data then data.BestDistance else 0).Coins
end

--[[
	Pays a reward and tells the player what they got. Returns whether the
	data could be changed.
]]
local function grant(player: Player, reward: RewardCatalog.Reward, source: string): boolean
	const perThrow = coinsPerThrow(player)
	const isGranted = DataServerService:UpdateData(player, function(data)
		const nextData = table.clone(data)
		if reward.CoinThrows then
			nextData.Coins += reward.CoinThrows * perThrow
		end
		if reward.Potions then
			nextData.Potions = table.clone(data.Potions)
			for potionId, count in reward.Potions do
				if PotionCatalog.get(potionId) then
					nextData.Potions[potionId] = (data.Potions[potionId] or 0) + count
				end
			end
		end
		return nextData
	end)
	if isGranted then
		NotificationServerService:Notify(player, `{source}: {RewardCatalog.describe(reward, perThrow)}!`, "Success")
	end
	return isGranted
end

local function onClaimPlaytime(player: Player, index: unknown)
	if typeof(index) ~= "number" or index ~= index then
		return
	end
	const gift = RewardCatalog.PlaytimeGifts[index]
	if not gift then
		return
	end
	const start = player:GetAttribute(RewardNetwork.PLAYTIME_START_ATTRIBUTE)
	const claimed = player:GetAttribute(RewardNetwork.PLAYTIME_CLAIMED_ATTRIBUTE)
	if typeof(start) ~= "number" or typeof(claimed) ~= "number" then
		return
	end
	const bit = bit32.lshift(1, index - 1)
	if bit32.btest(claimed, bit) then
		return
	end
	if workspace:GetServerTimeNow() - start < gift.Minutes * 60 then
		NotificationServerService:Notify(player, "That gift isn't ready yet", "Error")
		return
	end
	-- Marked first, so a second request in flight can't claim it twice
	player:SetAttribute(RewardNetwork.PLAYTIME_CLAIMED_ATTRIBUTE, bit32.bor(claimed, bit))
	if not grant(player, gift.Reward, "Gift") then
		player:SetAttribute(RewardNetwork.PLAYTIME_CLAIMED_ATTRIBUTE, claimed)
	end
end

local function onClaimDaily(player: Player)
	const data = DataServerService:GetData(player)
	if not data then
		return
	end
	const now = os.time()
	if now - data.LastDailyGift < RewardCatalog.DAILY_COOLDOWN then
		NotificationServerService:Notify(player, "Your daily gift isn't ready yet", "Error")
		return
	end
	const isMarked = DataServerService:UpdateData(player, function(current)
		const nextData = table.clone(current)
		nextData.LastDailyGift = now
		return nextData
	end)
	if isMarked then
		grant(player, RewardCatalog.DailyGift, "Daily gift")
	end
end

local function onRedeemCode(player: Player, code: unknown): (boolean, string)
	if typeof(code) ~= "string" or #code == 0 or #code > MAX_CODE_LENGTH then
		return false, "Type a code first"
	end
	const now = os.clock()
	if now - (lastCodeAttempt[player] or 0) < CODE_ATTEMPT_COOLDOWN then
		return false, "Slow down a little!"
	end
	lastCodeAttempt[player] = now

	const key = string.upper(code)
	const reward = RewardCatalog.getCode(key)
	if not reward then
		return false, "That code doesn't exist"
	end
	const data = DataServerService:GetData(player)
	if not data then
		return false, "Your data is still loading"
	end
	if data.RedeemedCodes[key] then
		return false, "You already used this code"
	end
	const isMarked = DataServerService:UpdateData(player, function(current)
		const nextData = table.clone(current)
		nextData.RedeemedCodes = table.clone(current.RedeemedCodes)
		nextData.RedeemedCodes[key] = true
		return nextData
	end)
	if not isMarked or not grant(player, reward, "Code") then
		return false, "Something went wrong, try again"
	end
	return true, `Redeemed: {RewardCatalog.describe(reward, coinsPerThrow(player))}`
end

local function onPlayerAdded(player: Player)
	player:SetAttribute(RewardNetwork.PLAYTIME_START_ATTRIBUTE, workspace:GetServerTimeNow())
	player:SetAttribute(RewardNetwork.PLAYTIME_CLAIMED_ATTRIBUTE, 0)
end

function Module:Init()
	RewardNetwork.ClaimPlaytime.OnServerEvent:Connect(onClaimPlaytime)
	RewardNetwork.ClaimDaily.OnServerEvent:Connect(onClaimDaily)
	RewardNetwork.RedeemCode.OnServerInvoke = onRedeemCode
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastCodeAttempt[player] = nil
	end)
end

return Module
