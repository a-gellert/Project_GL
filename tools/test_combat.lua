-- Проверка боя без движка: правила и баланс.   luajit tools/test_combat.lua [balance]
package.path = "./?.lua;" .. package.path
local items = require("data.items_db")
local db = require("data.fighters_db")
local career = require("data.career_db")
local stats = require("modules.battle.stats")
local C = require("modules.battle.combat")
local AI = require("modules.battle.ai")
local R = require("modules.battle.roster")

local checks, failed = 0, 0
local function ok(cond, name)
	checks = checks + 1
	if not cond then failed = failed + 1 print("FAIL " .. name) end
end

local DT = 1 / 60
local function world(layout, seed) return C.new_world(layout or { radius = 15 }, seed or 1) end
local function man(w, gear, team, x, z, face, attrs)
	return C.add_unit(w, { st = stats.build(gear, attrs), team = team, x = x, z = z, face = face or 0, gear = gear })
end
local function run(w, t, fn)
	local ev = {}
	for _ = 1, math.floor(t / DT + 0.5) do
		if fn then fn(w) end
		C.update(w, DT)
		for _, e in ipairs(C.take_events(w)) do ev[#ev + 1] = e end
	end
	return ev
end
local function has(ev, type, f)
	for _, e in ipairs(ev) do if e.type == type and (not f or f(e)) then return e end end
end

-- удар доходит, сторона не важна
for _, dir in ipairs({ "right", "left", "over", "thrust" }) do
	local w = world()
	local a, b = man(w, { weapon = "pipe" }, 1, 0, 0), man(w, { weapon = "pipe" }, 2, 0, 1.4, math.pi)
	C.attack(w, a, dir)
	local ev = run(w, 1.2)
	ok(has(ev, "hit", function(e) return e.unit == b end), "удар " .. dir .. " попадает")
	ok(a.state == "idle", "после удара " .. dir .. " боец свободен")
end
-- за спиной и далеко не достаёт
do
	local w = world()
	local a, b, c = man(w, { weapon = "pipe" }, 1, 0, 0), man(w, { weapon = "pipe" }, 2, 0, -1.3), man(w, { weapon = "pipe" }, 2, 0, 3.6)
	C.attack(w, a, "right")
	local ev = run(w, 1)
	ok(not has(ev, "hit"), "за спину и в даль не бьёт")
	ok(has(ev, "miss"), "промах отмечен")
	ok(b.hp == b.max_hp and c.hp == c.max_hp, "никто не ранен")
end
-- правый удар задевает правого раньше левого
do
	local w = world()
	local a = man(w, { weapon = "glaive" }, 1, 0, 0)
	local right, left = man(w, { weapon = "pipe" }, 2, -1.5, 1.2), man(w, { weapon = "pipe" }, 2, 1.5, 1.2)
	C.attack(w, a, "right")
	local ev, order = run(w, 1.2), {}
	for _, e in ipairs(ev) do if e.type == "hit" and not e.dot then order[#order + 1] = e.unit end end
	ok(order[1] == right and order[2] == left, "справа налево: сначала правый, потом левый")
end
-- придержанный замах сильнее
do
	local function dmg(hold)
		local w = world()
		local a, b = man(w, { weapon = "bat" }, 1, 0, 0), man(w, { weapon = "pipe" }, 2, 0, 1.6, math.pi)
		b.poise = 999
		C.attack(w, a, "right", hold)
		if hold then run(w, 1.25) ok(a.state == "ready", "замах держится") C.release(w, a) end
		run(w, 0.8)
		return b.max_hp - b.hp
	end
	ok(dmg(true) > dmg(false) * 1.2, "придержанный удар сильнее")
end
-- щит держит, ранний блок держит, вовремя поднятый — отбивает
do
	local w = world()
	local a, b = man(w, { weapon = "bat" }, 1, 0, 0), man(w, { weapon = "pipe", shield = "stop" }, 2, 0, 1.6, math.pi)
	C.block(w, b, true)
	C.attack(w, a, "right")
	local ev = run(w, 1)
	ok(has(ev, "block") and b.hp == b.max_hp, "щит держит удар")
	ok(b.shield.hp < b.shield.max, "щит изнашивается")
	run(w, 1)
	C.block(w, b, false)
	C.attack(w, a, "left")
	run(w, a.up_dur - 0.02)
	C.block(w, b, true)
	ev = run(w, 0.4)
	ok(has(ev, "parry"), "вовремя поднятый щит отбивает")
	ok(a.state == "stagger", "отбитый пошатнулся")
end
-- оружием держат только угаданную сторону
do
	for _, case in ipairs({ { "right", true }, { "left", false } }) do
		local w = world()
		local a, b = man(w, { weapon = "machete" }, 1, 0, 0), man(w, { weapon = "machete" }, 2, 0, 1.4, math.pi)
		C.block(w, b, true)
		b.guard_dir = "right"
		C.attack(w, a, case[1])
		local ev = run(w, 0.9)
		ok((has(ev, "block") ~= nil) == case[2], "защита оружием, удар " .. case[1])
	end
end
-- топор ломает щит
do
	local w = world()
	local a, b = man(w, { weapon = "signaxe" }, 1, 0, 0), man(w, { weapon = "pipe", shield = "lid" }, 2, 0, 1.4, math.pi)
	local broke
	for _ = 1, 6 do
		C.block(w, b, true)
		a.stamina, b.stamina, b.x, b.z = 100, 100, 0, 1.4
		C.attack(w, a, "right")
		if has(run(w, 1.4), "shield_break") then broke = true break end
	end
	ok(broke and not b.shield, "щит ломается под топором")
end
-- пинок: сбивает защиту, шипы, яма
do
	local w = world({ radius = 15, spikes = { { a = 0, w = 40 } } })
	local a, b = man(w, { weapon = "pipe" }, 1, 0, 12.6), man(w, { weapon = "pipe", shield = "stop" }, 2, 0, 13.7, math.pi)
	C.block(w, b, true)
	C.kick(w, a)
	local ev = run(w, 1)
	ok(has(ev, "guard_break"), "пинок сбивает защиту")
	ok(has(ev, "spiked"), "пинок на шипы")
	ok(b.hp < b.max_hp - 30, "шипы ранят сильно")
	w = world({ radius = 15, pits = { { x = 0, z = 3.4, r = 2.6 } } })
	a, b = man(w, { weapon = "pipe" }, 1, 0, -0.6), man(w, { weapon = "pipe" }, 2, 0, 0.6, math.pi)
	C.kick(w, a)
	ev = run(w, 2)
	ok(has(ev, "death", function(e) return e.how == "pit" and e.by == a end), "пинок в яму")
	w = world({ radius = 15, pits = { { x = 0, z = 3.4, r = 2.6 } } })
	a = man(w, { weapon = "pipe" }, 1, 0, 0)
	run(w, 3, function() a.mx, a.mz = 0, 1 end)
	ok(a.alive and a.state ~= "fall", "сам в яму не шагает")
end
-- уклонение, сеть, дротик, болт
do
	local w = world()
	local a, b = man(w, { weapon = "pipe" }, 1, 0, 0), man(w, { weapon = "pipe" }, 2, 0, 1.4, math.pi)
	C.attack(w, a, "right")
	run(w, a.up_dur)
	C.dodge(w, b, 0, 0)
	ok(has(run(w, 0.5), "evade") and b.hp == b.max_hp, "уклонение спасает")
	w = world()
	a, b = man(w, { weapon = "trident", ranged = "net" }, 1, 0, 0), man(w, { weapon = "pipe" }, 2, 0, 5, math.pi)
	C.aim(w, a) C.fire(w, a, b)
	ok(has(run(w, 1.2), "netted") and b.root > 0, "сеть опутала")
	local z = b.z
	run(w, 0.5, function() b.mx, b.mz = 0, 1 end)
	ok(math.abs(b.z - z) < 0.3, "в сети не уйти")
	for _, id in ipairs({ "javelin", "crossbow" }) do
		w = world()
		a, b = man(w, { weapon = "pipe", ranged = id }, 1, 0, 0), man(w, { weapon = "pipe" }, 2, 0, 9, math.pi)
		C.aim(w, a) C.fire(w, a, b)
		ok(has(run(w, 1.6), "hit", function(e) return e.how == "shot" end), id .. " попадает с 9 м")
	end
	w = world()
	a = man(w, { weapon = "pipe", ranged = "javelin" }, 1, 0, 0)
	C.aim(w, a) C.fire(w, a)
	run(w, 1.5)
	ok(a.ammo == 2 and #w.shots == 1, "дротик лежит на песке")
	a.x, a.z = w.shots[1].x, w.shots[1].z
	run(w, 0.1)
	ok(a.ammo == 3, "дротик подобран")
end
-- пламя
do
	local w = world({ radius = 15, vents = { { x = 0, z = 5, r = 1.5 } } })
	local a = man(w, { weapon = "pipe" }, 1, 0, 5)
	ok(has(run(w, 6), "burnt"), "пламя жжёт")
end
-- броня и навыки
do
	ok(stats.armor_factor(40, "cut") < stats.armor_factor(40, "pierce") and stats.armor_factor(40, "pierce") < stats.armor_factor(40, "blunt"), "броня: рубящий хуже дробящего")
	local a, b = stats.build({ weapon = "pipe" }), stats.build({ weapon = "pipe", torso = "hazard", helm = "warlord", legs = "plates", boots = "steel", arms = "exhaust" })
	ok(b.speed < a.speed and b.armor > 90 and b.speed > a.speed * 0.7, "железо защищает и тормозит")
	ok(stats.build({ weapon = "bat", shield = "stop" }).shield == nil, "двуручное без щита")
end
-- таблицы целы
for _, s in ipairs(items.slots) do
	local t, order = items.table_of(s.id)
	local n = 0
	for id, it in pairs(t) do n = n + 1 ok(it.mesh and it.tier and it.price, s.id .. ":" .. id .. " заполнен") end
	ok(#order == n, "порядок слота " .. s.id)
	for _, id in ipairs(order) do ok(t[id], "порядок: " .. s.id .. ":" .. id) end
end
for id, h in pairs(db.champions) do
	for slot, g in pairs(h.gear) do ok(items.get(slot, g), "чемпион " .. id .. ": " .. slot .. " " .. g) end
end
for _, k in ipairs(career.tournament.kits) do for slot, g in pairs(k) do ok(items.get(slot, g), "турнирный набор " .. g) end end
local n = 0
for _, a in ipairs(career.arenas) do
	for _, f in ipairs(a.fights) do
		n = n + 1
		for _, wave in ipairs(f.waves or { f.foes }) do for _, foe in ipairs(wave) do
			ok(foe:sub(1, 1) == "#" and db.champions[foe:sub(2)] or db.classes[foe], "соперник " .. foe)
		end end
	end
end
ok(n == career.FIGHTS, "боёв в карьере " .. n)

-- бой ботов: заканчивается, никто не вылетает за стену, время разумное
local LAYOUT = { radius = 15, obstacles = { { x = 6, z = 5, r = 0.9, h = 1.2 }, { x = -6, z = -5, r = 0.9, h = 1.2 } }, spikes = { { a = 45, w = 28 }, { a = 135, w = 28 }, { a = 225, w = 28 }, { a = 315, w = 28 } } }
local function fight(teams, tier, seed, layout, limit)
	local w = C.new_world(layout or LAYOUT, seed)
	local rnd = function() return C.rnd(w) end
	for i, list in ipairs(teams) do
		for k, f in ipairs(list) do
			local spec = type(f) == "table" and f or (f:sub(1, 1) == "#" and R.champion(f:sub(2), rnd) or R.fighter(f, tier, rnd))
			local side = i == 1 and -1 or 1
			R.spawn(w, spec, tier, { team = i, x = (k - (#list + 1) / 2) * 1.8, z = side * 6, face = side < 0 and 0 or math.pi })
		end
	end
	local t = 0
	while t < (limit or 180) do
		AI.update(w, DT) C.update(w, DT)
		t = t + DT
		w.count = w.count or {}
		for _, e in ipairs(C.take_events(w)) do w.count[e.type] = (w.count[e.type] or 0) + 1 end
		for _, u in ipairs(w.units) do
			if u.x ~= u.x or u.x * u.x + u.z * u.z > (w.radius + 0.6) ^ 2 then ok(false, "боец вылетел с арены") return w, t, 0 end
		end
		if C.alive_in(w, 1) == 0 then return w, t, 2 end
		if C.alive_in(w, 2) == 0 then return w, t, 1 end
	end
	return w, t, 0
end
M_fight = fight
do
	local sum, long = 0, 0
	for s = 1, 60 do
		local tier = (s - 1) % 3 + 1
		local w, t, win = fight({ { "thug", "shieldman", "spearman" }, { "brute", "duelist", "hurler" } }, tier, s * 7919)
		sum = sum + t
		if win == 0 then long = long + 1 end
	end
	ok(long == 0, "командные бои заканчиваются (зависло " .. long .. ")")
	ok(sum / 60 > 9 and sum / 60 < 75, ("средний бой 3 на 3: %.0f с"):format(sum / 60))
end

if arg and arg[1] == "balance" then
	-- каждое оружие против каждого: одинаковые бойцы, одинаковая броня
	local ids = items.weapon_order
	print("оружие: доля побед один на один, средняя длительность")
	for _, a in ipairs(ids) do
		local win, tot, time, line = 0, 0, 0, {}
		for _, b in ipairs(ids) do
			if a ~= b then
				local wn = 0
				for s = 1, 16 do
					local function mk(id)
						local g = { weapon = id, torso = "chain", legs = "pants", helm = "hockey" }
						local wp = items.weapons[id]
						if wp.grip == "1h" or wp.grip == "spear" then g.shield = "stop" end
						return { gear = g, look = {}, hp = 100, str = 0, speed = 4.1, scale = 1, poise = 8, ai = { aggr = 0.65, guard = 0.5, react = 0.27, mix = 0.4, kick = 0.12 } }
					end
					local _, t, r = fight({ { mk(a) }, { mk(b) } }, 2, s * 104729 + 13)
					time = time + t
					if r == 1 then wn = wn + 1 elseif r == 0 then wn = wn + 0.5 end
				end
				win, tot = win + wn, tot + 16
				line[#line + 1] = ("%s %d"):format(b:sub(1, 4), wn / 16 * 100)
			end
		end
		print(("%-8s T%d %3.0f%%  %4.1f c | %s"):format(a, items.weapons[a].tier, win / tot * 100, time / tot, table.concat(line, " ")))
	end
end

print(("%d checks, %d failed"):format(checks, failed))
os.exit(failed == 0 and 0 or 1)
