--!strict
const Players = game:GetService("Players")

const DataServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataServerService")
const GameTypes = require("@game/ServerScriptService/Modules/Catalogs/GameTypes")
const LeaderboardServerService = require(
	"@game/ServerScriptService/Modules/Systems/Progression/LeaderboardSystem/SystemPackage/LeaderboardServerService"
)
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")

type PlayerData = GameTypes.PlayerData

-- How often play time is added to each player's data
const PLAY_TIME_STEP = 10
const SECONDS_PER_HOUR = 3600

local function fromData(read: (data: PlayerData) -> number): (player: Player) -> number?
	return function(player)
		const data = DataServerService:GetData(player)
		return if data then read(data) else nil
	end
end

local function formatHours(seconds: number): string
	const hours = seconds / SECONDS_PER_HOUR
	if hours < 1 then
		return `{math.floor(seconds / 60)}m`
	end
	return `{NumberFormat.abbreviate(math.floor(hours))}h`
end

local Module = {}

function Module:Init()
	LeaderboardServerService:RegisterBoard({
		Name = "BestDistance",
		Title = "Farthest Throw",
		Color = Color3.fromRGB(255, 140, 30),
		Get = fromData(function(data)
			return data.BestDistance
		end),
		Format = NumberFormat.distance,
	})
	LeaderboardServerService:RegisterBoard({
		Name = "Power",
		Title = "Most Power",
		Color = Color3.fromRGB(255, 96, 70),
		Get = fromData(function(data)
			return data.Power
		end),
		Format = NumberFormat.abbreviate,
	})
	LeaderboardServerService:RegisterBoard({
		Name = "Hatched",
		Title = "Pets Hatched",
		Color = Color3.fromRGB(255, 120, 200),
		Get = fromData(function(data)
			return data.Hatched
		end),
		Format = function(score)
			return NumberFormat.abbreviate(math.floor(score + 0.5))
		end,
	})
	LeaderboardServerService:RegisterBoard({
		Name = "RobuxSpent",
		Title = "Top Supporters",
		Color = Color3.fromRGB(40, 200, 90),
		Get = fromData(function(data)
			return data.RobuxSpent
		end),
		Format = function(score)
			return `R$ {NumberFormat.abbreviate(math.floor(score + 0.5))}`
		end,
	})
	LeaderboardServerService:RegisterBoard({
		Name = "TimePlayed",
		Title = "Time Played",
		Color = Color3.fromRGB(170, 120, 255),
		Get = fromData(function(data)
			return data.TimePlayed
		end),
		Format = formatHours,
	})
end

function Module:Start()
	task.spawn(function()
		while true do
			task.wait(PLAY_TIME_STEP)
			for _, player in Players:GetPlayers() do
				DataServerService:UpdateData(player, function(data)
					const nextData = table.clone(data)
					nextData.TimePlayed += PLAY_TIME_STEP
					return nextData
				end)
			end
		end
	end)
end

return Module
