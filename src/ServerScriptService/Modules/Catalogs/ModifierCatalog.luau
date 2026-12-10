--!strict
export type ModifierName = "None" | "Shiny" | "Gold" | "Rainbow" | "Divine"

export type Modifier = {
	Name: ModifierName,
	DisplayName: string,
	-- Base odds before luck. Rolled rarest first, separately from rarity.
	OneIn: number,
	-- Multiplies the pet's power boost
	Multiplier: number,
	Color: Color3,
}

-- Rarest first, the order modifiers are rolled in
const LIST: { Modifier } = {
	{
		Name = "Divine",
		DisplayName = "Divine",
		OneIn = 5_000,
		Multiplier = 12,
		Color = Color3.fromRGB(255, 250, 210),
	},
	{
		Name = "Rainbow",
		DisplayName = "Rainbow",
		OneIn = 500,
		Multiplier = 5,
		Color = Color3.fromRGB(255, 90, 200),
	},
	{
		Name = "Gold",
		DisplayName = "Gold",
		OneIn = 100,
		Multiplier = 2.5,
		Color = Color3.fromRGB(255, 205, 50),
	},
	{
		Name = "Shiny",
		DisplayName = "Shiny",
		OneIn = 20,
		Multiplier = 1.5,
		Color = Color3.fromRGB(150, 235, 255),
	},
	{
		Name = "None",
		DisplayName = "",
		OneIn = 1,
		Multiplier = 1,
		Color = Color3.fromRGB(255, 255, 255),
	},
}

const BY_NAME: { [string]: Modifier } = {}
for _, modifier in LIST do
	BY_NAME[modifier.Name] = modifier
end

local Module = {}

Module.List = LIST

function Module.get(name: string): Modifier
	return BY_NAME[name] or BY_NAME.None
end

return Module
