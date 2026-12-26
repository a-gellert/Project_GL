-- Декорации: арены и лагерь грузятся по одной, прошлая выгружается.
local M = {}
local cur, ids, loading
local camp_meta = require("data.gen.camp_meta")

function M.init() end

local function clear()
	if ids then for _, id in ipairs(ids) do go.delete(id) end end
	ids = nil
	if cur then pcall(factory.unload, "/sets#" .. cur) end
	cur = nil
end

--- Показать декорацию; done — когда она на месте.
function M.show(name, done)
	if cur == name then if done then done() end return end
	loading = name
	local url = "/sets#" .. name
	factory.load(url, function(_, _, ok)
		if loading ~= name then return end
		clear()
		cur, ids = name, {}
		if ok then
			ids[1] = factory.create(url)
			if name ~= "camp" then
				local rad = require("data.gen.arena_meta")[name]
				local g = rad.gate_r or rad.radius + 0.3
				ids[2] = factory.create("/sets#gate", vmath.vector3(0, 0, -g))
				ids[3] = factory.create("/sets#gate", vmath.vector3(0, 0, g), vmath.quat_rotation_y(math.pi))
			end
		else print("ERROR: не загрузилась сцена " .. name) end
		if done then done() end
	end)
end

--- Ворота, из которых выходят соперники: решётка ползёт вверх или падает.
function M.gate(open, now)
	local id = ids and ids[2]
	if not id then return end
	go.cancel_animations(id, "position.y")
	if now then local p = go.get_position(id) p.y = open and 3.6 or 0 go.set_position(p, id)
	else go.animate(id, "position.y", go.PLAYBACK_ONCE_FORWARD, open and 3.6 or 0, open and go.EASING_INOUTQUAD or go.EASING_OUTBOUNCE, open and 0.9 or 0.7) end
end

function M.crowd() return ids and ids[1] and msg.url(nil, ids[1], "crowd") end
function M.podium() return camp_meta.platform and camp_meta.platform.h or 0 end
M.camp_meta = camp_meta

return M
