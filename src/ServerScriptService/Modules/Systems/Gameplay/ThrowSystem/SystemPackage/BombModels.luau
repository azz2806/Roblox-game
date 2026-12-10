--!strict
const BombCatalog = require("@game/ServerScriptService/Modules/Catalogs/BombCatalog")

-- Turns a cylinder's length axis (X) upright
const UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)
const DARK = Color3.fromRGB(45, 45, 52)
const METAL = Color3.fromRGB(150, 152, 160)
const FUSE = Color3.fromRGB(190, 160, 110)
const SPARK = Color3.fromRGB(255, 220, 90)
const TAPE = Color3.fromRGB(30, 30, 34)
const PAPER = Color3.fromRGB(245, 240, 225)

-- Long bombs fly nose first; the rest tumble
const AIMED_SHAPES: { [BombCatalog.BombShape]: boolean } = {
	Shell = true,
	Missile = true,
	Aerial = true,
	Fat = true,
}

type Builder = {
	Model: Model,
	Scale: number,
}

local function add(
	builder: Builder,
	shape: Enum.PartType,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	const part = Instance.new("Part")
	part.Shape = shape
	part.Size = size * builder.Scale
	part.CFrame = cframe.Rotation + cframe.Position * builder.Scale
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = builder.Model
	return part
end

local function ball(builder: Builder, diameter: number, at: Vector3, color: Color3, material: Enum.Material?): Part
	return add(builder, Enum.PartType.Ball, Vector3.one * diameter, CFrame.new(at), color, material)
end

local function block(builder: Builder, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): Part
	return add(builder, Enum.PartType.Block, size, cframe, color, material)
end

-- A cylinder lying along X, centered on at
local function rod(
	builder: Builder,
	length: number,
	diameter: number,
	at: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	return add(
		builder,
		Enum.PartType.Cylinder,
		Vector3.new(length, diameter, diameter),
		CFrame.new(at),
		color,
		material
	)
end

-- An upright cylinder, centered on at
local function post(
	builder: Builder,
	height: number,
	diameter: number,
	at: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	return add(
		builder,
		Enum.PartType.Cylinder,
		Vector3.new(height, diameter, diameter),
		CFrame.new(at) * UPRIGHT,
		color,
		material
	)
end

--[[
	An ellipsoid: a block part drawn with a sphere mesh, which stretches to the
	part's size where a Ball part would stay round.
]]
local function ellipsoid(builder: Builder, size: Vector3, at: Vector3, color: Color3): Part
	const part = block(builder, size, CFrame.new(at), color)
	const mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

local function fuse(builder: Builder, base: Vector3)
	post(builder, 0.5, 0.12, base + Vector3.new(0, 0.25, 0), FUSE)
	const spark = ball(builder, 0.32, base + Vector3.new(0, 0.55, 0), SPARK, Enum.Material.Neon)
	const fire = Instance.new("Fire")
	fire.Size = 1.6 * builder.Scale
	fire.Heat = 0
	fire.Parent = spark
end

-- Stacked discs that narrow toward the nose, pointing along +X
local function nose(builder: Builder, baseX: number, length: number, diameter: number, color: Color3)
	const steps = 4
	for step = 0, steps - 1 do
		const width = diameter * (1 - step / steps)
		rod(
			builder,
			length / steps,
			math.max(width, 0.15),
			Vector3.new(baseX + (step + 0.5) * length / steps, 0, 0),
			color
		)
	end
end

-- Four flat fins around the tail, at x
local function fins(builder: Builder, x: number, span: number, length: number, color: Color3)
	for index = 0, 3 do
		const angle = index * math.pi / 2
		block(builder, Vector3.new(length, span, 0.08), CFrame.Angles(angle, 0, 0) * CFrame.new(x, span / 2, 0), color)
	end
end

const SHAPES: { [BombCatalog.BombShape]: (Builder, BombCatalog.Bomb) -> () } = {
	Firecracker = function(builder, bomb)
		post(builder, 1.6, 0.6, Vector3.zero, bomb.Color)
		for _, y in { -0.72, 0.72 } do
			post(builder, 0.16, 0.64, Vector3.new(0, y, 0), PAPER)
		end
		fuse(builder, Vector3.new(0, 0.8, 0))
	end,

	Round = function(builder, bomb)
		ball(builder, 1.6, Vector3.zero, bomb.Color)
		post(builder, 0.35, 0.55, Vector3.new(0, 0.85, 0), DARK, Enum.Material.Metal)
		-- Cartoon shine
		ball(builder, 0.35, Vector3.new(-0.38, 0.42, -0.42), Color3.new(1, 1, 1)).Transparency = 0.35
		fuse(builder, Vector3.new(0, 1, 0))
	end,

	Stick = function(builder, bomb)
		post(builder, 2.2, 0.55, Vector3.zero, bomb.Color)
		post(builder, 0.6, 0.57, Vector3.zero, PAPER)
		fuse(builder, Vector3.new(0, 1.1, 0))
	end,

	Bundle = function(builder, bomb)
		for index = 0, 2 do
			const angle = index * 2 * math.pi / 3
			post(builder, 2.2, 0.55, Vector3.new(math.cos(angle) * 0.36, 0, math.sin(angle) * 0.36), bomb.Color)
		end
		for _, y in { -0.6, 0.6 } do
			post(builder, 0.22, 1.3, Vector3.new(0, y, 0), TAPE)
		end
		fuse(builder, Vector3.new(0, 1.1, 0))
	end,

	Pipe = function(builder, bomb)
		rod(builder, 2, 0.7, Vector3.zero, bomb.Color, Enum.Material.Metal)
		for _, x in { -1, 1 } do
			rod(builder, 0.26, 0.86, Vector3.new(x, 0, 0), DARK, Enum.Material.Metal)
		end
		fuse(builder, Vector3.new(0, 0.35, 0))
	end,

	Grenade = function(builder, bomb)
		ellipsoid(builder, Vector3.new(1.3, 1.6, 1.3), Vector3.zero, bomb.Color)
		-- Grooves across the body
		for _, y in { -0.35, 0, 0.35 } do
			post(builder, 0.06, 1.28, Vector3.new(0, y, 0), bomb.Color:Lerp(Color3.new(0, 0, 0), 0.35))
		end
		post(builder, 0.35, 0.5, Vector3.new(0, 0.85, 0), METAL, Enum.Material.Metal)
		block(
			builder,
			Vector3.new(0.16, 1.1, 0.3),
			CFrame.new(0.42, 0.45, 0) * CFrame.Angles(0, 0, -0.25),
			METAL,
			Enum.Material.Metal
		)
		rod(builder, 0.06, 0.45, Vector3.new(-0.36, 0.95, 0), Color3.fromRGB(230, 200, 80), Enum.Material.Metal)
	end,

	Brick = function(builder, bomb)
		block(builder, Vector3.new(1.8, 0.6, 1.1), CFrame.identity, bomb.Color)
		for _, x in { -0.55, 0.55 } do
			block(builder, Vector3.new(0.2, 0.64, 1.14), CFrame.new(x, 0, 0), TAPE)
		end
		block(builder, Vector3.new(0.6, 0.25, 0.45), CFrame.new(0, 0.42, 0), DARK)
		ball(builder, 0.18, Vector3.new(0.15, 0.58, 0), Color3.fromRGB(255, 40, 40), Enum.Material.Neon)
		for index, color in { Color3.fromRGB(220, 40, 40), Color3.fromRGB(40, 90, 230) } do
			block(builder, Vector3.new(0.9, 0.06, 0.06), CFrame.new(-0.6, 0.34, -0.25 + index * 0.16), color)
		end
	end,

	Mine = function(builder, bomb)
		post(builder, 0.45, 1.8, Vector3.zero, bomb.Color, Enum.Material.Metal)
		post(builder, 0.12, 1.86, Vector3.new(0, -0.1, 0), DARK, Enum.Material.Metal)
		post(builder, 0.2, 0.6, Vector3.new(0, 0.3, 0), METAL, Enum.Material.Metal)
		for index = 0, 2 do
			const angle = index * 2 * math.pi / 3
			post(builder, 0.3, 0.1, Vector3.new(math.cos(angle) * 0.2, 0.5, math.sin(angle) * 0.2), METAL)
		end
	end,

	Shell = function(builder, bomb)
		rod(builder, 1.4, 0.75, Vector3.zero, bomb.Color, Enum.Material.Metal)
		rod(builder, 0.18, 0.79, Vector3.new(0.45, 0, 0), Color3.fromRGB(200, 120, 60), Enum.Material.Metal)
		nose(builder, 0.7, 0.8, 0.75, bomb.Color)
		rod(builder, 0.6, 0.3, Vector3.new(-1, 0, 0), DARK, Enum.Material.Metal)
		fins(builder, -1.15, 0.45, 0.35, DARK)
	end,

	Missile = function(builder, bomb)
		rod(builder, 2.8, 0.6, Vector3.zero, bomb.Color, Enum.Material.Metal)
		nose(builder, 1.4, 0.9, 0.6, Color3.fromRGB(220, 50, 50))
		rod(builder, 0.2, 0.62, Vector3.new(0.6, 0, 0), Color3.fromRGB(220, 50, 50))
		fins(builder, -1.15, 0.6, 0.6, Color3.fromRGB(220, 50, 50))
		const exhaust =
			rod(builder, 0.12, 0.45, Vector3.new(-1.45, 0, 0), Color3.fromRGB(255, 150, 40), Enum.Material.Neon)
		const fire = Instance.new("Fire")
		fire.Size = 2 * builder.Scale
		fire.Heat = 0
		fire.Parent = exhaust
	end,

	Aerial = function(builder, bomb)
		rod(builder, 2.2, 1.1, Vector3.zero, bomb.Color, Enum.Material.Metal)
		ellipsoid(builder, Vector3.new(1.1, 1.1, 1.1), Vector3.new(1.1, 0, 0), bomb.Color)
		rod(builder, 0.8, 0.6, Vector3.new(-1.45, 0, 0), bomb.Color, Enum.Material.Metal)
		for _, x in { 0.5, -0.5 } do
			rod(builder, 0.14, 1.14, Vector3.new(x, 0, 0), Color3.fromRGB(255, 205, 60))
		end
		fins(builder, -1.6, 0.75, 0.7, DARK)
	end,

	Fat = function(builder, bomb)
		ellipsoid(builder, Vector3.new(2.4, 1.7, 1.7), Vector3.zero, bomb.Color)
		rod(builder, 0.7, 0.8, Vector3.new(-1.3, 0, 0), DARK, Enum.Material.Metal)
		-- Box tail
		for index = 0, 3 do
			const angle = index * math.pi / 2
			block(
				builder,
				Vector3.new(0.6, 1.6, 0.08),
				CFrame.Angles(angle, 0, 0) * CFrame.new(-1.7, 0, 0.8),
				DARK,
				Enum.Material.Metal
			)
		end
	end,
}

local Module = {}

--[[
	Builds a bomb at the origin, its nose (where it has one) along +X. Every
	part is anchored and skips collision, touch and queries.
]]
function Module.build(bomb: BombCatalog.Bomb): Model
	const model = Instance.new("Model")
	model.Name = bomb.Name
	const builder: Builder = {
		Model = model,
		Scale = bomb.Scale,
	}
	SHAPES[bomb.Shape](builder, bomb)

	if bomb.IsGlowing then
		const core = ball(builder, 0.5, Vector3.zero, bomb.Color, Enum.Material.Neon)
		core.Transparency = 1
		const light = Instance.new("PointLight")
		light.Color = bomb.Color
		light.Range = 14 * bomb.Scale
		light.Brightness = 2
		light.Parent = core
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") and part.Material == Enum.Material.Metal and part.Color == bomb.Color then
				part.Material = Enum.Material.Neon
			end
		end
	end

	model.WorldPivot = CFrame.identity
	return model
end

--[[
	Whether the bomb should point along its flight path instead of tumbling.
]]
function Module.isAimed(bomb: BombCatalog.Bomb): boolean
	return AIMED_SHAPES[bomb.Shape] == true
end

return Module
