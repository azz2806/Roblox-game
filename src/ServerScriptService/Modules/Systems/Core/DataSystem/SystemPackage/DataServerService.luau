--!strict
const Players = game:GetService("Players")

const Charm = require("@game/ReplicatedStorage/packages/Charm")
const CharmSync = require("@game/ReplicatedStorage/packages/CharmSync")
const ProfileStore = require("@game/ServerScriptService/ServerPackages/ProfileStore")

const ProfileTemplate =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/Implementation/ProfileTemplate")
const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const DataNetwork = require("./DataNetwork")

type PlayerData = typeof(ProfileTemplate)

-- Changing the name starts every player from a fresh save
const STORE_NAME = "PlayerData_v1"

const store = ProfileStore.New(STORE_NAME, ProfileTemplate)
type Profile = typeof(assert(store:StartSessionAsync("", nil :: any)))

const profiles: { [Player]: Profile } = {}
const syncedPlayers: { [Player]: boolean } = {}

const getAllData, setAllData = Charm.signal({} :: { [number]: PlayerData? })

local Module = {}

-- Fires once a player's saved data has loaded
Module.PlayerLoaded = Signal.new() :: Signal.Signal<Player, PlayerData>
-- Fires right before a leaving player's data is saved for the last time
Module.PlayerUnloading = Signal.new() :: Signal.Signal<Player>

local function setPlayerData(player: Player, data: PlayerData?)
	setAllData(function(all)
		local nextAll = table.clone(all)
		nextAll[player.UserId] = data
		return nextAll
	end)
end

local function loadProfileAsync(player: Player)
	local profile = store:StartSessionAsync(`Player_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		if player.Parent == Players then
			player:Kick("Your data could not be loaded. Please rejoin.")
		end
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		setPlayerData(player, nil)
		if player.Parent == Players then
			player:Kick("Your data was opened on another server. Please rejoin.")
		end
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	profiles[player] = profile
	setPlayerData(player, profile.Data)
	Module.PlayerLoaded:Fire(player, profile.Data)
end

local function onPlayerRemoving(player: Player)
	syncedPlayers[player] = nil
	CharmSync.server.removeClient(player)

	const profile = profiles[player]
	if profile then
		Module.PlayerUnloading:Fire(player)
		-- Listeners run in their own threads; let them write before the save
		task.defer(function()
			profile:EndSession()
		end)
	end
end

local function onClientReady(player: Player)
	if syncedPlayers[player] then
		return
	end
	syncedPlayers[player] = true

	CharmSync.server.addSignalsToClient(player, {
		[`Data-{player.UserId}`] = Charm.computed(function()
			return getAllData()[player.UserId]
		end),
	})
end

function Module:Init()
	CharmSync.server.connect(function(player, payloads)
		DataNetwork.Sync:FireClient(player, payloads)
	end)
	DataNetwork.Ready.OnServerEvent:Connect(onClientReady)
	Players.PlayerAdded:Connect(loadProfileAsync)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
end

function Module:Start()
	for _, player in Players:GetPlayers() do
		task.spawn(loadProfileAsync, player)
	end
end

function Module:GetData(player: Player): PlayerData?
	return getAllData()[player.UserId]
end

--[[
	A Charm getter for one player's data, so other systems can react to it
	with Charm effects and computed values.
]]
function Module.getData(player: Player): PlayerData?
	return getAllData()[player.UserId]
end

--[[
	Replaces a player's data with what the updater returns. The data is frozen:
	the updater copies each table it changes and returns a new top-level table.
	Returns false when the player's data is not loaded.
]]
function Module:UpdateData(player: Player, updater: (data: PlayerData) -> PlayerData): boolean
	const profile = profiles[player]
	const data = getAllData()[player.UserId]
	if not profile or not data then
		return false
	end

	const nextData = updater(data)
	if nextData == data then
		return true
	end
	profile.Data = nextData
	setPlayerData(player, nextData)
	return true
end

function Module:IsLoaded(player: Player): boolean
	return profiles[player] ~= nil
end

return Module
