--!strict
const Players = game:GetService("Players")

type Getter = (player: Player) -> string?

const REFRESH_INTERVAL = 1

const stats: { { Name: string, Get: Getter } } = {}

local function getOrCreate(parent: Instance, className: "Folder" | "StringValue", name: string): Instance
	const existing = parent:FindFirstChild(name)
	if existing then
		return existing
	end
	const created = Instance.new(className)
	created.Name = name
	created.Parent = parent
	return created
end

local function refresh(player: Player)
	const folder = getOrCreate(player, "Folder", "leaderstats")
	for _, stat in stats do
		const value = stat.Get(player)
		if not value then
			continue
		end
		const holder = getOrCreate(folder, "StringValue", stat.Name)
		if holder:IsA("StringValue") then
			holder.Value = value
		end
	end
end

local Module = {}

--[[
	Adds a column to the player list. Columns appear in the order they are
	registered, and the getter returns nil while it has nothing to show.
]]
function Module:RegisterStat(name: string, getter: Getter)
	table.insert(stats, { Name = name, Get = getter })
end

function Module:Start()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				refresh(player)
			end
			task.wait(REFRESH_INTERVAL)
		end
	end)
end

return Module
