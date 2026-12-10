--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Button = require("@game/ServerScriptService/Modules/Components/Button")
const Card = require("@game/ServerScriptService/Modules/Components/Card")
const ModelPreview = require("@game/ServerScriptService/Modules/Components/ModelPreview")
const Panel = require("@game/ServerScriptService/Modules/Components/Panel")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create
const indexes = Vide.indexes
const read = Vide.read
const source = Vide.source
const switch = Vide.switch

export type BombState = "Using" | "Owned" | "Next" | "Locked"

export type BombRow = {
	Name: string,
	Color: Color3,
	-- Builds the bomb's model for its 3D preview
	BuildModel: () -> Model,
	MultiplierText: string,
	CostText: string,
	State: BombState,
	-- Why the next bomb can't be bought yet
	DisabledReason: string?,
}

export type PassRow = {
	Name: string,
	-- An emoji drawn in a badge beside the name
	Icon: string,
	Description: string,
	PriceText: string,
	Color: Color3,
	IsOwned: boolean,
	Order: number,
}

export type PotionRow = {
	Name: string,
	Color: Color3,
	Count: number,
	-- Time left on the active boost, or nil when none is running
	TimeLeft: string?,
	Order: number,
}

export type ProductRow = {
	Name: string,
	Description: string,
	PriceText: string,
	Order: number,
}

export type ShopTab = "Bombs" | "Passes" | "Potions"

export type ShopPanelProps = {
	Coins: () -> string,
	-- Keyed by bomb index
	Bombs: () -> { [number]: BombRow },
	-- Keyed by pass id
	Passes: () -> { [string]: PassRow },
	-- Keyed by potion id
	Potions: () -> { [string]: PotionRow },
	-- Keyed by product id
	Products: () -> { [string]: ProductRow },
	OnBuyBomb: () -> (),
	OnBuyPass: (passId: string) -> (),
	OnDrinkPotion: (potionId: string) -> (),
	OnBuyProduct: (productId: string) -> (),
	OnBlocked: (reason: string) -> (),
	OnClose: () -> (),
	InitialTab: ShopTab?,
	IsCompact: (boolean | () -> boolean)?,
	Scale: (number | () -> number)?,
	Present: (() -> boolean)?,
	ReducedMotion: (boolean | () -> boolean)?,
}

-- Design sizes in UI units; the compact one fits a phone held sideways
const REGULAR_SIZE = Vector2.new(780, 560)
const COMPACT_SIZE = Vector2.new(640, 330)
const TAB_HEIGHT = 48
const PASS_ICON_SIZE = 36
const ROW_HEIGHT = 64
const SCROLL_BAR = 8
const SCROLL_GAP = 6
const STROKE_ROOM = 3
const POTION_COLOR = Color3.fromRGB(170, 120, 255)

const TABS: { { Id: ShopTab, Color: Color3 } } = {
	{ Id = "Bombs", Color = Theme.Accent },
	{ Id = "Passes", Color = Theme.Robux },
	{ Id = "Potions", Color = POTION_COLOR },
}

local function label(props: {
	Text: string | () -> string,
	Size: UDim2,
	Position: UDim2?,
	TextSize: number?,
	Color: (Color3 | () -> Color3)?,
	Alignment: Enum.TextXAlignment?,
	IsWrapped: boolean?,
}): GuiObject
	return create("TextLabel")({
		BackgroundTransparency = 1,
		Size = props.Size,
		Position = props.Position,
		Font = Theme.Font,
		Text = props.Text,
		TextColor3 = props.Color or Theme.Text,
		TextSize = props.TextSize or 18,
		TextXAlignment = props.Alignment or Enum.TextXAlignment.Left,
		TextWrapped = props.IsWrapped == true,
		TextTruncate = if props.IsWrapped then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd,

		create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
	}) :: GuiObject
end

local function scrollList(children: { any }, layout: Instance): ScrollingFrame
	return create("ScrollingFrame")({
		Name = "List",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, TAB_HEIGHT + Theme.Gap),
		Size = UDim2.new(1, 0, 1, -(TAB_HEIGHT + Theme.Gap)),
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
		layout,
		children,
	}) :: ScrollingFrame
end

local function rowFrame(order: number | () -> number, tint: Color3 | () -> Color3, children: { any }): Frame
	return create("Frame")({
		Name = "Row",
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		Card(tint, Theme.SmallCornerRadius),
		children,
	}) :: Frame
end

local Module = {}

function Module.designSize(isCompact: boolean): Vector2
	return if isCompact then COMPACT_SIZE else REGULAR_SIZE
end

function Module.view(props: ShopPanelProps): Frame
	const tab = source(props.InitialTab or "Bombs")

	local function bombsPage()
		return scrollList({
			indexes(props.Bombs, function(bomb, index)
				return rowFrame(index, function()
					return bomb().Color
				end, {
					ModelPreview({
						Build = bomb().BuildModel,
						Position = UDim2.fromOffset(6, 4),
						Size = UDim2.fromOffset(54, 54),
					}),
					label({
						Text = function()
							return bomb().Name
						end,
						Position = UDim2.fromOffset(62, 6),
						Size = UDim2.new(0.5, -62, 0, 28),
						TextSize = 22,
					}),
					label({
						Text = function()
							return bomb().MultiplierText
						end,
						Position = UDim2.fromOffset(62, 34),
						Size = UDim2.new(0.5, -62, 0, 22),
						TextSize = 16,
						Color = Theme.MutedText,
					}),
					switch(function()
						return bomb().State
					end)({
						Using = function()
							return label({
								Text = "Using",
								Position = UDim2.new(1, -170, 0, 0),
								Size = UDim2.new(0, 160, 1, 0),
								Alignment = Enum.TextXAlignment.Center,
								Color = Theme.Good,
								TextSize = 20,
							})
						end,
						Owned = function()
							return label({
								Text = "Owned",
								Position = UDim2.new(1, -170, 0, 0),
								Size = UDim2.new(0, 160, 1, 0),
								Alignment = Enum.TextXAlignment.Center,
								Color = Theme.MutedText,
								TextSize = 20,
							})
						end,
						Next = function()
							return Button({
								Name = "Buy",
								Text = function()
									return `Buy {bomb().CostText}`
								end,
								Color = Theme.Coins,
								TextSize = 18,
								Position = UDim2.new(1, -170, 0, 8),
								Size = UDim2.new(0, 160, 1, -16),
								DisabledReason = function()
									return bomb().DisabledReason
								end,
								OnBlocked = props.OnBlocked,
								Activated = props.OnBuyBomb,
							})
						end,
						Locked = function()
							return label({
								Text = function()
									return `{bomb().CostText}`
								end,
								Position = UDim2.new(1, -170, 0, 0),
								Size = UDim2.new(0, 160, 1, 0),
								Alignment = Enum.TextXAlignment.Center,
								Color = Theme.MutedText,
								TextSize = 18,
							})
						end,
					}),
				})
			end),
		}, create("UIListLayout")({ Padding = UDim.new(0, Theme.Gap) }))
	end

	local function passesPage()
		return scrollList(
			{
				indexes(props.Passes, function(pass, passId)
					return create("Frame")({
						Name = passId,
						LayoutOrder = function()
							return pass().Order
						end,
						Card(function()
							return pass().Color
						end),
						create("TextLabel")({
							Name = "Icon",
							Position = UDim2.fromOffset(8, 6),
							Size = UDim2.fromOffset(PASS_ICON_SIZE, PASS_ICON_SIZE),
							BackgroundColor3 = function()
								return pass().Color
							end,
							Text = function()
								return pass().Icon
							end,
							TextScaled = true,

							create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
							create("UIStroke")({
								ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
								Color = Theme.Outline,
								Thickness = 2,
							}),
							create("UIPadding")({
								PaddingTop = UDim.new(0, 4),
								PaddingBottom = UDim.new(0, 4),
								PaddingLeft = UDim.new(0, 4),
								PaddingRight = UDim.new(0, 4),
							}),
						}),
						label({
							Text = function()
								return pass().Name
							end,
							Position = UDim2.fromOffset(PASS_ICON_SIZE + 16, 8),
							Size = UDim2.new(1, -(PASS_ICON_SIZE + 24), 0, 28),
							TextSize = 22,
						}),
						label({
							Text = function()
								return pass().Description
							end,
							Position = UDim2.fromOffset(10, 46),
							Size = UDim2.new(1, -20, 0, 52),
							TextSize = 15,
							IsWrapped = true,
							Color = Theme.MutedText,
						}),
						Button({
							Name = "Buy",
							Text = function()
								return if pass().IsOwned then "Owned" else pass().PriceText
							end,
							Color = Theme.Robux,
							TextSize = 20,
							Position = UDim2.new(0, 10, 1, -54),
							Size = UDim2.new(1, -20, 0, 46),
							DisabledReason = function()
								return if pass().IsOwned then "You already own this" else nil
							end,
							OnBlocked = props.OnBlocked,
							Activated = function()
								props.OnBuyPass(passId)
							end,
						}),
					})
				end),
			},
			create("UIGridLayout")({
				CellSize = UDim2.new(1 / 3, -Theme.Gap, 0, 160),
				CellPadding = UDim2.fromOffset(Theme.Gap, Theme.Gap),
			})
		)
	end

	local function potionsPage()
		return scrollList({
			create("Frame")({
				Name = "Owned",
				LayoutOrder = 1,
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 150),

				create("UIGridLayout")({
					CellSize = UDim2.new(1 / 3, -Theme.Gap, 1, 0),
					CellPadding = UDim2.fromOffset(Theme.Gap, 0),
				}),
				indexes(props.Potions, function(potion, potionId)
					return create("Frame")({
						Name = potionId,
						LayoutOrder = function()
							return potion().Order
						end,
						Card(function()
							return potion().Color
						end),
						label({
							Text = function()
								return `{potion().Name} x{potion().Count}`
							end,
							Position = UDim2.fromOffset(10, 8),
							Size = UDim2.new(1, -20, 0, 26),
							TextSize = 20,
						}),
						label({
							Text = function()
								const timeLeft = potion().TimeLeft
								return if timeLeft then `Active: {timeLeft} left` else "Not active"
							end,
							Position = UDim2.fromOffset(10, 38),
							Size = UDim2.new(1, -20, 0, 22),
							TextSize = 16,
							Color = Theme.MutedText,
						}),
						Button({
							Name = "Drink",
							Text = "Drink",
							Color = function()
								return potion().Color
							end,
							TextSize = 20,
							Position = UDim2.new(0, 10, 1, -56),
							Size = UDim2.new(1, -20, 0, 48),
							DisabledReason = function()
								return if potion().Count <= 0 then "You have none. Buy more below!" else nil
							end,
							OnBlocked = props.OnBlocked,
							Activated = function()
								props.OnDrinkPotion(potionId)
							end,
						}),
					})
				end),
			}),
			indexes(props.Products, function(product, productId)
				return rowFrame(
					function()
						return 10 + product().Order
					end,
					POTION_COLOR,
					{
						label({
							Text = function()
								return product().Name
							end,
							Position = UDim2.fromOffset(14, 6),
							Size = UDim2.new(1, -200, 0, 28),
							TextSize = 22,
						}),
						label({
							Text = function()
								return product().Description
							end,
							Position = UDim2.fromOffset(14, 34),
							Size = UDim2.new(1, -200, 0, 22),
							TextSize = 16,
							Color = Theme.MutedText,
						}),
						Button({
							Name = "Buy",
							Text = function()
								return product().PriceText
							end,
							Color = Theme.Robux,
							TextSize = 18,
							Position = UDim2.new(1, -170, 0, 8),
							Size = UDim2.new(0, 160, 1, -16),
							Activated = function()
								props.OnBuyProduct(productId)
							end,
						}),
					}
				)
			end),
		}, create("UIListLayout")({ Padding = UDim.new(0, Theme.Gap) }))
	end

	const tabButtons = {}
	for order, entry in TABS do
		table.insert(
			tabButtons,
			Button({
				Name = entry.Id,
				LayoutOrder = order,
				Text = entry.Id,
				TextSize = 20,
				Size = UDim2.fromOffset(140, TAB_HEIGHT),
				Color = function()
					return if tab() == entry.Id then entry.Color else entry.Color:Lerp(Theme.Outline, 0.45)
				end,
				Activated = function()
					tab(entry.Id)
				end,
			})
		)
	end

	return Panel({
		Title = "Shop",
		Color = Theme.Coins,
		DesignSize = function()
			return Module.designSize(read(props.IsCompact) == true)
		end,
		Scale = props.Scale,
		Present = props.Present,
		ReducedMotion = props.ReducedMotion,
		OnClose = props.OnClose,
		Body = {
			create("Frame")({
				Name = "Tabs",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, TAB_HEIGHT),

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					Padding = UDim.new(0, Theme.Gap),
				}),
				tabButtons,
			}),
			label({
				Text = function()
					return `Coins: {props.Coins()}`
				end,
				Position = UDim2.new(1, -170, 0, 0),
				Size = UDim2.fromOffset(170, TAB_HEIGHT),
				Alignment = Enum.TextXAlignment.Right,
				Color = Theme.Coins,
				TextSize = 22,
			}),
			switch(tab)({
				Bombs = bombsPage,
				Passes = passesPage,
				Potions = potionsPage,
			}),
		},
	})
end

return Module
