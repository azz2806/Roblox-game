--!strict
const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")

const Builder = require("./_Builder")

const THICKNESS = 2
const BARRIER_HEIGHT = 18
const FENCE_POST_SPACING = 8
const HEDGE_BALL_SPACING = 10
const PILLAR_SPACING = 25

export type WallKind = "Fence" | "Hedge" | "Stone" | "Glass"

export type WallStyle = {
	Kind: WallKind,
	Main: Color3,
	Trim: Color3,
	Material: Enum.Material,
	-- Neon accent on posts and rails, for night and space biomes
	Glow: Color3?,
}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function style(kind: WallKind, main: Color3, trim: Color3, material: Enum.Material, glow: Color3?): WallStyle
	return {
		Kind = kind,
		Main = main,
		Trim = trim,
		Material = material,
		Glow = glow,
	}
end

const WOOD = Enum.Material.WoodPlanks
const LEAVES = Enum.Material.LeafyGrass
const GLASS = Enum.Material.Glass
const METAL = Enum.Material.Metal

const STYLES: { [BiomeCatalog.DecorKind]: WallStyle } = {
	Grasslands = style("Fence", rgb(165, 115, 70), rgb(240, 230, 205), WOOD),
	Tundra = style("Stone", rgb(185, 225, 255), rgb(245, 250, 255), Enum.Material.Ice),
	Desert = style("Stone", rgb(232, 196, 132), rgb(196, 146, 88), Enum.Material.Sandstone),
	Beach = style("Fence", rgb(250, 250, 245), rgb(105, 205, 228), WOOD),
	Jungle = style("Hedge", rgb(48, 125, 48), rgb(125, 85, 48), LEAVES),
	Savanna = style("Fence", rgb(180, 128, 72), rgb(120, 85, 50), WOOD),
	Swamp = style("Hedge", rgb(72, 98, 52), rgb(95, 72, 50), LEAVES),
	Mountains = style("Stone", rgb(135, 140, 146), rgb(92, 96, 102), Enum.Material.Slate),
	Volcano = style("Stone", rgb(48, 42, 42), rgb(90, 60, 50), Enum.Material.Basalt, rgb(255, 105, 30)),
	Canyon = style("Stone", rgb(202, 108, 66), rgb(160, 82, 50), Enum.Material.Sandstone),
	Autumn = style("Fence", rgb(140, 92, 52), rgb(236, 132, 42), WOOD),
	Blossom = style("Hedge", rgb(118, 176, 94), rgb(255, 180, 212), LEAVES),
	Reef = style("Glass", rgb(110, 212, 232), rgb(255, 122, 110), GLASS),
	City = style("Glass", rgb(60, 70, 90), rgb(40, 40, 50), GLASS, rgb(80, 220, 255)),
	Moon = style("Stone", rgb(200, 200, 206), rgb(130, 130, 140), METAL, rgb(220, 240, 255)),
	Mars = style("Stone", rgb(150, 72, 46), rgb(90, 50, 40), METAL, rgb(255, 140, 60)),
	Asteroids = style("Stone", rgb(112, 106, 100), rgb(70, 66, 62), METAL, rgb(255, 175, 60)),
	Nebula = style("Glass", rgb(155, 85, 205), rgb(70, 35, 95), GLASS, rgb(225, 145, 255)),
	Galaxy = style("Glass", rgb(45, 65, 145), rgb(25, 30, 70), GLASS, rgb(125, 175, 255)),
	BlackHole = style("Glass", rgb(35, 22, 45), rgb(20, 12, 26), GLASS, rgb(205, 95, 255)),
}

-- The pad, the runway and the start area share this look
const START_STYLE = style("Stone", rgb(238, 236, 230), rgb(255, 140, 45), Enum.Material.Limestone)

--[[
	Calls place once per evenly spaced point along a wall, ends included.
]]
local function along(length: number, spacing: number, place: (z: number) -> ())
	const count = math.max(math.floor(length / spacing + 0.5), 1)
	for index = 0, count do
		place(-length / 2 + index * length / count)
	end
end

local function fence(parent: Instance, frame: CFrame, length: number, wall: WallStyle)
	const material = { Material = wall.Material }
	for _, height in { 1.4, 3.2 } do
		Builder.block(parent, frame * CFrame.new(0, height, 0), Vector3.new(0.35, 0.55, length), wall.Main, material)
	end
	along(length, FENCE_POST_SPACING, function(z)
		Builder.block(parent, frame * CFrame.new(0, 2.25, z), Vector3.new(0.8, 4.5, 0.8), wall.Main, material)
		Builder.block(parent, frame * CFrame.new(0, 4.65, z), Vector3.new(1.1, 0.35, 1.1), wall.Trim)
	end)
end

local function hedge(parent: Instance, frame: CFrame, length: number, wall: WallStyle)
	Builder.block(parent, frame * CFrame.new(0, 1.8, 0), Vector3.new(3, 3.6, length), wall.Main, {
		Material = wall.Material,
	})
	const leafColor = wall.Main:Lerp(Color3.new(1, 1, 1), 0.08)
	along(length, HEDGE_BALL_SPACING, function(z)
		Builder.ball(parent, (frame * CFrame.new(0, 3.6, z)).Position, 3.4, leafColor, { Material = wall.Material })
		-- Flowers or berries dotted over the top
		Builder.ball(parent, (frame * CFrame.new(0.9, 4.7, z + 2.5)).Position, 0.9, wall.Trim)
		Builder.ball(parent, (frame * CFrame.new(-0.8, 4.1, z - 2)).Position, 0.8, wall.Trim)
	end)
end

local function stone(parent: Instance, frame: CFrame, length: number, wall: WallStyle)
	Builder.block(parent, frame * CFrame.new(0, 1.6, 0), Vector3.new(THICKNESS, 3.2, length), wall.Main, {
		Material = wall.Material,
	})
	Builder.block(parent, frame * CFrame.new(0, 3.45, 0), Vector3.new(THICKNESS + 0.6, 0.5, length), wall.Trim, {
		Material = Enum.Material.SmoothPlastic,
	})
	along(length, PILLAR_SPACING, function(z)
		Builder.block(parent, frame * CFrame.new(0, 2.4, z), Vector3.new(3, 4.8, 3), wall.Main, {
			Material = wall.Material,
		})
		Builder.block(parent, frame * CFrame.new(0, 5, z), Vector3.new(3.4, 0.5, 3.4), wall.Trim)
		if wall.Glow then
			Builder.ball(parent, (frame * CFrame.new(0, 5.9, z)).Position, 1.3, wall.Glow, {
				Material = Enum.Material.Neon,
			})
		end
	end)
end

local function glass(parent: Instance, frame: CFrame, length: number, wall: WallStyle)
	Builder.block(parent, frame * CFrame.new(0, 0.6, 0), Vector3.new(THICKNESS + 0.4, 1.2, length), wall.Trim, {
		Material = METAL,
	})
	Builder.block(parent, frame * CFrame.new(0, 2.7, 0), Vector3.new(0.5, 3, length), wall.Main, {
		Material = wall.Material,
		Transparency = 0.35,
	})
	const railColor = wall.Glow or wall.Trim
	Builder.block(parent, frame * CFrame.new(0, 4.35, 0), Vector3.new(0.8, 0.3, length), railColor, {
		Material = if wall.Glow then Enum.Material.Neon else METAL,
	})
	along(length, PILLAR_SPACING, function(z)
		Builder.block(parent, frame * CFrame.new(0, 2.4, z), Vector3.new(1, 4.8, 1), wall.Trim, { Material = METAL })
	end)
end

const BUILDERS: { [WallKind]: (Instance, CFrame, number, WallStyle) -> () } = {
	Fence = fence,
	Hedge = hedge,
	Stone = stone,
	Glass = glass,
}

local Module = {}

Module.START_STYLE = START_STYLE

function Module.styleFor(decor: BiomeCatalog.DecorKind): WallStyle
	return STYLES[decor]
end

--[[
	A wall on the ground from one point to another, with an invisible barrier
	above it. Both points should sit at ground level.
]]
function Module.build(parent: Instance, from: Vector3, to: Vector3, wall: WallStyle)
	const length = (to - from).Magnitude
	const frame = CFrame.lookAt((from + to) / 2, to)
	BUILDERS[wall.Kind](parent, frame, length, wall)
	Builder.barrier(parent, frame * CFrame.new(0, BARRIER_HEIGHT / 2, 0), Vector3.new(1, BARRIER_HEIGHT, length))
end

return Module
