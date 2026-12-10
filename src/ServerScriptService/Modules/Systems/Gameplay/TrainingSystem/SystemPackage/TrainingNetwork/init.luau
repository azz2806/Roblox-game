--!strict
local Module = {
	-- Server to client: (gain: number, isCrit: boolean) after each rep the player completes
	Rep = script:FindFirstChild("Rep") :: RemoteEvent,
	-- Client to server: () when the player jumps off their bench
	Stop = script:FindFirstChild("Stop") :: RemoteEvent,
	-- Client to server: () lies the player on the best bench they can use
	TrainBest = script:FindFirstChild("TrainBest") :: RemoteEvent,
}

-- Benches carry the UserId of the player lying on them, or nothing
Module.OCCUPANT_ATTRIBUTE = "Occupant"

return Module
