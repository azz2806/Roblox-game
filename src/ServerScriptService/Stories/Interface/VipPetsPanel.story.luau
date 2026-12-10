--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const PetViews = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/_InterfaceSetup/_PetViews"
)
const StoreCatalog = require("@game/ServerScriptService/Modules/Catalogs/StoreCatalog")
const VipPetsPanelView = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/Views/VipPetsPanelView"
)

const CONTROLS = {
	Layout = UILabs.Ordered(
		UILabs.ControlGroup({
			IsCompact = UILabs.Ordered(false, 1),
		}),
		1
	),
}

type StoryProps = {
	controls: { Layout: { IsCompact: () -> boolean } },
}

local function story(props: StoryProps)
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
			print("Buy", productId)
		end,
		OnClose = function()
			print("Close")
		end,
		IsCompact = props.controls.Layout.IsCompact,
	})
end

return {
	summary = "The VIP pet stand's shop, one pet of every rarity.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
