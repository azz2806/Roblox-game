--!strict
const Players = game:GetService("Players")

const WelcomeNetwork = require("./WelcomeNetwork")
const WelcomeSharedService = require("./WelcomeSharedService")

local Module = setmetatable({}, WelcomeSharedService)

function Module:Init()
	WelcomeNetwork.Welcomed.OnClientEvent:Connect(function()
		print(Module:FormatMessage(Players.LocalPlayer.DisplayName))
	end)
end

return Module
