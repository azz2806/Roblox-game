--!strict
const BiomeCatalog = require("./BiomeCatalog")

local Module = {}

-- The track runs along +X from the launch pad, one segment per biome
Module.TRACK_START_X = 40
Module.SEGMENT_LENGTH = 400
Module.TRACK_WIDTH = 140
-- Walls line the lane this many studs either side of the center line
Module.LANE_HALF_WIDTH = 20

Module.LAUNCH_PAD_CENTER = Vector3.new(0, 0, 0)
Module.LAUNCH_PAD_SIZE = 28
-- Players within this many studs of the pad center (flat distance) may throw
Module.LAUNCH_RADIUS = 18

-- Spawn and training share one fenced area directly behind the launch pad
Module.START_AREA_SIZE = Vector2.new(192, 130)
Module.START_AREA_CENTER =
	Vector3.new(Module.LAUNCH_PAD_CENTER.X - Module.LAUNCH_PAD_SIZE / 2 - Module.START_AREA_SIZE.X / 2, 0, 0)
Module.SPAWN_POSITION = Vector3.new(-40, 0, 0)
-- The aisle between the two rows of benches
Module.TRAINING_POSITION = Vector3.new(-100, 0, 0)

function Module.trackLength(): number
	return #BiomeCatalog.List * Module.SEGMENT_LENGTH
end

function Module.segmentStartX(biomeIndex: number): number
	return Module.TRACK_START_X + (biomeIndex - 1) * Module.SEGMENT_LENGTH
end

--[[
	Where on the track a bomb thrown this far lands. Biome distances grow
	geometrically while every segment has the same length, so the spot inside
	a segment follows BiomeCatalog.progressThrough.
]]
function Module.landingX(distance: number): number
	const biome = BiomeCatalog.forDistance(distance)
	const progress = BiomeCatalog.progressThrough(distance)
	-- Keeps the farthest throws inside the segment, short of the next sign
	const usable = 0.94
	return Module.segmentStartX(biome.Index) + (0.03 + progress * usable) * Module.SEGMENT_LENGTH
end

--[[
	The biome a point on the track belongs to, used to light the world as the
	camera travels. Points before the track count as the first biome.
]]
function Module.biomeIndexAtX(x: number): number
	const index = math.floor((x - Module.TRACK_START_X) / Module.SEGMENT_LENGTH) + 1
	return math.clamp(index, 1, #BiomeCatalog.List)
end

return Module
