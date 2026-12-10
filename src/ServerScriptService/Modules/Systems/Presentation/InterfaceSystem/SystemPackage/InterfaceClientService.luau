--!strict
const Charm = require("@game/ReplicatedStorage/packages/Charm")

const getOpenPanel, setOpenPanel = Charm.signal(nil :: string?)

local Module = {}

-- The name of the panel on screen, or nil; one panel shows at a time
Module.getOpenPanel = getOpenPanel

function Module:OpenPanel(name: string)
	setOpenPanel(name)
end

--[[
	Opens the panel, or closes it when it is already open.
]]
function Module:TogglePanel(name: string)
	setOpenPanel(if getOpenPanel() == name then nil else name)
end

function Module:ClosePanel()
	setOpenPanel(nil)
end

return Module
