--!strict
const RewardCatalog = require("@game/ServerScriptService/Modules/Catalogs/RewardCatalog")

local Module = {}

-- Matches the bit mask RewardServerService keeps in PlaytimeClaimed
function Module.isClaimed(claimedMask: number, index: number): boolean
	return bit32.btest(claimedMask, bit32.lshift(1, index - 1))
end

function Module.dailySecondsLeft(lastClaim: number, now: number): number
	return math.max(0, lastClaim + RewardCatalog.DAILY_COOLDOWN - now)
end

--[[
	How many gifts the player can claim now, for the badge on the Gifts button.
]]
function Module.readyCount(sessionStart: number, claimedMask: number, lastDaily: number, now: number): number
	local count = if Module.dailySecondsLeft(lastDaily, now) <= 0 then 1 else 0
	for index, gift in RewardCatalog.PlaytimeGifts do
		if not Module.isClaimed(claimedMask, index) and now - sessionStart >= gift.Minutes * 60 then
			count += 1
		end
	end
	return count
end

return Module
