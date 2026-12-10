--!strict
const DataServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataServerService")
const PetServerService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetServerService")
const TradeServerService =
	require("@game/ServerScriptService/Modules/Systems/Social/TradeSystem/SystemPackage/TradeServerService")

local Module = {}

function Module:Init()
	TradeServerService:SetItemProvider({
		GetItems = function(player)
			const data = DataServerService:GetData(player)
			return if data then data.Pets else nil
		end,
		Swap = function(first, firstUids, second, secondUids)
			return PetServerService:SwapPets(first, firstUids, second, secondUids)
		end,
	})
end

return Module
