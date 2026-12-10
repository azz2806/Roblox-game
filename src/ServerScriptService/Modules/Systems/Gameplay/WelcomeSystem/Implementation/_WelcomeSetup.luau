--!strict
const WelcomeSharedService = require("../SystemPackage/WelcomeSharedService")

local Module = {}

function Module:Init()
	WelcomeSharedService:SetGreeting("Welcome to the game")
end

return Module
