--!strict
const Players = game:GetService("Players")
const Workspace = workspace

const Vide = require("@game/ReplicatedStorage/packages/vide")
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const DataClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataClientService")
const NotificationClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationClientService")
const Screen = require("@game/ServerScriptService/Modules/Utilities/Screen")
const TradeClientService =
	require("@game/ServerScriptService/Modules/Systems/Social/TradeSystem/SystemPackage/TradeClientService")
const TradeNetwork = require("@game/ServerScriptService/Modules/Systems/Social/TradeSystem/SystemPackage/TradeNetwork")

const InterfaceClientService = require("../../SystemPackage/InterfaceClientService")
const TradePanelView = require("../Views/TradePanelView")

const PetViews = require("./_PetViews")
const Sources = require("./_Sources")

const cleanup = Vide.cleanup
const derive = Vide.derive
const source = Vide.source
const useSignalState = VideCharm.useSignalState

const CLOCK_INTERVAL = 0.1

local function otherPlayers(): { Player }
	const list = {}
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer then
			table.insert(list, player)
		end
	end
	return list
end

local function offerText(display: PetViews.PetDisplay): string
	const prefix = if display.ModifierName then `{display.ModifierName} ` else ""
	return `{prefix}{display.Name}  {display.BoostText}`
end

local function tradeScreen(present: () -> boolean)
	const trade = useSignalState(TradeClientService.getTrade)
	const pets = useSignalState(function()
		const data = DataClientService.getData()
		return if data then data.Pets else nil
	end)
	const equipped = useSignalState(function()
		const data = DataClientService.getData()
		return if data then data.Equipped else nil
	end)
	const now = Sources.poll(CLOCK_INTERVAL, function()
		return Workspace:GetServerTimeNow()
	end)
	const players = source(otherPlayers())
	const requested = source({} :: { [number]: boolean })

	cleanup(Players.PlayerAdded:Connect(function()
		players(otherPlayers())
	end))
	cleanup(Players.PlayerRemoving:Connect(function(leaving)
		const list = otherPlayers()
		const index = table.find(list, leaving)
		if index then
			table.remove(list, index)
		end
		players(list)
	end))

	const offered = derive(function()
		const state = trade()
		const set: { [string]: boolean } = {}
		if state then
			for _, uid in state.MyOffer do
				set[uid] = true
			end
		end
		return set
	end)

	const session = derive(function(): TradePanelView.TradeSession?
		const state = trade()
		if not state then
			return nil
		end
		const name = state.Partner.DisplayName
		local status = "Pick pets, then press Ready"
		if state.CountdownEnds then
			status = `Trading in {math.max(0, math.ceil(state.CountdownEnds - now()))}...`
		elseif state.MyReady and not state.TheirReady then
			status = `Waiting for {name}`
		elseif state.TheirReady and not state.MyReady then
			status = `{name} is ready!`
		end
		return {
			PartnerName = name,
			MyReady = state.MyReady,
			TheirReady = state.TheirReady,
			Status = status,
		}
	end)

	const playerRows = derive(function()
		const list: { [number]: TradePanelView.PlayerRow } = {}
		for order, player in players() do
			list[player.UserId] = {
				Name = player.DisplayName,
				Order = order,
				IsRequested = requested()[player.UserId] == true,
			}
		end
		return list
	end)

	const inventory = derive(function()
		const list: { [string]: TradePanelView.TradePet } = {}
		const owned = pets()
		if not owned then
			return list
		end
		const equippedSet = equipped() or {}
		const offeredSet = offered()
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
				SortIndex = index,
				IsOffered = offeredSet[uid] == true,
				IsEquipped = equippedSet[uid] == true,
			}
		end
		return list
	end)

	const myOffer = derive(function()
		const list: { [string]: TradePanelView.OfferLine } = {}
		const state = trade()
		const owned = pets()
		if not state or not owned then
			return list
		end
		for order, uid in state.MyOffer do
			const entry = owned[uid]
			if entry then
				const display = PetViews.display(entry)
				list[uid] = {
					Text = offerText(display),
					Color = display.RarityColor,
					Order = order,
				}
			end
		end
		return list
	end)

	const theirOffer = derive(function()
		const list: { [number]: TradePanelView.OfferLine } = {}
		const state = trade()
		if not state then
			return list
		end
		for order, entry in state.TheirOffer do
			const display = PetViews.display(entry)
			list[order] = {
				Text = offerText(display),
				Color = display.RarityColor,
				Order = order,
			}
		end
		return list
	end)

	return TradePanelView.view({
		Players = playerRows,
		Session = session,
		Inventory = inventory,
		MyOffer = myOffer,
		TheirOffer = theirOffer,
		MaxOffer = TradeNetwork.MAX_OFFER,
		OnRequest = function(userId)
			const target = Players:GetPlayerByUserId(userId)
			if not target then
				return
			end
			TradeClientService:Request(target)
			const nextRequested = table.clone(requested())
			nextRequested[userId] = true
			requested(nextRequested)
			task.delay(TradeNetwork.REQUEST_LIFETIME, function()
				const current = table.clone(requested())
				current[userId] = nil
				requested(current)
			end)
		end,
		OnToggleOffer = function(uid)
			const state = trade()
			if not state then
				return
			end
			const nextOffer = table.clone(state.MyOffer)
			const index = table.find(nextOffer, uid)
			if index then
				table.remove(nextOffer, index)
			else
				table.insert(nextOffer, uid)
			end
			TradeClientService:SetOffer(nextOffer)
		end,
		OnSetReady = function(isReady)
			TradeClientService:SetReady(isReady)
		end,
		OnCancel = function()
			TradeClientService:Cancel()
		end,
		OnBlocked = function(reason)
			NotificationClientService:Show(reason, "Error")
		end,
		OnClose = function()
			InterfaceClientService:ClosePanel()
		end,
		IsCompact = Screen.isPhone,
		Scale = function()
			return Screen.fitScale(TradePanelView.designSize(Screen.isPhone()))
		end,
		Present = present,
		ReducedMotion = Screen.isReducedMotion,
	})
end

return tradeScreen
