--!strict
const DataServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataServerService")
const LeaderstatsServerService = require(
	"@game/ServerScriptService/Modules/Systems/Progression/LeaderstatsSystem/SystemPackage/LeaderstatsServerService"
)
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")

local Module = {}

function Module:Init()
	LeaderstatsServerService:RegisterStat("Power", function(player)
		const data = DataServerService:GetData(player)
		return if data then NumberFormat.abbreviate(data.Power) else nil
	end)
	LeaderstatsServerService:RegisterStat("Best", function(player)
		const data = DataServerService:GetData(player)
		return if data then NumberFormat.distance(data.BestDistance) else nil
	end)
end

return Module
