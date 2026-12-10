--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Pager = require("@game/ServerScriptService/Modules/Components/Pager")

const CONTROLS = {
	Title = UILabs.Ordered("World 3: A Very Long World Name That Keeps Going", 1),
	Subtitle = UILabs.Ordered("3 / 5 found", 2),
	Width = UILabs.Ordered(UILabs.Slider(600, 300, 760, 1), 3),
}

type StoryProps = {
	controls: {
		Title: () -> string,
		Subtitle: () -> string,
		Width: () -> number,
	},
}

local function story(props: StoryProps)
	return Pager({
		Title = props.controls.Title,
		Subtitle = props.controls.Subtitle,
		Color = Color3.fromRGB(150, 110, 255),
		Position = UDim2.fromOffset(20, 20),
		Size = function()
			return UDim2.fromOffset(props.controls.Width(), 56)
		end,
		OnPrevious = function()
			print("Previous")
		end,
		OnNext = function()
			print("Next")
		end,
	})
end

return {
	summary = "A page title between previous and next arrows.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
