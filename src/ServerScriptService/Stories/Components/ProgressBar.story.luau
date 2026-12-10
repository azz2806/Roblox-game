--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const ProgressBar = require("@game/ServerScriptService/Modules/Components/ProgressBar")

const CONTROLS = {
	Progress = UILabs.Ordered(UILabs.Slider(0.4, 0, 1, 0.01), 1),
	Text = UILabs.Ordered("Best 1.2Km  >  Sunny Beach at 12.5Km", 2),
	Width = UILabs.Ordered(UILabs.Slider(440, 200, 600, 1), 3),
}

type StoryProps = {
	controls: {
		Progress: () -> number,
		Text: () -> string,
		Width: () -> number,
	},
}

local function story(props: StoryProps)
	return ProgressBar({
		Progress = props.controls.Progress,
		Text = props.controls.Text,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = function()
			return UDim2.fromOffset(props.controls.Width(), 32)
		end,
	})
end

return {
	summary = "The biome progress bar, from empty to full, with long text.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
