-- Kinematic combat in the XZ plane of the arena. No physics engine:
-- separation, melee hits and projectile hits are radial checks
-- (dx^2 + dz^2 < (r1 + r2)^2) over plain Lua arrays.
-- The module emits events into world.events; the arena turns them into FX.
--
-- The melee model is deliberately close to Mount & Blade: Warband:
--   * every attack has wind-up -> release -> recovery;
--   * reach, arc, damage type and speed matter;
--   * holding guard is strong but drains stamina and can be kicked open;
--   * pressing guard just before a hit is a perfect parry;
--   * starting an attack into an incoming wind-up is a chamber;
--   * pressing guard during your own wind-up cancels it (feint);
--   * hits during wind-up interrupt the attack;
--   * a blocked attack puts the attacker into block-stun.
-- The one thing we intentionally removed is the four-direction input:
-- attacks are a four-step chain of readable moves (slash, backhand, thrust,
-- overhead) selected by the click rhythm.
local stats = require("modules.stats_calculator")

local M = {}

M.GRAVITY = 9.8
M.DASH_SPEED = 13
M.DASH_TIME = 0.22
M.DASH_COST = 25
M.PARRY_WINDOW = 0.18
M.CHAMBER_WINDOW = 0.24
M.STAMINA_REGEN = 32
M.PICKUP_RADIUS = 1.8
M.AUTO_PICKUP_RADIUS = 0.7
M.CHARGE_SPEED = 12
M.CHARGE_TIME = 0.6
M.KICK_WINDUP = 0.12
M.KICK_RECOVERY = 0.42
M.KICK_RANGE = 1.55
M.KICK_COST = 12
M.KICK_COOLDOWN = 1.0
M.GUARD_DRAIN_SHIELD = 2.6
M.GUARD_DRAIN_WEAPON = 5.2
M.STAMINA_DELAY = 0.45

local STATE_SPEED = {
	idle = 1, aim = 0.6, block = 0.36, parry = 0.5, attack = 0.13,
	recover = 0.68, stagger = 0, dead = 0, throw = 0, charge = 0,
	dash = 0, kick = 0,
}

local function emit(world, ev)
	world.events[#world.events + 1] = ev
end

local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

local function wrap_angle(a)
	while a > math.pi do a = a - 2 * math.pi end
	while a < -math.pi do a = a + 2 * math.pi end
	return a
end

-- Character forward is -Z rotated by face around Y.
function M.forward(face)
	return -math.sin(face), -math.cos(face)
end

function M.face_to(dx, dz)
	return math.atan2(-dx, -dz)
end

-- Four-step direction-less attack chain. Weapons may provide their own
-- `attacks` table; this fallback keeps data files backwards compatible.
function M.build_attacks(u)
	local arc = u.arc or 110
	local cut = u.damage_type or "cut"
	local thrust = u.thrust_type or "pierce"
	local heavy = u.heavy_type or cut
	return {
		{ style = "slash", type = cut, arc = arc, range = 1.0,
			damage = 1.0, windup = 1.0, recovery = 0.95, step = 2.0, stamina = 1.0 },
		{ style = "backhand", type = cut, arc = arc + 10, range = 0.98,
			damage = 1.08, windup = 0.95, recovery = 1.0, step = 2.25, stamina = 1.0 },
		{ style = "thrust", type = thrust, arc = 46, range = 1.24,
			damage = 1.16, windup = 0.95, recovery = 1.05, step = 3.2, stamina = 0.9 },
		{ style = "overhead", type = heavy, arc = 72, range = 0.96,
			damage = 1.55, windup = 1.24, recovery = 1.3, step = 2.7, stamina = 1.3,
			guard_damage = 1.7 },
	}
end

function M.new_world(radius, props)
	return {
		units = {},
		projectiles = {},
		props = props or {},
		radius = radius,
		events = {},
		time = 0,
	}
end

-- Required fields: team, x, z, hp, r. Everything else has defaults.
function M.add_unit(world, u)
	u.alive = true
	u.max_hp = u.max_hp or u.hp
	u.state = "idle"
	u.t = 0
	u.combo = 1
	u.max_combo = u.max_combo or 1
	u.face = u.face or 0
	u.want_face = u.want_face or u.face
	u.vx, u.vz = 0, 0
	u.move_x, u.move_z = 0, 0
	u.cur_speed = 0
	u.max_stamina = u.max_stamina or 100
	u.stamina = u.max_stamina
	u.stamina_delay = 0
	u.atk_rate = u.atk_rate or 1
	u.turn_rate = u.turn_rate or 10
	u.weight = u.weight or 1
	u.bleed_t, u.burn_t, u.dot_tick = 0, 0, 0
	u.parry_cd = 0
	u.parry_t = 0
	u.poise_dmg = 0
	u.reload_t = 0
	u.cooldown = 0
	u.kick_cd = 0
	u.blockstun = 0
	u.guard_held = false
	u.guard_broken = false
	u.queued = false
	u.attacks = u.attacks or M.build_attacks(u)
	M.refresh_guard(u)
	world.units[#world.units + 1] = u
	return u
end

function M.refresh_guard(u)
	if u.shield then
		u.guard_style = "shield"
		u.guard_block = u.shield.block or 0.7
	else
		u.guard_style = "weapon"
		u.guard_block = u.guard_block or 0.55
	end
end

function M.remove_unit(world, u)
	for i = #world.units, 1, -1 do
		if world.units[i] == u then
			table.remove(world.units, i)
			return
		end
	end
end

local function set_state(u, state, dur)
	u.state = state
	u.t = 0
	u.state_dur = dur
end
M.set_state = set_state

-- Ready pose: resume guard automatically when the player is holding RMB.
local function finish_action(u)
	if (u.blockstun or 0) > 0 then
		set_state(u, "recover", u.blockstun)
		return
	end
	if u.guard_held and not u.guard_broken and u.stamina > 0 then
		set_state(u, "block")
		u.parry_t = 0
	else
		set_state(u, "idle")
	end
end

function M.stagger(u, dur)
	if not u.alive then return end
	set_state(u, "stagger", dur)
	u.queued = false
	u.hit_done = true
	u.guard_held = false
end

-- Actions -------------------------------------------------------------------

local function begin_attack(u, combo)
	u.combo = combo
	local a = u.attacks[((combo - 1) % #u.attacks) + 1]
	u.attack = a
	u.cur_windup = (u.windup or 0.2) * (a.windup or 1) / (u.atk_rate or 1)
	u.cur_recovery = (u.recovery or 0.3) * (a.recovery or 1) / (u.atk_rate or 1)
	u.cur_reach = (u.reach or 2.0) * (a.range or 1)
	u.cur_arc = a.arc or u.arc or 110
	u.cur_step = a.step or 2.0
	u.cur_damage = a.damage or 1.0
	u.cur_type = a.type or u.damage_type or "cut"
	u.cur_style = a.style or "slash"
	u.cur_guard_damage = a.guard_damage or 1.0
	u.cur_attack_cost = (u.attack_cost or 8) * (a.stamina or 1)
	u.hit_done = false
	u.queued = false
	u.parry_t = 0
	set_state(u, "attack")
end

-- Combo: pressing again during recovery queues the next hit.
function M.start_attack(u)
	if not u.alive or u.melee_enabled == false then
		return false
	end
	if (u.blockstun or 0) > 0 then
		return false
	end
	if u.state == "attack" then
		if u.hit_done and u.combo < u.max_combo then
			u.queued = true
		end
		return false
	end
	if u.state ~= "idle" and u.state ~= "recover" and u.state ~= "block" then
		return false
	end
	if u.is_player and u.stamina <= 0 then
		return false
	end
	begin_attack(u, 1)
	if u.is_player then
		u.stamina = math.max(0, u.stamina - (u.cur_attack_cost or u.attack_cost or 8))
	end
	u.stamina_delay = M.STAMINA_DELAY
	return true
end

function M.start_kick(u)
	if not u.alive or u.melee_enabled == false then return false end
	if (u.blockstun or 0) > 0 then return false end
	local s = u.state
	if s ~= "idle" and s ~= "recover" and s ~= "block" then
		return false
	end
	if (u.kick_cd or 0) > 0 or u.stamina < M.KICK_COST then
		return false
	end
	u.stamina = u.stamina - M.KICK_COST
	u.stamina_delay = M.STAMINA_DELAY
	u.kick_cd = M.KICK_COOLDOWN
	u.cur_windup = M.KICK_WINDUP / (u.atk_rate or 1)
	u.cur_recovery = M.KICK_RECOVERY / (u.atk_rate or 1)
	u.cur_reach = M.KICK_RANGE
	u.cur_arc = 60
	u.cur_style = "kick"
	u.kick_hit = false
	u.kick_target = nil
	set_state(u, "kick")
	return true
end

function M.start_dash(u, dx, dz)
	if not u.alive then return false end
	local s = u.state
	if s == "stagger" or s == "dead" or s == "dash" or s == "charge" then
		return false
	end
	if (u.blockstun or 0) > 0 then return false end
	if s == "attack" and not u.hit_done then
		return false
	end
	if u.stamina < M.DASH_COST then
		return false
	end
	u.stamina = u.stamina - M.DASH_COST
	u.stamina_delay = M.STAMINA_DELAY
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 0.1 then
		dx, dz = M.forward(u.face)
		dx, dz = -dx, -dz -- no input: hop backwards
	else
		dx, dz = dx / len, dz / len
	end
	u.dash_x, u.dash_z = dx, dz
	set_state(u, "dash", M.DASH_TIME)
	return true
end

-- Hold guard with any melee weapon. Shields are wider and cheaper to hold;
-- weapon guard is tighter and cannot stop projectiles. A fresh press opens a
-- short perfect-parry window. Pressing guard during an attack wind-up feints.
function M.set_guard(u, pressed, held)
	if not u.alive then return false end
	if not held then
		u.guard_broken = false
		u.guard_held = false
		if u.state == "block" then
			finish_action(u)
		end
		return false
	end
	if u.guard_broken then
		u.guard_held = false
		return false
	end
	u.guard_held = true
	if (u.blockstun or 0) > 0 then
		return false
	end
	if pressed and u.stamina <= 0 then
		return false
	end

	if pressed and u.state == "attack" and not u.hit_done and u.t < (u.cur_windup or 0) * 0.95 then
		-- Feint: cancel the wind-up and snap into guard.
		u.feint_pending = true
		u.queued = false
		u.stamina = math.max(0, u.stamina - 2)
		set_state(u, "block")
		u.parry_t = 0
		u.stamina_delay = 0.25
		return true
	end

	if pressed and (u.state == "idle" or u.state == "recover") then
		set_state(u, "block")
		u.parry_t = M.PARRY_WINDOW
		return true
	end

	if u.state == "block" then
		return true
	end
	return false
end

-- Compatibility alias for older AI code.
M.set_block = M.set_guard

function M.can_aim(u)
	return u.alive and u.secondary ~= nil and u.throw_enabled ~= false and u.ammo > 0 and u.reload_t <= 0
		and (u.state == "idle" or u.state == "recover" or u.state == "block")
		and (u.blockstun or 0) <= 0
end

function M.start_aim(u)
	if not M.can_aim(u) then
		return false
	end
	u.charge = 0
	set_state(u, "aim")
	return true
end

function M.cancel_aim(u)
	if u.state == "aim" then
		finish_action(u)
	end
end

-- Ballistic launch velocity for the current aim (yaw = facing, pitch = elevation).
function M.aim_velocity(u, pitch)
	local w = u.secondary
	local speed = w.speed + w.speed_charge * (u.charge or 0)
	local fx, fz = M.forward(u.face)
	local cp = math.cos(pitch)
	return fx * speed * cp, speed * math.sin(pitch), fz * speed * cp
end

function M.hand_position(u)
	local fx, fz = M.forward(u.face)
	-- right hand: right = (-fz, fx) rotated forward vector
	local rx, rz = -fz, fx
	local s = u.scale or 1
	return u.x + rx * 0.35 * s + fx * 0.4, 1.6 * s, u.z + rz * 0.35 * s + fz * 0.4
end

local function spawn_projectile(world, owner, vx, vy, vz, weapon, extra)
	local x, y, z = M.hand_position(owner)
	local p = {
		x = x, y = y, z = z, vx = vx, vy = vy, vz = vz,
		gravity = weapon.gravity or M.GRAVITY,
		owner = owner, team = owner.team,
		weapon = weapon,
		retrievable = weapon.kind == "throw",
		burn = extra and extra.burn or false,
		state = "fly", life = 0,
	}
	world.projectiles[#world.projectiles + 1] = p
	emit(world, { type = "projectile_spawn", p = p })
	return p
end

function M.release_aim(world, u, pitch)
	if u.state ~= "aim" then
		return false
	end
	local vx, vy, vz = M.aim_velocity(u, pitch)
	spawn_projectile(world, u, vx, vy, vz, u.secondary, { burn = u.propane })
	u.ammo = u.ammo - 1
	if u.secondary.kind == "ranged" and u.ammo <= 0 then
		u.reload_t = u.secondary.reload / u.atk_rate
	end
	set_state(u, "recover", u.secondary.cooldown or 0.3)
	emit(world, { type = "throw", unit = u })
	return true
end

-- AI throw: windup (telegraph), then a ballistic shot at the target.
function M.start_enemy_throw(u, target)
	if u.state ~= "idle" then return false end
	u.throw_target = target
	u.cur_windup = u.windup
	u.cur_recovery = u.recovery
	u.hit_done = false
	set_state(u, "throw")
	return true
end

local function enemy_throw_release(world, u)
	local t = u.throw_target
	if not t or not t.alive then return end
	local hx, hy, hz = M.hand_position(u)
	-- lead the target a little
	local tx, tz = t.x + t.vx * 0.3, t.z + t.vz * 0.3
	local dx, dz = tx - hx, tz - hz
	local dist = math.sqrt(dx * dx + dz * dz)
	local w = u.projectile_weapon
	local speed_h = w.speed
	local time = math.max(dist / speed_h, 0.2)
	local dy = 1.1 - hy
	local vy = (dy + 0.5 * w.gravity * time * time) / time
	spawn_projectile(world, u, dx / dist * speed_h, vy, dz / dist * speed_h, w)
end

function M.start_charge(u, target)
	if u.state ~= "idle" then return false end
	u.cur_windup = 0.6
	u.charge_hit = false
	u.charge_target = target
	set_state(u, "charge")
	return true
end

-- Damage ----------------------------------------------------------------------

local function kill(world, t, attacker, kind)
	attacker = attacker or t.last_attacker
	t.alive = false
	t.hp = 0
	t.fall_roll = math.random(-25, 25)
	set_state(t, "dead")
	emit(world, { type = "death", unit = t, killer = attacker, kind = kind,
		finisher = attacker and attacker.state == "attack"
			and attacker.combo >= (attacker.max_combo or 3) })
end

-- dmg is final (armor already applied by stats_calculator).
function M.deal_damage(world, t, a, dmg, kind, opts)
	if not t.alive then return false end
	opts = opts or {}
	if t.state == "dash" and kind ~= "dot" then
		emit(world, { type = "dodge", unit = t })
		return false
	end
	if a and kind ~= "dot" then
		t.hit_dx, t.hit_dz = a.x - t.x, a.z - t.z
		t.last_attacker = a
	end

	local front = true
	if a then
		local fx, fz = M.forward(t.face)
		local dx, dz = a.x - t.x, a.z - t.z
		local len = math.sqrt(dx * dx + dz * dz)
		if len > 0.01 then
			front = (fx * dx + fz * dz) / len >= 0.3
		end
	end

	-- Chamber: attacking into an incoming strike deflects it.
	if kind == "melee" and a and t.state == "attack" and not t.hit_done
		and (t.t or 0) <= M.CHAMBER_WINDOW and front then
		emit(world, { type = "chamber", unit = t, attacker = a })
		M.stagger(a, a.boss and 0.55 or 0.95)
		t.stamina = math.min(t.max_stamina, t.stamina + 4)
		return false
	end

	local blocked = false
	local guard_front = front
	if t.state == "block" and a then
		local fx, fz = M.forward(t.face)
		local dx, dz = a.x - t.x, a.z - t.z
		local len = math.sqrt(dx * dx + dz * dz)
		if len > 0.01 then
			local dot = (fx * dx + fz * dz) / len
			guard_front = dot >= (t.guard_style == "shield" and -0.05 or 0.35)
		end
	end

	if kind == "melee" and t.state == "block" and guard_front then
		local parry = (t.parry_t or 0) > 0
		if parry then
			emit(world, { type = "parry", unit = t, attacker = a, style = t.cur_style })
			M.stagger(a, a.boss and 0.55 or 0.95)
			t.parry_t = 0
			t.stamina = math.min(t.max_stamina, t.stamina + 5)
			return false
		end
	end

	if kind ~= "dot" and t.state == "block" and guard_front then
		local can_block = kind == "melee" or t.shield ~= nil
		if can_block then
			blocked = true
			local power = t.guard_block or (t.shield and (t.shield.block or 0.7)) or 0.55
			local guard_damage = opts.guard_damage or 1.0
			local absorbed = dmg * power
			dmg = dmg - absorbed
			local stamina_cost = dmg * 0.9 + 3.5 * guard_damage
			if t.shield then stamina_cost = stamina_cost * 0.72 end
			t.stamina = t.stamina - stamina_cost
			t.stamina_delay = M.STAMINA_DELAY
			t.parry_t = 0

			-- Block-stun: heavy melee weapons punish light guards.
			if kind == "melee" and a and a.alive then
				local stun = 0.16 + (guard_damage - 1.0) * 0.22 + (a.weight or 1) * 0.04
				if t.shield then stun = stun * 0.85 end
				stun = clamp(stun, 0.12, 0.6)
				a.blockstun = math.max(a.blockstun or 0, stun)
				a.hit_done = true
				a.queued = false
				set_state(a, "recover", stun)
				local dx, dz = a.x - t.x, a.z - t.z
				local len = math.sqrt(dx * dx + dz * dz)
				if len > 0.01 then
					a.vx = a.vx + dx / len * 2.2
					a.vz = a.vz + dz / len * 2.2
				end
			end

			emit(world, { type = "block", unit = t, attacker = a, style = t.guard_style,
				heavy = guard_damage > 1.2 })

			if t.shock_on_block and kind == "melee" and a and a.alive then
				M.stagger(a, 0.9)
				emit(world, { type = "shock", unit = a })
			end

			if t.stamina <= 0 then
				t.stamina = 0
				t.guard_broken = true
				t.guard_held = false
				M.stagger(t, 0.8)
				emit(world, { type = "guard_break", unit = t, attacker = a })
			end
		end
	end

	t.hp = t.hp - dmg
	emit(world, { type = "hit", target = t, attacker = a, dmg = dmg, kind = kind,
		blocked = blocked, damage_type = opts.damage_type,
		speed_bonus = opts.speed_bonus, sweet = opts.sweet, style = opts.style })

	if not blocked and kind ~= "dot" then
		if opts.bleed_chance and math.random() < opts.bleed_chance then
			t.bleed_t = 3
		end
		if opts.burn then
			t.burn_t = 2.5
		end
	end

	if t.hp <= 0 then
		kill(world, t, a, kind)
		return true
	end

	if not blocked and kind ~= "dot" then
		if t.poise then
			t.poise_dmg = t.poise_dmg + dmg
			if t.poise_dmg >= t.max_hp * 0.22 then
				t.poise_dmg = 0
				M.stagger(t, 0.9)
			end
		elseif t.state ~= "dash" then
			M.stagger(t, t.is_player and 0.15 or 0.28)
		end
	end
	return true
end

local function sweet_spot(ratio)
	-- Middle of the weapon does the most damage; hilt and tip are weak.
	if ratio < 0.32 then
		return 0.84 + ratio * 0.3
	elseif ratio <= 0.82 then
		return 0.94 + 0.16 * math.sin((ratio - 0.32) / 0.5 * math.pi)
	else
		return math.max(0.7, 1.1 - (ratio - 0.82) * 1.9)
	end
end

local function melee_strike(world, a)
	local fx, fz = M.forward(a.face)
	local arc = a.cur_arc or a.arc or 110
	local reach = a.cur_reach or a.reach or 2.0
	local cos_half = math.cos(math.rad(arc) * 0.5)
	local any = false
	emit(world, { type = "slash", unit = a, combo = a.combo, style = a.cur_style or "slash" })
	for _, t in ipairs(world.units) do
		if t.alive and t.team ~= a.team then
			local dx, dz = t.x - a.x, t.z - a.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d <= reach + t.r then
				local inside = d < 0.6 or (fx * dx + fz * dz) / d >= cos_half
				if inside then
					local ratio = d / math.max(0.001, reach + t.r)
					local sweet = sweet_spot(ratio)
					local dirx, dirz = dx / math.max(d, 0.001), dz / math.max(d, 0.001)
					local closing = (a.vx - t.vx) * dirx + (a.vz - t.vz) * dirz
					local speed = 1 + clamp(closing / 9, -0.25, 0.4)
					local base = (a.dmg_base or 10) * (a.cur_damage or 1)
					local dmg
					if a.is_player then
						dmg = stats.calculate_melee_damage(base, a.str, a.agi, t.armor,
							a.cur_type, speed, sweet)
					else
						dmg = stats.calculate_flat_damage(base, t.armor,
							a.cur_type, speed, sweet)
					end
					M.deal_damage(world, t, a, dmg, "melee", {
						bleed_chance = a.bleed_chance,
						guard_damage = a.cur_guard_damage,
						damage_type = a.cur_type,
						speed_bonus = speed,
						sweet = sweet,
						style = a.cur_style,
					})
					any = true
				end
			end
		end
	end
	if not any then
		emit(world, { type = "whiff", unit = a })
	end
end

-- Update ----------------------------------------------------------------------

local function update_state(world, u, dt)
	local s = u.state
	if s == "attack" then
		if not u.hit_done and u.t >= u.cur_windup then
			u.hit_done = true
			local fx, fz = M.forward(u.face)
			local step = u.cur_step or 2.0
			u.vx = u.vx * 0.3 + fx * step
			u.vz = u.vz * 0.3 + fz * step
			melee_strike(world, u)
		end
		if u.t >= u.cur_windup + u.cur_recovery then
			if u.queued and u.combo < u.max_combo then
				begin_attack(u, u.combo + 1)
			else
				u.combo = 1
				finish_action(u)
			end
		end
	elseif s == "kick" then
		if not u.kick_hit and u.t >= u.cur_windup then
			u.kick_hit = true
			local fx, fz = M.forward(u.face)
			local best, best_d = nil, M.KICK_RANGE + 2.0
			for _, t in ipairs(world.units) do
				if t.alive and t.team ~= u.team then
					local dx, dz = t.x - u.x, t.z - u.z
					local d = math.sqrt(dx * dx + dz * dz)
					if d <= M.KICK_RANGE + t.r and d < best_d then
						if (fx * dx + fz * dz) / math.max(d, 0.001) >= 0.25 then
							best, best_d = t, d
						end
					end
				end
			end
			if best then
				u.kick_target = best
				if best.state == "block" then
					best.guard_broken = true
					best.guard_held = false
					M.stagger(best, best.boss and 0.55 or 0.85)
					emit(world, { type = "guard_break", unit = best, attacker = u, kick = true })
				elseif best.state == "attack" and not best.hit_done then
					M.stagger(best, best.boss and 0.35 or 0.55)
				else
					M.stagger(best, best.boss and 0.3 or 0.42)
				end
				emit(world, { type = "kick", unit = u, target = best })
			else
				emit(world, { type = "kick", unit = u })
			end
		end
		if u.t >= u.cur_windup + u.cur_recovery then
			finish_action(u)
		end
	elseif s == "block" then
		if (u.parry_t or 0) > 0 then
			u.parry_t = math.max(0, u.parry_t - dt)
		end
		local drain = u.shield and M.GUARD_DRAIN_SHIELD or M.GUARD_DRAIN_WEAPON
		u.stamina = u.stamina - drain * dt
		u.stamina_delay = 0.12
		if u.stamina <= 0 then
			u.stamina = 0
			u.guard_broken = true
			u.guard_held = false
			M.stagger(u, 0.7)
			emit(world, { type = "guard_break", unit = u })
		elseif not u.guard_held then
			finish_action(u)
		end
	elseif s == "dash" or s == "stagger" or s == "parry" or s == "recover" then
		if u.t >= (u.state_dur or 0) then
			finish_action(u)
		end
	elseif s == "aim" then
		u.charge = math.min(u.t / (u.secondary.charge_time or 0.5), 1)
	elseif s == "throw" then
		if not u.hit_done and u.t >= u.cur_windup then
			u.hit_done = true
			enemy_throw_release(world, u)
		end
		if u.t >= u.cur_windup + u.cur_recovery then
			finish_action(u)
		end
	elseif s == "charge" then
		if u.t >= u.cur_windup then
			if not u.charge_dir_set then
				u.charge_dir_set = true
				u.charge_x, u.charge_z = M.forward(u.face)
			end
			local t = u.charge_target
			if t and t.alive and not u.charge_hit then
				local dx, dz = t.x - u.x, t.z - u.z
				if dx * dx + dz * dz < (u.r + t.r + 0.4) ^ 2 then
					u.charge_hit = true
					local dmg = stats.calculate_flat_damage(u.dmg_base * 1.3, t.armor, "blunt", 1.1, 1.0)
					if M.deal_damage(world, t, u, dmg, "melee", { damage_type = "blunt" }) and t.alive and t.state ~= "block" then
						M.stagger(t, 0.6)
					end
				end
			end
		end
		if u.t >= u.cur_windup + M.CHARGE_TIME then
			u.charge_dir_set = false
			set_state(u, "recover", 0.5)
		end
	end

	if (u.blockstun or 0) > 0 then
		u.blockstun = u.blockstun - dt
	end
	if (u.kick_cd or 0) > 0 then u.kick_cd = u.kick_cd - dt end
	if u.parry_cd > 0 then u.parry_cd = u.parry_cd - dt end
	if u.cooldown > 0 then u.cooldown = u.cooldown - dt end
	if u.reload_t > 0 then
		u.reload_t = u.reload_t - dt
		if u.reload_t <= 0 and u.secondary then
			u.ammo = u.ammo_max
		end
	end

	if u.stamina_delay > 0 then
		u.stamina_delay = u.stamina_delay - dt
	elseif u.state ~= "block" and u.state ~= "dash" and u.state ~= "kick" then
		u.stamina = math.min(u.max_stamina, u.stamina + M.STAMINA_REGEN * dt)
	end
	if u.state ~= "block" then
		u.stamina = math.min(u.max_stamina, u.stamina)
	end

	-- damage over time: bleed / burn
	if u.bleed_t > 0 or u.burn_t > 0 then
		u.dot_tick = u.dot_tick + dt
		if u.dot_tick >= 0.5 then
			u.dot_tick = 0
			local dmg = 0
			if u.bleed_t > 0 then dmg = dmg + 2.5 end
			if u.burn_t > 0 then dmg = dmg + 3.5 end
			M.deal_damage(world, u, nil, dmg, "dot")
		end
		u.bleed_t = u.bleed_t - dt
		u.burn_t = u.burn_t - dt
	end
end

local function turn_towards(u, target, dt)
	local diff = wrap_angle(target - u.face)
	local step = (u.turn_rate or 10) * dt
	if u.state == "block" then step = step * 0.75 end
	if math.abs(diff) <= step then
		u.face = target
	else
		u.face = wrap_angle(u.face + (diff > 0 and step or -step))
	end
end

local function move_unit(world, u, dt)
	local s = u.state
	local tx, tz
	if s == "dash" then
		tx, tz = u.dash_x * M.DASH_SPEED, u.dash_z * M.DASH_SPEED
	elseif s == "charge" and u.t >= u.cur_windup then
		tx, tz = u.charge_x * M.CHARGE_SPEED, u.charge_z * M.CHARGE_SPEED
	else
		local mult = STATE_SPEED[s] or 1
		tx, tz = u.move_x * u.speed * mult, u.move_z * u.speed * mult
	end
	local k = math.min(1, dt * ((s == "dash" or s == "charge") and 30 or 12))
	u.vx = u.vx + (tx - u.vx) * k
	u.vz = u.vz + (tz - u.vz) * k
	u.x = u.x + u.vx * dt
	u.z = u.z + u.vz * dt
	u.cur_speed = math.sqrt(u.vx * u.vx + u.vz * u.vz)

	-- facing: attacks keep their direction after the wind-up
	local can_turn = s == "idle" or s == "aim" or s == "block" or s == "parry" or s == "recover"
		or ((s == "attack" or s == "throw" or s == "charge") and u.t < (u.cur_windup or 0) * 0.65)
		or (s == "kick" and u.t < (u.cur_windup or 0) * 0.5)
	if can_turn then
		turn_towards(u, u.want_face, dt)
	end
end

local function resolve_collisions(world)
	local units = world.units
	local n = #units
	for i = 1, n do
		local a = units[i]
		if a.alive then
			for j = i + 1, n do
				local b = units[j]
				if b.alive then
					local dx, dz = b.x - a.x, b.z - a.z
					local rr = a.r + b.r
					local d2 = dx * dx + dz * dz
					if d2 < rr * rr and d2 > 0.000001 then
						local d = math.sqrt(d2)
						local push = (rr - d) / d
						-- the player is heavier, the crowd flows around him
						local wa = a.is_player and 0.2 or (b.is_player and 0.8 or 0.5)
						a.x = a.x - dx * push * wa
						a.z = a.z - dz * push * wa
						b.x = b.x + dx * push * (1 - wa)
						b.z = b.z + dz * push * (1 - wa)
					end
				end
			end
		end
	end
	local R = world.radius
	for i = 1, n do
		local u = units[i]
		for _, p in ipairs(world.props) do
			local dx, dz = u.x - p.x, u.z - p.z
			local rr = u.r + p.r
			local d2 = dx * dx + dz * dz
			if d2 < rr * rr and d2 > 0.000001 then
				local d = math.sqrt(d2)
				u.x = p.x + dx / d * rr
				u.z = p.z + dz / d * rr
			end
		end
		local d = math.sqrt(u.x * u.x + u.z * u.z)
		local maxd = R - u.r
		if d > maxd then
			u.x = u.x / d * maxd
			u.z = u.z / d * maxd
		end
	end
end

local function land(p, x, y, z)
	p.x, p.y, p.z = x, y, z
	p.vx, p.vy, p.vz = 0, 0, 0
	p.state = p.retrievable and "loot" or "fade"
	p.life = 0
end

local function update_projectiles(world, dt)
	local R = world.radius
	for _, p in ipairs(world.projectiles) do
		p.life = p.life + dt
		if p.state == "fly" then
			p.vy = p.vy - p.gravity * dt
			local nx, ny, nz = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
			local done = false
			for _, u in ipairs(world.units) do
				if u.alive and u.team ~= p.team then
					local dx, dz = u.x - nx, u.z - nz
					local rr = u.r + 0.2
					local h = 1.9 * (u.scale or 1)
					if dx * dx + dz * dz < rr * rr and ny > 0 and ny < h then
						local o = p.owner
						local w = p.weapon
						local dmg
						if o.is_player then
							dmg = stats.calculate_ranged_damage(o.ranged_mult * w.damage, o.str, o.agi,
								u.armor, w.damage_type or "pierce")
						else
							dmg = stats.calculate_flat_damage(w.damage * (o.dmg_mult or 1), u.armor,
								w.damage_type or "pierce")
						end
						local was_block = u.state == "block" and u.shield
						M.deal_damage(world, u, o, dmg, "ranged", {
							burn = p.burn,
							damage_type = w.damage_type or "pierce",
						})
						emit(world, { type = "projectile_hit", p = p, unit = u })
						if was_block or not u.alive then
							land(p, u.x - dx * 0.3, 0.05, u.z - dz * 0.3)
						else
							p.state = "stuck"
							p.stuck_unit = u
							p.ox, p.oy, p.oz = nx - u.x, ny, nz - u.z
							p.x, p.y, p.z = nx, ny, nz
						end
						done = true
						break
					end
				end
			end
			if not done then
				for _, pr in ipairs(world.props) do
					local dx, dz = nx - pr.x, nz - pr.z
					if dx * dx + dz * dz < pr.r * pr.r and ny < pr.h then
						land(p, nx, ny, nz)
						emit(world, { type = "projectile_prop", p = p })
						done = true
						break
					end
				end
			end
			if not done then
				if ny <= 0.05 then
					land(p, nx, 0.05, nz)
					emit(world, { type = "projectile_ground", p = p })
				elseif nx * nx + nz * nz >= (R - 0.1) ^ 2 then
					local d = math.sqrt(nx * nx + nz * nz)
					land(p, nx / d * (R - 0.4), math.max(ny, 0.05), nz / d * (R - 0.4))
					p.y = 0.05
					emit(world, { type = "projectile_prop", p = p })
				else
					p.x, p.y, p.z = nx, ny, nz
				end
			end
		elseif p.state == "stuck" then
			local u = p.stuck_unit
			if u.alive then
				p.x, p.y, p.z = u.x + p.ox, p.oy, u.z + p.oz
			else
				land(p, u.x + p.ox, 0.05, u.z + p.oz)
				p.stuck_unit = nil
			end
		elseif p.state == "loot" then
			-- Old loot eventually frees its pooled dart instead of growing
			-- forever during long survival runs.
			if p.life > 30 then
				p.state = "fade"
				p.life = 0
			end
		elseif p.state == "fade" then
			if p.life > 3 then
				p.state = "dead"
			end
		end
	end
	for i = #world.projectiles, 1, -1 do
		if world.projectiles[i].state == "dead" then
			emit(world, { type = "projectile_free", p = world.projectiles[i] })
			table.remove(world.projectiles, i)
		end
	end
end

function M.step(world, dt)
	world.time = world.time + dt
	for _, u in ipairs(world.units) do
		if u.feint_pending then
			u.feint_pending = false
			emit(world, { type = "feint", unit = u })
		end
	end
	for _, u in ipairs(world.units) do
		u.t = u.t + dt
		if u.alive then
			update_state(world, u, dt)
			move_unit(world, u, dt)
		end
	end
	resolve_collisions(world)
	update_projectiles(world, dt)
end

-- Loot ------------------------------------------------------------------------

function M.nearest_loot(world, u)
	local best, best_d2 = nil, math.huge
	for _, p in ipairs(world.projectiles) do
		if p.state == "loot" then
			local dx, dz = p.x - u.x, p.z - u.z
			local d2 = dx * dx + dz * dz
			if d2 < best_d2 then
				best, best_d2 = p, d2
			end
		end
	end
	return best, math.sqrt(best_d2)
end

-- Picks up every loot projectile within radius. Returns the count.
function M.pickup(world, u, radius)
	local count = 0
	local cap = (u.ammo_max or 0) + 2
	for _, p in ipairs(world.projectiles) do
		if p.state == "loot" and u.ammo < cap then
			local dx, dz = p.x - u.x, p.z - u.z
			if dx * dx + dz * dz <= radius * radius then
				p.state = "dead"
				u.ammo = u.ammo + 1
				count = count + 1
			end
		end
	end
	return count
end

function M.alive_count(world, team)
	local n = 0
	for _, u in ipairs(world.units) do
		if u.alive and u.team == team then
			n = n + 1
		end
	end
	return n
end

-- Everyone who is not on `team`; used by free-for-all arena modes.
function M.alive_hostiles(world, team)
	local n = 0
	for _, u in ipairs(world.units) do
		if u.alive and u.team ~= team then
			n = n + 1
		end
	end
	return n
end

return M
