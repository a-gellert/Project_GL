-- Skeletal character animation for the Shieldwall model.
--
-- The GLB owns the clips; this module only maps gameplay state to one of the
-- baked clips and keeps the cheap root-level motion (lean, twist, bob,
-- squash, contact shadow) that makes hits and dashes read well.
local palette = require("modules.palette")

local M = {}

local RAD = math.pi / 180
local WHITE = vmath.vector4(1, 1, 1, 1)

local function lerp(a, b, t) return a + (b - a) * t end
local function clamp01(t) return t < 0 and 0 or (t > 1 and 1 or t) end
local function clamp(v, a, b) return v < a and a or (v > b and b or v) end
local function ease_out(t) return 1 - (1 - t) * (1 - t) end

local function quat_yx(yaw_deg, pitch_deg)
	return vmath.quat_rotation_y(yaw_deg * RAD) * vmath.quat_rotation_x(pitch_deg * RAD)
end

local function play(view, anim, loop, force)
	if view.anim == anim and not force then return end
	view.anim = anim
	model.play_anim(view.model, anim,
		loop and go.PLAYBACK_LOOP_FORWARD or go.PLAYBACK_ONCE_FORWARD,
		{ blend_duration = 0.10 })
end

local function pick_anim(u)
	local s = u.state or "idle"
	if s == "dead" then return "death", false end
	if s == "attack" then
		local combo = u.combo or 1
		local style = u.cur_style
		if style == "overhead" or combo >= 4 then return "attack_heavy", false end
		if combo == 3 then return "attack_3", false end
		if combo == 2 then return "attack_2", false end
		return "attack_1", false
	elseif s == "throw" then
		return "throw", false
	elseif s == "aim" then
		return "aim", true
	elseif s == "block" or s == "parry" then
		return "block", true
	elseif s == "kick" then
		return "kick", false
	elseif s == "stagger" then
		return "hit", false
	elseif s == "dash" then
		return "dash", false
	elseif s == "charge" then
		return "run", true
	end
	local speed = u.cur_speed or 0
	if speed > 2.6 then return "run", true end
	if speed > 0.2 then return "walk", true end
	return "idle", true
end

local function set_telegraph(view, on)
	if view.telegraph == on then return end
	view.telegraph = on
	if (view.flash or 0) > 0 then return end
	go.set(view.model, "tint", on and palette.get("telegraph") or WHITE)
end
M.set_telegraph = set_telegraph

-- World-space sun is (0.45, 0.82, 0.35); the shadow pools slightly away from
-- it.  Convert that world offset back into the character's local space.
local function place_shadow(view, u, twist_deg, lift)
	local off = vmath.rotate(vmath.quat_rotation_y(-(u.face or 0) - (twist_deg or 0) * RAD),
		vmath.vector3(-0.30, 0, -0.22))
	if view.ids.shadow_soft then
		go.set_position(vmath.vector3(off.x, 0.012, off.z), view.ids.shadow_soft)
	end
	if view.ids.shadow then
		go.set_position(vmath.vector3(off.x, 0.024, off.z), view.ids.shadow)
	end
	local lift_k = math.max(0, lift or 0)
	local s_scale = 1.0 + lift_k * 0.22
	if view.ids.shadow then
		go.set_scale(vmath.vector3(1.12 * s_scale, 1, 1.46 * s_scale), view.ids.shadow)
	end
	if view.ids.shadow_soft then
		go.set_scale(vmath.vector3(1.75 * s_scale, 1, 2.15 * s_scale), view.ids.shadow_soft)
	end
end

local function hit_lean(u)
	local dx, dz = u.hit_dx or 0, u.hit_dz or 0
	if dx == 0 and dz == 0 then return 0, 0 end
	local fx, fz = -math.sin(u.face or 0), -math.cos(u.face or 0)
	local rx, rz = -fz, fx
	local back = (fx * dx + fz * dz)
	local side = (rx * dx + rz * dz)
	return math.max(-1, math.min(1, back)), math.max(-1, math.min(1, side))
end

function M.animate(view, u, dt)
	view.anim_time = (view.anim_time or 0) + dt
	local state = u.state or "idle"
	local speed = u.cur_speed or 0
	local moving = speed > 0.2
	u.walk_phase = (u.walk_phase or 0) + dt * (4.0 + speed * 2.4) * math.min(speed, 1.8)

	local anim, loop = pick_anim(u)
	local force = false
	if state == "attack" and view.last_state ~= "attack" then force = true end
	if state == "attack" and (u.t or 0) < (view.last_t or 0) then force = true end
	if state == "dead" and view.last_state ~= "dead" then force = true end
	play(view, anim, loop, force)
	view.last_state = state
	view.last_t = u.t or 0

	local rate = 1.0
	if anim == "walk" then
		rate = clamp(speed / 2.2, 0.7, 1.5)
	elseif anim == "run" then
		rate = clamp(speed / 3.2, 0.8, 1.6)
	end
	if view.playback_rate ~= rate then
		view.playback_rate = rate
		go.set(view.model, "playback_rate", rate)
	end

	-- Movement in local character space, used for lean/tilt only.
	local face = u.face or 0
	local fx, fz = -math.sin(face), -math.cos(face)
	local rx, rz = -fz, fx
	local move_fwd, move_side = 0, 0
	if speed > 0.05 then
		move_fwd = ((u.vx or 0) * fx + (u.vz or 0) * fz) / speed
		move_side = ((u.vx or 0) * rx + (u.vz or 0) * rz) / speed
	end

	local walk_k = math.min(speed / 3.8, 1)
	local stride = math.sin(u.walk_phase)
	local lean, tilt, twist, bob = 0, 0, 0, 0
	local sq_x, sq_y, sq_z = 1, 1, 1

	if state == "idle" or state == "recover" then
		local breathe = math.sin(view.anim_time * 2.1)
		sq_y = 1 + breathe * 0.008
		if moving then
			local step = math.abs(math.cos(u.walk_phase))
			bob = step * 0.035 * walk_k
			lean = -move_fwd * math.min(speed * 3.6, 14)
			tilt = math.sin(u.walk_phase) * 2.0 * walk_k + move_side * 6 * walk_k
			twist = math.sin(u.walk_phase) * 3 * walk_k - move_side * 4 * walk_k
			sq_y = sq_y - step * 0.025 * walk_k
			sq_x = 1 + step * 0.012 * walk_k
			sq_z = 1 + step * 0.012 * walk_k
		end
	elseif state == "attack" then
		local p = clamp01((u.t or 0) / math.max(0.01, (u.cur_windup or 0.2) + (u.cur_recovery or 0.3)))
		twist = lerp(14, -18, ease_out(p))
		lean = math.sin(p * math.pi) * 6
		sq_y = 1 - math.sin(p * math.pi) * 0.03
	elseif state == "block" then
		lean = -5
		sq_y = 0.97
		sq_x, sq_z = 1.03, 1.03
	elseif state == "parry" then
		lean = -7
		tilt = 4
		sq_y = 0.97
	elseif state == "stagger" then
		local dur = u.state_dur or 0.28
		local p = clamp01((u.t or 0) / math.max(0.01, dur))
		local back, side = hit_lean(u)
		lean = lerp(18 + back * 10, 2, p)
		tilt = side * 10 * (1 - p * 0.4)
		sq_y = lerp(0.9, 1, p)
		sq_x = lerp(1.08, 1, p)
		sq_z = lerp(1.08, 1, p)
	elseif state == "dash" then
		local p = clamp01((u.t or 0) / (u.state_dur or 0.22))
		lean = lerp(-26, -6, p)
		sq_y = 0.9
		sq_z = 1.1
	elseif state == "charge" then
		lean = -14
		sq_y = 0.94
		sq_z = 1.08
	elseif state == "dead" then
		lean, tilt, twist, bob = 0, 0, 0, 0
		sq_x, sq_y, sq_z = 1, 1, 1
	end

	local telegraph = (state == "attack" or state == "throw" or state == "charge" or state == "kick")
		and u.team ~= 1 and (u.t or 0) < (u.cur_windup or 0)
	set_telegraph(view, telegraph)

	local q = vmath.quat_rotation_y((face + twist * RAD))
		* vmath.quat_rotation_x(lean * RAD)
		* vmath.quat_rotation_z(tilt * RAD)
	go.set_rotation(q, view.root)

	local shadow_q = vmath.quat_rotation_z(-tilt * RAD)
		* vmath.quat_rotation_x(-lean * RAD)
		* vmath.quat_rotation_y(-twist * RAD)
	if view.ids.shadow then go.set_rotation(shadow_q, view.ids.shadow) end
	if view.ids.shadow_soft then go.set_rotation(shadow_q, view.ids.shadow_soft) end
	place_shadow(view, u, twist, bob)

	local s = view.scale or 1
	go.set_scale(vmath.vector3(s * sq_x, s * (sq_y + bob), s * sq_z), view.root)
end

function M.idle_loop(view, u, dt)
	u.t = (u.t or 0) + dt
	local cycle = (u.cur_windup or 0.4) + (u.cur_recovery or 0.6) + 1.2
	if u.t > cycle then
		u.t = 0
		u.combo = (u.combo % 3) + 1
	end
	if u.t < (u.cur_windup or 0.4) + (u.cur_recovery or 0.6) then
		u.state = "attack"
	else
		u.state = "idle"
	end
	M.animate(view, u, dt)
end

return M
