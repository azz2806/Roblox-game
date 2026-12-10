--!strict
const Charm = require("@game/ReplicatedStorage/packages/Charm")

const TradeNetwork = require("./TradeNetwork")

type TradeState = TradeNetwork.TradeState

const getTrade, setTrade = Charm.signal(nil :: TradeState?)
-- Players who asked to trade with the local player, newest last
const getRequests, setRequests = Charm.signal({} :: { Player })

local Module = {}

Module.getTrade = getTrade
Module.getRequests = getRequests

local function removeRequest(requester: Player)
	setRequests(function(list)
		const index = table.find(list, requester)
		if not index then
			return list
		end
		const nextList = table.clone(list)
		table.remove(nextList, index)
		return nextList
	end)
end

function Module:Request(target: Player)
	TradeNetwork.Request:FireServer(target)
end

function Module:Respond(requester: Player, isAccepted: boolean)
	removeRequest(requester)
	TradeNetwork.Respond:FireServer(requester, isAccepted)
end

function Module:SetOffer(uids: { string })
	TradeNetwork.SetOffer:FireServer(uids)
end

function Module:SetReady(isReady: boolean)
	TradeNetwork.SetReady:FireServer(isReady)
end

function Module:Cancel()
	TradeNetwork.Cancel:FireServer()
end

function Module:Init()
	TradeNetwork.State.OnClientEvent:Connect(function(state: TradeState?)
		setTrade(state)
		if state then
			removeRequest(state.Partner)
		end
	end)
	TradeNetwork.Incoming.OnClientEvent:Connect(function(requester: Player)
		setRequests(function(list)
			if table.find(list, requester) then
				return list
			end
			const nextList = table.clone(list)
			table.insert(nextList, requester)
			return nextList
		end)
		task.delay(TradeNetwork.REQUEST_LIFETIME, removeRequest, requester)
	end)
end

return Module
