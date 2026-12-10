--!strict
const BenchCatalog = require("./BenchCatalog")

export type RuneStat = "Power" | "Coins" | "RuneLuck" | "Distance" | "PetLuck" | "Crit"

export type RuneTier = {
	Order: number,
	Name: string,
	-- Base odds before rune luck, among the six runes of one bench
	OneIn: number,
	Color: Color3,
}

export type Rune = {
	Id: string,
	Name: string,
	Bench: number,
	Tier: RuneTier,
	-- Added to the owner's multiplier for each stat (0.1 is +10%). Crit is the
	-- added chance for a rep to give triple Power.
	-- Keyed by RuneStat
	Boosts: { [string]: number },
}

export type Odds = {
	Rune: Rune,
	-- From 0 to 1
	Chance: number,
}

-- A roll happens after this many reps on a bench
const REPS_PER_ROLL = 4

const TIERS: { RuneTier } = {
	{ Order = 1, Name = "Common", OneIn = 2, Color = Color3.fromRGB(200, 200, 200) },
	{ Order = 2, Name = "Uncommon", OneIn = 6, Color = Color3.fromRGB(85, 210, 95) },
	{ Order = 3, Name = "Rare", OneIn = 25, Color = Color3.fromRGB(60, 145, 255) },
	{ Order = 4, Name = "Epic", OneIn = 150, Color = Color3.fromRGB(170, 85, 255) },
	{ Order = 5, Name = "Legendary", OneIn = 1_000, Color = Color3.fromRGB(255, 190, 40) },
	{ Order = 6, Name = "Mythic", OneIn = 7_500, Color = Color3.fromRGB(255, 70, 110) },
}

-- Per tier: the rune's title and its boosts per bench index. Common to Rare
-- each raise one stat; Epic and up raise several, adding distance, pet luck
-- and crit chance.
const DESIGNS: { { Title: string, Boosts: { [string]: number } } } = {
	{ Title = "Strength", Boosts = { Power = 0.05 } },
	{ Title = "Wealth", Boosts = { Coins = 0.08 } },
	{ Title = "Fortune", Boosts = { RuneLuck = 0.1 } },
	{ Title = "Blast", Boosts = { Power = 0.1, Coins = 0.1, Distance = 0.04 } },
	{
		Title = "Star",
		Boosts = { Power = 0.15, RuneLuck = 0.15, PetLuck = 0.1, Distance = 0.05, Crit = 0.0025 },
	},
	{
		Title = "Titan",
		Boosts = { Power = 0.25, Coins = 0.25, RuneLuck = 0.2, PetLuck = 0.15, Distance = 0.08, Crit = 0.0075 },
	},
}

const LIST: { Rune } = {}
const BY_ID: { [string]: Rune } = {}
const BY_BENCH: { { Rune } } = {}

for _, bench in BenchCatalog.List do
	-- "Wooden Bench" gives "Wooden Strength Rune" and so on
	const material = string.match(bench.Name, "^(%S+)") or bench.Name
	const runes = {}
	for order, design in DESIGNS do
		const boosts: { [string]: number } = {}
		for stat, perBench in design.Boosts do
			boosts[stat] = perBench * bench.Index
		end
		const rune: Rune = {
			Id = `{material}{design.Title}`,
			Name = `{material} {design.Title} Rune`,
			Bench = bench.Index,
			Tier = TIERS[order],
			Boosts = boosts,
		}
		table.insert(runes, rune)
		table.insert(LIST, rune)
		BY_ID[rune.Id] = rune
	end
	BY_BENCH[bench.Index] = runes
end

local Module = {}

Module.List = LIST
Module.Tiers = TIERS
Module.REPS_PER_ROLL = REPS_PER_ROLL
-- Every stat in the order the UI lists them
Module.Stats = { "Power", "Coins", "RuneLuck", "Distance", "PetLuck", "Crit" } :: { RuneStat }

function Module.get(id: string): Rune?
	return BY_ID[id]
end

function Module.getBenchRunes(benchIndex: number): { Rune }
	const runes = BY_BENCH[benchIndex]
	if not runes then
		error(`No runes for bench {benchIndex}`)
	end
	return runes
end

--[[
	The chance of each rune on a bench at a given rune luck. Luck multiplies
	the weight of every rune but the most common, shifting odds toward rarer
	runes.
]]
function Module.getOdds(benchIndex: number, luck: number): { Odds }
	const runes = Module.getBenchRunes(benchIndex)
	const weights = {}
	local total = 0
	for order, rune in runes do
		local weight = 1 / rune.Tier.OneIn
		if order > 1 then
			weight *= luck
		end
		weights[order] = weight
		total += weight
	end

	const odds: { Odds } = {}
	for order, rune in runes do
		table.insert(odds, {
			Rune = rune,
			Chance = weights[order] / total,
		})
	end
	return odds
end

function Module.roll(benchIndex: number, luck: number, random: Random): Rune
	const odds = Module.getOdds(benchIndex, luck)
	local roll = random:NextNumber()
	for _, entry in odds do
		roll -= entry.Chance
		if roll <= 0 then
			return entry.Rune
		end
	end
	return odds[#odds].Rune
end

--[[
	The total each stat gets from a set of owned rune ids.
]]
function Module.totals(owned: { [string]: boolean }): { [string]: number }
	const totals: { [string]: number } = {}
	for id in owned do
		const rune = BY_ID[id]
		if not rune then
			continue
		end
		for stat, amount in rune.Boosts do
			totals[stat] = (totals[stat] or 0) + amount
		end
	end
	return totals
end

--[[
	A boost as the UI shows it, such as "+15% Power" or "+0.8% Crit".
]]
function Module.formatBoost(stat: string, amount: number): string
	const labels: { [string]: string } = {
		Power = "Power",
		Coins = "Coins",
		RuneLuck = "Rune Luck",
		Distance = "Distance",
		PetLuck = "Pet Luck",
		Crit = "Crit Chance",
	}
	const percent = amount * 100
	const text = if percent >= 10 or percent == math.floor(percent)
		then string.format("%d", math.floor(percent + 0.5))
		else string.format("%.1f", percent)
	return `+{text}% {labels[stat] or stat}`
end

return Module
