--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const IndexPanelView = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/Views/IndexPanelView"
)
const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const PetViews = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/_InterfaceSetup/_PetViews"
)

const CONTROLS = {
	Page = UILabs.Ordered(
		UILabs.ControlGroup({
			World = UILabs.Ordered(UILabs.Slider(1, 1, 20, 1), 1),
			-- How many of the world's pets show as found
			Found = UILabs.Ordered(UILabs.Slider(2, 0, 5, 1), 2),
		}),
		1
	),
	Layout = UILabs.Ordered(
		UILabs.ControlGroup({
			IsCompact = UILabs.Ordered(false, 1),
		}),
		2
	),
}

type StoryProps = {
	controls: {
		Page: { World: () -> number, Found: () -> number },
		Layout: { IsCompact: () -> boolean },
	},
}

local function story(props: StoryProps)
	const controls = props.controls
	return IndexPanelView.view({
		PageTitle = function()
			return `World {controls.Page.World()}`
		end,
		PageProgress = function()
			return `{controls.Page.Found()} / 5 found`
		end,
		TotalProgress = function()
			return "Pets found: 23 / 110"
		end,
		Pets = function()
			const list: { [string]: IndexPanelView.IndexPet } = {}
			for order, pet in PetCatalog.getEggPool(controls.Page.World()) do
				const display = PetViews.display({ PetId = pet.Id, Modifier = "None" })
				const isFound = order <= controls.Page.Found()
				list[`{pet.Id}:{isFound}`] = {
					Name = if isFound then display.Name else "???",
					RarityName = display.RarityName,
					RarityColor = display.RarityColor,
					BuildModel = display.BuildModel,
					IsFound = isFound,
					DetailText = if isFound then display.BoostText else "Not found",
					Order = order,
				}
			end
			return list
		end,
		OnPrevious = function()
			print("Previous")
		end,
		OnNext = function()
			print("Next")
		end,
		OnClose = function()
			print("Close")
		end,
		IsCompact = controls.Layout.IsCompact,
	})
end

return {
	summary = "The pet index, one world per page, with pets not found yet hidden.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
