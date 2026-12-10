--!strict
export type ThrowResult = {
	ThrowId: number,
	Distance: number,
	Biome: number,
	-- How far through its biome the bomb landed, from 0 to 1
	Progress: number,
	Coins: number,
	Bomb: number,
}

local Module = {
	-- Client to server: () asks to throw the equipped bomb
	Throw = script:FindFirstChild("Throw") :: RemoteEvent,
	-- Client to server: () buys the next bomb
	BuyBomb = script:FindFirstChild("BuyBomb") :: RemoteEvent,
	-- Server to every client: (thrower: Player, result: ThrowResult)
	Thrown = script:FindFirstChild("Thrown") :: RemoteEvent,
}

-- Seconds between throws; the server allows a little slack for latency
Module.THROW_COOLDOWN = 3

return Module
