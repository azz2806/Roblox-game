--!strict
const RunService = game:GetService("RunService")

const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")
const HatchOverlayView = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/Views/HatchOverlayView"
)
const ModifierCatalog = require("@game/ServerScriptService/Modules/Catalogs/ModifierCatalog")
const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const PetVisual = require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetVisual")
const RarityCatalog = require("@game/ServerScriptService/Modules/Catalogs/RarityCatalog")

const cleanup = Vide.cleanup
const source = Vide.source

const RARITIES = {}
for _, rarity in RarityCatalog.List do
	table.insert(RARITIES, rarity.Name)
end

const MODIFIERS = {}
for _, modifier in ModifierCatalog.List do
	table.insert(MODIFIERS, modifier.Name)
end

const CONTROLS = {
	Hatching = UILabs.Ordered(
		UILabs.ControlGroup({
			Rarity = UILabs.Ordered(UILabs.Choose(RARITIES), 1),
			Modifier = UILabs.Ordered(UILabs.Choose(MODIFIERS, #MODIFIERS), 2),
			Note = UILabs.Ordered(UILabs.Choose({ "", "Auto deleted", "Storage full! This pet was not kept" }), 3),
		}),
		1
	),
	Motion = UILabs.Ordered(
		UILabs.ControlGroup({
			-- On replays the hatch on a loop; off holds it at Time
			IsPlaying = UILabs.Ordered(true, 1),
			-- Seconds into the hatch, used while IsPlaying is off
			Time = UILabs.Ordered(UILabs.Slider(1, 0, 8, 0.05), 2),
			Speed = UILabs.Ordered(UILabs.Choose({ 1, 2 }), 3),
			ReducedMotion = UILabs.Ordered(false, 4),
		}),
		2
	),
}

type StoryProps = {
	controls: {
		Hatching: { Rarity: () -> string, Modifier: () -> string, Note: () -> string },
		Motion: {
			IsPlaying: () -> boolean,
			Time: () -> number,
			Speed: () -> number,
			ReducedMotion: () -> boolean,
		},
	},
}

-- The first catalog pet of a rarity, from the eggs or the VIP list
local function petOfRarity(rarity: string): PetCatalog.Pet
	for biome = 1, #BiomeCatalog.List do
		for _, pet in PetCatalog.getEggPool(biome) do
			if pet.Rarity == rarity then
				return pet
			end
		end
	end
	for _, pet in PetCatalog.VipPets do
		if pet.Rarity == rarity then
			return pet
		end
	end
	return PetCatalog.VipPets[1]
end

local function story(props: StoryProps)
	const controls = props.controls
	const clock = source(0)

	cleanup(RunService.Heartbeat:Connect(function(deltaTime: number)
		const rarity = RarityCatalog.get(controls.Hatching.Rarity())
		const total = HatchOverlayView.totalSeconds(rarity.Order) + 0.8
		clock((clock() + deltaTime * controls.Motion.Speed()) % total)
	end))

	return HatchOverlayView.view({
		Hatch = function(): HatchOverlayView.HatchReveal?
			const rarity = RarityCatalog.get(controls.Hatching.Rarity())
			const pet = petOfRarity(rarity.Name)
			const modifier = ModifierCatalog.get(controls.Hatching.Modifier())
			const note = controls.Hatching.Note()
			const biome = BiomeCatalog.get(pet.Biome or 10)
			return {
				EggName = biome.Name,
				EggColor = biome.EggColor,
				PetName = pet.Name,
				BuildPet = function()
					return PetVisual.build(pet.Id, modifier.Name)
				end,
				RarityName = rarity.DisplayName,
				RarityColor = rarity.Color,
				RarityOrder = rarity.Order,
				ModifierName = if modifier.Name ~= "None" then modifier.DisplayName else nil,
				ModifierColor = if modifier.Name ~= "None" then modifier.Color else nil,
				BoostText = "+52%",
				Note = if note == "" then nil else note,
			}
		end,
		Elapsed = function()
			return if controls.Motion.IsPlaying() then clock() else controls.Motion.Time()
		end,
		ReducedMotion = controls.Motion.ReducedMotion,
		OnSkip = function()
			clock(0)
		end,
	})
end

return {
	summary = "The egg hatch, more dramatic the rarer the pet. Plays on a loop.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
