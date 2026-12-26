-- Поведение бойцов: соперники и наёмники. Решает, куда идти, и вызывает действия из combat.lua.
--
-- Правила толпы: на одну цель одновременно замахиваются двое (на именного — трое), остальные кружат рядом.
-- Видит замах — после задержки ставит защиту и угадывает сторону: кто бьёт с одной и той же, того читают.
-- За спиной врага шипы, яма или пламя — пинает.
local C = require("modules.battle.combat")

local M = {}
local sqrt, min, max, abs, atan2 = math.sqrt, math.min, math.max, math.abs, math.atan2 or math.atan

local DEFAULT = { aggr = 0.6, guard = 0.4, react = 0.30, mix = 0.35, kick = 0.1, dodge = 0.08 }

--- skill: множитель умения (1 — как в таблице классов, больше — опаснее).
function M.init(u, p, skill)
	local ai = { strafe = (u.id % 2 == 0) and 1 or -1, strafe_t = 2, cd = 0.4, guard_cd = 0, think = 0, seen_t = 0, order = "charge" }
	for k, v in pairs(DEFAULT) do ai[k] = v end
	for k, v in pairs(p or {}) do ai[k] = v end
	skill = skill or 1
	ai.guard = min(0.92, ai.guard * skill)
	ai.react = ai.react / (0.6 + 0.4 * skill)
	ai.aggr = min(1, ai.aggr * (0.7 + 0.3 * skill))
	ai.skill = skill
	u.ai = ai
	return ai
end

local function go(u, dx, dz, k)
	local l = sqrt(dx * dx + dz * dz)
	if l < 0.001 then u.mx, u.mz = 0, 0 return end
	u.mx, u.mz = dx / l * k, dz / l * k
end

-- Сколько союзников уже замахивается на цель.
local function busy_on(w, me, target)
	local n = 0
	for _, u in ipairs(w.units) do
		if u.alive and u ~= me and u.ai and u.ai.target == target and u.team == me.team then
			local s = u.state
			if s == "up" or s == "ready" or s == "swing" or s == "back" or s == "kick" then n = n + 1 end
		end
	end
	return n
end

local function pick_target(w, u)
	local ai = u.ai
	local best, best_s
	local ax, az, leash
	if ai.order == "follow" and ai.leader and ai.leader.alive then ax, az, leash = ai.leader.x, ai.leader.z, 5.5
	elseif ai.order == "hold" and ai.hold_x then ax, az, leash = ai.hold_x, ai.hold_z, 3.6 end
	for _, t in ipairs(w.units) do
		if t.alive and t.team ~= u.team and t.state ~= "fall" then
			local d = C.dist(u, t)
			local ok = true
			if leash then ok = sqrt((t.x - ax) ^ 2 + (t.z - az) ^ 2) <= leash or d < 2.2 end
			if ok then
				local crowd = 0
				for _, o in ipairs(w.units) do
					if o.alive and o ~= u and o.team == u.team and o.ai and o.ai.target == t then crowd = crowd + 1 end
				end
				local s = d + crowd * 1.7 - (t == ai.target and 1.2 or 0) + (t.player and -0.4 or 0)
				if not best or s < best_s then best, best_s = t, s end
			end
		end
	end
	return best
end

-- Самый срочный замах против меня.
local function threat(w, u)
	local best, left
	for _, a in ipairs(w.units) do
		if a.alive and a.team ~= u.team then
			local s = a.state
			if s == "up" or s == "ready" or (s == "swing" and not a.touched[u]) or s == "kick" then
				local d, dx, dz = C.dist(a, u)
				local reach = s == "kick" and 2.2 or a.st.weapon.reach + C.SPACE + u.r + 0.45
				if d < reach and abs(C.wrap(atan2(dx, dz) - a.face)) < 1.0 then
					local r = s == "up" and a.up_dur - a.t or 0
					if not best or r < left then best, left = a, r end
				end
			end
		end
	end
	return best, left
end

-- Что будет, если толкнуть цель от меня: true — улетит на шипы, в яму или в огонь.
local function hazard_behind(w, u, t)
	local d, dx, dz = C.dist(u, t)
	if d < 0.01 then return false end
	local nx, nz = dx / d, dz / d
	for _, p in ipairs(w.pits) do
		local along = (p.x - t.x) * nx + (p.z - t.z) * nz
		if along > 0 and along < p.r + 2.0 then
			local ox, oz = p.x - t.x - nx * along, p.z - t.z - nz * along
			if ox * ox + oz * oz < (p.r * 0.8) ^ 2 then return true end
		end
	end
	local ex, ez = t.x + nx * 1.9, t.z + nz * 1.9
	if ex * ex + ez * ez > (w.radius - t.r) ^ 2 and C.spiked(w, ex, ez) then return true end
	for i, v in ipairs(w.vents) do
		if C.vent_phase(w, i) ~= "off" and (ex - v.x) ^ 2 + (ez - v.z) ^ 2 < v.r * v.r then return true end
	end
	return false
end
M.hazard_behind = hazard_behind

-- Обходит укрытия и пламя, не жмётся к шипам.
local function steer(w, u)
	local l = sqrt(u.mx * u.mx + u.mz * u.mz)
	if l < 0.05 then return end
	local nx, nz = u.mx / l, u.mz / l
	local function round_it(x, z, r)
		local dx, dz = x - u.x, z - u.z
		local along = dx * nx + dz * nz
		if along < -0.2 or along > r + 2.2 then return end
		local side = dx * nz - dz * nx
		local gap = r + u.r + 0.25
		if abs(side) < gap then
			local s = side >= 0 and -1 or 1
			local k = (gap - abs(side)) / gap * 1.7
			nx, nz = nx + nz * s * k, nz - nx * s * k
			local m = sqrt(nx * nx + nz * nz)
			nx, nz = nx / m, nz / m
		end
	end
	for _, o in ipairs(w.obstacles) do round_it(o.x, o.z, o.r) end
	for _, p in ipairs(w.pits) do round_it(p.x, p.z, p.r + 0.2) end
	for i, v in ipairs(w.vents) do
		if C.vent_phase(w, i) ~= "off" then
			local dx, dz = u.x - v.x, u.z - v.z
			local d = sqrt(dx * dx + dz * dz)
			if d < v.r + u.r + 0.2 then nx, nz = d > 0.01 and dx / d or 1, d > 0.01 and dz / d or 0 l = 1
			else round_it(v.x, v.z, v.r) end
		end
	end
	u.mx, u.mz = nx * l, nz * l
end

local function defend(w, u, dt)
	local ai = u.ai
	local a, left = threat(w, u)
	if u.state == "block" then
		ai.block_left = (ai.block_left or 0) - dt
		if a then ai.block_left = max(ai.block_left, 0.12) end
		if ai.block_left <= 0 then
			C.block(w, u, false)
			ai.guard_cd = 0.15 + C.rnd(w) * 0.3
			-- отбил — сразу отвечает
			ai.cd = min(ai.cd, C.rnd(w) * 0.25)
		elseif a and not u.shield and a.dir ~= u.guard_dir and a ~= ai.reread then
			-- соперник сменил сторону: заметит не каждый
			ai.reread = a
			if C.rnd(w) < ai.guard * 0.6 then u.guard_dir = a.dir end
		end
		return true
	end
	if not a then ai.seen, ai.seen_t = nil, 0 return false end
	if ai.seen ~= a or a.state == "back" then ai.seen, ai.seen_t, ai.decided = a, 0, false end
	ai.seen_t = ai.seen_t + dt
	if ai.decided or ai.guard_cd > 0 or ai.seen_t < ai.react then return false end
	if not (u.state == "idle" or u.state == "back") then return false end
	ai.decided = true
	local roll = C.rnd(w)
	if a.state == "kick" or roll < (ai.dodge or 0) then
		if C.rnd(w) < 0.6 then
			local dx, dz = u.x - a.x, u.z - a.z
			local s = ai.strafe
			return C.dodge(w, u, dx * 0.6 - dz * s, dz * 0.6 + dx * s)
		end
		return false
	end
	if roll < ai.guard + (ai.dodge or 0) then
		C.block(w, u, true)
		if u.state == "block" then
			local seen = ai.read or {}
			ai.read = seen
			-- привычную сторону угадывает почти всегда, новую — как повезёт
			local known = seen[a.dir or "right"] or 0
			local p = 0.50 + ai.guard * 0.25 + min(0.25, known * 0.09)
			if u.shield or C.rnd(w) < p then u.guard_dir = a.dir
			else u.guard_dir = a.dir == "right" and "left" or "right" end
			for k, v in pairs(seen) do seen[k] = v * 0.8 end
			seen[a.dir or "right"] = known + 1
			ai.block_left = max(0.25, left + 0.30) + C.rnd(w) * 0.2
			return true
		end
	end
	ai.guard_cd = 0.25
	return false
end

local function choose_dir(w, u, t)
	local ai = u.ai
	if C.rnd(w) < ai.mix then
		local list = u.st.weapon.moves or { "right", "left", "over", "thrust" }
		local d = list[math.floor(C.rnd(w) * #list) + 1]
		if t.state == "block" and d == ai.last_dir then d = d == "right" and "left" or "right" end
		return d
	end
	return nil
end

local function melee(w, u, t, d, dx, dz, dt)
	local ai, wp = u.ai, u.st.weapon
	local long = wp.reach + C.SPACE
	local reach = long + t.r * 0.5
	u.want = atan2(dx, dz)
	local helpless = t.state == "stagger" or t.state == "down" or t.state == "getup" or t.root > 0 or t.state == "back" and t.bounced
	local limit = (t.boss or t.poise > 20) and 3 or 2
	local slot = helpless or busy_on(w, u, t) < limit
	-- пинок
	if d < C.KICK_RANGE * u.scale + t.r and u.kick_cd <= 0 and u.state == "idle" and ai.cd <= 0.2 and u.stamina > 25 then
		local p = hazard_behind(w, u, t) and (0.35 + ai.kick) or (t.state == "block" and t.block_t > 0.4 and ai.kick * 1.5) or 0
		if p > 0 and C.rnd(w) < p * dt * 6 then
			if C.kick(w, u) then ai.cd = 0.3 return end
		end
	end
	if not slot and d < 5 then
		-- ждёт своей очереди: кружит вокруг цели
		local keep = max(reach + 0.7, 2.7)
		local back = d < keep and -0.9 or (d > keep + 1 and 0.6 or 0)
		go(u, -dz * ai.strafe + dx * back, dx * ai.strafe + dz * back, 0.55)
		return
	end
	local want = wp.near and long * 0.80 or wp.reach > 2.1 and reach * 0.76 or reach * 0.76
	if d > reach * 0.90 then
		go(u, dx - dz * ai.strafe * 0.18, dz + dx * ai.strafe * 0.18, 1)
	elseif d < (wp.near and long * 0.60 or wp.reach > 2.1 and 1.65 or 1.45) then
		go(u, -dx, -dz, 0.95)
	elseif d > want then
		go(u, dx, dz, 0.5)
	else
		go(u, -dz * ai.strafe, dx * ai.strafe, 0.35)
	end
	if u.state == "idle" and ai.cd <= 0 and u.stamina > wp.st * 0.9 and d < reach * 0.98 and abs(C.wrap(u.want - u.face)) < 0.45 then
		local hold = C.rnd(w) < 0.22 * ai.skill and t.state == "block"
		local dir = choose_dir(w, u, t)
		if C.attack(w, u, dir, hold) then
			ai.last_dir = u.dir
			ai.hold_t = hold and 0.15 + C.rnd(w) * 0.45 or nil
			-- серия: уставший и осторожный бьёт реже
			local again = C.rnd(w) < ai.aggr * 0.75 and u.stamina > wp.st * 3
			ai.cd = again and 0.02 or (0.35 + C.rnd(w) * 1.1) * (1.35 - ai.aggr) / (ai.calm or 1) ^ 2
		end
	end
end

local function clear_line(w, u, t, d, dx, dz)
	local nx, nz = dx / d, dz / d
	for _, o in ipairs(w.units) do
		if o.alive and o ~= u and o.team == u.team then
			local along = (o.x - u.x) * nx + (o.z - u.z) * nz
			if along > 0.3 and along < d then
				local side = abs((o.x - u.x) * nz - (o.z - u.z) * nx)
				if side < 0.75 then return false end
			end
		end
	end
	return true
end

local function ranged(w, u, t, d, dx, dz)
	local ai, r = u.ai, u.st.ranged
	if not r or u.ammo <= 0 then return false end
	u.want = atan2(dx, dz)
	if u.state == "aim" then
		go(u, 0, 0, 0)
		if d < 1.8 then C.cancel_aim(w, u) return false end
		if u.t > r.up * 0.9 + (ai.aim_t or 0.3) and not u.fire then C.fire(w, u, t) ai.cd = 0.8 + C.rnd(w) * (r.kind == "bow" and 0.6 or 2.2) end
		return true
	end
	if u.state == "throw" or u.state == "reload" then
		go(u, d < 4 and -dx or -dz * ai.strafe, d < 4 and -dz or dx * ai.strafe, d < 4 and 1 or 0.4)
		return true
	end
	local lo, hi = 3.6, 14
	if r.kind == "net" then
		lo, hi = 2.4, 6.5
		if t.root > 0 or t.state == "dodge" then return false end
	end
	if u.state == "idle" and ai.cd <= 0 and d > lo and d < hi and clear_line(w, u, t, d, dx, dz) then
		if C.aim(w, u) then ai.aim_t = 0.15 + C.rnd(w) * 0.5 end
		return true
	end
	if ai.keep and d > 2.6 then
		local k = ai.keep
		if d < k - 1.5 then go(u, -dx - dz * ai.strafe * 0.5, -dz + dx * ai.strafe * 0.5, 0.95)
		elseif d > k + 2 then go(u, dx, dz, 1)
		else go(u, -dz * ai.strafe, dx * ai.strafe, 0.5) end
		return true
	end
	return false
end

function M.update(w, dt)
	for _, u in ipairs(w.units) do
		local ai = u.ai
		if ai and u.alive and u.state ~= "fall" then
			ai.cd, ai.guard_cd = ai.cd - dt, ai.guard_cd - dt
			ai.strafe_t = ai.strafe_t - dt
			if ai.strafe_t <= 0 then ai.strafe, ai.strafe_t = -ai.strafe, 1.5 + C.rnd(w) * 3 end
			ai.think = ai.think - dt
			local t = ai.target
			if not t or not t.alive or t.state == "fall" or ai.think <= 0 then
				t = pick_target(w, u)
				ai.target, ai.think = t, 0.5 + C.rnd(w) * 0.7
			end
			u.mx, u.mz = 0, 0
			if u.state == "ready" and u.hold then
				ai.hold_t = (ai.hold_t or 0) - dt
				if ai.hold_t <= 0 then
					if C.rnd(w) < ai.mix * 0.5 then C.redirect(w, u, u.dir == "right" and "left" or "right") end
					C.release(w, u)
				end
			end
			if w.peace then -- бой ещё не начался или уже кончился
				if t then local _, dx, dz = C.dist(u, t) u.want = atan2(dx, dz) end
			elseif t then
				local d, dx, dz = C.dist(u, t)
				local guarding = defend(w, u, dt)
				if guarding and u.state == "block" then
					u.want = atan2(dx, dz)
					if ai.seen then u.want = atan2(ai.seen.x - u.x, ai.seen.z - u.z) end
					go(u, -dx, -dz, 0.25)
				elseif not ranged(w, u, t, d, dx, dz) then
					melee(w, u, t, d, dx, dz, dt)
				end
			else
				-- врагов рядом нет: держится возле старшего или на своём месте
				local px, pz
				if ai.order == "hold" and ai.hold_x then px, pz = ai.hold_x, ai.hold_z
				elseif ai.leader and ai.leader.alive then
					local fx, fz = C.forward(ai.leader.face)
					local rx, rz = C.right(ai.leader.face)
					local k = ai.slot or 1
					px = ai.leader.x - fx * 1.3 + rx * (k == 2 and -1.7 or k == 3 and 0 or 1.7)
					pz = ai.leader.z - fz * 1.3 + rz * (k == 2 and -1.7 or k == 3 and 0 or 1.7)
					if k == 3 then px, pz = px - fx, pz - fz end
					u.want = ai.leader.face
				end
				if px then
					local dx, dz = px - u.x, pz - u.z
					local d = sqrt(dx * dx + dz * dz)
					if d > 0.5 then go(u, dx, dz, min(1, d * 0.6)) if d > 2 then u.want = atan2(dx, dz) end end
				end
				if u.state == "block" then C.block(w, u, false) end
			end
			steer(w, u)
		end
	end
end

--- Приказ отряду: charge — в атаку, follow — за мной, hold — держать место.
function M.order(w, leader, order)
	for _, u in ipairs(w.units) do
		if u.ai and u.team == leader.team and u ~= leader then
			u.ai.order, u.ai.leader, u.ai.think = order, leader, 0
			if order == "hold" then u.ai.hold_x, u.ai.hold_z = u.x, u.z end
		end
	end
end

return M
