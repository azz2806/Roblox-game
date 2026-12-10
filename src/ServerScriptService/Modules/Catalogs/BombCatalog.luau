--!strict
export type BombShape =
	"Firecracker"
	| "Round"
	| "Stick"
	| "Bundle"
	| "Pipe"
	| "Grenade"
	| "Brick"
	| "Mine"
	| "Shell"
	| "Missile"
	| "Aerial"
	| "Fat"

export type Bomb = {
	Index: number,
	Name: string,
	-- Throw distance in meters is Power times this
	Multiplier: number,
	Cost: number,
	Color: Color3,
	-- Visual size of the thrown bomb and its explosion
	Scale: number,
	Shape: BombShape,
	-- The biggest bombs glow in flight
	IsGlowing: boolean,
}

-- Each bomb throws this many times farther than the one before
const MULTIPLIER_GROWTH = 2

-- Name, cost in coins, color, shape
const DEFINITIONS: { { any } } = {
	{ "Firecracker", 0, "#ff3b3b", "Firecracker" },
	{ "Cherry Bomb", 100, "#d0102a", "Round" },
	{ "Smoke Bomb", 600, "#8a8a8a", "Round" },
	{ "M-80", 2_500, "#c0302a", "Firecracker" },
	{ "Stick of Dynamite", 9_000, "#e0281e", "Stick" },
	{ "Dynamite Bundle", 30_000, "#b81e14", "Bundle" },
	{ "Pipe Bomb", 100_000, "#7a7a80", "Pipe" },
	{ "Grenade", 320_000, "#4a6a2a", "Grenade" },
	{ "C4 Charge", 1_000_000, "#d0c8a0", "Brick" },
	{ "Landmine", 3_200_000, "#5a5a3a", "Mine" },
	{ "Mortar Shell", 10_000_000, "#6a6a5a", "Shell" },
	{ "Cluster Bomb", 32_000_000, "#3a4a3a", "Aerial" },
	{ "Missile", 100_000_000, "#e0e0e0", "Missile" },
	{ "Thermobaric Bomb", 320_000_000, "#ff7a20", "Aerial" },
	{ "MOAB", 1_000_000_000, "#4a5a4a", "Aerial" },
	{ "Little Boy", 3_200_000_000, "#5a6a7a", "Aerial" },
	{ "Fat Man", 10_000_000_000, "#d0c040", "Fat" },
	{ "Ivy Mike", 32_000_000_000, "#9aa0a8", "Fat" },
	{ "Castle Bravo", 100_000_000_000, "#40ff80", "Aerial" },
	{ "Tsar Bomba", 320_000_000_000, "#ff2020", "Aerial" },
}

const LIST: { Bomb } = {}
for index, definition in DEFINITIONS do
	table.insert(LIST, {
		Index = index,
		Name = definition[1],
		Multiplier = MULTIPLIER_GROWTH ^ (index - 1),
		Cost = definition[2],
		Color = Color3.fromHex(definition[3]),
		Scale = 1 + (index - 1) * 0.18,
		Shape = definition[4],
		IsGlowing = index > #DEFINITIONS - 3,
	})
end

local Module = {}

Module.List = LIST

function Module.get(index: number): Bomb
	const bomb = LIST[index]
	if not bomb then
		error(`Unknown bomb {index}`)
	end
	return bomb
end

return Module
