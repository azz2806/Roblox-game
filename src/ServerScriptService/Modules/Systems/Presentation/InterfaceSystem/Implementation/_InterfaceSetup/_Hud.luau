--!strict
const Players = game:GetService("Players")

const Vide = require("@game/ReplicatedStorage/packages/vide")
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")
const BombCatalog = require("@game/ServerScriptService/Modules/Catalogs/BombCatalog")
const CommunityClientService =
	require("@game/ServerScriptService/Modules/Systems/Social/CommunitySystem/SystemPackage/CommunityClientService")
const DataClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataClientService")
const MapClientService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/MapSystem/SystemPackage/MapClientService")
const NotificationClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationClientService")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")
const PetClientService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetClientService")
const PotionCatalog = require("@game/ServerScriptService/Modules/Catalogs/PotionCatalog")
const RewardNetwork =
	require("@game/ServerScriptService/Modules/Systems/Economy/RewardSystem/SystemPackage/RewardNetwork")
const RuneCatalog = require("@game/ServerScriptService/Modules/Catalogs/RuneCatalog")
const RuneClientService =
	require("@game/ServerScriptService/Modules/Systems/Progression/RuneSystem/SystemPackage/RuneClientService")
const Screen = require("@game/ServerScriptService/Modules/Utilities/Screen")
const TrainingClientService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/TrainingSystem/SystemPackage/TrainingClientService")
const ThrowClientService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/ThrowSystem/SystemPackage/ThrowClientService")
const TradeClientService =
	require("@game/ServerScriptService/Modules/Systems/Social/TradeSystem/SystemPackage/TradeClientService")

const InterfaceClientService = require("../../SystemPackage/InterfaceClientService")
const HudView = require("../Views/HudView")

const Gifts = require("./_Gifts")
const HatchQueue = require("./_HatchQueue")
const Sources = require("./_Sources")

const cleanup = Vide.cleanup
const derive = Vide.derive
const source = Vide.source
const useSignalState = VideCharm.useSignalState

const PAD_CHECK_INTERVAL = 0.2
const GIFT_CHECK_INTERVAL = 1
-- Presses of the throw button closer together than this are ignored
const THROW_PRESS_INTERVAL = 1
-- Where Roblox's jump button tops out, from the bottom edge, plus a gap
const SMALL_TOUCH_CLEARANCE = 102
const LARGE_TOUCH_CLEARANCE = 222
const SMALL_TOUCH_SHORT_SIDE = 500
-- Seconds a rune roll card stays up
const RUNE_ROLL_SECONDS = 2.5

local lastThrowPress = 0

--[[
	Whether a throw button press should count. Spamming the button would
	otherwise queue a message for every press while a throw is under way.
]]
local function acceptThrowPress(): boolean
	const now = os.clock()
	if now - lastThrowPress < THROW_PRESS_INTERVAL then
		return false
	end
	lastThrowPress = now
	return true
end

--[[
	Shows a rune roll card, then clears it unless a newer roll replaced it.
]]
local function showRuneRoll(runeRoll: Vide.Source<HudView.RuneRoll?>, roll: HudView.RuneRoll)
	runeRoll(roll)
	task.delay(RUNE_ROLL_SECONDS, function()
		const shown = runeRoll()
		if shown and shown.Id == roll.Id then
			runeRoll(nil)
		end
	end)
end

local function hud()
	const data = useSignalState(DataClientService.getData)
	const isThrowing = useSignalState(ThrowClientService.getIsThrowing)
	const isAutoThrowing = useSignalState(ThrowClientService.getIsAutoThrowing)
	const isHatching = useSignalState(function()
		return HatchQueue.getActive() ~= nil
	end)
	const isGroupMember = useSignalState(CommunityClientService.getIsMember)
	const runeRoll = source(nil :: HudView.RuneRoll?)
	cleanup(RuneClientService.Rolled:Connect(function(rolled)
		const rune = RuneCatalog.get(rolled.RuneId)
		if not rune then
			return
		end
		showRuneRoll(runeRoll, {
			Id = rolled.Id,
			Name = rune.Name,
			TierName = rune.Tier.Name,
			Color = rune.Tier.Color,
			IsNew = rolled.IsNew,
		})
	end))
	const requests = useSignalState(TradeClientService.getRequests)
	const openPanel = useSignalState(InterfaceClientService.getOpenPanel)
	const isOnPad = Sources.poll(PAD_CHECK_INTERVAL, function()
		return ThrowClientService:IsOnLaunchPad()
	end)
	const playtimeStart = Sources.attribute(Players.LocalPlayer, RewardNetwork.PLAYTIME_START_ATTRIBUTE, 0)
	const playtimeClaimed = Sources.attribute(Players.LocalPlayer, RewardNetwork.PLAYTIME_CLAIMED_ATTRIBUTE, 0)
	const serverNow = Sources.poll(GIFT_CHECK_INTERVAL, function()
		return workspace:GetServerTimeNow()
	end)

	const best = derive(function()
		const current = data()
		return if current then current.BestDistance else 0
	end)

	const boosts = derive(function()
		const current = data()
		const list: { [string]: HudView.Boost } = {}
		if not current then
			return list
		end
		for order, potion in PotionCatalog.List do
			const remaining = current.Boosts[potion.Id]
			if remaining and remaining > 0 then
				list[potion.Id] = {
					Name = `x{potion.Multiplier} {potion.Id}`,
					Color = potion.Color,
					TimeLeft = NumberFormat.duration(remaining),
					Order = order,
				}
			end
		end
		return list
	end)

	const tradeRequests = derive(function()
		const list: { [number]: HudView.TradeRequest } = {}
		for order, requester in requests() do
			list[requester.UserId] = {
				Name = requester.DisplayName,
				Order = order,
			}
		end
		return list
	end)

	return HudView({
		Power = derive(function()
			const current = data()
			return NumberFormat.abbreviate(if current then current.Power else 0)
		end),
		Coins = derive(function()
			const current = data()
			return NumberFormat.abbreviate(if current then current.Coins else 0)
		end),
		BombName = derive(function()
			const current = data()
			return BombCatalog.get(if current then current.Bomb else 1).Name
		end),
		BiomeText = derive(function()
			const biome = BiomeCatalog.forDistance(best())
			const nextBiome = BiomeCatalog.List[biome.Index + 1]
			if not nextBiome then
				return `Best {NumberFormat.distance(best())}  |  {biome.Name}`
			end
			return `Best {NumberFormat.distance(best())}  >  {nextBiome.Name} at {NumberFormat.distance(nextBiome.Start)}`
		end),
		BiomeProgress = derive(function()
			return BiomeCatalog.progressThrough(best())
		end),
		BiomeColor = derive(function()
			return BiomeCatalog.forDistance(best()).EggColor
		end),
		Boosts = boosts,
		TradeRequests = tradeRequests,
		ThrowText = derive(function()
			if isThrowing() or isHatching() then
				return "..."
			end
			return if isOnPad() then "THROW!" else "Go Throw!"
		end),
		ThrowDisabledReason = derive(function(): string?
			if not data() then
				return "Loading your data"
			end
			if isThrowing() then
				return "Wait for your bomb to land"
			end
			if isHatching() then
				return "Wait for your egg to hatch"
			end
			return nil
		end),
		IsAutoThrowing = isAutoThrowing,
		IsAutoLocked = function()
			return not isGroupMember()
		end,
		IsHatchHidden = function()
			const current = data()
			return current ~= nil and current.HideHatch
		end,
		RuneRoll = runeRoll,
		GiftsReady = derive(function()
			const current = data()
			if not current then
				return 0
			end
			return Gifts.readyCount(playtimeStart(), playtimeClaimed(), current.LastDailyGift, serverNow())
		end),
		OpenPanel = openPanel,
		IsTouchLayout = Screen.isTouchLayout,
		TouchBottomClearance = function()
			const view = Screen.viewport()
			return if math.min(view.X, view.Y) <= SMALL_TOUCH_SHORT_SIDE
				then SMALL_TOUCH_CLEARANCE
				else LARGE_TOUCH_CLEARANCE
		end,
		ScreenWidth = function()
			return Screen.viewport().X
		end,
		OnThrow = function()
			if not acceptThrowPress() then
				return
			end
			if ThrowClientService:IsOnLaunchPad() then
				ThrowClientService:RequestThrow()
			else
				MapClientService:Teleport("LaunchPad")
			end
		end,
		OnToggleAuto = function()
			if CommunityClientService.getIsMember() then
				ThrowClientService:SetAutoThrow(not ThrowClientService.getIsAutoThrowing())
			else
				NotificationClientService:Show("Join the group to unlock Auto Throw!", "Info")
				CommunityClientService:PromptJoin()
			end
		end,
		OnToggleHatch = function()
			const current = DataClientService.getData()
			if current then
				PetClientService:SetHideHatch(not current.HideHatch)
			end
		end,
		OnMenu = function(name)
			InterfaceClientService:TogglePanel(name)
		end,
		OnTeleport = function(destination)
			if destination == "Training" then
				TrainingClientService:TrainBest()
			else
				MapClientService:Teleport(destination)
			end
		end,
		OnRespondTrade = function(userId, isAccepted)
			const requester = Players:GetPlayerByUserId(userId)
			if requester then
				TradeClientService:Respond(requester, isAccepted)
			end
		end,
		OnBlocked = function(reason)
			NotificationClientService:Show(reason, "Error")
		end,
	})
end

return hud
