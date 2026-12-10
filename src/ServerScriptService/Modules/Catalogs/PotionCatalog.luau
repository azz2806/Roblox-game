--!strict
export type PotionId = "Luck" | "Power" | "Coins"

export type Potion = {
	Id: PotionId,
	Name: string,
	-- Seconds of play time one potion adds; drinking more stacks the time
	Duration: number,
	Multiplier: number,
	Color: Color3,
}

const LIST: { Potion } = {
	{
		Id = "Luck",
		Name = "Luck Potion",
		Duration = 15 * 60,
		Multiplier = 2,
		Color = Color3.fromRGB(80, 230, 120),
	},
	{
		Id = "Power",
		Name = "Power Potion",
		Duration = 15 * 60,
		Multiplier = 2,
		Color = Color3.fromRGB(255, 90, 70),
	},
	{
		Id = "Coins",
		Name = "Coin Potion",
		Duration = 15 * 60,
		Multiplier = 2,
		Color = Color3.fromRGB(255, 205, 50),
	},
}

const BY_ID: { [string]: Potion } = {}
for _, potion in LIST do
	BY_ID[potion.Id] = potion
end

local Module = {}

Module.List = LIST

function Module.get(id: string): Potion?
	return BY_ID[id]
end

return Module
