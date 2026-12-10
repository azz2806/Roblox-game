--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const create = Vide.create

export type ModelPreviewProps = {
	-- Builds the model to show; called once, when the preview is created
	Build: () -> Model,
	Size: UDim2,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	-- Degrees the model turns about its vertical axis, so it reads in 3D
	Turn: number?,
	-- Draws the model as a flat black shape, for things not found yet
	IsSilhouette: boolean?,
}

const FIELD_OF_VIEW = 30
const MARGIN = 1.15
const DEFAULT_TURN = -30

--[[
	A still 3D view of a model, framed to fit.
]]
local function modelPreview(props: ModelPreviewProps): ViewportFrame
	const model = props.Build()
	model:PivotTo(CFrame.Angles(0, math.rad(props.Turn or DEFAULT_TURN), 0) * CFrame.Angles(0, 0, math.rad(12)))

	const boxCFrame, boxSize = model:GetBoundingBox()
	const radius = boxSize.Magnitude / 2
	const distance = radius * MARGIN / math.tan(math.rad(FIELD_OF_VIEW / 2))
	const camera = create("Camera")({
		FieldOfView = FIELD_OF_VIEW,
		CFrame = CFrame.lookAt(boxCFrame.Position + Vector3.new(0, radius * 0.35, distance), boxCFrame.Position),
	})

	return create("ViewportFrame")({
		Name = "ModelPreview",
		BackgroundTransparency = 1,
		ImageColor3 = if props.IsSilhouette then Color3.new(0, 0, 0) else Color3.new(1, 1, 1),
		Size = props.Size,
		Position = props.Position,
		AnchorPoint = props.AnchorPoint,
		CurrentCamera = camera,
		Ambient = Color3.fromRGB(170, 170, 180),
		LightColor = Color3.new(1, 1, 1),
		LightDirection = Vector3.new(-1, -2, -1),

		camera,
		create("WorldModel")({
			model,
		}),
	}) :: ViewportFrame
end

return modelPreview
