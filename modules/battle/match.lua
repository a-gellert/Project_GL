-- Ход боя: кто выходит, волны и раунды, толпа, награда. Движок не нужен: проверяется в tools/test_career.lua.
--
-- Фазы: intro (бойцы вышли, толпа гудит) → fight → pause (между волнами и раундами) → won / lost → done.
local C = require("modules.battle.combat")
local AI = require("modules.battle.ai")
local R = require("modules.battle.roster")
local stats = require("modules.battle.stats")
local items = require("data.items_db")
local db = require("data.fighters_db")
local career = require("data.career_db")
local arena_meta = require("data.gen.arena_meta")

local M = {}

M.INTRO, M.PAUSE, M.OUTRO = 1.7, 2.6, 2.6
M.GIFT_AT = 100

local function clone(t)
	local o = {}
	for k, v in pairs(t) do o[k] = v end
	return o
end

--- req: { mode = career|tournament|brawl|horde|spar, fight = номер боя карьеры, arena = 1..3, bet = }
--- hero: { gear, attrs, up, look, squad = { { id, level } } }
function M.new(req, hero, seed)
	local arena_i = req.arena
	local fight
	if req.mode == "career" then
		arena_i = math.floor((req.fight - 1) / 8) + 1
		fight = career.arenas[arena_i].fights[(req.fight - 1) % 8 + 1]
	end
	local arena = career.arenas[arena_i]
	local m = {
		req = req, mode = req.mode, hero = hero, arena = arena, tier = arena.tier, fight = fight,
		phase = "intro", t = 0, round = 1, events = {},
		favor = 0, favor_total = 0, last_dir = nil, gifts = 0,
		kills = 0, scrap = 0, xp = 0, gears = 0, time = 0, revived = false,
		stat = { spiked = 0, parry = 0, dealt = 0, taken = 0, best = 0 },
		queue = {}, spawn_t = 0,
	}
	m.w = C.new_world(arena_meta[arena.id], seed or os.time())
	m.rnd = function() return C.rnd(m.w) end
	m.rounds = fight and (fight.waves and #fight.waves or 1) or (m.mode == "tournament" and #career.tournament.rounds) or 1
	M.setup(m)
	return m
end

local function emit(m, ev) m.events[#m.events + 1] = ev end

local function spot(i, n, side, gap)
	return (i - (n + 1) / 2) * (gap or 2.0), side
end

local function add_player(m, gear, x, z, face)
	local h = m.hero
	local st = stats.build(gear, h.attrs, h.up)
	local u = C.add_unit(m.w, { st = st, team = 1, player = true, x = x, z = z, face = face, scale = 1, poise = 9, gear = gear, look = h.look, name = "you" })
	m.player = u
	return u
end

local function add_squad(m, count, kits)
	local h, list = m.hero, {}
	for i = 1, count do
		local s = h.squad and h.squad[i]
		local f
		if s and not kits then
			local def
			for _, d in ipairs(db.mercs) do if d.id == s.id then def = d end end
			f = R.fighter(def.class, m.tier, m.rnd)
			f.name, f.merc, f.named = def.id, def.id, false
			for k, v in pairs(def.look) do f.look[k] = v end
			f.level = s.level
		else
			-- своих не хватает: распорядитель даёт новичков
			f = R.fighter(i % 2 == 1 and "shieldman" or "thug", m.tier, m.rnd)
			f.name, f.level = "rookie", 0
		end
		if kits then f.gear = clone(f.gear) f.gear.weapon, f.gear.shield, f.gear.ranged = kits[i].weapon, kits[i].shield, kits[i].ranged end
		list[i] = f
	end
	return list
end

local function spawn_squad(m, list, z, face)
	-- строй по бокам и чуть впереди: за спиной игрока союзник закрыл бы камеру
	local slots = { { -2.1, 0.5 }, { 2.3, 0.7 }, { -4.2, 1.1 } }
	local ahead = z > 0 and -1 or 1
	for i, f in ipairs(list) do
		local k = 0.80 + 0.055 * (f.level or 0)
		local x = slots[i][1]
		local u = R.spawn(m.w, f, m.tier, { team = 1, x = x, z = z + ahead * slots[i][2], face = face, weak = k, cloth = m.hero.look.cloth, skill = 0.9 + 0.03 * (f.level or 0) })
		u.merc = f.merc
		u.ai.leader, u.ai.slot = m.player, i
	end
end

local function resolve(m, foe)
	if foe:sub(1, 1) == "#" then return R.champion(foe:sub(2), m.rnd) end
	return R.fighter(foe, m.tier, m.rnd)
end

local function spawn_foes(m, list, z, opts)
	opts = opts or {}
	for i, foe in ipairs(list) do
		local f = type(foe) == "table" and foe or resolve(m, foe)
		local x = spot(i, #list, 1)
		local u = R.spawn(m.w, f, m.tier, { team = opts.team or 2, x = x, z = z + (i % 2) * 0.6 * (z > 0 and 1 or -1), face = z > 0 and math.pi or 0, weak = (opts.weak or 1) * (m.mercy or 1), cloth = f.named and nil or db.team_cloth[opts.team or 2] })
		-- hp — запас здоровья, calm — как часто нападает: первые бои учат, а не наказывают
		if opts.hp then u.max_hp = u.max_hp * opts.hp u.hp = u.max_hp end
		if opts.calm then u.ai.aggr = u.ai.aggr * opts.calm u.ai.calm = opts.calm end
		if u.boss or u.named then m.boss = u end
		u.entering = 0.9
	end
end

--- Поражения подряд немного смягчают соперников: стена не должна быть глухой.
function M.mercy(losses) return 1 - math.min(0.24, 0.08 * math.max(0, (losses or 0) - 1)) end

function M.setup(m)
	local R0 = m.w.radius
	m.mercy = M.mercy(m.hero.losses_row)
	m.w.peace = true
	local gear = m.hero.gear
	if m.mode == "career" then
		add_player(m, gear, 0, R0 * 0.42, math.pi)
		if m.fight.allies then spawn_squad(m, add_squad(m, m.fight.allies), R0 * 0.42, math.pi) end
		spawn_foes(m, m.fight.waves and m.fight.waves[1] or m.fight.foes, -R0 * 0.45, { weak = m.fight.weak, hp = m.fight.hp, calm = m.fight.calm })
	elseif m.mode == "tournament" then
		M.cup_round(m)
	elseif m.mode == "brawl" then
		add_player(m, gear, 0, R0 * 0.55, math.pi)
		m.left = career.brawl.total
		for i = 1, career.brawl.alive - 1 do M.brawl_spawn(m, i) end
	elseif m.mode == "horde" then
		add_player(m, gear, 0, R0 * 0.35, math.pi)
		M.horde_wave(m)
	else -- тренировка
		add_player(m, gear, 0, 3, math.pi)
		spawn_foes(m, { "thug" }, -3, { weak = 0.8 })
	end
	emit(m, { type = "start" })
end

local function kits(m, n)
	local out = {}
	for i = 1, n do out[i] = career.tournament.kits[math.floor(m.rnd() * #career.tournament.kits) + 1] end
	return out
end

function M.cup_round(m)
	local r = career.tournament.rounds[m.round]
	local R0 = m.w.radius
	local mine, theirs = kits(m, r.size), kits(m, r.size)
	-- Оружие по жребию, броня своя.
	local gear = clone(m.hero.gear)
	gear.weapon, gear.shield, gear.ranged = mine[1].weapon, mine[1].shield or "", mine[1].ranged or ""
	m.w.units, m.w.shots = {}, {}
	m.kit = mine[1]
	add_player(m, gear, 0, R0 * 0.4, math.pi)
	if r.size > 1 then spawn_squad(m, add_squad(m, r.size - 1, { unpack(mine, 2) }), R0 * 0.4, math.pi) end
	local foes = {}
	local classes = { "thug", "shieldman", "duelist", "brute", "spearman" }
	for i = 1, r.size do
		local f = R.fighter(classes[math.floor(m.rnd() * #classes) + 1], m.tier, m.rnd)
		f.gear = clone(f.gear)
		f.gear.weapon, f.gear.shield, f.gear.ranged = theirs[i].weapon, theirs[i].shield, theirs[i].ranged
		foes[i] = f
	end
	spawn_foes(m, foes, -R0 * 0.42, { weak = r.size == 1 and 1.15 or 0.95 })
	m.boss = nil
end

function M.brawl_spawn(m, i)
	local list = { "thug", "shieldman", "duelist", "spearman", "brute", "hurler" }
	local f = R.fighter(list[math.floor(m.rnd() * #list) + 1], m.tier, m.rnd)
	m.left = m.left - 1
	m.team_no = (m.team_no or 1) + 1
	-- из ворот или из-за спин: подальше от игрока
	local best, bx, bz
	for _ = 1, 8 do
		local a = m.rnd() * math.pi * 2
		local x, z = math.sin(a) * m.w.radius * 0.72, math.cos(a) * m.w.radius * 0.72
		local d = (x - m.player.x) ^ 2 + (z - m.player.z) ^ 2
		if not best or d > best then best, bx, bz = d, x, z end
	end
	local u = R.spawn(m.w, f, m.tier, { team = 10 + m.team_no, x = bx, z = bz, face = math.atan2(-bx, -bz), weak = 0.72 * m.mercy, dmg = 0.9, cloth = db.team_cloth[2 + (m.team_no % 5)] })
	u.entering = 0.6
end

function M.horde_wave(m)
	local n = m.round
	local budget = 1.2 + n * 0.75
	local list = {}
	while budget > 0.6 and #list < 7 do
		local c = career.horde.pool[math.floor(m.rnd() * #career.horde.pool) + 1]
		if c[2] <= budget + 0.4 then list[#list + 1] = c[1] budget = budget - c[2] end
	end
	if n % 5 == 0 then list = { n % 15 == 0 and "#foreman" or n % 10 == 0 and "#captain" or "#wheel", "thug" } end
	spawn_foes(m, list, -m.w.radius * 0.6, { weak = math.min(2.2, 0.62 + n * 0.055) })
end

-- ================================================================= ТОЛПА
-- Толпа любит разное: новые стороны удара, отбитые удары, пинки на шипы. Полная шкала — подарок с трибун.
local function please(m, n, why)
	if m.phase ~= "fight" then return end
	if m.player.st.perk_favor then n = n * 1.25 end
	m.favor = math.min(M.GIFT_AT, m.favor + n)
	m.favor_total = m.favor_total + n
	emit(m, { type = "favor", n = n, why = why })
	if m.favor >= M.GIFT_AT then
		m.favor = 0
		m.gifts = m.gifts + 1
		local p = m.player
		local kind = p.hp < p.max_hp * 0.75 and "food" or (p.ammo < p.max_ammo and "ammo") or "scrap"
		if kind == "food" then p.hp = math.min(p.max_hp, p.hp + p.max_hp * 0.35)
		elseif kind == "ammo" then p.ammo = p.max_ammo p.loaded = true
		else m.scrap = m.scrap + 30 * m.tier end
		p.stamina = p.max_stamina
		emit(m, { type = "gift", kind = kind })
	end
end

local function on_combat(m, e)
	local p = m.player
	if e.type == "hit" and e.by == p and e.unit ~= p then
		m.stat.dealt = m.stat.dealt + e.dmg
		if e.how == "blade" and not e.chip then
			m.stat.best = math.max(m.stat.best, e.dmg)
			please(m, e.dir ~= m.last_dir and 7 or 3, "hit")
			m.last_dir = e.dir
		elseif e.how == "shot" then please(m, 7, "shot") end
	elseif e.type == "hit" and e.unit == p then m.stat.taken = m.stat.taken + e.dmg
	elseif e.type == "parry" and e.unit == p then m.stat.parry = m.stat.parry + 1 please(m, 16, "parry")
	elseif e.type == "guard_break" and e.by == p then please(m, 10, "break")
	elseif e.type == "shield_break" and e.by == p then please(m, 12, "shield")
	elseif e.type == "netted" and e.by == p then please(m, 14, "net")
	elseif e.type == "spiked" and e.by == p then m.stat.spiked = m.stat.spiked + 1 please(m, 30, "spikes")
	elseif e.type == "burnt" and e.by == p and e.unit ~= p then please(m, 18, "fire")
	elseif e.type == "death" and e.unit.team ~= 1 then
		if e.by == p then
			m.kills = m.kills + 1
			if e.how == "pit" then m.stat.spiked = m.stat.spiked + 1 end
			please(m, (e.how == "pit" or e.how == "spikes") and 34 or 16, e.how == "pit" and "pit" or "kill")
			if m.mode == "brawl" then
				m.scrap = m.scrap + career.brawl.per_kill[m.tier]
				m.xp = m.xp + career.brawl.xp_kill[m.tier]
			end
		elseif e.by and e.by.team == 1 then please(m, 5, "ally") end
	end
end

-- =============================================================== ХОД БОЯ
local function phase(m, name)
	m.phase, m.t = name, 0
	emit(m, { type = "phase", phase = name })
end

local function foes_left(m) return C.alive_in(m.w, nil, 1) end
M.foes_left = foes_left

local function tidy(m)
	-- лежащих убираем, когда новых пора выпускать: на арене не больше дюжины тел
	for i = #m.w.units, 1, -1 do
		local u = m.w.units[i]
		if not u.alive and u ~= m.player and m.w.time - (u.dead_t or 0) > 3 then
			emit(m, { type = "gone", unit = u })
			C.remove_unit(m.w, u)
		end
	end
end

local function rest(m, heal)
	local p = m.player
	p.hp = math.min(p.max_hp, p.hp + p.max_hp * heal)
	p.stamina, p.ammo, p.loaded, p.bleed, p.burn = p.max_stamina, p.max_ammo, true, 0, 0
	for _, u in ipairs(m.w.units) do
		if u.alive and u.team == 1 and u ~= p then u.hp = math.min(u.max_hp, u.hp + u.max_hp * heal) end
	end
end

local function reward(m)
	local tier = m.tier
	if m.mode == "career" then
		local k = m.req.replay and career.REPLAY or 1
		if m.won then m.scrap, m.xp, m.gears = m.scrap + m.fight.scrap * k, m.xp + m.fight.xp * k, m.req.replay and 0 or m.fight.gears or 0
		else m.scrap, m.xp = m.scrap + math.floor((m.fight.scrap * 0.12 + m.kills * 14 * tier) * k), m.xp + math.floor(m.fight.xp * 0.25 * k) end
	elseif m.mode == "tournament" then
		local T = career.tournament
		if m.won then
			m.scrap, m.xp, m.gears = m.scrap + T.scrap[tier], m.xp + T.xp[tier], T.gears[tier]
		else
			local k = (m.round - 1) / #T.rounds
			m.scrap, m.xp = m.scrap + math.floor(T.scrap[tier] * k * 0.5), m.xp + math.floor(T.xp[tier] * (0.15 + k * 0.5))
		end
	elseif m.mode == "brawl" then
		if m.won then m.scrap, m.xp = m.scrap + career.brawl.win[tier], m.xp + career.brawl.xp_kill[tier] * 4 end
	elseif m.mode == "horde" then
		m.waves = m.round - 1
		m.scrap, m.xp = m.scrap + career.horde.per_wave[tier] * m.waves, m.xp + career.horde.xp_wave[tier] * m.waves
	end
	m.crowd_bonus = math.floor(m.scrap * math.min(0.30, m.favor_total / 1500))
	-- выигранная ставка идёт отдельно: ни толпа, ни ролик её не увеличивают
	m.bet_win = m.mode == "tournament" and m.won and (m.req.bet or 0) * career.tournament.odds or 0
	m.scrap = math.floor(m.scrap + m.crowd_bonus + 0.5) + m.bet_win
	m.xp = math.floor(m.xp + 0.5)
end

local function finish(m, won)
	m.won = won
	m.w.peace = true
	reward(m)
	phase(m, won and "won" or "lost")
end

--- Второе дыхание за ролик: встаёт с 60% здоровья, соперники отходят.
function M.revive(m)
	local p = m.player
	if m.revived or m.phase ~= "down" then return false end
	m.revived = true
	p.alive, p.hp, p.stamina, p.state, p.t, p.y = true, p.max_hp * 0.6, p.max_stamina, "getup", 0, 0
	p.dur, p.bleed, p.burn, p.root, p.push = 0.8, 0, 0, 0, 0
	for _, pit in ipairs(m.w.pits) do
		if (p.x - pit.x) ^ 2 + (p.z - pit.z) ^ 2 < (pit.r + 0.5) ^ 2 then p.x, p.z = pit.x, pit.z + pit.r + 1.2 end
	end
	for _, u in ipairs(m.w.units) do
		if u.alive and u.team ~= 1 then
			local dx, dz = u.x - p.x, u.z - p.z
			local d = math.max(0.5, math.sqrt(dx * dx + dz * dz))
			if d < 4 then u.vx, u.vz, u.push = dx / d * 6, dz / d * 6, 0.3 C.stagger(m.w, u, 1.0) end
		end
	end
	phase(m, "fight")
	m.w.peace = false
	return true
end

function M.give_up(m)
	if m.phase == "down" or m.phase == "fight" or m.phase == "intro" or m.phase == "pause" then finish(m, false) end
end

function M.update(m, dt)
	m.t = m.t + dt
	AI.update(m.w, dt)
	C.update(m.w, dt)
	for _, u in ipairs(m.w.units) do
		if u.entering then u.entering = u.entering - dt if u.entering <= 0 then u.entering = nil end end
	end
	local evs = C.take_events(m.w)
	for _, e in ipairs(evs) do
		on_combat(m, e)
		emit(m, e)
	end
	if m.phase == "intro" then
		if m.t >= (m.intro or M.INTRO) then m.w.peace = false phase(m, "fight") end
	elseif m.phase == "fight" then
		m.time = m.time + dt
		if not m.player.alive then
			m.w.peace = m.mode ~= "brawl"
			phase(m, "down") -- игра решает: второе дыхание или поражение
			return
		end
		local left = foes_left(m)
		if m.mode == "brawl" then
			m.spawn_t = m.spawn_t - dt
			if m.left > 0 and left < career.brawl.alive - 1 and m.spawn_t <= 0 then
				tidy(m)
				M.brawl_spawn(m)
				m.spawn_t = 1.4
			end
			if left == 0 and m.left == 0 then finish(m, true) end
		elseif left == 0 then
			if m.mode == "horde" then
				m.w.peace = true
				phase(m, "pause")
			elseif m.round < m.rounds then
				m.w.peace = true
				phase(m, "pause")
			else finish(m, true) end
		end
	elseif m.phase == "pause" then
		if m.t >= M.PAUSE then
			m.round = m.round + 1
			if m.mode == "tournament" then
				emit(m, { type = "clear" })
				local hp = m.player.hp / m.player.max_hp
				M.cup_round(m)
				m.player.hp = m.player.max_hp * math.min(1, hp + 0.6)
				emit(m, { type = "round", round = m.round })
				phase(m, "intro")
			else
				tidy(m)
				rest(m, m.mode == "horde" and 0.22 or 0.40)
				if m.mode == "horde" then M.horde_wave(m) else spawn_foes(m, m.fight.waves[m.round], -m.w.radius * 0.6, { weak = m.fight.weak }) end
				emit(m, { type = "round", round = m.round })
				m.w.peace = false
				phase(m, "fight")
			end
		end
	end
end

function M.take_events(m)
	local e = m.events
	m.events = {}
	return e
end

return M
