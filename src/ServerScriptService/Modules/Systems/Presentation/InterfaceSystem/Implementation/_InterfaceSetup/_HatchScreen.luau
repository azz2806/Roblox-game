--!strict
const RunService = game:GetService("RunService")

const Vide = require("@game/ReplicatedStorage/packages/vide")
const VideCharm = require("@game/ReplicatedStorage/packages/VideCharm")

const BiomeCatalog = require("@game/ServerScriptService/Modules/Catalogs/BiomeCatalog")
const Screen = require("@game/ServerScriptService/Modules/Utilities/Screen")

const HatchOverlayView = require("../Views/HatchOverlayView")

const HatchQueue = require("./_HatchQueue")
const PetViews = require("./_PetViews")

const cleanup = Vide.cleanup
const derive = Vide.derive
const effect = Vide.effect
const source = Vide.source

const NOTES = {
	AutoDeleted = "Auto deleted",
	StorageFull = "Storage full! This pet was not kept",
}

local function hatchScreen()
	const active = VideCharm.useSignalState(HatchQueue.getActive)
	const elapsed = source(0)

	-- The clock runs only while a hatch is on screen
	effect(function()
		const current = active()
		if not current then
			return
		end
		elapsed(0)
		cleanup(RunService.PreRender:Connect(function()
			elapsed((os.clock() - current.StartedAt) * current.Speed)
		end))
	end)

	const reveal = derive(function(): HatchOverlayView.HatchReveal?
		const current = active()
		if not current then
			return nil
		end
		const result = current.Result
		const display = PetViews.display({ PetId = result.PetId, Modifier = result.Modifier })
		const biome = BiomeCatalog.get(result.Biome)
		return {
			EggName = biome.Name,
			EggColor = biome.EggColor,
			PetName = display.Name,
			BuildPet = display.BuildModel,
			RarityName = display.RarityName,
			RarityColor = display.RarityColor,
			RarityOrder = math.max(1, display.RarityOrder),
			ModifierName = display.ModifierName,
			ModifierColor = display.ModifierColor,
			BoostText = display.BoostText,
			Note = NOTES[result.Outcome],
		}
	end)

	return HatchOverlayView.view({
		Hatch = reveal,
		Elapsed = elapsed,
		ReducedMotion = Screen.isReducedMotion,
		OnSkip = function()
			HatchQueue:Skip()
		end,
	})
end

return hatchScreen
