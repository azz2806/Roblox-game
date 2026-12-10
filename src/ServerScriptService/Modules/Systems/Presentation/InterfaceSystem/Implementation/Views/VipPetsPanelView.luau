--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Button = require("@game/ServerScriptService/Modules/Components/Button")
const Panel = require("@game/ServerScriptService/Modules/Components/Panel")
const PetCard = require("@game/ServerScriptService/Modules/Components/PetCard")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create
const indexes = Vide.indexes
const read = Vide.read

export type VipPetOffer = {
	Name: string,
	RarityName: string,
	RarityColor: Color3,
	BuildModel: () -> Model,
	BoostText: string,
	PriceText: string,
	Order: number,
}

export type VipPetsPanelProps = {
	-- Keyed by product id
	Offers: () -> { [string]: VipPetOffer },
	OnBuy: (productId: string) -> (),
	OnClose: () -> (),
	IsCompact: (boolean | () -> boolean)?,
	Scale: (number | () -> number)?,
	Present: (() -> boolean)?,
	ReducedMotion: (boolean | () -> boolean)?,
}

-- Design sizes in UI units; the compact one fits a phone held sideways
const REGULAR_SIZE = Vector2.new(780, 560)
const COMPACT_SIZE = Vector2.new(640, 330)
const CELL_SIZE = Vector2.new(132, 196)
const CARD_HEIGHT = 140
const SCROLL_BAR = 8
const SCROLL_GAP = 6
const STROKE_ROOM = 3

local Module = {}

function Module.designSize(isCompact: boolean): Vector2
	return if isCompact then COMPACT_SIZE else REGULAR_SIZE
end

function Module.view(props: VipPetsPanelProps): Frame
	return Panel({
		Title = "VIP Pets",
		Color = Theme.Coins,
		DesignSize = function()
			return Module.designSize(read(props.IsCompact) == true)
		end,
		Scale = props.Scale,
		Present = props.Present,
		ReducedMotion = props.ReducedMotion,
		OnClose = props.OnClose,
		Body = {
			create("TextLabel")({
				Name = "Hint",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 26),
				Font = Theme.Font,
				Text = "Exclusive pets, as strong as Red Canyon pets. You can buy each one more than once.",
				TextColor3 = Theme.MutedText,
				TextSize = 16,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			create("ScrollingFrame")({
				Name = "Offers",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, 34),
				Size = UDim2.new(1, 0, 1, -34),
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollBarThickness = SCROLL_BAR,
				ScrollBarImageColor3 = Theme.MutedText,
				VerticalScrollBarInset = Enum.ScrollBarInset.None,
				ScrollingDirection = Enum.ScrollingDirection.Y,

				create("UIPadding")({
					PaddingLeft = UDim.new(0, STROKE_ROOM),
					PaddingRight = UDim.new(0, SCROLL_BAR + SCROLL_GAP + STROKE_ROOM),
					PaddingTop = UDim.new(0, STROKE_ROOM),
					PaddingBottom = UDim.new(0, STROKE_ROOM),
				}),
				create("UIGridLayout")({
					CellSize = UDim2.fromOffset(CELL_SIZE.X, CELL_SIZE.Y),
					CellPadding = UDim2.fromOffset(Theme.Gap, Theme.Gap),
				}),
				indexes(props.Offers, function(offer, productId)
					const first = offer()
					return create("Frame")({
						Name = productId,
						BackgroundTransparency = 1,
						LayoutOrder = first.Order,

						PetCard({
							Name = first.Name,
							RarityName = first.RarityName,
							RarityColor = first.RarityColor,
							BuildModel = first.BuildModel,
							BoostText = first.BoostText,
							Size = UDim2.new(1, 0, 0, CARD_HEIGHT),
						}),
						Button({
							Name = "Buy",
							Text = function()
								return offer().PriceText
							end,
							Color = Theme.Robux,
							TextSize = 18,
							Position = UDim2.new(0, 0, 1, -48),
							Size = UDim2.new(1, 0, 0, 48),
							Activated = function()
								props.OnBuy(productId)
							end,
						}),
					})
				end),
			}),
		},
	})
end

return Module
