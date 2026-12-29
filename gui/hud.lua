-- Экран боя: полоски, метки врагов, толпа, всплывающие цифры, кнопки телефона, подсказки. Здесь же управление в бою.
local K = require("gui.kit")
local V = require("modules.ui.view")
local T = require("modules.ui.touch")
local app = require("modules.app")
local ctl = require("modules.controls")
local cam = require("modules.view.camera")
local C = require("modules.battle.combat")
local i18n = require("modules.platform.i18n")
local profile = require("modules.meta.profile")
local tips = require("gui.tips")
local t = i18n.t
local v3 = vmath.vector3
local col = K.C

local M = {}
local h -- узлы экрана боя
local fingers = {}
local MARKS, FLOATS = 11, 14

local ORDER = { charge = "i_charge", follow = "i_squad", hold = "i_hold" }

local function unit_name(u)
	if u.name == "you" then return t("you") end
	if u.name and i18n.has("n_" .. u.name) then return t("n_" .. u.name) end
	return t("c_" .. (u.class or "thug"))
end
M.unit_name = unit_name

local function touch_buttons()
	local s = profile.data.settings
	local L = T.layout(V.w, s.left)
	h.pads = {}
	local p = app.match.player
	local kinds = { throw = "i_throw", net = "i_net", bow = "i_bow" }
	local ricon = p.st.ranged and kinds[p.st.ranged.kind]
	local icons = { attack = "i_attack", block = "i_block", dodge = "i_dodge", kick = "i_kick", throw = ricon }
	for id, b in pairs(L) do
		if icons[id] then
			local pad = { id = id, x = b.x, y = b.y, d = b.d }
			pad.bg = K.box(b.x, b.y, b.d, b.d, id == "attack" and "pad_main" or "pad", nil, { a = 0.9 })
			pad.icon = K.icon(b.x, b.y, b.d * 0.56, icons[id], col.text)
			if id == "throw" then pad.n = K.text(b.x + b.d * 0.30, b.y - b.d * 0.30, "", 40, col.gold) end
			h.pads[id] = pad
		end
	end
	-- четыре стороны вокруг кнопки удара: видно, что её можно тянуть
	local a = L.attack
	h.dirs = {}
	for d, q in pairs({ right = { 1, 0, -90 }, left = { -1, 0, 90 }, over = { 0, 1, 0 }, thrust = { 0, -1, 180 } }) do
		h.dirs[d] = K.box(a.x + q[1] * a.d * 0.42, a.y + q[2] * a.d * 0.42, 34, 34, "dir", col.gold, { rot = q[3], a = 0.55 })
	end
	local sx, sy = T.stick_home(V.w, s.left)
	h.stick = { x = sx, y = sy, ring = K.box(sx, sy, T.STICK_R * 2 + 24, T.STICK_R * 2 + 24, "pad_ring", nil, { a = 0.55 }), cap = K.box(sx, sy, 116, 116, "pad_cap", nil, { a = 0.8 }) }
end

local function key_hints()
	-- подсказка клавиш внизу справа: не спорит с боем
	local list = { { "i_attack", "k_lmb" }, { "i_block", "k_rmb" }, { "i_kick", "F" }, { "i_dodge", "k_space" } }
	local p = app.match.player
	if p.st.ranged then table.insert(list, 3, { p.st.ranged.kind == "bow" and "i_bow" or p.st.ranged.kind == "net" and "i_net" or "i_throw", "Q", ammo = true }) end
	local x = V.w - 60
	for i = #list, 1, -1 do
		local a = list[i]
		K.box(x, 90, 88, 88, "slot", nil, { a = 0.85 })
		K.icon(x, 92, 58, a[1], col.text)
		K.text(x, 26, i18n.has(a[2]) and t(a[2]) or a[2], 28, col.text, { w = 100 })
		if a.ammo then h.ammo = K.text(x + 32, 124, "", 34, col.gold) end
		x = x - 106
	end
end

function M.build()
	fingers = {}
	local g = K.open("hud")
	h = { group = g }
	local m = app.match
	if not m then return end
	local p = m.player
	-- вспышка по краям при ранении
	h.hurt = K.box(V.w / 2, V.h / 2, V.w, V.h, "vign", K.hex("d8200c", 1), { a = 0 })
	h.hurt_dir = K.box(V.w / 2, V.h / 2, 110, 60, "pointer", col.red, { a = 0 })
	-- здоровье и силы
	local x, y = 34, V.h - 48
	h.hp = K.bar(x + 58, y, 430, 34, col.hp, { late = true })
	h.st = K.bar(x + 58, y - 42, 350, 18, col.st)
	K.icon(x + 24, y, 50, "i_heart", col.red)
	K.icon(x + 24, y - 42, 34, "i_bolt", col.gold)
	h.hp_t = K.text(x + 78, y + 1, "", 28, col.white, { pivot = "w" })
	if p.shield then
		h.sh = K.bar(x + 58, y - 74, 270, 14, col.sh)
		h.sh_i = K.icon(x + 24, y - 76, 30, "i_block", col.sh)
	end
	-- толпа
	local cx = V.w / 2
	local top = V.h - V.drop() -- на вертикальном экране полоски бойца занимают всю ширину: толпа под ними
	h.fav_bg = K.box(cx, top - 34, 470, 44, "ribbon", K.hex("0b0807", 0.7))
	h.fav = K.bar(cx - 150, top - 34, 300, 16, col.gold)
	h.fav_i = K.icon(cx - 178, top - 34, 44, "i_horn", col.gold)
	h.gift_i = K.icon(cx + 184, top - 34, 40, "i_gift", col.gold)
	h.title = K.text(cx, top - 78, "", 32, col.text, { w = 700 })
	-- именной соперник
	h.boss_y = top - 122
	h.boss = K.bar(cx - 300, h.boss_y, 600, 24, col.hp, { late = true })
	h.boss_t = K.text(cx, h.boss_y + 1, "", 28, col.white, { w = 560 })
	h.boss.show(false)
	-- пауза и приказы
	K.button({ id = "pause", x = V.w - 66, y = V.h - 62, w = 92, h = 88, icon = "i_pause", on = function() app.send("pause") end })
	h.order_x, h.order_y = 80, top - 210
	h.order = nil
	-- метки бойцов
	h.marks = {}
	for i = 1, MARKS do
		local mk = { bar = K.bar(0, 0, 110, 10, col.hp), arrow = K.box(0, 0, 34, 34, "pointer", col.red), dir = K.box(0, 0, 46, 46, "dir", col.gold), name = K.text(0, 0, "", 26, col.text, { w = 260 }) }
		mk.bar.show(false) gui.set_enabled(mk.arrow, false) gui.set_enabled(mk.dir, false) gui.set_enabled(mk.name, false)
		h.marks[i] = mk
	end
	h.lock = K.box(0, 0, 92, 92, "lock_on", col.gold, { a = 0.85 })
	gui.set_enabled(h.lock, false)
	-- всплывающие цифры
	h.floats = {}
	for i = 1, FLOATS do
		local n = K.text(0, 0, "", 48, col.white)
		gui.set_enabled(n, false)
		h.floats[i] = { n = n, t = 9 }
	end
	app.floats = {}
	h.cross = K.box(cx, V.h / 2 + 30, 26, 26, "cross", col.white, { a = 0 })
	if app.touch then touch_buttons() else key_hints() end
	tips.build(h)
	M.last_order = nil
end

function M.close() K.close("hud") h = nil ctl.reset() fingers = {} end

local function screen_of(x, y, z)
	local a, b, d = cam.project(x, y, z)
	if not a then return nil end
	return a * V.w, b * V.h, d
end

local ROT = { right = -90, left = 90, over = 0, thrust = 180 }
local function marks(m, dt)
	local p = m.player
	local used = 0
	local target = app.pilot and app.pilot.target
	gui.set_enabled(h.lock, false)
	for _, u in ipairs(m.w.units) do
		if u.alive and u ~= p and used < MARKS then
			local foe = u.team ~= p.team
			local x, y, d = screen_of(u.x, 2.12 * u.scale + (u.y or 0), u.z)
			used = used + 1
			local mk = h.marks[used]
			local on = x and x > -40 and x < V.w + 40 and y > 0 and y < V.h + 60
			if on then
				local near = math.max(0.55, math.min(1.1, 7 / d))
				local hurt = u.hp < u.max_hp - 0.5
				local tgt = u == target
				mk.bar.show(hurt or tgt)
				if hurt or tgt then
					mk.bar.move(x - 57, y + 16)
					mk.bar.set(u.hp / u.max_hp)
					local c = foe and (tgt and col.hp or K.hex("b8483a")) or col.green
					if mk.c ~= c then mk.c = c gui.set_color(mk.bar.node, c) end
				end
				gui.set_enabled(mk.arrow, true)
				gui.set_rotation(mk.arrow, v3())
				gui.set_position(mk.arrow, v3(x, y + ((hurt or tgt) and 40 or 18), 0))
				gui.set_color(mk.arrow, foe and (tgt and col.gold or col.red) or col.green)
				gui.set_scale(mk.arrow, v3(near * (tgt and 1.15 or 0.8), near * (tgt and 1.15 or 0.8), 1))
				local show_name = (tgt and (u.named or u.boss)) or (not foe and u.merc)
				gui.set_enabled(mk.name, show_name and true or false)
				if show_name then
					local s = unit_name(u)
					if mk.s ~= s then mk.s = s K.retext(mk.name, s, 26, 260) end
					gui.set_position(mk.name, v3(x, y + 72, 0))
				end
				-- замах врага: откуда придёт удар
				local windup = foe and (u.state == "up" or u.state == "ready") and d < 9
				gui.set_enabled(mk.dir, windup and true or false)
				if windup then
					local k = u.state == "ready" and 1 or math.min(1, u.t / u.up_dur)
					gui.set_position(mk.dir, v3(x + 74, y + 20, 0))
					gui.set_rotation(mk.dir, v3(0, 0, ROT[u.dir] or 0))
					gui.set_color(mk.dir, k > 0.75 and col.red or col.gold)
					local s = 0.75 + 0.45 * k
					gui.set_scale(mk.dir, v3(s, s, 1))
				end
				if tgt and foe and not app.touch then
					local bx, by, bd = screen_of(u.x, 1.05 * u.scale, u.z)
					if bx then
						local s = math.max(0.7, math.min(2.4, 7.5 / bd))
						gui.set_enabled(h.lock, p.state == "aim")
						gui.set_position(h.lock, v3(bx, by, 0))
						gui.set_scale(h.lock, v3(s, s, 1))
					end
				end
			else
				-- за краем экрана: стрелка по направлению
				mk.bar.show(false) gui.set_enabled(mk.dir, false) gui.set_enabled(mk.name, false)
				local dx, dz = u.x - p.x, u.z - p.z
				local a = C.wrap(math.atan2(dx, dz) - cam.c.yaw)
				local close = dx * dx + dz * dz < 90
				gui.set_enabled(mk.arrow, foe and close)
				if foe and close then
					local ex, ey = V.w / 2 - math.sin(a) * V.w * 0.30, V.h / 2 + math.cos(a) * V.h * 0.30
					gui.set_position(mk.arrow, v3(ex, ey, 0))
					gui.set_rotation(mk.arrow, v3(0, 0, math.deg(a) + 180))
					local danger = u.state == "up" or u.state == "ready" or u.state == "aim"
					gui.set_color(mk.arrow, danger and col.red or K.hex("ff7355", 0.65))
					local s = danger and 1.7 or 1.15
					gui.set_scale(mk.arrow, v3(s, s, 1))
				end
			end
		end
	end
	for i = used + 1, MARKS do
		local mk = h.marks[i]
		if mk.on ~= false then mk.bar.show(false) gui.set_enabled(mk.arrow, false) gui.set_enabled(mk.dir, false) gui.set_enabled(mk.name, false) end
		mk.on = false
	end
	for i = 1, used do h.marks[i].on = true end
end

local FLOAT = { dmg = { 44, "text" }, crit = { 66, "gold" }, me = { 50, "red" }, good = { 46, "green" }, bad = { 42, "red" }, gold = { 46, "gold" } }
local function floats(dt)
	for _, f in ipairs(app.floats) do
		local old
		for _, s in ipairs(h.floats) do if not old or s.t > old.t then old = s end end
		local st = FLOAT[f.kind] or FLOAT.dmg
		old.t, old.x, old.y, old.z = 0, f.x + (math.random() - 0.5) * 0.5, f.y, f.z + (math.random() - 0.5) * 0.5
		old.size, old.big = st[1], f.kind == "crit"
		K.retext(old.n, f.text, st[1])
		gui.set_color(old.n, col[st[2]])
	end
	app.floats = {}
	for _, s in ipairs(h.floats) do
		if s.t < 0.9 then
			s.t = s.t + dt
			local x, y, d = screen_of(s.x, s.y + 0.25 + (1 - (1 - math.min(1, s.t / 0.7)) ^ 3) * 0.7, s.z)
			gui.set_enabled(s.n, x ~= nil and s.t < 0.9)
			if x then
				gui.set_position(s.n, v3(x, y, 0))
				local k = s.size / 48 * (s.t < 0.1 and 0.5 + s.t * (s.big and 9 or 6) or math.max(1, (s.big and 1.4 or 1.1) - (s.t - 0.1) * 2)) * math.max(0.75, math.min(1.15, 6 / d))
				gui.set_scale(s.n, v3(k, k, 1))
				gui.set_alpha(s.n, s.t > 0.6 and 1 - (s.t - 0.6) / 0.3 or 1)
			end
		end
	end
end

local function title(m)
	local left = require("modules.battle.match").foes_left(m)
	if m.mode == "horde" then return t("hud_wave", m.round) .. "  ·  " .. t("hud_left", left) end
	if m.mode == "brawl" then return t("hud_left", left + (m.left or 0)) .. "  ·  " .. t("hud_kills", m.kills) end
	if m.mode == "tournament" then return t("cup_round_" .. m.round) .. "  ·  " .. t("hud_left", left) end
	if m.rounds > 1 then return t("hud_wave_of", m.round, m.rounds) .. "  ·  " .. t("hud_left", left) end
	if left > 1 then return t("hud_left", left) end
	return ""
end

local function orders(m)
	local n = 0
	for _, u in ipairs(m.w.units) do if u.alive and u.team == 1 and u ~= m.player then n = n + 1 end end
	local key = n > 0 and (app.order or "charge") or nil
	if key == M.last_order then return end
	M.last_order = key
	K.close("orders")
	if not key then return end
	K.open("orders")
	local y = V.h - V.drop() - 200
	if app.touch then
		local nxt = { charge = "follow", follow = "hold", hold = "charge" }
		K.button({ id = "order", x = 150, y = y, w = 250, h = 84, text = t("o_" .. key), icon = ORDER[key], size = 32, on = function() app.send("order", nxt[key]) end })
	else
		for i, o in ipairs({ "charge", "follow", "hold" }) do
			K.box(80 + (i - 1) * 92, y, 80, 80, o == key and "card_on" or "slot")
			K.icon(80 + (i - 1) * 92, y, 50, ORDER[o], o == key and col.gold or col.dim)
			K.text(80 + (i - 1) * 92 + 26, y - 28, tostring(i), 24, col.text)
		end
	end
	local g = K.groups.orders
	-- порядок: приказы под окнами
	for i, o in ipairs(K.order) do if o == g then table.remove(K.order, i) break end end
	table.insert(K.order, 2, g)
	gui.move_above(g.node, K.groups.hud.node)
end

local was_locked = false
function M.update(dt)
	local m = app.match
	if not h or not m or not h.hp then return end
	local p = m.player
	if p ~= h.player then
		h.player = p
		if p.shield and not h.sh then M.build() return end
	end
	h.hp.set(p.hp / p.max_hp, dt)
	h.st.set(p.stamina / p.max_stamina)
	local s = math.ceil(p.hp) .. ""
	if h.hp_s ~= s then h.hp_s = s gui.set_text(h.hp_t, s) end
	if h.sh then
		h.sh.set(p.shield and p.shield.hp / p.shield.max or 0)
		if not p.shield and not h.sh_gone then h.sh_gone = true h.sh.show(false) gui.set_enabled(h.sh_i, false) end
	end
	if app.tired then
		app.tired = app.tired - dt
		gui.set_color(h.st.node, math.floor(app.tired * 12) % 2 == 0 and col.red or col.st)
		if app.tired <= 0 then app.tired = nil gui.set_color(h.st.node, col.st) end
	end
	h.fav.set(m.favor / 100)
	local ti = title(m)
	if ti ~= h.ti then h.ti = ti K.retext(h.title, ti, 32, 700) end
	local boss = m.boss and m.boss.alive and m.boss or nil
	if boss ~= h.boss_u then
		h.boss_u = boss
		h.boss.show(boss ~= nil)
		K.retext(h.boss_t, boss and unit_name(boss) or "", 28, 560)
	end
	if boss then h.boss.set(boss.hp / boss.max_hp, dt) end
	local hurt = math.max(app.hurt or 0, p.alive and p.hp < p.max_hp * 0.25 and 0.35 + math.sin(m.w.time * 6) * 0.12 or 0)
	app.hurt = math.max(0, (app.hurt or 0) - dt * 1.8)
	if math.abs(hurt - (h.hurt_a or -1)) > 0.01 then h.hurt_a = hurt gui.set_alpha(h.hurt, hurt * 0.75) end
	local hf = app.hurt_from
	if hf then
		hf.t = hf.t - dt
		local a = C.wrap(math.atan2(hf.x - p.x, hf.z - p.z) - cam.c.yaw)
		gui.set_position(h.hurt_dir, v3(V.w / 2 - math.sin(a) * 210, V.h / 2 + math.cos(a) * 210, 0))
		gui.set_rotation(h.hurt_dir, v3(0, 0, math.deg(a) + 180))
		gui.set_alpha(h.hurt_dir, math.max(0, hf.t / 0.8) * 0.9)
		if hf.t <= 0 then app.hurt_from = nil end
	end
	if h.ammo or (h.pads and h.pads.throw) then
		local r = p.st.ranged
		local n = r and tostring(p.ammo) or ""
		if n ~= h.ammo_s then
			h.ammo_s = n
			if h.ammo then gui.set_text(h.ammo, n) end
			if h.pads and h.pads.throw then gui.set_text(h.pads.throw.n, n) gui.set_alpha(h.pads.throw.bg, p.ammo > 0 and 0.9 or 0.4) gui.set_alpha(h.pads.throw.icon, p.ammo > 0 and 1 or 0.4) end
		end
	end
	gui.set_alpha(h.cross, (not app.touch and p.alive) and (p.state == "aim" and 1 or 0.35) or 0)
	marks(m, dt)
	floats(dt)
	orders(m)
	tips.update(h, dt)
	-- выбранная сторона удара на кнопке
	if h.dirs then
		local on = (p.state == "up" or p.state == "ready" or p.state == "swing") and p.dir or nil
		if on ~= h.dir_on then
			h.dir_on = on
			for d, n in pairs(h.dirs) do gui.set_alpha(n, d == on and 1 or 0.45) gui.set_scale(n, d == on and v3(1.5, 1.5, 1) or v3(1, 1, 1)) end
		end
	end
	-- мышь: пропал захват (Esc) — пауза
	if not app.touch then
		local locked = window.get_mouse_lock()
		if was_locked and not locked and not app.paused and not app.popup then app.send("pause") end
		was_locked = locked
	end
	ctl.locked = was_locked
end

-- ================================================================ КАСАНИЯ
local function press(id, on)
	local pad = h.pads[id]
	if pad then
		gui.set_scale(pad.bg, on and v3(0.92, 0.92, 1) or v3(1, 1, 1))
		gui.set_scale(pad.icon, on and v3(0.9, 0.9, 1) or v3(1, 1, 1))
	end
end

function M.touch(id, phase, x, y)
	if not h or not h.pads then return end
	local s = profile.data.settings
	if phase == "down" then
		for bid, b in pairs(h.pads) do
			local r = b.d / 2 + 14
			if (x - b.x) ^ 2 + (y - b.y) ^ 2 <= r * r then
				fingers[id] = { role = bid, x = x, y = y, sx = x, sy = y }
				press(bid, true)
				if bid == "attack" then ctl.push("attack")
				elseif bid == "block" then ctl.block = true
				elseif bid == "throw" then ctl.push("aim")
				else ctl.push(bid) end
				tips.did(bid)
				return
			end
		end
		local on_stick = s.left and x > V.w * 0.55 or not s.left and x < V.w * 0.45
		if on_stick and y < V.h * 0.80 then
			local taken = false
			for _, f in pairs(fingers) do if f.role == "stick" then taken = true end end
			if not taken then
				fingers[id] = { role = "stick", x = x, y = y, bx = x, by = y }
				gui.set_position(h.stick.ring, v3(x, y, 0)) gui.set_position(h.stick.cap, v3(x, y, 0))
				gui.set_alpha(h.stick.ring, 0.8)
				return
			end
		end
		fingers[id] = { role = "look", x = x, y = y }
		return
	end
	local f = fingers[id]
	if not f then return end
	local dx, dy = x - f.x, y - f.y
	f.x, f.y = x, y
	if phase == "move" then
		if f.role == "stick" then
			ctl.mx, ctl.my, f.bx, f.by = T.stick(f.bx, f.by, x, y)
			gui.set_position(h.stick.ring, v3(f.bx, f.by, 0)) gui.set_position(h.stick.cap, v3(x, y, 0))
			if ctl.mx ~= 0 or ctl.my ~= 0 then tips.did("move") end
		elseif f.role == "look" then
			ctl.look(dx * T.SWIPE * s.sens, dy * T.SWIPE * 0.7 * s.sens)
			if math.abs(dx) > 2 then tips.did("look") end
		elseif f.role == "attack" then
			local d = T.dir(x - f.sx, y - f.sy, T.DRAG)
			if d and d ~= f.dir then f.dir = d ctl.push("side", d) tips.did("side") end
		elseif f.role == "throw" then
			ctl.look(dx * T.SWIPE * 0.7 * s.sens, dy * T.SWIPE * 0.4 * s.sens)
		end
	else
		if f.role == "stick" then
			ctl.mx, ctl.my = 0, 0
			gui.set_position(h.stick.ring, v3(h.stick.x, h.stick.y, 0)) gui.set_position(h.stick.cap, v3(h.stick.x, h.stick.y, 0))
			gui.set_alpha(h.stick.ring, 0.55)
		elseif f.role == "attack" then ctl.push("release") press("attack", false)
		elseif f.role == "block" then ctl.block = false press("block", false)
		elseif f.role == "throw" then ctl.push("fire") press("throw", false)
		elseif f.role ~= "look" then press(f.role, false) end
		fingers[id] = nil
	end
end

function M.release_all()
	for id, f in pairs(fingers) do M.touch(id, "up", f.x, f.y) end
	ctl.mx, ctl.my, ctl.block = 0, 0, false
	M.keys = {}
end

-- ========================================================= МЫШЬ И КЛАВИШИ
M.keys = {}
local function wasd()
	local k = M.keys
	ctl.mx = (k.right and 1 or 0) - (k.left and 1 or 0)
	ctl.my = (k.up and 1 or 0) - (k.down and 1 or 0)
	local l = math.sqrt(ctl.mx * ctl.mx + ctl.my * ctl.my)
	if l > 1 then ctl.mx, ctl.my = ctl.mx / l, ctl.my / l end
end

function M.mouse_move(dx, dy)
	if not ctl.locked and math.abs(dx) + math.abs(dy) > 160 then return end -- мышь вернулась в окно: это не поворот
	local s = profile.data.settings
	local k = 0.0024 * s.sens
	ctl.look(dx * k, dy * k * 0.8)
	ctl.flick(dx, dy)
	if math.abs(dx) > 3 then tips.did("look") end
end

--- Сторона удара: куда только что вели мышь. Мышь стоит — оружие выбирает само.
local function flick_dir() return T.dir(ctl.flick_x, ctl.flick_y, 34) end

function M.key(name, down)
	local k = M.keys
	if name == "up" or name == "down" or name == "left" or name == "right" then
		k[name] = down or nil
		wasd()
		if down then tips.did("move") end
	elseif name == "attack" then
		if down then
			local d = flick_dir()
			ctl.push("attack", d)
			tips.did("attack")
			if d then tips.did("side") end
		else ctl.push("release") end
	elseif name == "block" then ctl.block = down if down then ctl.push("cancel") tips.did("block") end
	elseif name == "throw" then ctl.push(down and "aim" or "fire") if down then tips.did("throw") end
	elseif down and (name == "kick" or name == "dodge") then ctl.push(name) tips.did(name)
	elseif down and (name == "over" or name == "thrust") then ctl.push("attack", name) ctl.push("release") tips.did("side")
	elseif down and (name == "charge" or name == "follow" or name == "hold") then app.send("order", name) end
end

return M
