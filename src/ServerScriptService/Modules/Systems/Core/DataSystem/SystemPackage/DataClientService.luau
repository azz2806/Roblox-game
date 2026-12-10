--!strict
const Players = game:GetService("Players")

const Charm = require("@game/ReplicatedStorage/packages/Charm")
const CharmSync = require("@game/ReplicatedStorage/packages/CharmSync")

const DataNetwork = require("./DataNetwork")

const GameTypes = require("@game/ServerScriptService/Modules/Catalogs/GameTypes")

type PlayerData = GameTypes.PlayerData

const getData, setData = Charm.signal(nil :: PlayerData?)

local Module = {}

-- The local player's data from the server; nil until it loads
Module.getData = getData

function Module:Init()
	CharmSync.client.addSignals({
		[`Data-{Players.LocalPlayer.UserId}`] = setData,
	})
	DataNetwork.Sync.OnClientEvent:Connect(function(payloads)
		CharmSync.client.patch(payloads)
	end)
end

function Module:Start()
	DataNetwork.Ready:FireServer()
end

return Module
