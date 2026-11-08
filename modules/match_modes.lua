-- Match mode manager. Built-in modes live in data/modes.lua; DLC/experiments can
-- register another handler here without touching scenes/arena/arena.script.
local M = {}

local modes = {}

function M.register(def)
	assert(def and def.id, "match_modes: id required")
	modes[def.id] = def
end

function M.get(id)
	return modes[id] or modes.tournament
end

function M.ids()
	local out = {}
	for id in pairs(modes) do out[#out + 1] = id end
	table.sort(out)
	return out
end

for _, def in pairs(require("data.modes")) do
	M.register(def)
end

return M
