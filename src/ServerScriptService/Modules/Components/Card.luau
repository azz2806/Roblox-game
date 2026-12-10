--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Theme = require("./Theme")

const create = Vide.create
const read = Vide.read

-- How far a card's tint moves toward the panel's light blue
const TINT_MIX = 0.35

--[[
	The look of a bright card: a tint of color with a soft top-to-bottom shade,
	rounded corners and a white border. Splice it into a create table; it sets
	BackgroundColor3 and adds the decoration children. Typed any so it sits among
	instance children without narrowing the table's array type.
]]
local function card(color: Color3 | () -> Color3, cornerRadius: number?): any
	return {
		BackgroundColor3 = function()
			return read(color):Lerp(Theme.SurfaceLight, TINT_MIX)
		end,

		create("UICorner")({ CornerRadius = UDim.new(0, cornerRadius or Theme.CornerRadius) }),
		create("UIGradient")({
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(178, 178, 196)),
		}),
		create("UIStroke")({
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			BorderStrokePosition = Enum.BorderStrokePosition.Inner,
			Color = Theme.Frame,
			Thickness = 3,
		}),
	}
end

return card
