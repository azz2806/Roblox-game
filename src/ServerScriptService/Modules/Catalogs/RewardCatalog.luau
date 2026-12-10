--!strict
const NumberFormat = require("../Utilities/NumberFormat")
const PotionCatalog = require("./PotionCatalog")

export type Reward = {
	-- Paid as this many throws' worth of coins at the player's best biome, so
	-- a gift stays worth having at every stage of the game
	CoinThrows: number?,
	-- Potion id to how many
	Potions: { [string]: number }?,
}

export type PlaytimeGift = {
	-- Minutes of play in one session before the gift opens
	Minutes: number,
	Reward: Reward,
}

const PLAYTIME_GIFTS: { PlaytimeGift } = {
	{ Minutes = 2, Reward = { CoinThrows = 5 } },
	{ Minutes = 5, Reward = { Potions = { Power = 1 } } },
	{ Minutes = 10, Reward = { CoinThrows = 15 } },
	{ Minutes = 15, Reward = { Potions = { Luck = 1 } } },
	{ Minutes = 25, Reward = { CoinThrows = 40 } },
	{ Minutes = 40, Reward = { Potions = { Luck = 1, Power = 1, Coins = 1 } } },
}

const DAILY_GIFT: Reward = { CoinThrows = 30, Potions = { Luck = 1 } }

-- Keys are uppercase; players may type a code in any case
const CODES: { [string]: Reward } = {
	RELEASE = { CoinThrows = 20, Potions = { Luck = 1 } },
	RUNES = { Potions = { Power = 2 } },
	THANKYOU = { CoinThrows = 10, Potions = { Coins = 1 } },
}

local Module = {}

Module.PlaytimeGifts = PLAYTIME_GIFTS
Module.DailyGift = DAILY_GIFT
-- Seconds between daily gifts
Module.DAILY_COOLDOWN = 24 * 60 * 60

function Module.getCode(code: string): Reward?
	return CODES[string.upper(code)]
end

--[[
	A short description of a reward, such as "150 Coins + Luck Potion".
	coinsPerThrow is the coins one throw earns at the player's best biome.
]]
function Module.describe(reward: Reward, coinsPerThrow: number): string
	const parts = {}
	if reward.CoinThrows then
		table.insert(parts, `{NumberFormat.abbreviate(reward.CoinThrows * coinsPerThrow)} Coins`)
	end
	if reward.Potions then
		for _, potion in PotionCatalog.List do
			const count = reward.Potions[potion.Id]
			if count and count > 0 then
				table.insert(parts, if count > 1 then `{count}x {potion.Name}` else potion.Name)
			end
		end
	end
	return table.concat(parts, " + ")
end

return Module
