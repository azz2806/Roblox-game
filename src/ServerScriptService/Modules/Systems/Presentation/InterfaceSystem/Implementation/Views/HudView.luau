--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Button = require("@game/ServerScriptService/Modules/Components/Button")
const Card = require("@game/ServerScriptService/Modules/Components/Card")
const ProgressBar = require("@game/ServerScriptService/Modules/Components/ProgressBar")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create
const indexes = Vide.indexes
const source = Vide.source
const spring = Vide.spring

export type Boost = {
	Name: string,
	Color: Color3,
	TimeLeft: string,
	Order: number,
}

export type TradeRequest = {
	Name: string,
	Order: number,
}

export type RuneRoll = {
	-- Different for every roll, so a repeat of the same rune pops again
	Id: number,
	Name: string,
	TierName: string,
	Color: Color3,
	IsNew: boolean,
}

export type MenuButton = "Pets" | "Index" | "Runes" | "Shop" | "Trade" | "Gifts"
export type Destination = "LaunchPad" | "Training" | "Hub"

export type HudProps = {
	Power: () -> string,
	Coins: () -> string,
	BombName: () -> string,
	BiomeText: () -> string,
	-- 0 to 1 through the current biome
	BiomeProgress: () -> number,
	BiomeColor: () -> Color3,
	-- Keyed by potion id
	Boosts: () -> { [string]: Boost },
	-- Keyed by the requester's user id
	TradeRequests: () -> { [number]: TradeRequest },
	ThrowText: () -> string,
	ThrowDisabledReason: () -> string?,
	IsAutoThrowing: () -> boolean,
	-- Locked until the player joins the group; pressing it then asks them to
	IsAutoLocked: () -> boolean,
	IsHatchHidden: () -> boolean,
	-- The latest rune roll while it shows, or nil
	RuneRoll: () -> RuneRoll?,
	-- Gifts the player can claim now, shown as a badge on the Gifts button
	GiftsReady: () -> number,
	OpenPanel: () -> string?,
	IsTouchLayout: () -> boolean,
	-- UI units the throw button stays above the bottom edge on touch screens,
	-- clearing Roblox's jump button
	TouchBottomClearance: () -> number,
	-- Width of the screen in UI units, for fitting the biome bar
	ScreenWidth: () -> number,
	OnThrow: () -> (),
	OnToggleAuto: () -> (),
	OnToggleHatch: () -> (),
	OnMenu: (name: MenuButton) -> (),
	OnTeleport: (destination: Destination) -> (),
	OnRespondTrade: (userId: number, isAccepted: boolean) -> (),
	OnBlocked: (reason: string) -> (),
}

const EDGE = 12
const STAT_WIDTH = 176
const STAT_HEIGHT = 38
const MENU_SIZE = 64
const TELEPORT_HEIGHT = 46
const MENU_COLUMNS = 3
const BADGE_SIZE = 24
const MENU_BAR_GAP = 9
const MENU_WIDTH = MENU_SIZE * MENU_COLUMNS + Theme.Gap * (MENU_COLUMNS - 1)
const BIOME_BAR_HEIGHT = 32
const BIOME_BAR_MAX_WIDTH = 440
const BIOME_BAR_MIN_WIDTH = 200
const THROW_SIZE = Vector2.new(220, 76)
const TOUCH_THROW_SIZE = Vector2.new(160, 66)
const AUTO_SIZE = Vector2.new(112, 52)
const REQUEST_SIZE = Vector2.new(300, 92)
const RUNE_ROLL_SIZE = Vector2.new(300, 58)
-- How far a rune roll card rises as it pops in
const RUNE_ROLL_RISE = 24

type MenuEntry = { Name: MenuButton, Icon: string, Color: Color3 }

-- Always on screen, beside the menu button
const QUICK_BUTTONS: { MenuEntry } = {
	{ Name = "Gifts", Icon = "🎁", Color = Color3.fromRGB(255, 110, 160) },
	{ Name = "Shop", Icon = "🛒", Color = Theme.Coins },
}

-- Inside the menu the menu button opens
const MENU: { MenuEntry } = {
	{ Name = "Pets", Icon = "🐾", Color = Color3.fromRGB(255, 120, 200) },
	{ Name = "Index", Icon = "📖", Color = Color3.fromRGB(150, 110, 255) },
	{ Name = "Runes", Icon = "💎", Color = Color3.fromRGB(70, 210, 200) },
	{ Name = "Trade", Icon = "🤝", Color = Theme.Info },
}
const MENU_COLOR = Color3.fromRGB(90, 100, 130)

const TELEPORTS: { { Destination: Destination, Text: string, Color: Color3 } } = {
	{ Destination = "LaunchPad", Text = "Launch", Color = Theme.Accent },
	{ Destination = "Training", Text = "Train", Color = Theme.Power },
	{ Destination = "Hub", Text = "Spawn", Color = Theme.Good },
}

local function statPill(icon: string, value: () -> string, color: Color3, order: number): Frame
	return create("Frame")({
		Name = icon,
		LayoutOrder = order,
		Size = UDim2.fromOffset(STAT_WIDTH, STAT_HEIGHT),
		BackgroundColor3 = color:Lerp(Theme.Outline, 0.25),

		create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
		create("UIGradient")({
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 185)),
		}),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Theme.Frame,
			Thickness = 3,
		}),
		create("TextLabel")({
			Name = "Icon",
			BackgroundColor3 = Theme.Frame,
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.fromOffset(STAT_HEIGHT - 6, STAT_HEIGHT - 6),
			Font = Theme.Font,
			Text = icon,
			TextColor3 = Theme.Text,
			TextSize = 20,

			create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			create("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Theme.Outline,
				Thickness = 2,
			}),
		}),
		create("TextLabel")({
			Name = "Value",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(STAT_HEIGHT + 4, 0),
			Size = UDim2.new(1, -(STAT_HEIGHT + 14), 1, 0),
			Font = Theme.Font,
			Text = value,
			TextColor3 = Theme.Text,
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
		}),
	}) :: Frame
end

local function boostPill(boost: () -> Boost): Frame
	return create("Frame")({
		Name = "Boost",
		LayoutOrder = function()
			return boost().Order
		end,
		Size = UDim2.fromOffset(STAT_WIDTH, 28),
		BackgroundColor3 = function()
			return boost().Color
		end,

		create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Theme.Outline,
			Thickness = 2,
		}),
		create("TextLabel")({
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Font = Theme.Font,
			Text = function()
				return `{boost().Name}  {boost().TimeLeft}`
			end,
			TextColor3 = Theme.Text,
			TextSize = 16,
			TextTruncate = Enum.TextTruncate.AtEnd,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
		}),
	}) :: Frame
end

local function tradeRequestCard(props: HudProps, request: () -> TradeRequest, userId: number): Frame
	return create("Frame")({
		Name = "TradeRequest",
		LayoutOrder = function()
			return request().Order
		end,
		Size = UDim2.fromOffset(REQUEST_SIZE.X, REQUEST_SIZE.Y),
		Card(Theme.Info),
		create("TextLabel")({
			Name = "Message",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(1, -20, 0, 26),
			Font = Theme.Font,
			Text = function()
				return `{request().Name} wants to trade`
			end,
			TextColor3 = Theme.Text,
			TextSize = 18,
			TextTruncate = Enum.TextTruncate.AtEnd,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
		}),
		Button({
			Name = "Accept",
			Text = "Accept",
			Color = Theme.Good,
			Position = UDim2.new(0, 10, 1, -54),
			Size = UDim2.new(0.5, -15, 0, 46),
			Activated = function()
				props.OnRespondTrade(userId, true)
			end,
		}),
		Button({
			Name = "Decline",
			Text = "No",
			Color = Theme.Danger,
			Position = UDim2.new(0.5, 5, 1, -54),
			Size = UDim2.new(0.5, -15, 0, 46),
			Activated = function()
				props.OnRespondTrade(userId, false)
			end,
		}),
	}) :: Frame
end

local function runeRollCard(roll: () -> RuneRoll): Frame
	const isIn = source(false)
	-- Flips after the first frame so the card springs in from below
	task.defer(isIn, true)
	const offset = spring(function()
		return if isIn() then 0 else RUNE_ROLL_RISE
	end, 0.25)
	const fade = spring(function()
		return if isIn() then 0 else 1
	end, 0.2)

	return create("Frame")({
		Name = "RuneRoll",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = function()
			return UDim2.new(0.5, 0, 1, offset())
		end,
		Size = UDim2.fromOffset(RUNE_ROLL_SIZE.X, RUNE_ROLL_SIZE.Y),
		BackgroundColor3 = Theme.Background,
		BackgroundTransparency = function()
			return 0.1 + fade() * 0.9
		end,

		create("UICorner")({ CornerRadius = UDim.new(0, Theme.CornerRadius) }),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = function()
				return roll().Color
			end,
			Thickness = 3,
			Transparency = fade,
		}),
		create("TextLabel")({
			Name = "Title",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(10, 4),
			Size = UDim2.new(1, -20, 0, 24),
			Font = Theme.Font,
			Text = function()
				return if roll().IsNew then `NEW {roll().TierName} rune!` else `{roll().TierName} rune (owned)`
			end,
			TextColor3 = function()
				return roll().Color
			end,
			TextTransparency = fade,
			TextSize = 18,
			TextTruncate = Enum.TextTruncate.AtEnd,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 2, Transparency = fade }),
		}),
		create("TextLabel")({
			Name = "RuneName",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(10, 28),
			Size = UDim2.new(1, -20, 0, 24),
			Font = Theme.Font,
			Text = function()
				return roll().Name
			end,
			TextColor3 = Theme.Text,
			TextTransparency = fade,
			TextSize = 20,
			TextTruncate = Enum.TextTruncate.AtEnd,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 2, Transparency = fade }),
		}),
	}) :: Frame
end

local function hudView(props: HudProps): Frame
	local function biomeBarWidth(): number
		const sides = math.max(STAT_WIDTH, MENU_WIDTH) + EDGE * 2
		return math.clamp(props.ScreenWidth() - sides * 2, BIOME_BAR_MIN_WIDTH, BIOME_BAR_MAX_WIDTH)
	end

	const isMenuOpen = source(false)
	const menuScale = spring(function()
		return if isMenuOpen() then 1 else 0.85
	end, 0.18)

	--[[
		A square button with an icon over a short label. A button for an open
		panel turns white with its color as the text, so it reads as selected.
	]]
	local function iconTile(entry: MenuEntry, order: number, onPress: () -> (), extra: { Instance }?)
		local function isSelected(): boolean
			return props.OpenPanel() == entry.Name
		end

		const children: { Instance } = {
			create("TextLabel")({
				Name = "Icon",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, 4),
				Size = UDim2.fromScale(1, 0.52),
				Font = Theme.Font,
				Text = entry.Icon,
				TextScaled = true,
			}) :: Instance,
			create("TextLabel")({
				Name = "Label",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -Theme.LipHeight - 3),
				Size = UDim2.new(1, -4, 0, 18),
				Font = Theme.Font,
				Text = entry.Name,
				TextColor3 = function()
					return if isSelected() then entry.Color else Theme.Text
				end,
				TextSize = 15,

				create("UIStroke")({
					Color = Theme.Outline,
					Thickness = 2,
					Transparency = function()
						return if isSelected() then 1 else 0
					end,
				}),
			}) :: Instance,
		}
		if extra then
			for _, instance in extra do
				table.insert(children, instance)
			end
		end

		return Button({
			Name = entry.Name,
			Text = "",
			LayoutOrder = order,
			Size = UDim2.fromOffset(MENU_SIZE, MENU_SIZE),
			Color = function()
				return if isSelected() then Theme.Text else entry.Color
			end,
			Activated = onPress,
			Children = children,
		})
	end

	const giftsBadge = create("TextLabel")({
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(BADGE_SIZE, BADGE_SIZE),
		BackgroundColor3 = Theme.Danger,
		Font = Theme.Font,
		Text = function()
			return tostring(props.GiftsReady())
		end,
		TextColor3 = Theme.Text,
		TextSize = 16,
		Visible = function()
			return props.GiftsReady() > 0
		end,
		ZIndex = 3,

		create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Theme.Frame,
			Thickness = 2,
		}),
	}) :: Instance

	-- The menu icon's three bars fold into an X while the menu is open
	const menuFold = spring(function()
		return if isMenuOpen() then 1 else 0
	end, 0.2)
	const menuBars = {}
	for index = 1, 3 do
		const offset = (index - 2) * MENU_BAR_GAP
		const turn = (2 - index) * 45
		table.insert(
			menuBars,
			create("Frame")({
				Name = "Bar",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = function()
					return UDim2.new(0.5, 0, 0.5, offset * (1 - menuFold()))
				end,
				Size = UDim2.fromOffset(28, 5),
				Rotation = function()
					return turn * menuFold()
				end,
				BackgroundColor3 = function()
					return if isMenuOpen() then MENU_COLOR else Theme.Text
				end,
				BackgroundTransparency = function()
					return if index == 2 then menuFold() else 0
				end,

				create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
				create("UIStroke")({
					Color = Theme.Outline,
					Thickness = 1.5,
					Transparency = function()
						return if index == 2 then menuFold() else 0
					end,
				}),
			})
		)
	end

	const topButtons = {}
	for order, entry in QUICK_BUTTONS do
		table.insert(
			topButtons,
			iconTile(entry, order, function()
				isMenuOpen(false)
				props.OnMenu(entry.Name)
			end, if entry.Name == "Gifts" then { giftsBadge } else nil)
		)
	end
	table.insert(
		topButtons,
		Button({
			Name = "Menu",
			Text = "",
			LayoutOrder = #QUICK_BUTTONS + 1,
			Size = UDim2.fromOffset(MENU_SIZE, MENU_SIZE),
			Color = function()
				return if isMenuOpen() then Theme.Text else MENU_COLOR
			end,
			Activated = function()
				isMenuOpen(not isMenuOpen())
			end,
			Children = {
				create("Frame")({
					Name = "Icon",
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.new(0.5, 0, 0, 8),
					Size = UDim2.fromOffset(30, 26),

					menuBars,
				}) :: Instance,
				create("TextLabel")({
					Name = "Label",
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -Theme.LipHeight - 3),
					Size = UDim2.new(1, -4, 0, 18),
					Font = Theme.Font,
					Text = function()
						return if isMenuOpen() then "Close" else "Menu"
					end,
					TextColor3 = function()
						return if isMenuOpen() then MENU_COLOR else Theme.Text
					end,
					TextSize = 15,
				}) :: Instance,
			},
		})
	)

	const menuButtons = {}
	for order, entry in MENU do
		table.insert(
			menuButtons,
			iconTile(entry, order, function()
				isMenuOpen(false)
				props.OnMenu(entry.Name)
			end)
		)
	end

	const teleportButtons = {}
	for order, entry in TELEPORTS do
		table.insert(
			teleportButtons,
			Button({
				Name = entry.Destination,
				Text = entry.Text,
				LayoutOrder = order,
				Size = UDim2.fromOffset(MENU_SIZE, TELEPORT_HEIGHT),
				TextSize = 16,
				Color = entry.Color,
				Activated = function()
					props.OnTeleport(entry.Destination)
				end,
			})
		)
	end

	return create("Frame")({
		Name = "Hud",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),

		create("Frame")({
			Name = "Stats",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(EDGE, EDGE),
			Size = UDim2.fromOffset(STAT_WIDTH, 0),
			AutomaticSize = Enum.AutomaticSize.Y,

			create("UIListLayout")({ Padding = UDim.new(0, 6) }),
			statPill("💪", props.Power, Theme.Power, 1),
			statPill("💰", props.Coins, Theme.Coins, 2),
			statPill("💣", props.BombName, Theme.Accent, 3),
			indexes(props.Boosts, function(boost)
				return boostPill(boost)
			end),
		}),

		create("Frame")({
			Name = "Top",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, EDGE),
			Size = function()
				return UDim2.fromOffset(biomeBarWidth(), 0)
			end,
			AutomaticSize = Enum.AutomaticSize.Y,

			create("UIListLayout")({
				Padding = UDim.new(0, Theme.Gap),
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
			}),
			ProgressBar({
				LayoutOrder = 0,
				Size = UDim2.new(1, 0, 0, BIOME_BAR_HEIGHT),
				Progress = props.BiomeProgress,
				FillColor = props.BiomeColor,
				Text = props.BiomeText,
			}),
			indexes(props.TradeRequests, function(request, userId)
				return tradeRequestCard(props, request, userId)
			end),
		}),

		create("Frame")({
			Name = "RightColumn",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -EDGE, 0, EDGE),
			Size = UDim2.fromOffset(MENU_WIDTH, 0),
			AutomaticSize = Enum.AutomaticSize.Y,

			create("UIListLayout")({
				Padding = UDim.new(0, Theme.Gap),
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
			}),
			create("Frame")({
				Name = "TopButtons",
				LayoutOrder = 1,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(MENU_WIDTH, MENU_SIZE),

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					Padding = UDim.new(0, Theme.Gap),
				}),
				topButtons,
			}),
			create("Frame")({
				Name = "Menu",
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(MENU_WIDTH, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Visible = isMenuOpen,

				create("UIScale")({ Scale = menuScale }),
				create("UIGridLayout")({
					CellSize = UDim2.fromOffset(MENU_SIZE, MENU_SIZE),
					CellPadding = UDim2.fromOffset(Theme.Gap, Theme.Gap),
					FillDirectionMaxCells = MENU_COLUMNS,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
				}),
				menuButtons,
			}),
			create("Frame")({
				Name = "Teleports",
				LayoutOrder = 3,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(MENU_WIDTH, TELEPORT_HEIGHT),

				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					Padding = UDim.new(0, Theme.Gap),
				}),
				teleportButtons,
			}),
		}),

		create("Frame")({
			Name = "RuneRolls",
			BackgroundTransparency = 1,
			AnchorPoint = function()
				return if props.IsTouchLayout() then Vector2.new(1, 1) else Vector2.new(0.5, 1)
			end,
			Position = function()
				const throwHeight = if props.IsTouchLayout() then TOUCH_THROW_SIZE.Y else THROW_SIZE.Y
				if props.IsTouchLayout() then
					return UDim2.new(1, -EDGE, 1, -props.TouchBottomClearance() - throwHeight - Theme.Gap)
				end
				return UDim2.new(0.5, 0, 1, -24 - throwHeight - Theme.Gap)
			end,
			Size = UDim2.fromOffset(RUNE_ROLL_SIZE.X, RUNE_ROLL_SIZE.Y),

			indexes(function()
				const roll = props.RuneRoll()
				return if roll then { [roll.Id] = roll } else {}
			end, function(roll)
				return runeRollCard(roll)
			end),
		}),

		create("Frame")({
			Name = "ThrowDock",
			BackgroundTransparency = 1,
			AnchorPoint = function()
				return if props.IsTouchLayout() then Vector2.new(1, 1) else Vector2.new(0.5, 1)
			end,
			Position = function()
				if props.IsTouchLayout() then
					return UDim2.new(1, -EDGE, 1, -props.TouchBottomClearance())
				end
				return UDim2.new(0.5, 0, 1, -24)
			end,
			Size = function()
				const throwSize = if props.IsTouchLayout() then TOUCH_THROW_SIZE else THROW_SIZE
				return UDim2.fromOffset(throwSize.X + (Theme.Gap + AUTO_SIZE.X) * 2, throwSize.Y)
			end,

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, Theme.Gap),
			}),
			Button({
				Name = "Hatch",
				LayoutOrder = 0,
				Text = function()
					return if props.IsHatchHidden() then "Eggs: OFF" else "Eggs: ON"
				end,
				Color = function()
					return if props.IsHatchHidden() then Theme.Surface else Theme.Good
				end,
				TextSize = 18,
				Size = UDim2.fromOffset(AUTO_SIZE.X, AUTO_SIZE.Y),
				Activated = props.OnToggleHatch,
			}),
			Button({
				Name = "Auto",
				LayoutOrder = 1,
				Text = function()
					if props.IsAutoLocked() then
						return "Auto: Join"
					end
					return if props.IsAutoThrowing() then "Auto: ON" else "Auto: OFF"
				end,
				Color = function()
					if props.IsAutoLocked() then
						return Theme.Info
					end
					return if props.IsAutoThrowing() then Theme.Good else Theme.Surface
				end,
				TextSize = 18,
				Size = UDim2.fromOffset(AUTO_SIZE.X, AUTO_SIZE.Y),
				Activated = props.OnToggleAuto,
			}),
			Button({
				Name = "Throw",
				LayoutOrder = 2,
				Text = props.ThrowText,
				Color = Theme.Accent,
				TextSize = function()
					return if props.IsTouchLayout() then 28 else 34
				end,
				Size = function()
					const throwSize = if props.IsTouchLayout() then TOUCH_THROW_SIZE else THROW_SIZE
					return UDim2.fromOffset(throwSize.X, throwSize.Y)
				end,
				DisabledReason = props.ThrowDisabledReason,
				OnBlocked = props.OnBlocked,
				Activated = props.OnThrow,
			}),
		}),
	}) :: Frame
end

return hudView
