--!strict
export type RarityName =
	"Common"
	| "Uncommon"
	| "Rare"
	| "Epic"
	| "Legendary"
	| "Explosive"
	| "Dynamite"
	| "Nuclear"
	| "WorldEnding"
	| "BigBang"

export type Rarity = {
	Name: RarityName,
	DisplayName: string,
	-- 1 is the most common; also how dramatic the hatch animation is (1 to 10)
	Order: number,
	-- Base odds before luck. Inside one egg, each pet's weight is 1 / OneIn.
	OneIn: number,
	-- Scales a pet's power boost; see PetCatalog for the full formula
	PowerFactor: number,
	Color: Color3,
}

const LIST: { Rarity } = {
	{
		Name = "Common",
		DisplayName = "Common",
		Order = 1,
		OneIn = 1,
		PowerFactor = 1,
		Color = Color3.fromRGB(200, 200, 200),
	},
	{
		Name = "Uncommon",
		DisplayName = "Uncommon",
		Order = 2,
		OneIn = 3,
		PowerFactor = 1.6,
		Color = Color3.fromRGB(85, 210, 95),
	},
	{
		Name = "Rare",
		DisplayName = "Rare",
		Order = 3,
		OneIn = 10,
		PowerFactor = 2.6,
		Color = Color3.fromRGB(60, 145, 255),
	},
	{
		Name = "Epic",
		DisplayName = "Epic",
		Order = 4,
		OneIn = 40,
		PowerFactor = 4.2,
		Color = Color3.fromRGB(170, 85, 255),
	},
	{
		Name = "Legendary",
		DisplayName = "Legendary",
		Order = 5,
		OneIn = 200,
		PowerFactor = 7,
		Color = Color3.fromRGB(255, 185, 40),
	},
	{
		Name = "Explosive",
		DisplayName = "Explosive",
		Order = 6,
		OneIn = 1_000,
		PowerFactor = 12,
		Color = Color3.fromRGB(255, 100, 30),
	},
	{
		Name = "Dynamite",
		DisplayName = "Dynamite",
		Order = 7,
		OneIn = 6_000,
		PowerFactor = 20,
		Color = Color3.fromRGB(235, 35, 55),
	},
	{
		Name = "Nuclear",
		DisplayName = "Nuclear",
		Order = 8,
		OneIn = 40_000,
		PowerFactor = 34,
		Color = Color3.fromRGB(125, 255, 45),
	},
	{
		Name = "WorldEnding",
		DisplayName = "World Ending",
		Order = 9,
		OneIn = 300_000,
		PowerFactor = 58,
		Color = Color3.fromRGB(210, 0, 130),
	},
	{
		Name = "BigBang",
		DisplayName = "Big Bang",
		Order = 10,
		OneIn = 3_000_000,
		PowerFactor = 100,
		Color = Color3.fromRGB(255, 255, 255),
	},
}

const BY_NAME: { [string]: Rarity } = {}
for _, rarity in LIST do
	BY_NAME[rarity.Name] = rarity
end

local Module = {}

Module.List = LIST

function Module.get(name: string): Rarity
	const rarity = BY_NAME[name]
	if not rarity then
		error(`Unknown rarity {name}`)
	end
	return rarity
end

return Module
