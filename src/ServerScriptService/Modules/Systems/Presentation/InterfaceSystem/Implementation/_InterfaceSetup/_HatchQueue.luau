--!strict
const RunService = game:GetService("RunService")

const Charm = require("@game/ReplicatedStorage/packages/Charm")

const DataClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataClientService")
const NotificationClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationClientService")
const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const PetClientService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetClientService")
const PetNetwork = require("@game/ServerScriptService/Modules/Systems/Gameplay/PetSystem/SystemPackage/PetNetwork")
const RarityCatalog = require("@game/ServerScriptService/Modules/Catalogs/RarityCatalog")
const StoreClientService =
	require("@game/ServerScriptService/Modules/Systems/Economy/StoreSystem/SystemPackage/StoreClientService")
const ThrowClientService =
	require("@game/ServerScriptService/Modules/Systems/Gameplay/ThrowSystem/SystemPackage/ThrowClientService")

const HatchOverlayView = require("../Views/HatchOverlayView")

type HatchResult = PetNetwork.HatchResult

export type ActiveHatch = {
	Result: HatchResult,
	StartedAt: number,
	-- 2 with the fast hatch pass
	Speed: number,
	-- Seconds of animation at normal speed
	Duration: number,
}

type Pending = {
	Result: HatchResult,
	QueuedAt: number,
}

-- Plays a hatch even if its bomb never lands on this client, such as when the
-- character was missing at throw time
const LAND_TIMEOUT = 6
const FAST_HATCH_SPEED = 2
-- With hatch animations off, pets from this rarity up still get a message
const MESSAGE_FROM_ORDER = 5

const getActive, setActive = Charm.signal(nil :: ActiveHatch?)
const pending: { Pending } = {}
const landedThrows: { [number]: boolean } = {}

local Module = {}

-- The hatch on screen, or nil
Module.getActive = getActive

local function orderOf(result: HatchResult): number
	const pet = PetCatalog.get(result.PetId)
	return if pet then RarityCatalog.get(pet.Rarity).Order else 1
end

local function startNext()
	const nextHatch = pending[1]
	if not nextHatch then
		return
	end
	const isLanded = landedThrows[nextHatch.Result.ThrowId]
	if not isLanded and os.clock() - nextHatch.QueuedAt < LAND_TIMEOUT then
		return
	end

	table.remove(pending, 1)
	landedThrows[nextHatch.Result.ThrowId] = nil
	setActive({
		Result = nextHatch.Result,
		StartedAt = os.clock(),
		Speed = if StoreClientService.ownsPass("FastHatch") then FAST_HATCH_SPEED else 1,
		Duration = HatchOverlayView.totalSeconds(orderOf(nextHatch.Result)),
	})
end

local function step()
	const active = getActive()
	if active then
		if (os.clock() - active.StartedAt) * active.Speed >= active.Duration then
			setActive(nil)
		end
		return
	end
	startNext()
end

--[[
	Ends the hatch on screen at once.
]]
function Module:Skip()
	setActive(nil)
end

function Module:IsBusy(): boolean
	return getActive() ~= nil or #pending > 0
end

function Module:Start()
	PetClientService.Hatched:Connect(function(result)
		const data = DataClientService.getData()
		if data and data.HideHatch then
			const pet = PetCatalog.get(result.PetId)
			const order = orderOf(result)
			if pet and order >= MESSAGE_FROM_ORDER then
				const rarity = RarityCatalog.get(pet.Rarity)
				NotificationClientService:Show(`You hatched a {rarity.DisplayName} {pet.Name}!`, "Success")
			end
			return
		end
		table.insert(pending, {
			Result = result,
			QueuedAt = os.clock(),
		})
	end)
	ThrowClientService.Landed:Connect(function(result)
		landedThrows[result.ThrowId] = true
	end)
	ThrowClientService:SetThrowBlocker(function()
		return Module:IsBusy()
	end)
	RunService.Heartbeat:Connect(step)
end

return Module
