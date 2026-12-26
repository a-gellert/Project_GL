-- Бой на плоскости XZ. Без движка: координаты, время, события. Проверяется в LuaJIT (tools/test_combat.lua).
--
-- Как в Mount & Blade: удар — это замах, проход клинка и возврат. Замах можно придержать и отпустить в нужный
-- момент. Клинок задевает врага тогда, когда проходит через него, а не весь сектор сразу. Удар идёт с одной из
-- четырёх сторон: right (справа), left (слева), over (сверху), thrust (укол). Щит держит любую сторону, но
-- ломается; оружием отбивают только угаданную. Пинок сбивает защиту и отправляет на шипы, в яму и в пламя.
--
-- Боец смотрит в (sin face, cos face). Угол цели относительно взгляда: плюс — слева, минус — справа.
local stats = require("modules.battle.stats")

local M = {}

M.GRAVITY = 9.8
M.READY_MAX = 1.6       -- дольше замах не удержать, удар пойдёт сам
M.CHARGE_TIME = 0.75    -- за столько придержанный замах набирает полную силу
M.CHARGE_BONUS = 0.40
M.PARRY = 0.20          -- поднял защиту не раньше чем за столько до удара — отбил
M.KICK_RANGE, M.KICK_COST, M.KICK_CD = 1.45, 14, 0.9
M.DODGE_TIME, M.DODGE_SAFE, M.DODGE_SPEED = 0.44, 0.28, 7.2
M.BASH_RANGE = 1.75
M.STAMINA_DELAY = 0.55
M.BODY = 0.52
-- Прибавка к длине любого оружия: бойцы держатся на шаг друг от друга, и за спиной героя видно соперника.
M.SPACE = 0.45
M.STEADY = 1.1          -- после пошатывания столько секунд держится крепче

local DIRS = { right = true, left = true, over = true, thrust = true }
local DIR = {
	right  = { dmg = 1.00, reach = 1.00, step = 1.5 },
	left   = { dmg = 1.00, reach = 1.00, step = 1.5 },
	over   = { dmg = 1.18, reach = 0.96, step = 1.7, arc = 46, up = 1.08, back = 1.08 },
	thrust = { dmg = 1.05, reach = 1.14, step = 2.4, arc = 30, up = 0.98 },
}
M.DIR = DIR

-- Насколько боец подвижен в каждом состоянии и как быстро разворачивается.
local MOVE = { idle = 1, up = 0.72, ready = 0.62, swing = 0.35, back = 0.55, block = 0.52, aim = 0.45, reload = 0.55, kick = 0, bash = 0.2, stagger = 0, down = 0, getup = 0, dodge = 0, fall = 0, dead = 0, throw = 0.3, taunt = 0 }
local TURN = { idle = 12, up = 9, ready = 9, swing = 3.0, back = 6, block = 9, aim = 10, reload = 8, bash = 4, kick = 2, throw = 6 }

local sin, cos, sqrt, abs, min, max, atan2, pi = math.sin, math.cos, math.sqrt, math.abs, math.min, math.max, math.atan2 or math.atan, math.pi

local function wrap(a)
	while a > pi do a = a - 2 * pi end
	while a < -pi do a = a + 2 * pi end
	return a
end
M.wrap = wrap

local function emit(w, ev) w.events[#w.events + 1] = ev end

-- Свой генератор: одинаковый бой в браузере и в тестах.
local function rnd(w)
	w.seed = (w.seed * 16807) % 2147483647
	return w.seed / 2147483647
end
M.rnd = rnd

function M.forward(face) return sin(face), cos(face) end
function M.right(face) return -cos(face), sin(face) end
function M.face_to(dx, dz) return atan2(dx, dz) end

local function dist(a, b)
	local dx, dz = b.x - a.x, b.z - a.z
	return sqrt(dx * dx + dz * dz), dx, dz
end
M.dist = dist

--- layout: { radius, obstacles = {{x,z,r,h}}, spikes = {{a,w}} (градусы), pits = {{x,z,r}}, vents = {{x,z,r}} }
function M.new_world(layout, seed)
	return {
		units = {}, shots = {}, events = {}, time = 0,
		seed = math.floor(seed or 1) % 2147483646 + 1,
		radius = layout.radius, obstacles = layout.obstacles or {}, spikes = layout.spikes or {},
		pits = layout.pits or {}, vents = layout.vents or {},
	}
end

--- cfg: st (stats.build), team, x, z, face, scale, poise, player, name, ai, gear, look
function M.add_unit(w, cfg)
	local st = cfg.st
	local u = {
		id = #w.units + 1 + (w.gone or 0), team = cfg.team, player = cfg.player, name = cfg.name, class = cfg.class, boss = cfg.boss,
		x = cfg.x, z = cfg.z, y = 0, face = cfg.face or 0, scale = cfg.scale or 1, poise = cfg.poise or 8,
		gear = cfg.gear, look = cfg.look, ref = cfg.ref,
		st = st, hp = st.hp, max_hp = st.hp, stamina = st.stamina, max_stamina = st.stamina,
		shield = st.shield and { hp = st.shield.hp, max = st.shield.max, arc = st.shield.arc, bash = st.shield.bash } or nil,
		ammo = st.ammo, max_ammo = st.ammo, loaded = true,
		state = "idle", t = 0, alive = true, vx = 0, vz = 0, mx = 0, mz = 0, speed = 0,
		push = 0, root = 0, bleed = 0, burn = 0, dot = 0, delay = 0, kick_cd = 0, chain = 0, block_on = false, block_t = 9,
		stagger_dur = 0, hits = 0, kills = 0, dealt = 0, taken = 0, combo = 0, combo_t = 0,
	}
	u.r = M.BODY * u.scale
	u.want = u.face
	w.units[#w.units + 1] = u
	return u
end

local function set(u, state)
	u.state, u.t = state, 0
end

local function spend(u, n)
	u.stamina = u.stamina - n
	u.delay = M.STAMINA_DELAY
	if u.stamina < 0 then u.stamina = 0 end
end

function M.free(u) return u.alive and u.state == "idle" end

-- =============================================================== ДЕЙСТВИЯ
local function next_dir(u)
	local moves = u.st.weapon.moves
	u.chain = u.chain + 1
	if moves then return moves[(u.chain - 1) % #moves + 1] end
	local c = (u.chain - 1) % 3
	return c == 0 and "right" or c == 1 and "left" or "over"
end

--- Нажали «удар». dir — сторона или nil (тогда по порядку оружия). hold — держать замах, пока не отпустят.
function M.attack(w, u, dir, hold)
	if not u.alive then return false end
	local s = u.state
	if s == "block" and u.shield and u.block_t > 0.12 then return M.bash(w, u) end
	if s == "back" or s == "bash" then -- следующий удар в серии ждёт конца возврата
		if u.t > u.dur * 0.25 then u.queue = { dir = dir, hold = hold } end
		return false
	end
	if s == "swing" then u.queue = { dir = dir, hold = hold } return false end
	if s ~= "idle" and s ~= "block" then return false end
	if u.stamina < 4 then emit(w, { type = "tired", unit = u }) return false end
	local wp = u.st.weapon
	dir = DIRS[dir] and dir or next_dir(u)
	local d = DIR[dir]
	local rate = u.st.rate * (u.stamina < 15 and 0.8 or 1)
	set(u, "up")
	u.dir, u.hold, u.queue, u.charge = dir, hold, nil, 0
	u.up_dur = wp.up * (d.up or 1) / rate
	u.swing_dur = wp.swing / (0.6 + 0.4 * rate)
	u.back_dur = wp.back * (d.back or 1) / rate
	u.block_on = false
	emit(w, { type = "windup", unit = u, dir = dir })
	return true
end

--- Отпустили «удар».
function M.release(w, u)
	u.hold = false
	if u.queue then u.queue.hold = false end
end

--- Сменить сторону, пока замах ещё не отпущен (финт).
function M.redirect(w, u, dir)
	if (u.state == "up" or u.state == "ready") and DIRS[dir] and dir ~= u.dir then
		u.dir = dir
		u.state, u.t = "up", min(u.t, u.up_dur * 0.35)
		spend(u, 2)
		emit(w, { type = "windup", unit = u, dir = dir, feint = true })
		return true
	end
	return false
end

--- Защита: держится, пока on. Во время замаха отменяет удар.
function M.block(w, u, on)
	if not u.alive then return end
	u.block_on = on
	if on then
		local s = u.state
		if s == "idle" or s == "up" or s == "ready" or (s == "back" and u.t > u.dur * 0.45) then
			if s == "up" or s == "ready" then emit(w, { type = "feint", unit = u }) end
			set(u, "block")
			u.block_t, u.queue = 0, nil
			u.guard_dir = nil
			emit(w, { type = "guard", unit = u })
		end
	elseif u.state == "block" then
		set(u, "idle")
	end
end

function M.bash(w, u)
	if u.stamina < 8 then return false end
	spend(u, 12)
	set(u, "bash")
	u.dur, u.done, u.queue = 0.5, false, nil
	emit(w, { type = "bash", unit = u })
	return true
end

function M.kick(w, u)
	local s = u.state
	if not u.alive or u.kick_cd > 0 or u.root > 0 or not (s == "idle" or s == "block" or s == "up" or s == "ready" or (s == "back" and u.t > u.dur * 0.4)) then return false end
	if u.stamina < M.KICK_COST * 0.6 then emit(w, { type = "tired", unit = u }) return false end
	spend(u, M.KICK_COST)
	set(u, "kick")
	u.dur, u.done, u.kick_cd, u.queue = 0.62, false, M.KICK_CD, nil
	emit(w, { type = "kick", unit = u })
	return true
end

--- Уклонение в сторону dx,dz; без направления — назад.
function M.dodge(w, u, dx, dz)
	local s = u.state
	if not u.alive or u.root > 0 or not (s == "idle" or s == "block" or s == "up" or s == "ready" or s == "back") then return false end
	if u.stamina < u.st.dodge_cost * 0.6 then emit(w, { type = "tired", unit = u }) return false end
	spend(u, u.st.dodge_cost)
	local l = sqrt(dx * dx + dz * dz)
	if l < 0.1 then
		dx, dz = M.forward(u.face)
		dx, dz, l = -dx, -dz, 1
	end
	u.dodge_x, u.dodge_z = dx / l, dz / l
	set(u, "dodge")
	u.queue = nil
	emit(w, { type = "dodge", unit = u, rel = wrap(atan2(u.dodge_x, u.dodge_z) - u.face) })
	return true
end

function M.taunt(w, u)
	if u.state ~= "idle" then return false end
	set(u, "taunt")
	u.dur = 1.0
	emit(w, { type = "taunt", unit = u })
	return true
end

-- Бросок и выстрел: aim — целится, пока держат; release — летит.
function M.aim(w, u)
	local r = u.st.ranged
	if not r or u.ammo <= 0 or u.state ~= "idle" and u.state ~= "block" then
		if r and u.ammo <= 0 and u.state == "idle" then emit(w, { type = "empty", unit = u }) end
		return false
	end
	if r.kind == "bow" and not u.loaded then
		set(u, "reload")
		u.dur = r.reload / u.st.rate
		emit(w, { type = "reload", unit = u })
		return false
	end
	set(u, "aim")
	u.pitch, u.fire = 0, false
	emit(w, { type = "aim", unit = u })
	return true
end

function M.cancel_aim(w, u)
	if u.state == "aim" then set(u, "idle") end
end

--- target — куда лететь (упреждение и навес считаются сами); без цели — вперёд.
function M.fire(w, u, target)
	if u.state ~= "aim" then return false end
	u.fire, u.fire_at = true, target
	return true
end

local function launch(w, u)
	local r, target = u.st.ranged, u.fire_at
	local fx, fz = M.forward(u.face)
	local rx, rz = M.right(u.face)
	local sx, sz, sy = u.x + rx * 0.3 + fx * 0.5, u.z + rz * 0.3 + fz * 0.5, 1.35 * u.scale
	local g = r.kind == "bow" and 2.5 or M.GRAVITY
	local vx, vy, vz
	if target and target.alive then
		local tx, tz = target.x, target.z
		local d = sqrt((tx - sx) ^ 2 + (tz - sz) ^ 2)
		local t = max(0.05, d / r.speed)
		local lead = u.player and 0.9 or 0.55
		tx, tz = tx + target.vx * t * lead, tz + target.vz * t * lead
		local miss = (u.player and 0.10 or 0.28) * d * 0.12
		tx, tz = tx + (rnd(w) - 0.5) * miss, tz + (rnd(w) - 0.5) * miss
		d = sqrt((tx - sx) ^ 2 + (tz - sz) ^ 2)
		t = max(0.05, d / r.speed)
		vx, vz = (tx - sx) / t, (tz - sz) / t
		vy = (1.0 * target.scale - sy) / t + 0.5 * g * t
	else
		local pitch = u.pitch or 0
		vx, vz, vy = fx * r.speed * cos(pitch), fz * r.speed * cos(pitch), r.speed * sin(pitch) + (r.kind == "bow" and 0.3 or 2.0)
	end
	u.ammo = u.ammo - 1
	if r.kind == "bow" then u.loaded = false end
	local p = { x = sx, y = sy, z = sz, vx = vx, vy = vy, vz = vz, g = g, owner = u, team = u.team, kind = r.kind, id = u.st.ranged_id, item = r, life = 0, fly = true }
	w.shots[#w.shots + 1] = p
	emit(w, { type = "shot", unit = u, shot = p })
end

-- ================================================================== УРОН
local function drop_to(u, state, dur)
	set(u, state)
	u.stagger_dur, u.dur, u.queue, u.hold = dur, dur, nil, false
end

function M.stagger(w, u, dur)
	if not u.alive or u.state == "down" or u.state == "fall" then return end
	if u.state == "getup" and u.t < 0.4 then return end
	drop_to(u, "stagger", dur)
	u.block_on = false
end

local function knockdown(w, u)
	if not u.alive or u.state == "down" or u.state == "fall" then return end
	drop_to(u, "down", 0.95)
	u.block_on = false
	emit(w, { type = "down", unit = u })
end

local function kill(w, u, by, how)
	if not u.alive then return end
	u.alive, u.hp = false, 0
	by = by or (u.pusher_t and w.time - u.pusher_t < 4 and u.pusher) or u.last_by
	if u.state ~= "fall" then set(u, "dead") end
	u.dead_t = w.time
	if by and by ~= u then by.kills = by.kills + 1 end
	emit(w, { type = "death", unit = u, by = by, how = how, dir = by and by.dir })
end
M.kill = kill

local function push(w, u, dx, dz, power, by)
	local l = sqrt(dx * dx + dz * dz)
	if l < 0.001 then return end
	local k = power / (u.scale * u.scale) / (u.poise > 20 and 1.35 or 1)
	u.vx, u.vz = dx / l * k, dz / l * k
	u.push, u.pusher, u.pusher_t = 0.45, by, w.time
end

-- Прикрыт ли боец с той стороны, откуда удар.
local function covered(u, dx, dz, arc)
	return abs(wrap(atan2(dx, dz) - u.face)) <= math.rad(arc) * 0.5
end

local function hurt(w, t, a, dmg, info)
	t.hp = t.hp - dmg
	t.taken = t.taken + dmg
	t.last_by = a or t.last_by
	if a then a.dealt = a.dealt + dmg end
	info.type, info.unit, info.by, info.dmg = "hit", t, a, dmg
	emit(w, info)
	if t.hp <= 0 then kill(w, t, a, info.how) return true end
	return false
end
M.hurt = hurt

--- Какой силы удар боец выдержит, не пошатнувшись. Тяжёлый замах лёгким ударом не прервать,
--- и сразу после одного удара второй такой же уже не сбивает: в угол не зажмут.
function M.hold_on(t)
	local k = t.poise
	local heavy = t.st.weapon.w
	if heavy >= 3 and (t.state == "swing" or t.state == "ready" or (t.state == "up" and t.t > t.up_dur * 0.35)) then k = k + 6 + heavy * 5 end
	if (t.steady or 0) > 0 then k = k + 22 end
	return k
end

--- Удар клинком по одному врагу. Возвращает "stop", если клинок остановлен.
local function strike(w, a, t, d, dx, dz)
	local wp, dir = a.st.weapon, a.dir
	local dd = DIR[dir]
	if t.state == "dodge" and t.t < M.DODGE_SAFE then
		if not t.dodged or t.dodged ~= a then
			t.dodged = a
			emit(w, { type = "evade", unit = t, by = a })
		end
		return nil
	end
	-- Сближение усиливает удар, отступление ослабляет.
	local nx, nz = dx / max(d, 0.01), dz / max(d, 0.01)
	local closing = (a.vx - t.vx) * nx + (a.vz - t.vz) * nz
	local speed = max(0.8, min(1.35, 1 + closing * 0.05))
	local side = dir ~= "thrust" and wp.side or (dir == "thrust" and wp.thrust) or 1
	local raw = a.st.dmg * dd.dmg * side * (1 + a.charge * M.CHARGE_BONUS) * speed * (0.92 + rnd(w) * 0.16) * (a.swing_mul or 1)
	if wp.near and d < wp.near + 0.25 then raw = raw * 0.45 end
	local kind = (dir == "thrust" and wp.type == "cut") and "pierce" or ((wp.side and dir ~= "thrust") and "blunt" or wp.type)

	if t.state == "block" and a.hits_through ~= t then
		local by_shield = t.shield ~= nil
		local arc = by_shield and t.shield.arc or 150
		if covered(t, -dx, -dz, arc) then
			local right_side = by_shield or t.guard_dir == nil or t.guard_dir == dir
			if right_side then
				if t.block_t <= M.PARRY then
					emit(w, { type = "parry", unit = t, by = a })
					t.stamina = min(t.max_stamina, t.stamina + 12)
					M.stagger(w, a, a.poise > 30 and 0.55 or 0.95)
					push(w, a, -dx, -dz, 2.2, t)
					a.push = 0.12
					t.block_t = 9
					return "stop"
				end
				local heavy = wp.w >= 3
				if by_shield then
					t.shield.hp = t.shield.hp - raw * (wp.shield or 1) * 0.8
					spend(t, raw * 0.28)
				else
					-- Лёгким оружием тяжёлый удар гасится не весь.
					local through = max(0, wp.w - t.st.weapon.w) * 0.07
					spend(t, raw * (0.62 + through))
					if through > 0 then
						if hurt(w, t, a, raw * through * stats.armor_factor(t.st.armor, kind), { how = "blade", dir = dir, kind = kind, chip = true }) then return "stop" end
					end
				end
				emit(w, { type = "block", unit = t, by = a, shield = by_shield, heavy = heavy })
				push(w, t, dx, dz, heavy and 2.4 or 1.2, a)
				t.push = 0
				if by_shield and t.shield.hp <= 0 then
					t.shield = nil
					emit(w, { type = "shield_break", unit = t, by = a })
					M.stagger(w, t, 0.7)
				elseif t.stamina <= 0 then
					emit(w, { type = "guard_break", unit = t, by = a })
					M.stagger(w, t, 1.1)
				end
				return "stop"
			end
			emit(w, { type = "wrong_side", unit = t, by = a })
		end
	end

	local head = dir == "over" and not t.st.helm
	local dmg = raw * stats.armor_factor(t.st.armor, kind) * (head and 1.3 or 1) * (t.state == "down" and 1.4 or 1) * (t.state == "stagger" and 1.12 or 1)
	if hurt(w, t, a, dmg, { how = "blade", dir = dir, kind = kind, head = head, charge = a.charge, dx = nx, dz = nz, big = raw > 34 }) then return nil end
	if t.st.perk_thorns and d < 1.5 and a.alive then hurt(w, a, t, 3, { how = "thorns", chip = true }) end
	if wp.bleed and rnd(w) < wp.bleed then t.bleed = 4 end
	local impact = raw * (wp.type == "blunt" and 1.25 or 1)
	if t.state ~= "down" and t.state ~= "getup" then
		if wp.knock and rnd(w) < wp.knock * (1 + a.charge) / max(1, t.poise / 14) then
			push(w, t, nx, nz, 4.2, a)
			knockdown(w, t)
		elseif impact > M.hold_on(t) then
			M.stagger(w, t, min(0.60, 0.16 + impact * 0.009) * (t.poise > 20 and 0.6 or 1))
			t.steady = M.STEADY
			push(w, t, nx, nz, min(3.4, 1.0 + impact * 0.05), a)
			t.push = min(t.push, 0.2)
		end
	end
	return nil
end

-- Клинок идёт дугой: за время прохода задевает каждого, через кого прошёл.
local function sweep(w, a, k0, k1)
	local wp, dir = a.st.weapon, a.dir
	local dd = DIR[dir]
	local arc = math.rad(dd.arc or wp.arc)
	local reach = (wp.reach * dd.reach + M.SPACE + (a.scale - 1) * 0.6)
	for _, t in ipairs(w.units) do
		if t.alive and t.team ~= a.team and not a.touched[t] and t.state ~= "fall" then
			local d, dx, dz = dist(a, t)
			if d <= reach + t.r * 0.8 then
				local rel = wrap(atan2(dx, dz) - a.face)
				local width = math.atan(t.r / max(d, 0.3)) + 0.05
				local hit
				if dir == "right" then -- от правого края (−) к левому (+)
					hit = rel + width >= -arc / 2 + arc * k0 and rel - width <= -arc / 2 + arc * k1
				elseif dir == "left" then
					hit = rel - width <= arc / 2 - arc * k0 and rel + width >= arc / 2 - arc * k1
				else -- сверху и укол: узкая полоса, дальность растёт вместе с движением
					hit = abs(rel) <= arc / 2 + width * 0.6 and d <= (reach + t.r * 0.8) * (0.55 + 0.45 * k1)
				end
				if hit then
					a.touched[t] = true
					a.landed = a.landed + 1
					local res = strike(w, a, t, d, dx, dz)
					if res == "stop" then return "stop" end
					if not a.alive or a.state ~= "swing" then return nil end
					if a.landed >= (wp.cleave or 1) then return "done" end
					a.swing_mul = (a.swing_mul or 1) * 0.72
				end
			end
		end
	end
	return nil
end

local function in_front(w, u, range, half)
	local best, best_d
	for _, t in ipairs(w.units) do
		if t.alive and t.team ~= u.team and t.state ~= "fall" then
			local d, dx, dz = dist(u, t)
			if d <= range + t.r and abs(wrap(atan2(dx, dz) - u.face)) <= half and (not best_d or d < best_d) then best, best_d = t, d end
		end
	end
	return best, best_d
end
M.in_front = in_front

local function do_kick(w, u)
	local t = in_front(w, u, M.KICK_RANGE * u.scale, 0.75)
	if not t then return end
	if t.state == "dodge" and t.t < M.DODGE_SAFE then emit(w, { type = "evade", unit = t, by = u }) return end
	local dx, dz = t.x - u.x, t.z - u.z
	local guarded = t.state == "block"
	emit(w, { type = "kicked", unit = t, by = u, guard = guarded })
	if hurt(w, t, u, (5 + u.st.dmg * 0.08) * stats.armor_factor(t.st.armor, "blunt"), { how = "kick", kind = "blunt", chip = true }) then return end
	push(w, t, dx, dz, 7.4 * u.scale, u)
	if guarded then
		spend(t, 26)
		emit(w, { type = "guard_break", unit = t, by = u, kick = true })
	end
	M.stagger(w, t, guarded and 0.95 or 0.55)
end

local function do_bash(w, u)
	local t = in_front(w, u, M.BASH_RANGE * u.scale, 0.8)
	if not t then return end
	if t.state == "dodge" and t.t < M.DODGE_SAFE then return end
	local k = u.shield and u.shield.bash or 1
	if hurt(w, t, u, 7 * k * stats.armor_factor(t.st.armor, "blunt"), { how = "bash", kind = "blunt", chip = true }) then return end
	push(w, t, t.x - u.x, t.z - u.z, 3.6 * k, u)
	if t.state == "block" then spend(t, 16 * k) else M.stagger(w, t, 0.45 + 0.12 * k) end
end

-- ============================================================== ОБНОВЛЕНИЕ
local function step_state(w, u, dt)
	local s = u.state
	if s == "up" then
		if u.t >= u.up_dur then set(u, "ready") end
	end
	if u.state == "ready" then
		u.charge = min(1, u.t / M.CHARGE_TIME)
		if not u.hold or u.t > M.READY_MAX then
			local keep = u.charge
			set(u, "swing")
			u.charge = keep
			u.touched, u.landed, u.swing_mul, u.swept = {}, 0, 1, 0
			spend(u, u.st.weapon.st * (1 + u.charge * 0.3))
			local fx, fz = M.forward(u.face)
			local step = DIR[u.dir].step * (u.root > 0 and 0 or 1)
			u.vx, u.vz = u.vx * 0.6 + fx * step, u.vz * 0.6 + fz * step
			emit(w, { type = "swing", unit = u, dir = u.dir, charge = u.charge })
		end
	elseif s == "swing" then
		local k = min(1, u.t / u.swing_dur)
		local res = u.landed < (u.st.weapon.cleave or 1) and sweep(w, u, u.swept, k) or nil
		if not u.alive or u.state ~= "swing" then return end
		u.swept = k
		if res == "stop" then
			set(u, "back")
			u.dur, u.bounced, u.queue = u.back_dur + 0.16, true, nil
		elseif k >= 1 then
			if u.landed == 0 then emit(w, { type = "miss", unit = u }) end
			set(u, "back")
			u.dur, u.bounced = u.back_dur * (u.landed > 0 and 0.9 or 1.05), false
		end
	elseif s == "back" or s == "bash" or s == "kick" or s == "taunt" then
		if s == "kick" and not u.done and u.t >= 0.24 then u.done = true do_kick(w, u) end
		if s == "bash" and not u.done and u.t >= 0.16 then u.done = true do_bash(w, u) end
		if u.alive and u.state == s and u.t >= u.dur then
			set(u, "idle")
			local q = u.queue
			u.queue = nil
			if q then M.attack(w, u, q.dir, q.hold)
			elseif u.block_on then M.block(w, u, true) end
		end
	elseif s == "block" then
		u.block_t = u.block_t + dt
		if not u.block_on then set(u, "idle") end
	elseif s == "dodge" then
		if u.t >= M.DODGE_TIME then
			set(u, "idle")
			u.dodged = nil
			if u.block_on then M.block(w, u, true) end
		end
	elseif s == "stagger" then
		if u.t >= u.dur then set(u, "idle") end
	elseif s == "down" then
		if u.t >= u.dur then set(u, "getup") u.dur = 0.8 end
	elseif s == "getup" then
		if u.t >= u.dur then set(u, "idle") end
	elseif s == "aim" then
		if u.fire and u.t >= u.st.ranged.up then
			launch(w, u)
			set(u, "throw")
			u.dur = u.st.ranged.back
		end
	elseif s == "throw" then
		if u.t >= u.dur then
			set(u, "idle")
			if u.st.ranged.kind == "bow" and u.ammo > 0 then
				set(u, "reload")
				u.dur = u.st.ranged.reload / u.st.rate
				emit(w, { type = "reload", unit = u })
			end
		end
	elseif s == "reload" then
		if u.t >= u.dur then u.loaded = true set(u, "idle") emit(w, { type = "loaded", unit = u }) end
	elseif s == "fall" then
		u.y = u.y - (2 + u.t * 16) * dt
		if u.t > 0.55 and u.alive then kill(w, u, nil, "pit") end
	end
end

local function step_status(w, u, dt)
	if u.kick_cd > 0 then u.kick_cd = u.kick_cd - dt end
	if u.push > 0 then u.push = u.push - dt end
	if (u.steady or 0) > 0 then u.steady = u.steady - dt end
	if u.root > 0 then
		u.root = u.root - dt
		if u.root <= 0 then emit(w, { type = "freed", unit = u }) end
	end
	if u.delay > 0 then u.delay = u.delay - dt
	elseif u.state ~= "kick" and u.state ~= "swing" then
		local k = u.state == "block" and 0.35 or (u.state == "ready" and 0 or 1)
		u.stamina = min(u.max_stamina, u.stamina + u.st.regen * k * dt)
	end
	if u.bleed > 0 or u.burn > 0 then
		u.dot = u.dot + dt
		if u.dot >= 0.5 then
			u.dot = u.dot - 0.5
			local d = (u.bleed > 0 and 2 or 0) + (u.burn > 0 and (u.st.perk_fire and 1.5 or 3.5) or 0)
			hurt(w, u, nil, d, { how = u.burn > 0 and "fire" or "bleed", dot = true })
		end
		u.bleed, u.burn = u.bleed - dt, u.burn - dt
	end
end

local function spiked(w, x, z)
	local a = math.deg(atan2(x, z))
	for _, s in ipairs(w.spikes) do
		if abs((a - s.a + 540) % 360 - 180) <= s.w * 0.5 then return true end
	end
	return false
end
M.spiked = spiked

local function step_move(w, u, dt)
	local s = u.state
	-- разворот
	local turn = TURN[s]
	if turn and u.root <= 0 or s == "block" then
		local diff = wrap(u.want - u.face)
		local step = (turn or 6) * dt
		u.face = abs(diff) <= step and u.want or wrap(u.face + (diff > 0 and step or -step))
	end
	local tx, tz = 0, 0
	if s == "dodge" then
		local k = 1 - (u.t / M.DODGE_TIME) * 0.55
		u.vx, u.vz = u.dodge_x * M.DODGE_SPEED * k, u.dodge_z * M.DODGE_SPEED * k
	elseif u.push > 0 then
		local k = math.exp(-3.2 * dt)
		u.vx, u.vz = u.vx * k, u.vz * k
	else
		local m = (MOVE[s] or 0) * (u.root > 0 and 0 or 1)
		if m > 0 then
			-- вперёд быстрее, чем боком и назад
			local fx, fz = M.forward(u.face)
			local l = sqrt(u.mx * u.mx + u.mz * u.mz)
			if l > 0.01 then
				local along = (u.mx * fx + u.mz * fz) / l
				local dirk = along >= 0 and 0.84 + 0.16 * along or 0.84 + 0.22 * along
				local sp = u.st.speed * m * dirk * (u.stamina < 10 and 0.85 or 1) * min(1, l)
				tx, tz = u.mx / l * sp, u.mz / l * sp
			end
		end
		local acc = 1 - math.exp(-(s == "swing" and 5 or 11) * dt)
		u.vx, u.vz = u.vx + (tx - u.vx) * acc, u.vz + (tz - u.vz) * acc
	end
	u.x, u.z = u.x + u.vx * dt, u.z + u.vz * dt
	u.speed = sqrt(u.vx * u.vx + u.vz * u.vz)
end

local function collide(w, u)
	if u.state == "fall" then return end
	for _, o in ipairs(w.obstacles) do
		local dx, dz = u.x - o.x, u.z - o.z
		local d, need = sqrt(dx * dx + dz * dz), o.r + u.r
		if d < need and d > 0.001 then
			u.x, u.z = o.x + dx / d * need, o.z + dz / d * need
			if u.push > 0 and u.speed > 4.5 then
				u.push = 0
				if hurt(w, u, u.pusher, 8, { how = "wall", kind = "blunt", chip = true }) then return end
				M.stagger(w, u, 0.6)
			end
		end
	end
	local d = sqrt(u.x * u.x + u.z * u.z)
	local lim = w.radius - u.r
	if d > lim then
		local nx, nz = u.x / d, u.z / d
		u.x, u.z = nx * lim, nz * lim
		if u.push > 0 and (u.vx * nx + u.vz * nz) > 2.2 then
			local by = u.pusher
			u.push = 0
			u.vx, u.vz = -nx * 1.5, -nz * 1.5
			if spiked(w, nx, nz) then
				emit(w, { type = "spiked", unit = u, by = by })
				if hurt(w, u, by, 42, { how = "spikes", kind = "pierce", big = true }) then return end
				u.bleed = 4
				M.stagger(w, u, 1.0)
			else
				if hurt(w, u, by, 9, { how = "wall", kind = "blunt", chip = true }) then return end
				M.stagger(w, u, 0.6)
			end
		end
	end
	for _, p in ipairs(w.pits) do
		local dx, dz = u.x - p.x, u.z - p.z
		local pd = sqrt(dx * dx + dz * dz)
		if u.push > 0 or u.state == "down" or u.state == "stagger" then
			if pd < p.r - 0.12 then
				set(u, "fall")
				u.block_on = false
				emit(w, { type = "fall", unit = u, by = u.pusher })
				return
			end
		elseif pd < p.r + 0.12 then -- сам боец в яму не шагнёт
			if pd < 0.001 then dx, pd = 1, 1 end
			u.x, u.z = p.x + dx / pd * (p.r + 0.12), p.z + dz / pd * (p.r + 0.12)
		end
	end
end

local function separate(w)
	local n = #w.units
	for i = 1, n do
		local a = w.units[i]
		if a.alive and a.state ~= "fall" then
			for j = i + 1, n do
				local b = w.units[j]
				if b.alive and b.state ~= "fall" then
					local dx, dz = b.x - a.x, b.z - a.z
					local need = (a.r + b.r) * 1.05
					local d2 = dx * dx + dz * dz
					if d2 < need * need then
						local d = sqrt(d2)
						if d < 0.001 then dx, dz, d = 0.01, 0.01, 0.0141 end
						local wa, wb = b.scale * b.scale, a.scale * a.scale
						local k = (need - d) / d / (wa + wb)
						a.x, a.z = a.x - dx * k * wa, a.z - dz * k * wa
						b.x, b.z = b.x + dx * k * wb, b.z + dz * k * wb
					end
				end
			end
		end
	end
end

local function step_shots(w, dt)
	for i = #w.shots, 1, -1 do
		local p = w.shots[i]
		p.life = p.life + dt
		if p.fly then
			local ox, oz = p.x, p.z
			p.vy = p.vy - p.g * dt
			p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
			local done
			for _, t in ipairs(w.units) do
				if t.alive and t.team ~= p.team and t.state ~= "fall" and p.y < 1.95 * t.scale and p.y > 0 then
					-- расстояние до отрезка пути за кадр: быстрый болт не пролетает насквозь
					local sx, sz = p.x - ox, p.z - oz
					local l2 = sx * sx + sz * sz
					local k = l2 > 0 and max(0, min(1, ((t.x - ox) * sx + (t.z - oz) * sz) / l2)) or 0
					local dx, dz = t.x - (ox + sx * k), t.z - (oz + sz * k)
					local rr = t.r + (p.kind == "net" and 0.45 or 0.10)
					if dx * dx + dz * dz < rr * rr then
						if not (t.state == "dodge" and t.t < M.DODGE_SAFE) then
							done = true
							local a = p.owner
							if t.state == "block" and t.shield and covered(t, -p.vx, -p.vz, t.shield.arc) then
								t.shield.hp = t.shield.hp - a.st.ranged_dmg * (p.item.shield or 1) * 0.6
								emit(w, { type = "block", unit = t, by = a, shield = true, shot = p })
								if t.shield.hp <= 0 then
									t.shield = nil
									emit(w, { type = "shield_break", unit = t, by = a })
									M.stagger(w, t, 0.6)
								end
							elseif p.kind == "net" then
								t.root = p.item.root
								t.push = 0
								emit(w, { type = "netted", unit = t, by = a })
								hurt(w, t, a, a.st.ranged_dmg, { how = "net", chip = true })
							else
								local dmg = a.st.ranged_dmg * stats.armor_factor(t.st.armor, p.item.type) * (0.92 + rnd(w) * 0.16)
								if not hurt(w, t, a, dmg, { how = "shot", kind = p.item.type, big = true, dx = p.vx, dz = p.vz }) and dmg > t.poise * 0.8 then
									M.stagger(w, t, 0.4)
									push(w, t, p.vx, p.vz, 2, a)
									t.push = 0
								end
							end
							break
						end
					end
				end
			end
			if not done then
				for _, o in ipairs(w.obstacles) do
					if (p.x - o.x) ^ 2 + (p.z - o.z) ^ 2 < o.r * o.r and p.y < (o.h or 1.2) then done = true break end
				end
				if p.y <= 0.05 or p.x * p.x + p.z * p.z > (w.radius + 0.4) ^ 2 then done = true end
				if done then
					emit(w, { type = "shot_land", shot = p })
					local px, pz = p.x, p.z
					local d = sqrt(px * px + pz * pz)
					if d > w.radius - 0.6 then px, pz = px / d * (w.radius - 0.6), pz / d * (w.radius - 0.6) end
					p.x, p.z = px, pz
				end
			end
			if done then
				p.fly = false
				p.y = 0.05
				p.rest = p.item.take and not p.broken
				p.life = 0
				emit(w, { type = "shot_end", shot = p })
				if not p.rest then table.remove(w.shots, i) end
			end
		else
			-- дротик лежит на песке: подбирает любой, кому он нужен
			for _, t in ipairs(w.units) do
				if t.alive and t.st.ranged_id == p.id and t.ammo < t.max_ammo and (t.x - p.x) ^ 2 + (t.z - p.z) ^ 2 < 0.95 then
					t.ammo = t.ammo + 1
					emit(w, { type = "pickup", unit = t, shot = p })
					table.remove(w.shots, i)
					break
				end
			end
		end
	end
end

-- Решётки с пламенем: предупреждение, потом огонь.
M.VENT_PERIOD, M.VENT_WARN, M.VENT_FIRE = 6.0, 1.1, 1.7
function M.vent_phase(w, i)
	local t = (w.time + (i - 1) * M.VENT_PERIOD / max(1, #w.vents)) % M.VENT_PERIOD
	if t < M.VENT_WARN then return "warn", t / M.VENT_WARN end
	if t < M.VENT_WARN + M.VENT_FIRE then return "fire", (t - M.VENT_WARN) / M.VENT_FIRE end
	return "off", 0
end

local function step_vents(w)
	for i, v in ipairs(w.vents) do
		if M.vent_phase(w, i) == "fire" then
			for _, u in ipairs(w.units) do
				if u.alive and (u.x - v.x) ^ 2 + (u.z - v.z) ^ 2 < v.r * v.r and u.burn < 1.4 then
					local by = u.pusher_t and w.time - u.pusher_t < 2 and u.pusher or nil
					emit(w, { type = "burnt", unit = u, by = by })
					u.burn = 2.2
					hurt(w, u, by, u.st.perk_fire and 5 or 12, { how = "fire" })
				end
			end
		end
	end
end

function M.update(w, dt)
	w.time = w.time + dt
	for _, u in ipairs(w.units) do
		u.t = u.t + dt
		if u.alive or u.state == "fall" then
			step_state(w, u, dt)
			if u.alive then step_status(w, u, dt) end
			step_move(w, u, dt)
			if u.alive then collide(w, u) end
		else
			-- тело ещё скользит после удара
			local k = math.exp(-5 * dt)
			u.vx, u.vz = u.vx * k, u.vz * k
			u.x, u.z = u.x + u.vx * dt, u.z + u.vz * dt
		end
	end
	separate(w)
	step_shots(w, dt)
	step_vents(w)
end

--- Забрать события кадра.
function M.take_events(w)
	local e = w.events
	w.events = {}
	return e
end

function M.remove_unit(w, u)
	for i, v in ipairs(w.units) do
		if v == u then
			table.remove(w.units, i)
			w.gone = (w.gone or 0) + 1
			return
		end
	end
end

function M.alive_in(w, team, not_team)
	local n = 0
	for _, u in ipairs(w.units) do
		if u.alive and (team == nil or u.team == team) and u.team ~= not_team then n = n + 1 end
	end
	return n
end

return M
