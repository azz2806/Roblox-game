--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const cleanup = Vide.cleanup
const source = Vide.source

local Module = {}

--[[
	A Vide source that follows an attribute, falling back to a default while
	it is unset. Call it in a component body: the connection ends with it.
]]
function Module.attribute<T>(instance: Instance, name: string, default: T): () -> T
	local function readValue(): T
		const value = instance:GetAttribute(name)
		return if value == nil then default else value :: any
	end

	const value = source(readValue())
	cleanup(instance:GetAttributeChangedSignal(name):Connect(function()
		value(readValue())
	end))
	return value
end

--[[
	A Vide source holding a value a function returns, checked on an interval.
	For engine state with no change signal, such as where a character stands.
]]
function Module.poll<T>(interval: number, read: () -> T): () -> T
	const value = source(read())
	cleanup(task.spawn(function()
		while true do
			task.wait(interval)
			value(read())
		end
	end))
	return value
end

return Module
