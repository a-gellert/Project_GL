-- Enemy behaviour. Sets move_x/move_z/want_face and fires combat_system actions.
--
-- Warband-inspired crowd rules:
--   * only a couple of fighters commit to the same target at once;
--   * the rest circle just outside weapon reach and look for an opening;
--   * everyone can guard, but shield users are much better at it;
--   * AI reacts to wind-ups with a human-ish delay and occasionally feints;
--   * AI kicks a target that turtles behind a guard;
--   * arena free-for-all makes units pick their own nearest hostile target.
local combat = require("modules.combat_system")

local M = {}

M.MAX_ATTACKERS = 2

-- kind -> guard skill, reaction delay, feint chance
local SKILL = {
	runner = { guard = 0.30, react = 0.26, feint = 0.02, cd_min = 0.45, cd_max = 0.95 },
	minion = { guard = 0.24, react = 0.30, feint = 0.00, cd_min = 0.55, cd_max = 1.15 },
	raider = { guard = 0.58, react = 0.19, feint = 0.12, cd_min = 0.55, cd_max = 1.15 },
	thrower = { guard = 0.34, react = 0.22, feint = 0.00, cd_min = 1.20, cd_max = 2.00 },
	mutant = { guard = 0.50, react = 0.17, feint = 0.08, cd_min = 0.42, cd_max = 0.88 },
	brute = { guard = 0.84, react = 0.21, feint = 0.00, cd_min = 0.85, cd_max = 1.45 },
	boss = { guard = 0.88, react = 0.14, feint = 0.18, cd_min = 0.35, cd_max = 0.80 },
}

local function dist(a, b)
	local dx, dz = b.x - a.x, b.z - a.z
	return math.sqrt(dx * dx + dz * dz), dx, dz
end

local function set_move(u, dx, dz, k)
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 0.001 then
		u.move_x, u.move_z = 0, 0
	else
		u.move_x, u.move_z = dx / len * k, dz / len * k
	end
end

local function choose_target(world, u, player)
	if not world.ffa then
		return player
	end
	local best, best_d = nil, math.huge
	local on_player = 0
	for _, other in ipairs(world.units) do
		if other.alive and other.ai and other.ai.target == player then
			on_player = on_player + 1
		end
	end
	for _, other in ipairs(world.units) do
		if other.alive and other.team ~= u.team then
			local d = dist(u, other)
			if other == player then
				-- The player is the main character, but not everyone should
				-- ignore the other hidden teams and dogpile him.
				d = d + 1.5
				if on_player >= 2 then d = d + 3 end
			end
			if d < best_d then
				best, best_d = other, d
			end
		end
	end
	return best
end

-- How many fighters are already committed to this target?
local function attackers_on(world, target)
	local n = 0
	for _, u in ipairs(world.units) do
		if u.alive and u.ai and u.ai.target == target then
			local s = u.state
			if s == "attack" or s == "throw" or s == "charge" or s == "kick" then
				n = n + 1
			end
		end
	end
	return n
end

-- Find the most imminent melee threat against this unit.
local function find_threat(world, u)
	local best, best_time = nil, math.huge
	for _, a in ipairs(world.units) do
		if a.alive and a.team ~= u.team
			and (a.state == "attack" or a.state == "kick") and not a.hit_done then
			local dx, dz = u.x - a.x, u.z - a.z
			local d = math.sqrt(dx * dx + dz * dz)
			local reach = (a.cur_reach or a.reach or 2.0) + u.r + a.r + 0.45
			if d > 0.01 and d <= reach then
				local fx, fz = combat.forward(a.face)
				if (fx * dx + fz * dz) / d > 0.15 then
					local remaining = (a.cur_windup or 0) - a.t
					if remaining > -0.05 and remaining < best_time then
						best, best_time = a, remaining
					end
				end
			end
		end
	end
	return best, best_time
end

local function release_guard(u)
	if u.state == "block" then
		combat.set_guard(u, false, false)
	end
	u.ai.guard_hold = false
	u.ai.block_t = 0
end

local function try_guard(world, u, dt)
	local threat, remaining = find_threat(world, u)
	if not threat then
		u.ai.threat_id = nil
		u.ai.threat_t = 0
		return false
	end

	if u.state == "block" then
		u.ai.block_t = math.max(u.ai.block_t or 0, 0.18)
		return true
	end
	if u.state ~= "idle" and u.state ~= "recover" then
		return false
	end
	if (u.blockstun or 0) > 0 then
		return false
	end
	if (u.ai.guard_cd or 0) > 0 or u.guard_broken then
		return false
	end

	if u.ai.threat_id ~= threat then
		u.ai.threat_id = threat
		u.ai.threat_t = 0
	end
	u.ai.threat_t = u.ai.threat_t + dt

	local can_react = u.ai.threat_t >= u.ai.reaction
		or (remaining < 0.10 and math.random() < 0.30 * u.ai.guard_skill)
	if can_react then
		if math.random() < u.ai.guard_skill and combat.set_guard(u, true, true) then
			u.ai.guard_hold = true
			u.ai.block_t = 0.35 + math.random() * 0.45
		else
			u.ai.guard_cd = 0.30 + math.random() * 0.25
			-- a failed read means the hit lands; do not try again this swing
			u.ai.threat_id = threat
			u.ai.threat_t = 0
		end
	end
	return u.state == "block"
end

local function maybe_kick(world, u, target)
	if not target or target.state ~= "block" then
		u.ai.kick_t = 0
		return false
	end
	local d = dist(u, target)
	if d > 1.9 or (u.kick_cd or 0) > 0 then
		u.ai.kick_t = 0
		return false
	end
	if u.state ~= "idle" and u.state ~= "recover" then return false end
	u.ai.kick_t = (u.ai.kick_t or 0) + world.dt
	if u.ai.kick_t > 0.18 and math.random() < 0.55 then
		u.ai.kick_t = 0
		return combat.start_kick(u)
	end
	return false
end

local function think_melee(world, u, target, d, dx, dz, has_token)
	local range = (u.reach or 2.0) + target.r * 0.35
	u.want_face = combat.face_to(dx, dz)

	if maybe_kick(world, u, target) then
		return
	end

	-- Finish a staggered or guard-broken target even if the token budget is full.
	local punish = target.state == "stagger"
		or (target.state == "recover" and target.t > 0.12)
		or (target.state == "block" and target.guard_broken)

	if not has_token and d < 4.6 and not punish then
		-- wait for a slot: circle around the target, keep weapon distance
		local sx, sz = -dz * u.ai.strafe, dx * u.ai.strafe
		local back = d < range * 0.8 and -0.65 or 0.15
		set_move(u, sx + dx * back, sz + dz * back, 0.58)
		return
	end

	if d > range * 0.92 then
		-- approach with a slight per-unit offset so the crowd doesn't stack
		local sx, sz = -dz * u.ai.strafe * 0.30, dx * u.ai.strafe * 0.30
		set_move(u, dx + sx, dz + sz, 1)
	else
		u.move_x, u.move_z = 0, 0
		if u.cooldown <= 0 and u.state == "idle" and (has_token or punish) then
			-- Feint at a turtle to bait a chamber/parry, then hit for real.
			if target.state == "block" and u.ai.feint > 0 and math.random() < u.ai.feint then
				if combat.start_attack(u) then
					u.ai.feint_pending = true
					u.ai.feint_at = 0.09 + math.random() * 0.08
					u.cooldown = 0.55 + math.random() * 0.35
				end
			else
				combat.start_attack(u)
				if u.max_combo > 1 and target.state ~= "block" and math.random() < 0.55 then
					u.queued = true
				end
				u.cooldown = u.ai.cd_min + math.random() * (u.ai.cd_max - u.ai.cd_min)
			end
		end
	end
end

local function think_thrower(world, u, target, d, dx, dz)
	u.want_face = combat.face_to(dx, dz)
	if d < 5 then
		set_move(u, -dx, -dz, 0.9)
	elseif d > 10 then
		set_move(u, dx, dz, 1)
	else
		local sx, sz = -dz * u.ai.strafe, dx * u.ai.strafe
		set_move(u, sx, sz, 0.4)
		if u.cooldown <= 0 and u.state == "idle" then
			combat.start_enemy_throw(u, target)
			u.cooldown = 1.8 + math.random() * 1.2
		end
	end
	if d < 2.2 and u.cooldown <= 0 and u.state == "idle" then
		combat.start_attack(u)
		u.cooldown = 1.2
	end
end

local function think_boss(world, u, target, d, dx, dz)
	u.ai.charge_cd = (u.ai.charge_cd or 5) - world.dt
	if u.ai.charge_cd <= 0 and d > 5 and d < 14 and u.state == "idle" then
		u.want_face = combat.face_to(dx, dz)
		u.face = u.want_face
		combat.start_charge(u, target)
		u.ai.charge_cd = 6 + math.random() * 3
		return
	end
	think_melee(world, u, target, d, dx, dz, true)
end

function M.init_unit(u, ai_kind)
	local s = SKILL[u.kind] or SKILL.raider
	u.ai = {
		kind = ai_kind,
		strafe = math.random() < 0.5 and -1 or 1,
		cd_min = s.cd_min, cd_max = s.cd_max,
		guard_skill = s.guard,
		reaction = s.react,
		feint = s.feint,
		retarget = 0,
		guard_cd = 0,
		threat_t = 0,
		block_t = 0,
		kick_t = 0,
		guard_hold = false,
	}
	if ai_kind == "boss" then
		u.ai.charge_cd = 4
	end
end

function M.update(world, player, dt)
	world.dt = dt
	for _, u in ipairs(world.units) do
		if u.alive and u.ai then
			u.ai.retarget = (u.ai.retarget or 0) - dt
			local target = u.ai.target
			local committed = u.state == "attack" or u.state == "throw"
				or u.state == "charge" or u.state == "kick"
			if not target or not target.alive or (u.ai.retarget <= 0 and not committed) then
				target = choose_target(world, u, player)
				u.ai.target = target
				u.ai.retarget = 1.6 + math.random() * 2.2
			end
			u.ai.guard_cd = math.max(0, (u.ai.guard_cd or 0) - dt)
			u.ai.strafe_t = (u.ai.strafe_t or (2 + math.random() * 3)) - dt
			if u.ai.strafe_t <= 0 then
				u.ai.strafe = -u.ai.strafe
				u.ai.strafe_t = 2 + math.random() * 3
			end

			-- A feint is a real wind-up that gets cancelled into guard.
			if u.ai.feint_pending and u.state ~= "attack" then
				u.ai.feint_pending = false
				u.ai.feint_at = nil
			elseif u.ai.feint_pending and u.t >= u.ai.feint_at then
				u.ai.feint_pending = false
				u.ai.feint_at = nil
				combat.set_guard(u, true, true)
				u.ai.guard_hold = true
				u.ai.block_t = 0.18
			end

			-- A guard break / hit-stun forces the guard down. Let the AI recover
			-- its stance after a short delay instead of never guarding again.
			if u.guard_broken then
				u.ai.broken_t = (u.ai.broken_t or 0.65) - dt
				if u.ai.broken_t <= 0 then
					u.ai.broken_t = nil
					u.ai.guard_cd = 0.35 + math.random() * 0.25
					combat.set_guard(u, false, false)
				end
			end

			if target and target.alive then
				local d, dx, dz = dist(u, target)
				u.want_face = combat.face_to(dx, dz)

				-- Guard reaction has priority while the unit is not committed.
				try_guard(world, u, dt)

				-- Block-hold timer: keep the guard up through the swing, then drop.
				if u.ai.guard_hold then
					if u.state == "block" then
						u.ai.block_t = (u.ai.block_t or 0) - dt
						if u.ai.block_t <= 0 then
							release_guard(u)
							u.ai.guard_cd = 0.16 + math.random() * 0.16
						end
					else
						u.ai.guard_hold = false
					end
				end

				if (u.blockstun or 0) > 0 then
					u.move_x, u.move_z = 0, 0
				elseif u.state == "idle" or u.state == "recover" then
					local kind = u.ai.kind
					if kind == "thrower" then
						think_thrower(world, u, target, d, dx, dz)
					elseif kind == "boss" then
						think_boss(world, u, target, d, dx, dz)
					else
						local has_token = attackers_on(world, target) < M.MAX_ATTACKERS
						think_melee(world, u, target, d, dx, dz, has_token)
					end
				else
					u.move_x, u.move_z = 0, 0
					u.want_face = combat.face_to(dx, dz)
				end
			else
				u.move_x, u.move_z = 0, 0
			end
		end
	end
end

return M
