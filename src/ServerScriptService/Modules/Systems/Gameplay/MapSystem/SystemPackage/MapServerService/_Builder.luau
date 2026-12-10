--!strict
-- Turns a cylinder's length axis (X) upright
const UPRIGHT = CFrame.Angles(0, 0, math.pi / 2)

export type Options = {
	Material: Enum.Material?,
	Transparency: number?,
	CanCollide: boolean?,
	Name: string?,
}

local Module = {}

--[[
	Creates an anchored part. Scenery skips touch and query work by default;
	pass CanCollide = true for parts players walk on.
]]
function Module.part(
	parent: Instance,
	shape: Enum.PartType,
	cframe: CFrame,
	size: Vector3,
	color: Color3,
	options: Options?
): Part
	const part = Instance.new("Part")
	part.Name = if options and options.Name then options.Name else "Part"
	part.Shape = shape
	part.Anchored = true
	part.CFrame = cframe
	part.Size = size
	part.Color = color
	part.Material = if options and options.Material then options.Material else Enum.Material.SmoothPlastic
	part.Transparency = if options and options.Transparency then options.Transparency else 0
	part.CanCollide = if options and options.CanCollide ~= nil then options.CanCollide else false
	part.CanTouch = false
	part.CanQuery = part.CanCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

function Module.block(parent: Instance, cframe: CFrame, size: Vector3, color: Color3, options: Options?): Part
	return Module.part(parent, Enum.PartType.Block, cframe, size, color, options)
end

function Module.ball(parent: Instance, center: Vector3, diameter: number, color: Color3, options: Options?): Part
	return Module.part(parent, Enum.PartType.Ball, CFrame.new(center), Vector3.one * diameter, color, options)
end

--[[
	An upright cylinder standing on base.
]]
function Module.column(
	parent: Instance,
	base: Vector3,
	radius: number,
	height: number,
	color: Color3,
	options: Options?
): Part
	return Module.part(
		parent,
		Enum.PartType.Cylinder,
		CFrame.new(base + Vector3.new(0, height / 2, 0)) * UPRIGHT,
		Vector3.new(height, radius * 2, radius * 2),
		color,
		options
	)
end

--[[
	A flat disc lying on the ground, centered on center.
]]
function Module.disc(
	parent: Instance,
	center: Vector3,
	radius: number,
	thickness: number,
	color: Color3,
	options: Options?
): Part
	return Module.part(
		parent,
		Enum.PartType.Cylinder,
		CFrame.new(center) * UPRIGHT,
		Vector3.new(thickness, radius * 2, radius * 2),
		color,
		options
	)
end

--[[
	A stepped cone of stacked cylinders, narrowing from radius at the base.
]]
function Module.cone(
	parent: Instance,
	base: Vector3,
	radius: number,
	height: number,
	color: Color3,
	layers: number,
	options: Options?
)
	const layerHeight = height / layers
	for layer = 0, layers - 1 do
		const layerRadius = radius * (1 - layer / layers)
		Module.column(
			parent,
			base + Vector3.new(0, layer * layerHeight, 0),
			math.max(layerRadius, 0.3),
			layerHeight,
			color,
			options
		)
	end
end

function Module.light(part: BasePart, color: Color3, range: number)
	const light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 1.5
	light.Shadows = false
	light.Parent = part
end

--[[
	An invisible wall that keeps players in, tall enough that no jump clears it.
	The default camera never zooms in for fully transparent parts.
]]
function Module.barrier(parent: Instance, cframe: CFrame, size: Vector3): Part
	return Module.block(parent, cframe, size, Color3.new(1, 1, 1), {
		Transparency = 1,
		CanCollide = true,
		Name = "Barrier",
	})
end

--[[
	A sign with text on both faces of a board.
]]
function Module.sign(parent: Instance, cframe: CFrame, size: Vector3, color: Color3, lines: { string })
	const board = Module.block(parent, cframe, size, color, { Name = "Sign" })
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		const gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.PixelsPerStud = 25
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.Parent = board

		const layout = Instance.new("UIListLayout")
		layout.VerticalAlignment = Enum.VerticalAlignment.Center
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.Parent = gui

		for order, text in lines do
			const label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(0.95, if order == 1 then 0.5 else 0.3)
			label.LayoutOrder = order
			label.Text = text
			label.TextScaled = true
			label.Font = Enum.Font.FredokaOne
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextStrokeTransparency = 0.2
			label.Parent = gui
		end
	end
	return board
end

return Module
