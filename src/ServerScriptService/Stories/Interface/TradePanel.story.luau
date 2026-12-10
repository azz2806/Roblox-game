--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const StoryData = require("../_StoryData")
const TradePanelView = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/Views/TradePanelView"
)

const source = Vide.source

const MAX_OFFER = 8

const CONTROLS = {
	Session = UILabs.Ordered(
		UILabs.ControlGroup({
			IsTrading = UILabs.Ordered(true, 1),
			TheirOffer = UILabs.Ordered(UILabs.Slider(3, 0, 8, 1), 2),
			TheyAreReady = UILabs.Ordered(false, 3),
			Countdown = UILabs.Ordered(false, 4),
		}),
		1
	),
	Players = UILabs.Ordered(
		UILabs.ControlGroup({
			Count = UILabs.Ordered(UILabs.Slider(4, 0, 12, 1), 1),
			Inventory = UILabs.Ordered(UILabs.Slider(20, 0, 60, 1), 2),
		}),
		2
	),
	Layout = UILabs.Ordered(
		UILabs.ControlGroup({
			IsCompact = UILabs.Ordered(false, 1),
		}),
		3
	),
}

type StoryProps = {
	controls: {
		Session: {
			IsTrading: () -> boolean,
			TheirOffer: () -> number,
			TheyAreReady: () -> boolean,
			Countdown: () -> boolean,
		},
		Players: { Count: () -> number, Inventory: () -> number },
		Layout: { IsCompact: () -> boolean },
	},
}

local function story(props: StoryProps)
	const controls = props.controls
	-- Stands in for the server's copy of the trade
	const offered = source({} :: { string })
	const isReady = source(false)

	local function lines(count: number, offset: number): { [any]: TradePanelView.OfferLine }
		const list = {}
		for index, display in StoryData.pets(count + offset) do
			if index > offset then
				list[index - offset] = {
					Text = `{display.Name}  {display.BoostText}`,
					Color = display.RarityColor,
					Order = index,
				}
			end
		end
		return list
	end

	return TradePanelView.view({
		Players = function()
			const list: { [number]: TradePanelView.PlayerRow } = {}
			for index = 1, controls.Players.Count() do
				list[index] = {
					Name = if index == 1 then StoryData.LONG_NAME else `Player{index}`,
					Order = index,
					IsRequested = index == 2,
				}
			end
			return list
		end,
		Session = function(): TradePanelView.TradeSession?
			if not controls.Session.IsTrading() then
				return nil
			end
			return {
				PartnerName = "Player2",
				MyReady = isReady(),
				TheirReady = controls.Session.TheyAreReady(),
				Status = if controls.Session.Countdown() then "Trading in 3..." else "Pick pets, then press Ready",
			}
		end,
		Inventory = function()
			const list: { [string]: TradePanelView.TradePet } = {}
			for index, display in StoryData.pets(controls.Players.Inventory()) do
				const uid = tostring(index)
				list[uid] = {
					Name = display.Name,
					RarityName = display.RarityName,
					RarityColor = display.RarityColor,
					BuildModel = display.BuildModel,
					ModifierName = display.ModifierName,
					ModifierColor = display.ModifierColor,
					BoostText = display.BoostText,
					SortIndex = index,
					IsOffered = table.find(offered(), uid) ~= nil,
					IsEquipped = index <= 2,
				}
			end
			return list
		end,
		MyOffer = function()
			const list: { [string]: TradePanelView.OfferLine } = {}
			const all = StoryData.pets(controls.Players.Inventory())
			for order, uid in offered() do
				const display = all[tonumber(uid) :: number]
				if display then
					list[uid] = {
						Text = `{display.Name}  {display.BoostText}`,
						Color = display.RarityColor,
						Order = order,
					}
				end
			end
			return list
		end,
		TheirOffer = function()
			return lines(controls.Session.TheirOffer(), 30)
		end,
		MaxOffer = MAX_OFFER,
		OnRequest = function(userId)
			print("Request", userId)
		end,
		OnToggleOffer = function(uid)
			const nextOffer = table.clone(offered())
			const index = table.find(nextOffer, uid)
			if index then
				table.remove(nextOffer, index)
			else
				table.insert(nextOffer, uid)
			end
			offered(nextOffer)
		end,
		OnSetReady = function(ready)
			isReady(ready)
		end,
		OnCancel = function()
			print("Cancel")
		end,
		OnBlocked = function(reason)
			print("Blocked:", reason)
		end,
		OnClose = function()
			print("Close")
		end,
		IsCompact = controls.Layout.IsCompact,
	})
end

return {
	summary = "Trading: the player list, then picking pets and readying up.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
