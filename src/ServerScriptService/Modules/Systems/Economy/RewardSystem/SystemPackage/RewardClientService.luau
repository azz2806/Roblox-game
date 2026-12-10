--!strict
const RewardNetwork = require("./RewardNetwork")

local Module = {}

function Module:ClaimPlaytime(index: number)
	RewardNetwork.ClaimPlaytime:FireServer(index)
end

function Module:ClaimDaily()
	RewardNetwork.ClaimDaily:FireServer()
end

--[[
	Asks the server to redeem a code. Yields; returns whether it worked and a
	message to show the player.
]]
function Module:RedeemCodeAsync(code: string): (boolean, string)
	-- Errors if the server handler fails, or the player leaves mid-call
	const isSuccess, isRedeemed, message = pcall(function()
		return RewardNetwork.RedeemCode:InvokeServer(code)
	end)
	if not isSuccess or typeof(isRedeemed) ~= "boolean" or typeof(message) ~= "string" then
		return false, "Couldn't reach the server, try again"
	end
	return isRedeemed, message
end

return Module
