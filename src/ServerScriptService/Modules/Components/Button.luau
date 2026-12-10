--!strict
const GuiService = game:GetService("GuiService")
const TweenService = game:GetService("TweenService")

const Vide = require("@game/ReplicatedStorage/packages/vide")

const Theme = require("./Theme")

const create = Vide.create
const read = Vide.read
const source = Vide.source
const spring = Vide.spring

export type ButtonProps = {
	Text: string | () -> string,
	Activated: () -> (),
	Size: UDim2 | () -> UDim2,
	Name: string?,
	Color: (Color3 | () -> Color3)?,
	TextColor: (Color3 | () -> Color3)?,
	TextSize: (number | () -> number)?,
	Position: (UDim2 | () -> UDim2)?,
	AnchorPoint: (Vector2 | () -> Vector2)?,
	LayoutOrder: (number | () -> number)?,
	-- While set, the button looks disabled and a press reports the reason instead
	DisabledReason: (string? | () -> string?)?,
	OnBlocked: ((reason: string) -> ())?,
	-- Extra instances drawn over the button, such as a badge
	Children: { Instance }?,
}

const PRESSED_SCALE = 0.95
const HOVER_BRIGHTEN = 0.1
const LIP_DARKEN = 0.35
const DEFAULT_TEXT_SIZE = 22
const SHINE_SWEEP = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
const SHINE_START = Vector2.new(-1, 0)
const SHINE_END = Vector2.new(1, 0)

local function brighten(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

local function darken(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), amount)
end

local function isPressInput(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.ButtonA
end

--[[
	A raised button: a colored face sitting on a darker lip, which presses down
	onto the lip. Hovering sends one soft shine across the face.
]]
local function button(props: ButtonProps): TextButton
	const isPressed = source(false)
	const isHovered = source(false)

	local function reason(): string?
		return read(props.DisabledReason)
	end

	local function baseColor(): Color3
		if reason() then
			return Theme.Disabled
		end
		return read(props.Color) or Theme.Accent
	end

	const isDown = function()
		return isPressed() and not reason()
	end
	const scale = spring(function()
		return if isDown() then PRESSED_SCALE else 1
	end, 0.16, 0.6)
	const sink = spring(function()
		return if isDown() then Theme.LipHeight - 1 else 0
	end, 0.08, 0.8)

	const shineGradient = create("UIGradient")({
		Rotation = 20,
		Offset = SHINE_START,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 1),
			NumberSequenceKeypoint.new(0.5, 0.55),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})

	local function playShine()
		if reason() or GuiService.ReducedMotionEnabled then
			return
		end
		shineGradient.Offset = SHINE_START
		TweenService:Create(shineGradient, SHINE_SWEEP, { Offset = SHINE_END }):Play()
	end

	return create("TextButton")({
		Name = props.Name or "Button",
		Size = props.Size,
		Position = props.Position,
		AnchorPoint = props.AnchorPoint,
		LayoutOrder = props.LayoutOrder,
		Text = "",
		-- The button's own background is the lip under the face
		BackgroundColor3 = function()
			return darken(baseColor(), LIP_DARKEN)
		end,

		Activated = function()
			const blockedReason = reason()
			if blockedReason then
				if props.OnBlocked then
					props.OnBlocked(blockedReason)
				end
				return
			end
			props.Activated()
		end,
		MouseEnter = function()
			isHovered(true)
			playShine()
		end,
		MouseLeave = function()
			isHovered(false)
			isPressed(false)
		end,
		InputBegan = function(input: InputObject)
			if isPressInput(input) then
				isPressed(true)
			end
		end,
		InputEnded = function(input: InputObject)
			if isPressInput(input) then
				isPressed(false)
			end
		end,

		create("UICorner")({ CornerRadius = UDim.new(0, Theme.CornerRadius) }),
		create("UIScale")({ Scale = scale }),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Theme.Outline,
			Thickness = 2,
		}),

		create("Frame")({
			Name = "Face",
			ZIndex = 0,
			Position = function()
				return UDim2.fromOffset(0, sink())
			end,
			Size = UDim2.new(1, 0, 1, -Theme.LipHeight),
			BackgroundColor3 = function()
				const color = baseColor()
				return if isHovered() and not reason() then brighten(color, HOVER_BRIGHTEN) else color
			end,

			create("UICorner")({ CornerRadius = UDim.new(0, Theme.CornerRadius) }),
			create("UIGradient")({
				Rotation = 90,
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(215, 215, 215)),
			}),
			create("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				BorderStrokePosition = Enum.BorderStrokePosition.Inner,
				Color = Color3.new(1, 1, 1),
				Transparency = 0.55,
				Thickness = 2,
			}),

			-- Gloss over the top half of the face
			create("Frame")({
				Name = "Gloss",
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.82,
				Position = UDim2.fromOffset(3, 3),
				Size = UDim2.new(1, -6, 0.45, -3),

				create("UICorner")({ CornerRadius = UDim.new(0, Theme.CornerRadius - 3) }),
			}),
			create("Frame")({
				Name = "Shine",
				BackgroundColor3 = Color3.new(1, 1, 1),
				Size = UDim2.fromScale(1, 1),

				create("UICorner")({ CornerRadius = UDim.new(0, Theme.CornerRadius) }),
				shineGradient,
			}),

			create("TextLabel")({
				Name = "Label",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, -12, 1, -4),
				Font = Theme.Font,
				Text = props.Text,
				TextColor3 = function()
					return if reason() then Theme.MutedText else read(props.TextColor) or Theme.Text
				end,
				TextSize = props.TextSize or DEFAULT_TEXT_SIZE,
				TextWrapped = true,
				TextTruncate = Enum.TextTruncate.AtEnd,

				create("UIStroke")({
					Color = Theme.Outline,
					Thickness = 2,
				}),
			}),
		}),

		props.Children,
	}) :: TextButton
end

return button
