--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const BombCatalog = require("@game/ServerScriptService/Modules/Catalogs/BombCatalog")
const BombModels = require("@game/ServerScriptService/Modules/Systems/Gameplay/ThrowSystem/SystemPackage/BombModels")
const ModelPreview = require("@game/ServerScriptService/Modules/Components/ModelPreview")

const create = Vide.create
const indexes = Vide.indexes

const CONTROLS = {
	-- Size of each preview, in UI units
	Size = UILabs.Ordered(UILabs.Slider(96, 40, 200, 4), 1),
}

type StoryProps = {
	controls: {
		Size: () -> number,
	},
}

local function story(props: StoryProps)
	return create("ScrollingFrame")({
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),

		create("UIGridLayout")({
			CellSize = function()
				return UDim2.fromOffset(props.controls.Size(), props.controls.Size())
			end,
		}),
		indexes(function()
			return BombCatalog.List
		end, function(_bomb, index)
			return ModelPreview({
				Build = function()
					return BombModels.build(BombCatalog.get(index))
				end,
				Size = UDim2.fromScale(1, 1),
			})
		end),
	})
end

return {
	summary = "A still 3D preview of a model, shown here for every bomb.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
