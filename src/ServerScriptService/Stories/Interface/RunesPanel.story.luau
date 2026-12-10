--!strict
const UILabs = require("@game/ReplicatedStorage/packages/UILabs")
const Vide = require("@game/ReplicatedStorage/packages/vide")

const BenchCatalog = require("@game/ServerScriptService/Modules/Catalogs/BenchCatalog")
const RuneCatalog = require("@game/ServerScriptService/Modules/Catalogs/RuneCatalog")
const RunesPanelView = require(
	"@game/ServerScriptService/Modules/Systems/Presentation/InterfaceSystem/Implementation/Views/RunesPanelView"
)

const CONTROLS = {
	Bench = UILabs.Ordered(
		UILabs.ControlGroup({
			Index = UILabs.Ordered(UILabs.Slider(1, 1, 8, 1), 1),
			-- How many of the bench's runes show as owned, rarest last
			Owned = UILabs.Ordered(UILabs.Slider(3, 0, 6, 1), 2),
			-- Multiplies the weight of every rune but the most common
			RuneLuck = UILabs.Ordered(UILabs.Slider(1, 1, 10, 0.1), 3),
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
		Bench: { Index: () -> number, Owned: () -> number, RuneLuck: () -> number },
		Layout: { IsCompact: () -> boolean },
	},
}

local function boostLines(boosts: { [string]: number }): string
	const lines = {}
	for stat, amount in boosts do
		table.insert(lines, RuneCatalog.formatBoost(stat, amount))
	end
	table.sort(lines)
	return table.concat(lines, "   ")
end

local function story(props: StoryProps)
	const controls = props.controls.Bench
	return RunesPanelView.view({
		BenchTitle = function()
			return BenchCatalog.get(controls.Index()).Name
		end,
		BenchProgress = function()
			return `{controls.Owned()} / 6 runes found`
		end,
		Runes = function()
			const list: { [string]: RunesPanelView.RuneCard } = {}
			for order, odds in RuneCatalog.getOdds(controls.Index(), controls.RuneLuck()) do
				const rune = odds.Rune
				list[rune.Id] = {
					Name = rune.Name,
					TierName = rune.Tier.Name,
					TierColor = rune.Tier.Color,
					OddsText = `1 in {math.floor(1 / odds.Chance + 0.5)}`,
					BoostText = boostLines(rune.Boosts),
					IsOwned = order <= controls.Owned(),
					Order = order,
				}
			end
			return list
		end,
		TotalsText = function()
			return "All runes: +45% Power   +30% Coins   +20% Rune Luck   +10% Pet Luck   +4% Distance   +0.3% Crit Chance"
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
		IsCompact = props.controls.Layout.IsCompact,
	})
end

return {
	summary = "The runes panel: one bench's six runes, their odds and boosts, and every owned rune's total.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
