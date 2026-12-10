--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Card = require("@game/ServerScriptService/Modules/Components/Card")
const Pager = require("@game/ServerScriptService/Modules/Components/Pager")
const Panel = require("@game/ServerScriptService/Modules/Components/Panel")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create
const indexes = Vide.indexes
const read = Vide.read

export type RuneCard = {
	Name: string,
	TierName: string,
	TierColor: Color3,
	-- Such as "1 in 25"
	OddsText: string,
	-- Every boost the rune gives, wrapped to fit
	BoostText: string,
	IsOwned: boolean,
	Order: number,
}

export type RunesPanelProps = {
	BenchTitle: () -> string,
	-- Such as "3 / 6 owned", or what unlocks the bench
	BenchProgress: () -> string,
	-- Keyed by rune id
	Runes: () -> { [string]: RuneCard },
	-- Every boost the owned runes add up to, on one line
	TotalsText: () -> string,
	OnPrevious: () -> (),
	OnNext: () -> (),
	OnClose: () -> (),
	IsCompact: (boolean | () -> boolean)?,
	Scale: (number | () -> number)?,
	Present: (() -> boolean)?,
	ReducedMotion: (boolean | () -> boolean)?,
}

-- Design sizes in UI units; the compact one fits a phone held sideways
const REGULAR_SIZE = Vector2.new(780, 520)
const COMPACT_SIZE = Vector2.new(640, 330)
const CELL_SIZE = Vector2.new(232, 150)
const GEM_SIZE = 40
const PAGER_HEIGHT = 56
const HINT_HEIGHT = 22
const TOTALS_HEIGHT = 44
const SCROLL_BAR = 8
const SCROLL_GAP = 6
const STROKE_ROOM = 3
const COLOR = Color3.fromRGB(70, 210, 200)

local Module = {}

function Module.designSize(isCompact: boolean): Vector2
	return if isCompact then COMPACT_SIZE else REGULAR_SIZE
end

local function runeCard(rune: () -> RuneCard): Frame
	local function textTransparency(): number
		return if rune().IsOwned then 0 else 0.35
	end

	return create("Frame")({
		Name = "Rune",
		LayoutOrder = function()
			return rune().Order
		end,
		Card(function()
			return if rune().IsOwned then rune().TierColor else Theme.Disabled
		end),

		-- A diamond gem in the tier's color; a question mark until owned
		create("Frame")({
			Name = "Gem",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(12 + GEM_SIZE / 2, 14 + GEM_SIZE / 2),
			Size = UDim2.fromOffset(GEM_SIZE * 0.72, GEM_SIZE * 0.72),
			Rotation = 45,
			BackgroundColor3 = function()
				return rune().TierColor
			end,

			create("UICorner")({ CornerRadius = UDim.new(0, 6) }),
			create("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Theme.Outline,
				Thickness = 3,
			}),
			create("UIGradient")({
				Rotation = 90,
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 170)),
			}),
		}),
		create("TextLabel")({
			Name = "Mark",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(12, 14),
			Size = UDim2.fromOffset(GEM_SIZE, GEM_SIZE),
			Font = Theme.Font,
			Text = function()
				return if rune().IsOwned then "" else "?"
			end,
			TextColor3 = Theme.Text,
			TextSize = 22,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
		}),
		create("TextLabel")({
			Name = "RuneName",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(GEM_SIZE + 22, 10),
			Size = UDim2.new(1, -(GEM_SIZE + 30), 0, 24),
			Font = Theme.Font,
			Text = function()
				return rune().Name
			end,
			TextColor3 = Theme.Text,
			TextTransparency = textTransparency,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Left,

			create("UITextSizeConstraint")({ MaxTextSize = 20 }),
			create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
		}),
		create("TextLabel")({
			Name = "Tier",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(GEM_SIZE + 22, 34),
			Size = UDim2.new(1, -(GEM_SIZE + 30), 0, 20),
			Font = Theme.Font,
			Text = function()
				return `{rune().TierName}  |  {rune().OddsText}`
			end,
			TextColor3 = function()
				return rune().TierColor
			end,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
		}),
		create("TextLabel")({
			Name = "Boosts",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(12, 64),
			Size = UDim2.new(1, -24, 1, -72),
			Font = Theme.Font,
			Text = function()
				return rune().BoostText
			end,
			TextColor3 = Theme.Text,
			TextTransparency = textTransparency,
			TextScaled = true,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,

			create("UITextSizeConstraint")({ MaxTextSize = 16 }),
			create("UIStroke")({ Color = Theme.Outline, Thickness = 1.5 }),
		}),
		create("TextLabel")({
			Name = "Owned",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 64),
			Size = UDim2.fromOffset(70, 18),
			Font = Theme.Font,
			Text = function()
				return if rune().IsOwned then "OWNED" else "Not found"
			end,
			TextColor3 = function()
				return if rune().IsOwned then Theme.Good else Theme.MutedText
			end,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Right,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
		}),
	}) :: Frame
end

function Module.view(props: RunesPanelProps): Frame
	const listTop = PAGER_HEIGHT + HINT_HEIGHT + Theme.Gap

	return Panel({
		Title = "Runes",
		Color = COLOR,
		DesignSize = function()
			return Module.designSize(read(props.IsCompact) == true)
		end,
		Scale = props.Scale,
		Present = props.Present,
		ReducedMotion = props.ReducedMotion,
		OnClose = props.OnClose,
		Body = {
			Pager({
				Title = props.BenchTitle,
				Subtitle = props.BenchProgress,
				Color = COLOR,
				OnPrevious = props.OnPrevious,
				OnNext = props.OnNext,
			}),
			create("TextLabel")({
				Name = "Hint",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, PAGER_HEIGHT),
				Size = UDim2.new(1, 0, 0, HINT_HEIGHT),
				Font = Theme.Font,
				Text = "Every 4 reps on a bench rolls one of its runes. Each rune you find boosts you for good.",
				TextColor3 = Theme.MutedText,
				TextScaled = true,

				create("UITextSizeConstraint")({ MaxTextSize = 16 }),
			}),
			create("ScrollingFrame")({
				Name = "RuneList",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, listTop),
				Size = UDim2.new(1, 0, 1, -(listTop + TOTALS_HEIGHT + Theme.Gap)),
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
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
				}),
				indexes(props.Runes, function(rune)
					return runeCard(rune)
				end),
			}),
			create("Frame")({
				Name = "Totals",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, TOTALS_HEIGHT),
				Card(COLOR, Theme.SmallCornerRadius),

				create("TextLabel")({
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(10, 4),
					Size = UDim2.new(1, -20, 1, -8),
					Font = Theme.Font,
					Text = props.TotalsText,
					TextColor3 = Theme.Text,
					TextScaled = true,
					TextWrapped = true,

					create("UITextSizeConstraint")({ MaxTextSize = 18 }),
					create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
				}),
			}),
		},
	})
end

return Module
