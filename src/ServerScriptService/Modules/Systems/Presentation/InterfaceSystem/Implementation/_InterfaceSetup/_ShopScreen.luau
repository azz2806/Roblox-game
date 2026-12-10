--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const BombCatalog = require("@game/ServerScriptService/Modules/Catalogs/BombCatalog")
const BombModels = require("@game/ServerScriptService/Modules/Systems/Gameplay/ThrowSystem/SystemPackage/BombModels")
const DataClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataClientService")
const NotificationClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationClientService")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")
const PotionCatalog = require("@game/ServerScriptService/Modules/Catalogs/PotionCatalog")
const PotionClientService =
	require("@game/ServerScriptService/Modules/Systems/Economy/PotionSystem/SystemPackage/PotionClientService")
const Screen = require("@game/ServerScriptService/Modules/Utilities/Screen")
const StoreCatalog = require("@game/ServerScriptService/Modules/Catalogs/StoreCatalog")
const StoreClientService =
	require("@game/ServerScriptService/Modules/Systems/Economy/StoreSystem/SystemPackage/StoreClientService")
const ThrowClientService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/ThrowSystem/SystemPackage/ThrowClientService")

const InterfaceClientService = require("../../SystemPackage/InterfaceClientService")
const ShopPanelView = require("../Views/ShopPanelView")

const derive = Vide.derive
const useSignalState = VideCharm.useSignalState

const VIP_PET_PREFIX = "VipPet_"

local function robux(price: number): string
	return `R$ {price}`
end

local function shopScreen(present: () -> boolean)
	const data = useSignalState(DataClientService.getData)

	local function coins(): number
		const current = data()
		return if current then current.Coins else 0
	end

	const bombs = derive(function()
		const current = data()
		const owned = if current then current.Bomb else 1
		const list: { [number]: ShopPanelView.BombRow } = {}
		for index, bomb in BombCatalog.List do
			local state: ShopPanelView.BombState = "Locked"
			if index == owned then
				state = "Using"
			elseif index < owned then
				state = "Owned"
			elseif index == owned + 1 then
				state = "Next"
			end
			const shortfall = bomb.Cost - coins()
			list[index] = {
				Name = bomb.Name,
				Color = bomb.Color,
				BuildModel = function()
					return BombModels.build(bomb)
				end,
				MultiplierText = `x{NumberFormat.abbreviate(bomb.Multiplier)} throw distance`,
				CostText = `{NumberFormat.abbreviate(bomb.Cost)} coins`,
				State = state,
				DisabledReason = if state == "Next" and shortfall > 0
					then `You need {NumberFormat.abbreviate(shortfall)} more coins`
					else nil,
			}
		end
		return list
	end)

	const passes = derive(function()
		const current = data()
		const list: { [string]: ShopPanelView.PassRow } = {}
		for order, pass in StoreCatalog.Passes do
			const isOwned = current ~= nil and (current.Passes[pass.Id] == true or current.Passes.AllPasses == true)
			list[pass.Id] = {
				Name = pass.Name,
				Icon = pass.Icon,
				Description = pass.Description,
				PriceText = robux(pass.Price),
				Color = pass.Color,
				IsOwned = isOwned,
				Order = order,
			}
		end
		return list
	end)

	const potions = derive(function()
		const current = data()
		const list: { [string]: ShopPanelView.PotionRow } = {}
		for order, potion in PotionCatalog.List do
			const remaining = if current then current.Boosts[potion.Id] else nil
			list[potion.Id] = {
				Name = potion.Name,
				Color = potion.Color,
				Count = if current then current.Potions[potion.Id] or 0 else 0,
				TimeLeft = if remaining and remaining > 0 then NumberFormat.duration(remaining) else nil,
				Order = order,
			}
		end
		return list
	end)

	const products: { [string]: ShopPanelView.ProductRow } = {}
	for order, product in StoreCatalog.Products do
		if string.sub(product.Id, 1, #VIP_PET_PREFIX) ~= VIP_PET_PREFIX then
			products[product.Id] = {
				Name = product.Name,
				Description = product.Description,
				PriceText = robux(product.Price),
				Order = order,
			}
		end
	end

	return ShopPanelView.view({
		Coins = function()
			return NumberFormat.abbreviate(coins())
		end,
		Bombs = bombs,
		Passes = passes,
		Potions = potions,
		Products = function()
			return products
		end,
		OnBuyBomb = function()
			ThrowClientService:BuyNextBomb()
		end,
		OnBuyPass = function(passId)
			StoreClientService:PurchasePass(passId)
		end,
		OnDrinkPotion = function(potionId)
			PotionClientService:Use(potionId)
		end,
		OnBuyProduct = function(productId)
			StoreClientService:PurchaseProduct(productId)
		end,
		OnBlocked = function(reason)
			NotificationClientService:Show(reason, "Error")
		end,
		OnClose = function()
			InterfaceClientService:ClosePanel()
		end,
		IsCompact = Screen.isPhone,
		Scale = function()
			return Screen.fitScale(ShopPanelView.designSize(Screen.isPhone()))
		end,
		Present = present,
		ReducedMotion = Screen.isReducedMotion,
	})
end

return shopScreen
