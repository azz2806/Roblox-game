--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Pager = require("@game/ServerScriptService/Modules/Components/Pager")
const Panel = require("@game/ServerScriptService/Modules/Components/Panel")
const PetCard = require("@game/ServerScriptService/Modules/Components/PetCard")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create
const indexes = Vide.indexes
const read = Vide.read

export type IndexPet = {
	-- "???" until found
	Name: string,
	RarityName: string,
	RarityColor: Color3,
	BuildModel: () -> Model,
	-- Drawn as a black shape until found
	IsFound: boolean,
	-- Hatch odds, such as "1 in 250", or a boost once found
	DetailText: string,
	Order: number,
}

export type IndexPanelProps = {
	PageTitle: () -> string,
	-- How much of the page is found, such as "3 / 5 found"
	PageProgress: () -> string,
	-- How much of the whole index is found
	TotalProgress: () -> string,
	-- Keyed so a pet that becomes found gets a new key and a new card
	Pets: () -> { [string]: IndexPet },
	OnPrevious: () -> (),
	OnNext: () -> (),
	OnClose: () -> (),
	IsCompact: (boolean | () -> boolean)?,
	Scale: (number | () -> number)?,
	Present: (() -> boolean)?,
	ReducedMotion: (boolean | () -> boolean)?,
}

-- Design sizes in UI units; the compact one fits a phone held sideways
const REGULAR_SIZE = Vector2.new(780, 470)
const COMPACT_SIZE = Vector2.new(640, 330)
const CELL_SIZE = Vector2.new(132, 160)
const PAGER_HEIGHT = 56
const TOTAL_HEIGHT = 24
const SCROLL_BAR = 8
const SCROLL_GAP = 6
const STROKE_ROOM = 3

local Module = {}

function Module.designSize(isCompact: boolean): Vector2
	return if isCompact then COMPACT_SIZE else REGULAR_SIZE
end

function Module.view(props: IndexPanelProps): Frame
	const listTop = PAGER_HEIGHT + Theme.Gap

	return Panel({
		Title = "Pet Index",
		Color = Color3.fromRGB(150, 110, 255),
		DesignSize = function()
			return Module.designSize(read(props.IsCompact) == true)
		end,
		Scale = props.Scale,
		Present = props.Present,
		ReducedMotion = props.ReducedMotion,
		OnClose = props.OnClose,
		Body = {
			Pager({
				Title = props.PageTitle,
				Subtitle = props.PageProgress,
				Color = Color3.fromRGB(150, 110, 255),
				OnPrevious = props.OnPrevious,
				OnNext = props.OnNext,
			}),
			create("ScrollingFrame")({
				Name = "Pets",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, listTop),
				Size = UDim2.new(1, 0, 1, -(listTop + TOTAL_HEIGHT + Theme.Gap)),
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollBarThickness = SCROLL_BAR,
				ScrollBarImageColor3 = Theme.MutedText,
				VerticalScrollBarInset = Enum.ScrollBarInset.None,
				ScrollingDirection = Enum.ScrollingDirection.Y,

				create("UIPadding")({
					PaddingLeft = UDim.new(0, STROKE_ROOM),
					PaddingRight = UDim.new(0, SCROLL_BAR + SCROLL_GAP + STROKE_ROOM),
					PaddingTop = UDim.new(0, STROKE_ROOM),
					PaddingBottom = UDim.new(0, STROKE_ROOM),
				}),
				create("UIGridLayout")({
					CellSize = UDim2.fromOffset(CELL_SIZE.X, CELL_SIZE.Y),
					CellPadding = UDim2.fromOffset(Theme.Gap, Theme.Gap),
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
				}),
				indexes(props.Pets, function(pet)
					const first = pet()
					return PetCard({
						Name = first.Name,
						RarityName = first.RarityName,
						RarityColor = first.RarityColor,
						BuildModel = first.BuildModel,
						IsSilhouette = not first.IsFound,
						BoostText = first.DetailText,
						LayoutOrder = first.Order,
					})
				end),
			}),
			create("TextLabel")({
				Name = "Total",
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, TOTAL_HEIGHT),
				Font = Theme.Font,
				Text = props.TotalProgress,
				TextColor3 = Theme.Text,
				TextSize = 20,

				create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
			}),
		},
	})
end

return Module
