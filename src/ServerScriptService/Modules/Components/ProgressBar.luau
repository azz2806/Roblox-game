--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Theme = require("./Theme")

const create = Vide.create
const read = Vide.read
const spring = Vide.spring

export type ProgressBarProps = {
	-- 0 to 1
	Progress: number | () -> number,
	Text: string | () -> string,
	Size: UDim2 | () -> UDim2,
	FillColor: (Color3 | () -> Color3)?,
	Position: (UDim2 | () -> UDim2)?,
	AnchorPoint: (Vector2 | () -> Vector2)?,
	LayoutOrder: number?,
}

const OUTER_RADIUS = 10
const INSET = 3

local function progressBar(props: ProgressBarProps): Frame
	const fill = spring(function()
		return math.clamp(read(props.Progress), 0, 1)
	end, 0.5)

	return create("Frame")({
		Name = "ProgressBar",
		Size = props.Size,
		Position = props.Position,
		AnchorPoint = props.AnchorPoint,
		LayoutOrder = props.LayoutOrder,
		BackgroundColor3 = Theme.Background,

		create("UICorner")({ CornerRadius = UDim.new(0, OUTER_RADIUS) }),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Theme.Outline,
			Thickness = 3,
		}),

		create("Frame")({
			Name = "Fill",
			Position = UDim2.fromOffset(INSET, INSET),
			Size = function()
				return UDim2.new(fill(), -2 * INSET * fill(), 1, -2 * INSET)
			end,
			Visible = function()
				return fill() > 0.005
			end,
			BackgroundColor3 = function()
				return read(props.FillColor) or Theme.Good
			end,

			create("UICorner")({ CornerRadius = UDim.new(0, OUTER_RADIUS - INSET) }),
			create("UIGradient")({
				Rotation = 90,
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)),
			}),
		}),

		create("TextLabel")({
			Name = "Label",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Font = Theme.Font,
			Text = props.Text,
			TextColor3 = Theme.Text,
			TextSize = 18,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
		}),
	}) :: Frame
end

return progressBar
