--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const PetsPanelView =
	require("@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/Views/PetsPanelView")
const RarityCatalog = require("@game/ServerScriptService/Modules/Catalogs/RarityCatalog")
const StoryData = require("../_StoryData")

const source = Vide.source

const CONTROLS = {
	Pets = UILabs.Ordered(
		UILabs.ControlGroup({
			Count = UILabs.Ordered(UILabs.Slider(24, 0, 150, 1), 1),
			EquipLimit = UILabs.Ordered(UILabs.Slider(4, 1, 8, 1), 2),
			StorageLimit = UILabs.Ordered(UILabs.Slider(150, 10, 400, 1), 3),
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
		Pets: { Count: () -> number, EquipLimit: () -> number, StorageLimit: () -> number },
		Layout: { IsCompact: () -> boolean },
	},
}

local function story(props: StoryProps)
	const controls = props.controls
	-- Stands in for the server: equips and deletes change these at once
	const equipped = source({} :: { [string]: boolean })
	const deleted = source({} :: { [string]: boolean })
	const autoDelete = source({} :: { [string]: boolean })

	const pets = Vide.derive(function()
		const list: { [string]: PetsPanelView.PetView } = {}
		for index, display in StoryData.pets(controls.Pets.Count()) do
			const uid = tostring(index)
			if not deleted()[uid] then
				list[uid] = {
					Name = display.Name,
					RarityName = display.RarityName,
					RarityColor = display.RarityColor,
					BuildModel = display.BuildModel,
					ModifierName = display.ModifierName,
					ModifierColor = display.ModifierColor,
					BoostText = display.BoostText,
					IsEquipped = equipped()[uid] == true,
					SortIndex = index,
				}
			end
		end
		return list
	end)

	return PetsPanelView.view({
		Pets = pets,
		EquippedCount = function()
			local count = 0
			for _ in equipped() do
				count += 1
			end
			return count
		end,
		EquipLimit = controls.Pets.EquipLimit,
		StorageLimit = controls.Pets.StorageLimit,
		AutoDelete = function()
			const list: { [string]: PetsPanelView.AutoDeleteOption } = {}
			for _, rarity in RarityCatalog.List do
				list[rarity.Name] = {
					DisplayName = rarity.DisplayName,
					Color = rarity.Color,
					IsEnabled = autoDelete()[rarity.Name] == true,
					Order = rarity.Order,
				}
			end
			return list
		end,
		OnToggleEquip = function(uid)
			const nextEquipped = table.clone(equipped())
			nextEquipped[uid] = if nextEquipped[uid] then nil else true
			equipped(nextEquipped)
		end,
		OnEquipBest = function()
			print("Equip best")
		end,
		OnDelete = function(uids)
			const nextDeleted = table.clone(deleted())
			for _, uid in uids do
				nextDeleted[uid] = true
			end
			deleted(nextDeleted)
		end,
		OnToggleAutoDelete = function(rarity)
			const nextAutoDelete = table.clone(autoDelete())
			nextAutoDelete[rarity] = if nextAutoDelete[rarity] then nil else true
			autoDelete(nextAutoDelete)
		end,
		OnBlocked = function(reason)
			print("Blocked:", reason)
		end,
		OnClose = function()
			print("Close")
		end,
		IsCompact = controls.Layout.IsCompact,
	})
end

return {
	summary = "The pets inventory: equip, delete, and auto delete.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
