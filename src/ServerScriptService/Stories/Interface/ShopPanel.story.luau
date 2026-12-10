--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const BombCatalog = require("@game/ServerScriptService/Modules/Catalogs/BombCatalog")
const BombModels = require("@game/ServerScriptService/Modules/Systems/Gameplay/ThrowSystem/SystemPackage/BombModels")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")
const PotionCatalog = require("@game/ServerScriptService/Modules/Catalogs/PotionCatalog")
const ShopPanelView =
	require("@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/Views/ShopPanelView")
const StoreCatalog = require("@game/ServerScriptService/Modules/Catalogs/StoreCatalog")

const CONTROLS = {
	Player = UILabs.Ordered(
		UILabs.ControlGroup({
			Bomb = UILabs.Ordered(UILabs.Slider(3, 1, 20, 1), 1),
			Coins = UILabs.Ordered(UILabs.Slider(1500, 0, 100000, 100), 2),
			OwnsPasses = UILabs.Ordered(false, 3),
			Potions = UILabs.Ordered(UILabs.Slider(2, 0, 99, 1), 4),
		}),
		1
	),
	Layout = UILabs.Ordered(
		UILabs.ControlGroup({
			Tab = UILabs.Ordered(UILabs.Choose({ "Bombs", "Passes", "Potions" }), 1),
			IsCompact = UILabs.Ordered(false, 2),
		}),
		2
	),
}

type StoryProps = {
	controls: {
		Player: {
			Bomb: () -> number,
			Coins: () -> number,
			OwnsPasses: () -> boolean,
			Potions: () -> number,
		},
		Layout: { Tab: () -> ShopPanelView.ShopTab, IsCompact: () -> boolean },
	},
}

local function story(props: StoryProps)
	const controls = props.controls
	-- Changing the tab control mounts the panel again on that tab
	return Vide.indexes(function()
		return { [controls.Layout.Tab()] = true }
	end, function(_, tab)
		return ShopPanelView.view({
			InitialTab = tab :: ShopPanelView.ShopTab,
			Coins = function()
				return NumberFormat.abbreviate(controls.Player.Coins())
			end,
			Bombs = function()
				const list: { [number]: ShopPanelView.BombRow } = {}
				const owned = controls.Player.Bomb()
				for index, bomb in BombCatalog.List do
					const state: ShopPanelView.BombState = if index == owned
						then "Using"
						elseif index < owned then "Owned"
						elseif index == owned + 1 then "Next"
						else "Locked"
					const shortfall = bomb.Cost - controls.Player.Coins()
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
			end,
			Passes = function()
				const list: { [string]: ShopPanelView.PassRow } = {}
				for order, pass in StoreCatalog.Passes do
					list[pass.Id] = {
						Name = pass.Name,
						Icon = pass.Icon,
						Description = pass.Description,
						PriceText = `R$ {pass.Price}`,
						Color = pass.Color,
						IsOwned = controls.Player.OwnsPasses(),
						Order = order,
					}
				end
				return list
			end,
			Potions = function()
				const list: { [string]: ShopPanelView.PotionRow } = {}
				for order, potion in PotionCatalog.List do
					list[potion.Id] = {
						Name = potion.Name,
						Color = potion.Color,
						Count = controls.Player.Potions(),
						TimeLeft = if order == 1 then "14:59" else nil,
						Order = order,
					}
				end
				return list
			end,
			Products = function()
				const list: { [string]: ShopPanelView.ProductRow } = {}
				for order, product in StoreCatalog.Products do
					if not string.find(product.Id, "VipPet_", 1, true) then
						list[product.Id] = {
							Name = product.Name,
							Description = product.Description,
							PriceText = `R$ {product.Price}`,
							Order = order,
						}
					end
				end
				return list
			end,
			OnBuyBomb = function()
				print("Buy bomb")
			end,
			OnBuyPass = function(passId)
				print("Buy pass", passId)
			end,
			OnDrinkPotion = function(potionId)
				print("Drink", potionId)
			end,
			OnBuyProduct = function(productId)
				print("Buy product", productId)
			end,
			OnBlocked = function(reason)
				print("Blocked:", reason)
			end,
			OnClose = function()
				print("Close")
			end,
			IsCompact = controls.Layout.IsCompact,
		})
	end)
end

return {
	summary = "The shop: bombs bought with coins, gamepasses, and potions.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
