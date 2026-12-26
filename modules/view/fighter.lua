-- Как боец выглядит и движется. Модель стоит дважды: «низ» играет шаги, «верх» — удар, защиту, бросок;
-- поэтому можно рубить и закрываться на бегу. Половины совмещаются по тазу (data/gen/anim_meta.lua).
-- Кадр анимации задаёт сама игра (cursor): клинок на экране там же, где в расчёте удара.
local items = require("data.items_db")
local meta = require("data.gen.anim_meta")
local parts = require("data.gen.fighter_parts")

local M = {}

local LOWER = { body = true, legs = true, boots = true }
local FULL_FACE = { welding = true, gasmask = true, warlord = true }
local NO_BEARD = { welding = true, gasmask = true, warlord = true, hockey = true, bucket = true, murmillo = true }

local ONCE, LOOP = go.PLAYBACK_ONCE_FORWARD, go.PLAYBACK_LOOP_FORWARD
local H_CURSOR, H_FLASH, H_DISS = hash("cursor"), hash("flash"), hash("dissolve")
local NONE = vmath.vector4(0)
local names_lo, names_up = {}, {}
for name in pairs(parts) do
	local lower = name == "body_lower" or name:sub(1, 5) == "legs_" or name:sub(1, 6) == "boots_"
	local t = lower and names_lo or names_up
	t[#t + 1] = name
end

local function rgb(hex)
	return vmath.vector4(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, 1)
end
M.rgb = rgb

local function wrap(a)
	while a > math.pi do a = a - 2 * math.pi end
	while a < -math.pi do a = a + 2 * math.pi end
	return a
end

-- ============================================================== СОЗДАНИЕ
function M.new(root_factory, body_factory)
	local v = { on = {}, root = factory.create(root_factory) }
	for _, half in ipairs({ "lo", "up" }) do
		local id = factory.create(body_factory)
		go.set_parent(id, v.root, false)
		v[half] = { id = id, url = msg.url(nil, id, "model"), hip = vmath.vector3(), from = vmath.vector3(), blend = 0, t = 0 }
		for _, name in ipairs(names_lo) do model.set_mesh_enabled(v[half].url, name, false) end
		for _, name in ipairs(names_up) do model.set_mesh_enabled(v[half].url, name, false) end
	end
	return v
end

function M.delete(v)
	go.delete(v.lo.id) go.delete(v.up.id) go.delete(v.root)
end

local function show(v, name, on)
	if not parts[name] or (v.on[name] or false) == on then return end
	v.on[name] = on
	local lower = name == "body_lower" or name:sub(1, 5) == "legs_" or name:sub(1, 6) == "boots_"
	model.set_mesh_enabled(lower and v.lo.url or v.up.url, name, on)
end

local function tint(v, look)
	local L = items.look
	local set = {
		skin_tint = rgb(L.skin[look.skin or 1] or L.skin[1]),
		hair_tint = rgb(L.hair_color[look.hair_color or 1] or L.hair_color[1]),
		cloth_tint = rgb(L.cloth[look.cloth or 1] or L.cloth[1]),
		accent_tint = rgb(L.accent[look.accent or 1] or L.accent[1]),
	}
	for k, c in pairs(set) do
		go.set(v.lo.url, k, c)
		go.set(v.up.url, k, c)
	end
end

--- Одеть: gear и look из профиля или из roster.lua.
function M.dress(v, gear, look)
	local want = { body_upper = true, body_lower = true, head = true }
	local helm = items.get("helm", gear.helm)
	if not (helm and FULL_FACE[gear.helm]) then want["face_" .. (look.face or "angry")] = true end
	if not helm and look.hair and look.hair ~= "none" then want["hair_" .. look.hair] = true end
	if look.beard and look.beard ~= "none" and not (helm and NO_BEARD[gear.helm]) then want["beard_" .. look.beard] = true end
	for _, slot in ipairs(items.ARMOR_SLOTS) do
		local it = items.get(slot, gear[slot])
		if it then want[it.mesh] = true end
	end
	v.weapon, v.shield, v.ranged = {}, nil, nil
	local w = items.weapons[gear.weapon or ""]
	if w then
		for _, m in ipairs(w.mesh) do want[m] = true v.weapon[#v.weapon + 1] = m end
		v.fam = w.grip == "2h" and "2h" or w.grip == "dual" and "dual" or "1h"
	else v.fam = "1h" end
	v.grip = w and w.grip
	local s = items.can_hold_shield(gear.weapon) and items.shields[gear.shield or ""]
	if s then want[s.mesh] = true v.shield = s.mesh end
	local r = items.ranged[gear.ranged or ""]
	if r then
		v.ranged, v.ranged_kind = r.mesh, r.kind
		if r.kind == "net" and not s and v.fam == "1h" then want[r.mesh] = true v.net_idle = true else v.net_idle = false end
	end
	for name in pairs(parts) do show(v, name, want[name] == true) end
	tint(v, look)
	v.hand = nil
	v.gear, v.look = gear, look
end

--- Что в руках: "main" — оружие, "ranged" — дротик или арбалет.
local function hold(v, what)
	if v.hand == what then return end
	v.hand = what
	local main = what == "main"
	for _, m in ipairs(v.weapon) do show(v, m, main or (v.ranged_kind == "net")) end
	if v.shield then show(v, v.shield, (main or v.ranged_kind ~= "bow") and not v.shield_gone) end
	if v.ranged then show(v, v.ranged, not main or (v.net_idle and not v.net_out)) end
end

function M.lose_shield(v)
	v.shield_gone = true
	if v.shield then show(v, v.shield, false) end
end

function M.set_net(v, has)
	v.net_out = not has
	if v.net_idle then show(v, v.ranged, has) end
end

function M.flash(v, r, g, b, k)
	v.flash_t, v.flash_c = 0.14, vmath.vector4(r, g, b, k or 0.8)
end

-- ============================================================== АНИМАЦИЯ
local tmp = vmath.vector3()
local function hips_at(clip, k)
	local m = meta[clip]
	local h, n = m.hips, #m.hips / 3
	local f = math.max(0, math.min(1, k)) * m.dur * m.fps
	local i = math.floor(f)
	if i >= n - 1 then i = n - 1 f = i end
	local j = math.min(n - 1, i + 1)
	local a = f - i
	tmp.x = h[i * 3 + 1] + (h[j * 3 + 1] - h[i * 3 + 1]) * a
	tmp.y = h[i * 3 + 2] + (h[j * 3 + 2] - h[i * 3 + 2]) * a
	tmp.z = h[i * 3 + 3] + (h[j * 3 + 3] - h[i * 3 + 3]) * a
	return tmp
end

-- Включить клип; повтор того же клипа с ключом key перезапускает его (второй удар подряд).
local function play(h, clip, blend, key)
	if h.clip == clip and h.key == key then return end
	h.from.x, h.from.y, h.from.z = h.hip.x, h.hip.y, h.hip.z
	h.clip, h.key, h.blend, h.t = clip, key, h.clip and blend or 0, 0
	model.play_anim(h.url, hash(clip), meta[clip].loop and LOOP or ONCE, { blend_duration = h.blend, playback_rate = 0 })
end

local function place(h, k, dt)
	h.t = h.t + dt
	k = math.max(0, math.min(0.9999, k))
	h.k = k
	go.set(h.url, H_CURSOR, k)
	local p = hips_at(h.clip, k)
	local b = h.blend > 0 and math.min(1, h.t / h.blend) or 1
	h.hip.x = h.from.x + (p.x - h.from.x) * b
	h.hip.y = h.from.y + (p.y - h.from.y) * b
	h.hip.z = h.from.z + (p.z - h.from.z) * b
end

local READY = 0.80 -- в какой доле пути до удара держится замах

-- Клип, доля и плавность перехода для верха (и для низа, если боец стоит).
local function action(v, u)
	local s, t = u.state, u.t
	if s == "up" or s == "ready" or s == "swing" or s == "back" then
		local clip = v.fam .. "_" .. (u.dir or "right")
		local m = meta[clip]
		local a, b, c = m.hit * READY / m.dur, m.hit_end / m.dur, 1
		local key = u.swing_id
		if s == "up" then
			local k = t / u.up_dur
			return clip, a * (1 - (1 - k) * (1 - k)), 0.07, key
		elseif s == "ready" then
			return clip, a - 0.012 + math.sin(t * 22) * 0.004 * (u.charge or 0), 0.07, key
		elseif s == "swing" then
			return clip, a + (b - a) * (t / u.swing_dur), 0.05, key
		end
		local k = math.min(1, t / u.dur)
		if u.bounced then
			local hit = (m.hit * 0.45 + m.hit_end * 0.55) / m.dur
			return clip, hit - (hit - a * 0.8) * (1 - (1 - k) * (1 - k)), 0.05, key
		end
		return clip, b + (c - b) * k, 0.05, key
	elseif s == "block" then
		if v.parry_t and v.parry_t > 0 then return "parry", 1 - v.parry_t / 0.34, 0.03, "p" end
		if v.hit_t and v.hit_t > 0 and u.shield then return "block_hit", 1 - v.hit_t / 0.3, 0.04, "h" end
		local clip = u.shield and "block_shield" or v.fam == "2h" and "block_2h" or "block_1h"
		return clip, (v.clock * 0.8 % 1), 0.09
	elseif s == "bash" then return "1h_bash", t / u.dur, 0.05, u.swing_id
	elseif s == "kick" then return "kick", math.min(1, t / u.dur), 0.06, u.swing_id
	elseif s == "dodge" then
		local r = u.dodge_rel or 0
		local clip = math.abs(r) < 0.8 and "dodge_f" or math.abs(r) > 2.35 and "dodge_b" or r > 0 and "dodge_l" or "dodge_r"
		return clip, t / 0.44, 0.05, u.swing_id
	elseif s == "stagger" then
		if u.dur < 0.5 then return (u.hits_no or 0) % 2 == 0 and "hit_a" or "hit_b", math.min(1, t / (u.dur + 0.12)), 0.04, u.swing_id end
		return "stagger", math.min(1, t / u.dur), 0.05, u.swing_id
	elseif s == "down" then return "knockdown", math.min(1, t / math.min(u.dur, 0.7)), 0.06, u.swing_id
	elseif s == "getup" then return "getup", math.min(1, t / u.dur), 0.08
	elseif s == "dead" then
		local clip = v.death or "death_a"
		return clip, math.min(1, t / meta[clip].dur), 0.06
	elseif s == "fall" then return "hit_b", 0.35 + math.sin(t * 20) * 0.08, 0.05
	elseif s == "aim" then
		if v.ranged_kind == "bow" then return "aim_bow", (v.clock * 0.6 % 1), 0.12 end
		local m = meta.throw
		return "throw", math.min(1, t / 0.30) * m.hit * 0.72 / m.dur, 0.08
	elseif s == "throw" then
		if v.ranged_kind == "bow" then return "shoot_bow", math.min(1, t / 0.45), 0.03 end
		local m = meta.throw
		local a = m.hit * 0.72 / m.dur
		return "throw", a + (1 - a) * math.min(1, t / (u.dur * 1.1)), 0.03
	elseif s == "reload" then return "reload_bow", math.min(1, t / u.dur), 0.1
	elseif s == "taunt" then return "taunt", math.min(1, t / u.dur), 0.1
	end
	if v.mood then return v.mood, (v.clock / meta[v.mood].dur) % 1, 0.2 end
	return nil
end

local WHOLE = { kick = true, dodge = true, stagger = true, down = true, getup = true, dead = true, fall = true, taunt = true }

--- Шаги: какой клип и куда повёрнуты ноги относительно взгляда.
local function steps(u)
	local sp = u.speed
	if sp < 0.35 then return nil, 0, 0 end
	local rel = wrap(math.atan2(u.vx, u.vz) - u.face)
	local a = math.abs(rel)
	local run = sp > 1.9
	if a < 1.2 then return run and "run_f" or "walk_f", rel * 0.85, sp / (run and 4.4 or 1.7) end
	if a > 1.95 then
		local back = wrap(rel + math.pi)
		return run and "run_b" or "walk_b", back * 0.85, sp / (run and 3.0 or 1.4)
	end
	if rel > 0 then return "strafe_l", rel - math.pi / 2, sp / 3.4 end
	return "strafe_r", rel + math.pi / 2, sp / 3.4
end

local qy = vmath.quat_rotation_y
--- Поставить бойца на место и показать нужный кадр. dt — время кадра (в стоп-кадре 0).
function M.update(v, u, dt)
	v.clock = (v.clock or (u.id or 0) * 0.37) + dt
	if v.parry_t then v.parry_t = v.parry_t - dt end
	if v.hit_t then v.hit_t = v.hit_t - dt end

	local lo, up = v.lo, v.up
	local clip, k, blend, key = action(v, u)
	local walk, yaw, rate = steps(u)
	if WHOLE[u.state] then walk = nil end
	local idle = v.relax and "idle_relax" or v.fam == "2h" and "idle_2h" or v.fam == "dual" and "idle_dual" or "idle_1h"

	v.step = ((v.step or 0) + (walk and rate * dt / meta[walk].dur or 0)) % 1
	v.idle = ((v.idle or v.clock) + dt / meta[idle].dur) % 1

	-- низ
	if walk then
		play(lo, walk, 0.14)
		place(lo, v.step, dt)
	elseif clip then
		play(lo, clip, blend, key)
		place(lo, k, dt)
	else
		play(lo, idle, 0.16)
		place(lo, v.idle, dt)
	end
	-- верх
	if clip then
		play(up, clip, blend, key)
		place(up, k, dt)
	elseif walk then
		play(up, walk, 0.14)
		place(up, v.step, dt)
	else
		play(up, idle, 0.16)
		place(up, v.idle, dt)
	end

	local target_yaw = walk and yaw or 0
	v.yaw = (v.yaw or 0) + wrap(target_yaw - (v.yaw or 0)) * (1 - math.exp(-14 * dt))
	-- на бегу без удара корпус чуть доворачивается за ногами
	local up_yaw = (not clip and walk) and v.yaw * 0.45 or 0
	v.up_yaw = (v.up_yaw or 0) + (up_yaw - (v.up_yaw or 0)) * (1 - math.exp(-12 * dt))

	local ql, qu = qy(v.yaw), qy(v.up_yaw)
	local shift = vmath.rotate(ql, lo.hip) - vmath.rotate(qu, up.hip)
	go.set_rotation(ql, lo.id)
	go.set_rotation(qu, up.id)
	go.set_position(shift, up.id)

	local y = u.y or 0
	go.set_position(vmath.vector3(u.x, y, u.z), v.root)
	go.set_rotation(qy(u.face), v.root)
	if v.scale ~= u.scale then v.scale = u.scale go.set_scale(u.scale, v.root) end

	hold(v, (u.state == "aim" or u.state == "throw" or u.state == "reload") and "ranged" or "main")

	if v.flash_t then
		v.flash_t = v.flash_t - dt
		local c = v.flash_t > 0 and vmath.vector4(v.flash_c.x, v.flash_c.y, v.flash_c.z, v.flash_c.w * v.flash_t / 0.14) or NONE
		go.set(lo.url, H_FLASH, c) go.set(up.url, H_FLASH, c)
		if v.flash_t <= 0 then v.flash_t = nil end
	end
	if v.fade then
		v.fade = v.fade + dt
		local c = vmath.vector4(math.min(1, v.fade / 0.9), 0, 0, 0)
		go.set(lo.url, H_DISS, c) go.set(up.url, H_DISS, c)
	end
end

--- События боя, которые видно на самом бойце.
function M.on_event(v, e)
	local t = e.type
	if t == "windup" or t == "bash" or t == "kick" or t == "dodge" or t == "down" then
		e.unit.swing_id = (e.unit.swing_id or 0) + 1
		if t == "dodge" then e.unit.dodge_rel = e.rel end
	elseif t == "hit" then
		if not e.dot then
			M.flash(v, 1, e.chip and 0.9 or 0.55, e.chip and 0.7 or 0.45, e.chip and 0.35 or 0.75)
			e.unit.hits_no = (e.unit.hits_no or 0) + 1
			e.unit.swing_id = (e.unit.swing_id or 0) + 1
		end
	elseif t == "block" then v.hit_t = 0.3
	elseif t == "parry" then v.parry_t = 0.34
	elseif t == "shield_break" then M.lose_shield(v)
	elseif t == "death" then
		v.death = e.how == "pit" and "death_b" or (e.big or e.dir == "over") and "death_c" or ((e.unit.id or 1) % 2 == 0 and "death_a" or "death_b")
	end
end

return M
