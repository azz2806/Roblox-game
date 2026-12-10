--!strict
const GameTypes = require("@game/ServerScriptService/Modules/Catalogs/GameTypes")
const ModifierCatalog = require("@game/ServerScriptService/Modules/Catalogs/ModifierCatalog")
const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const RarityCatalog = require("@game/ServerScriptService/Modules/Catalogs/RarityCatalog")

export type Odds = {
	Pet: PetCatalog.Pet,
	-- From 0 to 1
	Chance: number,
}

local Module = {}

--[[
	The chance of each pet in a biome's egg at a given luck. Each pet's weight
	is 1 / OneIn of its rarity, and luck multiplies every weight except the
	egg's most common pet, so higher luck shifts odds toward rarer pets.
]]
function Module.getEggOdds(biomeIndex: number, luck: number): { Odds }
	const pool = PetCatalog.getEggPool(biomeIndex)
	const weights = {}
	local total = 0
	for slot, pet in pool do
		local weight = 1 / RarityCatalog.get(pet.Rarity).OneIn
		if slot > 1 then
			weight *= luck
		end
		weights[slot] = weight
		total += weight
	end

	const odds: { Odds } = {}
	for slot, pet in pool do
		table.insert(odds, {
			Pet = pet,
			Chance = weights[slot] / total,
		})
	end
	return odds
end

function Module.rollEgg(biomeIndex: number, luck: number, random: Random): PetCatalog.Pet
	const odds = Module.getEggOdds(biomeIndex, luck)
	local roll = random:NextNumber()
	for _, entry in odds do
		roll -= entry.Chance
		if roll <= 0 then
			return entry.Pet
		end
	end
	return odds[#odds].Pet
end

--[[
	Rolls a modifier, rarest first. Luck multiplies each modifier's chance.
]]
function Module.rollModifier(luck: number, random: Random): ModifierCatalog.ModifierName
	for _, modifier in ModifierCatalog.List do
		if modifier.Name ~= "None" and random:NextNumber() < luck / modifier.OneIn then
			return modifier.Name
		end
	end
	return "None"
end

--[[
	How much a pet adds to its owner's power multiplier while equipped.
]]
function Module.getBoost(entry: GameTypes.PetEntry): number
	const pet = PetCatalog.get(entry.PetId)
	if not pet then
		return 0
	end
	return pet.Boost * ModifierCatalog.get(entry.Modifier).Multiplier
end

return Module
