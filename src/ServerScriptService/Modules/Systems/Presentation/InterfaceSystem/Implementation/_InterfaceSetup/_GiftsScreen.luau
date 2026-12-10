--!strict
const Players = game:GetService("Players")

const Vide = require("@game/ReplicatedStorage/packages/vide")
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")
const DataClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataClientService")
const NotificationClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationClientService")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")
const RewardCatalog = require("@game/ServerScriptService/Modules/Catalogs/RewardCatalog")
const RewardClientService =
	require("@game/ServerScriptService/Modules/Systems/Economy/RewardSystem/SystemPackage/RewardClientService")
const RewardNetwork =
	require("@game/ServerScriptService/Modules/Systems/Economy/RewardSystem/SystemPackage/RewardNetwork")
const Screen = require("@game/ServerScriptService/Modules/Utilities/Screen")

const InterfaceClientService = require("../../SystemPackage/InterfaceClientService")
const GiftsPanelView = require("../Views/GiftsPanelView")

const Gifts = require("./_Gifts")
const Sources = require("./_Sources")

const source = Vide.source

local function giftsScreen(present: () -> boolean)
	const data = VideCharm.useSignalState(DataClientService.getData)
	const player = Players.LocalPlayer
	const start = Sources.attribute(player, RewardNetwork.PLAYTIME_START_ATTRIBUTE, 0)
	const claimed = Sources.attribute(player, RewardNetwork.PLAYTIME_CLAIMED_ATTRIBUTE, 0)
	const now = Sources.poll(1, function()
		return workspace:GetServerTimeNow()
	end)
	const codeStatus = source(nil :: GiftsPanelView.CodeStatus?)
	const isRedeeming = source(false)

	local function coinsPerThrow(): number
		const current = data()
		return BiomeCatalog.forDistance(if current then current.BestDistance else 0).Coins
	end

	return GiftsPanelView.view({
		Daily = function()
			const current = data()
			const lastClaim = if current then current.LastDailyGift else 0
			const left = Gifts.dailySecondsLeft(lastClaim, now())
			return {
				Title = "Daily Gift",
				RewardText = RewardCatalog.describe(RewardCatalog.DailyGift, coinsPerThrow()),
				State = if left > 0 then "Waiting" else "Ready",
				TimeLeft = NumberFormat.duration(left),
				Order = 0,
			}
		end,
		Gifts = function()
			const list: { [number]: GiftsPanelView.GiftCard } = {}
			const elapsed = now() - start()
			for index, gift in RewardCatalog.PlaytimeGifts do
				const left = math.max(0, gift.Minutes * 60 - elapsed)
				list[index] = {
					Title = `{gift.Minutes} min`,
					RewardText = RewardCatalog.describe(gift.Reward, coinsPerThrow()),
					State = if Gifts.isClaimed(claimed(), index)
						then "Claimed"
						elseif left > 0 then "Waiting"
						else "Ready",
					TimeLeft = NumberFormat.duration(left),
					Order = index,
				}
			end
			return list
		end,
		CodeStatus = codeStatus,
		IsRedeeming = isRedeeming,
		OnClaimDaily = function()
			RewardClientService:ClaimDaily()
		end,
		OnClaimGift = function(index)
			RewardClientService:ClaimPlaytime(index)
		end,
		OnRedeem = function(code)
			if isRedeeming() then
				return
			end
			isRedeeming(true)
			task.spawn(function()
				const isRedeemed, message = RewardClientService:RedeemCodeAsync(code)
				codeStatus({ Text = message, IsGood = isRedeemed })
				isRedeeming(false)
			end)
		end,
		OnBlocked = function(reason)
			NotificationClientService:Show(reason, "Error")
		end,
		OnClose = function()
			InterfaceClientService:ClosePanel()
		end,
		IsCompact = Screen.isPhone,
		Scale = function()
			return Screen.fitScale(GiftsPanelView.designSize(Screen.isPhone()))
		end,
		Present = present,
		ReducedMotion = Screen.isReducedMotion,
	})
end

return giftsScreen
