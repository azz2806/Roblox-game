--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Button = require("@game/ServerScriptService/Modules/Components/Button")

const CONTROLS = {
	Content = UILabs.Ordered(
		UILabs.ControlGroup({
			Text = UILabs.Ordered("THROW!", 1),
			TextSize = UILabs.Ordered(UILabs.Slider(28, 12, 48, 1), 2),
		}),
		1
	),
	State = UILabs.Ordered(
		UILabs.ControlGroup({
			-- Empty means enabled
			DisabledReason = UILabs.Ordered("", 1),
		}),
		2
	),
	Look = UILabs.Ordered(
		UILabs.ControlGroup({
			Color = UILabs.Ordered(UILabs.RGBA(Color3.fromRGB(255, 132, 36)), 1),
			Width = UILabs.Ordered(UILabs.Slider(220, 44, 400, 1), 2),
			Height = UILabs.Ordered(UILabs.Slider(76, 44, 120, 1), 3),
		}),
		3
	),
}

type StoryProps = {
	controls: {
		Content: { Text: () -> string, TextSize: () -> number },
		State: { DisabledReason: () -> string },
		Look: {
			Color: () -> { Color: Color3, Transparency: number },
			Width: () -> number,
			Height: () -> number,
		},
	},
}

local function story(props: StoryProps)
	const controls = props.controls
	return Button({
		Text = controls.Content.Text,
		TextSize = controls.Content.TextSize,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = function()
			return UDim2.fromOffset(controls.Look.Width(), controls.Look.Height())
		end,
		Color = function()
			return controls.Look.Color().Color
		end,
		DisabledReason = function()
			const reason = controls.State.DisabledReason()
			return if reason == "" then nil else reason
		end,
		OnBlocked = function(reason)
			print("Blocked:", reason)
		end,
		Activated = function()
			print("Activated")
		end,
	})
end

return {
	summary = "The game's button, enabled and disabled with a reason.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
