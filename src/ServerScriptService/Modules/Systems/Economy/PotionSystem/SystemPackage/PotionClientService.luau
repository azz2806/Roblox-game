--!strict
const PotionNetwork = require("./PotionNetwork")

local Module = {}

function Module:Use(potionId: string)
	PotionNetwork.Use:FireServer(potionId)
end

return Module
