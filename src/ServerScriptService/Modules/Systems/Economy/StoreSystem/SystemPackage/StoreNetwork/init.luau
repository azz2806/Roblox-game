--!strict
local Module = {
	-- Client to server: (passId: string) asks to buy a gamepass
	RequestPass = script:FindFirstChild("RequestPass") :: RemoteEvent,
	-- Client to server: (productId: string) asks to buy a developer product
	RequestProduct = script:FindFirstChild("RequestProduct") :: RemoteEvent,
}

-- Player attribute set for VIP owners, read by every client for the chat tag
Module.VIP_ATTRIBUTE = "IsVip"

return Module
