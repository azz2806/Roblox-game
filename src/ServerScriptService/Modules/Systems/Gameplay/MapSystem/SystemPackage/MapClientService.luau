--!strict
const Lighting = game:GetService("Lighting")
const RunService = game:GetService("RunService")
const TweenService = game:GetService("TweenService")
const Workspace = workspace

const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")
const MapLayout = require("@game/ServerScriptService/Modules/Catalogs/MapLayout")

const MapNetwork = require("./MapNetwork")

const TRANSITION = TweenInfo.new(1.2, Enum.EasingStyle.Sine)
const FOG_START = 250
const FOG_END = 1400

local currentBiome = 0
local currentTween: Tween? = nil

local function applyBiome(index: number)
	const biome = BiomeCatalog.get(index)
	if currentTween then
		currentTween:Cancel()
	end
	const tween = TweenService:Create(Lighting, TRANSITION, {
		ClockTime = biome.ClockTime,
		Ambient = biome.Ambient,
		OutdoorAmbient = biome.Ambient,
		FogColor = biome.FogColor,
	})
	currentTween = tween
	tween:Play()
end

local Module = {}

--[[
	The biome under the camera, which follows thrown bombs down the track.
]]
function Module:GetCameraBiome(): number
	return math.max(currentBiome, 1)
end

function Module:Teleport(destination: MapNetwork.Destination)
	MapNetwork.Teleport:FireServer(destination)
end

function Module:Init()
	Lighting.FogStart = FOG_START
	Lighting.FogEnd = FOG_END

	RunService.RenderStepped:Connect(function()
		const camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		const index = MapLayout.biomeIndexAtX(camera.CFrame.Position.X)
		if index ~= currentBiome then
			currentBiome = index
			applyBiome(index)
		end
	end)
end

return Module
