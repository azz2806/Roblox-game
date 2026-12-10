--!strict
local Module = {
	-- Server to client: (runeId: string, isNew: boolean) after each rune roll
	Rolled = script:FindFirstChild("Rolled") :: RemoteEvent,
}

return Module
