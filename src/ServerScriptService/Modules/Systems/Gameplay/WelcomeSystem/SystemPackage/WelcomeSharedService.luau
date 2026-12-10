--!strict
const DEFAULT_GREETING = "Welcome"

local Module = {}
Module.__index = Module
Module._Greeting = DEFAULT_GREETING

--[[
	Sets the greeting that starts every welcome message.
]]
function Module:SetGreeting(greeting: string)
	assert(greeting ~= "", "Greeting must not be empty")
	-- Stored on Module, not self, so the Server and Client services share it
	Module._Greeting = greeting
end

function Module:FormatMessage(playerName: string): string
	return `{Module._Greeting}, {playerName}!`
end

return Module
