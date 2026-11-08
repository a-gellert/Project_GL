-- Procedural character animation. Keeps the rig cheap (no skeletons, no clips)
-- while adding weight, anticipation and follow-through. Called by
-- modules/character_builder.lua every frame (near units) or every second frame.
local palette = require("modules.palette")

local M = {}

local RAD = math.pi / 180
local V_ONE = vmath.vector3(1, 1, 1)

local function lerp(a, b, t) return a + (b - a) * t end
local function clamp01(t) return t < 0 and 0 or (t > 1 and 1 or t) end
local function ease_out(t) return 1 - (1 - t) * (1 - t) end
local function ease_in_quad(t) return t * t end
local function ease_out_quad(t) return t * (2 - t) end
local function ease_in_cubic(t) return t * t * t end
local function ease_out_back(t, s)
	s = s or 1.4
	t = t - 1
	return t * t * ((s + 1) * t + s) + 1
end
local function shift(t, a, b) return clamp01((t - a) / math.max(0.001, b - a)) end

local function quat_yx(yaw_deg, pitch_deg)
	return vmath.quat_rotation_y(yaw_deg * RAD) * vmath.quat_rotation_x(pitch_deg * RAD)
end

-- Returns: r_yaw, r_pitch, l_yaw, l_pitch, twist, lean, tilt,
--          head_yaw, head_pitch, sq_x, sq_y, sq_z
local function attack_pose(u)
	local windup = u.cur_windup or 0.2
	local recovery = u.cur_recovery or 0.3
	local combo = u.combo or 1
	local style = u.cur_style
		or (combo >= 4 and "overhead")
		or (combo == 3 and "overhead")
		or (combo == 2 and "backhand")
		or "slash"
	local strike = recovery * 0.30
	local settle = math.max(0.01, recovery * 0.70)
	local t = u.t or 0

	if style == "overhead" then
		-- Overhead ground slam: tall wind-up, violent drop, heavy squash.
		if t < windup then
			local k = ease_out_back(t / windup, 1.2)
			return lerp(-15, 0, k), lerp(-35, 138, k), lerp(15, 0, k), lerp(-40, 126, k),
				lerp(0, 8, k), lerp(0, 22, k), 0, 0, lerp(0, -26, k),
				lerp(1, 0.86, k), lerp(1, 1.22, k), lerp(1, 0.86, k)
		elseif t < windup + strike then
			local p = (t - windup) / strike
			local k = ease_in_cubic(p)
			local down = lerp(138, -78, k)
			return 0, down, 0, lerp(126, -72, k), 0, lerp(22, -30, k), 0,
				0, lerp(-26, 30, k),
				lerp(0.86, 1.24, p), lerp(1.22, 0.72, p), lerp(0.86, 1.24, p)
		else
			local p = clamp01((t - windup - strike) / settle)
			local k = ease_out_quad(p)
			return lerp(0, -15, k), lerp(-78, -35, k), lerp(0, 15, k), lerp(-72, -40, k),
				lerp(0, 0, k), lerp(-30, 0, k), 0, 0, lerp(30, 0, k),
				lerp(1.24, 1, k), lerp(0.72, 1, k), lerp(1.24, 1, k)
		end
	end

	if style == "backhand" then
		-- Rising diagonal cleave, opposite arc to the first slash.
		if t < windup then
			local k = ease_out_quad(t / windup)
			return lerp(-15, 72, k), lerp(-35, -8, k), lerp(15, -26, k), lerp(-40, -30, k),
				lerp(0, 32, k), lerp(0, -10, k), lerp(0, 8, k),
				lerp(0, -20, k), 0,
				lerp(1, 1.05, k), lerp(1, 0.9, k), lerp(1, 1.06, k)
		elseif t < windup + strike then
			local p = (t - windup) / strike
			local k = ease_out_back(p, 1.5)
			return lerp(72, -104, k), lerp(-8, -72, p), lerp(-26, 34, p), lerp(-30, -18, p),
				lerp(32, -38, k), lerp(-10, 8, p), lerp(8, -9, p),
				lerp(-20, 18, p), 0,
				lerp(1.05, 0.92, p), lerp(0.9, 1.1, p), lerp(1.06, 1.02, p)
		else
			local p = clamp01((t - windup - strike) / settle)
			local k = ease_out_quad(p)
			return lerp(-104, -15, k), lerp(-72, -35, k), lerp(34, 15, k), lerp(-18, -40, k),
				lerp(-38, 0, k), lerp(8, 0, k), lerp(-9, 0, k), lerp(18, 0, k), 0,
				lerp(0.92, 1, k), lerp(1.1, 1, k), lerp(1.02, 1, k)
		end
	end

	if style == "thrust" then
		-- Coiled pull-back, then a committed forward stab.
		if t < windup then
			local k = ease_out_quad(t / windup)
			return lerp(-15, -34, k), lerp(-35, 78, k), lerp(15, 18, k), lerp(-40, 52, k),
				lerp(0, -26, k), lerp(0, 10, k), lerp(0, -6, k),
				lerp(0, 12, k), 0,
				lerp(1, 0.96, k), lerp(1, 0.94, k), lerp(1, 1.08, k)
		elseif t < windup + strike then
			local p = (t - windup) / strike
			local k = ease_in_cubic(p)
			return lerp(-34, -8, k), lerp(78, -74, k), lerp(18, -6, k), lerp(52, -28, k),
				lerp(-26, 34, k), lerp(10, -24, k), lerp(-6, 4, k),
				lerp(12, -6, k), 0,
				lerp(0.96, 1.1, p), lerp(0.94, 0.98, p), lerp(1.08, 1.16, p)
		else
			local p = clamp01((t - windup - strike) / settle)
			local k = ease_out_quad(p)
			return lerp(-8, -15, k), lerp(-74, -35, k), lerp(-6, 15, k), lerp(-28, -40, k),
				lerp(34, 0, k), lerp(-24, 0, k), lerp(4, 0, k), lerp(-6, 0, k), 0,
				lerp(1.1, 1, k), lerp(0.98, 1, k), lerp(1.16, 1, k)
		end
	end

	-- First hit: wide right-to-left horizontal slash.
	if t < windup then
		local k = ease_out_quad(t / windup)
		return lerp(-15, -104, k), lerp(-35, 4, k), lerp(15, 34, k), lerp(-40, -12, k),
			lerp(0, -34, k), lerp(0, 8, k), lerp(0, -7, k),
			lerp(0, 22, k), 0,
			lerp(1, 1.06, k), lerp(1, 0.9, k), lerp(1, 1.07, k)
	elseif t < windup + strike then
		local p = (t - windup) / strike
		local k = ease_out_back(p, 1.5)
		return lerp(-104, 98, k), lerp(4, -18, p), lerp(34, -40, p), lerp(-12, -36, p),
			lerp(-34, 40, k), lerp(8, -18, p), lerp(-7, 7, p),
			lerp(22, -16, p), 0,
			lerp(1.06, 0.93, p), lerp(0.9, 1.1, p), lerp(1.07, 1.05, p)
	else
		local p = clamp01((t - windup - strike) / settle)
		local k = ease_out_quad(p)
		return lerp(98, -15, k), lerp(-18, -35, k), lerp(-40, 15, k), lerp(-36, -40, k),
			lerp(40, 0, k), lerp(-18, 0, k), lerp(7, 0, k), lerp(-16, 0, k), 0,
			lerp(0.93, 1, k), lerp(1.1, 1, k), lerp(1.05, 1, k)
	end
end

local function set_telegraph(view, on)
	if view.telegraph == on then return end
	view.telegraph = on
	if (view.flash or 0) > 0 then return end
	local weapon = view.active and view.active.weapon
	if weapon and view.models[weapon] then
		go.set(view.models[weapon], "tint", on and palette.get("telegraph") or view.base[weapon])
	end
	local head_color = on and palette.get("telegraph") or view.base.head
	if view.models.head then go.set(view.models.head, "tint", head_color) end
	local helmet = view.active and view.active.helmet
	if helmet and view.models[helmet] then go.set(view.models[helmet], "tint", head_color) end
end
M.set_telegraph = set_telegraph

-- Directional flinch: attacker position is stored on the unit by combat_system.
local function place_shadow(view, u, twist_deg, lift)
	-- World-space sun is (0.45, 0.82, 0.35); the shadow pools slightly away
	-- from it. Convert that world offset back into the character's local space.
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

	-- Movement in local character space. The body keeps facing its target /
	-- camera, so S becomes a backpedal and A/D become side-steps.
	local face = u.face or 0
	local fx, fz = -math.sin(face), -math.cos(face)
	local rx, rz = -fz, fx
	local move_fwd, move_side = 0, 0
	if speed > 0.05 then
		move_fwd = ((u.vx or 0) * fx + (u.vz or 0) * fz) / speed
		move_side = ((u.vx or 0) * rx + (u.vz or 0) * rz) / speed
	end

	local stride = math.sin(u.walk_phase)
	local stride2 = math.sin(u.walk_phase * 2)
	local walk_k = math.min(speed / 3.8, 1)
	if state == "dash" or state == "charge" then walk_k = 0 end

	-- legs: forward stride + a lateral splay for strafing
	local leg_amp = 42 * walk_k
	local backpedal = move_fwd < -0.2
	local step_sign = backpedal and -1 or 1
	local side_amp = 18 * walk_k * math.abs(move_side)
	go.set_rotation(vmath.quat_rotation_x(((stride * step_sign) * leg_amp + 4) * RAD)
		* vmath.quat_rotation_z(-side_amp * RAD * move_side), view.ids.leg_l)
	go.set_rotation(vmath.quat_rotation_x(((-stride * step_sign) * leg_amp - 4) * RAD)
		* vmath.quat_rotation_z(side_amp * RAD * move_side), view.ids.leg_r)

	-- defaults: relaxed guard
	local r_yaw, r_pitch = -18, -32 + stride * step_sign * 8 * walk_k
	local l_yaw, l_pitch = 18, -38 - stride * step_sign * 8 * walk_k
	local twist, lean, tilt = 0, 0, 0
	local head_yaw, head_pitch = 0, 0
	local sq_x, sq_y, sq_z = 1, 1, 1
	local bob = 0

	-- idle breathing / weight shift
	if state == "idle" or state == "recover" then
		local breathe = math.sin(view.anim_time * 2.1)
		head_pitch = breathe * 2.5
		sq_y = 1 + breathe * 0.012
		if not moving then
			lean = breathe * 1.2
			tilt = math.sin(view.anim_time * 0.8) * 1.5
			r_pitch = r_pitch + breathe * 2
			l_pitch = l_pitch + breathe * 2
		end
	end

	if moving and (state == "idle" or state == "recover") then
		local step = math.abs(math.cos(u.walk_phase))
		bob = step * 0.045 * walk_k
		lean = -move_fwd * math.min(speed * 3.6, 18)
		tilt = math.sin(u.walk_phase) * 2.5 * walk_k + move_side * 8 * walk_k
		twist = math.sin(u.walk_phase) * 4 * walk_k - move_side * 5 * walk_k
		sq_y = 1.0 - step * 0.05 * walk_k
		sq_x = 1.0 + step * 0.025 * walk_k
		sq_z = 1.0 + step * 0.025 * walk_k
		head_yaw = -twist * 0.45 + move_side * 6 * walk_k
	end

	if state == "attack" then
		r_yaw, r_pitch, l_yaw, l_pitch, twist, lean, tilt, head_yaw, head_pitch, sq_x, sq_y, sq_z = attack_pose(u)
	elseif state == "throw" then
		local wa = u.cur_windup or 0.4
		if (u.t or 0) < wa then
			local k = ease_out_quad((u.t or 0) / wa)
			r_yaw, r_pitch = lerp(-18, 22, k), lerp(-32, 128, k)
			l_yaw, l_pitch = 18, -26
			twist = lerp(0, -24, k)
			lean = lerp(0, 10, k)
			sq_y = lerp(1, 0.94, k)
		else
			local p = clamp01(((u.t or 0) - wa) * 8)
			local k = ease_out_back(p, 1.5)
			r_yaw, r_pitch = lerp(22, -18, k), lerp(128, -32, k)
			l_yaw, l_pitch = 18, -38
			twist = lerp(-24, 18, k)
			lean = lerp(10, -12, k)
			sq_y = lerp(0.94, 1.04, k)
		end
	elseif state == "aim" then
		local charge = math.min(u.charge or 0, 1)
		r_yaw, r_pitch = lerp(8, 18, charge), lerp(112, 96, charge)
		l_yaw, l_pitch = -8, -18
		twist = lerp(-8, -22, charge)
		lean = lerp(2, 8, charge)
		head_yaw = math.sin(view.anim_time * 1.6) * 1.5
	elseif state == "block" then
		if view.active and view.active.shield then
			l_yaw, l_pitch = -48, -4
			r_yaw, r_pitch = -8, -22
		else
			l_yaw, l_pitch = 26, -32
			r_yaw, r_pitch = -44, 30
		end
		lean = -10
		sq_y = 0.95
		sq_x, sq_z = 1.05, 1.05
		head_pitch = -4
	elseif state == "parry" then
		r_yaw, r_pitch = -52, 44
		l_yaw, l_pitch = 38, 12
		lean = -12
		tilt = 5
		sq_y = 0.96
		head_pitch = 6
	elseif state == "kick" then
		local w = u.cur_windup or 0.12
		local p = clamp01((u.t or 0) / math.max(0.01, w))
		local extend = clamp01(((u.t or 0) - w) / 0.12)
		local kick_leg = lerp(-16, 62, p)
		if (u.t or 0) >= w then
			kick_leg = lerp(62, 18, extend)
		end
		go.set_rotation(vmath.quat_rotation_x(kick_leg * RAD), view.ids.leg_r)
		go.set_rotation(vmath.quat_rotation_x(-12 * RAD), view.ids.leg_l)
		r_yaw, r_pitch = lerp(-18, 34, p), lerp(-32, -58, p)
		l_yaw, l_pitch = lerp(18, -34, p), lerp(-38, -18, p)
		lean = lerp(0, -18, p)
		tilt = lerp(0, -8, p)
		sq_y = 0.94
		sq_z = 1.12
		head_pitch = 4
	elseif state == "stagger" then
		local dur = u.state_dur or 0.28
		local p = clamp01((u.t or 0) / math.max(0.01, dur))
		local back, side = hit_lean(u)
		local wobble = math.sin(p * 34) * (1 - p) * 14
		r_yaw, r_pitch = 30 + side * 12, -58 + wobble
		l_yaw, l_pitch = -30 + side * 12, -58 - wobble
		lean = lerp(28 + back * 14, 4, p)
		tilt = (side * 12 + wobble * 0.55) * (1 - p * 0.4)
		head_pitch = lerp(-20 - back * 12, 4, p)
		sq_y = lerp(0.8, 1, p)
		sq_x = lerp(1.14, 1, p)
		sq_z = lerp(1.14, 1, p)
	elseif state == "dash" then
		local p = clamp01((u.t or 0) / (u.state_dur or 0.22))
		lean = lerp(-36, -12, p)
		tilt = math.sin(p * math.pi) * 12
		sq_y = 0.86
		sq_z = 1.18
		r_yaw, r_pitch = -32, -12
		l_yaw, l_pitch = 20, -48
		head_pitch = 8
	elseif state == "charge" then
		local p = clamp01((u.t or 0) / (u.cur_windup or 0.6))
		lean = -24 - p * 6
		r_yaw, r_pitch = -64, 34
		l_yaw, l_pitch = 54, 18
		sq_y = 0.9
		sq_z = 1.14
		head_pitch = -8
	elseif state == "dead" then
		local k = clamp01((u.t or 0) / 0.5)
		local fall = ease_out(k) * 90
		go.set_rotation(quat_yx(0, 80), view.ids.arm_r)
		go.set_rotation(quat_yx(0, 80), view.ids.arm_l)
		if view.ids.head then go.set_rotation(quat_yx(0, -20 * k), view.ids.head) end
		local q = vmath.quat_rotation_y(u.face or 0)
			* vmath.quat_rotation_x(fall * RAD)
			* vmath.quat_rotation_z((u.fall_roll or 0) * k * RAD)
		go.set_rotation(q, view.root)
		-- Keep the contact shadow flat while the body falls.
		local shadow_q = vmath.quat_rotation_z(-(u.fall_roll or 0) * k * RAD)
			* vmath.quat_rotation_x(-fall * RAD)
		if view.ids.shadow then go.set_rotation(shadow_q, view.ids.shadow) end
		if view.ids.shadow_soft then go.set_rotation(shadow_q, view.ids.shadow_soft) end
		place_shadow(view, u, 0, 0)
		if view.ids.shadow then go.set_scale(vmath.vector3(1.35, 1, 1.75), view.ids.shadow) end
		if view.ids.shadow_soft then go.set_scale(vmath.vector3(1.95, 1, 2.5), view.ids.shadow_soft) end
		go.set_scale((view.scale or 1) * (1 - 0.12 * k), view.root)
		return
	end

	-- telegraph: weapon/head pulses before enemy strikes
	local telegraph = (state == "attack" or state == "throw" or state == "charge" or state == "kick")
		and u.team ~= 1 and (u.t or 0) < (u.cur_windup or 0)
	set_telegraph(view, telegraph)

	go.set_rotation(quat_yx(r_yaw, r_pitch), view.ids.arm_r)
	go.set_rotation(quat_yx(l_yaw, l_pitch), view.ids.arm_l)
	if view.ids.head then
		go.set_rotation(quat_yx(head_yaw, head_pitch), view.ids.head)
	end

	local q = vmath.quat_rotation_y((u.face or 0) + twist * RAD)
		* vmath.quat_rotation_x(lean * RAD)
		* vmath.quat_rotation_z(tilt * RAD)
	go.set_rotation(q, view.root)
	-- Counter-rotate the shadow children so lean/tilt never makes them leave
	-- the ground. The shadow still follows the character's yaw.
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
