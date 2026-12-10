--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const GiftsPanelView = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/Views/GiftsPanelView"
)
const RewardCatalog = require("@game/ServerScriptService/Modules/Catalogs/RewardCatalog")

const CONTROLS = {
	Gifts = UILabs.Ordered(
		UILabs.ControlGroup({
			-- Minutes played this session; gifts open as it passes their time
			Minutes = UILabs.Ordered(UILabs.Slider(7, 0, 45, 0.5), 1),
			-- How many of the open gifts are already claimed
			Claimed = UILabs.Ordered(UILabs.Slider(1, 0, 6, 1), 2),
			IsDailyReady = UILabs.Ordered(true, 3),
		}),
		1
	),
	Codes = UILabs.Ordered(
		UILabs.ControlGroup({
			Status = UILabs.Ordered(UILabs.Choose({ "None", "Redeemed", "Unknown", "Used" }), 1),
			IsRedeeming = UILabs.Ordered(false, 2),
		}),
		2
	),
	Layout = UILabs.Ordered(
		UILabs.ControlGroup({
			IsCompact = UILabs.Ordered(false, 1),
		}),
		3
	),
}

type StoryProps = {
	controls: {
		Gifts: { Minutes: () -> number, Claimed: () -> number, IsDailyReady: () -> boolean },
		Codes: { Status: () -> string, IsRedeeming: () -> boolean },
		Layout: { IsCompact: () -> boolean },
	},
}

const COINS_PER_THROW = 125

local function story(props: StoryProps)
	const controls = props.controls
	return GiftsPanelView.view({
		Daily = function()
			const isReady = controls.Gifts.IsDailyReady()
			return {
				Title = "Daily Gift",
				RewardText = RewardCatalog.describe(RewardCatalog.DailyGift, COINS_PER_THROW),
				State = if isReady then "Ready" else "Waiting",
				TimeLeft = "13:42:07",
				Order = 0,
			}
		end,
		Gifts = function()
			const list: { [number]: GiftsPanelView.GiftCard } = {}
			const elapsed = controls.Gifts.Minutes() * 60
			for index, gift in RewardCatalog.PlaytimeGifts do
				const left = math.max(0, gift.Minutes * 60 - elapsed)
				list[index] = {
					Title = `{gift.Minutes} min`,
					RewardText = RewardCatalog.describe(gift.Reward, COINS_PER_THROW),
					State = if index <= controls.Gifts.Claimed() and left <= 0
						then "Claimed"
						elseif left > 0 then "Waiting"
						else "Ready",
					TimeLeft = string.format("%d:%02d", left // 60, left % 60),
					Order = index,
				}
			end
			return list
		end,
		CodeStatus = function(): GiftsPanelView.CodeStatus?
			const status = controls.Codes.Status()
			if status == "Redeemed" then
				return { Text = "Redeemed: 2.5K Coins + Luck Potion", IsGood = true }
			elseif status == "Unknown" then
				return { Text = "That code doesn't exist", IsGood = false }
			elseif status == "Used" then
				return { Text = "You already used this code", IsGood = false }
			end
			return nil
		end,
		IsRedeeming = controls.Codes.IsRedeeming,
		OnClaimDaily = function()
			print("Claim daily gift")
		end,
		OnClaimGift = function(index)
			print("Claim gift", index)
		end,
		OnRedeem = function(code)
			print("Redeem", code)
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
	summary = "The gifts panel: the daily gift, playtime gifts and the code box.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
