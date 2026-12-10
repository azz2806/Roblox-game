--!strict
const Players = game:GetService("Players")

const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")
const BombCatalog = require("@game/ServerScriptService/Modules/Catalogs/BombCatalog")
const DataServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataServerService")
const MapLayout = require("@game/ServerScriptService/Modules/Catalogs/MapLayout")
const MultiplierServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/MultiplierSystem/SystemPackage/MultiplierServerService")
const NotificationServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationServerService")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")
const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const ThrowNetwork = require("./ThrowNetwork")

type ThrowResult = ThrowNetwork.ThrowResult

const COOLDOWN_SLACK = 0.25
-- Extra room around the pad, so a player on its edge can still throw
const PAD_TOLERANCE = 3
const MIN_ROLL = 0.85

const random = Random.new()
const lastThrowTimes: { [Player]: number } = {}
local nextThrowId = 0

local Module = {}

-- Fires after every successful throw, on the server
Module.Thrown = Signal.new() :: Signal.Signal<Player, ThrowResult>

local function isOnLaunchPad(player: Player): boolean
	const character = player.Character
	const root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	const offset = root.Position - MapLayout.LAUNCH_PAD_CENTER
	return Vector2.new(offset.X, offset.Z).Magnitude <= MapLayout.LAUNCH_RADIUS + PAD_TOLERANCE
end

local function onThrow(player: Player)
	const now = os.clock()
	const lastThrow = lastThrowTimes[player]
	if lastThrow and now - lastThrow < ThrowNetwork.THROW_COOLDOWN - COOLDOWN_SLACK then
		return
	end

	const data = DataServerService:GetData(player)
	if not data then
		return
	end
	if not isOnLaunchPad(player) then
		NotificationServerService:Notify(player, "Stand on the launch pad to throw", "Error")
		return
	end
	lastThrowTimes[player] = now

	const bomb = BombCatalog.get(data.Bomb)
	const distance = data.Power
		* bomb.Multiplier
		* MultiplierServerService:Get(player, "Distance")
		* random:NextNumber(MIN_ROLL, 1)
	const biome = BiomeCatalog.forDistance(distance)
	const coins = biome.Coins * MultiplierServerService:Get(player, "Coins")

	DataServerService:UpdateData(player, function(current)
		const nextData = table.clone(current)
		nextData.Coins += coins
		nextData.BestDistance = math.max(current.BestDistance, distance)
		nextData.Throws += 1
		return nextData
	end)

	nextThrowId += 1
	const result: ThrowResult = {
		ThrowId = nextThrowId,
		Distance = distance,
		Biome = biome.Index,
		Progress = BiomeCatalog.progressThrough(distance),
		Coins = coins,
		Bomb = bomb.Index,
	}
	ThrowNetwork.Thrown:FireAllClients(player, result)
	Module.Thrown:Fire(player, result)
end

local function onBuyBomb(player: Player)
	const data = DataServerService:GetData(player)
	if not data then
		return
	end
	const nextBomb = BombCatalog.List[data.Bomb + 1]
	if not nextBomb then
		NotificationServerService:Notify(player, "You already own the strongest bomb", "Info")
		return
	end
	if data.Coins < nextBomb.Cost then
		NotificationServerService:Notify(
			player,
			`You need {NumberFormat.abbreviate(nextBomb.Cost - data.Coins)} more coins`,
			"Error"
		)
		return
	end

	DataServerService:UpdateData(player, function(current)
		const nextData = table.clone(current)
		nextData.Coins -= nextBomb.Cost
		nextData.Bomb = nextBomb.Index
		return nextData
	end)
	NotificationServerService:Notify(player, `Unlocked the {nextBomb.Name}!`, "Success")
end

function Module:Init()
	ThrowNetwork.Throw.OnServerEvent:Connect(onThrow)
	ThrowNetwork.BuyBomb.OnServerEvent:Connect(onBuyBomb)
	Players.PlayerRemoving:Connect(function(player)
		lastThrowTimes[player] = nil
	end)
end

return Module
