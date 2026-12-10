--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const ModelPreview = require("./ModelPreview")
const Theme = require("./Theme")

const create = Vide.create
const read = Vide.read
const source = Vide.source
const spring = Vide.spring

export type PetCardProps = {
	Name: string | () -> string,
	RarityName: string,
	RarityColor: Color3,
	-- Builds the pet model the card shows; called once, when the card is created
	BuildModel: () -> Model,
	-- Shows the model as a black shape, for pets not found yet
	IsSilhouette: boolean?,
	-- Shown as a tag; nil for pets with no modifier
	ModifierName: string?,
	ModifierColor: Color3?,
	-- Short boost text, such as "+12%"
	BoostText: string,
	IsEquipped: (boolean | () -> boolean)?,
	IsSelected: (boolean | () -> boolean)?,
	Activated: (() -> ())?,
	LayoutOrder: (number | () -> number)?,
	Size: UDim2?,
}

const PRESSED_SCALE = 0.93
const PREVIEW_TOP = 8
const PREVIEW_SIZE = 76

local function petCard(props: PetCardProps): TextButton
	const isPressed = source(false)
	const scale = spring(function()
		return if isPressed() then PRESSED_SCALE else 1
	end, 0.18, 0.55)

	return create("TextButton")({
		Name = "PetCard",
		Size = props.Size or UDim2.fromOffset(112, 136),
		LayoutOrder = props.LayoutOrder,
		Text = "",
		-- A bright card tinted by rarity, so rare pets stand out at a glance
		BackgroundColor3 = props.RarityColor:Lerp(Theme.SurfaceLight, 0.45),

		Activated = function()
			if props.Activated then
				props.Activated()
			end
		end,
		InputBegan = function(input: InputObject)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				isPressed(true)
			end
		end,
		InputEnded = function()
			isPressed(false)
		end,

		create("UICorner")({ CornerRadius = UDim.new(0, Theme.CornerRadius) }),
		create("UIScale")({ Scale = scale }),
		create("UIGradient")({
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 190)),
		}),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			BorderStrokePosition = Enum.BorderStrokePosition.Inner,
			Color = function()
				return if read(props.IsSelected) then Theme.Coins else Theme.Frame
			end,
			Thickness = function()
				return if read(props.IsSelected) then 4 else 3
			end,
		}),

		ModelPreview({
			Build = props.BuildModel,
			IsSilhouette = props.IsSilhouette,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, PREVIEW_TOP),
			Size = UDim2.fromOffset(PREVIEW_SIZE, PREVIEW_SIZE),
		}),

		props.ModifierName and create("TextLabel")({
			Name = "Modifier",
			Position = UDim2.fromOffset(6, 5),
			Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = props.ModifierColor or Theme.Text,
			Font = Theme.Font,
			Text = props.ModifierName,
			TextColor3 = Theme.Outline,
			TextSize = 13,
			ZIndex = 2,

			create("UICorner")({ CornerRadius = UDim.new(0, 5) }),
			create("UIPadding")({
				PaddingLeft = UDim.new(0, 4),
				PaddingRight = UDim.new(0, 4),
			}),
		}),

		create("TextLabel")({
			Name = "Equipped",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -6, 0, 5),
			Size = UDim2.fromOffset(20, 20),
			BackgroundColor3 = Theme.Good,
			Font = Theme.Font,
			Text = "E",
			TextColor3 = Theme.Text,
			TextSize = 14,
			ZIndex = 2,
			Visible = function()
				return read(props.IsEquipped) == true
			end,

			create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			create("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Theme.Outline,
				Thickness = 2,
			}),
		}),

		create("TextLabel")({
			Name = "PetName",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 1, -52),
			Size = UDim2.new(1, -8, 0, 18),
			Font = Theme.Font,
			Text = props.Name,
			TextColor3 = Theme.Text,
			TextSize = 15,
			TextTruncate = Enum.TextTruncate.AtEnd,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 1.5 }),
		}),
		create("TextLabel")({
			Name = "Rarity",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 1, -35),
			Size = UDim2.new(1, -8, 0, 15),
			Font = Theme.Font,
			Text = props.RarityName,
			TextColor3 = props.RarityColor,
			TextSize = 13,
			TextTruncate = Enum.TextTruncate.AtEnd,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 1.5 }),
		}),
		create("TextLabel")({
			Name = "Boost",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 4, 1, -20),
			Size = UDim2.new(1, -8, 0, 15),
			Font = Theme.Font,
			Text = props.BoostText,
			TextColor3 = Theme.Power,
			TextSize = 13,
			TextTruncate = Enum.TextTruncate.AtEnd,

			create("UIStroke")({ Color = Theme.Outline, Thickness = 1.5 }),
		}),
	}) :: TextButton
end

return petCard
