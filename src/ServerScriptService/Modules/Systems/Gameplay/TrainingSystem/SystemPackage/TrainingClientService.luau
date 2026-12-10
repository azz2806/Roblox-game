--!strict
const CollectionService = game:GetService("CollectionService")
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const TweenService = game:GetService("TweenService")
const UserInputService = game:GetService("UserInputService")

const BenchCatalog = require("@game/ServerScriptService/Modules/Catalogs/BenchCatalog")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")

const TrainingNetwork = require("./TrainingNetwork")

const BENCH_TAG = "TrainingBench"
const POPUP_RISE = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
const STOP_COOLDOWN = 0.5

type Pose = {
	ShoulderPitch: number,
	ShoulderSpread: number,
	Elbow: number,
}

-- Arm angles in degrees at the bottom of a rep (bar on the chest) and the top
const BOTTOM: Pose = { ShoulderPitch = -20, ShoulderSpread = 72, Elbow = 95 }
const TOP: Pose = { ShoulderPitch = 90, ShoulderSpread = 8, Elbow = 4 }
const HIP_PITCH = math.rad(-12)
const HIP_SPREAD = math.rad(14)
const KNEE_BEND = math.rad(-95)

-- Each barbell's resting pivot, recorded the first time it moves
const restingPivots: { [Model]: CFrame } = {}
local lastStopRequest = 0

local function getOccupant(pad: Instance): Model?
	const userId = pad:GetAttribute(TrainingNetwork.OCCUPANT_ATTRIBUTE)
	if typeof(userId) ~= "number" then
		return nil
	end
	const player = Players:GetPlayerByUserId(userId)
	return player and player.Character
end

local function getBarbell(pad: Instance): Model?
	const barbell = pad.Parent and pad.Parent:FindFirstChild("Barbell")
	return if barbell and barbell:IsA("Model") then barbell else nil
end

--[[
	How far through the current rep every lifter is, from 0 with the bar on the
	chest to 1 with arms locked out. Server time keeps everyone's reps in step
	with the server's rep ticks.
]]
local function getLift(): number
	const phase = (workspace:GetServerTimeNow() % BenchCatalog.REP_INTERVAL) / BenchCatalog.REP_INTERVAL
	return (1 - math.cos(phase * 2 * math.pi)) / 2
end

local function lerp(from: number, to: number, alpha: number): number
	return from + (to - from) * alpha
end

--[[
	Sets a joint's animated offset. Avatars use Motor6D joints or, with the
	newer joint system, AnimationConstraints; both take a Transform that the
	Animator overwrites every frame before PreSimulation.
]]
local function poseJoint(character: Model, partName: string, jointName: string, rotation: CFrame)
	const part = character:FindFirstChild(partName)
	const joint = part and part:FindFirstChild(jointName)
	if not joint then
		return
	end
	if joint:IsA("Motor6D") or joint:IsA("AnimationConstraint") then
		-- Both classes have Transform; the cast only satisfies the type checker
		(joint :: Motor6D).Transform = rotation
	end
end

local function poseR15(character: Model, lift: number)
	const pitch = math.rad(lerp(BOTTOM.ShoulderPitch, TOP.ShoulderPitch, lift))
	const spread = math.rad(lerp(BOTTOM.ShoulderSpread, TOP.ShoulderSpread, lift))
	const elbow = math.rad(lerp(BOTTOM.Elbow, TOP.Elbow, lift))
	for _, side in { "Right", "Left" } do
		const sign = if side == "Right" then 1 else -1
		poseJoint(
			character,
			`{side}UpperArm`,
			`{side}Shoulder`,
			CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, 0, sign * spread)
		)
		poseJoint(character, `{side}LowerArm`, `{side}Elbow`, CFrame.Angles(elbow, 0, 0))
		poseJoint(
			character,
			`{side}UpperLeg`,
			`{side}Hip`,
			CFrame.Angles(HIP_PITCH, 0, 0) * CFrame.Angles(0, 0, sign * HIP_SPREAD)
		)
		poseJoint(character, `{side}LowerLeg`, `{side}Knee`, CFrame.Angles(KNEE_BEND, 0, 0))
	end
end

-- R6 shoulders swing about their Z axis; arms only, with no elbows to bend
local function poseR6(character: Model, lift: number)
	const angle = math.rad(lerp(60, 90, lift))
	poseJoint(character, "Torso", "Right Shoulder", CFrame.Angles(0, 0, angle))
	poseJoint(character, "Torso", "Left Shoulder", CFrame.Angles(0, 0, -angle))
end

local function poseLifters()
	const lift = getLift()
	for _, pad in CollectionService:GetTagged(BENCH_TAG) do
		const character = getOccupant(pad)
		if not character then
			continue
		end
		if character:FindFirstChild("UpperTorso") then
			poseR15(character, lift)
		else
			poseR6(character, lift)
		end
	end
end

local function getHandMidpoint(character: Model): Vector3?
	const right = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	const left = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
	if not right or not left or not right:IsA("BasePart") or not left:IsA("BasePart") then
		return nil
	end
	-- R6 arms are whole limbs; their hands sit at the far end
	const rightAt = if right.Name == "Right Arm" then (right.CFrame * CFrame.new(0, -1, 0)).Position else right.Position
	const leftAt = if left.Name == "Left Arm" then (left.CFrame * CFrame.new(0, -1, 0)).Position else left.Position
	return (rightAt + leftAt) / 2
end

local function moveBarbells()
	for _, pad in CollectionService:GetTagged(BENCH_TAG) do
		const barbell = getBarbell(pad)
		if not barbell then
			continue
		end
		const resting = restingPivots[barbell] or barbell:GetPivot()
		restingPivots[barbell] = resting

		const character = getOccupant(pad)
		const hands = character and getHandMidpoint(character)
		if hands then
			barbell:PivotTo(resting.Rotation + hands)
		elseif barbell:GetPivot() ~= resting then
			barbell:PivotTo(resting)
		end
	end
end

local function showGainPopup(gain: number, isCrit: boolean?)
	const character = Players.LocalPlayer.Character
	const root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end

	const gui = Instance.new("BillboardGui")
	gui.Size = if isCrit then UDim2.fromScale(6, 1.8) else UDim2.fromScale(4, 1.2)
	gui.StudsOffsetWorldSpace = Vector3.new(math.random() * 2 - 1, 3, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = root

	const label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Text = if isCrit
		then `CRIT! +{NumberFormat.abbreviate(gain)} Power`
		else `+{NumberFormat.abbreviate(gain)} Power`
	label.TextColor3 = if isCrit then Color3.fromRGB(255, 220, 60) else Color3.fromRGB(255, 120, 90)
	label.TextStrokeTransparency = 0.2
	label.TextScaled = true
	label.Font = Enum.Font.FredokaOne
	label.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	TweenService:Create(gui, POPUP_RISE, {
		StudsOffsetWorldSpace = gui.StudsOffsetWorldSpace + Vector3.new(0, 2.5, 0),
	}):Play()
	TweenService:Create(label, POPUP_RISE, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(POPUP_RISE.Time, function()
		gui:Destroy()
	end)
end

local Module = {}

--[[
	Whether the local player is lying on a training bench.
]]
function Module:IsTraining(): boolean
	const character = Players.LocalPlayer.Character
	return character ~= nil and character:GetAttribute("Training") == true
end

--[[
	Lies the player on the best bench their Power allows.
]]
function Module:TrainBest()
	TrainingNetwork.TrainBest:FireServer()
end

function Module:Init()
	RunService.PreSimulation:Connect(poseLifters)
	RunService.PreRender:Connect(moveBarbells)
	TrainingNetwork.Rep.OnClientEvent:Connect(showGainPopup)

	-- Jumping gets the player off their bench
	UserInputService.JumpRequest:Connect(function()
		const now = os.clock()
		if Module:IsTraining() and now - lastStopRequest > STOP_COOLDOWN then
			lastStopRequest = now
			TrainingNetwork.Stop:FireServer()
		end
	end)
end

return Module
