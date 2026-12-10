--!strict
const Players = game:GetService("Players")
const TextChatService = game:GetService("TextChatService")

const DataClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataClientService")

const StoreNetwork = require("./StoreNetwork")

const VIP_TAG = `<font color="#FFCD32">[VIP]</font> `

local Module = {}

--[[
	Whether the local player owns a gamepass. Reads Charm state, so it can be
	used inside a Charm computed or a bridged selector.
]]
function Module.ownsPass(passId: string): boolean
	const data = DataClientService.getData()
	if not data then
		return false
	end
	return data.Passes[passId] == true or data.Passes.AllPasses == true
end

function Module:PurchasePass(passId: string)
	StoreNetwork.RequestPass:FireServer(passId)
end

function Module:PurchaseProduct(productId: string)
	StoreNetwork.RequestProduct:FireServer(productId)
end

function Module:Init()
	TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
		const source = message.TextSource
		const player = source and Players:GetPlayerByUserId(source.UserId)
		if not player or not player:GetAttribute(StoreNetwork.VIP_ATTRIBUTE) then
			return nil
		end
		const properties = Instance.new("TextChatMessageProperties")
		properties.PrefixText = VIP_TAG .. message.PrefixText
		return properties
	end
end

return Module
