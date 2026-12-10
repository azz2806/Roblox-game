--!strict
const PetCatalog = require("./PetCatalog")

export type PassId =
	"VIP"
	| "DoublePower"
	| "DoubleLuck"
	| "DoublePets"
	| "DoubleCoins"
	| "FastHatch"
	| "ExtraStorage"
	| "AllPasses"

export type Stat = "Power" | "Coins" | "Luck" | "Distance" | "RuneLuck" | "Crit"

export type Pass = {
	Id: PassId,
	Name: string,
	Description: string,
	-- Shown in the shop; the real price is set on the Roblox website
	Price: number,
	-- The game pass ID from the Creator Dashboard; 0 until it is created
	GamePassId: number,
	Multipliers: { [Stat]: number },
	Color: Color3,
	-- An emoji drawn on the pass card
	Icon: string,
}

export type ProductGrant = {
	Potions: { [string]: number }?,
	PetId: string?,
}

export type Product = {
	Id: string,
	Name: string,
	Description: string,
	Price: number,
	-- The developer product ID from the Creator Dashboard; 0 until it is created
	ProductId: number,
	Grant: ProductGrant,
}

const PASSES: { Pass } = {
	{
		Id = "VIP",
		Name = "VIP",
		Description = "1.5x Coins, 1.25x Power, and a VIP tag",
		Price = 399,
		GamePassId = 0,
		Multipliers = { Coins = 1.5, Power = 1.25 },
		Color = Color3.fromRGB(255, 205, 50),
		Icon = "👑",
	},
	{
		Id = "DoublePower",
		Name = "2x Power",
		Description = "Double the power you gain from training",
		Price = 249,
		GamePassId = 0,
		Multipliers = { Power = 2 },
		Color = Color3.fromRGB(255, 90, 70),
		Icon = "💪",
	},
	{
		Id = "DoubleLuck",
		Name = "2x Luck",
		Description = "Double luck on every egg you hatch",
		Price = 299,
		GamePassId = 0,
		Multipliers = { Luck = 2 },
		Color = Color3.fromRGB(80, 230, 120),
		Icon = "🍀",
	},
	{
		Id = "DoublePets",
		Name = "2x Pets",
		Description = "Equip twice as many pets at once",
		Price = 349,
		GamePassId = 0,
		Multipliers = {},
		Color = Color3.fromRGB(255, 140, 220),
		Icon = "🐾",
	},
	{
		Id = "DoubleCoins",
		Name = "2x Coins",
		Description = "Double the coins from every throw",
		Price = 199,
		GamePassId = 0,
		Multipliers = { Coins = 2 },
		Color = Color3.fromRGB(255, 220, 90),
		Icon = "💰",
	},
	{
		Id = "FastHatch",
		Name = "Fast Hatch",
		Description = "Egg hatch animations play twice as fast",
		Price = 99,
		GamePassId = 0,
		Multipliers = {},
		Color = Color3.fromRGB(170, 120, 255),
		Icon = "⚡",
	},
	{
		Id = "ExtraStorage",
		Name = "+250 Pet Storage",
		Description = "Keep 250 more pets in your inventory",
		Price = 99,
		GamePassId = 0,
		Multipliers = {},
		Color = Color3.fromRGB(120, 200, 200),
		Icon = "🎒",
	},
	{
		Id = "AllPasses",
		Name = "Every Gamepass Bundle",
		Description = "Every gamepass above in one purchase",
		Price = 1000,
		GamePassId = 0,
		Multipliers = {},
		Color = Color3.fromRGB(255, 255, 255),
		Icon = "🎁",
	},
}

-- VIP pet prices by rarity order, Common first
const VIP_PET_PRICES = { 25, 49, 99, 199, 399, 799, 1499, 2999, 4999, 9999 }

const PRODUCTS: { Product } = {
	{
		Id = "LuckPotions",
		Name = "3 Luck Potions",
		Description = "2x Luck for 15 minutes each",
		Price = 49,
		ProductId = 0,
		Grant = { Potions = { Luck = 3 } },
	},
	{
		Id = "PowerPotions",
		Name = "3 Power Potions",
		Description = "2x Power for 15 minutes each",
		Price = 49,
		ProductId = 0,
		Grant = { Potions = { Power = 3 } },
	},
	{
		Id = "CoinPotions",
		Name = "3 Coin Potions",
		Description = "2x Coins for 15 minutes each",
		Price = 49,
		ProductId = 0,
		Grant = { Potions = { Coins = 3 } },
	},
	{
		Id = "PotionBundle",
		Name = "Potion Bundle",
		Description = "3 of every potion",
		Price = 119,
		ProductId = 0,
		Grant = { Potions = { Luck = 3, Power = 3, Coins = 3 } },
	},
	{
		Id = "MegaPotionBundle",
		Name = "Mega Potion Bundle",
		Description = "10 of every potion",
		Price = 299,
		ProductId = 0,
		Grant = { Potions = { Luck = 10, Power = 10, Coins = 10 } },
	},
}

for order, pet in PetCatalog.VipPets do
	table.insert(PRODUCTS, {
		Id = `VipPet_{pet.Id}`,
		Name = pet.Name,
		Description = `A {pet.Rarity} VIP pet`,
		Price = VIP_PET_PRICES[order],
		ProductId = 0,
		Grant = { PetId = pet.Id },
	})
end

const PASSES_BY_ID: { [string]: Pass } = {}
for _, pass in PASSES do
	PASSES_BY_ID[pass.Id] = pass
end

const PRODUCTS_BY_ID: { [string]: Product } = {}
for _, product in PRODUCTS do
	PRODUCTS_BY_ID[product.Id] = product
end

local Module = {}

Module.Passes = PASSES
Module.Products = PRODUCTS

function Module.getPass(id: string): Pass?
	return PASSES_BY_ID[id]
end

function Module.getProduct(id: string): Product?
	return PRODUCTS_BY_ID[id]
end

function Module.getVipPetProductId(petId: string): string
	return `VipPet_{petId}`
end

return Module
