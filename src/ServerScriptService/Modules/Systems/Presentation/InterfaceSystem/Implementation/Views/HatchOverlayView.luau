--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const ModelPreview = require("@game/ServerScriptService/Modules/Components/ModelPreview")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create
const cleanup = Vide.cleanup
const derive = Vide.derive
const effect = Vide.effect
const indexes = Vide.indexes
const read = Vide.read

export type HatchReveal = {
	EggName: string,
	EggColor: Color3,
	PetName: string,
	-- Builds the pet model; called once per reveal
	BuildPet: () -> Model,
	RarityName: string,
	RarityColor: Color3,
	-- 1 (Common) to 10 (Big Bang); sets how dramatic the hatch is
	RarityOrder: number,
	ModifierName: string?,
	ModifierColor: Color3?,
	BoostText: string,
	-- Shown under the pet when it was not kept, such as "Auto deleted"
	Note: string?,
}

export type HatchOverlayProps = {
	Hatch: () -> HatchReveal?,
	-- Seconds into the hatch, already sped up by any fast hatch pass
	Elapsed: () -> number,
	ReducedMotion: (boolean | () -> boolean)?,
	OnSkip: () -> (),
}

const PET_SIZE = 170
-- The pet model fills this much of the glowing disc behind it
const PET_PREVIEW_SCALE = 1.25
const RAY_COUNT = 12
const SPARK_COUNT = 40
const FLASH_SECONDS = 0.35
const POP_SECONDS = 0.4
const TEXT_FADE_SECONDS = 0.25
const GOLDEN_ANGLE = math.pi * (3 - math.sqrt(5))
const RAYS_FROM_ORDER = 4
-- The egg scene, in UI units and studs
const EGG_VIEW_SIZE = 300
const EGG_WIDTH = 3
const EGG_STRETCH = 1.3
const EGG_HALF_HEIGHT = EGG_WIDTH * EGG_STRETCH / 2
const CAMERA_DISTANCE = 9.5
const DROP_SECONDS = 0.45
const DROP_HEIGHT = 7
-- Spots on the shell, as directions from its center
const SPOTS = {
	Vector3.new(-0.5, 0.55, 0.65),
	Vector3.new(0.55, 0.1, 0.8),
	Vector3.new(-0.2, -0.35, 0.9),
	Vector3.new(0.75, 0.6, -0.1),
	Vector3.new(-0.85, -0.1, -0.3),
	Vector3.new(0.1, 0.5, -0.85),
}
const GLOW_RINGS = 4
const SHARD_COUNT = 14
const SHARD_SECONDS = 1.1
-- UI units per second squared pulling shards down
const SHARD_GRAVITY = 1400
const SPARKS_FROM_ORDER = 3

local Module = {}

--[[
	How long the egg shakes before it opens, in seconds at normal speed.
]]
function Module.shakeSeconds(order: number): number
	return 0.6 + order * 0.4
end

--[[
	The whole hatch, shaking and reveal, in seconds at normal speed.
]]
function Module.totalSeconds(order: number): number
	return Module.shakeSeconds(order) + 1 + order * 0.15
end

local function easeOut(alpha: number): number
	const clamped = math.clamp(alpha, 0, 1)
	return 1 - (1 - clamped) ^ 3
end

-- Overshoots a little past 1 before settling, for a pop
local function easeOutBack(alpha: number): number
	const clamped = math.clamp(alpha, 0, 1)
	const overshoot = 2.2
	return 1 + (overshoot + 1) * (clamped - 1) ^ 3 + overshoot * (clamped - 1) ^ 2
end

-- Lands with two small bounces
local function easeOutBounce(alpha: number): number
	const x = math.clamp(alpha, 0, 1)
	if x < 0.6 then
		return (x / 0.6) ^ 2
	elseif x < 0.85 then
		const dip = (x - 0.725) / 0.125
		return 1 - 0.12 * (1 - dip * dip)
	end
	const dip = (x - 0.925) / 0.075
	return 1 - 0.03 * (1 - dip * dip)
end

local function spotPart(parent: Instance, direction: Vector3)
	const unit = direction.Unit
	const surface = Vector3.new(unit.X * EGG_WIDTH / 2, unit.Y * EGG_HALF_HEIGHT, unit.Z * EGG_WIDTH / 2)
	const spot = Instance.new("Part")
	spot.Name = "Spot"
	spot.Anchored = true
	spot.Shape = Enum.PartType.Cylinder
	spot.Size = Vector3.new(0.12, 0.9, 0.9)
	spot.Material = Enum.Material.SmoothPlastic
	spot.Color = Color3.new(1, 1, 1)
	-- A cylinder's round faces point along its X axis
	spot.CFrame = CFrame.lookAt(surface * 0.97, surface * 2) * CFrame.Angles(0, math.rad(90), 0)
	spot.Parent = parent
end

--[[
	A plain spotted egg, its pivot at the bottom so it rocks on its base.
]]
local function buildEgg(): (Model, Part)
	const model = Instance.new("Model")
	model.Name = "Egg"
	const shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Anchored = true
	shell.Shape = Enum.PartType.Ball
	shell.Size = Vector3.one * EGG_WIDTH
	shell.Material = Enum.Material.SmoothPlastic
	shell.CFrame = CFrame.new()
	const mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, EGG_STRETCH, 1)
	mesh.Parent = shell
	shell.Parent = model
	for _, direction in SPOTS do
		spotPart(model, direction)
	end
	model.WorldPivot = CFrame.new(0, -EGG_HALF_HEIGHT, 0)
	return model, shell
end

function Module.view(props: HatchOverlayProps): TextButton
	const hatch = derive(props.Hatch)

	-- Keyed by pet and modifier, so the model is built again only for a new pet
	const previewKeys = derive(function(): { [string]: HatchReveal }
		const current = hatch()
		if not current then
			return {}
		end
		return { [`{current.PetName}:{current.ModifierName or ""}`] = current }
	end)

	local function order(): number
		const current = hatch()
		return if current then current.RarityOrder else 1
	end

	local function isReduced(): boolean
		return read(props.ReducedMotion) == true
	end

	-- Seconds since the egg opened; negative while it still shakes
	local function sinceOpen(): number
		return props.Elapsed() - Module.shakeSeconds(order())
	end

	local function revealAlpha(): number
		return easeOut(sinceOpen() / TEXT_FADE_SECONDS)
	end

	local function textTransparency(): number
		return 1 - revealAlpha()
	end

	const rays = {}
	for index = 1, RAY_COUNT do
		table.insert(
			rays,
			create("Frame")({
				Name = "Ray",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(1400, 26),
				BackgroundColor3 = function()
					const current = hatch()
					return if current then current.RarityColor else Theme.Text
				end,
				BackgroundTransparency = function()
					return 1 - 0.35 * revealAlpha()
				end,
				Rotation = function()
					const spin = if isReduced() then 0 else props.Elapsed() * (6 + order() * 2)
					return (index - 1) * (180 / RAY_COUNT) + spin
				end,

				create("UIGradient")({
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.5, 0),
						NumberSequenceKeypoint.new(1, 1),
					}),
				}),
			})
		)
	end

	const sparks = {}
	for index = 1, SPARK_COUNT do
		const angle = index * GOLDEN_ANGLE
		const direction = Vector2.new(math.cos(angle), math.sin(angle))
		const speed = 260 + (index % 7) * 60
		table.insert(
			sparks,
			create("Frame")({
				Name = "Spark",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(12, 12),
				Rotation = 45,
				Position = function()
					const travel = math.max(0, sinceOpen()) * speed
					return UDim2.new(0.5, direction.X * travel, 0.5, direction.Y * travel)
				end,
				BackgroundColor3 = function()
					const current = hatch()
					if not current then
						return Theme.Text
					end
					return if index % 3 == 0 then Theme.Text else current.RarityColor
				end,
				BackgroundTransparency = function()
					const since = sinceOpen()
					if since < 0 then
						return 1
					end
					return math.clamp(since / 1.2, 0, 1)
				end,
				Visible = function()
					return not isReduced() and order() >= SPARKS_FROM_ORDER and index <= order() * 4
				end,
			})
		)
	end

	-- 0 to 1 over the shaking, after the egg has landed
	local function wobbleProgress(): number
		const shake = Module.shakeSeconds(order())
		return math.clamp((props.Elapsed() - DROP_SECONDS) / (shake - DROP_SECONDS), 0, 1)
	end

	-- How far the shell has turned toward the rarity color
	local function glowAmount(): number
		return math.max(0, wobbleProgress() - 0.45) / 0.55 * math.min(1, 0.4 + order() / 8)
	end

	local function eggColor(): Color3
		const current = hatch()
		if not current then
			return Theme.Text
		end
		return current.EggColor:Lerp(current.RarityColor, glowAmount())
	end

	local function eggViewport(): ViewportFrame
		const camera = Instance.new("Camera")
		camera.FieldOfView = 40
		camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.6, CAMERA_DISTANCE), Vector3.new(0, 0, 0))
		cleanup(camera)

		const model, shell = buildEgg()
		cleanup(model)

		effect(function()
			const elapsed = props.Elapsed()
			shell.Color = eggColor()
			if isReduced() then
				model:PivotTo(CFrame.new(0, -EGG_HALF_HEIGHT, 0))
				return
			end

			const progress = wobbleProgress()
			const drop = DROP_HEIGHT * (1 - easeOutBounce(elapsed / DROP_SECONDS))
			-- Rocks come in bursts that get closer together and wilder,
			-- shaking without a break at the very end
			const burstRate = 0.9 + progress * 2.6
			const burst = if progress > 0.85 then 1 else math.max(0, math.sin(elapsed * burstRate * math.pi * 2))
			const amplitude = math.rad(4 + order() * 1.6) * progress ^ 0.7 * burst
			const roll = math.sin(elapsed * (13 + order() * 1.2)) * amplitude
			const tilt = math.sin(elapsed * 7.3) * amplitude * 0.4
			-- Swells just before it bursts
			const swell = 1 + 0.14 * math.max(0, progress - 0.9) / 0.1
			model:PivotTo(
				CFrame.new(0, -EGG_HALF_HEIGHT + drop, 0)
					* CFrame.Angles(tilt, elapsed * 0.8, 0)
					* CFrame.Angles(0, 0, roll)
			)
			model:ScaleTo(swell)
		end)

		return create("ViewportFrame")({
			Name = "Egg",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			CurrentCamera = camera,
			Ambient = Color3.fromRGB(170, 170, 185),
			LightColor = Color3.new(1, 1, 1),
			LightDirection = Vector3.new(-0.6, -1, -0.8),

			model,
		}) :: ViewportFrame
	end

	const glowRings = {}
	for ring = 1, GLOW_RINGS do
		table.insert(
			glowRings,
			create("Frame")({
				Name = "Ring",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = function()
					const pulse = if isReduced() then 0 else math.sin(props.Elapsed() * 8) * 0.04
					const scale = (0.35 + ring * 0.17) * (0.7 + 0.5 * glowAmount() + pulse)
					return UDim2.fromScale(scale, scale)
				end,
				BackgroundColor3 = function()
					const current = hatch()
					return if current then current.RarityColor else Theme.Text
				end,
				BackgroundTransparency = function()
					return 1 - glowAmount() * (0.55 - ring * 0.11)
				end,

				create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			})
		)
	end

	const shards = {}
	for index = 1, SHARD_COUNT do
		const angle = index * GOLDEN_ANGLE
		const direction = Vector2.new(math.cos(angle), math.sin(angle) - 0.6).Unit
		const speed = 380 + (index % 5) * 90
		const spin = (index % 2 * 2 - 1) * (240 + index * 25)
		table.insert(
			shards,
			create("Frame")({
				Name = "Shard",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(18 + index % 4 * 6, 26 + index % 3 * 8),
				Position = function()
					const since = math.max(0, sinceOpen())
					const x = direction.X * speed * since
					const y = direction.Y * speed * since + SHARD_GRAVITY * since * since / 2
					return UDim2.new(0.5, x, 0.48, y)
				end,
				Rotation = function()
					return index * 37 + math.max(0, sinceOpen()) * spin
				end,
				BackgroundColor3 = function()
					const current = hatch()
					if not current then
						return Theme.Text
					end
					return if index % 4 == 0 then Theme.Text else current.EggColor
				end,
				BackgroundTransparency = function()
					return math.clamp((sinceOpen() / SHARD_SECONDS - 0.5) * 2, 0, 1)
				end,

				create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
				create("UIStroke")({
					Color = Theme.Outline,
					Thickness = 2,
					Transparency = function()
						return math.clamp((sinceOpen() / SHARD_SECONDS - 0.5) * 2, 0, 1)
					end,
				}),
			})
		)
	end

	return create("TextButton")({
		Name = "HatchOverlay",
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = function()
			const dim = 0.3 + order() * 0.05
			return 1 - dim * math.clamp(props.Elapsed() / 0.25, 0, 1)
		end,
		Visible = function()
			return hatch() ~= nil
		end,
		Activated = props.OnSkip,

		create("Frame")({
			Name = "Rays",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = function()
				return order() >= RAYS_FROM_ORDER and sinceOpen() >= 0
			end,
			rays,
		}),

		create("TextLabel")({
			Name = "Title",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.14),
			Size = UDim2.fromOffset(600, 44),
			Font = Theme.Font,
			Text = function()
				const current = hatch()
				return if current then `Hatching a {current.EggName} egg...` else ""
			end,
			TextColor3 = Theme.Text,
			TextSize = 32,
			TextTransparency = function()
				return if sinceOpen() < 0 then 0 else revealAlpha()
			end,

			create("UIStroke")({
				Color = Theme.Outline,
				Thickness = 3,
				Transparency = function()
					return if sinceOpen() < 0 then 0 else revealAlpha()
				end,
			}),
		}),

		create("Frame")({
			Name = "Glow",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.48),
			Size = UDim2.fromOffset(EGG_VIEW_SIZE, EGG_VIEW_SIZE),
			Visible = function()
				return sinceOpen() < 0
			end,

			glowRings,
		}),

		create("Frame")({
			Name = "EggView",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.48),
			Size = UDim2.fromOffset(EGG_VIEW_SIZE, EGG_VIEW_SIZE),
			Visible = function()
				return sinceOpen() < 0
			end,

			indexes(previewKeys, function()
				return eggViewport()
			end),
		}),

		create("Frame")({
			Name = "Shards",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = function()
				const since = sinceOpen()
				return not isReduced() and since >= 0 and since < SHARD_SECONDS
			end,

			shards,
		}),

		create("Frame")({
			Name = "Sparks",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			sparks,
		}),

		create("Frame")({
			Name = "Pet",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = function()
				const since = sinceOpen()
				if isReduced() or since < POP_SECONDS then
					return UDim2.fromScale(0.5, 0.42)
				end
				-- Bobs gently once it has popped out
				return UDim2.new(0.5, 0, 0.42, math.sin((since - POP_SECONDS) * 3) * 6)
			end,
			Size = function()
				const pop = if isReduced() then 1 else 0.15 + 0.85 * easeOutBack(sinceOpen() / POP_SECONDS)
				return UDim2.fromOffset(PET_SIZE * pop, PET_SIZE * pop)
			end,
			BackgroundColor3 = function()
				const current = hatch()
				return if current then current.RarityColor else Theme.Text
			end,
			BackgroundTransparency = 0.55,
			Visible = function()
				return sinceOpen() >= 0
			end,

			create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			create("UIStroke")({
				Color = function()
					const current = hatch()
					return if current then current.RarityColor else Theme.Outline
				end,
				Thickness = 6,
			}),
			indexes(previewKeys, function(reveal)
				return ModelPreview({
					Build = reveal().BuildPet,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(PET_PREVIEW_SCALE, PET_PREVIEW_SCALE),
				})
			end),
		}),

		create("Frame")({
			Name = "Details",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.42, PET_SIZE / 2 + 16),
			Size = UDim2.fromOffset(600, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Visible = function()
				return sinceOpen() >= 0
			end,

			create("UIListLayout")({
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, 2),
			}),
			create("TextLabel")({
				Name = "Rarity",
				LayoutOrder = 1,
				BackgroundTransparency = 1,
				Size = function()
					return UDim2.fromOffset(600, 30 + order() * 3)
				end,
				Font = Theme.Font,
				Text = function()
					const current = hatch()
					if not current then
						return ""
					end
					return if current.ModifierName
						then `{current.ModifierName} {current.RarityName}!`
						else `{current.RarityName}!`
				end,
				TextColor3 = function()
					const current = hatch()
					return if current then current.RarityColor else Theme.Text
				end,
				TextSize = function()
					return 28 + order() * 3
				end,
				TextTransparency = textTransparency,

				create("UIStroke")({ Color = Theme.Outline, Thickness = 3, Transparency = textTransparency }),
			}),
			create("TextLabel")({
				Name = "PetName",
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(600, 40),
				Font = Theme.Font,
				Text = function()
					const current = hatch()
					return if current then current.PetName else ""
				end,
				TextColor3 = Theme.Text,
				TextSize = 36,
				TextTransparency = textTransparency,

				create("UIStroke")({ Color = Theme.Outline, Thickness = 3, Transparency = textTransparency }),
			}),
			create("TextLabel")({
				Name = "Boost",
				LayoutOrder = 3,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(600, 26),
				Font = Theme.Font,
				Text = function()
					const current = hatch()
					return if current then current.BoostText else ""
				end,
				TextColor3 = Theme.Power,
				TextSize = 22,
				TextTransparency = textTransparency,

				create("UIStroke")({ Color = Theme.Outline, Thickness = 2, Transparency = textTransparency }),
			}),
			create("TextLabel")({
				Name = "Note",
				LayoutOrder = 4,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(600, 26),
				Font = Theme.Font,
				Text = function()
					const current = hatch()
					return if current and current.Note then current.Note else ""
				end,
				TextColor3 = Theme.Danger,
				TextSize = 22,
				TextTransparency = textTransparency,
				Visible = function()
					const current = hatch()
					return current ~= nil and current.Note ~= nil
				end,

				create("UIStroke")({ Color = Theme.Outline, Thickness = 2, Transparency = textTransparency }),
			}),
		}),

		create("Frame")({
			Name = "Flash",
			BackgroundColor3 = Color3.new(1, 1, 1),
			Size = UDim2.fromScale(1, 1),
			ZIndex = 5,
			BackgroundTransparency = function()
				const since = sinceOpen()
				if isReduced() or since < 0 then
					return 1
				end
				const peak = math.min(0.95, 0.2 + order() * 0.08)
				return 1 - peak * math.max(0, 1 - since / FLASH_SECONDS)
			end,
		}),

		create("TextLabel")({
			Name = "SkipHint",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0.14, 46),
			Size = UDim2.fromOffset(300, 24),
			Font = Theme.Font,
			Text = "Tap to skip",
			TextColor3 = Theme.MutedText,
			TextSize = 18,
		}),
	}) :: TextButton
end

return Module
