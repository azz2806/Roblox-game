--!strict
export type DecorKind =
	"Grasslands"
	| "Tundra"
	| "Desert"
	| "Beach"
	| "Jungle"
	| "Savanna"
	| "Swamp"
	| "Mountains"
	| "Volcano"
	| "Canyon"
	| "Autumn"
	| "Blossom"
	| "Reef"
	| "City"
	| "Moon"
	| "Mars"
	| "Asteroids"
	| "Nebula"
	| "Galaxy"
	| "BlackHole"

export type Biome = {
	Index: number,
	Name: string,
	-- Throw distance (meters) where this biome begins
	Start: number,
	-- Coins for a bomb that lands here, before multipliers
	Coins: number,
	GroundColor: Color3,
	GroundMaterial: Enum.Material,
	EggColor: Color3,
	Decor: DecorKind,
	ClockTime: number,
	Ambient: Color3,
	FogColor: Color3,
}

type BiomeDefinition = {
	Name: string,
	GroundColor: Color3,
	GroundMaterial: Enum.Material,
	EggColor: Color3,
	Decor: DecorKind,
	ClockTime: number,
	Ambient: Color3,
	FogColor: Color3,
}

-- Each biome starts this many times farther than the one before
const DISTANCE_GROWTH = 5
const SECOND_BIOME_START = 100
const FIRST_BIOME_COINS = 5
-- Each biome pays this many times more coins than the one before
const COIN_GROWTH = 3

const DAY_AMBIENT = Color3.fromRGB(140, 140, 140)
const SPACE_AMBIENT = Color3.fromRGB(90, 90, 120)

const DEFINITIONS: { BiomeDefinition } = {
	{
		Name = "Grasslands",
		GroundColor = Color3.fromRGB(100, 190, 80),
		GroundMaterial = Enum.Material.Grass,
		EggColor = Color3.fromRGB(150, 230, 120),
		Decor = "Grasslands",
		ClockTime = 14,
		Ambient = DAY_AMBIENT,
		FogColor = Color3.fromRGB(190, 225, 255),
	},
	{
		Name = "Frozen Tundra",
		GroundColor = Color3.fromRGB(235, 245, 255),
		GroundMaterial = Enum.Material.Snow,
		EggColor = Color3.fromRGB(190, 230, 255),
		Decor = "Tundra",
		ClockTime = 13,
		Ambient = Color3.fromRGB(150, 165, 190),
		FogColor = Color3.fromRGB(220, 235, 255),
	},
	{
		Name = "Desert",
		GroundColor = Color3.fromRGB(235, 200, 130),
		GroundMaterial = Enum.Material.Sand,
		EggColor = Color3.fromRGB(240, 210, 140),
		Decor = "Desert",
		ClockTime = 13.5,
		Ambient = Color3.fromRGB(170, 150, 120),
		FogColor = Color3.fromRGB(255, 230, 180),
	},
	{
		Name = "Sunny Beach",
		GroundColor = Color3.fromRGB(245, 225, 165),
		GroundMaterial = Enum.Material.Sand,
		EggColor = Color3.fromRGB(110, 210, 230),
		Decor = "Beach",
		ClockTime = 15,
		Ambient = DAY_AMBIENT,
		FogColor = Color3.fromRGB(180, 230, 255),
	},
	{
		Name = "Jungle",
		GroundColor = Color3.fromRGB(55, 130, 45),
		GroundMaterial = Enum.Material.Grass,
		EggColor = Color3.fromRGB(60, 160, 70),
		Decor = "Jungle",
		ClockTime = 12,
		Ambient = Color3.fromRGB(110, 140, 100),
		FogColor = Color3.fromRGB(170, 210, 160),
	},
	{
		Name = "Savanna",
		GroundColor = Color3.fromRGB(200, 170, 85),
		GroundMaterial = Enum.Material.Grass,
		EggColor = Color3.fromRGB(230, 170, 70),
		Decor = "Savanna",
		ClockTime = 16.5,
		Ambient = Color3.fromRGB(170, 140, 100),
		FogColor = Color3.fromRGB(255, 210, 150),
	},
	{
		Name = "Murky Swamp",
		GroundColor = Color3.fromRGB(75, 95, 55),
		GroundMaterial = Enum.Material.Mud,
		EggColor = Color3.fromRGB(110, 130, 70),
		Decor = "Swamp",
		ClockTime = 17.5,
		Ambient = Color3.fromRGB(100, 115, 90),
		FogColor = Color3.fromRGB(130, 150, 110),
	},
	{
		Name = "Mountains",
		GroundColor = Color3.fromRGB(120, 125, 130),
		GroundMaterial = Enum.Material.Rock,
		EggColor = Color3.fromRGB(160, 170, 185),
		Decor = "Mountains",
		ClockTime = 11,
		Ambient = Color3.fromRGB(140, 145, 160),
		FogColor = Color3.fromRGB(200, 210, 225),
	},
	{
		Name = "Volcano",
		GroundColor = Color3.fromRGB(50, 40, 40),
		GroundMaterial = Enum.Material.Basalt,
		EggColor = Color3.fromRGB(255, 90, 30),
		Decor = "Volcano",
		ClockTime = 18.3,
		Ambient = Color3.fromRGB(150, 80, 60),
		FogColor = Color3.fromRGB(120, 50, 30),
	},
	{
		Name = "Red Canyon",
		GroundColor = Color3.fromRGB(190, 95, 55),
		GroundMaterial = Enum.Material.Sandstone,
		EggColor = Color3.fromRGB(210, 110, 70),
		Decor = "Canyon",
		ClockTime = 16,
		Ambient = Color3.fromRGB(170, 120, 100),
		FogColor = Color3.fromRGB(240, 180, 140),
	},
	{
		Name = "Autumn Forest",
		GroundColor = Color3.fromRGB(150, 110, 50),
		GroundMaterial = Enum.Material.Grass,
		EggColor = Color3.fromRGB(235, 130, 40),
		Decor = "Autumn",
		ClockTime = 15.5,
		Ambient = Color3.fromRGB(160, 130, 100),
		FogColor = Color3.fromRGB(240, 200, 150),
	},
	{
		Name = "Cherry Blossom Valley",
		GroundColor = Color3.fromRGB(130, 185, 100),
		GroundMaterial = Enum.Material.Grass,
		EggColor = Color3.fromRGB(255, 175, 210),
		Decor = "Blossom",
		ClockTime = 9,
		Ambient = Color3.fromRGB(160, 140, 150),
		FogColor = Color3.fromRGB(255, 220, 235),
	},
	{
		Name = "Coral Reef",
		GroundColor = Color3.fromRGB(80, 170, 190),
		GroundMaterial = Enum.Material.Sand,
		EggColor = Color3.fromRGB(255, 120, 110),
		Decor = "Reef",
		ClockTime = 12,
		Ambient = Color3.fromRGB(80, 140, 170),
		FogColor = Color3.fromRGB(60, 150, 190),
	},
	{
		Name = "Neon City",
		GroundColor = Color3.fromRGB(60, 60, 70),
		GroundMaterial = Enum.Material.Asphalt,
		EggColor = Color3.fromRGB(80, 220, 255),
		Decor = "City",
		ClockTime = 20.5,
		Ambient = Color3.fromRGB(110, 100, 140),
		FogColor = Color3.fromRGB(60, 40, 90),
	},
	{
		Name = "The Moon",
		GroundColor = Color3.fromRGB(190, 190, 195),
		GroundMaterial = Enum.Material.Slate,
		EggColor = Color3.fromRGB(220, 220, 230),
		Decor = "Moon",
		ClockTime = 0,
		Ambient = SPACE_AMBIENT,
		FogColor = Color3.fromRGB(10, 10, 20),
	},
	{
		Name = "Mars",
		GroundColor = Color3.fromRGB(180, 80, 45),
		GroundMaterial = Enum.Material.Ground,
		EggColor = Color3.fromRGB(220, 95, 50),
		Decor = "Mars",
		ClockTime = 0,
		Ambient = Color3.fromRGB(130, 80, 70),
		FogColor = Color3.fromRGB(60, 25, 15),
	},
	{
		Name = "Asteroid Belt",
		GroundColor = Color3.fromRGB(95, 90, 85),
		GroundMaterial = Enum.Material.Rock,
		EggColor = Color3.fromRGB(150, 140, 125),
		Decor = "Asteroids",
		ClockTime = 0,
		Ambient = SPACE_AMBIENT,
		FogColor = Color3.fromRGB(5, 5, 15),
	},
	{
		Name = "Nebula",
		GroundColor = Color3.fromRGB(110, 50, 150),
		GroundMaterial = Enum.Material.Glass,
		EggColor = Color3.fromRGB(200, 100, 255),
		Decor = "Nebula",
		ClockTime = 0,
		Ambient = Color3.fromRGB(130, 80, 160),
		FogColor = Color3.fromRGB(40, 10, 60),
	},
	{
		Name = "Galaxy",
		GroundColor = Color3.fromRGB(25, 30, 80),
		GroundMaterial = Enum.Material.Glass,
		EggColor = Color3.fromRGB(80, 120, 255),
		Decor = "Galaxy",
		ClockTime = 0,
		Ambient = Color3.fromRGB(90, 100, 170),
		FogColor = Color3.fromRGB(10, 10, 40),
	},
	{
		Name = "Black Hole",
		GroundColor = Color3.fromRGB(15, 10, 20),
		GroundMaterial = Enum.Material.Glass,
		EggColor = Color3.fromRGB(40, 20, 50),
		Decor = "BlackHole",
		ClockTime = 0,
		Ambient = Color3.fromRGB(70, 50, 90),
		FogColor = Color3.fromRGB(0, 0, 0),
	},
}

const LIST: { Biome } = {}
for index, definition in DEFINITIONS do
	table.insert(LIST, {
		Index = index,
		Name = definition.Name,
		Start = if index == 1 then 0 else SECOND_BIOME_START * DISTANCE_GROWTH ^ (index - 2),
		Coins = FIRST_BIOME_COINS * COIN_GROWTH ^ (index - 1),
		GroundColor = definition.GroundColor,
		GroundMaterial = definition.GroundMaterial,
		EggColor = definition.EggColor,
		Decor = definition.Decor,
		ClockTime = definition.ClockTime,
		Ambient = definition.Ambient,
		FogColor = definition.FogColor,
	})
end

local Module = {}

Module.List = LIST

function Module.get(index: number): Biome
	const biome = LIST[index]
	if not biome then
		error(`Unknown biome {index}`)
	end
	return biome
end

function Module.forDistance(distance: number): Biome
	for index = #LIST, 1, -1 do
		if distance >= LIST[index].Start then
			return LIST[index]
		end
	end
	return LIST[1]
end

--[[
	How far a distance reaches through its biome, from 0 at the biome's start to
	1 at the next biome's start. Biomes grow geometrically, so this is measured
	on a log scale everywhere but the first biome.
]]
function Module.progressThrough(distance: number): number
	const biome = Module.forDistance(distance)
	const nextStart = if LIST[biome.Index + 1] then LIST[biome.Index + 1].Start else biome.Start * DISTANCE_GROWTH
	if biome.Index == 1 then
		return math.clamp(distance / nextStart, 0, 1)
	end
	return math.clamp(math.log(distance / biome.Start) / math.log(nextStart / biome.Start), 0, 1)
end

return Module
