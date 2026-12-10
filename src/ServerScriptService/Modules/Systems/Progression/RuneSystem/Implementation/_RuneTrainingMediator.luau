--!strict
const RuneServerService =
	require("@game/ServerScriptService/Modules/Systems/Progression/RuneSystem/SystemPackage/RuneServerService")
const TrainingServerService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/TrainingSystem/SystemPackage/TrainingServerService")

local Module = {}

function Module:Init()
	TrainingServerService.Repped:Connect(function(player, benchIndex)
		RuneServerService:CountRep(player, benchIndex)
	end)
end

return Module
