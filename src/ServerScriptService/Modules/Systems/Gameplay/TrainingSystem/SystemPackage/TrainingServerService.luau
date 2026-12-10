--!strict
const CollectionService = game:GetService("CollectionService")
const Players = game:GetService("Players")

const BenchCatalog = require("@game/ServerScriptService/Modules/Catalogs/BenchCatalog")
const DataServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataServerService")
const MultiplierServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/MultiplierSystem/SystemPackage/MultiplierServerService")
const NotificationServerService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationServerService")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")
const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const TrainingNetwork = require("./TrainingNetwork")

-- Set on bench pads by the map
const BENCH_TAG = "TrainingBench"
-- How high the root part sits above the pad, and how far toward the rack (negative
-- moves it toward the foot end, so the knees bend over the end of the pad)
const LIE_HEIGHT = 0.55
const HEAD_SHIFT = -0.6
-- Moving the character further than this (a teleport) ends the session
const MOVED_DISTANCE = 4
const STAND_OFFSET = 3
const CRIT_FACTOR = 3
const TRAIN_BEST_COOLDOWN = 1

type Session = {
	Pad: BasePart,
	Root: BasePart,
	Humanoid: Humanoid,
	Connections: { RBXScriptConnection },
}

const sessions: { [Player]: Session } = {}
const lastTrainBest: { [Player]: number } = {}
const random = Random.new()

local Module = {}

-- Fires after every rep a player completes: (player, benchIndex)
Module.Repped = Signal.new() :: Signal.Signal<Player, number>

local function getBench(pad: BasePart): BenchCatalog.Bench
	return BenchCatalog.get(pad:GetAttribute("BenchIndex") :: number)
end

local function getPrompt(pad: BasePart): ProximityPrompt?
	return pad:FindFirstChildOfClass("ProximityPrompt")
end

--[[
	Where a lifter's root part goes: on their back along the pad, head toward
	the rack, chest facing the sky.
]]
local function getLyingCFrame(pad: BasePart): CFrame
	const headDirection = pad.CFrame.LookVector
	const position = pad.Position + Vector3.new(0, pad.Size.Y / 2 + LIE_HEIGHT, 0) + headDirection * HEAD_SHIFT
	return CFrame.lookAt(position, position + Vector3.yAxis, headDirection)
end

local function stopTraining(player: Player, shouldStandUp: boolean)
	const session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	for _, connection in session.Connections do
		connection:Disconnect()
	end

	session.Pad:SetAttribute(TrainingNetwork.OCCUPANT_ATTRIBUTE, nil)
	const prompt = getPrompt(session.Pad)
	if prompt then
		prompt.Enabled = true
	end

	const character = session.Root.Parent
	if character then
		character:SetAttribute("Training", nil)
	end
	if not session.Root:IsDescendantOf(workspace) then
		return
	end
	if shouldStandUp and character and character:IsA("Model") then
		-- Step off at the foot of the bench, facing away from it
		const pad = session.Pad
		const footDirection = -pad.CFrame.LookVector
		const standAt = pad.Position + footDirection * (pad.Size.Z / 2 + STAND_OFFSET) + Vector3.new(0, 3, 0)
		character:PivotTo(CFrame.lookAt(standAt, standAt + footDirection))
	end
	session.Root.Anchored = false
	session.Humanoid.PlatformStand = false
	session.Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
end

local function startTraining(player: Player, pad: BasePart)
	const data = DataServerService:GetData(player)
	if not data or sessions[player] then
		return
	end

	const bench = getBench(pad)
	if data.Power < bench.Requirement then
		NotificationServerService:Notify(
			player,
			`You need {NumberFormat.abbreviate(bench.Requirement)} Power for the {bench.Name}`,
			"Error"
		)
		return
	end
	if pad:GetAttribute(TrainingNetwork.OCCUPANT_ATTRIBUTE) then
		NotificationServerService:Notify(player, "Someone is already using this bench", "Error")
		return
	end

	const character = player.Character
	const humanoid = character and character:FindFirstChildOfClass("Humanoid")
	const root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return
	end

	humanoid.Sit = false
	humanoid.PlatformStand = true
	root.Anchored = true
	const lyingCFrame = getLyingCFrame(pad)
	character:PivotTo(lyingCFrame)
	character:SetAttribute("Training", true)
	pad:SetAttribute(TrainingNetwork.OCCUPANT_ATTRIBUTE, player.UserId)
	const prompt = getPrompt(pad)
	if prompt then
		prompt.Enabled = false
	end

	const connections = {
		humanoid.Died:Connect(function()
			stopTraining(player, false)
		end),
		root.AncestryChanged:Connect(function()
			if not root:IsDescendantOf(workspace) then
				stopTraining(player, false)
			end
		end),
		-- Fires for server-side moves only, such as a teleport
		root:GetPropertyChangedSignal("CFrame"):Connect(function()
			if (root.Position - lyingCFrame.Position).Magnitude > MOVED_DISTANCE then
				stopTraining(player, false)
			end
		end),
	}
	sessions[player] = {
		Pad = pad,
		Root = root,
		Humanoid = humanoid,
		Connections = connections,
	}
end

local function setUpPad(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	const prompt = getPrompt(instance)
	if not prompt then
		return
	end
	prompt.Triggered:Connect(function(player)
		startTraining(player, instance)
	end)
end

--[[
	The free pad of the best bench tier the player can use, falling back to
	lower tiers while every pad of a tier is taken.
]]
local function findBestPad(player: Player, power: number): BasePart?
	const pads: { [number]: { BasePart } } = {}
	for _, instance in CollectionService:GetTagged(BENCH_TAG) do
		const index = instance:GetAttribute("BenchIndex")
		if instance:IsA("BasePart") and typeof(index) == "number" then
			const list = pads[index] or {}
			table.insert(list, instance)
			pads[index] = list
		end
	end

	for index = #BenchCatalog.List, 1, -1 do
		if BenchCatalog.get(index).Requirement > power then
			continue
		end
		const candidates: { BasePart } = pads[index] or {}
		for _, pad in candidates do
			const occupant = pad:GetAttribute(TrainingNetwork.OCCUPANT_ATTRIBUTE)
			if occupant == nil or occupant == player.UserId then
				return pad
			end
		end
	end
	return nil
end

local function onTrainBest(player: Player)
	const now = os.clock()
	if now - (lastTrainBest[player] or 0) < TRAIN_BEST_COOLDOWN then
		return
	end
	lastTrainBest[player] = now

	const data = DataServerService:GetData(player)
	if not data then
		return
	end
	const pad = findBestPad(player, data.Power)
	if not pad then
		NotificationServerService:Notify(player, "Every bench you can use is taken", "Error")
		return
	end
	const session = sessions[player]
	if session and session.Pad == pad then
		return
	end
	stopTraining(player, false)
	startTraining(player, pad)
end

local function rep(player: Player, session: Session)
	const bench = getBench(session.Pad)
	const critChance = MultiplierServerService:Get(player, "Crit") - 1
	const isCrit = random:NextNumber() < critChance
	const gain = bench.Gain * MultiplierServerService:Get(player, "Power") * (if isCrit then CRIT_FACTOR else 1)
	local isAllowed = false
	DataServerService:UpdateData(player, function(data)
		if data.Power < bench.Requirement then
			return data
		end
		isAllowed = true
		const nextData = table.clone(data)
		nextData.Power += gain
		return nextData
	end)

	if isAllowed then
		TrainingNetwork.Rep:FireClient(player, gain, isCrit)
		Module.Repped:Fire(player, bench.Index)
	else
		stopTraining(player, true)
	end
end

function Module:Init()
	CollectionService:GetInstanceAddedSignal(BENCH_TAG):Connect(setUpPad)
	for _, instance in CollectionService:GetTagged(BENCH_TAG) do
		setUpPad(instance)
	end

	TrainingNetwork.Stop.OnServerEvent:Connect(function(player)
		stopTraining(player, true)
	end)
	TrainingNetwork.TrainBest.OnServerEvent:Connect(onTrainBest)
	Players.PlayerRemoving:Connect(function(player)
		stopTraining(player, false)
		lastTrainBest[player] = nil
	end)
end

function Module:Start()
	task.spawn(function()
		while true do
			task.wait(BenchCatalog.REP_INTERVAL)
			for player, session in sessions do
				rep(player, session)
			end
		end
	end)
end

return Module
