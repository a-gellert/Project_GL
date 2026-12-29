-- Декорации: арены и лагерь создаются по одной, прошлая удаляется. Свалка лежит в основном архиве,
-- остальное — в пакетах, которые докачиваются (modules/view/packs.lua, main/packs).
local packs = require("modules.view.packs")
local arena_meta = require("data.gen.arena_meta")
local camp_meta = require("data.gen.camp_meta")
local M = { camp_meta = camp_meta }
local PACK = { camp = "camp", dune_colosseum = "arenas", grand_reactor = "arenas" }
local cur, job
local ids = {}

local function pack_url(name) return msg.url("pack_" .. PACK[name] .. ":/pack#pack") end

local function clear()
	for _, id in pairs(ids) do go.delete(id) end
	ids = {}
	if cur and PACK[cur] then msg.post(pack_url(cur), "drop")
	elseif cur then factory.unload("/sets#" .. cur) end
	cur = nil
end

local function ready(j, ok)
	job, cur = nil, j.name
	if not ok then print("ERROR: не загрузилась сцена " .. j.name) end
	local a = arena_meta[j.name]
	if a then
		local g = a.gate_r or a.radius + 0.3
		ids.gate = factory.create("/sets#gate", vmath.vector3(0, 0, -g))
		ids.back = factory.create("/sets#gate", vmath.vector3(0, 0, g), vmath.quat_rotation_y(math.pi))
	end
	if j.done then j.done() end
end

--- Сцена уже скачана?
function M.have(name) return not PACK[name] or packs.have(PACK[name]) end

--- Показать декорацию; done — когда она на месте.
function M.show(name, done)
	if cur == name then if done then done() end return end
	local j = { name = name, done = done }
	job = j
	if PACK[name] then
		packs.need(PACK[name], function()
			if job ~= j then return end
			clear()
			msg.post(pack_url(name), "show", { name = name })
		end)
		return
	end
	factory.load("/sets#" .. name, function(_, _, ok)
		if job ~= j then return end
		clear()
		if ok then ids.set = factory.create("/sets#" .. name) end
		ready(j, ok)
	end)
end

local SET_ON = hash("set_on")
--- Сообщения main.script; true — было наше.
function M.message(id, m, sender)
	if packs.message(id, sender) then return true end
	if id ~= SET_ON then return false end
	if job and job.name == m.name then ready(job, m.ok) end
	return true
end

--- Ворота, из которых выходят соперники: решётка ползёт вверх или падает.
function M.gate(open, now)
	local id = ids.gate
	if not id then return end
	go.cancel_animations(id, "position.y")
	if now then local p = go.get_position(id) p.y = open and 3.6 or 0 go.set_position(p, id)
	else go.animate(id, "position.y", go.PLAYBACK_ONCE_FORWARD, open and 3.6 or 0, open and go.EASING_INOUTQUAD or go.EASING_OUTBOUNCE, open and 0.9 or 0.7) end
end

--- Насколько ревут трибуны, 0…1: зрители прыгают в шейдере.
function M.cheer(k)
	local v = vmath.vector4(k, 0, 0, 0)
	if cur and PACK[cur] then msg.post(pack_url(cur), "cheer", { v = v })
	elseif ids.set then pcall(go.set, msg.url(nil, ids.set, "crowd"), "cheer", v) end
end
function M.podium() return camp_meta.platform and camp_meta.platform.h or 0 end

return M
