--!strict
const Players = game:GetService("Players")

const Vide = require("@game/ReplicatedStorage/packages/vide")
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const DataClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataClientService")
const NotificationClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationClientService")
const PetClientService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetClientService")
const PetNetwork = require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetNetwork")
const RarityCatalog = require("@game/ServerScriptService/Modules/Catalogs/RarityCatalog")
const Screen = require("@game/ServerScriptService/Modules/Utilities/Screen")

const InterfaceClientService = require("../../SystemPackage/InterfaceClientService")
const PetsPanelView = require("../Views/PetsPanelView")

const PetViews = require("./_PetViews")
const Sources = require("./_Sources")

const derive = Vide.derive
const useSignalState = VideCharm.useSignalState

local function petsScreen(present: () -> boolean)
	const player = Players.LocalPlayer
	-- Charm keeps unchanged tables, so these update only when pets change
	const pets = useSignalState(function()
		const data = DataClientService.getData()
		return if data then data.Pets else nil
	end)
	const equipped = useSignalState(function()
		const data = DataClientService.getData()
		return if data then data.Equipped else nil
	end)
	const autoDelete = useSignalState(function()
		const data = DataClientService.getData()
		return if data then data.AutoDelete else nil
	end)
	const equipLimit = Sources.attribute(player, PetNetwork.EQUIP_LIMIT_ATTRIBUTE, PetNetwork.BASE_EQUIP_LIMIT)
	const storageLimit = Sources.attribute(player, PetNetwork.STORAGE_ATTRIBUTE, PetNetwork.BASE_STORAGE)

	const views = derive(function()
		const list: { [string]: PetsPanelView.PetView } = {}
		const owned = pets()
		if not owned then
			return list
		end
		const equippedSet = equipped() or {}
		const uids, displays = PetViews.sortedUids(owned)
		for index, uid in uids do
			const display = displays[uid]
			list[uid] = {
				Name = display.Name,
				RarityName = display.RarityName,
				RarityColor = display.RarityColor,
				BuildModel = display.BuildModel,
				ModifierName = display.ModifierName,
				ModifierColor = display.ModifierColor,
				BoostText = display.BoostText,
				IsEquipped = equippedSet[uid] == true,
				SortIndex = index,
			}
		end
		return list
	end)

	const equippedCount = derive(function()
		const set: { [string]: boolean } = equipped() or {}
		local count = 0
		for _ in set do
			count += 1
		end
		return count
	end)

	const autoDeleteOptions = derive(function()
		const enabled = autoDelete() or {}
		const list: { [string]: PetsPanelView.AutoDeleteOption } = {}
		for _, rarity in RarityCatalog.List do
			list[rarity.Name] = {
				DisplayName = rarity.DisplayName,
				Color = rarity.Color,
				IsEnabled = enabled[rarity.Name] == true,
				Order = rarity.Order,
			}
		end
		return list
	end)

	return PetsPanelView.view({
		Pets = views,
		EquippedCount = equippedCount,
		EquipLimit = equipLimit,
		StorageLimit = storageLimit,
		AutoDelete = autoDeleteOptions,
		OnToggleEquip = function(uid)
			const current = equipped()
			if current and current[uid] then
				PetClientService:Unequip(uid)
			else
				PetClientService:Equip(uid)
			end
		end,
		OnEquipBest = function()
			PetClientService:EquipBest()
		end,
		OnDelete = function(uids)
			PetClientService:Delete(uids)
		end,
		OnToggleAutoDelete = function(rarity)
			const current = autoDelete()
			PetClientService:SetAutoDelete(rarity, not (current and current[rarity] == true))
		end,
		OnBlocked = function(reason)
			NotificationClientService:Show(reason, "Error")
		end,
		OnClose = function()
			InterfaceClientService:ClosePanel()
		end,
		IsCompact = Screen.isPhone,
		Scale = function()
			return Screen.fitScale(PetsPanelView.designSize(Screen.isPhone()))
		end,
		Present = present,
		ReducedMotion = Screen.isReducedMotion,
	})
end

return petsScreen
