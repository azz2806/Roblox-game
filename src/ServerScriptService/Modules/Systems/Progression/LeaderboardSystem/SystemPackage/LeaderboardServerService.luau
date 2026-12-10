--!strict
const CollectionService = game:GetService("CollectionService")
const DataStoreService = game:GetService("DataStoreService")
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")

export type Board = {
	-- Matches the Board attribute on the tagged panel that shows it
	Name: string,
	Title: string,
	Color: Color3,
	-- The player's current score, or nil while it is unknown
	Get: (player: Player) -> number?,
	Format: (score: number) -> string,
}

type Entry = {
	UserId: number,
	Score: number,
}

-- Panels the map tags to show a board
const BOARD_TAG = "Leaderboard"
const ROWS = 10
const UPDATE_INTERVAL = 60
-- Gives the map time to build its panels before the first draw
const FIRST_UPDATE_DELAY = 5
-- Scores are stored as log10(score + 1) in these steps, so huge numbers fit
-- an ordered data store's integers
const SCALE = 1e10
const PIXELS_PER_STUD = 40
const RANK_COLORS = {
	Color3.fromRGB(255, 205, 50),
	Color3.fromRGB(215, 225, 240),
	Color3.fromRGB(230, 150, 90),
}

const boards: { Board } = {}
const stores: { [string]: OrderedDataStore } = {}
const names: { [number]: string } = {}
-- Turns off for the session once Studio refuses data store access, so the
-- boards stop retrying and logging an error on every update
local isStoreAllowed = true

local function encode(score: number): number
	return math.floor(math.log10(math.max(score, 0) + 1) * SCALE)
end

local function decode(value: number): number
	return 10 ^ (value / SCALE) - 1
end

--[[
	Notes a failed data store call. In Studio a failure almost always means
	API access is off, so the store is skipped for the rest of the session;
	in a live server an outage is retried on the next update.
]]
local function noteStoreError()
	if RunService:IsStudio() then
		isStoreAllowed = false
	end
end

local function getStore(board: Board): OrderedDataStore
	local store = stores[board.Name]
	if not store then
		store = DataStoreService:GetOrderedDataStore(`Leaderboard_{board.Name}`)
		stores[board.Name] = store
	end
	return store
end

local function getNameAsync(userId: number): string
	const cached = names[userId]
	if cached then
		return cached
	end
	const player = Players:GetPlayerByUserId(userId)
	if player then
		names[userId] = player.Name
		return player.Name
	end
	-- Fails for deleted accounts and during outages
	const isSuccess, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	const result = if isSuccess then name else `#{userId}`
	names[userId] = result
	return result
end

local function saveScoresAsync()
	if not isStoreAllowed then
		return
	end
	for _, player in Players:GetPlayers() do
		for _, board in boards do
			const score = board.Get(player)
			if not score then
				continue
			end
			-- Fails without data store access, such as in Studio with API
			-- services off, or during an outage
			const isSuccess = pcall(function()
				getStore(board):SetAsync(tostring(player.UserId), encode(score))
			end)
			if not isSuccess then
				noteStoreError()
				if not isStoreAllowed then
					return
				end
			end
		end
	end
end

--[[
	The top scores from the data store, or from the players in the server
	when the store cannot be read.
]]
local function readTopAsync(board: Board): { Entry }
	const entries: { Entry } = {}
	local isSuccess, pages = false, nil :: any
	if isStoreAllowed then
		isSuccess, pages = pcall(function()
			return getStore(board):GetSortedAsync(false, ROWS)
		end)
		if not isSuccess then
			noteStoreError()
		end
	end
	if isSuccess then
		for _, item in pages:GetCurrentPage() do
			const userId = tonumber(item.key)
			if userId then
				table.insert(entries, { UserId = userId, Score = decode(item.value) })
			end
		end
		return entries
	end

	for _, player in Players:GetPlayers() do
		const score = board.Get(player)
		if score then
			table.insert(entries, { UserId = player.UserId, Score = score })
		end
	end
	table.sort(entries, function(a, b)
		return a.Score > b.Score
	end)
	while #entries > ROWS do
		table.remove(entries)
	end
	return entries
end

local function makeLabel(parent: Instance, name: string, text: string, size: UDim2, position: UDim2): TextLabel
	const label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = Enum.Font.FredokaOne
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left

	const stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(16, 34, 84)
	stroke.Thickness = 2
	stroke.Parent = label

	label.Parent = parent
	return label
end

local function getGui(panel: BasePart, board: Board): SurfaceGui
	const existing = panel:FindFirstChild("BoardGui")
	if existing and existing:IsA("SurfaceGui") then
		return existing
	end

	const gui = Instance.new("SurfaceGui")
	gui.Name = "BoardGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.MaxDistance = 150

	const background = Instance.new("Frame")
	background.Name = "Background"
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundColor3 = Color3.fromRGB(34, 112, 228)
	background.Parent = gui

	const gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.fromRGB(70, 170, 255), Color3.fromRGB(34, 90, 200))
	gradient.Parent = background

	const header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.fromScale(1, 0.15)
	header.BackgroundColor3 = board.Color
	header.Parent = background
	makeLabel(header, "Title", board.Title, UDim2.fromScale(0.9, 0.75), UDim2.fromScale(0.05, 0.12)).TextXAlignment =
		Enum.TextXAlignment.Center

	const rows = Instance.new("Frame")
	rows.Name = "Rows"
	rows.BackgroundTransparency = 1
	rows.Position = UDim2.fromScale(0.04, 0.17)
	rows.Size = UDim2.fromScale(0.92, 0.81)
	rows.Parent = background

	const layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0.01, 0)
	layout.Parent = rows

	for rank = 1, ROWS do
		const row = Instance.new("Frame")
		row.Name = `Row{rank}`
		row.LayoutOrder = rank
		row.Size = UDim2.fromScale(1, 0.09)
		row.BackgroundColor3 = Color3.new(1, 1, 1)
		row.BackgroundTransparency = if rank % 2 == 1 then 0.85 else 0.92
		row.Parent = rows

		const corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = row

		const rankLabel = makeLabel(row, "Rank", `#{rank}`, UDim2.fromScale(0.13, 0.8), UDim2.fromScale(0.02, 0.1))
		rankLabel.TextColor3 = RANK_COLORS[rank] or Color3.new(1, 1, 1)
		makeLabel(row, "PlayerName", "", UDim2.fromScale(0.52, 0.8), UDim2.fromScale(0.16, 0.1))
		const scoreLabel = makeLabel(row, "Score", "", UDim2.fromScale(0.3, 0.8), UDim2.fromScale(0.68, 0.1))
		scoreLabel.TextXAlignment = Enum.TextXAlignment.Right
	end

	gui.Parent = panel
	return gui
end

local function refreshAsync()
	const panels = CollectionService:GetTagged(BOARD_TAG)
	for _, board in boards do
		const entries = readTopAsync(board)
		for _, panel in panels do
			if not panel:IsA("BasePart") or panel:GetAttribute("Board") ~= board.Name then
				continue
			end
			const gui = getGui(panel, board)
			for rank = 1, ROWS do
				const row = gui:FindFirstChild(`Row{rank}`, true)
				if not row then
					continue
				end
				const entry = entries[rank]
				const nameLabel = row:FindFirstChild("PlayerName") :: TextLabel
				const scoreLabel = row:FindFirstChild("Score") :: TextLabel
				nameLabel.Text = if entry then getNameAsync(entry.UserId) else "-"
				scoreLabel.Text = if entry then board.Format(entry.Score) else ""
			end
		end
	end
end

local Module = {}

--[[
	Adds a board. Boards save every player's score and redraw their panels
	once a minute.
]]
function Module:RegisterBoard(board: Board)
	table.insert(boards, board)
end

function Module:Start()
	task.spawn(function()
		task.wait(FIRST_UPDATE_DELAY)
		while true do
			saveScoresAsync()
			refreshAsync()
			task.wait(UPDATE_INTERVAL)
		end
	end)
end

return Module
