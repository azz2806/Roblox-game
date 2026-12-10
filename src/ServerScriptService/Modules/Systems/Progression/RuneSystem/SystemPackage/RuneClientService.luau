--!strict
const Charm = require("@game/ReplicatedStorage/packages/Charm")

const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const RuneNetwork = require("./RuneNetwork")

export type RolledRune = {
	-- Counts up with every roll, so two rolls of the same rune differ
	Id: number,
	RuneId: string,
	IsNew: boolean,
}

const getLastRoll, setLastRoll = Charm.signal(nil :: RolledRune?)
local nextId = 0

local Module = {}

-- The local player's latest rune roll, or nil before the first
Module.getLastRoll = getLastRoll
-- Fires for each rune the local player rolls: (roll: RolledRune)
Module.Rolled = Signal.new() :: Signal.Signal<RolledRune>

function Module:Init()
	RuneNetwork.Rolled.OnClientEvent:Connect(function(runeId: string, isNew: boolean)
		nextId += 1
		const rolled: RolledRune = {
			Id = nextId,
			RuneId = runeId,
			IsNew = isNew,
		}
		setLastRoll(rolled)
		Module.Rolled:Fire(rolled)
	end)
end

return Module
