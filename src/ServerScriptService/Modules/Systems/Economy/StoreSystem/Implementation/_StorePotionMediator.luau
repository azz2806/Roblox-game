--!strict
const PotionServerService =
	require("@game/ServerScriptService/Modules/Systems/Economy/PotionSystem/SystemPackage/PotionServerService")
const StoreServerService =
	require("@game/ServerScriptService/Modules/Systems/Economy/StoreSystem/SystemPackage/StoreServerService")

local Module = {}

function Module:Init()
	StoreServerService:RegisterGrantHandler(function(player, grant)
		if not grant.Potions then
			return true
		end
		return PotionServerService:GrantPotions(player, grant.Potions)
	end)
end

return Module
