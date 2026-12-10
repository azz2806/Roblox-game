--!strict
export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

export type Signal<T...> = {
	Connect: (self: Signal<T...>, callback: (T...) -> ()) -> Connection,
	Fire: (self: Signal<T...>, T...) -> (),
}

local Module = {}

--[[
	Creates a signal whose listeners each run in their own thread, so one
	listener that yields or errors never holds up the others.
]]
function Module.new<T...>(): Signal<T...>
	local callbacks: { [Connection]: (T...) -> () } = {}

	local signal = {}

	function signal.Connect(_self: Signal<T...>, callback: (T...) -> ()): Connection
		local connection = {
			Connected = true,
		}

		function connection.Disconnect(self: Connection)
			self.Connected = false
			callbacks[self] = nil
		end

		callbacks[connection :: Connection] = callback
		return connection :: Connection
	end

	function signal.Fire(_self: Signal<T...>, ...: T...)
		for _, callback in callbacks do
			task.spawn(callback, ...)
		end
	end

	return signal :: Signal<T...>
end

return Module
