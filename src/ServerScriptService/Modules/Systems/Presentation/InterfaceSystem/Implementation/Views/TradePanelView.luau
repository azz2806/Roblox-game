--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Button = require("@game/ServerScriptService/Modules/Components/Button")
const Card = require("@game/ServerScriptService/Modules/Components/Card")
const Panel = require("@game/ServerScriptService/Modules/Components/Panel")
const PetCard = require("@game/ServerScriptService/Modules/Components/PetCard")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create
const indexes = Vide.indexes
const read = Vide.read
const show = Vide.show

export type PlayerRow = {
	Name: string,
	Order: number,
	-- True once a request to this player is waiting for an answer
	IsRequested: boolean,
}

export type TradePet = {
	Name: string,
	RarityName: string,
	RarityColor: Color3,
	BuildModel: () -> Model,
	ModifierName: string?,
	ModifierColor: Color3?,
	BoostText: string,
	SortIndex: number,
	IsOffered: boolean,
	-- Equipped pets can't be offered
	IsEquipped: boolean,
}

export type OfferLine = {
	Text: string,
	Color: Color3,
	Order: number,
}

export type TradeSession = {
	PartnerName: string,
	MyReady: boolean,
	TheirReady: boolean,
	Status: string,
}

export type TradePanelProps = {
	-- Other players in the server, keyed by user id
	Players: () -> { [number]: PlayerRow },
	Session: () -> TradeSession?,
	-- The local player's pets, keyed by uid
	Inventory: () -> { [string]: TradePet },
	MyOffer: () -> { [string]: OfferLine },
	TheirOffer: () -> { [number]: OfferLine },
	MaxOffer: number,
	OnRequest: (userId: number) -> (),
	OnToggleOffer: (uid: string) -> (),
	OnSetReady: (isReady: boolean) -> (),
	OnCancel: () -> (),
	OnBlocked: (reason: string) -> (),
	OnClose: () -> (),
	IsCompact: (boolean | () -> boolean)?,
	Scale: (number | () -> number)?,
	Present: (() -> boolean)?,
	ReducedMotion: (boolean | () -> boolean)?,
}

-- Design sizes in UI units; the compact one fits a phone held sideways
const REGULAR_SIZE = Vector2.new(780, 560)
const COMPACT_SIZE = Vector2.new(640, 330)
const ROW_HEIGHT = 60
const LINE_HEIGHT = 22
const HEADER_HEIGHT = 24
const ACTION_HEIGHT = 48
const CARD_SIZE = Vector2.new(112, 136)
const SCROLL_BAR = 8
const SCROLL_GAP = 6
const STROKE_ROOM = 3
-- Each offer list takes half the column, less this share of the fixed rows
const LIST_SHRINK = (HEADER_HEIGHT * 3 + ACTION_HEIGHT + Theme.Gap * 3) / 2

local function countOf(map: { [any]: any }): number
	local count = 0
	for _ in map do
		count += 1
	end
	return count
end

local function text(props: {
	Text: string | () -> string,
	Size: UDim2,
	Position: UDim2?,
	LayoutOrder: (number | () -> number)?,
	Color: (Color3 | () -> Color3)?,
	TextSize: number?,
	Alignment: Enum.TextXAlignment?,
	Visible: (boolean | () -> boolean)?,
	ZIndex: number?,
}): GuiObject
	return create("TextLabel")({
		BackgroundTransparency = 1,
		Size = props.Size,
		Position = props.Position,
		LayoutOrder = props.LayoutOrder,
		Font = Theme.Font,
		Text = props.Text,
		TextColor3 = props.Color or Theme.Text,
		TextSize = props.TextSize or 18,
		TextXAlignment = props.Alignment or Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Visible = props.Visible,
		ZIndex = props.ZIndex,

		create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
	}) :: GuiObject
end

local function scroller(props: {
	Name: string,
	Size: UDim2,
	Position: UDim2?,
	Layout: Instance,
	Children: { any },
}): GuiObject
	return create("ScrollingFrame")({
		Name = props.Name,
		BackgroundColor3 = Theme.Background,
		BackgroundTransparency = 0.3,
		Position = props.Position,
		Size = props.Size,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = SCROLL_BAR,
		ScrollBarImageColor3 = Theme.MutedText,
		VerticalScrollBarInset = Enum.ScrollBarInset.None,
		ScrollingDirection = Enum.ScrollingDirection.Y,

		create("UICorner")({ CornerRadius = UDim.new(0, Theme.SmallCornerRadius) }),
		create("UIPadding")({
			PaddingLeft = UDim.new(0, Theme.Gap + STROKE_ROOM),
			PaddingRight = UDim.new(0, SCROLL_BAR + SCROLL_GAP + STROKE_ROOM),
			PaddingTop = UDim.new(0, Theme.Gap / 2 + STROKE_ROOM),
			PaddingBottom = UDim.new(0, Theme.Gap / 2 + STROKE_ROOM),
		}),
		props.Layout,
		props.Children,
	}) :: GuiObject
end

local function offerList(name: string, lines: () -> { [any]: OfferLine }, size: UDim2, position: UDim2)
	return scroller({
		Name = name,
		Size = size,
		Position = position,
		Layout = create("UIListLayout")({}),
		Children = {
			indexes(lines, function(line)
				return text({
					Text = function()
						return line().Text
					end,
					Color = function()
						return line().Color
					end,
					LayoutOrder = function()
						return line().Order
					end,
					TextSize = 16,
					Size = UDim2.new(1, 0, 0, LINE_HEIGHT),
				})
			end),
		},
	})
end

local Module = {}

function Module.designSize(isCompact: boolean): Vector2
	return if isCompact then COMPACT_SIZE else REGULAR_SIZE
end

function Module.view(props: TradePanelProps): Frame
	local function playersPage()
		return create("Frame")({
			Name = "PlayersPage",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),

			text({
				Text = "Pick a player to trade pets with.",
				Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
				Color = Theme.MutedText,
			}),
			text({
				Text = "No one else is here yet. Invite a friend!",
				Position = UDim2.fromOffset(0, HEADER_HEIGHT + Theme.Gap),
				Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
				Alignment = Enum.TextXAlignment.Center,
				Color = Theme.MutedText,
				ZIndex = 2,
				Visible = function()
					return next(props.Players()) == nil
				end,
			}),
			scroller({
				Name = "Players",
				Position = UDim2.fromOffset(0, HEADER_HEIGHT + Theme.Gap),
				Size = UDim2.new(1, 0, 1, -(HEADER_HEIGHT + Theme.Gap)),
				Layout = create("UIListLayout")({ Padding = UDim.new(0, Theme.Gap) }),
				Children = {
					indexes(props.Players, function(player, userId)
						return create("Frame")({
							Name = "Player",
							LayoutOrder = function()
								return player().Order
							end,
							Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
							Card(Theme.Info, Theme.SmallCornerRadius),
							text({
								Text = function()
									return player().Name
								end,
								Position = UDim2.fromOffset(14, 0),
								Size = UDim2.new(1, -200, 1, 0),
								TextSize = 22,
							}),
							Button({
								Name = "Request",
								Text = function()
									return if player().IsRequested then "Sent" else "Trade"
								end,
								Color = Theme.Info,
								TextSize = 18,
								Position = UDim2.new(1, -160, 0, 7),
								Size = UDim2.new(0, 150, 1, -14),
								DisabledReason = function()
									return if player().IsRequested then "Waiting for them to answer" else nil
								end,
								OnBlocked = props.OnBlocked,
								Activated = function()
									props.OnRequest(userId)
								end,
							}),
						})
					end),
				},
			}),
		})
	end

	local function sessionPage(session: () -> TradeSession)
		local function offerCount(): number
			return countOf(props.MyOffer())
		end

		return create("Frame")({
			Name = "SessionPage",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),

			text({
				Text = "Tap your pets to offer them",
				Size = UDim2.new(0.6, -Theme.Gap, 0, HEADER_HEIGHT),
				Color = Theme.MutedText,
				TextSize = 16,
			}),
			scroller({
				Name = "Inventory",
				Position = UDim2.fromOffset(0, HEADER_HEIGHT + Theme.Gap / 2),
				Size = UDim2.new(0.6, -Theme.Gap, 1, -(HEADER_HEIGHT + Theme.Gap / 2)),
				Layout = create("UIGridLayout")({
					CellSize = UDim2.fromOffset(CARD_SIZE.X, CARD_SIZE.Y),
					CellPadding = UDim2.fromOffset(Theme.Gap, Theme.Gap),
				}),
				Children = {
					indexes(props.Inventory, function(pet, uid)
						const first = pet()
						return PetCard({
							Name = first.Name,
							RarityName = first.RarityName,
							RarityColor = first.RarityColor,
							BuildModel = first.BuildModel,
							ModifierName = first.ModifierName,
							ModifierColor = first.ModifierColor,
							BoostText = first.BoostText,
							LayoutOrder = function()
								return pet().SortIndex
							end,
							IsEquipped = function()
								return pet().IsEquipped
							end,
							IsSelected = function()
								return pet().IsOffered
							end,
							Activated = function()
								const current = pet()
								if current.IsEquipped then
									props.OnBlocked("Unequip this pet before trading it")
								elseif not current.IsOffered and offerCount() >= props.MaxOffer then
									props.OnBlocked(`You can offer up to {props.MaxOffer} pets`)
								else
									props.OnToggleOffer(uid)
								end
							end,
						})
					end),
				},
			}),

			create("Frame")({
				Name = "Offers",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.fromScale(0.4, 1),

				text({
					Text = function()
						return `You give ({offerCount()}/{props.MaxOffer})`
					end,
					Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
					Color = function()
						return if session().MyReady then Theme.Good else Theme.Text
					end,
				}),
				offerList(
					"MyOffer",
					props.MyOffer,
					UDim2.new(1, 0, 0.5, -LIST_SHRINK),
					UDim2.fromOffset(0, HEADER_HEIGHT)
				),
				text({
					Text = function()
						return `{session().PartnerName} gives`
					end,
					Position = UDim2.new(0, 0, 0.5, HEADER_HEIGHT - LIST_SHRINK),
					Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
					Color = function()
						return if session().TheirReady then Theme.Good else Theme.Text
					end,
				}),
				offerList(
					"TheirOffer",
					props.TheirOffer,
					UDim2.new(1, 0, 0.5, -LIST_SHRINK),
					UDim2.new(0, 0, 0.5, HEADER_HEIGHT * 2 - LIST_SHRINK)
				),
				text({
					Text = function()
						return session().Status
					end,
					Position = UDim2.new(0, 0, 1, -(ACTION_HEIGHT + HEADER_HEIGHT + Theme.Gap * 2)),
					Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
					Alignment = Enum.TextXAlignment.Center,
					Color = Theme.Coins,
					TextSize = 17,
				}),
				Button({
					Name = "Ready",
					Text = function()
						return if session().MyReady then "Unready" else "Ready"
					end,
					Color = function()
						return if session().MyReady then Theme.Surface else Theme.Good
					end,
					TextSize = 20,
					Position = UDim2.new(0, 0, 1, -ACTION_HEIGHT),
					Size = UDim2.new(0.5, -Theme.Gap / 2, 0, ACTION_HEIGHT),
					Activated = function()
						props.OnSetReady(not session().MyReady)
					end,
				}),
				Button({
					Name = "Cancel",
					Text = "Cancel",
					Color = Theme.Danger,
					TextSize = 20,
					Position = UDim2.new(0.5, Theme.Gap / 2, 1, -ACTION_HEIGHT),
					Size = UDim2.new(0.5, -Theme.Gap / 2, 0, ACTION_HEIGHT),
					Activated = props.OnCancel,
				}),
			}),
		})
	end

	return Panel({
		Title = function()
			const session = props.Session()
			return if session then `Trading with {session.PartnerName}` else "Trade"
		end,
		Color = Theme.Info,
		DesignSize = function()
			return Module.designSize(read(props.IsCompact) == true)
		end,
		Scale = props.Scale,
		Present = props.Present,
		ReducedMotion = props.ReducedMotion,
		OnClose = props.OnClose,
		Body = {
			show(props.Session, function(session)
				return sessionPage(session :: any)
			end, playersPage),
		},
	})
end

return Module
