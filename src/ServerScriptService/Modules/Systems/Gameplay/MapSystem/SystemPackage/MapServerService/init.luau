--!strict
const Players = game:GetService("Players")
const Workspace = workspace

const MapLayout = require("@game/ServerScriptService/Modules/Catalogs/MapLayout")

const MapNetwork = require("./MapNetwork")

const Areas = require("@self/_Areas")
const Decorations = require("@self/_Decorations")

const TELEPORT_COOLDOWN = 1
const TELEPORT_HEIGHT = 4

const DESTINATIONS: { [string]: Vector3 } = {
	Hub = MapLayout.SPAWN_POSITION,
	LaunchPad = MapLayout.LAUNCH_PAD_CENTER,
	Training = MapLayout.TRAINING_POSITION,
}

const lastTeleports: { [Player]: number } = {}

local function onTeleport(player: Player, destination: unknown)
	if typeof(destination) ~= "string" then
		return
	end
	const position = DESTINATIONS[destination]
	const character = player.Character
	const humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not position or not character or not humanoid or humanoid.Health <= 0 then
		return
	end
	const now = os.clock()
	if now - (lastTeleports[player] or 0) < TELEPORT_COOLDOWN then
		return
	end
	lastTeleports[player] = now

	humanoid.Sit = false
	-- Every destination faces down the track
	const target = position + Vector3.new(0, TELEPORT_HEIGHT, 0)
	character:PivotTo(CFrame.lookAt(target, target + Vector3.xAxis))
end

local Module = {}

function Module:Init()
	MapNetwork.Teleport.OnServerEvent:Connect(onTeleport)
	Players.PlayerRemoving:Connect(function(player)
		lastTeleports[player] = nil
	end)
end

function Module:Start()
	const map = Instance.new("Folder")
	map.Name = "Map"

	Areas.buildAreas(map)
	Areas.buildTrack(map, function(biomeModel, biome)
		Decorations.build(biomeModel, biome)
	end)

	map.Parent = Workspace
end

return Module
