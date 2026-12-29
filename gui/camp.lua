-- Лагерь между боями: дом, снаряжение, навыки, отряд, внешность, карта боёв, турнир, побоище, орда.
-- Слева на экране — сам боец (его рисует сцена), справа — панель. Стоя панель внизу, боец над ней.
local K = require("gui.kit")
local V = require("modules.ui.view")
local app = require("modules.app")
local P = require("modules.meta.profile")
local items = require("data.items_db")
local db = require("data.fighters_db")
local career = require("data.career_db")
local stats = require("modules.battle.stats")
local i18n = require("modules.platform.i18n")
local hud = require("gui.hud")
local t, num, col = i18n.t, i18n.num, K.C
local hex = K.hex

local M = { slot = "weapon", sel = {}, merc = 1, arena = {}, bet = 1 }

local function go(page) app.send("page", page) end
local function redraw() app.dirty = true end

-- ================================================================== ШАПКА
local function money(x, y, icon, n, w)
	K.box(x, y, w, 62, "slot", nil, { pivot = "e", a = 0.95 })
	K.icon(x - w + 34, y, 54, icon, col.white)
	K.text(x - 20, y + 1, num(n), 38, col.text, { pivot = "e", w = w - 84 })
end

local function top(title)
	local d = P.data
	local y = V.h - 56
	K.button({ id = "settings", x = V.w - 62, y = y, w = 88, h = 84, icon = "i_settings", on = function() app.send("popup", "settings") end })
	money(V.w - 124, y, "cur_gears", d.gears, 170)
	money(V.w - 310, y, "cur_scrap", d.scrap, 230)
	if title then
		K.button({ id = "back", x = 78, y = y, w = 116, h = 84, icon = "i_return", on = function() go("home") end })
		K.text(158, y, title, 54, col.text, { pivot = "w", w = V.w * 0.34 })
	else
		-- уровень и опыт
		K.box(60, y, 92, 92, "round", hex("16100c", 0.9))
		K.box(60, y, 78, 78, "round", hex("c8641a"))
		K.text(60, y + 1, d.level, 44, col.white)
		local max = d.level >= stats.LEVEL_MAX
		K.text(118, y + 17, t("level_n", d.level), 28, col.text, { pivot = "w" })
		K.bar(114, y - 16, 250, 16, col.gold).set(max and 1 or d.xp / stats.xp_to_next(d.level))
	end
end

--- Свободная полоса над панелью: по ней main.script ставит камеру.
local function view(low) app.view = { low = low, high = V.h - 112 } end

--- Панель справа: возвращает левый край, правый край, верх, низ.
--- Стоя — внизу во всю ширину; grow — странице нужен длинный список, панель растёт с экраном.
local PW, PH = 860, 950
local function more(x0, x1, w) return math.max(0, x1 - x0 - (w or PW)) end -- насколько панель шире обычной: столько же добавляется строкам
local function side(w, grow)
	w = w or PW
	if V.tall() then
		local x0, x1, y0 = 18, V.w - 18, 24
		local y1 = y0 + (grow and math.max(PH, math.min(1240, V.h * 0.52)) or PH)
		K.box(V.w / 2, (y1 + y0) / 2, x1 - x0, y1 - y0, "panel", nil, { a = 0.96 })
		view(y1)
		return x0, x1, y1, y0
	end
	local x1, y1, y0 = V.w - 18, V.h - 112, 18
	K.box((x1 - w) + w / 2, (y1 + y0) / 2, w, y1 - y0, "panel", nil, { a = 0.96 })
	return x1 - w, x1, y1, y0
end

-- ==================================================================== ДОМ
local MODES = {
	{ id = "cup", icon = "i_trophy", fame = career.tournament.fame },
	{ id = "brawl", icon = "i_fist", fame = career.brawl.fame },
	{ id = "horde", icon = "i_horde", fame = career.horde.fame },
}
local KIND = { duel = "i_fight", team = "i_squad", waves = "i_horde", boss = "i_crown" }

local function foes_text(f)
	local list, seen = {}, {}
	for _, w in ipairs(f.waves or { f.foes }) do
		for _, id in ipairs(w) do
			local key = id:sub(1, 1) == "#" and "n_" .. id:sub(2) or "c_" .. id
			seen[key] = (seen[key] or 0) + 1
			if seen[key] == 1 then list[#list + 1] = key end
		end
	end
	local out = {}
	for _, k in ipairs(list) do out[#out + 1] = t(k) .. (seen[k] > 1 and " ×" .. seen[k] or "") end
	return table.concat(out, ", ")
end

local function can_upgrade_any()
	for _, s in ipairs(items.slots) do
		local tb, order = items.table_of(s.id)
		for _, id in ipairs(order) do
			if tb[id].price > 0 and P.can_buy(s.id, id) then return true end
		end
	end
end

function M.home()
	top()
	local d = P.data
	local x, tall = 30, V.tall()
	if tall then view(955) end
	local logo = K.box(tall and V.w / 2 or x + 190, V.h - 210, 400, 158, "logo")
	if tall and V.h < 1800 then gui.set_enabled(logo, false) end
	if M.first ~= false then K.pop(logo, 0.7, 0.35) M.first = false end
	-- места лагеря
	local menu = {
		{ "gear", "i_armor", t("m_gear"), can_upgrade_any() and true or nil },
		{ "skills", "i_str", t("m_skills"), d.points > 0 and d.points or nil },
		{ "squad", "i_squad", t("m_squad") },
		{ "looks", "i_palette", t("m_looks") },
	}
	for i, m in ipairs(menu) do
		if tall then
			-- плитками в ряд над панелью боя
			local w = (V.w - 48 - 36) / 4
			local bx, y = 24 + w / 2 + (i - 1) * (w + 12), 762
			K.button({ id = m[1], x = bx, y = y, w = w, h = 152, badge = m[4], on = function() go(m[1]) end })
			K.icon(bx, y + 30, 78, m[2], col.text)
			K.text(bx, y - 42, m[3], 32, col.text, { w = w - 28 })
		else
			K.button({ id = m[1], x = x + 190, y = V.h - 372 - (i - 1) * 118, w = 380, h = 106, text = m[3], icon = m[2], left = true, size = 42, badge = m[4], on = function() go(m[1]) end })
		end
	end
	if app.gift_ready then
		K.button({ id = "gift", x = tall and 24 + 250 or x + 190, y = tall and 896 or 92, w = tall and 500 or 380, h = tall and 92 or 106, kind = "green", text = t("m_gift"), icon = "i_gift", left = true, size = 40, badge = true, on = function() app.send("popup", "gift") end })
	end
	-- следующий бой
	local w = tall and V.w - 48 or 620
	local x1 = V.w - 24
	local cx = x1 - w / 2
	local n = math.min(career.FIGHTS, d.career + 1)
	local ai = math.floor((n - 1) / 8) + 1
	local fi = (n - 1) % 8 + 1
	local arena = career.arenas[ai]
	local f = arena.fights[fi]
	local done = d.career >= career.FIGHTS
	local py, ph = 442, 460
	K.box(cx, py, w, ph, "panel", nil, { a = 0.96 })
	K.box(cx, py + ph / 2 - 16, w - 60, 12, "hazard", nil, { a = 0.9 })
	K.text(cx, py + 182, t("a_" .. arena.id), 46, col.gold, { w = w - 60 })
	for i = 1, 8 do
		local px = cx + (i - 4.5) * 62
		local won = (ai - 1) * 8 + i <= d.career
		local cur = i == fi and not done
		K.box(px, py + 122, cur and 48 or 36, cur and 48 or 36, "round", hex("120c08"))
		K.box(px, py + 122, cur and 40 or 28, cur and 40 or 28, "round", won and hex("8dbb38") or cur and col.gold or hex("5d5247"))
		if won then K.icon(px, py + 122, 24, "i_check", col.white) elseif i == 8 or (career.arenas[ai].fights[i].kind == "boss") then K.icon(px, py + 122, cur and 28 or 20, "i_crown", cur and col.dark or hex("d8c5a8")) end
	end
	if done then
		K.text(cx, py + 20, t("career_done"), 36, col.text, { w = w - 80, wrap = true, h = 130 })
		K.button({ id = "fight", x = cx, y = py - 156, w = w - 70, h = 128, kind = "main", text = t("m_map"), icon = "i_arena", size = 56, on = function() go("career") end })
	else
		K.icon(cx - w / 2 + 78, py + 40, 84, KIND[f.kind], col.gold)
		K.text(cx - w / 2 + 134, py + 66, t("fight_n", n) .. " · " .. t("kind_" .. f.kind), 32, col.dim, { pivot = "w", w = w - 170 })
		K.text(cx - w / 2 + 134, py + 40, foes_text(f), 36, col.text, { pivot = "nw", w = w - 170, wrap = true, h = 92 })
		K.icon(cx - w / 2 + 62, py - 64, 44, "cur_scrap", col.white)
		K.text(cx - w / 2 + 92, py - 63, num(f.scrap), 34, col.gold, { pivot = "w" })
		K.text(cx - w / 2 + 226, py - 63, t("xp_n", f.xp), 34, col.blue, { pivot = "w" })
		if f.gears then K.icon(cx - w / 2 + 420, py - 64, 44, "cur_gears", col.white) K.text(cx - w / 2 + 450, py - 63, f.gears, 34, col.blue, { pivot = "w" }) end
		local b = K.button({ id = "fight", x = cx, y = py - 156, w = w - 70, h = 128, kind = "main", text = t("to_fight"), icon = "i_fight", size = 62, on = function() app.send("fight", { mode = "career", fight = n }) end })
		gui.animate(b.bg, "color", hex("ffffff"), gui.EASING_LINEAR, 0.01)
	end
	K.button({ id = "map", x = x1 - 170, y = tall and 896 or py + ph / 2 + 62, w = 340, h = tall and 92 or 84, text = t("m_map"), icon = "i_arena", size = 34, on = function() go("career") end })
	-- другие бои
	local bw = (w - 24) / 3
	for i, m in ipairs(MODES) do
		local bx = x1 - w + bw / 2 + (i - 1) * (bw + 12)
		local open = d.career >= m.fame
		K.box(bx, 110, bw, 176, open and "card" or "panel_dark", nil, { a = 0.97 })
		local b = K.button({ id = m.id, x = bx, y = 110, w = bw, h = 176, kind = "none", on = function()
			if open then go(m.id) else app.note(t("locked_n", m.fame), "i_lock") end
		end })
		K.icon(bx, open and 138 or 146, open and 82 or 70, open and m.icon or "i_lock", open and col.gold or hex("8b7d6c"))
		K.text(bx, open and 60 or 82, t("m_" .. m.id), 32, open and col.text or col.dim, { w = bw - 24 })
		if not open then K.text(bx, 46, t("after_n", m.fame), 26, col.dim, { w = bw - 16 }) end
	end
end

-- ============================================================= СНАРЯЖЕНИЕ
local SLOT_ICON = { weapon = "i_attack", shield = "i_block", ranged = "i_throw", helm = "i_helm", torso = "i_armor", arms = "i_arms", legs = "i_legs", boots = "i_boots", back = "i_cape" }
local GRIP = { ["1h"] = "grip_1h", spear = "grip_spear", ["2h"] = "grip_2h", dual = "grip_dual" }

local function item_icon(x, y, size, slot, it, color)
	local mesh = type(it.mesh) == "table" and it.mesh[1] or it.mesh
	local n = K.box(x, y, size, size, nil, color or col.white, { tex = "items" })
	local ok = pcall(gui.play_flipbook, n, mesh)
	if ok then gui.set_size(n, vmath.vector3(size, size, 0)) else gui.delete_node(n) K.icon(x, y, size * 0.72, SLOT_ICON[slot], color or col.text) end
end
M.item_icon = item_icon

local function up_mul(slot, id, step) return 1 + P.level_of(slot, id) * step end
local function weapon_rows(id)
	local w = items.weapons[id]
	return {
		{ "s_dmg", w.dmg * up_mul("weapon", id, items.UPGRADE_STEP), 60 },
		{ "s_speed", 1.3 / (w.up + w.swing + w.back) * 10, 27 },
		{ "s_reach", w.reach * 10, 27 },
	}
end
local function rows_of(slot, id)
	local it = items.get(slot, id)
	if not it then return {} end
	if slot == "weapon" then return weapon_rows(id)
	elseif slot == "shield" then return { { "s_hp", it.hp * up_mul(slot, id, 0.12), 430 }, { "s_arc", it.arc, 200 }, { "s_weight", it.w, 8, true } }
	elseif slot == "ranged" then return { { "s_dmg", it.dmg * up_mul(slot, id, items.UPGRADE_STEP), 62 }, { "s_ammo", it.ammo, 9 } } end
	local lvl = P.level_of(slot, id)
	return { { "s_armor", it.armor * (1 + lvl * 0.1) + (lvl > 0 and it.armor > 0 and lvl * 0.4 or 0), 54 }, { "s_weight", it.w, 8, true } }
end

local function perks(slot, it)
	local out = {}
	if slot == "weapon" then
		out[1] = t(GRIP[it.grip])
		out[2] = t("dt_" .. it.type)
		if it.bleed then out[#out + 1] = t("p_bleed") end
		if it.knock then out[#out + 1] = t("p_knock") end
		if (it.shield or 1) > 1.5 then out[#out + 1] = t("p_shield") end
		if (it.cleave or 1) > 1 then out[#out + 1] = t("p_cleave") end
	elseif slot == "ranged" then out[1] = t("r_" .. it.kind)
	elseif slot == "shield" then if it.bash then out[1] = t("p_bash") end
	elseif it.perk then out[1] = t("p_" .. it.perk) end
	return table.concat(out, " · ")
end

function M.gear()
	top(t("m_gear"))
	local x0, x1, y1, y0 = side(nil, true)
	local d = P.data
	local slot = M.slot
	-- места
	local sh = (y1 - y0 - 40) / #items.slots
	for i, s in ipairs(items.slots) do
		local y = y1 - 20 - (i - 0.5) * sh
		local on = s.id == slot
		K.box(x0 + 70, y, 100, sh - 8, on and "card_on" or "card")
		K.button({ id = "slot_" .. s.id, x = x0 + 70, y = y, w = 100, h = sh - 8, kind = "none", icon = SLOT_ICON[s.id], isize = 62, icolor = on and col.gold or col.dim, on = function() M.slot = s.id redraw() end })
		local fresh = false
		local tb, order = items.table_of(s.id)
		for _, id in ipairs(order) do if tb[id].price > 0 and P.can_buy(s.id, id) then fresh = true end end
		if fresh then K.box(x0 + 110, y + sh / 2 - 16, 22, 22, "round", col.red, { top = true }) end
	end
	-- вещи
	local tb, order = items.table_of(slot)
	local list = {}
	for _, s in ipairs(items.slots) do if s.id == slot and s.none then list[1] = "" end end
	for _, id in ipairs(order) do list[#list + 1] = id end
	local worn = d.gear[slot] or ""
	local sel = M.sel[slot]
	if sel == nil then sel = worn end
	local gx, gw = x0 + 140, x1 - x0 - 176
	local cw, ch = gw / 3, 172
	local gh = y1 - 30 - (y0 + 396)
	local rows = math.ceil(#list / 3)
	K.scroll("gear_" .. slot, gx, y1 - 22, gw, gh, rows * ch, function()
		for i, id in ipairs(list) do
			local cx, cy = ((i - 1) % 3 + 0.5) * cw, -(math.floor((i - 1) / 3) + 0.5) * ch
			local it = tb[id]
			local own = id == "" or P.owns(slot, id)
			local locked = it and it.tier > P.tier()
			K.box(cx, cy, cw - 10, ch - 10, id == sel and "card_on" or own and "card" or "panel_dark")
			K.button({ id = "item_" .. (id == "" and "none" or id), x = cx, y = cy, w = cw - 10, h = ch - 10, kind = "none", on = function()
				if sel == id and own then P.equip(slot, id) P.save() app.send("dress") end
				M.sel[slot] = id
				app.send("try", { slot, id })
				redraw()
			end })
			if it then
				item_icon(cx, cy + 16, 112, slot, it, locked and hex("4a423b") or not own and hex("c8bcae") or nil)
				local lvl = P.level_of(slot, id)
				if lvl > 0 then K.text(cx + cw / 2 - 20, cy + ch / 2 - 30, "+" .. lvl, 28, col.gold, { pivot = "e" }) end
				if locked then K.icon(cx, cy + 14, 50, "i_lock", col.dim)
					K.text(cx, cy - 60, t("arena_n", it.tier), 24, col.dim, { w = cw - 24 })
				elseif not own then
					K.icon(cx - 34, cy - 60, 30, "cur_scrap", col.white)
					K.text(cx - 14, cy - 59, num(it.price), 28, d.scrap >= it.price and col.gold or col.red, { pivot = "w" })
				else K.text(cx, cy - 60, t("i_" .. slot .. "_" .. id), 24, id == worn and col.gold or col.text, { w = cw - 24 }) end
			else
				K.text(cx, cy, t("empty"), 28, col.dim, { w = cw - 24 })
			end
			if id == worn then K.icon(cx - cw / 2 + 32, cy + ch / 2 - 30, 34, "i_check", col.green) end
		end
	end)
	-- выбранная вещь
	local by = y0 + 384
	K.box((x0 + 130 + x1) / 2, by - 184, x1 - x0 - 158, 366, "panel_dark")
	local bx, bw = x0 + 162, x1 - x0 - 222
	local it = tb[sel]
	if not it then
		K.text(bx, by - 40, t("empty_" .. slot), 32, col.dim, { pivot = "nw", w = bw, wrap = true, h = 160 })
		if worn ~= "" then K.button({ id = "take_off", x = bx + bw / 2, y = y0 + 72, w = bw, h = 92, text = t("take_off"), on = function() P.equip(slot, "") P.save() app.send("dress") redraw() end }) end
		return
	end
	K.text(bx, by - 34, t("i_" .. slot .. "_" .. sel), 42, col.gold, { pivot = "w", w = bw })
	K.text(bx, by - 74, perks(slot, it), 27, col.dim, { pivot = "w", w = bw })
	local mine = rows_of(slot, worn)
	for i, r in ipairs(rows_of(slot, sel)) do
		local y = by - 78 - i * 44
		K.text(bx, y, t(r[1]), 28, col.text, { pivot = "w", w = 210 })
		local b = K.bar(bx + 220, y, bw - 330, 16, hex("c9b397"))
		b.set(r[2] / r[3])
		local was = mine[i] and mine[i][2] or 0
		local diff = math.floor(r[2] + 0.5) - math.floor(was + 0.5)
		K.text(bx + bw - 88, y, math.floor(r[2] + 0.5), 30, col.text, { pivot = "e" })
		if sel ~= worn and diff ~= 0 then
			local good = (diff > 0) ~= (r[4] == true)
			K.text(bx + bw, y, (diff > 0 and "+" or "") .. diff, 26, good and col.green or col.red, { pivot = "e" })
		end
	end
	if slot == "weapon" and not items.can_hold_shield(sel) and (d.gear.shield ~= "" or d.gear.shield_was) and sel ~= worn then
		K.text(bx, y0 + 134, t("no_shield"), 25, col.red, { pivot = "w", w = bw })
	elseif slot == "shield" and not items.can_hold_shield(d.gear.weapon) and sel ~= worn then
		K.text(bx, y0 + 134, t("need_1h"), 25, col.red, { pivot = "w", w = bw })
	end
	local yb = y0 + 74
	if not P.owns(slot, sel) then
		local ok, why = P.can_buy(slot, sel)
		if why == "tier" then
			K.button({ id = "buy", x = bx + bw / 2, y = yb, w = bw, h = 96, off = true, text = t("need_arena", t("a_" .. career.arenas[it.tier - 1].id)), icon = "i_lock", size = 32 })
		else
			local ad = not ok and app.ads
			local w = ad and bw * 0.56 or bw
			local price = num(it.price) .. ((it.gears or 0) > 0 and "  +  " .. it.gears .. " " .. t("gears_short") or "")
			K.button({ id = "buy", x = bx + w / 2, y = yb, w = w, h = 100, kind = "main", off = not ok, text = t("buy") .. "  " .. price, icon = "cur_scrap", icolor = col.white, size = 38, on = function() app.send("buy", { slot, sel }) end })
			if ad then K.button({ id = "ad_scrap", x = bx + bw * 0.79, y = yb, w = bw * 0.42 - 10, h = 100, kind = "green", text = "+" .. num(app.ad_scrap()), icon = "i_ad", sub = t("for_video"), subcolor = col.white, size = 34, on = function() app.send("ad_scrap") end }) end
		end
		return
	end
	local lvl = P.level_of(slot, sel)
	local upg = slot ~= "back" and lvl < items.UPGRADE_MAX
	local eqw = upg and bw * 0.42 or bw
	if sel ~= worn then K.button({ id = "equip", x = bx + eqw / 2, y = yb, w = eqw - 8, h = 100, kind = "main", text = t("equip"), size = 36, on = function() P.equip(slot, sel) P.save() app.send("dress") redraw() end })
	else K.button({ id = "equip", x = bx + eqw / 2, y = yb, w = eqw - 8, h = 100, off = true, text = t("worn"), icon = "i_check", size = 34 }) end
	if upg then
		local sc, ge = items.upgrade_cost(it, lvl)
		local ok = d.scrap >= sc and d.gears >= ge
		K.button({ id = "upgrade", x = bx + bw * 0.42 + bw * 0.29, y = yb, w = bw * 0.58, h = 100, kind = "blue", off = not ok, text = t("upgrade_n", lvl + 1), sub = num(sc) .. " " .. t("scrap_short") .. (ge > 0 and " + " .. ge .. " " .. t("gears_short") or ""), subcolor = ok and col.white or col.red, icon = "i_anvil", size = 34, on = function() app.send("upgrade", { slot, sel }) end })
	end
end

-- ================================================================= НАВЫКИ
local ATTR_ICON = { str = "i_str", agi = "i_dodge", vit = "i_heart", sta = "i_bolt" }
function M.skills()
	top(t("m_skills"))
	local x0, x1, y1, y0 = side()
	local d = P.data
	local st = P.stats()
	K.text((x0 + x1) / 2, y1 - 54, d.points > 0 and t("points_n", d.points) or t("points_none"), 38, d.points > 0 and col.gold or col.dim, { w = x1 - x0 - 80 })
	for i, a in ipairs(stats.ATTRS) do
		local y = y1 - 172 - (i - 1) * 142
		local v = d.attrs[a]
		K.box((x0 + x1) / 2, y, x1 - x0 - 56, 130, "card")
		K.icon(x0 + 92, y, 84, ATTR_ICON[a], col.gold)
		K.text(x0 + 152, y + 30, t("at_" .. a), 38, col.text, { pivot = "w", w = 330 })
		K.text(x0 + 152, y - 12, t("at_" .. a .. "_d"), 25, col.dim, { pivot = "w", w = 440 + more(x0, x1) })
		K.bar(x0 + 148, y - 42, 440 + more(x0, x1), 14, col.gold).set(v / stats.ATTR_MAX)
		K.text(x1 - 218, y, v, 50, col.text)
		local can = d.points > 0 and v < stats.ATTR_MAX
		K.button({ id = "add_" .. a, x = x1 - 106, y = y, w = 118, h = 100, kind = can and "main" or "steel", off = not can, text = "+", size = 64, on = function() if P.spend_point(a) then app.send("sound", "level") end redraw() end })
	end
	local y = y0 + 196
	K.box((x0 + x1) / 2, y - 62, x1 - x0 - 56, 204, "panel_dark")
	local list = { { "s_hp2", st.hp }, { "s_stamina", st.stamina }, { "s_dmg", st.dmg }, { "s_armor", st.armor }, { "s_run", st.speed * 10 }, { "s_weight", st.weight } }
	for i, s in ipairs(list) do
		local cx = x0 + 70 + ((i - 1) % 3) * (x1 - x0 - 90) / 3
		local cy = y - 14 - math.floor((i - 1) / 3) * 92
		K.text(cx, cy + 12, t(s[1]), 26, col.dim, { pivot = "w", w = (x1 - x0) / 3 - 60 })
		K.text(cx, cy - 26, math.floor(s[2] + 0.5), 42, col.text, { pivot = "w" })
	end
end

-- ================================================================== ОТРЯД
function M.squad()
	top(t("m_squad"))
	local x0, x1, y1, y0 = side(nil, true)
	local d = P.data
	K.text(x0 + 44, y1 - 50, t("squad_n", #d.squad, db.SQUAD_MAX), 36, col.gold, { pivot = "w", w = 520 })
	local h = (y1 - y0 - 110) / #db.mercs
	for i, m in ipairs(db.mercs) do
		local y = y1 - 88 - (i - 0.5) * h
		local own = d.mercs[m.id]
		local inq = P.in_squad(m.id)
		K.box((x0 + x1) / 2, y, x1 - x0 - 48, h - 10, inq and "card_on" or M.merc == i and "card" or "panel_dark")
		K.button({ id = "see_" .. m.id, x = (x0 + x1) / 2 - 130, y = y, w = x1 - x0 - 320, h = h - 12, kind = "none", on = function() M.merc = i app.send("see_merc", m.id) redraw() end })
		local cls = db.classes[m.class]
		K.icon(x0 + 90, y, 84, cls.ranged and "i_bow" or cls.shields and "i_block" or m.class == "brute" and "i_str" or "i_attack", own and col.gold or col.dim)
		K.text(x0 + 154, y + 30, t("n_" .. m.id), 38, col.text, { pivot = "w", w = 380 })
		if own then
			K.text(x0 + 154, y - 10, t("c_" .. m.class) .. " · " .. t("level_n", own.level), 26, col.dim, { pivot = "w", w = 380 })
			K.bar(x0 + 150, y - 42, 300, 12, col.gold).set(own.level >= db.MERC_LEVEL_MAX and 1 or own.xp / P.merc_xp_to_next(own.level))
			K.button({ id = "sq_" .. m.id, x = x1 - 160, y = y, w = 240, h = 92, kind = inq and "steel" or "main", text = t(inq and "sq_out" or "sq_in"), size = 32, on = function()
				if not P.toggle_squad(m.id) then app.note(t("squad_full"), "i_squad") end
				redraw()
			end })
		else
			K.text(x0 + 154, y - 14, t("md_" .. m.id), 26, col.dim, { pivot = "w", w = 400 + more(x0, x1), wrap = true, h = 60 })
			if m.tier > P.tier() then K.button({ x = x1 - 160, y = y, w = 240, h = 92, off = true, text = t("arena_n", m.tier), icon = "i_lock", size = 30 })
			else
				local ok = d.scrap >= m.price and d.gears >= (m.gears or 0)
				K.button({ id = "hire_" .. m.id, x = x1 - 160, y = y, w = 240, h = 96, kind = "main", off = not ok, text = num(m.price), icon = "cur_scrap", icolor = col.white, sub = (m.gears or 0) > 0 and "+ " .. m.gears .. " " .. t("gears_short") or t("hire"), subcolor = col.white, size = 36, on = function() app.send("hire", m.id) end })
			end
		end
	end
end

-- ============================================================== ВНЕШНОСТЬ
local LOOK_ICON = { face = "i_face", hair = "i_hair", beard = "i_beard" }
function M.looks()
	top(t("m_looks"))
	local x0, x1, y1, y0 = side(780)
	local L = P.data.look
	local cx = (x0 + x1) / 2
	local function set(k, v) L[k] = v P.save() app.send("dress", true) redraw() end
	for i, k in ipairs({ "face", "hair", "beard" }) do
		local y = y1 - 82 - (i - 1) * 124
		local list, at = items.look[k], 1
		for j, v in ipairs(list) do if v == L[k] then at = j end end
		K.box(cx, y, x1 - x0 - 48, 112, "card")
		K.icon(x0 + 82, y, 64, LOOK_ICON[k], col.gold)
		K.text(x0 + 130, y, t("l_" .. k), 32, col.dim, { pivot = "w", w = 150 })
		K.button({ id = k .. "_prev", x = x0 + 336, y = y, w = 92, h = 90, text = "<", size = 46, on = function() set(k, list[(at - 2) % #list + 1]) end })
		K.text((x0 + 336 + x1 - 90) / 2, y, t(k .. "_" .. L[k]), 34, col.text, { w = x1 - x0 - 550 })
		K.button({ id = k .. "_next", x = x1 - 90, y = y, w = 92, h = 90, text = ">", size = 46, on = function() set(k, list[at % #list + 1]) end })
	end
	for i, k in ipairs({ "skin", "hair_color", "cloth", "accent" }) do
		local y = y1 - 464 - (i - 1) * 126
		local list = items.look[k]
		K.text(x0 + 44, y + 44, t("l_" .. k), 28, col.dim, { pivot = "w", w = 500 })
		local step = math.min(V.tall() and 98 or 82, (x1 - x0 - 70) / #list)
		for j, c in ipairs(list) do
			local bx = x0 + 44 + (j - 0.5) * step
			if L[k] == j then K.box(bx, y - 12, step - 2, 76, "round", col.gold) end
			K.box(bx, y - 12, step - 12, 66, "round", hex("120c08"))
			K.box(bx, y - 12, step - 20, 58, "round", hex(c))
			K.button({ id = k .. "_" .. j, x = bx, y = y - 12, w = step - 4, h = 80, kind = "none", on = function() set(k, j) end })
		end
	end
end

-- ============================================================= КАРТА БОЁВ
function M.career()
	top(t("m_map"))
	local d = P.data
	local x0, x1, y1, y0 = side(1010, true)
	local ai = M.map or math.min(3, math.floor(d.career / 8) + 1)
	local tw = (x1 - x0 - 56) / 3
	for i, a in ipairs(career.arenas) do
		local open = d.career >= a.fame
		local bx = x0 + 28 + (i - 0.5) * tw
		K.box(bx, y1 - 64, tw - 10, 92, i == ai and "card_on" or "card")
		K.button({ id = "arena_" .. i, x = bx, y = y1 - 64, w = tw - 10, h = 92, kind = "none", text = t("a_" .. a.id), icon = not open and "i_lock" or nil, size = 32, tcolor = i == ai and col.gold or open and col.text or col.dim, on = function() M.map = i redraw() end })
	end
	local arena = career.arenas[ai]
	local h = (y1 - y0 - 140) / 8
	for i, f in ipairs(arena.fights) do
		local n = (ai - 1) * 8 + i
		local y = y1 - 122 - (i - 0.5) * h
		local won, cur = n <= d.career, n == d.career + 1
		K.box((x0 + x1) / 2, y, x1 - x0 - 48, h - 8, cur and "card_on" or won and "card" or "panel_dark")
		K.icon(x0 + 74, y, h * 0.62, won and "i_check" or cur and KIND[f.kind] or "i_lock", won and col.green or cur and col.gold or hex("7a6d5e"))
		K.text(x0 + 124, y + h * 0.18, t("fight_n", n) .. " · " .. t("kind_" .. f.kind) .. (f.allies and " · " .. t("with_squad", f.allies) or ""), 24, col.dim, { pivot = "w", w = 540 + more(x0, x1, 1010) })
		K.text(x0 + 124, y - h * 0.18, (won or cur) and foes_text(f) or "?", 30, (won or cur) and col.text or col.dim, { pivot = "w", w = 540 + more(x0, x1, 1010) })
		if won or cur then
			K.icon(x1 - 330, y, 36, "cur_scrap", col.white)
			K.text(x1 - 306, y, num(won and f.scrap * career.REPLAY or f.scrap), 30, col.gold, { pivot = "w" })
			K.button({ id = "go_" .. n, x = x1 - 124, y = y, w = 180, h = h - 16, kind = cur and "main" or "steel", text = t(won and "again" or "to_fight"), size = 28, on = function() app.send("fight", { mode = "career", fight = n, replay = won or nil }) end })
		end
	end
end

-- ================================================ ТУРНИР, ПОБОИЩЕ, ОРДА
local function mode_page(id, mode, icon, build)
	top(t("m_" .. id))
	local d = P.data
	local x0, x1, y1, y0 = side(780)
	local cx = (x0 + x1) / 2
	local best = math.min(3, math.floor(d.career / 8) + 1)
	local ai = math.min(M.arena[id] or best, best)
	K.icon(cx, y1 - 86, 124, icon, col.gold)
	K.text(cx, y1 - 160, t("d_" .. id), 33, col.text, { pivot = "n", w = x1 - x0 - 80, wrap = true, h = 156 })
	-- где биться
	local y = y1 - 386
	K.box(cx, y, x1 - x0 - 56, 104, "card")
	K.text(cx, y + 16, t("a_" .. career.arenas[ai].id), 38, col.gold, { w = 420 })
	K.text(cx, y - 26, t("arena_n", ai), 25, col.dim)
	K.button({ id = "ar_prev", x = x0 + 88, y = y, w = 92, h = 88, text = "<", size = 44, off = ai <= 1, on = function() M.arena[id] = ai - 1 redraw() end })
	K.button({ id = "ar_next", x = x1 - 88, y = y, w = 92, h = 88, text = ">", size = 44, off = ai >= best, on = function() M.arena[id] = ai + 1 redraw() end })
	local req = { mode = mode, arena = ai }
	build(x0, x1, y - 60, y0, ai, req)
	K.button({ id = "fight", x = cx, y = y0 + 92, w = x1 - x0 - 90, h = 130, kind = "main", text = t("to_fight"), icon = "i_fight", size = 60, on = function() app.send("fight", req) end })
end

local function line(x0, x1, y, name, val, icon, c)
	K.text(x0 + 60, y, name, 31, col.dim, { pivot = "w", w = 400 })
	K.text(x1 - 60, y, val, 34, c or col.text, { pivot = "e" })
	if icon then K.icon(x1 - 60 - K.text_w(val, 34) - 28, y, 38, icon, col.white) end
end

function M.cup()
	local T_ = career.tournament
	mode_page("cup", "tournament", "i_trophy", function(x0, x1, y, y0, ai, req)
		line(x0, x1, y - 36, t("prize"), num(T_.scrap[ai]), "cur_scrap", col.gold)
		line(x0, x1, y - 84, t("gears"), num(T_.gears[ai]), "cur_gears", col.blue)
		K.text(x0 + 60, y - 150, t("bet", T_.odds), 31, col.dim, { pivot = "w", w = 560 })
		local n = #T_.bets
		local bw = (x1 - x0 - 90) / n
		for i, b in ipairs(T_.bets) do
			local bx = x0 + 45 + (i - 0.5) * bw
			local ok = P.data.scrap >= b
			local on = M.bet == i and ok
			K.box(bx, y - 212, bw - 12, 82, on and "card_on" or "card")
			K.button({ id = "bet_" .. i, x = bx, y = y - 212, w = bw - 12, h = 82, kind = "none", text = b == 0 and t("no_bet") or num(b), size = 32, tcolor = on and col.gold or ok and col.text or col.dim, on = function() if ok then M.bet = i redraw() end end })
		end
		req.bet = P.data.scrap >= T_.bets[M.bet] and T_.bets[M.bet] or 0
		K.text((x0 + x1) / 2, y - 284, t("cups_n", P.data.cups), 27, col.dim)
	end)
end
function M.brawl()
	local B = career.brawl
	mode_page("brawl", "brawl", "i_fist", function(x0, x1, y, y0, ai)
		line(x0, x1, y - 40, t("per_kill"), num(B.per_kill[ai]), "cur_scrap", col.gold)
		line(x0, x1, y - 96, t("last_standing"), num(B.win[ai]), "cur_scrap", col.gold)
		line(x0, x1, y - 152, t("fighters"), tostring(B.total + 1))
		line(x0, x1, y - 208, t("brawls_won"), tostring(P.data.brawls))
	end)
end
function M.horde()
	local H = career.horde
	mode_page("horde", "horde", "i_horde", function(x0, x1, y, y0, ai)
		line(x0, x1, y - 40, t("per_wave"), num(H.per_wave[ai]), "cur_scrap", col.gold)
		line(x0, x1, y - 96, t("record"), P.data.horde_best > 0 and t("wave_n", P.data.horde_best) or "–")
		if app.board then K.button({ id = "board", x = (x0 + x1) / 2, y = y - 190, w = 420, h = 88, text = t("board"), icon = "i_crown", size = 34, on = function() app.send("board") end }) end
	end)
end

function M.build(page)
	K.open("camp")
	;(M[page] or M.home)()
end

return M
