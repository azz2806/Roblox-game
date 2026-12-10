--!strict
local Module = {
	-- Client to server: (index: number) claims a playtime gift
	ClaimPlaytime = script:FindFirstChild("ClaimPlaytime") :: RemoteEvent,
	-- Client to server: () claims the daily gift
	ClaimDaily = script:FindFirstChild("ClaimDaily") :: RemoteEvent,
	-- Client to server: (code: string) -> (isRedeemed: boolean, message: string)
	RedeemCode = script:FindFirstChild("RedeemCode") :: RemoteFunction,
}

-- Player attributes: the server time the session's playtime gifts started
-- counting from, and a bit mask of the gifts claimed this session
Module.PLAYTIME_START_ATTRIBUTE = "PlaytimeStart"
Module.PLAYTIME_CLAIMED_ATTRIBUTE = "PlaytimeClaimed"

return Module
