--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Panel = require("@game/ServerScriptService/Modules/Components/Panel")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create

const CONTROLS = {
	Title = UILabs.Ordered("Shop", 1),
	Width = UILabs.Ordered(UILabs.Slider(780, 300, 900, 1), 2),
	Height = UILabs.Ordered(UILabs.Slider(540, 200, 700, 1), 3),
	-- Off slides the panel away, as it does when closing
	IsPresent = UILabs.Ordered(true, 4),
}

type StoryProps = {
	controls: {
		Title: () -> string,
		Width: () -> number,
		Height: () -> number,
		IsPresent: () -> boolean,
	},
}

local function story(props: StoryProps)
	const controls = props.controls
	return create("Frame")({
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),

		Panel({
			Title = controls.Title,
			DesignSize = function()
				return Vector2.new(controls.Width(), controls.Height())
			end,
			Present = controls.IsPresent,
			OnClose = function()
				print("Close")
			end,
			Body = {
				create("TextLabel")({
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					Font = Theme.Font,
					Text = "Panel body",
					TextColor3 = Theme.MutedText,
					TextSize = 24,
				}),
			},
		}),
	})
end

return {
	summary = "The panel frame every menu uses, with its slide in and out.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
