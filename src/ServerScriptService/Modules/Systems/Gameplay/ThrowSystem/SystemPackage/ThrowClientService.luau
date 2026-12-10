--!strict
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const TweenService = game:GetService("TweenService")
const Workspace = workspace

const Charm = require("@game/ReplicatedStorage/packages/Charm")

const BombCatalog = require("@game/ServerScriptService/Modules/Catalogs/BombCatalog")
const DataClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/DataSystem/SystemPackage/DataClientService")
const MapLayout = require("@game/ServerScriptService/Modules/Catalogs/MapLayout")
const NotificationClientService =
	require("@game/ServerScriptService/Modules/Systems/Core/NotificationSystem/SystemPackage/NotificationClientService")
const NumberFormat = require("@game/ServerScriptService/Modules/Utilities/NumberFormat")
const Signal = require("@game/ServerScriptService/Modules/Utilities/Signal")

const BombModels = require("./BombModels")
const ThrowNetwork = require("./ThrowNetwork")

type ThrowResult = ThrowNetwork.ThrowResult

const FLIGHT_MIN = 1.2
const FLIGHT_MAX = 2.8
-- How long the camera stays on the explosion before returning
const EXPLOSION_HOLD = 0.9
-- How long to wait for the server before giving up on a throw request
const REQUEST_TIMEOUT = 1.5
const LANE_SPREAD = 8
const CAMERA_OFFSET = Vector3.new(-34, 20, 10)
const CAMERA_SMOOTHING = 0.2
const AUTO_THROW_INTERVAL = 0.25
const PAD_TOLERANCE = 2
const EXPLOSION_GROW = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
const EXPLOSION_FADE = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
const LABEL_RISE = TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

const getIsThrowing, setIsThrowing = Charm.signal(false)
const getIsAutoThrowing, setIsAutoThrowing = Charm.signal(false)
const random = Random.new()

local isBlocked: (() -> boolean)? = nil
local pendingRequestTime: number? = nil

local Module = {}

-- True from a throw request until the local bomb has landed and exploded
Module.getIsThrowing = getIsThrowing
Module.getIsAutoThrowing = getIsAutoThrowing
-- Fires on the client when the local player's bomb lands: (result: ThrowResult)
Module.Landed = Signal.new() :: Signal.Signal<ThrowResult>

local function buildBomb(bomb: BombCatalog.Bomb): Model
	const model = BombModels.build(bomb)
	model.Parent = Workspace
	return model
end

local function showLandingLabel(position: Vector3, result: ThrowResult)
	const anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position

	const gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 90)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Parent = anchor

	const distanceLabel = Instance.new("TextLabel")
	distanceLabel.BackgroundTransparency = 1
	distanceLabel.Size = UDim2.fromScale(1, 0.6)
	distanceLabel.Text = NumberFormat.distance(result.Distance)
	distanceLabel.TextColor3 = Color3.new(1, 1, 1)
	distanceLabel.TextStrokeTransparency = 0
	distanceLabel.TextScaled = true
	distanceLabel.Font = Enum.Font.FredokaOne
	distanceLabel.Parent = gui

	const coinLabel = Instance.new("TextLabel")
	coinLabel.BackgroundTransparency = 1
	coinLabel.Position = UDim2.fromScale(0, 0.6)
	coinLabel.Size = UDim2.fromScale(1, 0.4)
	coinLabel.Text = `+{NumberFormat.abbreviate(result.Coins)} Coins`
	coinLabel.TextColor3 = Color3.fromRGB(255, 215, 60)
	coinLabel.TextStrokeTransparency = 0
	coinLabel.TextScaled = true
	coinLabel.Font = Enum.Font.FredokaOne
	coinLabel.Parent = gui

	anchor.Parent = Workspace
	TweenService:Create(gui, LABEL_RISE, { StudsOffsetWorldSpace = Vector3.new(0, 16, 0) }):Play()
	task.delay(LABEL_RISE.Time + 0.4, function()
		anchor:Destroy()
	end)
end

local function explode(position: Vector3, bomb: BombCatalog.Bomb)
	const explosion = Instance.new("Explosion")
	explosion.Position = position
	explosion.BlastPressure = 0
	explosion.BlastRadius = 4 * bomb.Scale
	explosion.DestroyJointRadiusPercent = 0
	explosion.ExplosionType = Enum.ExplosionType.NoCraters
	explosion.Parent = Workspace

	const fireball = Instance.new("Part")
	fireball.Shape = Enum.PartType.Ball
	fireball.Anchored = true
	fireball.CanCollide = false
	fireball.CanQuery = false
	fireball.CanTouch = false
	fireball.Material = Enum.Material.Neon
	fireball.Color = Color3.fromRGB(255, 150, 40)
	fireball.Size = Vector3.one
	fireball.Position = position
	fireball.Parent = Workspace

	const finalSize = 6 + 5 * bomb.Scale
	TweenService:Create(fireball, EXPLOSION_GROW, {
		Size = Vector3.one * finalSize,
		Color = Color3.fromRGB(255, 90, 30),
	}):Play()
	TweenService:Create(fireball, EXPLOSION_FADE, { Transparency = 1 }):Play()

	-- The biggest bombs add a shockwave ring
	if bomb.Index >= 10 then
		const ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.Material = Enum.Material.Neon
		ring.Color = Color3.fromRGB(255, 230, 180)
		ring.Transparency = 0.3
		ring.Size = Vector3.new(0.4, 2, 2)
		ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Parent = Workspace
		const ringSize = finalSize * 3
		TweenService:Create(ring, EXPLOSION_FADE, {
			Size = Vector3.new(0.4, ringSize, ringSize),
			Transparency = 1,
		}):Play()
		task.delay(EXPLOSION_FADE.Time, function()
			ring:Destroy()
		end)
	end

	task.delay(EXPLOSION_FADE.Time, function()
		fireball:Destroy()
	end)
end

local function playThrow(thrower: Player, result: ThrowResult)
	const isLocal = thrower == Players.LocalPlayer
	const character = thrower.Character
	const root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		if isLocal then
			Module.Landed:Fire(result)
			setIsThrowing(false)
		end
		return
	end

	const bomb = BombCatalog.get(result.Bomb)
	const start = root.Position + Vector3.new(0, 2.5, 0)
	const landing = Vector3.new(MapLayout.landingX(result.Distance), 0.5, random:NextNumber(-LANE_SPREAD, LANE_SPREAD))
	const travel = landing.X - start.X
	const share = math.clamp(travel / MapLayout.trackLength(), 0, 1)
	const flightTime = FLIGHT_MIN + (FLIGHT_MAX - FLIGHT_MIN) * math.sqrt(share)
	const arcHeight = math.clamp(15 + travel * 0.08, 15, 260)

	const model = buildBomb(bomb)
	const isAimed = BombModels.isAimed(bomb)
	const camera = Workspace.CurrentCamera
	if isLocal and camera then
		camera.CameraType = Enum.CameraType.Scriptable
	end

	const startTime = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		const alpha = math.min((os.clock() - startTime) / flightTime, 1)
		const position = start:Lerp(landing, alpha) + Vector3.new(0, arcHeight * 4 * alpha * (1 - alpha), 0)
		if isAimed then
			-- Velocity of the arc; the model's nose is its +X axis
			const direction = (landing - start) + Vector3.new(0, arcHeight * 4 * (1 - 2 * alpha), 0)
			model:PivotTo(
				CFrame.lookAt(position, position + direction)
					* CFrame.Angles(0, math.pi / 2, 0)
					* CFrame.Angles(alpha * 8, 0, 0)
			)
		else
			model:PivotTo(CFrame.new(position) * CFrame.Angles(alpha * 12, alpha * 7, 0))
		end

		if isLocal and camera then
			const target = CFrame.lookAt(position + CAMERA_OFFSET, position)
			camera.CFrame = camera.CFrame:Lerp(target, CAMERA_SMOOTHING)
		end

		if alpha >= 1 then
			connection:Disconnect()
			model:Destroy()
			explode(landing, bomb)
			if isLocal then
				showLandingLabel(landing, result)
				Module.Landed:Fire(result)
				task.delay(EXPLOSION_HOLD, function()
					if camera then
						camera.CameraType = Enum.CameraType.Custom
					end
					setIsThrowing(false)
				end)
			end
		end
	end)
end

function Module:IsOnLaunchPad(): boolean
	const character = Players.LocalPlayer.Character
	const root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	const offset = root.Position - MapLayout.LAUNCH_PAD_CENTER
	return Vector2.new(offset.X, offset.Z).Magnitude <= MapLayout.LAUNCH_RADIUS + PAD_TOLERANCE
end

--[[
	Whether the local player can throw right now, and if not, why.
]]
function Module:CanThrow(): (boolean, string?)
	if not DataClientService.getData() then
		return false, "Loading your data"
	end
	if getIsThrowing() then
		return false, nil
	end
	if isBlocked and isBlocked() then
		return false, nil
	end
	if not Module:IsOnLaunchPad() then
		return false, "Stand on the launch pad to throw"
	end
	return true, nil
end

function Module:RequestThrow()
	const canThrow, reason = Module:CanThrow()
	if not canThrow then
		if reason then
			NotificationClientService:Show(reason, "Error")
		end
		return
	end

	setIsThrowing(true)
	const requestTime = os.clock()
	pendingRequestTime = requestTime
	ThrowNetwork.Throw:FireServer()

	task.delay(REQUEST_TIMEOUT, function()
		if pendingRequestTime == requestTime then
			pendingRequestTime = nil
			setIsThrowing(false)
		end
	end)
end

--[[
	Lets another system hold back throws, such as while an egg is hatching.
]]
function Module:SetThrowBlocker(blocker: () -> boolean)
	isBlocked = blocker
end

function Module:SetAutoThrow(isEnabled: boolean)
	setIsAutoThrowing(isEnabled)
end

function Module:BuyNextBomb()
	ThrowNetwork.BuyBomb:FireServer()
end

function Module:Init()
	ThrowNetwork.Thrown.OnClientEvent:Connect(function(thrower: Player, result: ThrowResult)
		if thrower == Players.LocalPlayer then
			pendingRequestTime = nil
		end
		playThrow(thrower, result)
	end)
end

function Module:Start()
	task.spawn(function()
		while true do
			task.wait(AUTO_THROW_INTERVAL)
			if getIsAutoThrowing() and Module:CanThrow() then
				Module:RequestThrow()
			end
		end
	end)
end

return Module
