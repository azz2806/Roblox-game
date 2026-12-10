--!strict
const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")
const MapLayout = require("@game/ServerScriptService/Modules/Catalogs/MapLayout")

const Builder = require("./_Builder")

type DecorKind = BiomeCatalog.DecorKind
-- Builds one decoration standing on the ground point at
type Item = (parent: Instance, rng: Random, at: Vector3) -> ()

type Theme = {
	-- Small items scattered along both sides of the lane
	Items: { Item },
	-- Large landmarks near the outer edges
	Features: { Item },
	-- Floating items high above the track, for space biomes
	Sky: { Item }?,
	-- One centerpiece over the far end of the lane
	Landmark: Item?,
}

const NEON = { Material = Enum.Material.Neon }
const SMALL_ITEMS_PER_SEGMENT = 34
const FEATURES_PER_SEGMENT = 7
const SKY_ITEMS_PER_SEGMENT = 26

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function pick<T>(rng: Random, list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

local function up(at: Vector3, height: number): Vector3
	return at + Vector3.new(0, height, 0)
end

local function roundTree(trunk: Color3, leaves: { Color3 }): Item
	return function(parent, rng, at)
		const height = rng:NextNumber(7, 12)
		Builder.column(parent, at, 0.8, height, trunk, { Material = Enum.Material.Wood })
		const leafColor = pick(rng, leaves)
		Builder.ball(parent, up(at, height + 2), rng:NextNumber(7, 10), leafColor, { Material = Enum.Material.Grass })
		Builder.ball(parent, up(at, height), rng:NextNumber(5, 7), leafColor, { Material = Enum.Material.Grass })
	end
end

local function pineTree(trunk: Color3, leaves: Color3): Item
	return function(parent, rng, at)
		const height = rng:NextNumber(10, 16)
		Builder.column(parent, at, 0.7, 3, trunk, { Material = Enum.Material.Wood })
		Builder.cone(parent, up(at, 3), rng:NextNumber(3.5, 5), height, leaves, 5, { Material = Enum.Material.Grass })
	end
end

local function rock(colors: { Color3 }, minSize: number, maxSize: number): Item
	return function(parent, rng, at)
		const size = rng:NextNumber(minSize, maxSize)
		Builder.block(
			parent,
			CFrame.new(up(at, size * 0.3))
				* CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 6), rng:NextNumber(0, 1)),
			Vector3.new(size, size * 0.8, size * 0.9),
			pick(rng, colors),
			{ Material = Enum.Material.Rock }
		)
	end
end

local function bush(colors: { Color3 }): Item
	return function(parent, rng, at)
		const size = rng:NextNumber(3, 5)
		Builder.ball(parent, up(at, size * 0.3), size, pick(rng, colors), { Material = Enum.Material.Grass })
	end
end

local function flowers(colors: { Color3 }): Item
	return function(parent, rng, at)
		for _ = 1, 4 do
			const spot = at + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))
			Builder.column(parent, spot, 0.12, 1.2, rgb(60, 150, 50))
			Builder.ball(parent, up(spot, 1.3), 0.8, pick(rng, colors))
		end
	end
end

local function igloo(parent: Instance, rng: Random, at: Vector3)
	const size = rng:NextNumber(12, 16)
	Builder.ball(parent, at, size, rgb(240, 248, 255), { Material = Enum.Material.Ice })
	Builder.column(
		parent,
		at + Vector3.new(size * 0.45, 0, 0),
		2.2,
		3.5,
		rgb(230, 240, 250),
		{ Material = Enum.Material.Ice }
	)
	Builder.block(
		parent,
		CFrame.new(at + Vector3.new(size * 0.55, 1.4, 0)),
		Vector3.new(0.4, 2.8, 2.4),
		rgb(40, 50, 70)
	)
end

local function pyramid(parent: Instance, rng: Random, at: Vector3)
	const size = rng:NextNumber(26, 36)
	const steps = 7
	const stepHeight = size * 0.09
	for step = 0, steps - 1 do
		const width = size * (1 - step / steps)
		Builder.block(
			parent,
			CFrame.new(up(at, stepHeight * (step + 0.5))),
			Vector3.new(width, stepHeight, width),
			rgb(225, 190, 120):Lerp(rgb(200, 160, 95), step / steps),
			{ Material = Enum.Material.Sandstone }
		)
	end
end

local function cactus(parent: Instance, rng: Random, at: Vector3)
	const height = rng:NextNumber(6, 10)
	const green = rgb(70, 150, 70)
	Builder.column(parent, at, 0.9, height, green, { Material = Enum.Material.Grass })
	for _, side in { -1, 1 } do
		const armHeight = height * rng:NextNumber(0.4, 0.65)
		Builder.block(
			parent,
			CFrame.new(up(at, armHeight) + Vector3.new(side * 1.5, 0, 0)),
			Vector3.new(2, 0.9, 0.9),
			green
		)
		Builder.column(parent, up(at, armHeight) + Vector3.new(side * 2.3, 0, 0), 0.6, 2.5, green)
	end
end

local function palmTree(parent: Instance, rng: Random, at: Vector3)
	const height = rng:NextNumber(12, 16)
	const lean = rng:NextNumber(-0.25, 0.25)
	const top = up(at, height) + Vector3.new(lean * height, 0, 0)
	const trunkCFrame = CFrame.lookAt((at + top) / 2, top) * CFrame.Angles(0, math.pi / 2, 0)
	Builder.part(
		parent,
		Enum.PartType.Cylinder,
		trunkCFrame,
		Vector3.new(height, 1.4, 1.4),
		rgb(150, 110, 70),
		{ Material = Enum.Material.Wood }
	)
	for leaf = 1, 6 do
		const angle = leaf * math.pi / 3
		Builder.block(
			parent,
			CFrame.new(top) * CFrame.Angles(0, angle, 0) * CFrame.new(3.5, -0.8, 0) * CFrame.Angles(0, 0, -0.35),
			Vector3.new(8, 0.4, 2.2),
			rgb(60, 170, 70),
			{ Material = Enum.Material.Grass }
		)
	end
	Builder.ball(parent, top + Vector3.new(0, -0.8, 0), 1.6, rgb(120, 80, 40))
end

local function beachUmbrella(parent: Instance, rng: Random, at: Vector3)
	Builder.column(parent, at, 0.2, 7, rgb(240, 240, 240))
	Builder.cone(parent, up(at, 6), 5, 1.6, pick(rng, { rgb(255, 80, 80), rgb(80, 150, 255), rgb(255, 210, 60) }), 3)
	Builder.block(
		parent,
		CFrame.new(at + Vector3.new(3, 0.2, 0)),
		Vector3.new(5, 0.3, 2.5),
		pick(rng, { rgb(255, 120, 160), rgb(120, 220, 255) })
	)
end

local function sandCastle(parent: Instance, _rng: Random, at: Vector3)
	const sand = rgb(235, 210, 150)
	Builder.block(parent, CFrame.new(up(at, 1.5)), Vector3.new(6, 3, 6), sand, { Material = Enum.Material.Sand })
	for _, offset in { Vector3.new(-3, 0, -3), Vector3.new(3, 0, -3), Vector3.new(-3, 0, 3), Vector3.new(3, 0, 3) } do
		Builder.column(parent, at + offset, 1.2, 4.5, sand, { Material = Enum.Material.Sand })
	end
end

local function jungleTree(parent: Instance, rng: Random, at: Vector3)
	const height = rng:NextNumber(16, 22)
	Builder.column(parent, at, 1.4, height, rgb(90, 65, 40), { Material = Enum.Material.Wood })
	for _ = 1, 4 do
		Builder.ball(
			parent,
			up(at, height) + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-2, 2), rng:NextNumber(-4, 4)),
			rng:NextNumber(7, 10),
			pick(rng, { rgb(40, 120, 40), rgb(30, 100, 35), rgb(55, 140, 50) }),
			{ Material = Enum.Material.Grass }
		)
	end
end

local function acaciaTree(parent: Instance, rng: Random, at: Vector3)
	const height = rng:NextNumber(9, 12)
	Builder.column(parent, at, 0.7, height, rgb(110, 80, 50), { Material = Enum.Material.Wood })
	Builder.disc(
		parent,
		up(at, height + 0.6),
		rng:NextNumber(6, 8),
		1.6,
		rgb(110, 140, 50),
		{ Material = Enum.Material.Grass }
	)
end

local function termiteMound(parent: Instance, rng: Random, at: Vector3)
	Builder.cone(
		parent,
		at,
		rng:NextNumber(2, 3),
		rng:NextNumber(6, 9),
		rgb(175, 120, 70),
		6,
		{ Material = Enum.Material.Ground }
	)
end

local function deadTree(parent: Instance, rng: Random, at: Vector3)
	const height = rng:NextNumber(8, 12)
	const bark = rgb(85, 75, 60)
	Builder.column(parent, at, 0.7, height, bark, { Material = Enum.Material.Wood })
	for branch = 1, 3 do
		Builder.block(
			parent,
			CFrame.new(up(at, height * (0.5 + branch * 0.12)))
				* CFrame.Angles(0, branch * 2, 0.6)
				* CFrame.new(1.8, 0, 0),
			Vector3.new(3.6, 0.4, 0.4),
			bark,
			{ Material = Enum.Material.Wood }
		)
	end
end

local function mushroom(parent: Instance, rng: Random, at: Vector3)
	const height = rng:NextNumber(2, 4)
	Builder.column(parent, at, 0.4, height, rgb(240, 230, 210))
	Builder.ball(parent, up(at, height), rng:NextNumber(2.5, 4), pick(rng, { rgb(220, 50, 50), rgb(160, 90, 200) }))
end

local function lilyPond(parent: Instance, rng: Random, at: Vector3)
	Builder.disc(
		parent,
		up(at, 0.05),
		rng:NextNumber(5, 7),
		0.2,
		rgb(60, 90, 80),
		{ Material = Enum.Material.Glass, Transparency = 0.2 }
	)
	for _ = 1, 3 do
		Builder.disc(
			parent,
			at + Vector3.new(rng:NextNumber(-3, 3), 0.2, rng:NextNumber(-3, 3)),
			1,
			0.15,
			rgb(70, 160, 60)
		)
	end
end

local function mountain(parent: Instance, rng: Random, at: Vector3)
	const radius = rng:NextNumber(16, 22)
	const height = rng:NextNumber(40, 60)
	Builder.cone(parent, at, radius, height * 0.75, rgb(115, 115, 125), 8, { Material = Enum.Material.Rock })
	Builder.cone(
		parent,
		up(at, height * 0.75),
		radius * 0.25,
		height * 0.25,
		rgb(245, 248, 255),
		3,
		{ Material = Enum.Material.Snow }
	)
end

local function volcano(parent: Instance, rng: Random, at: Vector3)
	const radius = rng:NextNumber(18, 24)
	const height = rng:NextNumber(30, 40)
	Builder.cone(parent, at, radius, height, rgb(60, 45, 40), 8, { Material = Enum.Material.Basalt })
	const lava = Builder.disc(parent, up(at, height + 0.2), radius * 0.2, 0.5, rgb(255, 100, 20), NEON)
	const light = Instance.new("PointLight")
	light.Color = rgb(255, 120, 40)
	light.Range = 30
	light.Brightness = 3
	light.Parent = lava
end

local function lavaRock(parent: Instance, rng: Random, at: Vector3)
	rock({ rgb(50, 40, 40), rgb(70, 50, 45) }, 3, 6)(parent, rng, at)
	Builder.disc(parent, up(at, 0.08), rng:NextNumber(1.5, 3), 0.15, rgb(255, 90, 20), NEON)
end

local function mesa(parent: Instance, rng: Random, at: Vector3)
	const width = rng:NextNumber(18, 28)
	const height = rng:NextNumber(18, 30)
	for layer = 0, 2 do
		Builder.block(
			parent,
			CFrame.new(up(at, height * (layer + 0.5) / 3)),
			Vector3.new(width * (1 - layer * 0.12), height / 3, width * 0.7 * (1 - layer * 0.12)),
			({ rgb(185, 90, 50), rgb(205, 115, 65), rgb(170, 80, 45) })[layer + 1],
			{ Material = Enum.Material.Sandstone }
		)
	end
end

local function leafPile(parent: Instance, rng: Random, at: Vector3)
	Builder.ball(
		parent,
		at,
		rng:NextNumber(3, 4.5),
		pick(rng, { rgb(230, 120, 30), rgb(200, 60, 30), rgb(240, 180, 40) }),
		{ Material = Enum.Material.Grass }
	)
end

local function toriiGate(parent: Instance, _rng: Random, at: Vector3)
	const red = rgb(210, 40, 40)
	for _, side in { -1, 1 } do
		Builder.column(parent, at + Vector3.new(0, 0, side * 5), 0.7, 12, red)
	end
	Builder.block(parent, CFrame.new(up(at, 12)), Vector3.new(1.4, 1.2, 15), rgb(40, 30, 30))
	Builder.block(parent, CFrame.new(up(at, 9.5)), Vector3.new(1, 0.8, 12), red)
end

local function lantern(parent: Instance, _rng: Random, at: Vector3)
	Builder.column(parent, at, 0.2, 3, rgb(60, 50, 50))
	const glow = Builder.block(parent, CFrame.new(up(at, 3.8)), Vector3.new(1.4, 1.6, 1.4), rgb(255, 120, 90), NEON)
	const light = Instance.new("PointLight")
	light.Color = rgb(255, 150, 110)
	light.Range = 10
	light.Parent = glow
end

local function coral(parent: Instance, rng: Random, at: Vector3)
	const color = pick(rng, { rgb(255, 110, 120), rgb(255, 170, 60), rgb(190, 90, 230), rgb(60, 220, 200) })
	for _ = 1, 4 do
		Builder.column(
			parent,
			at + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5)),
			rng:NextNumber(0.3, 0.6),
			rng:NextNumber(2, 6),
			color,
			{ Material = Enum.Material.Pebble }
		)
	end
end

local function bubbles(parent: Instance, rng: Random, at: Vector3)
	for _ = 1, 5 do
		Builder.ball(
			parent,
			at + Vector3.new(rng:NextNumber(-2, 2), rng:NextNumber(3, 14), rng:NextNumber(-2, 2)),
			rng:NextNumber(0.6, 1.6),
			rgb(200, 240, 255),
			{ Material = Enum.Material.Glass, Transparency = 0.5 }
		)
	end
end

local function building(parent: Instance, rng: Random, at: Vector3)
	const width = rng:NextNumber(12, 18)
	const height = rng:NextNumber(30, 70)
	Builder.block(
		parent,
		CFrame.new(up(at, height / 2)),
		Vector3.new(width, height, width),
		pick(rng, {
			rgb(50, 50, 65),
			rgb(40, 45, 60),
			rgb(65, 60, 75),
		}),
		{ Material = Enum.Material.Concrete }
	)
	const windowColor = pick(rng, { rgb(80, 220, 255), rgb(255, 80, 200), rgb(255, 210, 80) })
	for floor = 1, math.floor(height / 8) do
		Builder.block(
			parent,
			CFrame.new(up(at, floor * 8 - 2)),
			Vector3.new(width + 0.2, 0.6, width + 0.2),
			windowColor,
			NEON
		)
	end
end

local function streetLamp(parent: Instance, _rng: Random, at: Vector3)
	Builder.column(parent, at, 0.25, 9, rgb(50, 50, 55))
	const bulb = Builder.ball(parent, up(at, 9.4), 1.3, rgb(255, 240, 200), NEON)
	const light = Instance.new("PointLight")
	light.Range = 14
	light.Parent = bulb
end

local function car(parent: Instance, rng: Random, at: Vector3)
	const body = pick(rng, { rgb(220, 40, 40), rgb(40, 120, 220), rgb(240, 240, 240), rgb(250, 200, 40) })
	Builder.block(parent, CFrame.new(up(at, 1.3)), Vector3.new(7, 1.6, 3.4), body)
	Builder.block(
		parent,
		CFrame.new(up(at, 2.6)),
		Vector3.new(3.6, 1.2, 3),
		rgb(60, 80, 100),
		{ Material = Enum.Material.Glass }
	)
end

local function crater(parent: Instance, rng: Random, at: Vector3)
	const radius = rng:NextNumber(4, 8)
	Builder.disc(parent, up(at, 0.05), radius, 0.3, rgb(160, 160, 165), { Material = Enum.Material.Slate })
	Builder.disc(parent, up(at, 0.1), radius * 0.7, 0.3, rgb(120, 120, 125), { Material = Enum.Material.Slate })
end

local function flag(parent: Instance, _rng: Random, at: Vector3)
	Builder.column(parent, at, 0.15, 8, rgb(220, 220, 220))
	Builder.block(parent, CFrame.new(up(at, 7) + Vector3.new(1.8, 0, 0)), Vector3.new(3.4, 2, 0.1), rgb(255, 255, 255))
end

local function rover(parent: Instance, _rng: Random, at: Vector3)
	Builder.block(
		parent,
		CFrame.new(up(at, 1.8)),
		Vector3.new(4, 1.2, 3),
		rgb(220, 220, 220),
		{ Material = Enum.Material.Metal }
	)
	for _, offset in
		{
			Vector3.new(-1.5, 0.7, -1.7),
			Vector3.new(1.5, 0.7, -1.7),
			Vector3.new(-1.5, 0.7, 1.7),
			Vector3.new(1.5, 0.7, 1.7),
		}
	do
		Builder.ball(parent, at + offset, 1.4, rgb(40, 40, 40))
	end
	Builder.column(parent, up(at, 2.4), 0.1, 2, rgb(200, 200, 200))
	Builder.disc(parent, up(at, 4.5), 0.8, 0.2, rgb(240, 240, 240))
end

local function floatingRock(minHeight: number, maxHeight: number): Item
	return function(parent, rng, at)
		const size = rng:NextNumber(3, 9)
		Builder.block(
			parent,
			CFrame.new(up(at, rng:NextNumber(minHeight, maxHeight)))
				* CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
			Vector3.new(size, size * 0.8, size * 0.9),
			pick(rng, { rgb(95, 90, 85), rgb(120, 110, 100), rgb(70, 65, 60) }),
			{ Material = Enum.Material.Rock }
		)
	end
end

local function crystal(colors: { Color3 }): Item
	return function(parent, rng, at)
		const height = rng:NextNumber(4, 9)
		Builder.block(
			parent,
			CFrame.new(up(at, height / 2))
				* CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 6), rng:NextNumber(-0.2, 0.2)),
			Vector3.new(1.5, height, 1.5),
			pick(rng, colors),
			NEON
		)
	end
end

local function glowCloud(colors: { Color3 }): Item
	return function(parent, rng, at)
		const center = up(at, rng:NextNumber(20, 60))
		const color = pick(rng, colors)
		for _ = 1, 3 do
			Builder.ball(
				parent,
				center + Vector3.new(rng:NextNumber(-6, 6), rng:NextNumber(-3, 3), rng:NextNumber(-6, 6)),
				rng:NextNumber(8, 16),
				color,
				{ Material = Enum.Material.Neon, Transparency = 0.75 }
			)
		end
	end
end

local function star(parent: Instance, rng: Random, at: Vector3)
	Builder.ball(parent, up(at, rng:NextNumber(30, 110)), rng:NextNumber(0.6, 1.6), rgb(255, 255, 240), NEON)
end

local function planet(parent: Instance, rng: Random, at: Vector3)
	const size = rng:NextNumber(14, 30)
	const center = up(at, rng:NextNumber(35, 70))
	Builder.ball(
		parent,
		center,
		size,
		pick(rng, {
			rgb(230, 150, 80),
			rgb(90, 160, 255),
			rgb(200, 90, 200),
			rgb(120, 220, 160),
		}),
		{ Material = Enum.Material.SmoothPlastic }
	)
	if rng:NextNumber() < 0.5 then
		Builder.part(
			parent,
			Enum.PartType.Cylinder,
			CFrame.new(center) * CFrame.Angles(0.35, 0, math.pi / 2),
			Vector3.new(0.4, size * 1.8, size * 1.8),
			rgb(230, 210, 170),
			{ Transparency = 0.4 }
		)
	end
end

local function blackHole(parent: Instance, _rng: Random, at: Vector3)
	const center = up(at, 55)
	Builder.part(
		parent,
		Enum.PartType.Cylinder,
		CFrame.new(center) * CFrame.Angles(0.3, 0, math.pi / 2),
		Vector3.new(0.6, 80, 80),
		rgb(255, 120, 20),
		NEON
	)
	Builder.part(
		parent,
		Enum.PartType.Cylinder,
		CFrame.new(center) * CFrame.Angles(0.3, 0, math.pi / 2),
		Vector3.new(0.8, 56, 56),
		rgb(255, 220, 120),
		NEON
	)
	Builder.ball(parent, center, 44, rgb(0, 0, 0))
end

local function debris(parent: Instance, rng: Random, at: Vector3)
	floatingRock(4, 30)(parent, rng, at)
	Builder.ball(parent, up(at, rng:NextNumber(5, 25)), 0.8, rgb(255, 140, 40), NEON)
end

const THEMES: { [DecorKind]: Theme } = {
	Grasslands = {
		Items = {
			roundTree(rgb(110, 75, 45), { rgb(80, 170, 60), rgb(95, 190, 70) }),
			bush({ rgb(70, 160, 60), rgb(90, 180, 70) }),
			flowers({ rgb(255, 90, 90), rgb(255, 220, 60), rgb(200, 120, 255), rgb(255, 255, 255) }),
			rock({ rgb(140, 140, 140) }, 2, 4),
		},
		Features = { roundTree(rgb(110, 75, 45), { rgb(70, 160, 55) }) },
	},
	Tundra = {
		Items = {
			pineTree(rgb(90, 70, 50), rgb(225, 240, 245)),
			rock({ rgb(200, 230, 255) }, 2, 5),
			bush({ rgb(235, 245, 255) }),
		},
		Features = { igloo },
	},
	Desert = {
		Items = { cactus, rock({ rgb(205, 170, 110), rgb(185, 150, 95) }, 2, 5) },
		Features = { pyramid },
	},
	Beach = {
		Items = { palmTree, beachUmbrella, sandCastle },
		Features = { palmTree },
	},
	Jungle = {
		Items = {
			jungleTree,
			bush({ rgb(40, 130, 40), rgb(60, 150, 50) }),
			flowers({ rgb(255, 60, 120), rgb(255, 150, 0) }),
		},
		Features = { jungleTree },
	},
	Savanna = {
		Items = { acaciaTree, termiteMound, rock({ rgb(170, 140, 100) }, 2, 4) },
		Features = { acaciaTree },
	},
	Swamp = {
		Items = { deadTree, mushroom, lilyPond },
		Features = { deadTree },
	},
	Mountains = {
		Items = { pineTree(rgb(80, 60, 45), rgb(50, 100, 60)), rock({ rgb(120, 120, 128), rgb(100, 100, 108) }, 3, 6) },
		Features = { mountain },
	},
	Volcano = {
		Items = { lavaRock, rock({ rgb(45, 35, 35) }, 2, 5) },
		Features = { volcano },
	},
	Canyon = {
		Items = { cactus, rock({ rgb(180, 90, 55), rgb(160, 80, 50) }, 3, 6) },
		Features = { mesa },
	},
	Autumn = {
		Items = {
			roundTree(rgb(100, 70, 45), { rgb(230, 120, 30), rgb(200, 60, 30), rgb(240, 180, 40) }),
			leafPile,
			mushroom,
		},
		Features = { roundTree(rgb(100, 70, 45), { rgb(220, 100, 30) }) },
	},
	Blossom = {
		Items = { roundTree(rgb(80, 50, 45), { rgb(255, 180, 210), rgb(255, 160, 200), rgb(255, 210, 230) }), lantern },
		Features = { toriiGate },
	},
	Reef = {
		Items = { coral, bubbles, rock({ rgb(240, 230, 210), rgb(255, 200, 190) }, 1, 2) },
		Features = { coral },
	},
	City = {
		Items = { streetLamp, car },
		Features = { building },
	},
	Moon = {
		Items = { crater, rock({ rgb(170, 170, 175) }, 2, 5), flag },
		Features = { crater },
		Sky = { star },
	},
	Mars = {
		Items = { rock({ rgb(170, 70, 40), rgb(140, 60, 35) }, 2, 6), rover, crater },
		Features = { mesa },
		Sky = { star },
	},
	Asteroids = {
		Items = { floatingRock(2, 12), crater },
		Features = { floatingRock(10, 40) },
		Sky = { star, floatingRock(30, 90) },
	},
	Nebula = {
		Items = { crystal({ rgb(200, 100, 255), rgb(255, 120, 220), rgb(120, 180, 255) }) },
		Features = { crystal({ rgb(220, 120, 255) }) },
		Sky = { star, glowCloud({ rgb(200, 90, 255), rgb(255, 100, 200), rgb(90, 140, 255) }) },
	},
	Galaxy = {
		Items = { crystal({ rgb(90, 140, 255), rgb(255, 255, 255) }) },
		Features = { planet },
		Sky = { star, planet },
	},
	BlackHole = {
		Items = { debris, crystal({ rgb(255, 120, 30) }) },
		Features = { debris },
		Sky = { star, debris },
		Landmark = blackHole,
	},
}

local function sideZ(rng: Random, minDistance: number, maxDistance: number): number
	const side = if rng:NextNumber() < 0.5 then -1 else 1
	return side * rng:NextNumber(minDistance, maxDistance)
end

local Module = {}

--[[
	Fills one biome's track segment with its decorations. The same seed always
	builds the same scenery.
]]
function Module.build(parent: Instance, biome: BiomeCatalog.Biome)
	const theme = THEMES[biome.Decor]
	const rng = Random.new(biome.Index * 7919)
	const startX = MapLayout.segmentStartX(biome.Index)
	const length = MapLayout.SEGMENT_LENGTH
	const halfWidth = MapLayout.TRACK_WIDTH / 2

	for _ = 1, SMALL_ITEMS_PER_SEGMENT do
		const at = Vector3.new(
			startX + rng:NextNumber(20, length - 10),
			0,
			sideZ(rng, MapLayout.LANE_HALF_WIDTH + 6, halfWidth - 22)
		)
		pick(rng, theme.Items)(parent, rng, at)
	end

	for index = 1, FEATURES_PER_SEGMENT do
		const at = Vector3.new(
			startX + (index - 0.5) * length / FEATURES_PER_SEGMENT + rng:NextNumber(-15, 15),
			0,
			sideZ(rng, halfWidth - 16, halfWidth - 6)
		)
		pick(rng, theme.Features)(parent, rng, at)
	end

	if theme.Sky then
		for _ = 1, SKY_ITEMS_PER_SEGMENT do
			const at = Vector3.new(startX + rng:NextNumber(0, length), 0, sideZ(rng, 20, halfWidth + 60))
			pick(rng, theme.Sky)(parent, rng, at)
		end
	end

	if theme.Landmark then
		theme.Landmark(parent, rng, Vector3.new(startX + length * 0.75, 0, 0))
	end
end

return Module
