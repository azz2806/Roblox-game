--!strict
const Players = game:GetService("Players")
const Workspace = workspace

const GameTypes = require("@game/ServerScriptService/Modules/Catalogs/GameTypes")
const NotificationServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationServerService")

const TradeNetwork = require("./TradeNetwork")

type PetEntry = GameTypes.PetEntry

export type ItemProvider = {
	-- The player's tradable items by uid, or nil while their data is not loaded
	GetItems: (player: Player) -> { [string]: PetEntry }?,
	-- Swaps two offers in one step; returns false without changing anything on failure
	Swap: (first: Player, firstUids: { string }, second: Player, secondUids: { string }) -> boolean,
}

type Trade = {
	Players: { Player },
	Offers: { [Player]: { string } },
	Ready: { [Player]: boolean },
	CountdownEnds: number?,
	-- Changes whenever the trade changes, so a stale countdown knows to stop
	Version: number,
}

const REQUEST_COOLDOWN = 3

const trades: { [Player]: Trade } = {}
-- Target to requester to the time the request was sent
const requests: { [Player]: { [Player]: number } } = {}
const lastRequestTimes: { [Player]: number } = {}

local provider: ItemProvider? = nil

local Module = {}

local function getPartner(trade: Trade, player: Player): Player
	return if trade.Players[1] == player then trade.Players[2] else trade.Players[1]
end

local function sendState(trade: Trade)
	if not provider then
		return
	end
	for _, player in trade.Players do
		const partner = getPartner(trade, player)
		const partnerItems = provider.GetItems(partner) or {}
		const theirOffer: { PetEntry } = {}
		for _, uid in trade.Offers[partner] do
			const entry = partnerItems[uid]
			if entry then
				table.insert(theirOffer, entry)
			end
		end
		TradeNetwork.State:FireClient(
			player,
			{
				Partner = partner,
				MyOffer = trade.Offers[player],
				TheirOffer = theirOffer,
				MyReady = trade.Ready[player] == true,
				TheirReady = trade.Ready[partner] == true,
				CountdownEnds = trade.CountdownEnds,
			} :: TradeNetwork.TradeState
		)
	end
end

local function closeTrade(trade: Trade, reason: string?)
	for _, player in trade.Players do
		trades[player] = nil
		TradeNetwork.State:FireClient(player, nil)
		if reason then
			NotificationServerService:Notify(player, reason, "Info")
		end
	end
end

local function resetReady(trade: Trade)
	trade.Ready = {}
	trade.CountdownEnds = nil
	trade.Version += 1
end

local function completeTrade(trade: Trade)
	const first, second = trade.Players[1], trade.Players[2]
	const isSwapped = provider ~= nil and provider.Swap(first, trade.Offers[first], second, trade.Offers[second])
	if isSwapped then
		closeTrade(trade, "Trade complete!")
	else
		resetReady(trade)
		sendState(trade)
		for _, player in trade.Players do
			NotificationServerService:Notify(
				player,
				"The trade failed. Check that both players still own the pets and have storage room.",
				"Error"
			)
		end
	end
end

local function startCountdownIfReady(trade: Trade)
	const first, second = trade.Players[1], trade.Players[2]
	if not (trade.Ready[first] and trade.Ready[second]) then
		return
	end
	if #trade.Offers[first] == 0 and #trade.Offers[second] == 0 then
		return
	end

	trade.CountdownEnds = Workspace:GetServerTimeNow() + TradeNetwork.COUNTDOWN
	const version = trade.Version
	task.delay(TradeNetwork.COUNTDOWN, function()
		if trades[first] == trade and trade.Version == version and trade.CountdownEnds then
			completeTrade(trade)
		end
	end)
end

local function openTrade(first: Player, second: Player)
	const trade: Trade = {
		Players = { first, second },
		Offers = { [first] = {}, [second] = {} },
		Ready = {},
		CountdownEnds = nil,
		Version = 0,
	}
	trades[first] = trade
	trades[second] = trade
	sendState(trade)
end

local function onRequest(player: Player, target: unknown)
	if typeof(target) ~= "Instance" or not target:IsA("Player") or target == player then
		return
	end
	if trades[player] or trades[target] then
		NotificationServerService:Notify(player, "That player is already trading", "Error")
		return
	end
	const now = os.clock()
	if now - (lastRequestTimes[player] or 0) < REQUEST_COOLDOWN then
		return
	end
	lastRequestTimes[player] = now

	-- A request to someone who already asked you opens the trade at once
	const incoming = requests[player]
	if incoming and incoming[target] and now - incoming[target] <= TradeNetwork.REQUEST_LIFETIME then
		incoming[target] = nil
		openTrade(target, player)
		return
	end

	requests[target] = requests[target] or {}
	requests[target][player] = now
	TradeNetwork.Incoming:FireClient(target, player)
	NotificationServerService:Notify(player, `Trade request sent to {target.DisplayName}`, "Info")
end

local function onRespond(player: Player, requester: unknown, isAccepted: unknown)
	if typeof(requester) ~= "Instance" or not requester:IsA("Player") or typeof(isAccepted) ~= "boolean" then
		return
	end
	const incoming = requests[player]
	const sentAt = incoming and incoming[requester]
	if not incoming or not sentAt then
		return
	end
	incoming[requester] = nil

	if not isAccepted then
		NotificationServerService:Notify(requester, `{player.DisplayName} declined your trade`, "Info")
		return
	end
	if os.clock() - sentAt > TradeNetwork.REQUEST_LIFETIME then
		NotificationServerService:Notify(player, "That trade request expired", "Error")
		return
	end
	if trades[player] or trades[requester] or requester.Parent ~= Players then
		NotificationServerService:Notify(player, "That player is no longer available", "Error")
		return
	end

	openTrade(requester, player)
end

local function onSetOffer(player: Player, uids: unknown)
	const trade = trades[player]
	if not trade or not provider or typeof(uids) ~= "table" then
		return
	end
	const list = uids :: { unknown }
	if #list > TradeNetwork.MAX_OFFER then
		return
	end
	const items = provider.GetItems(player)
	if not items then
		return
	end

	const offer: { string } = {}
	const seen: { [string]: boolean } = {}
	for _, uid in list do
		if typeof(uid) ~= "string" or seen[uid] or not items[uid] then
			return
		end
		seen[uid] = true
		table.insert(offer, uid)
	end

	trade.Offers[player] = offer
	resetReady(trade)
	sendState(trade)
end

local function onSetReady(player: Player, isReady: unknown)
	const trade = trades[player]
	if not trade or typeof(isReady) ~= "boolean" then
		return
	end
	if isReady then
		trade.Ready[player] = true
	else
		resetReady(trade)
	end
	startCountdownIfReady(trade)
	sendState(trade)
end

local function onCancel(player: Player)
	const trade = trades[player]
	if trade then
		closeTrade(trade, `{player.DisplayName} cancelled the trade`)
	end
end

local function onPlayerRemoving(player: Player)
	const trade = trades[player]
	if trade then
		closeTrade(trade, `{player.DisplayName} left the game`)
	end
	requests[player] = nil
	lastRequestTimes[player] = nil
	for _, incoming in requests do
		incoming[player] = nil
	end
end

--[[
	Sets where tradable items come from and how they move. Trades do nothing
	until a provider is set.
]]
function Module:SetItemProvider(itemProvider: ItemProvider)
	provider = itemProvider
end

function Module:Init()
	TradeNetwork.Request.OnServerEvent:Connect(onRequest)
	TradeNetwork.Respond.OnServerEvent:Connect(onRespond)
	TradeNetwork.SetOffer.OnServerEvent:Connect(onSetOffer)
	TradeNetwork.SetReady.OnServerEvent:Connect(onSetReady)
	TradeNetwork.Cancel.OnServerEvent:Connect(onCancel)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
end

return Module
