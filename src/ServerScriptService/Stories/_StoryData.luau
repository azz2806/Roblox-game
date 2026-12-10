--!strict
--[[
	Sample data for stories, picked from the real catalogs by rule so a
	renamed entry never empties a story.
]]
const ModifierCatalog = require("@game/ServerScriptService/Modules/Catalogs/ModifierCatalog")
const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const PetViews = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/_InterfaceSetup/_PetViews"
)

local Module = {}

--[[
	A spread of pets: every biome's eggs in turn, with every few one carrying
	a modifier, so lists show each rarity and tag.
]]
function Module.pets(count: number): { PetViews.PetDisplay }
	const list = {}
	const modifiers = ModifierCatalog.List
	for index = 1, count do
		const pool = PetCatalog.getEggPool((index - 1) % 20 + 1)
		const pet = pool[(index - 1) % #pool + 1]
		const modifier: ModifierCatalog.ModifierName = if index % 4 == 0
			then modifiers[(index // 4 - 1) % (#modifiers - 1) + 1].Name
			else "None"
		table.insert(list, PetViews.display({ PetId = pet.Id, Modifier = modifier }))
	end
	return list
end

Module.LONG_NAME = "Supercalifragilistic Primordial Dragon"

return Module
