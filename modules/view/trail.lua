-- След клинка: готовая поверхность на каждый удар (assets/models/fx/trails.glb), шейдер показывает нужный кусок.
local meta = require("data.gen.anim_meta")
local M = {}
local TINT = { cut = vmath.vector4(1, 0.97, 0.88, 1), pierce = vmath.vector4(0.92, 0.98, 1, 1), blunt = vmath.vector4(1, 0.90, 0.72, 1) }
local HOT = vmath.vector4(1, 0.62, 0.16, 1)
local ids

local function names()
	if ids then return ids end
	ids = {}
	for _, fam in ipairs({ "1h", "2h", "dual" }) do
		for _, d in ipairs({ "right", "left", "over", "thrust" }) do ids[#ids + 1] = fam .. "_" .. d end
	end
	return ids
end

function M.new(f, parent)
	if not f then return nil end
	local ok, id = pcall(factory.create, f)
	if not ok or not id then return nil end
	go.set_parent(id, parent, false)
	local t = { id = id, url = msg.url(nil, id, "model"), a = 0 }
	for _, n in ipairs(names()) do pcall(model.set_mesh_enabled, t.url, "trail_" .. n, false) end
	msg.post(id, "disable")
	return t
end

function M.hide(t)
	if t and t.shown then t.shown = false msg.post(t.id, "disable") end
end

--- v — вид бойца, u — боец.
function M.update(t, v, u, dt)
	if not t then return end
	local s = u.state
	local clip = v.up.clip
	local m = clip and meta[clip]
	if s == "swing" and m and m.hit then
		if t.key ~= u.swing_id then
			t.key = u.swing_id
			if t.clip then model.set_mesh_enabled(t.url, "trail_" .. t.clip, false) end
			t.clip = clip
			model.set_mesh_enabled(t.url, "trail_" .. clip, true)
			go.set(t.url, "tint", (u.charge or 0) > 0.6 and HOT or TINT[u.st.weapon.type])
			t.a = 1
			if not t.shown then t.shown = true msg.post(t.id, "enable") end
		end
	elseif t.shown then
		t.a = t.a - dt * 5
		if t.a <= 0 then M.hide(t) return end
	else return end
	local w = u.st.weapon
	go.set(t.url, "trail", vmath.vector4(v.up.k or 0, 0.22, math.max(0.5, w.reach - 0.75), t.a * 0.85))
end

return M
