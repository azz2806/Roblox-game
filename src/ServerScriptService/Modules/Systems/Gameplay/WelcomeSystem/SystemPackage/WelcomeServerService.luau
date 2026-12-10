--!strict
const Players = game:GetService("Players")

const ModuleLoader = require("@game/ReplicatedStorage/packages/ModuleLoader")

const WelcomeNetwork = require("./WelcomeNetwork")
const WelcomeSharedService = require("./WelcomeSharedService")

local Module = setmetatable({}, WelcomeSharedService)

local function welcomeAsync(player: Player)
	-- The client connects its listener in Init, so wait until it has loaded.
	if not ModuleLoader.WaitForLoadedClient(player) then
		return
	end
	print(`Welcoming {player.Name}`)
	WelcomeNetwork.Welcomed:FireClient(player)
end

function Module:Start()
	Players.PlayerAdded:Connect(welcomeAsync)
	for _, player in Players:GetPlayers() do
		task.spawn(welcomeAsync, player)
	end
end

return Module
