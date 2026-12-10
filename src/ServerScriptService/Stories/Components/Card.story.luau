--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Card = require("@game/ServerScriptService/Modules/Components/Card")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create

const CONTROLS = {
	Tint = UILabs.Ordered(Color3.fromRGB(255, 120, 200), 1),
	Text = UILabs.Ordered("2x Luck", 2),
	-- Shows the card on the panel's blue, where it is used in game
	OnPanel = UILabs.Ordered(true, 3),
}

type StoryProps = {
	controls: {
		Tint: () -> Color3,
		Text: () -> string,
		OnPanel: () -> boolean,
	},
}

local function story(props: StoryProps)
	return create("Frame")({
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = function()
			return if props.controls.OnPanel() then 0 else 1
		end,

		create("Frame")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(240, 160),
			Card(props.controls.Tint),

			create("TextLabel")({
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(12, 8),
				Size = UDim2.new(1, -24, 0, 30),
				Font = Theme.Font,
				Text = props.controls.Text,
				TextColor3 = Theme.Text,
				TextSize = 24,
				TextXAlignment = Enum.TextXAlignment.Left,

				create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
			}),
		}),
	})
end

return {
	summary = "The bright card look used for shop items, trade rows and requests.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
