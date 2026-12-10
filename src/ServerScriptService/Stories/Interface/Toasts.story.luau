--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const ToastsView =
	require("@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/Views/ToastsView")

const CONTROLS = {
	Count = UILabs.Ordered(UILabs.Slider(3, 0, 4, 1), 1),
	LongText = UILabs.Ordered(false, 2),
}

type StoryProps = {
	controls: { Count: () -> number, LongText: () -> boolean },
}

const KINDS: { ToastsView.Kind } = { "Info", "Success", "Error", "Info" }

local function story(props: StoryProps)
	const toasts = Vide.derive(function()
		const list: { ToastsView.Toast } = {}
		for index = 1, props.controls.Count() do
			table.insert(list, {
				Id = index,
				Kind = KINDS[index],
				Message = if props.controls.LongText()
					then "Your pet storage is full, so the pet you just hatched could not be kept"
					else `Message number {index}`,
			})
		end
		return list
	end)
	return ToastsView({ Toasts = toasts })
end

return {
	summary = "Toast messages in each kind, short and long.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
