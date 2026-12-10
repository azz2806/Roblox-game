--!strict
export type Bench = {
	Index: number,
	Name: string,
	-- Power needed before a player can use this bench
	Requirement: number,
	-- Power per rep before multipliers; one rep every REP_INTERVAL seconds
	Gain: number,
	Color: Color3,
}

const DEFINITIONS: { { any } } = {
	{ "Wooden Bench", 0, 1, "#a0703a" },
	{ "Rusty Bench", 800, 2, "#9a5a3a" },
	{ "Iron Bench", 6_400, 6, "#8a8f99" },
	{ "Steel Bench", 50_000, 20, "#b8c0cc" },
	{ "Golden Bench", 200_000, 55, "#ffcc33" },
	{ "Diamond Bench", 1_600_000, 225, "#7ae8ff" },
	{ "Plasma Bench", 6_400_000, 650, "#c05aff" },
	{ "Cosmic Bench", 25_600_000, 2_000, "#ff5ac8" },
}

const LIST: { Bench } = {}
for index, definition in DEFINITIONS do
	table.insert(LIST, {
		Index = index,
		Name = definition[1],
		Requirement = definition[2],
		Gain = definition[3],
		Color = Color3.fromHex(definition[4]),
	})
end

local Module = {}

Module.List = LIST
Module.REP_INTERVAL = 1

function Module.get(index: number): Bench
	const bench = LIST[index]
	if not bench then
		error(`Unknown bench {index}`)
	end
	return bench
end

return Module
