--!strict
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const Workspace = workspace

const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const PetNetwork = require("./PetNetwork")
const PetVisual = require("./PetVisual")

type HatchResult = PetNetwork.HatchResult

const FOLLOW_DISTANCE = 6
const FOLLOW_SPREAD = 4.5
const FOLLOW_SMOOTHING = 0.15
const HOP_HEIGHT = 0.7
const HOP_SPEED = 4
-- An R6 root sits on legs this tall, since R6 rigs report no hip height
const R6_LEG_HEIGHT = 2

type Follower = {
	Model: Model,
	Slot: number,
}

const followers: { [Player]: { Follower } } = {}
local folder: Folder? = nil

local Module = {}

-- Fires for each egg the local player hatches: (result: HatchResult)
Module.Hatched = Signal.new() :: Signal.Signal<HatchResult>

local function clearFollowers(player: Player)
	const list = followers[player]
	if not list then
		return
	end
	for _, follower in list do
		follower.Model:Destroy()
	end
	followers[player] = nil
end

local function rebuildFollowers(player: Player)
	const source = player:GetAttribute(PetNetwork.FOLLOWERS_ATTRIBUTE)
	clearFollowers(player)
	if typeof(source) ~= "string" or source == "" or not folder then
		return
	end

	const list: { Follower } = {}
	for slot, part in string.split(source, ";") do
		const pieces = string.split(part, ":")
		const model = PetVisual.build(pieces[1], (pieces[2] or "None") :: any)
		model.Parent = folder
		table.insert(list, {
			Model = model,
			Slot = slot,
		})
	end
	followers[player] = list
end

local function watchPlayer(player: Player)
	rebuildFollowers(player)
	player:GetAttributeChangedSignal(PetNetwork.FOLLOWERS_ATTRIBUTE):Connect(function()
		rebuildFollowers(player)
	end)
end

local function updateFollowers(now: number)
	for player, list in followers do
		const character = player.Character
		if not character then
			continue
		end
		const root = character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			continue
		end
		const humanoid = character:FindFirstChildOfClass("Humanoid")
		const legHeight = if humanoid and humanoid.RigType == Enum.HumanoidRigType.R15
			then humanoid.HipHeight
			else R6_LEG_HEIGHT
		const groundDrop = legHeight + root.Size.Y / 2
		-- Yaw only, so pets stay upright while their owner lies on a bench
		const look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		const facing = if look.Magnitude > 1e-3 then look.Unit else Vector3.new(0, 0, -1)
		const frame = CFrame.lookAt(root.Position, root.Position + facing)
		const count = #list
		for _, follower in list do
			-- Pets fan out in a row behind their owner
			const across = (follower.Slot - (count + 1) / 2) * FOLLOW_SPREAD
			const hop = math.abs(math.sin(now * HOP_SPEED + follower.Slot)) * HOP_HEIGHT
			const goal = frame * CFrame.new(across, -groundDrop + hop, FOLLOW_DISTANCE + math.abs(across) * 0.3)
			const current = follower.Model:GetPivot()
			const position = current.Position:Lerp(goal.Position, FOLLOW_SMOOTHING)
			follower.Model:PivotTo(CFrame.lookAt(position, position + facing))
			PetVisual.animate(follower.Model, now)
		end
	end
end

function Module:Equip(uid: string)
	PetNetwork.Equip:FireServer(uid)
end

function Module:Unequip(uid: string)
	PetNetwork.Unequip:FireServer(uid)
end

function Module:EquipBest()
	PetNetwork.EquipBest:FireServer()
end

function Module:Delete(uids: { string })
	PetNetwork.Delete:FireServer(uids)
end

function Module:SetAutoDelete(rarity: string, isEnabled: boolean)
	PetNetwork.SetAutoDelete:FireServer(rarity, isEnabled)
end

function Module:SetHideHatch(isHidden: boolean)
	PetNetwork.SetHideHatch:FireServer(isHidden)
end

function Module:Init()
	const followerFolder = Instance.new("Folder")
	followerFolder.Name = "PetFollowers"
	followerFolder.Parent = Workspace
	folder = followerFolder

	PetNetwork.Hatched.OnClientEvent:Connect(function(result: HatchResult)
		Module.Hatched:Fire(result)
	end)

	Players.PlayerAdded:Connect(watchPlayer)
	Players.PlayerRemoving:Connect(clearFollowers)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end

	RunService.RenderStepped:Connect(function()
		updateFollowers(os.clock())
	end)
end

return Module
