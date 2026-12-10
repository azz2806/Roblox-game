--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")
const DataClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataClientService")
const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const PetVisual = require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetVisual")
const RarityCatalog = require("@game/ServerScriptService/Modules/Catalogs/RarityCatalog")
const Screen = require("@game/ServerScriptService/Modules/Utilities/Screen")

const InterfaceClientService = require("../../SystemPackage/InterfaceClientService")
const IndexPanelView = require("../Views/IndexPanelView")

const PetViews = require("./_PetViews")

const source = Vide.source

-- The page after the last biome lists the VIP pets
const VIP_PAGE = #BiomeCatalog.List + 1

local function getPagePets(page: number): { PetCatalog.Pet }
	return if page == VIP_PAGE then PetCatalog.VipPets else PetCatalog.getEggPool(page)
end

local function indexScreen(present: () -> boolean)
	const discovered = VideCharm.useSignalState(function()
		const data = DataClientService.getData()
		return if data then data.Discovered else nil
	end)
	const page = source(1)

	local function isFound(petId: string): boolean
		const found = discovered()
		return found ~= nil and found[petId] == true
	end

	local function turn(step: number)
		page((page() - 1 + step) % VIP_PAGE + 1)
	end

	return IndexPanelView.view({
		PageTitle = function()
			if page() == VIP_PAGE then
				return "VIP Pets"
			end
			return `World {page()}: {BiomeCatalog.get(page()).Name}`
		end,
		PageProgress = function()
			const pets = getPagePets(page())
			local found = 0
			for _, pet in pets do
				if isFound(pet.Id) then
					found += 1
				end
			end
			return `{found} / {#pets} found`
		end,
		TotalProgress = function()
			local found = 0
			local total = 0
			for index = 1, VIP_PAGE do
				for _, pet in getPagePets(index) do
					total += 1
					if isFound(pet.Id) then
						found += 1
					end
				end
			end
			return `Pets found: {found} / {total}`
		end,
		Pets = function()
			const list: { [string]: IndexPanelView.IndexPet } = {}
			for order, pet in getPagePets(page()) do
				if isFound(pet.Id) then
					const display = PetViews.display({ PetId = pet.Id, Modifier = "None" })
					-- A different key from the silhouette's, so finding a pet
					-- builds a new card with the real model
					list[`{pet.Id}:Found`] = {
						Name = display.Name,
						RarityName = display.RarityName,
						RarityColor = display.RarityColor,
						BuildModel = display.BuildModel,
						IsFound = true,
						DetailText = display.BoostText,
						Order = order,
					}
				else
					const rarity = RarityCatalog.get(pet.Rarity)
					list[pet.Id] = {
						Name = "???",
						RarityName = rarity.DisplayName,
						RarityColor = rarity.Color,
						BuildModel = function()
							return PetVisual.build(pet.Id, "None")
						end,
						IsFound = false,
						DetailText = "Not found",
						Order = order,
					}
				end
			end
			return list
		end,
		OnPrevious = function()
			turn(-1)
		end,
		OnNext = function()
			turn(1)
		end,
		OnClose = function()
			InterfaceClientService:ClosePanel()
		end,
		IsCompact = Screen.isPhone,
		Scale = function()
			return Screen.fitScale(IndexPanelView.designSize(Screen.isPhone()))
		end,
		Present = present,
		ReducedMotion = Screen.isReducedMotion,
	})
end

return indexScreen
