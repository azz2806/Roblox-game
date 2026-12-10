--!strict
const GameTypes = require("@game/ServerScriptService/Modules/Catalogs/GameTypes")

export type TradeState = {
	Partner: Player,
	-- Uids of the local player's offered pets
	MyOffer: { string },
	-- The partner's offered pets, without their uids
	TheirOffer: { GameTypes.PetEntry },
	MyReady: boolean,
	TheirReady: boolean,
	-- Server time (workspace:GetServerTimeNow) when the trade completes; nil until both are ready
	CountdownEnds: number?,
}

local Module = {
	-- Client to server: (target: Player)
	Request = script:FindFirstChild("Request") :: RemoteEvent,
	-- Client to server: (requester: Player, isAccepted: boolean)
	Respond = script:FindFirstChild("Respond") :: RemoteEvent,
	-- Client to server: (uids: { string }) replaces the whole offer
	SetOffer = script:FindFirstChild("SetOffer") :: RemoteEvent,
	-- Client to server: (isReady: boolean)
	SetReady = script:FindFirstChild("SetReady") :: RemoteEvent,
	-- Client to server: ()
	Cancel = script:FindFirstChild("Cancel") :: RemoteEvent,
	-- Server to client: (state: TradeState?) nil when the trade closes
	State = script:FindFirstChild("State") :: RemoteEvent,
	-- Server to client: (requester: Player)
	Incoming = script:FindFirstChild("Incoming") :: RemoteEvent,
}

Module.MAX_OFFER = 8
Module.COUNTDOWN = 3
-- Seconds a trade request stays open
Module.REQUEST_LIFETIME = 30

return Module
