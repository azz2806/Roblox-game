--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create
const spring = Vide.spring
const values = Vide.values

export type Kind = "Info" | "Success" | "Error"

export type Toast = {
	Id: number,
	Message: string,
	Kind: Kind,
}

export type ToastsProps = {
	Toasts: () -> { Toast },
}

const TOAST_SIZE = Vector2.new(420, 40)
const EXIT_SECONDS = 0.3

const KIND_COLORS: { [Kind]: Color3 } = {
	Info = Theme.Info,
	Success = Theme.Good,
	Error = Theme.Danger,
}

local function toast(item: Toast, present: () -> boolean): Frame
	const transparency = spring(function()
		return if present() then 0 else 1
	end, 0.25)

	return create("Frame")({
		Name = "Toast",
		LayoutOrder = function()
			return item.Id
		end,
		Size = UDim2.fromOffset(TOAST_SIZE.X, TOAST_SIZE.Y),
		BackgroundColor3 = Theme.Background,
		BackgroundTransparency = function()
			return 0.15 + transparency() * 0.85
		end,

		create("UICorner")({ CornerRadius = UDim.new(0, Theme.SmallCornerRadius) }),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = KIND_COLORS[item.Kind],
			Thickness = 3,
			Transparency = transparency,
		}),
		create("TextLabel")({
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Font = Theme.Font,
			Text = item.Message,
			TextColor3 = Theme.Text,
			TextSize = 20,
			TextTransparency = transparency,
			TextWrapped = true,

			create("UIPadding")({
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
			}),
			create("UIStroke")({
				Color = Theme.Outline,
				Thickness = 2,
				Transparency = transparency,
			}),
		}),
	}) :: Frame
end

local function toastsView(props: ToastsProps): Frame
	return create("Frame")({
		Name = "Toasts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(TOAST_SIZE.X, 0),
		AutomaticSize = Enum.AutomaticSize.Y,

		create("UIListLayout")({
			Padding = UDim.new(0, 6),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
		values(props.Toasts, function(item, _index, present)
			return toast(item, present), EXIT_SECONDS
		end),
	}) :: Frame
end

return toastsView
