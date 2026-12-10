--!strict
const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const Screen = require("@game/ServerScriptService/Modules/Utilities/Screen")
const StoreCatalog = require("@game/ServerScriptService/Modules/Catalogs/StoreCatalog")
const StoreClientService =
	require("@game/ServerScriptService/Modules/Systems/Economy/StoreSystem/SystemPackage/StoreClientService")

const InterfaceClientService = require("../../SystemPackage/InterfaceClientService")
const VipPetsPanelView = require("../Views/VipPetsPanelView")

const PetViews = require("./_PetViews")

local function vipPetsScreen(present: () -> boolean)
	const offers: { [string]: VipPetsPanelView.VipPetOffer } = {}
	for order, pet in PetCatalog.VipPets do
		const productId = StoreCatalog.getVipPetProductId(pet.Id)
		const product = StoreCatalog.getProduct(productId)
		const display = PetViews.display({ PetId = pet.Id, Modifier = "None" })
		offers[productId] = {
			Name = display.Name,
			RarityName = display.RarityName,
			RarityColor = display.RarityColor,
			BuildModel = display.BuildModel,
			BoostText = display.BoostText,
			PriceText = if product then `R$ {product.Price}` else "Unavailable",
			Order = order,
		}
	end

	return VipPetsPanelView.view({
		Offers = function()
			return offers
		end,
		OnBuy = function(productId)
			StoreClientService:PurchaseProduct(productId)
		end,
		OnClose = function()
			InterfaceClientService:ClosePanel()
		end,
		IsCompact = Screen.isPhone,
		Scale = function()
			return Screen.fitScale(VipPetsPanelView.designSize(Screen.isPhone()))
		end,
		Present = present,
		ReducedMotion = Screen.isReducedMotion,
	})
end

return vipPetsScreen
