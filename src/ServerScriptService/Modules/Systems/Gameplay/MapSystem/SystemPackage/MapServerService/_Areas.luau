--!strict
const CollectionService = game:GetService("CollectionService")

const BenchCatalog = require("@game/ServerScriptService/Modules/Catalogs/BenchCatalog")
const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")
const MapLayout = require("@game/ServerScriptService/Modules/Catalogs/MapLayout")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")

const Builder = require("./_Builder")
const Walls = require("./_Walls")

const GROUND_THICKNESS = 4
const BENCH_TAG = "TrainingBench"
const VIP_STAND_TAG = "VipPetStand"
const LAUNCH_PAD_TAG = "LaunchPad"
const LEADERBOARD_TAG = "Leaderboard"
-- Names must match the boards _LeaderboardSetup registers. The middle board
-- stands raised so it shows above the VIP arch.
const LEADERBOARDS = {
	{ Board = "BestDistance", Z = -50, Raise = 0 },
	{ Board = "Power", Z = -28, Raise = 0 },
	{ Board = "Hatched", Z = 0, Raise = 6 },
	{ Board = "RobuxSpent", Z = 28, Raise = 0 },
	{ Board = "TimePlayed", Z = 50, Raise = 0 },
}
const LEADERBOARD_SIZE = Vector2.new(16, 20)
-- Bench tiers alternate sides of the aisle, cheapest nearest the spawn
const FIRST_TIER_X = -62
const TIER_SPACING = 28
const TIER_ROW_Z = 40
const BENCH_SPACING = 10
const PATH_WIDTH = 22
const LAMP_SPACING = 24
const DASH_SPACING = 20

const GRASS = Color3.fromRGB(112, 200, 92)
const PATH = Color3.fromRGB(236, 224, 196)
const PATH_EDGE = Color3.fromRGB(196, 184, 160)
const ACCENT = Color3.fromRGB(255, 140, 45)
const BANNER = Color3.fromRGB(226, 52, 52)
const GOLD = Color3.fromRGB(255, 205, 60)
const IRON = Color3.fromRGB(58, 60, 68)
const STEEL = Color3.fromRGB(205, 208, 214)
const LEATHER = Color3.fromRGB(34, 34, 40)

const METAL = { Material = Enum.Material.Metal }
const NEON = { Material = Enum.Material.Neon }

local function ground(parent: Instance, center: Vector3, size: Vector2, color: Color3, material: Enum.Material): Part
	return Builder.block(
		parent,
		CFrame.new(center - Vector3.new(0, GROUND_THICKNESS / 2, 0)),
		Vector3.new(size.X, GROUND_THICKNESS, size.Y),
		color,
		{ Material = material, CanCollide = true, Name = "Ground" }
	)
end

-- A thin strip laid on top of the ground, for paths and lane markings
local function strip(
	parent: Instance,
	center: Vector3,
	size: Vector2,
	height: number,
	color: Color3,
	material: Enum.Material?
)
	Builder.block(
		parent,
		CFrame.new(center + Vector3.new(0, height / 2, 0)),
		Vector3.new(size.X, height, size.Y),
		color,
		{ Material = material, CanCollide = true }
	)
end

local function billboard(adornee: BasePart, offset: Vector3, lines: { { any } })
	const gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(10, 4)
	gui.StudsOffsetWorldSpace = offset
	gui.MaxDistance = 80
	gui.LightInfluence = 0
	gui.Parent = adornee

	const layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Parent = gui

	for order, line in lines do
		const label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, line[3] or 0.3)
		label.LayoutOrder = order
		label.Text = line[1]
		label.TextColor3 = line[2]
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.TextStrokeTransparency = 0.1
		label.Parent = gui
	end
end

local function prompt(parent: Instance, actionText: string, objectText: string, distance: number)
	const proximityPrompt = Instance.new("ProximityPrompt")
	proximityPrompt.ActionText = actionText
	proximityPrompt.ObjectText = objectText
	proximityPrompt.HoldDuration = 0
	proximityPrompt.MaxActivationDistance = distance
	proximityPrompt.RequiresLineOfSight = false
	proximityPrompt.Parent = parent
end

local function tree(parent: Instance, at: Vector3, scale: number)
	Builder.column(parent, at, 0.8 * scale, 7 * scale, Color3.fromRGB(120, 82, 50), {
		Material = Enum.Material.Wood,
		CanCollide = true,
	})
	const leaves = { Color3.fromRGB(70, 160, 60), Color3.fromRGB(90, 180, 70), Color3.fromRGB(60, 145, 55) }
	const clumps = {
		{ Offset = Vector3.new(0, 8.5, 0), Size = 7.5 },
		{ Offset = Vector3.new(2.2, 7, 1.2), Size = 5 },
		{ Offset = Vector3.new(-2, 7.4, -1.4), Size = 5.4 },
		{ Offset = Vector3.new(0.4, 10.8, -0.4), Size = 4.6 },
	}
	for index, clump in clumps do
		Builder.ball(parent, at + clump.Offset * scale, clump.Size * scale, leaves[(index - 1) % #leaves + 1], {
			Material = Enum.Material.LeafyGrass,
		})
	end
end

local function lamp(parent: Instance, at: Vector3, color: Color3)
	Builder.column(parent, at, 0.9, 0.6, IRON, METAL)
	Builder.column(parent, at, 0.3, 8, IRON, METAL)
	const bulb = Builder.ball(parent, at + Vector3.new(0, 8.6, 0), 1.6, color, NEON)
	Builder.disc(parent, at + Vector3.new(0, 9.5, 0), 1.1, 0.3, IRON, METAL)
	Builder.light(bulb, color, 16)
end

local function flowerBed(parent: Instance, at: Vector3, colors: { Color3 })
	Builder.block(
		parent,
		CFrame.new(at + Vector3.new(0, 0.4, 0)),
		Vector3.new(8, 0.8, 3),
		Color3.fromRGB(150, 110, 75),
		{
			Material = Enum.Material.Wood,
			CanCollide = true,
		}
	)
	for index = 1, 5 do
		const flowerAt = at + Vector3.new(-3.2 + (index - 1) * 1.6, 1.3, if index % 2 == 0 then 0.5 else -0.5)
		Builder.ball(parent, flowerAt, 1.1, colors[(index - 1) % #colors + 1])
	end
end

--[[
	A bench press that lies along headDirection, with its rack at the head end.
	The pad carries the tag, the BenchIndex attribute and the Train prompt; the
	training system lays players on it and moves the Barbell model.
]]
local function buildBench(parent: Instance, bench: BenchCatalog.Bench, at: Vector3, headDirection: Vector3)
	const model = Instance.new("Model")
	model.Name = bench.Name
	-- Local -Z points at the head end, X runs across the bench
	const frame = CFrame.lookAt(at, at + headDirection)
	local function place(x: number, y: number, z: number): CFrame
		return frame * CFrame.new(x, y, z)
	end

	-- Frame and feet
	-- The pad stops short of the foot end so a lifter's legs hang off it
	const padZ = -0.6
	for _, z in { -2.2, 1.1 } do
		Builder.block(model, place(0, 0.15, z), Vector3.new(3, 0.3, 0.7), IRON, METAL)
		Builder.block(model, place(0, 0.75, z), Vector3.new(0.5, 1, 0.5), IRON, METAL)
	end
	Builder.block(model, place(0, 1.12, padZ), Vector3.new(0.7, 0.25, 4), IRON, METAL)
	Builder.block(model, place(0, 1.31, padZ), Vector3.new(2.5, 0.14, 4.1), bench.Color, METAL)

	const pad = Builder.block(model, place(0, 1.63, padZ), Vector3.new(2.4, 0.5, 4), LEATHER, {
		Material = Enum.Material.Fabric,
		CanCollide = true,
		Name = "Pad",
	})
	pad:SetAttribute("BenchIndex", bench.Index)
	prompt(pad, "Train", bench.Name, 9)
	CollectionService:AddTag(pad, BENCH_TAG)

	-- Rack uprights with hooks the bar rests on
	const rackZ = -2.6
	const barRest = Vector3.new(0, 3.85, -2.2)
	for _, x in { -2.2, 2.2 } do
		Builder.block(model, place(x, 0.15, rackZ), Vector3.new(1.4, 0.3, 1.4), IRON, METAL)
		Builder.block(model, place(x, 2.15, rackZ), Vector3.new(0.45, 4.3, 0.45), bench.Color, METAL)
		Builder.block(model, place(x, 4.4, rackZ), Vector3.new(0.6, 0.3, 0.6), IRON, METAL)
		Builder.block(model, place(x, barRest.Y - 0.35, rackZ + 0.35), Vector3.new(0.4, 0.3, 0.7), IRON, METAL)
	end

	const barbell = Instance.new("Model")
	barbell.Name = "Barbell"
	-- Cylinders run along their X axis, which here runs across the bench
	const barFrame = place(barRest.X, barRest.Y, barRest.Z)
	const bar = Builder.part(barbell, Enum.PartType.Cylinder, barFrame, Vector3.new(7.6, 0.3, 0.3), STEEL, {
		Material = Enum.Material.Metal,
		Name = "Bar",
	})
	barbell.PrimaryPart = bar
	for _, side in { -1, 1 } do
		const plates = {
			{ X = 2.75, Width = 0.25, Diameter = 0.8, Color = IRON },
			{ X = 3.05, Width = 0.4, Diameter = 2.8, Color = bench.Color },
			{ X = 3.45, Width = 0.35, Diameter = 2.1, Color = bench.Color:Lerp(Color3.new(1, 1, 1), 0.25) },
			{ X = 3.7, Width = 0.12, Diameter = 0.9, Color = STEEL },
		}
		for _, plate in plates do
			Builder.part(
				barbell,
				Enum.PartType.Cylinder,
				barFrame * CFrame.new(side * plate.X, 0, 0),
				Vector3.new(plate.Width, plate.Diameter, plate.Diameter),
				plate.Color,
				METAL
			)
		end
	end
	barbell.Parent = model

	model.Parent = parent
end

local function buildTier(parent: Instance, bench: BenchCatalog.Bench)
	const row = (bench.Index - 1) // 2
	const side = if bench.Index % 2 == 1 then -1 else 1
	const center = Vector3.new(FIRST_TIER_X - row * TIER_SPACING, 0, side * TIER_ROW_Z)

	-- Rubber gym floor with a border in the bench color
	strip(parent, center, Vector2.new(24, 22), 0.2, bench.Color, Enum.Material.SmoothPlastic)
	strip(parent, center, Vector2.new(22.4, 20.4), 0.24, Color3.fromRGB(44, 46, 54), Enum.Material.Rubber)

	-- Heads point away from the aisle so lifters face the people walking by
	const headDirection = Vector3.new(0, 0, side)
	for copy = 1, 2 do
		const offsetX = (copy - 1.5) * BENCH_SPACING
		buildBench(parent, bench, center + Vector3.new(offsetX, 0.24, -side * 1), headDirection)
	end

	-- Sign post at the aisle edge of the tier
	const postAt = center + Vector3.new(0, 0, -side * 12.5)
	Builder.column(parent, postAt, 0.35, 5, IRON, METAL)
	const cap = Builder.ball(parent, postAt + Vector3.new(0, 5.3, 0), 1.2, bench.Color, NEON)
	billboard(cap, Vector3.new(0, 5, 0), {
		{ bench.Name, bench.Color, 0.4 },
		{ `Requires {NumberFormat.abbreviate(bench.Requirement)} Power`, Color3.new(1, 1, 1) },
		{ `+{NumberFormat.abbreviate(bench.Gain)} Power per rep`, Color3.fromRGB(120, 255, 140) },
	})
end

local function buildVipStand(parent: Instance, at: Vector3)
	Builder.disc(parent, at + Vector3.new(0, 0.3, 0), 9, 0.6, GOLD, {
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	Builder.disc(parent, at + Vector3.new(0, 0.62, 0), 8, 0.62, Color3.fromRGB(60, 40, 90), {
		Material = Enum.Material.Marble,
		CanCollide = true,
	})
	const pedestal = Builder.column(parent, at + Vector3.new(0, 0.6, 0), 3, 4, Color3.fromRGB(245, 240, 255), {
		Material = Enum.Material.Marble,
		CanCollide = true,
		Name = "VipStand",
	})
	Builder.disc(parent, at + Vector3.new(0, 4.7, 0), 3.4, 0.3, GOLD, METAL)
	const gem = Builder.ball(parent, at + Vector3.new(0, 8.5, 0), 3.6, GOLD, NEON)
	gem.Name = "VipGem"
	Builder.light(gem, GOLD, 20)

	-- Gold arch behind the stand
	for _, z in { -7, 7 } do
		Builder.column(parent, at + Vector3.new(-6, 0, z), 0.8, 14, GOLD, METAL)
		Builder.ball(parent, at + Vector3.new(-6, 14.6, z), 2, GOLD, NEON)
	end
	Builder.sign(
		parent,
		CFrame.lookAt(at + Vector3.new(-6, 12, 0), at + Vector3.new(10, 12, 0)),
		Vector3.new(13, 3.6, 0.8),
		Color3.fromRGB(70, 40, 110),
		{ "VIP PETS" }
	)

	billboard(pedestal, Vector3.new(0, 12, 0), {
		{ "Exclusive pets of every rarity", Color3.new(1, 1, 1) },
	})
	prompt(pedestal, "Browse", "VIP Pets", 12)
	CollectionService:AddTag(pedestal, VIP_STAND_TAG)
end

local function buildLeaderboard(parent: Instance, at: Vector3, boardName: string, raise: number)
	const width = LEADERBOARD_SIZE.X
	const height = LEADERBOARD_SIZE.Y
	const bottom = 2 + raise
	const facing = CFrame.lookAt(Vector3.zero, Vector3.xAxis)
	const panelCenter = at + Vector3.new(0, bottom + height / 2, 0)

	Builder.block(parent, CFrame.new(at + Vector3.new(0, 0.3, 0)), Vector3.new(6, 0.6, width + 4), PATH_EDGE, {
		Material = Enum.Material.Pavement,
		CanCollide = true,
	})
	for _, side in { -1, 1 } do
		const postBase = at + Vector3.new(-0.6, 0, side * (width / 2 + 0.9))
		Builder.column(parent, postBase, 0.8, bottom + height + 1, GOLD, METAL)
		Builder.ball(parent, postBase + Vector3.new(0, bottom + height + 1.6, 0), 1.6, GOLD, NEON)
	end
	Builder.block(
		parent,
		CFrame.new(panelCenter + Vector3.new(-0.5, 0, 0)) * facing,
		Vector3.new(width + 1, height + 1, 0.6),
		IRON,
		METAL
	)
	const panel = Builder.block(
		parent,
		CFrame.new(panelCenter) * facing,
		Vector3.new(width, height, 0.4),
		Color3.fromRGB(30, 30, 46),
		{ Material = Enum.Material.SmoothPlastic, CanCollide = true, Name = "LeaderboardPanel" }
	)
	panel:SetAttribute("Board", boardName)
	CollectionService:AddTag(panel, LEADERBOARD_TAG)
end

local function buildSpawn(parent: Instance, at: Vector3)
	Builder.disc(parent, at + Vector3.new(0, 0.15, 0), 13, 0.3, PATH_EDGE, {
		Material = Enum.Material.Pavement,
		CanCollide = true,
	})
	Builder.disc(parent, at + Vector3.new(0, 0.2, 0), 11.5, 0.3, ACCENT, NEON)
	Builder.disc(parent, at + Vector3.new(0, 0.25, 0), 10.5, 0.3, PATH, {
		Material = Enum.Material.Pavement,
		CanCollide = true,
	})
	Builder.disc(parent, at + Vector3.new(0, 0.3, 0), 4, 0.3, ACCENT, {
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})

	const spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Size = Vector3.new(10, 1, 10)
	-- Faces down the track so players see the lane first
	spawn.CFrame = CFrame.lookAt(at + Vector3.new(0, 0.5, 0), at + Vector3.new(1, 0.5, 0))
	spawn.Duration = 0
	spawn.Parent = parent
end

--[[
	The archway between the start area and the launch pad, with a banner
	hanging under its beam.
]]
local function buildBanner(parent: Instance, x: number)
	const halfSpan = MapLayout.LANE_HALF_WIDTH + 1
	const height = 20
	for _, side in { -1, 1 } do
		const base = Vector3.new(x, 0, side * halfSpan)
		Builder.block(
			parent,
			CFrame.new(base + Vector3.new(0, 1, 0)),
			Vector3.new(4.5, 2, 4.5),
			Color3.fromRGB(238, 236, 230),
			{
				Material = Enum.Material.Limestone,
				CanCollide = true,
			}
		)
		Builder.column(parent, base + Vector3.new(0, 2, 0), 1.4, height - 2, BANNER, { CanCollide = true })
		-- White bands wrap the pillar
		for band = 1, 3 do
			Builder.column(parent, base + Vector3.new(0, 2 + band * (height - 2) / 4, 0), 1.5, 0.8, Color3.new(1, 1, 1))
		end
		-- A cartoon bomb on top of each pillar
		const bombAt = base + Vector3.new(0, height + 2.6, 0)
		Builder.ball(parent, bombAt, 5, Color3.fromRGB(30, 30, 36), { Material = Enum.Material.SmoothPlastic })
		Builder.column(parent, bombAt + Vector3.new(0, 2.2, 0), 0.7, 0.8, Color3.fromRGB(90, 90, 96))
		Builder.column(parent, bombAt + Vector3.new(0, 3, 0), 0.15, 1.2, Color3.fromRGB(150, 120, 80))
		const spark = Builder.ball(parent, bombAt + Vector3.new(0, 4.4, 0), 1, Color3.fromRGB(255, 220, 80), NEON)
		Builder.light(spark, Color3.fromRGB(255, 170, 60), 14)
	end

	-- Beam across the top
	Builder.block(
		parent,
		CFrame.new(x, height + 0.3, 0),
		Vector3.new(2, 1.4, halfSpan * 2 + 4),
		Color3.fromRGB(70, 50, 40),
		{
			Material = Enum.Material.WoodPlanks,
		}
	)

	-- The banner hangs from two ropes under the beam
	const bannerCenter = Vector3.new(x, height - 4.6, 0)
	const bannerWidth = halfSpan * 2 - 6
	for _, z in { -bannerWidth / 2 + 2, bannerWidth / 2 - 2 } do
		Builder.block(parent, CFrame.new(x, height - 0.9, z), Vector3.new(0.2, 1.6, 0.2), Color3.fromRGB(150, 120, 80))
	end
	Builder.block(parent, CFrame.new(bannerCenter), Vector3.new(0.5, 6.8, bannerWidth + 0.8), GOLD)
	Builder.sign(
		parent,
		CFrame.lookAt(bannerCenter, bannerCenter - Vector3.xAxis),
		Vector3.new(bannerWidth, 6.2, 0.7),
		BANNER,
		{ "THROW BOMBS HERE!", "Every throw hatches a pet" }
	)
	-- Pennant tails hanging under the banner
	for index = 0, 6 do
		const z = -bannerWidth / 2 + 1.5 + index * (bannerWidth - 3) / 6
		const color = if index % 2 == 0 then GOLD else Color3.new(1, 1, 1)
		Builder.block(
			parent,
			CFrame.new(x, bannerCenter.Y - 3.9, z) * CFrame.Angles(math.rad(45), 0, 0),
			Vector3.new(0.3, 1.2, 1.2),
			color
		)
	end
end

local function buildStartArea(parent: Instance)
	const area = Instance.new("Model")
	area.Name = "StartArea"
	const center = MapLayout.START_AREA_CENTER
	const size = MapLayout.START_AREA_SIZE
	const halfX = size.X / 2
	const halfZ = size.Y / 2
	const frontX = center.X + halfX
	const backX = center.X - halfX
	ground(area, center, size, GRASS, Enum.Material.Grass)

	-- Main path from the VIP stand to the launch pad
	const pathCenter = Vector3.new((backX + 6 + frontX) / 2, 0, 0)
	const pathLength = frontX - backX - 6
	strip(area, pathCenter, Vector2.new(pathLength, PATH_WIDTH + 1.6), 0.18, PATH_EDGE, Enum.Material.Pavement)
	strip(area, pathCenter, Vector2.new(pathLength, PATH_WIDTH), 0.2, PATH, Enum.Material.Pavement)

	buildSpawn(area, MapLayout.SPAWN_POSITION)
	for _, bench in BenchCatalog.List do
		buildTier(area, bench)
	end
	buildVipStand(area, Vector3.new(backX + 30, 0, 0))
	for _, entry in LEADERBOARDS do
		buildLeaderboard(area, Vector3.new(backX + 8, 0, entry.Z), entry.Board, entry.Raise)
	end

	-- Lamps and flower beds line the path
	const flowerColors = {
		{ Color3.fromRGB(255, 90, 110), Color3.fromRGB(255, 220, 80) },
		{ Color3.fromRGB(170, 110, 255), Color3.fromRGB(255, 255, 255) },
	}
	local lampX = frontX - 10
	local lampIndex = 0
	while lampX > backX + 42 do
		for _, side in { -1, 1 } do
			const edgeZ = side * (PATH_WIDTH / 2 + 2)
			lamp(area, Vector3.new(lampX, 0, edgeZ), Color3.fromRGB(255, 230, 170))
			if lampIndex % 2 == 1 then
				flowerBed(
					area,
					Vector3.new(lampX + LAMP_SPACING / 2, 0, side * (PATH_WIDTH / 2 + 3)),
					flowerColors[lampIndex % 2 + 1]
				)
			end
		end
		lampX -= LAMP_SPACING
		lampIndex += 1
	end

	-- Trees around the edge, clear of the benches
	const rng = Random.new(17)
	for _, side in { -1, 1 } do
		for x = backX + 20, frontX - 8, 18 do
			tree(area, Vector3.new(x + rng:NextNumber(-3, 3), 0, side * (halfZ - 6)), rng:NextNumber(0.8, 1.1))
		end
	end

	-- Boundary walls, open where the launch pad joins
	const style = Walls.START_STYLE
	const laneEdge = MapLayout.LANE_HALF_WIDTH + 1
	Walls.build(area, Vector3.new(backX, 0, -halfZ), Vector3.new(backX, 0, halfZ), style)
	for _, side in { -1, 1 } do
		Walls.build(area, Vector3.new(backX, 0, side * halfZ), Vector3.new(frontX, 0, side * halfZ), style)
		Walls.build(area, Vector3.new(frontX, 0, side * halfZ), Vector3.new(frontX, 0, side * laneEdge), style)
	end

	buildBanner(area, frontX)
	area.Parent = parent
end

local function buildLaunchPad(parent: Instance)
	const pad = Instance.new("Model")
	pad.Name = "LaunchPad"
	const center = MapLayout.LAUNCH_PAD_CENTER
	const size = MapLayout.LAUNCH_PAD_SIZE
	const laneEdge = MapLayout.LANE_HALF_WIDTH + 1
	const base =
		ground(pad, center, Vector2.new(size, laneEdge * 2), Color3.fromRGB(62, 66, 82), Enum.Material.Concrete)
	CollectionService:AddTag(base, LAUNCH_PAD_TAG)

	-- Raised round platform with target rings
	const rings = {
		{ Radius = 14, Height = 0.5, Color = Color3.fromRGB(225, 225, 232), Material = Enum.Material.Concrete },
		{ Radius = 12.6, Height = 1, Color = ACCENT, Material = Enum.Material.Neon },
		{ Radius = 12, Height = 1.05, Color = Color3.fromRGB(245, 245, 250), Material = Enum.Material.SmoothPlastic },
		{ Radius = 8.5, Height = 1.08, Color = ACCENT, Material = Enum.Material.SmoothPlastic },
		{ Radius = 7, Height = 1.1, Color = Color3.fromRGB(245, 245, 250), Material = Enum.Material.SmoothPlastic },
		{ Radius = 3.5, Height = 1.12, Color = BANNER, Material = Enum.Material.SmoothPlastic },
	}
	for _, ring in rings do
		const height = ring.Height
		Builder.disc(pad, center + Vector3.new(0, height / 2, 0), ring.Radius, height, ring.Color, {
			Material = ring.Material,
			CanCollide = true,
		})
	end

	-- Light towers at the corners
	for _, x in { -size / 2 + 2, size / 2 - 2 } do
		for _, side in { -1, 1 } do
			const at = Vector3.new(x, 0, side * (laneEdge - 3))
			Builder.column(pad, at, 1.4, 0.8, IRON, METAL)
			Builder.column(pad, at, 0.45, 11, IRON, METAL)
			const light = Builder.ball(pad, at + Vector3.new(0, 11.6, 0), 1.8, ACCENT, NEON)
			Builder.light(light, ACCENT, 22)
		end
	end

	-- Runway between the pad and the first biome
	const runwayStart = center.X + size / 2
	const runwayLength = MapLayout.TRACK_START_X - runwayStart
	const runwayCenter = Vector3.new(runwayStart + runwayLength / 2, 0, 0)
	const firstBiome = BiomeCatalog.get(1)
	ground(
		pad,
		runwayCenter,
		Vector2.new(runwayLength, MapLayout.TRACK_WIDTH),
		firstBiome.GroundColor,
		firstBiome.GroundMaterial
	)
	strip(
		pad,
		runwayCenter,
		Vector2.new(runwayLength, laneEdge * 2),
		0.1,
		Color3.fromRGB(62, 66, 82),
		Enum.Material.Concrete
	)
	-- Chevrons pointing down the lane
	for index = 0, 2 do
		const chevronX = runwayStart + 5 + index * 7
		for _, side in { -1, 1 } do
			Builder.block(
				pad,
				CFrame.new(chevronX, 0.15, side * 2.6) * CFrame.Angles(0, side * math.rad(35), 0),
				Vector3.new(1.4, 0.12, 7),
				ACCENT,
				NEON
			)
		end
	end

	for _, side in { -1, 1 } do
		Walls.build(
			pad,
			Vector3.new(center.X - size / 2, 0, side * laneEdge),
			Vector3.new(MapLayout.TRACK_START_X, 0, side * laneEdge),
			Walls.START_STYLE
		)
	end

	pad.Parent = parent
end

local function buildLane(model: Model, biome: BiomeCatalog.Biome, startX: number)
	const length = MapLayout.SEGMENT_LENGTH
	const laneEdge = MapLayout.LANE_HALF_WIDTH + 1
	const center = Vector3.new(startX + length / 2, 0, 0)
	const laneColor = biome.GroundColor:Lerp(Color3.new(1, 1, 1), 0.12)
	strip(model, center, Vector2.new(length, laneEdge * 2), 0.1, laneColor, biome.GroundMaterial)
	for _, side in { -1, 1 } do
		strip(
			model,
			center + Vector3.new(0, 0, side * (laneEdge - 1.6)),
			Vector2.new(length, 0.8),
			0.12,
			Color3.new(1, 1, 1)
		)
	end
	for dashX = startX + DASH_SPACING / 2, startX + length, DASH_SPACING do
		strip(model, Vector3.new(dashX, 0, 0), Vector2.new(8, 0.9), 0.12, Color3.new(1, 1, 1))
	end

	const wall = Walls.styleFor(biome.Decor)
	for _, side in { -1, 1 } do
		Walls.build(
			model,
			Vector3.new(startX, 0, side * laneEdge),
			Vector3.new(startX + length, 0, side * laneEdge),
			wall
		)
	end
end

local Module = {}

function Module.buildTrack(parent: Instance, decorate: (biomeModel: Model, biome: BiomeCatalog.Biome) -> ())
	for _, biome in BiomeCatalog.List do
		const model = Instance.new("Model")
		model.Name = biome.Name
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

		const startX = MapLayout.segmentStartX(biome.Index)
		ground(
			model,
			Vector3.new(startX + MapLayout.SEGMENT_LENGTH / 2, 0, 0),
			Vector2.new(MapLayout.SEGMENT_LENGTH, MapLayout.TRACK_WIDTH),
			biome.GroundColor,
			biome.GroundMaterial
		)
		buildLane(model, biome, startX)

		-- Entrance arch with the biome's name and distance, outside the walls
		const archHalfWidth = MapLayout.LANE_HALF_WIDTH + 6
		for _, side in { -1, 1 } do
			Builder.block(
				model,
				CFrame.new(startX, 13, side * archHalfWidth),
				Vector3.new(3, 26, 3),
				biome.EggColor,
				{ Material = Enum.Material.SmoothPlastic, CanCollide = true }
			)
		end
		const signCenter = Vector3.new(startX, 24, 0)
		Builder.sign(
			model,
			CFrame.lookAt(signCenter, signCenter - Vector3.xAxis),
			Vector3.new(archHalfWidth * 2 + 3, 8, 1.5),
			biome.GroundColor:Lerp(Color3.new(0, 0, 0), 0.35),
			{ biome.Name, NumberFormat.distance(biome.Start) }
		)

		decorate(model, biome)
		model.Parent = parent
	end

	-- Cap the far end of the lane
	const endX = MapLayout.segmentStartX(#BiomeCatalog.List + 1)
	const laneEdge = MapLayout.LANE_HALF_WIDTH + 1
	const lastBiome = BiomeCatalog.get(#BiomeCatalog.List)
	Walls.build(
		parent,
		Vector3.new(endX, 0, -laneEdge),
		Vector3.new(endX, 0, laneEdge),
		Walls.styleFor(lastBiome.Decor)
	)
end

function Module.buildAreas(parent: Instance)
	buildStartArea(parent)
	buildLaunchPad(parent)
end

return Module
