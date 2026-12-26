-- luajit tools/test_controls.lua — стик, раскладка кнопок, захват цели, буфер нажатий.
package.path = "./?.lua;" .. package.path
math.atan2 = math.atan2 or math.atan
local T, V, P, C, S = require("modules.ui.touch"), require("modules.ui.view"), require("modules.battle.pilot"), require("modules.battle.combat"), require("modules.battle.stats")
local ctl = require("modules.controls")
local n, bad = 0, 0
local function ok(c, name) n = n + 1 if not c then bad = bad + 1 print("FAIL " .. name) end end

local x, y = T.stick(100, 100, 105, 100)
ok(x == 0 and y == 0, "дрожь пальца не двигает")
x = T.stick(100, 100, 100 + T.STICK_R, 100)
ok(x > 0.99, "до края — полный ход")
local _, _, bx = T.stick(100, 100, 500, 100)
ok(math.abs(500 - bx - T.STICK_R) < 0.01, "основание тянется за пальцем")
ok(T.dir(50, 10, 40) == "right" and T.dir(-50, 10, 40) == "left" and T.dir(5, 60, 40) == "over" and T.dir(5, -60, 40) == "thrust" and T.dir(5, 5, 40) == nil, "стороны")
for _, s in ipairs({ { 844, 390 }, { 667, 375 }, { 932, 430 }, { 1024, 768 }, { 1920, 1080 }, { 2560, 1080 }, { 640, 360 } }) do
	local w, h, k = V.fit(s[1], s[2])
	ok(w >= V.MIN_W - 0.01 and h >= V.MIN_H - 0.01, s[1] .. "x" .. s[2] .. " помещается")
	for _, left in ipairs({ false, true }) do
		local b = T.layout(w, left)
		local ids = { "attack", "block", "dodge", "kick", "throw" }
		for i, a in ipairs(ids) do
			ok(b[a].d * k >= 40, a .. " не мельче 40 точек на " .. s[1])
			ok(b[a].x - b[a].d / 2 > 0 and b[a].x + b[a].d / 2 < w, a .. " на экране")
			for j = i + 1, #ids do
				local o = b[ids[j]]
				ok(math.sqrt((b[a].x - o.x) ^ 2 + (b[a].y - o.y) ^ 2) >= (b[a].d + o.d) / 2 - 2, a .. " не налезает на " .. ids[j])
			end
		end
		local sx = T.stick_home(w, left)
		for _, a in ipairs(ids) do ok(math.abs(sx - b[a].x) > 330, "стик далеко от " .. a) end
	end
end

local function world(foes)
	local w = C.new_world({ radius = 15 }, 5)
	local st = S.build({ weapon = "machete", ranged = "javelin" }, {}, {})
	local me = C.add_unit(w, { st = st, team = 1, player = true, x = 0, z = 0, face = 0 })
	for _, f in ipairs(foes) do C.add_unit(w, { st = S.build({ weapon = "pipe" }, {}, {}), team = 2, x = f[1], z = f[2], face = math.pi }) end
	return w, me
end
local function run(w, me, p, sec, opt, yaw, fn)
	for i = 1, math.floor(sec * 60) do
		if fn then fn(i / 60) end
		P.update(p, w, me, ctl, yaw or 0, 1 / 60, opt or { touch = true, assist = true })
		C.update(w, 1 / 60)
	end
end

ctl.reset()
local w, me = world({ { 0, 5 }, { 3, 3 } })
local p = P.new()
run(w, me, p, 0.5)
ok(p.target == w.units[2] or p.target == w.units[3], "цель найдена")
local at = math.atan2(p.target.x, p.target.z)
ok(math.abs(C.wrap(me.face - at)) < 0.1, "касания: боец повернулся к цели")
-- тянем стик ко второму: цель меняется
local other = p.target == w.units[2] and w.units[3] or w.units[2]
local dir = math.atan2(other.x, other.z)
local rx, rz = C.right(0)
ctl.mx, ctl.my = math.sin(dir) * rx, math.cos(dir)
run(w, me, p, 0.4)
ok(p.target == other or math.abs(dir) < 0.1, "стик выбирает цель")

ctl.reset()
w, me = world({ { 0, 1.5 } }) p = P.new()
ctl.push("attack") ctl.push("release")
run(w, me, p, 0.8)
ok(w.units[2].hp < w.units[2].max_hp, "короткое касание — удар")
ctl.push("attack", "over")
run(w, me, p, 0.6)
ok(me.state == "ready" and me.dir == "over", "удержание держит замах сверху")
ctl.push("side", "thrust")
run(w, me, p, 0.05)
ok(me.dir == "thrust", "сторону можно сменить")
ctl.push("release")
run(w, me, p, 0.5)
ok(me.state ~= "ready" and me.state ~= "up", "отпустил — ударил")

-- удар во время возврата не теряется
ctl.reset()
w, me = world({}) p = P.new()
ctl.push("attack") ctl.push("release")
local swings, was = 0, nil
run(w, me, p, 1.6, nil, 0, function(t)
	if math.abs(t - 0.5) < 0.005 then ctl.push("attack") ctl.push("release") end
	if me.state == "swing" and was ~= "swing" then swings = swings + 1 end
	was = me.state
end)
ok(swings == 2, "второй удар в серии не потерян: " .. swings)

ctl.reset() ctl.block = true
run(w, me, p, 0.3) ok(me.state == "block", "защита держится")
ctl.block = false
run(w, me, p, 0.1) ok(me.state == "idle", "отпустил — опустил")

-- мышь: боец смотрит за камерой
ctl.reset()
w, me = world({ { 6, 0 } }) p = P.new()
run(w, me, p, 0.6, { touch = false, assist = true }, 1.0)
ok(math.abs(C.wrap(me.face - 1.0)) < 0.05, "мышь: лицом туда же, куда камера")
-- бросок
ctl.reset()
w, me = world({ { 0, 7 } }) p = P.new()
ctl.push("aim")
run(w, me, p, 0.5, nil, 0, function(t) if math.abs(t - 0.4) < 0.005 then ctl.push("fire") end end)
run(w, me, p, 1.2)
ok(me.ammo == me.max_ammo - 1 and w.units[2].hp < w.units[2].max_hp, "дротик попал")
ctl.push("aim") ctl.push("fire")
run(w, me, p, 1.5)
ok(me.ammo == me.max_ammo - 2, "быстрое касание — тоже бросок")
print(("%d checks, %d failed"):format(n, bad))
os.exit(bad == 0 and 0 or 1)
