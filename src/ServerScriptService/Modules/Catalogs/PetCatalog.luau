--!strict
const BiomeCatalog = require("./BiomeCatalog")
const RarityCatalog = require("./RarityCatalog")

type RarityName = RarityCatalog.RarityName

export type Pet = {
	Id: string,
	Name: string,
	Rarity: RarityName,
	-- The biome whose egg holds this pet; nil for VIP pets
	Biome: number?,
	IsVip: boolean,
	-- Added to the owner's power multiplier while equipped (0.05 is +5%)
	Boost: number,
}

const BASE_BOOST = 0.05
-- Each biome's pets are this many times stronger than the previous biome's
const BIOME_BOOST_GROWTH = 1.15
-- VIP pets are as strong as pets from this biome
const VIP_BOOST_BIOME = 10
const PETS_PER_EGG = 5

-- Pet names per biome, from most to least common. Each pet's model in
-- PetSystem's PetTypes is named after its id (the name without spaces or
-- punctuation).
const EGG_PETS: { { string } } = {
	{ "Field Mouse", "Chickpea", "Moss Bun", "Hedgehug", "Stagling" },
	{ "Snow Hare", "Ice Puffin", "Penguin Butler", "Snow Pup", "Arctic Fox" },
	{ "Sand Beetle", "Rattlesnek", "Cactus Wren", "Fennec", "Sphinx Cat" },
	{ "Crabbo", "Shellbert", "Beach Bob", "Seal Pup", "Surf Seal" },
	{ "Burp Frog", "Noodle Worm", "Coco", "Mini Rex", "Verdant Stag" },
	{ "Fluffnut", "Toast Fox", "Catana", "Sand Wyrm", "Sun Lynx" },
	{ "Mud Newt", "Reed Frog", "Bog Turtle", "Crocodoze", "Bog Leviathan" },
	{ "Pebbleton", "Hootini", "Mammothling", "Snowbert", "Stormbeak" },
	{ "Ember Lizard", "Cinder Hawk", "Obsidian Toad", "Lava Pup", "Inferno Drake" },
	{ "Scorplord", "Ash Bat", "Drakeling", "Magma Snail", "Magma Wyrm" },
	{ "Pumpkid", "Shroomie", "Moss Moth", "Lampkin", "Witch Owl" },
	{ "Sproutling", "Heronette", "Buzzlord", "Halo Bun", "Glitterhoof" },
	{ "Krakenette", "Inkquisitor", "Jellyroll", "Puddlebob", "Grandma Kraken" },
	{ "Sockbat", "Tickbug", "Giftbot", "Golden Toaster", "Mr. Nobody" },
	{ "Moon Mouse", "Mothball", "Ghoulie", "Chronowl", "Moon Golem" },
	{ "Bonk Beetle", "Sir Crunch", "Flambird", "Hydrystal", "Sun Sphinx" },
	{ "Comet Cat", "Thundernap", "Reindasher", "Star Whale", "Solarion" },
	{ "Stardustling", "Nebula Fish", "Aurora Finch", "Nebula Ray", "Aurora Owl" },
	{ "Batsy", "Galaxy Fox", "Orbit Owl", "Cosmic Duck", "Celestial Qilin" },
	{ "Void Jelly", "Willow Wisp", "Frost Weaver", "Wizz Toad", "Void Wyrm" },
}

-- One VIP pet per rarity, sold for Robux at the VIP stand
const VIP_PETS: { string } = {
	"VIP Frost Mole",
	"VIP Hug Cactus",
	"VIP Turbo Snail",
	"VIP Sir Pinch",
	"VIP Oak Bear",
	"VIP Lanternfly",
	"VIP Sun Whale",
	"VIP Frost Mammoth",
	"VIP Sock Overlord",
	"VIP Glacier Drake",
}

local function toId(name: string): string
	return (string.gsub(name, "[^%w]", ""))
end

local function boostFor(rarity: RarityName, biomeIndex: number): number
	return BASE_BOOST * RarityCatalog.get(rarity).PowerFactor * BIOME_BOOST_GROWTH ^ (biomeIndex - 1)
end

--[[
	The lowest rarity in a biome's egg. Each egg holds five neighboring
	rarities, sliding from Common to Legendary in the first biome up to
	Explosive to Big Bang in the last.
]]
local function lowestRarityOrder(biomeIndex: number): number
	const biomeCount = #BiomeCatalog.List
	const maxLowest = #RarityCatalog.List - PETS_PER_EGG
	return math.floor((biomeIndex - 1) * maxLowest / (biomeCount - 1)) + 1
end

const BY_ID: { [string]: Pet } = {}
const EGG_POOLS: { { Pet } } = {}
const VIP_LIST: { Pet } = {}

for biomeIndex, names in EGG_PETS do
	const pool = {}
	const lowest = lowestRarityOrder(biomeIndex)
	for slot, name in names do
		const rarity: RarityName = RarityCatalog.List[lowest + slot - 1].Name
		const pet: Pet = {
			Id = toId(name),
			Name = name,
			Rarity = rarity,
			Biome = biomeIndex,
			IsVip = false,
			Boost = boostFor(rarity, biomeIndex),
		}
		BY_ID[pet.Id] = pet
		table.insert(pool, pet)
	end
	EGG_POOLS[biomeIndex] = pool
end

for order, name in VIP_PETS do
	const rarity: RarityName = RarityCatalog.List[order].Name
	const pet: Pet = {
		Id = toId(name),
		Name = name,
		Rarity = rarity,
		Biome = nil,
		IsVip = true,
		Boost = boostFor(rarity, VIP_BOOST_BIOME),
	}
	BY_ID[pet.Id] = pet
	table.insert(VIP_LIST, pet)
end

local Module = {}

Module.VipPets = VIP_LIST

function Module.get(id: string): Pet?
	return BY_ID[id]
end

function Module.getEggPool(biomeIndex: number): { Pet }
	const pool = EGG_POOLS[biomeIndex]
	if not pool then
		error(`No egg for biome {biomeIndex}`)
	end
	return pool
end

return Module
