--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const HudView =
	require("@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/Views/HudView")
const PotionCatalog = require("@game/ServerScriptService/Modules/Catalogs/PotionCatalog")
const RuneCatalog = require("@game/ServerScriptService/Modules/Catalogs/RuneCatalog")

const CONTROLS = {
	Stats = UILabs.Ordered(
		UILabs.ControlGroup({
			Power = UILabs.Ordered("12.5K", 1),
			Coins = UILabs.Ordered("3.2M", 2),
			Bomb = UILabs.Ordered("Stick of Dynamite", 3),
			BiomeProgress = UILabs.Ordered(UILabs.Slider(0.45, 0, 1, 0.01), 4),
			Boosts = UILabs.Ordered(UILabs.Slider(2, 0, 3, 1), 5),
		}),
		1
	),
	Throw = UILabs.Ordered(
		UILabs.ControlGroup({
			State = UILabs.Ordered(UILabs.Choose({ "Ready", "OffPad", "Throwing", "Hatching" }), 1),
			IsAutoThrowing = UILabs.Ordered(false, 2),
			IsAutoLocked = UILabs.Ordered(false, 3),
			IsHatchHidden = UILabs.Ordered(false, 4),
		}),
		2
	),
	Social = UILabs.Ordered(
		UILabs.ControlGroup({
			TradeRequests = UILabs.Ordered(UILabs.Slider(1, 0, 3, 1), 1),
			GiftsReady = UILabs.Ordered(UILabs.Slider(2, 0, 7, 1), 2),
		}),
		3
	),
	Runes = UILabs.Ordered(
		UILabs.ControlGroup({
			-- "None" hides the roll card
			Roll = UILabs.Ordered(UILabs.Choose({ "New", "Owned", "None" }), 1),
			Tier = UILabs.Ordered(UILabs.Slider(1, 1, 6, 1), 2),
		}),
		4
	),
	Layout = UILabs.Ordered(
		UILabs.ControlGroup({
			IsTouchLayout = UILabs.Ordered(false, 1),
			-- The panel the menu shows as selected
			OpenPanel = UILabs.Ordered(
				UILabs.Choose({ "None", "Pets", "Index", "Runes", "Shop", "Trade", "Gifts" }),
				3
			),
			-- Width of the screen in UI units, for fitting the biome bar
			ScreenWidth = UILabs.Ordered(UILabs.Slider(1280, 640, 1920, 1), 2),
		}),
		5
	),
}

type StoryProps = {
	controls: {
		Stats: {
			Power: () -> string,
			Coins: () -> string,
			Bomb: () -> string,
			BiomeProgress: () -> number,
			Boosts: () -> number,
		},
		Throw: {
			State: () -> string,
			IsAutoThrowing: () -> boolean,
			IsAutoLocked: () -> boolean,
			IsHatchHidden: () -> boolean,
		},
		Social: { TradeRequests: () -> number, GiftsReady: () -> number },
		Runes: { Roll: () -> string, Tier: () -> number },
		Layout: { IsTouchLayout: () -> boolean, ScreenWidth: () -> number, OpenPanel: () -> string },
	},
}

local function story(props: StoryProps)
	const controls = props.controls
	return HudView({
		Power = controls.Stats.Power,
		Coins = controls.Stats.Coins,
		BombName = controls.Stats.Bomb,
		BiomeText = function()
			return "Best 1.2Km  >  Sunny Beach at 12.5Km"
		end,
		BiomeProgress = controls.Stats.BiomeProgress,
		BiomeColor = function()
			return Color3.fromRGB(240, 200, 110)
		end,
		Boosts = function()
			const list: { [string]: HudView.Boost } = {}
			for order, potion in PotionCatalog.List do
				if order <= controls.Stats.Boosts() then
					list[potion.Id] = {
						Name = `x2 {potion.Id}`,
						Color = potion.Color,
						TimeLeft = "12:34",
						Order = order,
					}
				end
			end
			return list
		end,
		TradeRequests = function()
			const list: { [number]: HudView.TradeRequest } = {}
			for index = 1, controls.Social.TradeRequests() do
				list[index] =
					{ Name = if index == 1 then "AVeryLongDisplayName_123" else `Player{index}`, Order = index }
			end
			return list
		end,
		ThrowText = function()
			const state = controls.Throw.State()
			if state == "Throwing" or state == "Hatching" then
				return "..."
			end
			return if state == "OffPad" then "Go Throw!" else "THROW!"
		end,
		ThrowDisabledReason = function()
			const state = controls.Throw.State()
			if state == "Throwing" then
				return "Wait for your bomb to land"
			end
			return if state == "Hatching" then "Wait for your egg to hatch" else nil
		end,
		IsAutoThrowing = controls.Throw.IsAutoThrowing,
		IsAutoLocked = controls.Throw.IsAutoLocked,
		IsHatchHidden = controls.Throw.IsHatchHidden,
		GiftsReady = controls.Social.GiftsReady,
		RuneRoll = function(): HudView.RuneRoll?
			const roll = controls.Runes.Roll()
			if roll == "None" then
				return nil
			end
			const runes = RuneCatalog.getBenchRunes(1)
			const rune = runes[math.clamp(controls.Runes.Tier(), 1, #runes)]
			return {
				Id = controls.Runes.Tier(),
				Name = rune.Name,
				TierName = rune.Tier.Name,
				Color = rune.Tier.Color,
				IsNew = roll == "New",
			}
		end,
		OpenPanel = controls.Layout.OpenPanel,
		IsTouchLayout = controls.Layout.IsTouchLayout,
		TouchBottomClearance = function()
			return 102
		end,
		ScreenWidth = controls.Layout.ScreenWidth,
		OnThrow = function()
			print("Throw")
		end,
		OnToggleAuto = function()
			print("Toggle auto")
		end,
		OnToggleHatch = function()
			print("Toggle hatch animation")
		end,
		OnMenu = function(name)
			print("Menu", name)
		end,
		OnTeleport = function(destination)
			print("Teleport", destination)
		end,
		OnRespondTrade = function(userId, isAccepted)
			print("Trade answer", userId, isAccepted)
		end,
		OnBlocked = function(reason)
			print("Blocked:", reason)
		end,
	})
end

return {
	summary = "The always-on HUD: stats, biome bar, menu, teleports, throw, auto and egg buttons, and the rune roll card.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
