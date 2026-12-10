--!strict
const Charm = require("@game/ReplicatedStorage/packages/Charm")

const NotificationNetwork = require("./NotificationNetwork")

type Kind = NotificationNetwork.Kind

export type Notification = {
	Id: number,
	Message: string,
	Kind: Kind,
}

const MAX_SHOWN = 4
const SHOW_SECONDS = 3.5

const getNotifications, setNotifications = Charm.signal({} :: { Notification })
local nextId = 0

local Module = {}

-- Messages on screen now, oldest first
Module.getNotifications = getNotifications

--[[
	Shows a message from client code, the same way server messages appear.
]]
function Module:Show(message: string, kind: Kind?)
	-- Repeating a message already on screen, such as from pressing a blocked
	-- button over and over, adds nothing
	for _, shown in getNotifications() do
		if shown.Message == message then
			return
		end
	end

	nextId += 1
	const notification: Notification = {
		Id = nextId,
		Message = message,
		Kind = kind or "Info",
	}
	setNotifications(function(list)
		const nextList = table.clone(list)
		table.insert(nextList, notification)
		while #nextList > MAX_SHOWN do
			table.remove(nextList, 1)
		end
		return nextList
	end)

	task.delay(SHOW_SECONDS, function()
		setNotifications(function(list)
			const index = table.find(list, notification)
			if not index then
				return list
			end
			const nextList = table.clone(list)
			table.remove(nextList, index)
			return nextList
		end)
	end)
end

function Module:Init()
	NotificationNetwork.Notify.OnClientEvent:Connect(function(message: string, kind: Kind)
		Module:Show(message, kind)
	end)
end

return Module
