--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Button = require("./Button")
const Theme = require("./Theme")

const create = Vide.create
const read = Vide.read
const spring = Vide.spring

export type PanelProps = {
	Title: string | () -> string,
	-- The size the panel is authored at, in UI units
	DesignSize: Vector2 | () -> Vector2,
	OnClose: () -> (),
	Body: { any },
	Color: Color3?,
	-- Shrinks the panel to fit small screens; 1 when left out
	Scale: (number | () -> number)?,
	-- False while the panel is arriving or leaving, so it slides
	Present: (() -> boolean)?,
	ReducedMotion: (boolean | () -> boolean)?,
}

const HEADER_HEIGHT = 60
const CLOSE_SIZE = 48
-- The outline, white border and blue body nest this far inside the window
const FRAME_INSET = 7
const BODY_PADDING = 14 - FRAME_INSET
const SLIDE_DISTANCE = 70
const OUTER_RADIUS = 20
const INNER_RADIUS = OUTER_RADIUS - FRAME_INSET
const TITLE_SIZE = 34

local function panel(props: PanelProps): Frame
	const color = props.Color or Theme.Accent

	local function isPresent(): boolean
		return if props.Present then props.Present() else true
	end

	const slide = spring(function()
		if read(props.ReducedMotion) then
			return 0
		end
		return if isPresent() then 0 else SLIDE_DISTANCE
	end, 0.28)

	return create("Frame")({
		Name = "PanelDock",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = function()
			return UDim2.new(0.5, 0, 0.5, slide())
		end,
		Size = function()
			const size = read(props.DesignSize)
			return UDim2.fromOffset(size.X, size.Y)
		end,
		Visible = function()
			-- Hidden once it has slid away, so a leaving panel takes no presses
			return isPresent() or slide() < SLIDE_DISTANCE - 1
		end,

		create("UIScale")({
			Scale = function()
				return read(props.Scale) or 1
			end,
		}),

		create("Frame")({
			Name = "Window",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Theme.Outline,

			create("UICorner")({ CornerRadius = UDim.new(0, OUTER_RADIUS) }),

			create("Frame")({
				Name = "Border",
				BackgroundColor3 = Theme.Frame,
				Position = UDim2.fromOffset(3, 3),
				Size = UDim2.new(1, -6, 1, -6),

				create("UICorner")({ CornerRadius = UDim.new(0, OUTER_RADIUS - 3) }),
			}),

			create("Frame")({
				Name = "Inner",
				BackgroundColor3 = Color3.new(1, 1, 1),
				Position = UDim2.fromOffset(FRAME_INSET, FRAME_INSET),
				Size = UDim2.new(1, -FRAME_INSET * 2, 1, -FRAME_INSET * 2),

				create("UICorner")({ CornerRadius = UDim.new(0, INNER_RADIUS) }),
				create("UIGradient")({
					Rotation = 90,
					Color = ColorSequence.new(Theme.Panel, Theme.PanelDeep),
				}),

				create("Frame")({
					Name = "Header",
					Size = UDim2.new(1, 0, 0, HEADER_HEIGHT - FRAME_INSET),
					BackgroundColor3 = color,

					create("UICorner")({ CornerRadius = UDim.new(0, INNER_RADIUS) }),
					create("UIGradient")({
						Rotation = 90,
						Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 205, 205)),
					}),
					-- Squares the header's lower corners where it meets the body
					create("Frame")({
						Name = "Join",
						BackgroundColor3 = color,
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.fromScale(0, 1),
						Size = UDim2.new(1, 0, 0, INNER_RADIUS),

						create("UIGradient")({
							Rotation = 90,
							Color = ColorSequence.new(Color3.fromRGB(225, 225, 225), Color3.fromRGB(205, 205, 205)),
						}),
					}),
					create("Frame")({
						Name = "Divider",
						BackgroundColor3 = Theme.Frame,
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.fromScale(0, 1),
						Size = UDim2.new(1, 0, 0, 3),
						ZIndex = 2,
					}),
					-- Drop shadow under the chunky title
					create("TextLabel")({
						Name = "TitleShadow",
						BackgroundTransparency = 1,
						Position = UDim2.fromOffset(16, 4),
						Size = UDim2.new(1, -(CLOSE_SIZE + 36), 1, 0),
						Font = Theme.Font,
						Text = props.Title,
						TextColor3 = Theme.Outline,
						TextTransparency = 0.35,
						TextSize = TITLE_SIZE,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						ZIndex = 2,
					}),
					create("TextLabel")({
						Name = "Title",
						BackgroundTransparency = 1,
						Position = UDim2.fromOffset(14, 0),
						Size = UDim2.new(1, -(CLOSE_SIZE + 36), 1, 0),
						Font = Theme.Font,
						Text = props.Title,
						TextColor3 = Theme.Text,
						TextSize = TITLE_SIZE,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextTruncate = Enum.TextTruncate.AtEnd,
						ZIndex = 3,

						create("UIStroke")({ Color = Theme.Outline, Thickness = 3 }),
					}),
					Button({
						Name = "Close",
						Text = "X",
						Color = Theme.Danger,
						TextSize = 26,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -4, 0.5, 0),
						Size = UDim2.fromOffset(CLOSE_SIZE, CLOSE_SIZE),
						Activated = props.OnClose,
					}),
				}),

				create("Frame")({
					Name = "Body",
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(0, HEADER_HEIGHT - FRAME_INSET),
					Size = UDim2.new(1, 0, 1, -(HEADER_HEIGHT - FRAME_INSET)),

					create("UIPadding")({
						PaddingLeft = UDim.new(0, BODY_PADDING),
						PaddingRight = UDim.new(0, BODY_PADDING),
						PaddingTop = UDim.new(0, BODY_PADDING),
						PaddingBottom = UDim.new(0, BODY_PADDING),
					}),

					props.Body,
				}),
			}),
		}),
	}) :: Frame
end

return panel
