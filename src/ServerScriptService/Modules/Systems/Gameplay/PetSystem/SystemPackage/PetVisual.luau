--!strict
const ModifierCatalog = require("@game/ServerScriptService/Modules/Catalogs/ModifierCatalog")
const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const RarityCatalog = require("@game/ServerScriptService/Modules/Catalogs/RarityCatalog")

const PetTypes = require("./PetTypes")

const GOLD = Color3.fromRGB(255, 205, 60)
const DIVINE = Color3.fromRGB(255, 246, 215)
const RAINBOW_SPEED = 0.25
const RAINBOW_SATURATION = 0.55
-- Each rarity step makes a pet this much bigger than a Common one
const RARITY_GROWTH = 0.06
-- Rarities from this order up get a sparkle aura in their rarity color
const AURA_FROM_ORDER = 6
const FALLBACK_COLOR = Color3.fromRGB(200, 200, 200)
const FALLBACK_SIZE = 2.4

local function makeBall(model: Model, name: string, size: number, position: Vector3, color: Color3): Part
	const part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * size
	part.CFrame = CFrame.new(position)
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = model
	return part
end

--[[
	A plain ball with eyes, for a pet whose model is missing.
]]
local function buildFallback(name: string): Model
	const model = Instance.new("Model")
	model.Name = name

	const radius = FALLBACK_SIZE / 2
	model.PrimaryPart = makeBall(model, "Body", FALLBACK_SIZE, Vector3.new(0, radius, 0), FALLBACK_COLOR)
	for _, side in { -1, 1 } do
		makeBall(
			model,
			"Eye",
			FALLBACK_SIZE * 0.18,
			Vector3.new(side * radius * 0.36, radius * 1.2, -radius * 0.88),
			Color3.new(0, 0, 0)
		)
	end

	model.WorldPivot = CFrame.new()
	return model
end

--[[
	Tints a pet. A SurfaceAppearance multiplies its texture by the tint, so the
	pet keeps its face and markings.
]]
local function tint(model: Model, color: Color3)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("SurfaceAppearance") then
			descendant.Color = color
			continue
		end
		if descendant:IsA("BasePart") and descendant.Name == "Body" then
			descendant.Color = color
		end
	end
end

local function addSparkles(part: BasePart, color: Color3)
	const sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = color
	sparkles.Parent = part
end

local Module = {}

--[[
	Builds a pet standing on the origin and facing -Z. Rarer pets are bigger.
	A rainbow pet's colors change only while something calls animate on it.
]]
function Module.build(petId: string, modifierName: ModifierCatalog.ModifierName): Model
	const pet = PetCatalog.get(petId)
	const rarity = RarityCatalog.get(if pet then pet.Rarity else "Common")
	const models = PetTypes.PetModels
	const template = if models then models:FindFirstChild(petId) else nil

	local model: Model
	if template and template:IsA("Model") then
		model = template:Clone()
	else
		model = buildFallback(petId)
	end
	model.Name = if pet then pet.Name else petId
	model:ScaleTo(model:GetScale() * (1 + (rarity.Order - 1) * RARITY_GROWTH))
	model:PivotTo(CFrame.new())

	const core = model:FindFirstChild("Body")
	if not core or not core:IsA("BasePart") then
		return model
	end

	if modifierName == "Shiny" then
		addSparkles(core, ModifierCatalog.get("Shiny").Color)
	elseif modifierName == "Gold" then
		tint(model, GOLD)
		addSparkles(core, GOLD)
	elseif modifierName == "Rainbow" then
		model:SetAttribute("Rainbow", true)
	elseif modifierName == "Divine" then
		tint(model, DIVINE)
		addSparkles(core, DIVINE)

		const light = Instance.new("PointLight")
		light.Color = DIVINE
		light.Range = 12
		light.Brightness = 2
		light.Parent = core

		const outline = Instance.new("Highlight")
		outline.FillTransparency = 1
		outline.OutlineColor = DIVINE
		outline.DepthMode = Enum.HighlightDepthMode.Occluded
		outline.Parent = model
	end

	if rarity.Order >= AURA_FROM_ORDER then
		addSparkles(core, rarity.Color)
	end

	return model
end

--[[
	Advances a pet's animated colors. Call it every frame for rainbow pets.
]]
function Module.animate(model: Model, now: number)
	if not model:GetAttribute("Rainbow") then
		return
	end
	tint(model, Color3.fromHSV((now * RAINBOW_SPEED) % 1, RAINBOW_SATURATION, 1))
end

return Module
