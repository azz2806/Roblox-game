--!strict
const ModifierCatalog = require("@game/ServerScriptService/Modules/Catalogs/ModifierCatalog")

export type HatchOutcome = "Kept" | "AutoDeleted" | "StorageFull"

export type HatchResult = {
	-- The throw that hatched the egg, so the client can wait for its bomb to land
	ThrowId: number,
	Biome: number,
	PetId: string,
	Modifier: ModifierCatalog.ModifierName,
	Outcome: HatchOutcome,
}

local Module = {
	-- Server to client: (result: HatchResult)
	Hatched = script:FindFirstChild("Hatched") :: RemoteEvent,
	-- Client to server: (uid: string)
	Equip = script:FindFirstChild("Equip") :: RemoteEvent,
	-- Client to server: (uid: string)
	Unequip = script:FindFirstChild("Unequip") :: RemoteEvent,
	-- Client to server: ()
	EquipBest = script:FindFirstChild("EquipBest") :: RemoteEvent,
	-- Client to server: (uids: { string })
	Delete = script:FindFirstChild("Delete") :: RemoteEvent,
	-- Client to server: (rarity: string, isEnabled: boolean)
	SetAutoDelete = script:FindFirstChild("SetAutoDelete") :: RemoteEvent,
	-- Client to server: (isHidden: boolean) skips or shows hatch animations
	SetHideHatch = script:FindFirstChild("SetHideHatch") :: RemoteEvent,
}

-- Player attribute listing equipped pets as "PetId:Modifier;PetId:Modifier"
Module.FOLLOWERS_ATTRIBUTE = "EquippedPets"
-- Player attributes holding how many pets the player may equip and keep
Module.EQUIP_LIMIT_ATTRIBUTE = "PetEquipLimit"
Module.STORAGE_ATTRIBUTE = "PetStorage"
Module.BASE_EQUIP_LIMIT = 4
Module.BASE_STORAGE = 150

return Module
