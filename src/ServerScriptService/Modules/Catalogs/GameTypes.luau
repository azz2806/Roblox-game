--!strict
const ModifierCatalog = require("./ModifierCatalog")

export type PetEntry = {
	PetId: string,
	Modifier: ModifierCatalog.ModifierName,
}

export type PlayerData = {
	Power: number,
	Coins: number,
	BestDistance: number,
	-- Index of the best bomb owned; every bomb below it is owned too
	Bomb: number,
	-- Keyed by a unique pet id the server assigns from NextPetUid
	Pets: { [string]: PetEntry },
	Equipped: { [string]: boolean },
	NextPetUid: number,
	-- Rarity names whose newly hatched pets are deleted at once
	AutoDelete: { [string]: boolean },
	-- Potion id to how many the player holds
	Potions: { [string]: number },
	-- Potion id to seconds of play time left on its active boost
	Boosts: { [string]: number },
	-- Pass ids granted in game (Studio test purchases, the bundle pass)
	Passes: { [string]: boolean },
	-- Pet ids the player has ever hatched
	Discovered: { [string]: boolean },
	Throws: number,
	Hatched: number,
	-- Purchase ids already granted, so a repeated receipt never grants twice
	Receipts: { [string]: boolean },
	-- Rune ids the player has ever rolled; each one gives its boost once
	Runes: { [string]: boolean },
	-- Skips the hatch animation; rare pets still get a message
	HideHatch: boolean,
	RobuxSpent: number,
	-- Seconds spent in game
	TimePlayed: number,
	-- os.time() of the last daily gift claimed, 0 before the first
	LastDailyGift: number,
	-- Codes already redeemed, uppercased
	RedeemedCodes: { [string]: boolean },
}

return nil
