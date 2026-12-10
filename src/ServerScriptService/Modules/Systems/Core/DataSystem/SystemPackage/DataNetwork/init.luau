--!strict
local Module = {
	-- Server to client: CharmSync patches of the player's data
	Sync = script:FindFirstChild("Sync") :: RemoteEvent,
	-- Client to server: the client is listening and wants its data
	Ready = script:FindFirstChild("Ready") :: RemoteEvent,
}

return Module
