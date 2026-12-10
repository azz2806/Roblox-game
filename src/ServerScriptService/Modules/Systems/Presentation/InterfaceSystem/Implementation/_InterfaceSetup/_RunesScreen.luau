--!strict
const Players = game:GetService("Players")

const Vide = require("@game/ReplicatedStorage/packages/vide")
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const BenchCatalog = require("@game/ServerScriptService/Modules/Catalogs/BenchCatalog")
const DataClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataClientService")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")
const RuneCatalog = require("@game/ServerScriptService/Modules/Catalogs/RuneCatalog")
const Screen = require("@game/ServerScriptService/Modules/Utilities/Screen")

const InterfaceClientService = require("../../SystemPackage/InterfaceClientService")
const RunesPanelView = require("../Views/RunesPanelView")

const Sources = require("./_Sources")

const source = Vide.source
const untrack = Vide.untrack

-- The order boosts are listed in, on cards and in the totals
const STAT_ORDER = { "Power", "Coins", "RuneLuck", "PetLuck", "Distance", "Crit" }

local function formatBoosts(boosts: { [string]: number }, separator: string): string
	const parts = {}
	for _, stat in STAT_ORDER do
		const amount = boosts[stat]
		if amount and amount > 0 then
			table.insert(parts, RuneCatalog.formatBoost(stat, amount))
		end
	end
	return table.concat(parts, separator)
end

local function formatOdds(chance: number): string
	if chance >= 0.5 then
		return `{math.floor(chance * 100 + 0.5)}%`
	end
	return `1 in {NumberFormat.abbreviate(math.floor(1 / chance + 0.5))}`
end

local function runesScreen(present: () -> boolean)
	const data = VideCharm.useSignalState(DataClientService.getData)
	const luck = Sources.attribute(Players.LocalPlayer, "RuneLuckMultiplier", 1)

	-- Opens on the best bench the player can use
	const bench = source(untrack(function()
		const current = data()
		local best = 1
		for _, entry in BenchCatalog.List do
			if current and entry.Requirement <= current.Power then
				best = entry.Index
			end
		end
		return best
	end))

	local function owned(): { [string]: boolean }
		const current = data()
		return if current then current.Runes else {}
	end

	local function turn(step: number)
		bench((bench() - 1 + step) % #BenchCatalog.List + 1)
	end

	return RunesPanelView.view({
		BenchTitle = function()
			return BenchCatalog.get(bench()).Name
		end,
		BenchProgress = function()
			const entry = BenchCatalog.get(bench())
			const current = data()
			if current and entry.Requirement > current.Power then
				return `Needs {NumberFormat.abbreviate(entry.Requirement)} Power to train here`
			end
			local found = 0
			const runes = RuneCatalog.getBenchRunes(bench())
			for _, rune in runes do
				if owned()[rune.Id] then
					found += 1
				end
			end
			return `{found} / {#runes} runes found`
		end,
		Runes = function()
			const list: { [string]: RunesPanelView.RuneCard } = {}
			for order, odds in RuneCatalog.getOdds(bench(), luck()) do
				const rune = odds.Rune
				list[rune.Id] = {
					Name = rune.Name,
					TierName = rune.Tier.Name,
					TierColor = rune.Tier.Color,
					OddsText = formatOdds(odds.Chance),
					BoostText = formatBoosts(rune.Boosts, "   "),
					IsOwned = owned()[rune.Id] == true,
					Order = order,
				}
			end
			return list
		end,
		TotalsText = function()
			const text = formatBoosts(RuneCatalog.totals(owned()), "   ")
			return if text == "" then "Find runes to boost your stats for good!" else `All runes: {text}`
		end,
		OnPrevious = function()
			turn(-1)
		end,
		OnNext = function()
			turn(1)
		end,
		OnClose = function()
			InterfaceClientService:ClosePanel()
		end,
		IsCompact = Screen.isPhone,
		Scale = function()
			return Screen.fitScale(RunesPanelView.designSize(Screen.isPhone()))
		end,
		Present = present,
		ReducedMotion = Screen.isReducedMotion,
	})
end

return runesScreen
