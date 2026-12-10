--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Button = require("./Button")
const Theme = require("./Theme")

const create = Vide.create

export type PagerProps = {
	Title: string | () -> string,
	-- A smaller line under the title, such as how much of the page is done
	Subtitle: string | () -> string,
	OnPrevious: () -> (),
	OnNext: () -> (),
	Color: (Color3 | () -> Color3)?,
	Position: (UDim2 | () -> UDim2)?,
	Size: (UDim2 | () -> UDim2)?,
}

const HEIGHT = 56
const ARROW_WIDTH = 64

--[[
	A row with a page title between previous and next arrows, for panels that
	page through worlds or benches.
]]
local function pager(props: PagerProps): Frame
	return create("Frame")({
		Name = "Pager",
		BackgroundTransparency = 1,
		Position = props.Position,
		Size = props.Size or UDim2.new(1, 0, 0, HEIGHT),

		Button({
			Name = "Previous",
			Text = "<",
			TextSize = 30,
			Color = props.Color,
			Size = UDim2.new(0, ARROW_WIDTH, 1, 0),
			Activated = props.OnPrevious,
		}),
		create("TextLabel")({
			Name = "Title",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(ARROW_WIDTH + Theme.Gap, 0),
			Size = UDim2.new(1, -(ARROW_WIDTH + Theme.Gap) * 2, 0.6, 0),
			Font = Theme.Font,
			Text = props.Title,
			TextColor3 = Theme.Text,
			TextScaled = true,
			TextTruncate = Enum.TextTruncate.AtEnd,

			create("UITextSizeConstraint")({ MaxTextSize = 28 }),
			create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
		}),
		create("TextLabel")({
			Name = "Subtitle",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, ARROW_WIDTH + Theme.Gap, 0.6, 0),
			Size = UDim2.new(1, -(ARROW_WIDTH + Theme.Gap) * 2, 0.4, 0),
			Font = Theme.Font,
			Text = props.Subtitle,
			TextColor3 = Theme.MutedText,
			TextSize = 16,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}),
		Button({
			Name = "Next",
			Text = ">",
			TextSize = 30,
			Color = props.Color,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(0, ARROW_WIDTH, 1, 0),
			Activated = props.OnNext,
		}),
	}) :: Frame
end

return pager
