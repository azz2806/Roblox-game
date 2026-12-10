--!strict
local Module = {}

Module.Font = Enum.Font.FredokaOne
Module.BodyFont = Enum.Font.GothamBold

-- Dark backing for HUD pills and bars over the 3D world
Module.Background = Color3.fromRGB(26, 44, 96)
-- Panel windows: a bright blue body framed in white
Module.Panel = Color3.fromRGB(56, 158, 255)
Module.PanelDeep = Color3.fromRGB(34, 112, 228)
Module.Frame = Color3.fromRGB(255, 255, 255)
-- Cards and wells inside a panel
Module.Surface = Color3.fromRGB(32, 104, 214)
Module.SurfaceLight = Color3.fromRGB(96, 186, 255)
Module.Outline = Color3.fromRGB(16, 34, 84)
Module.Text = Color3.fromRGB(255, 255, 255)
Module.MutedText = Color3.fromRGB(214, 234, 255)
Module.Disabled = Color3.fromRGB(140, 150, 176)

Module.Accent = Color3.fromRGB(255, 140, 30)
Module.Good = Color3.fromRGB(70, 210, 90)
Module.Danger = Color3.fromRGB(242, 70, 80)
Module.Info = Color3.fromRGB(40, 170, 255)
Module.Coins = Color3.fromRGB(255, 205, 40)
Module.Power = Color3.fromRGB(255, 96, 70)
Module.Robux = Color3.fromRGB(40, 200, 90)

Module.CornerRadius = 12
Module.SmallCornerRadius = 8
Module.StrokeThickness = 3
Module.Gap = 8
-- Smallest size of anything pressed with a thumb, in UI units
Module.MinimumTouchSize = 44
-- Height of the darker lip under a raised button, in UI units
Module.LipHeight = 5

return table.freeze(Module)
