--!strict
export type Kind = "Info" | "Success" | "Error"

local Module = {
	-- Server to client: (message: string, kind: Kind)
	Notify = script:FindFirstChild("Notify") :: RemoteEvent,
}

return Module
