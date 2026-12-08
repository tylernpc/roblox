-- Format (ModuleScript) -> ReplicatedStorage
-- Number formatting for UI.

local Format = {}

-- 1234567 -> "1,234,567"
function Format.commas(n)
	local digits = tostring(math.floor(n))
	return (digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

-- 2.94 -> "2.9"
function Format.oneDecimal(n)
	return string.format("%.1f", n)
end

-- 1234 -> "$1,234"
function Format.cash(n)
	return "$" .. Format.commas(n)
end

return Format
