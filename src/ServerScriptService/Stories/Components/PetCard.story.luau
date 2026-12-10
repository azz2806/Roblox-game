--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const PetCard = require("@game/ServerScriptService/Modules/Components/PetCard")
const StoryData = require("../_StoryData")

const create = Vide.create
const indexes = Vide.indexes

const CONTROLS = {
	Content = UILabs.Ordered(
		UILabs.ControlGroup({
			Count = UILabs.Ordered(UILabs.Slider(20, 1, 40, 1), 1),
			LongName = UILabs.Ordered(false, 2),
		}),
		1
	),
	State = UILabs.Ordered(
		UILabs.ControlGroup({
			IsEquipped = UILabs.Ordered(false, 1),
			IsSelected = UILabs.Ordered(false, 2),
			-- Read when the cards are built: change Count to see it
			IsSilhouette = UILabs.Ordered(false, 3),
		}),
		2
	),
}

type StoryProps = {
	controls: {
		Content: { Count: () -> number, LongName: () -> boolean },
		State: { IsEquipped: () -> boolean, IsSelected: () -> boolean, IsSilhouette: () -> boolean },
	},
}

local function story(props: StoryProps)
	const controls = props.controls
	return create("Frame")({
		BackgroundColor3 = Color3.fromRGB(36, 40, 66),
		Size = UDim2.fromScale(1, 1),

		create("UIPadding")({
			PaddingLeft = UDim.new(0, 12),
			PaddingTop = UDim.new(0, 12),
		}),
		create("UIGridLayout")({
			CellSize = UDim2.fromOffset(112, 136),
			CellPadding = UDim2.fromOffset(8, 8),
		}),
		indexes(function()
			return StoryData.pets(controls.Content.Count())
		end, function(pet, index)
			return PetCard({
				Name = function()
					return if controls.Content.LongName() and index == 1 then StoryData.LONG_NAME else pet().Name
				end,
				RarityName = pet().RarityName,
				RarityColor = pet().RarityColor,
				BuildModel = pet().BuildModel,
				IsSilhouette = controls.State.IsSilhouette(),
				ModifierName = pet().ModifierName,
				ModifierColor = pet().ModifierColor,
				BoostText = pet().BoostText,
				LayoutOrder = index,
				IsEquipped = controls.State.IsEquipped,
				IsSelected = controls.State.IsSelected,
				Activated = function()
					print("Pressed", pet().Name)
				end,
			})
		end),
	})
end

return {
	summary = "Pet cards across every rarity and modifier.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
