--!strict
const NotificationNetwork = require("./NotificationNetwork")

type Kind = NotificationNetwork.Kind

local Module = {}

--[[
	Shows a short message on one player's screen.
]]
function Module:Notify(player: Player, message: string, kind: Kind?)
	NotificationNetwork.Notify:FireClient(player, message, kind or "Info")
end

return Module
