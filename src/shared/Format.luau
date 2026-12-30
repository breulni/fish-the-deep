-- Numbers as short text for the interface.
local Format = {}

local UNITS = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }

-- 950 -> "950", 12500 -> "12.5K"
function Format.short(value: number): string
	for _, unit in UNITS do
		if value >= unit[1] * (if unit[1] == 1e3 then 10 else 1) then
			local text = string.format("%.1f", math.floor(value / unit[1] * 10) / 10)
			return (string.gsub(text, "%.0$", "")) .. unit[2]
		end
	end
	return Format.commas(value)
end

-- 12500 -> "12,500"
function Format.commas(value: number): string
	local text = tostring(math.floor(value))
	local count
	repeat
		text, count = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
	until count == 0
	return text
end

-- 0.35 -> "0.35 kg", 120.4 -> "120 kg"
function Format.weight(kg: number): string
	if kg < 10 then
		return string.format("%.2f kg", kg)
	elseif kg < 100 then
		return string.format("%.1f kg", kg)
	end
	return Format.commas(kg) .. " kg"
end

-- 2.5 -> "2.5%", 0.05 -> "0.05%"
function Format.percent(value: number): string
	local text = string.format(if value < 0.1 then "%.3f" else "%.2f", value)
	text = string.gsub(text, "0+$", "")
	return (string.gsub(text, "%.$", "")) .. "%"
end

-- "Opal Titan" -> "an Opal Titan"
function Format.article(name: string): string
	return (if string.find(name, "^[AEIOUaeiou]") then "an " else "a ") .. name
end

-- 95 -> "1:35"
function Format.time(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	if seconds >= 3600 then
		return string.format("%dh %dm", seconds // 3600, seconds % 3600 // 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return Format
