-- Бой на экране: ставит бойцов, показывает удары, звук, тряску, стоп-кадры. Правила — в modules/battle/*.
local app = require("modules.app")
local cam = require("modules.view.camera")
local fighter = require("modules.view.fighter")
local fx = require("modules.view.fx")
local trail = require("modules.view.trail")
local sets = require("modules.view.sets")
local audio = require("modules.platform.audio")
local C = require("modules.battle.combat")
local i18n = require("modules.platform.i18n")
local items = require("data.items_db")

local M = {}
local free, views, shots, vents = {}, {}, {}, {}
local match
local stop_t, slow_t, slow_k = 0, 0, 1
local FACTORY = {}
local crowd, crowd_set = 0.15, -1 -- рёв трибун и то, что уже передано декорации

function M.init(f) FACTORY = f end

local function take_view()
	local v = table.remove(free)
	if v then msg.post(v.root, "enable") msg.post(v.lo.id, "enable") msg.post(v.up.id, "enable") return v end
	v = fighter.new(FACTORY.root, FACTORY.body)
	v.trail = trail.new(FACTORY.trail, v.up.id)
	return v
end

local function drop_view(v)
	msg.post(v.lo.id, "disable") msg.post(v.up.id, "disable") msg.post(v.root, "disable")
	trail.hide(v.trail)
	free[#free + 1] = v
end
M.take_view, M.drop_view = take_view, drop_view

--- Чистый вид: бойца могли убрать в любом состоянии.
function M.fresh(v)
	v.lo.clip, v.up.clip, v.fade, v.flash_t, v.hand, v.shield_gone, v.net_out, v.parry_t, v.hit_t, v.mood, v.relax, v.death = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
	v.lo.hip, v.up.hip = vmath.vector3(), vmath.vector3()
	local z = vmath.vector4(0)
	for _, h in ipairs({ v.lo, v.up }) do go.set(h.url, "flash", z) go.set(h.url, "dissolve", z) end
	v.yaw, v.up_yaw = 0, 0
end

local function add(u)
	local v = take_view()
	M.fresh(v)
	fighter.dress(v, u.gear, u.look)
	views[u] = v
	return v
end

function M.start(m)
	M.stop()
	match = m
	stop_t, slow_t, crowd_set = 0, 0, -1
	for _, u in ipairs(m.w.units) do add(u) end
	for i, v in ipairs(m.w.vents) do
		local p = vmath.vector3(v.x, 0.1, v.z)
		vents[i] = { fire = factory.create(FACTORY.vent, p), warn = factory.create(FACTORY.vent_warn, p) }
	end
end

function M.stop()
	for _, v in pairs(views) do drop_view(v) end
	for _, id in pairs(shots) do go.delete(id) end
	for _, v in ipairs(vents) do go.delete(v.fire) go.delete(v.warn) end
	views, shots, vents, match = {}, {}, {}, nil
end

function M.view_of(u) return views[u] end

--- Время боя: стоп-кадр в момент удара, замедление на решающем.
function M.time_scale(dt)
	if stop_t > 0 then stop_t = stop_t - dt return 0.04 end
	if slow_t > 0 then slow_t = slow_t - dt return slow_k end
	return 1
end
function M.hitstop(t) stop_t = math.max(stop_t, t) end
function M.slowmo(t, k) slow_t, slow_k = t, k end

local function dist_gain(u)
	local p = match and match.player
	if not p or u == p then return 1 end
	local d = math.sqrt((u.x - p.x) ^ 2 + (u.z - p.z) ^ 2)
	return math.max(0.15, 1 - d / 16)
end

local function mid(a, b, k) return a.x + (b.x - a.x) * k, a.z + (b.z - a.z) * k end

-- Куда летят осколки: по ходу клинка.
local SIDE = { right = 1, left = -1 }
local function blade_dir(a, dir)
	local rx, rz = C.right(a.face)
	local fx_, fz = C.forward(a.face)
	local s = SIDE[dir]
	if s then return -rx * s + fx_ * 0.35, 0.25, -rz * s + fz * 0.35 end
	if dir == "over" then return fx_ * 0.4, -0.9, fz * 0.4 end
	return fx_, 0.2, fz
end

local H = {}
function H.hit(e)
	local u, a, p = e.unit, e.by, match.player
	local v = views[u]
	local top = 1.25 * u.scale
	if e.dot then
		if e.how == "fire" then fx.play("burn", u.x, top * 0.8, u.z) end
		if u == p then app.hurt = math.min(1, (app.hurt or 0) + 0.2) end
		return
	end
	local mine, me = a == p, u == p
	local gain = (mine or me) and 1 or dist_gain(u) * 0.8
	if e.how == "blade" or e.how == "shot" then
		local x, z = u.x, u.z
		if a then x, z = mid(u, a, 0.28) end
		local dx, dy, dz = 0, 1, 0
		if e.how == "shot" then dx, dy, dz = e.dx or 0, 2, e.dz or 0 elseif a then dx, dy, dz = blade_dir(a, e.dir) end
		local big = e.big or e.head or (e.charge or 0) > 0.7
		fx.play(big and "hit_big" or "hit", x, e.head and 1.7 * u.scale or top, z, dx, dy, dz)
		audio.play(big and "hit_big" or "hit", gain, e.kind == "blunt" and 0.85 or 1)
		if mine then
			M.hitstop(big and 0.085 or 0.05)
			cam.shake(big and 0.42 or 0.24)
			cam.kick(-dx * 0.05, -dy * 0.04, -dz * 0.05)
		end
	elseif e.how == "kick" or e.how == "bash" or e.how == "wall" then
		fx.play("dust", u.x, 0.9, u.z)
		audio.play("kick", gain)
		if mine then M.hitstop(0.045) cam.shake(0.28) end
	elseif e.how == "spikes" then
		fx.play("hit_big", u.x, top, u.z)
		audio.play("hit_big", gain)
		if mine or me then M.hitstop(0.12) cam.shake(0.6) end
	elseif e.how == "fire" then
		fx.play("burn", u.x, top * 0.7, u.z)
		audio.play("fire", gain)
	end
	if me then
		app.hurt = math.min(1, (app.hurt or 0) + 0.35 + e.dmg / 60)
		if a and a ~= p then app.hurt_from = { x = a.x, z = a.z, t = 0.8 } end
		cam.shake(math.min(0.7, 0.25 + e.dmg / 70))
	end
	if mine and e.dmg >= 1 then
		app.float(u.x, 1.95 * u.scale, u.z, tostring(math.floor(e.dmg + 0.5)), (e.head or e.big or (e.charge or 0) > 0.7) and "crit" or "dmg")
	elseif me then app.float(u.x, 1.95, u.z, "-" .. math.floor(e.dmg + 0.5), "me") end
end

function H.block(e)
	local u, a, p = e.unit, e.by, match.player
	local x, z = u.x, u.z
	if a then x, z = mid(u, a, 0.38) end
	local fxn = (e.shield and u.gear and (u.gear.shield == "tire" or u.gear.shield == "scutum")) and "wood" or "sparks"
	local dx, dz = u.x - (a and a.x or 0), u.z - (a and a.z or 0)
	fx.play(fxn, x, 1.15 * u.scale, z, -dx, 1.2, -dz)
	audio.play(fxn == "wood" and "wood" or "metal", (a == p or u == p) and 1 or dist_gain(u) * 0.7, e.heavy and 0.8 or 1)
	if a == p or u == p then cam.shake(e.heavy and 0.35 or 0.2) M.hitstop(0.04) end
end

function H.parry(e)
	local u, a, p = e.unit, e.by, match.player
	local x, z = mid(u, a, 0.4)
	fx.play("parry", x, 1.3 * u.scale, z)
	audio.play("parry", (a == p or u == p) and 1 or dist_gain(u))
	if u == p then M.hitstop(0.11) cam.shake(0.4) app.float(u.x, 2.15, u.z, i18n.t("w_parry"), "good")
	elseif a == p then app.float(a.x, 2.15, a.z, i18n.t("w_parried"), "bad") end
end

function H.guard_break(e)
	fx.play("dust", e.unit.x, 1.1, e.unit.z)
	if e.by == match.player then app.float(e.unit.x, 2.1 * e.unit.scale, e.unit.z, i18n.t("w_break"), "good")
	elseif e.unit == match.player then app.float(e.unit.x, 2.1, e.unit.z, i18n.t("w_break"), "bad") end
end

function H.shield_break(e)
	fx.play("break", e.unit.x, 1.2, e.unit.z)
	audio.play("breaks", dist_gain(e.unit))
	cam.shake(0.4)
	if e.unit == match.player or e.by == match.player then app.float(e.unit.x, 2.1 * e.unit.scale, e.unit.z, i18n.t("w_shield"), e.by == match.player and "good" or "bad") end
end

function H.swing(e)
	local w = e.unit.st.weapon.w
	audio.play(w >= 3 and "swing_big" or "swing", e.unit == match.player and 1 or dist_gain(e.unit) * 0.5, w == 1 and 1.1 or 1)
end
function H.kick(e) audio.play("swing", dist_gain(e.unit) * 0.6, 0.8) end
function H.kicked(e) if e.by == match.player then cam.shake(0.3) end end
function H.dodge(e) fx.play("dust", e.unit.x, 0.15, e.unit.z, nil, nil, nil, 0.7) audio.play("dash", dist_gain(e.unit)) end
function H.evade(e) if e.unit == match.player then app.float(e.unit.x, 2.1, e.unit.z, i18n.t("w_dodge"), "good") M.slowmo(0.25, 0.45) end end
function H.down(e) fx.play("slam", e.unit.x, 0.2, e.unit.z, nil, nil, nil, 0.7) audio.play("fall", dist_gain(e.unit)) end
function H.spiked(e) if e.by == match.player then app.float(e.unit.x, 2.3, e.unit.z, i18n.t("w_spikes"), "good") end end
function H.fall(e) audio.play("dash", 1, 0.6) end
function H.shot(e) audio.play(e.shot.kind == "bow" and "shot" or "swing", dist_gain(e.unit), e.shot.kind == "bow" and 1 or 0.75) end
function H.shot_land(e) fx.play("step", e.shot.x, math.max(0.1, e.shot.y), e.shot.z) audio.play("stick", 0.6) end
function H.netted(e) audio.play("dash", 1, 0.8) if e.by == match.player then app.float(e.unit.x, 2.1, e.unit.z, i18n.t("w_net"), "good") end end
function H.burnt(e) audio.play("fire", dist_gain(e.unit)) end
function H.pickup(e) if e.unit == match.player then audio.play("pickup") end end
function H.tired(e) if e.unit == match.player then app.tired = 0.5 audio.play("deny", 0.7) end end
function H.empty(e) if e.unit == match.player then audio.play("deny", 0.7) end end
function H.loaded(e) if e.unit == match.player then audio.play("stick", 0.9, 1.3) end end
function H.death(e)
	local u, a, p = e.unit, e.by, match.player
	local v = views[u]
	fx.play("death", u.x, 0.9, u.z)
	audio.play("fall", dist_gain(u))
	if a == p and u ~= p then
		M.hitstop(0.12)
		cam.shake(0.5)
		audio.play("cheer", 0.7)
		if e.how == "pit" then app.float(u.x, 1.2, u.z, i18n.t("w_pit"), "good") end
	end
	M.crowd(u.team ~= 1 and 0.9 or 0.35)
	if v then v.gone_in = 3.2 end
end
function H.gone(e)
	local v = views[e.unit]
	if v then drop_view(v) views[e.unit] = nil end
end
function H.clear()
	for u, v in pairs(views) do drop_view(v) views[u] = nil end
	for p, id in pairs(shots) do go.delete(id) shots[p] = nil end
	for _, u in ipairs(match.w.units) do add(u) end
end
function H.shot_end(e)
	if not e.shot.rest and shots[e.shot] then go.delete(shots[e.shot]) shots[e.shot] = nil end
end

function M.on_event(e)
	if e.unit and views[e.unit] then fighter.on_event(views[e.unit], e) end
	local h = H[e.type]
	if h then h(e) end
end

-- ================================================================= ТРИБУНЫ
function M.crowd(n) crowd = math.max(crowd, n) end
function M.crowd_level() return crowd end
local function update_crowd(dt)
	crowd = crowd + (0.15 - crowd) * (1 - math.exp(-0.7 * dt))
	if math.abs(crowd - crowd_set) > 0.02 then
		crowd_set = crowd
		sets.cheer(crowd)
	end
end

-- =============================================================== СНАРЯДЫ
local FLY = { bow = "bolt", throw = "javelin", net = "netball" }
local function sync_shots()
	local w = match.w
	for _, p in ipairs(w.shots) do
		local id = shots[p]
		if not id then
			id = factory.create(FACTORY[FLY[p.kind]], vmath.vector3(p.x, p.y, p.z))
			shots[p] = id
		end
		go.set_position(vmath.vector3(p.x, p.y, p.z), id)
		if p.fly then
			local flat = math.sqrt(p.vx * p.vx + p.vz * p.vz)
			go.set_rotation(vmath.quat_rotation_y(math.atan2(p.vx, p.vz)) * vmath.quat_rotation_x(-math.atan2(p.vy, flat)), id)
		elseif not p.laid then
			p.laid = true
			go.set_rotation(vmath.quat_rotation_y(math.atan2(p.vx, p.vz)) * vmath.quat_rotation_x(0.55), id)
		end
	end
	for p, id in pairs(shots) do
		if not p.fly and not p.rest then go.delete(id) shots[p] = nil
		elseif p.rest then
			local here = false
			for _, q in ipairs(w.shots) do if q == p then here = true end end
			if not here then go.delete(id) shots[p] = nil end
		end
	end
end

local function sync_vents()
	for i, v in ipairs(vents) do
		local ph = C.vent_phase(match.w, i)
		if ph ~= v.phase then
			local on, off = ph == "fire" and v.fire or ph == "warn" and v.warn, v.on
			if off then particlefx.stop(msg.url(nil, off, "fx")) end
			if on then particlefx.play(msg.url(nil, on, "fx")) end
			v.on, v.phase = on or nil, ph
			if ph == "fire" then audio.play("fire", 0.35) end
		end
		fx.face(v.fire) fx.face(v.warn)
	end
end

--- dt — время боя в этом кадре (с учётом стоп-кадра).
function M.sync(dt, real_dt)
	if not match then return end
	for _, u in ipairs(match.w.units) do
		local v = views[u] or add(u)
		if u.st.ranged and u.st.ranged.kind == "net" then fighter.set_net(v, u.ammo > 0 and u.state ~= "throw") end
		if v.gone_in then
			v.gone_in = v.gone_in - dt
			if v.gone_in <= 0 and u ~= match.player and not v.fade then v.fade = 0 end
		end
		fighter.update(v, u, dt)
		trail.update(v.trail, v, u, dt)
		-- пыль из-под ног на бегу
		if u.alive and u.speed > 3.2 and u.state ~= "fall" then
			v.foot = (v.foot or 0) + u.speed * dt
			if v.foot > 1.7 then
				v.foot = 0
				fx.play("step", u.x, 0.08, u.z)
				if u == match.player then audio.play("step") end
			end
		end
	end
	sync_shots()
	sync_vents()
	update_crowd(real_dt)
end

return M
