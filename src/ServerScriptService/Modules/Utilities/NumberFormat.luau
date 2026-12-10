--!strict
const SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

local Module = {}

--[[
	Shortens a number for display: 1234 becomes "1.23K" and 5600000 becomes
	"5.6M". Numbers under 1000 keep up to one decimal place.
]]
function Module.abbreviate(value: number): string
	if value ~= value then
		return "0"
	end

	local sign = if value < 0 then "-" else ""
	local magnitude = math.abs(value)
	if magnitude < 1000 then
		local rounded = math.floor(magnitude * 10) / 10
		if rounded == math.floor(rounded) then
			return `{sign}{math.floor(rounded)}`
		end
		return `{sign}{rounded}`
	end

	local tier = math.min(math.floor(math.log10(magnitude) / 3), #SUFFIXES - 1)
	local scaled = magnitude / 10 ^ (tier * 3)
	local text = string.format("%.2f", math.floor(scaled * 100) / 100)
	text = string.gsub(text, "%.?0+$", "")
	return `{sign}{text}{SUFFIXES[tier + 1]}`
end

function Module.distance(meters: number): string
	return `{Module.abbreviate(meters)}m`
end

--[[
	Formats seconds as "m:ss", or "h:mm:ss" from one hour up.
]]
function Module.duration(seconds: number): string
	local total = math.max(0, math.floor(seconds))
	local hours = total // 3600
	local minutes = (total % 3600) // 60
	local remainder = total % 60
	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, remainder)
	end
	return string.format("%d:%02d", minutes, remainder)
end

--[[
	Formats a "1 in N" chance, such as "1 in 1.5K".
]]
function Module.oneIn(oneIn: number): string
	return `1 in {Module.abbreviate(oneIn)}`
end

return Module
