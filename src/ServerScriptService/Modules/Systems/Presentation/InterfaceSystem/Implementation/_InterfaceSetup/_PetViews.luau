--!strict
const GameTypes = require("@game/ServerScriptService/Modules/Catalogs/GameTypes")
const ModifierCatalog = require("@game/ServerScriptService/Modules/Catalogs/ModifierCatalog")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")
const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const PetOdds = require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetOdds")
const PetVisual = require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetVisual")
const RarityCatalog = require("@game/ServerScriptService/Modules/Catalogs/RarityCatalog")

export type PetDisplay = {
	Name: string,
	RarityName: string,
	RarityColor: Color3,
	RarityOrder: number,
	-- Builds a fresh model of the pet, with its modifier
	BuildModel: () -> Model,
	ModifierName: string?,
	ModifierColor: Color3?,
	Boost: number,
	BoostText: string,
}

const UNKNOWN_COLOR = Color3.fromRGB(128, 128, 128)

local Module = {}

function Module.boostText(boost: number): string
	return `+{NumberFormat.abbreviate(boost * 100)}%`
end

--[[
	What the UI shows for one pet. A pet id missing from the catalog, such as
	one removed in an update, still shows instead of breaking the list.
]]
function Module.display(entry: GameTypes.PetEntry): PetDisplay
	const pet = PetCatalog.get(entry.PetId)
	const modifier = if entry.Modifier ~= "None" then ModifierCatalog.get(entry.Modifier) else nil
	const boost = if pet then PetOdds.getBoost(entry) else 0
	local function buildModel(): Model
		return PetVisual.build(entry.PetId, entry.Modifier)
	end
	if not pet then
		return {
			Name = entry.PetId,
			RarityName = "Unknown",
			RarityColor = UNKNOWN_COLOR,
			RarityOrder = 0,
			BuildModel = buildModel,
			Boost = 0,
			BoostText = Module.boostText(0),
		}
	end

	const rarity = RarityCatalog.get(pet.Rarity)
	return {
		Name = pet.Name,
		RarityName = rarity.DisplayName,
		RarityColor = rarity.Color,
		RarityOrder = rarity.Order,
		BuildModel = buildModel,
		ModifierName = if modifier then modifier.DisplayName else nil,
		ModifierColor = if modifier then modifier.Color else nil,
		Boost = boost,
		BoostText = Module.boostText(boost),
	}
end

--[[
	Pet uids ordered strongest first, the order every pet list shows.
]]
function Module.sortedUids(pets: { [string]: GameTypes.PetEntry }): ({ string }, { [string]: PetDisplay })
	const displays: { [string]: PetDisplay } = {}
	const uids = {}
	for uid, entry in pets do
		displays[uid] = Module.display(entry)
		table.insert(uids, uid)
	end
	table.sort(uids, function(first, second)
		const a = displays[first]
		const b = displays[second]
		if a.Boost ~= b.Boost then
			return a.Boost > b.Boost
		end
		if a.Name ~= b.Name then
			return a.Name < b.Name
		end
		return first < second
	end)
	return uids, displays
end

return Module
