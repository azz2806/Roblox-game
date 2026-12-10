--!strict
const GameTypes = require("@game/ServerScriptService/Modules/Catalogs/GameTypes")

const TEMPLATE: GameTypes.PlayerData = {
	Power = 10,
	Coins = 0,
	BestDistance = 0,
	Bomb = 1,
	Pets = {},
	Equipped = {},
	NextPetUid = 1,
	AutoDelete = {},
	Potions = {},
	Boosts = {},
	Passes = {},
	Discovered = {},
	Throws = 0,
	Hatched = 0,
	Receipts = {},
	Runes = {},
	HideHatch = false,
	RobuxSpent = 0,
	TimePlayed = 0,
	LastDailyGift = 0,
	RedeemedCodes = {},
}

return TEMPLATE
