--!strict
const CollectionService = game:GetService("CollectionService")
const GuiService = game:GetService("GuiService")
const Players = game:GetService("Players")
const ProximityPromptService = game:GetService("ProximityPromptService")
const RunService = game:GetService("RunService")

const Charm = require("@game/ReplicatedStorage/packages/Charm")
const Vide = require("@game/ReplicatedStorage/packages/vide")
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const Screen = require("@game/ServerScriptService/Modules/Utilities/Screen")
const TradeClientService =
	require("@game/ServerScriptService/Modules/Systems/Social/TradeSystem/SystemPackage/TradeClientService")

const InterfaceClientService = require("../SystemPackage/InterfaceClientService")

const HatchQueue = require("@self/_HatchQueue")
const HatchScreen = require("@self/_HatchScreen")
const Hud = require("@self/_Hud")
const Panels = require("@self/_Panels")
const Toasts = require("@self/_Toasts")

const create = Vide.create
const effect = Vide.effect

const VIP_STAND_TAG = "VipPetStand"

local Module = {}

local function screenGui(name: string, displayOrder: number, children: { any }): ScreenGui
	return create("ScreenGui")({
		Name = name,
		DisplayOrder = displayOrder,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,

		create("UIScale")({ Scale = Screen.uiScale }),
		children,
	}) :: ScreenGui
end

local function app()
	const openPanel = VideCharm.useSignalState(InterfaceClientService.getOpenPanel)

	-- On a phone a panel covers most of the screen, so the thumbstick and
	-- jump button step aside while one is open
	effect(function()
		GuiService.TouchControlsEnabled = not (Screen.isPhone() and openPanel() ~= nil)
	end)

	return {
		screenGui("Hud", 1, { Hud(), Toasts() }),
		screenGui("Panels", 2, { Panels() }),
		screenGui("Hatch", 3, { HatchScreen() }),
	}
end

function Module:Init()
	Vide.strict = RunService:IsStudio()
end

function Module:Start()
	HatchQueue:Start()

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		const parent = prompt.Parent
		if parent and CollectionService:HasTag(parent, VIP_STAND_TAG) then
			InterfaceClientService:OpenPanel("VipPets")
		end
	end)

	-- A trade that opens shows itself, whoever asked first
	Charm.subscribe(TradeClientService.getTrade, function(trade, previous)
		if trade and not previous then
			InterfaceClientService:OpenPanel("Trade")
		end
	end)

	task.spawn(function()
		const playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
		Vide.mount(app, playerGui)
	end)
end

return Module
