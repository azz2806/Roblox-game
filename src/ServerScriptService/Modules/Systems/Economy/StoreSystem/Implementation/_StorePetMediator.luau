--!strict
const PetNetwork = require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetNetwork")
const PetServerService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetServerService")
const StoreServerService =
	require("@game/ServerScriptService/Modules/Systems/Economy/StoreSystem/SystemPackage/StoreServerService")

const EXTRA_STORAGE = 250

local Module = {}

function Module:Init()
	PetServerService:SetEquipLimitResolver(function(player)
		const limit = PetNetwork.BASE_EQUIP_LIMIT
		return if StoreServerService:OwnsPass(player, "DoublePets") then limit * 2 else limit
	end)
	PetServerService:SetStorageResolver(function(player)
		const storage = PetNetwork.BASE_STORAGE
		return if StoreServerService:OwnsPass(player, "ExtraStorage") then storage + EXTRA_STORAGE else storage
	end)

	StoreServerService:RegisterGrantHandler(function(player, grant)
		if not grant.PetId then
			return true
		end
		return PetServerService:GrantPet(player, grant.PetId, "None")
	end)
end

return Module
