--!strict
export type Destination = "Hub" | "LaunchPad" | "Training"

local Module = {
	-- Client to server: (destination: Destination)
	Teleport = script:FindFirstChild("Teleport") :: RemoteEvent,
}

return Module
