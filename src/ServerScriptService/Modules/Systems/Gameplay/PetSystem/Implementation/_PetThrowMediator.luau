--!strict
const PetServerService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetServerService")
const ThrowServerService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/ThrowSystem/SystemPackage/ThrowServerService")

-- A bomb at the far end of its biome hatches with this much extra luck
const MAX_DISTANCE_LUCK_BONUS = 0.5

local Module = {}

function Module:Init()
	ThrowServerService.Thrown:Connect(function(player, result)
		const luckBonus = 1 + MAX_DISTANCE_LUCK_BONUS * result.Progress
		PetServerService:Hatch(player, result.Biome, luckBonus, result.ThrowId)
	end)
end

return Module
