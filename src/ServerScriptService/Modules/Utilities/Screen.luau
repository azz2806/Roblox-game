--!strict
const GuiService = game:GetService("GuiService")
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

const Vide = require("@game/ReplicatedStorage/packages/vide")

const batch = Vide.batch
const source = Vide.source

export type SimulatedScreen = {
	Size: Vector2,
	Inset: Vector2?,
	IsTouch: boolean?,
	IsLargeDisplay: boolean?,
}

const REFERENCE_SHORT_SIDE = 1080
const MINIMUM_SCALE = 1
const MAXIMUM_SCALE = 3
const LARGE_DISPLAY_BOOST = 1.25
const PHONE_SHORT_SIDE = 600
const FALLBACK_VIEWPORT = Vector2.new(1920, 1080)
const PANEL_EDGE_PADDING = 12
-- Below about half size, text no longer fits its boxes
const MINIMUM_FIT_SCALE = 0.5

local Module = {}

local realViewport = source(FALLBACK_VIEWPORT)
local realInset = source(Vector2.zero)
local prefersTouch = source(false)
local isLargeDisplay = source(false)
local isReducedMotion = source(false)
local isSimulating = false
local viewportConnection: RBXScriptConnection? = nil

local function refresh()
	if isSimulating then
		return
	end

	const camera = workspace.CurrentCamera
	const topLeftInset = GuiService:GetGuiInset()
	-- One batch, so a device switch reruns each binding once, with every fact
	-- already updated
	batch(function()
		-- ViewportSize can read (1, 1) before the first frame, which would pass
		-- for a tiny phone, so the fallback stays until a real size arrives
		if camera and camera.ViewportSize.X > 1 and camera.ViewportSize.Y > 1 then
			realViewport(camera.ViewportSize)
		end
		realInset(topLeftInset)
		prefersTouch(UserInputService.PreferredInput == Enum.PreferredInput.Touch)
		isLargeDisplay(GuiService.ViewportDisplaySize == Enum.DisplaySize.Large)
		isReducedMotion(GuiService.ReducedMotionEnabled)
	end)
end

local function watchCamera()
	if viewportConnection then
		viewportConnection:Disconnect()
	end
	const camera = workspace.CurrentCamera
	if camera then
		viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
	end
	refresh()
end

--[[
	How much the whole UI grows on this screen. Bind it to a UIScale under
	every ScreenGui the game builds.
]]
function Module.uiScale(): number
	const view = realViewport()
	const boost = if isLargeDisplay() then LARGE_DISPLAY_BOOST else 1
	return math.clamp(math.min(view.X, view.Y) / REFERENCE_SHORT_SIDE * boost, MINIMUM_SCALE, MAXIMUM_SCALE)
end

--[[
	The viewport in UI units.
]]
function Module.viewport(): Vector2
	return realViewport() / Module.uiScale()
end

--[[
	The part of the viewport below the Roblox topbar, in UI units.
]]
function Module.usableSize(): Vector2
	const view = Module.viewport()
	return Vector2.new(view.X, view.Y - realInset().Y / Module.uiScale())
end

--[[
	The topbar's height in UI units.
]]
function Module.topInset(): number
	return realInset().Y / Module.uiScale()
end

--[[
	Whether touch is the primary input, which is when Roblox shows its touch
	controls.
]]
function Module.isTouch(): boolean
	return prefersTouch()
end

function Module.isPhone(): boolean
	const view = Module.viewport()
	return math.min(view.X, view.Y) < PHONE_SHORT_SIDE
end

--[[
	Whether a HUD should use its touch layout: the touch controls are up, or
	the screen is too small for the desktop layout.
]]
function Module.isTouchLayout(): boolean
	return prefersTouch() or Module.isPhone()
end

--[[
	The scale that fits a panel of the given design size into the usable
	screen: never above 1, never below a floor where text stays readable.
]]
function Module.fitScale(designSize: Vector2): number
	const usable = Module.usableSize()
	const fit =
		math.min((usable.X - PANEL_EDGE_PADDING * 2) / designSize.X, (usable.Y - PANEL_EDGE_PADDING * 2) / designSize.Y)
	return math.clamp(fit, MINIMUM_FIT_SCALE, 1)
end

function Module.isReducedMotion(): boolean
	return isReducedMotion()
end

--[[
	Replaces the live readings with the given screen, for a story or a spec.
	Pass nil to go back to them.
]]
function Module:Simulate(screen: SimulatedScreen?)
	isSimulating = screen ~= nil
	if not screen then
		refresh()
		return
	end

	batch(function()
		realViewport(screen.Size)
		realInset(screen.Inset or Vector2.zero)
		prefersTouch(screen.IsTouch == true)
		isLargeDisplay(screen.IsLargeDisplay == true)
	end)
end

if RunService:IsRunning() then
	watchCamera()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchCamera)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(refresh)
	GuiService:GetPropertyChangedSignal("ViewportDisplaySize"):Connect(refresh)
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(refresh)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
else
	refresh()
end

return Module
