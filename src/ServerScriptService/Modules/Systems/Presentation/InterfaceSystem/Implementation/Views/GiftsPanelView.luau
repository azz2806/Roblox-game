--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Button = require("@game/ServerScriptService/Modules/Components/Button")
const Card = require("@game/ServerScriptService/Modules/Components/Card")
const Panel = require("@game/ServerScriptService/Modules/Components/Panel")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create
const indexes = Vide.indexes
const read = Vide.read

export type GiftState = "Ready" | "Waiting" | "Claimed"

export type GiftCard = {
	Title: string,
	RewardText: string,
	State: GiftState,
	-- Shown while waiting, such as "4:32"
	TimeLeft: string,
	Order: number,
}

export type CodeStatus = {
	Text: string,
	IsGood: boolean,
}

export type GiftsPanelProps = {
	Daily: () -> GiftCard,
	-- Keyed by the gift's index
	Gifts: () -> { [number]: GiftCard },
	-- The answer to the last code entered, or nil before one
	CodeStatus: () -> CodeStatus?,
	IsRedeeming: () -> boolean,
	OnClaimDaily: () -> (),
	OnClaimGift: (index: number) -> (),
	OnRedeem: (code: string) -> (),
	OnBlocked: (reason: string) -> (),
	OnClose: () -> (),
	IsCompact: (boolean | () -> boolean)?,
	Scale: (number | () -> number)?,
	Present: (() -> boolean)?,
	ReducedMotion: (boolean | () -> boolean)?,
}

-- Design sizes in UI units; the compact one fits a phone held sideways
const REGULAR_SIZE = Vector2.new(780, 520)
const COMPACT_SIZE = Vector2.new(640, 330)
const COLOR = Color3.fromRGB(255, 110, 160)
const DAILY_HEIGHT = 88
const SECTION_HEIGHT = 24
const GIFT_SIZE = Vector2.new(114, 156)
const CODE_HEIGHT = 96
const CLAIM_HEIGHT = 44
const SCROLL_BAR = 8
const SCROLL_GAP = 6
const STROKE_ROOM = 3

local Module = {}

function Module.designSize(isCompact: boolean): Vector2
	return if isCompact then COMPACT_SIZE else REGULAR_SIZE
end

local function text(props: {
	Name: string,
	Text: string | () -> string,
	Position: UDim2,
	Size: UDim2,
	TextSize: number,
	Color: (Color3 | () -> Color3)?,
	AlignLeft: boolean?,
	LayoutOrder: number?,
}): TextLabel
	return create("TextLabel")({
		Name = props.Name,
		LayoutOrder = props.LayoutOrder,
		BackgroundTransparency = 1,
		Position = props.Position,
		Size = props.Size,
		Font = Theme.Font,
		Text = props.Text,
		TextColor3 = props.Color or Theme.Text,
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = if props.AlignLeft then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center,

		create("UITextSizeConstraint")({ MaxTextSize = props.TextSize }),
		create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
	}) :: TextLabel
end

local function claimButton(
	gift: () -> GiftCard,
	props: GiftsPanelProps,
	onClaim: () -> (),
	size: UDim2,
	position: UDim2
)
	return Button({
		Name = "Claim",
		Text = function()
			const current = gift()
			if current.State == "Claimed" then
				return "Claimed"
			end
			return if current.State == "Ready" then "Claim!" else current.TimeLeft
		end,
		Color = function()
			return if gift().State == "Ready" then Theme.Good else Theme.Surface
		end,
		TextSize = 20,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = position,
		Size = size,
		DisabledReason = function(): string?
			const current = gift()
			if current.State == "Claimed" then
				return "You already claimed this gift"
			end
			return if current.State == "Waiting" then `Ready in {current.TimeLeft}` else nil
		end,
		OnBlocked = props.OnBlocked,
		Activated = onClaim,
	})
end

local function dailyCard(props: GiftsPanelProps): Frame
	return create("Frame")({
		Name = "Daily",
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, DAILY_HEIGHT),
		Card(COLOR),

		text({
			Name = "Icon",
			Text = "📅",
			Position = UDim2.fromOffset(12, 12),
			Size = UDim2.fromOffset(DAILY_HEIGHT - 24, DAILY_HEIGHT - 24),
			TextSize = 48,
		}),
		text({
			Name = "Title",
			Text = function()
				return props.Daily().Title
			end,
			Position = UDim2.fromOffset(DAILY_HEIGHT, 12),
			Size = UDim2.new(0.55, -DAILY_HEIGHT, 0, 30),
			TextSize = 26,
			AlignLeft = true,
		}),
		text({
			Name = "Reward",
			Text = function()
				return props.Daily().RewardText
			end,
			Position = UDim2.fromOffset(DAILY_HEIGHT, 44),
			Size = UDim2.new(0.6, -DAILY_HEIGHT, 0, 32),
			TextSize = 18,
			Color = Theme.MutedText,
			AlignLeft = true,
		}),
		claimButton(props.Daily, props, props.OnClaimDaily, UDim2.new(0.36, 0, 0, 52), UDim2.new(0.8, -4, 1, -18)),
	}) :: Frame
end

local function giftCard(gift: () -> GiftCard, index: number, props: GiftsPanelProps): Frame
	return create("Frame")({
		Name = `Gift{index}`,
		LayoutOrder = function()
			return gift().Order
		end,
		Card(function()
			return if gift().State == "Ready" then Theme.Good else COLOR
		end),

		text({
			Name = "Icon",
			Text = function()
				return if gift().State == "Claimed" then "✅" else "🎁"
			end,
			Position = UDim2.new(0.5, -24, 0, 8),
			Size = UDim2.fromOffset(48, 44),
			TextSize = 40,
		}),
		text({
			Name = "Title",
			Text = function()
				return gift().Title
			end,
			Position = UDim2.fromOffset(6, 52),
			Size = UDim2.new(1, -12, 0, 18),
			TextSize = 16,
		}),
		text({
			Name = "Reward",
			Text = function()
				return gift().RewardText
			end,
			Position = UDim2.fromOffset(6, 70),
			Size = UDim2.new(1, -12, 0, 32),
			TextSize = 14,
			Color = Theme.MutedText,
		}),
		claimButton(gift, props, function()
			props.OnClaimGift(index)
		end, UDim2.new(1, -12, 0, CLAIM_HEIGHT), UDim2.new(0.5, 0, 1, -6)),
	}) :: Frame
end

local function codeBox(props: GiftsPanelProps): Frame
	const box = create("TextBox")({
		Name = "Code",
		Position = UDim2.fromOffset(12, 40),
		Size = UDim2.new(0.62, -24, 0, 46),
		BackgroundColor3 = Theme.Frame,
		ClearTextOnFocus = false,
		Font = Theme.Font,
		PlaceholderText = "Type a code",
		PlaceholderColor3 = Theme.Disabled,
		Text = "",
		TextColor3 = Theme.Outline,
		TextSize = 22,

		create("UICorner")({ CornerRadius = UDim.new(0, Theme.SmallCornerRadius) }),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Theme.Outline,
			Thickness = 2,
		}),
	}) :: TextBox

	return create("Frame")({
		Name = "Codes",
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, CODE_HEIGHT),
		Card(Theme.Info),

		text({
			Name = "Title",
			Text = function()
				const status = props.CodeStatus()
				return if status then status.Text else "Got a code? Redeem it here!"
			end,
			Color = function()
				const status = props.CodeStatus()
				if not status then
					return Theme.Text
				end
				return if status.IsGood then Theme.Good else Theme.Danger
			end,
			Position = UDim2.fromOffset(12, 8),
			Size = UDim2.new(1, -24, 0, 26),
			TextSize = 20,
			AlignLeft = true,
		}),
		box,
		Button({
			Name = "Redeem",
			Text = function()
				return if props.IsRedeeming() then "..." else "Redeem"
			end,
			Color = Theme.Accent,
			TextSize = 22,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 40),
			Size = UDim2.new(0.38, -6, 0, 46),
			DisabledReason = function(): string?
				return if props.IsRedeeming() then "Checking your code" else nil
			end,
			OnBlocked = props.OnBlocked,
			Activated = function()
				props.OnRedeem(box.Text)
			end,
		}),
	}) :: Frame
end

function Module.view(props: GiftsPanelProps): Frame
	return Panel({
		Title = "Gifts",
		Color = COLOR,
		DesignSize = function()
			return Module.designSize(read(props.IsCompact) == true)
		end,
		Scale = props.Scale,
		Present = props.Present,
		ReducedMotion = props.ReducedMotion,
		OnClose = props.OnClose,
		Body = {
			create("ScrollingFrame")({
				Name = "Content",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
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
				create("UIListLayout")({ Padding = UDim.new(0, Theme.Gap) }),
				dailyCard(props),
				text({
					Name = "PlaytimeTitle",
					Text = "Playtime gifts: stay in the game to open them all!",
					Position = UDim2.new(),
					Size = UDim2.new(1, 0, 0, SECTION_HEIGHT),
					TextSize = 18,
					LayoutOrder = 2,
				}),
				create("Frame")({
					Name = "Playtime",
					LayoutOrder = 3,
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,

					create("UIGridLayout")({
						CellSize = UDim2.fromOffset(GIFT_SIZE.X, GIFT_SIZE.Y),
						CellPadding = UDim2.fromOffset(Theme.Gap, Theme.Gap),
						HorizontalAlignment = Enum.HorizontalAlignment.Center,
					}),
					indexes(props.Gifts, function(gift, index)
						return giftCard(gift, index, props)
					end),
				}),
				codeBox(props),
			}),
		},
	})
end

return Module
