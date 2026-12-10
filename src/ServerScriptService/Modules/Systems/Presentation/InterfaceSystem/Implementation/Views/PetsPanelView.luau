--!strict
const Vide = require("@game/ReplicatedStorage/packages/vide")

const Button = require("@game/ServerScriptService/Modules/Components/Button")
const Panel = require("@game/ServerScriptService/Modules/Components/Panel")
const PetCard = require("@game/ServerScriptService/Modules/Components/PetCard")
const Theme = require("@game/ServerScriptService/Modules/Components/Theme")

const create = Vide.create
const indexes = Vide.indexes
const read = Vide.read
const source = Vide.source
const switch = Vide.switch

export type PetView = {
	Name: string,
	RarityName: string,
	RarityColor: Color3,
	BuildModel: () -> Model,
	ModifierName: string?,
	ModifierColor: Color3?,
	BoostText: string,
	IsEquipped: boolean,
	-- Position in the grid, best first
	SortIndex: number,
}

export type AutoDeleteOption = {
	DisplayName: string,
	Color: Color3,
	IsEnabled: boolean,
	Order: number,
}

export type PetsPanelProps = {
	-- Keyed by pet uid
	Pets: () -> { [string]: PetView },
	EquippedCount: () -> number,
	EquipLimit: () -> number,
	StorageLimit: () -> number,
	-- Keyed by rarity name
	AutoDelete: () -> { [string]: AutoDeleteOption },
	OnToggleEquip: (uid: string) -> (),
	OnEquipBest: () -> (),
	OnDelete: (uids: { string }) -> (),
	OnToggleAutoDelete: (rarity: string) -> (),
	OnBlocked: (reason: string) -> (),
	OnClose: () -> (),
	IsCompact: (boolean | () -> boolean)?,
	Scale: (number | () -> number)?,
	Present: (() -> boolean)?,
	ReducedMotion: (boolean | () -> boolean)?,
}

type Tab = "Pets" | "AutoDelete"

-- Design sizes in UI units; the compact one fits a phone held sideways
const REGULAR_SIZE = Vector2.new(780, 540)
const COMPACT_SIZE = Vector2.new(640, 330)
const TOOLBAR_HEIGHT = 48
const CARD_SIZE = Vector2.new(112, 136)
const SCROLL_BAR = 8
const SCROLL_GAP = 6
const STROKE_ROOM = 3

local function countOf(map: { [string]: any }): number
	local count = 0
	for _ in map do
		count += 1
	end
	return count
end

local Module = {}

function Module.designSize(isCompact: boolean): Vector2
	return if isCompact then COMPACT_SIZE else REGULAR_SIZE
end

function Module.view(props: PetsPanelProps): Frame
	const tab = source("Pets" :: Tab)
	const isDeleting = source(false)
	const selected = source({} :: { [string]: boolean })

	local function storageCount(): number
		return countOf(props.Pets())
	end

	local function selectedCount(): number
		return countOf(selected())
	end

	local function onCardPressed(uid: string)
		if isDeleting() then
			const nextSelected = table.clone(selected())
			nextSelected[uid] = if nextSelected[uid] then nil else true
			selected(nextSelected)
			return
		end

		const pet = props.Pets()[uid]
		if pet and not pet.IsEquipped and props.EquippedCount() >= props.EquipLimit() then
			props.OnBlocked(`All {props.EquipLimit()} pet slots are full. Unequip one first.`)
			return
		end
		props.OnToggleEquip(uid)
	end

	local function stopDeleting()
		isDeleting(false)
		selected({})
	end

	const petsPage = function()
		return create("Frame")({
			Name = "PetsPage",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),

			create("Frame")({
				Name = "Toolbar",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, TOOLBAR_HEIGHT),

				create("TextLabel")({
					Name = "Counts",
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(0.42, 1),
					Font = Theme.Font,
					Text = function()
						return `Equipped {props.EquippedCount()}/{props.EquipLimit()}   Stored {storageCount()}/{props.StorageLimit()}`
					end,
					TextColor3 = function()
						return if storageCount() >= props.StorageLimit() then Theme.Danger else Theme.Text
					end,
					TextSize = 18,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,

					create("UIStroke")({ Color = Theme.Outline, Thickness = 2 }),
				}),

				create("Frame")({
					Name = "Actions",
					BackgroundTransparency = 1,
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.fromScale(1, 0),
					Size = UDim2.fromScale(0.58, 1),

					create("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						HorizontalAlignment = Enum.HorizontalAlignment.Right,
						Padding = UDim.new(0, Theme.Gap),
					}),
					switch(isDeleting)({
						[false] = function()
							return {
								Button({
									Name = "EquipBest",
									LayoutOrder = 1,
									Text = "Equip Best",
									Color = Theme.Good,
									TextSize = 18,
									Size = UDim2.fromOffset(120, TOOLBAR_HEIGHT),
									DisabledReason = function()
										return if storageCount() == 0 then "You have no pets yet" else nil
									end,
									OnBlocked = props.OnBlocked,
									Activated = props.OnEquipBest,
								}),
								Button({
									Name = "Delete",
									LayoutOrder = 2,
									Text = "Delete",
									Color = Theme.Danger,
									TextSize = 18,
									Size = UDim2.fromOffset(90, TOOLBAR_HEIGHT),
									DisabledReason = function()
										return if storageCount() == 0 then "You have no pets yet" else nil
									end,
									OnBlocked = props.OnBlocked,
									Activated = function()
										isDeleting(true)
									end,
								}),
							} :: any
						end,
						[true] = function()
							return {
								Button({
									Name = "ConfirmDelete",
									LayoutOrder = 1,
									Text = function()
										return `Delete {selectedCount()}`
									end,
									Color = Theme.Danger,
									TextSize = 18,
									Size = UDim2.fromOffset(120, TOOLBAR_HEIGHT),
									DisabledReason = function()
										return if selectedCount() == 0 then "Tap pets to pick them" else nil
									end,
									OnBlocked = props.OnBlocked,
									Activated = function()
										const uids = {}
										for uid in selected() do
											table.insert(uids, uid)
										end
										props.OnDelete(uids)
										stopDeleting()
									end,
								}),
								Button({
									Name = "CancelDelete",
									LayoutOrder = 2,
									Text = "Cancel",
									Color = Theme.Surface,
									TextSize = 18,
									Size = UDim2.fromOffset(90, TOOLBAR_HEIGHT),
									Activated = stopDeleting,
								}),
							} :: any
						end,
					}),
					Button({
						Name = "AutoDeleteTab",
						LayoutOrder = 3,
						Text = "Auto Delete",
						Color = Theme.SurfaceLight,
						TextSize = 18,
						Size = UDim2.fromOffset(120, TOOLBAR_HEIGHT),
						Activated = function()
							stopDeleting()
							tab("AutoDelete")
						end,
					}),
				}),
			}),

			create("TextLabel")({
				Name = "Empty",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, TOOLBAR_HEIGHT + Theme.Gap),
				Size = UDim2.new(1, 0, 1, -(TOOLBAR_HEIGHT + Theme.Gap)),
				ZIndex = 2,
				Font = Theme.Font,
				Text = "No pets yet. Throw a bomb to hatch an egg!",
				TextColor3 = Theme.MutedText,
				TextSize = 18,
				TextWrapped = true,
				Visible = function()
					return storageCount() == 0
				end,
			}),

			create("ScrollingFrame")({
				Name = "Grid",
				BackgroundColor3 = Theme.Background,
				BackgroundTransparency = 0.3,
				Position = UDim2.fromOffset(0, TOOLBAR_HEIGHT + Theme.Gap),
				Size = UDim2.new(1, 0, 1, -(TOOLBAR_HEIGHT + Theme.Gap)),
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollBarThickness = SCROLL_BAR,
				ScrollBarImageColor3 = Theme.MutedText,
				VerticalScrollBarInset = Enum.ScrollBarInset.None,
				ScrollingDirection = Enum.ScrollingDirection.Y,

				create("UICorner")({ CornerRadius = UDim.new(0, Theme.SmallCornerRadius) }),
				create("UIPadding")({
					PaddingLeft = UDim.new(0, Theme.Gap + STROKE_ROOM),
					PaddingRight = UDim.new(0, SCROLL_BAR + SCROLL_GAP + STROKE_ROOM),
					PaddingTop = UDim.new(0, Theme.Gap + STROKE_ROOM),
					PaddingBottom = UDim.new(0, Theme.Gap + STROKE_ROOM),
				}),
				create("UIGridLayout")({
					CellSize = UDim2.fromOffset(CARD_SIZE.X, CARD_SIZE.Y),
					CellPadding = UDim2.fromOffset(Theme.Gap, Theme.Gap),
				}),
				indexes(props.Pets, function(pet, uid)
					const first = pet()
					return PetCard({
						Name = first.Name,
						RarityName = first.RarityName,
						RarityColor = first.RarityColor,
						BuildModel = first.BuildModel,
						ModifierName = first.ModifierName,
						ModifierColor = first.ModifierColor,
						BoostText = first.BoostText,
						LayoutOrder = function()
							return pet().SortIndex
						end,
						IsEquipped = function()
							return pet().IsEquipped
						end,
						IsSelected = function()
							return selected()[uid] == true
						end,
						Activated = function()
							onCardPressed(uid)
						end,
					})
				end),
			}),
		})
	end

	const autoDeletePage = function()
		return create("Frame")({
			Name = "AutoDeletePage",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),

			create("TextLabel")({
				Name = "Hint",
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -150, 0, TOOLBAR_HEIGHT),
				Font = Theme.Font,
				Text = "New pets of a rarity set to ON are deleted at once. Shiny, Gold, Rainbow and Divine pets are always kept.",
				TextColor3 = Theme.MutedText,
				TextSize = 16,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
			Button({
				Name = "Back",
				Text = "Back",
				Color = Theme.SurfaceLight,
				TextSize = 18,
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.fromOffset(120, TOOLBAR_HEIGHT),
				Activated = function()
					tab("Pets")
				end,
			}),
			create("Frame")({
				Name = "Options",
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, TOOLBAR_HEIGHT + Theme.Gap * 2),
				Size = UDim2.new(1, 0, 1, -(TOOLBAR_HEIGHT + Theme.Gap * 2)),

				create("UIGridLayout")({
					CellSize = UDim2.new(0.2, -Theme.Gap, 0, 64),
					CellPadding = UDim2.fromOffset(Theme.Gap, Theme.Gap),
				}),
				indexes(props.AutoDelete, function(option, rarity)
					return Button({
						Name = rarity,
						LayoutOrder = function()
							return option().Order
						end,
						Text = function()
							return `{option().DisplayName}\n{if option().IsEnabled then "ON" else "OFF"}`
						end,
						Color = function()
							return if option().IsEnabled then option().Color else Theme.Surface
						end,
						TextColor = function()
							return if option().IsEnabled then Theme.Text else option().Color
						end,
						TextSize = 17,
						Size = UDim2.fromScale(1, 1),
						Activated = function()
							props.OnToggleAutoDelete(rarity)
						end,
					})
				end),
			}),
		})
	end

	return Panel({
		Title = "Pets",
		Color = Color3.fromRGB(255, 120, 200),
		DesignSize = function()
			return Module.designSize(read(props.IsCompact) == true)
		end,
		Scale = props.Scale,
		Present = props.Present,
		ReducedMotion = props.ReducedMotion,
		OnClose = function()
			stopDeleting()
			props.OnClose()
		end,
		Body = {
			switch(tab)({
				Pets = petsPage,
				AutoDelete = autoDeletePage,
			}),
		},
	})
end

return Module
