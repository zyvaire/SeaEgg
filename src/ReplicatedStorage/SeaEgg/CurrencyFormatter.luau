--!strict
-- How amounts of Shells are written. Always rounds down, so nobody is shown a Shell they do not have. Prices round up.
local CurrencyFormatter = {}

local SUFFIXES = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

local function trimmed(value: number, places: number): string
	local scale = 10 ^ places
	local text = string.format(`%.{places}f`, math.floor(value * scale + 1e-6) / scale)
	return if places > 0 then (text:gsub("0+$", ""):gsub("%.$", "")) else text
end

-- 7.5, 999, 1.2K, 15.4K, 1.25M, 2.8B, 1.4T
function CurrencyFormatter.short(value: number): string
	if value ~= value or value <= 0 then
		return "0"
	elseif value < 1000 then
		return trimmed(value, if value < 100 then 1 else 0)
	end
	local step = math.floor(math.log10(value) / 3 + 1e-9)
	if value / 1000 ^ step >= 1000 then
		step += 1
	elseif value < 1000 ^ step then -- 999,999,999 is not a billion yet
		step -= 1
	end
	if step > #SUFFIXES then
		return string.format("%.2e", value)
	end
	-- Whole numbers divide exactly, so nothing just below a step is shown as having reached it.
	local whole = math.floor(value + 1e-6)
	local places = if step == 1 or whole / 1000 ^ step >= 100 then 1 else 2
	return trimmed(math.floor(whole / (1000 ^ step / 10 ^ places)) / 10 ^ places, places) .. SUFFIXES[step]
end

-- 24,500 while it is easy to read, then the short form.
function CurrencyFormatter.full(value: number): string
	if value >= 1_000_000 then
		return CurrencyFormatter.short(value)
	end
	local whole = math.floor(value + 1e-6)
	local tenths = math.floor((value - whole) * 10 + 1e-6)
	local grouped = tostring(whole):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return if tenths > 0 and value < 1000 then `{grouped}.{tenths}` else grouped
end

-- Every digit: 1,234,567. For what is still missing, where no rounding would be honest. A part of a Shell counts as a whole one.
function CurrencyFormatter.exact(value: number): string
	local digits = string.format("%.0f", math.ceil(value - 1e-6))
	return (digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- The short form where it says exactly the price, otherwise every digit. So a price never looks lower than it is.
function CurrencyFormatter.price(value: number): string
	if value >= 10_000 then
		local step = math.min(math.floor(math.log10(value) / 3 + 1e-9), #SUFFIXES)
		local places = if step == 1 or value / 1000 ^ step >= 100 then 1 else 2
		local unit = 1000 ^ step / 10 ^ places
		if value % unit == 0 then
			return CurrencyFormatter.short(value)
		end
	end
	return CurrencyFormatter.exact(value)
end

return CurrencyFormatter
