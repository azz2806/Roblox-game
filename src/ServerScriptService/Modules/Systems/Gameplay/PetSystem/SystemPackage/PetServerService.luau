--!strict
const Players = game:GetService("Players")

const DataServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataServerService")
const GameTypes = require("@game/ServerScriptService/Modules/Catalogs/GameTypes")
const ModifierCatalog = require("@game/ServerScriptService/Modules/Catalogs/ModifierCatalog")
const MultiplierServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/MultiplierSystem/SystemPackage/MultiplierServerService")
const NotificationServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationServerService")
const PetCatalog = require("@game/ServerScriptService/Modules/Catalogs/PetCatalog")
const RarityCatalog = require("@game/ServerScriptService/Modules/Catalogs/RarityCatalog")

const PetNetwork = require("./PetNetwork")
const PetOdds = require("./PetOdds")

type PetEntry = GameTypes.PetEntry
type PlayerData = GameTypes.PlayerData
type HatchOutcome = PetNetwork.HatchOutcome

const MAX_DELETE_BATCH = 500
const LIMIT_REFRESH_INTERVAL = 1

const random = Random.new()

local resolveEquipLimit: (player: Player) -> number = function(_player: Player)
	return PetNetwork.BASE_EQUIP_LIMIT
end
local resolveStorage: (player: Player) -> number = function(_player: Player)
	return PetNetwork.BASE_STORAGE
end

local Module = {}

local function countPets(data: PlayerData): number
	local count = 0
	for _ in data.Pets do
		count += 1
	end
	return count
end

local function countEquipped(data: PlayerData): number
	local count = 0
	for _ in data.Equipped do
		count += 1
	end
	return count
end

local function refreshFollowers(player: Player)
	const data = DataServerService:GetData(player)
	if not data then
		return
	end
	const parts = {}
	for uid in data.Equipped do
		const entry = data.Pets[uid]
		if entry then
			table.insert(parts, `{entry.PetId}:{entry.Modifier}`)
		end
	end
	table.sort(parts)
	player:SetAttribute(PetNetwork.FOLLOWERS_ATTRIBUTE, table.concat(parts, ";"))
end

local function addPet(data: PlayerData, entry: PetEntry, shouldEquip: boolean): (PlayerData, string)
	const uid = tostring(data.NextPetUid)
	const nextData = table.clone(data)
	nextData.NextPetUid += 1
	nextData.Pets = table.clone(data.Pets)
	nextData.Pets[uid] = entry
	if shouldEquip then
		nextData.Equipped = table.clone(data.Equipped)
		nextData.Equipped[uid] = true
	end
	return nextData, uid
end

local function getPowerMultiplier(player: Player): number
	const data = DataServerService:GetData(player)
	if not data then
		return 1
	end
	local total = 1
	for uid in data.Equipped do
		const entry = data.Pets[uid]
		if entry then
			total += PetOdds.getBoost(entry)
		end
	end
	return total
end

--[[
	Lets the store decide how many pets a player may equip, such as doubling it
	for a gamepass.
]]
function Module:SetEquipLimitResolver(resolver: (player: Player) -> number)
	resolveEquipLimit = resolver
end

function Module:SetStorageResolver(resolver: (player: Player) -> number)
	resolveStorage = resolver
end

function Module:GetEquipLimit(player: Player): number
	return resolveEquipLimit(player)
end

function Module:GetStorage(player: Player): number
	return resolveStorage(player)
end

--[[
	Hatches one egg from a biome for a player and tells their client. Luck
	from multipliers is scaled by luckBonus, which rewards throws that land
	deep inside a biome.
]]
function Module:Hatch(player: Player, biomeIndex: number, luckBonus: number, throwId: number)
	if not DataServerService:IsLoaded(player) then
		return
	end

	const luck = MultiplierServerService:Get(player, "Luck") * luckBonus
	const pet = PetOdds.rollEgg(biomeIndex, luck, random)
	const modifier: ModifierCatalog.ModifierName = PetOdds.rollModifier(luck, random)
	const storage = resolveStorage(player)
	const equipLimit = resolveEquipLimit(player)
	local outcome: HatchOutcome = "Kept"

	DataServerService:UpdateData(player, function(data)
		local nextData = table.clone(data)
		nextData.Hatched += 1
		if not data.Discovered[pet.Id] then
			nextData.Discovered = table.clone(data.Discovered)
			nextData.Discovered[pet.Id] = true
		end

		-- Auto delete never removes a pet with a modifier
		if data.AutoDelete[pet.Rarity] and modifier == "None" then
			outcome = "AutoDeleted"
			return nextData
		end
		if countPets(data) >= storage then
			outcome = "StorageFull"
			return nextData
		end

		nextData = addPet(nextData, { PetId = pet.Id, Modifier = modifier }, countEquipped(data) < equipLimit)
		return nextData
	end)

	if outcome == "StorageFull" then
		NotificationServerService:Notify(
			player,
			"Your pet storage is full! Delete some pets to keep hatching.",
			"Error"
		)
	end
	refreshFollowers(player)
	PetNetwork.Hatched:FireClient(
		player,
		{
			ThrowId = throwId,
			Biome = biomeIndex,
			PetId = pet.Id,
			Modifier = modifier,
			Outcome = outcome,
		} :: PetNetwork.HatchResult
	)
end

--[[
	Gives a player a pet outside of hatching, such as a VIP purchase. Ignores
	the storage limit so a paid pet is never lost.
]]
function Module:GrantPet(player: Player, petId: string, modifier: ModifierCatalog.ModifierName): boolean
	if not PetCatalog.get(petId) then
		return false
	end
	const equipLimit = resolveEquipLimit(player)
	const isUpdated = DataServerService:UpdateData(player, function(data)
		local nextData = addPet(data, { PetId = petId, Modifier = modifier }, countEquipped(data) < equipLimit)
		if not data.Discovered[petId] then
			nextData = table.clone(nextData)
			nextData.Discovered = table.clone(data.Discovered)
			nextData.Discovered[petId] = true
		end
		return nextData
	end)
	refreshFollowers(player)
	return isUpdated
end

local function collectEntries(data: PlayerData, uids: { string }): { PetEntry }?
	const entries: { PetEntry } = {}
	for _, uid in uids do
		const entry = data.Pets[uid]
		if not entry then
			return nil
		end
		table.insert(entries, entry)
	end
	return entries
end

local function replacePets(data: PlayerData, removed: { string }, added: { PetEntry }): PlayerData
	local nextData = table.clone(data)
	nextData.Pets = table.clone(data.Pets)
	nextData.Equipped = table.clone(data.Equipped)
	nextData.Discovered = table.clone(data.Discovered)
	for _, uid in removed do
		nextData.Pets[uid] = nil
		nextData.Equipped[uid] = nil
	end
	for _, entry in added do
		nextData = addPet(nextData, entry, false)
		nextData.Discovered[entry.PetId] = true
	end
	return nextData
end

--[[
	Swaps two players' offered pets in one step, for trades. Fails without
	changing anything if either player no longer owns an offered pet or would
	end up over their storage limit.
]]
function Module:SwapPets(first: Player, firstUids: { string }, second: Player, secondUids: { string }): boolean
	const firstData = DataServerService:GetData(first)
	const secondData = DataServerService:GetData(second)
	if not firstData or not secondData then
		return false
	end
	const firstEntries = collectEntries(firstData, firstUids)
	const secondEntries = collectEntries(secondData, secondUids)
	if not firstEntries or not secondEntries then
		return false
	end
	if countPets(firstData) - #firstEntries + #secondEntries > resolveStorage(first) then
		return false
	end
	if countPets(secondData) - #secondEntries + #firstEntries > resolveStorage(second) then
		return false
	end

	DataServerService:UpdateData(first, function(data)
		return replacePets(data, firstUids, secondEntries)
	end)
	DataServerService:UpdateData(second, function(data)
		return replacePets(data, secondUids, firstEntries)
	end)
	refreshFollowers(first)
	refreshFollowers(second)
	return true
end

local function equip(player: Player, uid: unknown)
	if typeof(uid) ~= "string" then
		return
	end
	const data = DataServerService:GetData(player)
	if not data or not data.Pets[uid] or data.Equipped[uid] then
		return
	end
	if countEquipped(data) >= resolveEquipLimit(player) then
		NotificationServerService:Notify(player, "All your pet slots are full. Unequip a pet first.", "Error")
		return
	end
	DataServerService:UpdateData(player, function(current)
		const nextData = table.clone(current)
		nextData.Equipped = table.clone(current.Equipped)
		nextData.Equipped[uid] = true
		return nextData
	end)
	refreshFollowers(player)
end

local function unequip(player: Player, uid: unknown)
	if typeof(uid) ~= "string" then
		return
	end
	DataServerService:UpdateData(player, function(data)
		if not data.Equipped[uid] then
			return data
		end
		const nextData = table.clone(data)
		nextData.Equipped = table.clone(data.Equipped)
		nextData.Equipped[uid] = nil
		return nextData
	end)
	refreshFollowers(player)
end

local function equipBest(player: Player)
	const limit = resolveEquipLimit(player)
	DataServerService:UpdateData(player, function(data)
		const uids = {}
		for uid in data.Pets do
			table.insert(uids, uid)
		end
		table.sort(uids, function(a, b)
			return PetOdds.getBoost(data.Pets[a]) > PetOdds.getBoost(data.Pets[b])
		end)
		const nextData = table.clone(data)
		nextData.Equipped = {}
		for index = 1, math.min(limit, #uids) do
			nextData.Equipped[uids[index]] = true
		end
		return nextData
	end)
	refreshFollowers(player)
end

local function delete(player: Player, uids: unknown)
	if typeof(uids) ~= "table" then
		return
	end
	const list = uids :: { unknown }
	if #list == 0 or #list > MAX_DELETE_BATCH then
		return
	end
	DataServerService:UpdateData(player, function(data)
		const nextData = table.clone(data)
		nextData.Pets = table.clone(data.Pets)
		nextData.Equipped = table.clone(data.Equipped)
		for _, uid in list do
			if typeof(uid) == "string" then
				nextData.Pets[uid] = nil
				nextData.Equipped[uid] = nil
			end
		end
		return nextData
	end)
	refreshFollowers(player)
end

local function setAutoDelete(player: Player, rarity: unknown, isEnabled: unknown)
	if typeof(rarity) ~= "string" or typeof(isEnabled) ~= "boolean" then
		return
	end
	const isKnownRarity = pcall(RarityCatalog.get, rarity)
	if not isKnownRarity then
		return
	end
	DataServerService:UpdateData(player, function(data)
		const nextData = table.clone(data)
		nextData.AutoDelete = table.clone(data.AutoDelete)
		if isEnabled then
			nextData.AutoDelete[rarity] = true
		else
			nextData.AutoDelete[rarity] = nil
		end
		return nextData
	end)
end

local function setHideHatch(player: Player, isHidden: unknown)
	if typeof(isHidden) ~= "boolean" then
		return
	end
	DataServerService:UpdateData(player, function(data)
		if data.HideHatch == isHidden then
			return data
		end
		const nextData = table.clone(data)
		nextData.HideHatch = isHidden
		return nextData
	end)
end

function Module:Init()
	MultiplierServerService:RegisterSource("Pets", function(player, stat)
		if stat == "Power" then
			return getPowerMultiplier(player)
		end
		return 1
	end)

	PetNetwork.Equip.OnServerEvent:Connect(equip)
	PetNetwork.Unequip.OnServerEvent:Connect(unequip)
	PetNetwork.EquipBest.OnServerEvent:Connect(equipBest)
	PetNetwork.Delete.OnServerEvent:Connect(delete)
	PetNetwork.SetHideHatch.OnServerEvent:Connect(setHideHatch)
	PetNetwork.SetAutoDelete.OnServerEvent:Connect(setAutoDelete)
	DataServerService.PlayerLoaded:Connect(function(player)
		refreshFollowers(player)
	end)
end

function Module:Start()
	for _, player in Players:GetPlayers() do
		refreshFollowers(player)
	end

	-- Passes bought mid-session change both limits, so they are published often
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				player:SetAttribute(PetNetwork.EQUIP_LIMIT_ATTRIBUTE, resolveEquipLimit(player))
				player:SetAttribute(PetNetwork.STORAGE_ATTRIBUTE, resolveStorage(player))
			end
			task.wait(LIMIT_REFRESH_INTERVAL)
		end
	end)
end

return Module
