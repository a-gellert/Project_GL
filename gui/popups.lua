-- Окна поверх экрана: настройки, пауза, второе дыхание, награда за вход, итог боя.
local K = require("gui.kit")
local V = require("modules.ui.view")
local app = require("modules.app")
local P = require("modules.meta.profile")
local i18n = require("modules.platform.i18n")
local career = require("data.career_db")
local gifts = require("modules.meta.gifts")
local stats = require("modules.battle.stats")
local t, num, col, hex = i18n.t, i18n.num, K.C, K.hex

local M = {}

local function frame(w, h, title)
	local g = K.open("popup")
	g.modal = true
	K.fade_in(K.box(V.w / 2, V.h / 2, V.w + 8, V.h + 8, "white", hex("080504", 0.72)), 0.15)
	local cx, cy = V.w / 2, V.h / 2
	K.box(cx, cy, w, h, "panel")
	K.box(cx, cy + h / 2 - 15, w - 56, 12, "hazard", nil, { a = 0.9 })
	if title then K.text(cx, cy + h / 2 - 72, title, 56, col.gold, { w = w - 160 }) end
	return cx, cy
end

local function close_button(cx, cy, w, h) K.button({ id = "close", x = cx + w / 2 - 58, y = cy + h / 2 - 66, w = 82, h = 80, text = "×", size = 60, on = function() app.send("popup") end }) end

local function toggles(cx, y, w)
	local s = P.data.settings
	local list = { { "sound", "i_sound" }, { "music", "i_music" }, { "assist", "i_target" }, { "shake", "i_vibro" }, { "shadow", "i_shadow" } }
	if app.touch then list[3] = { "left", "i_lefty" } end
	for i, o in ipairs(list) do
		local bx = cx + ((i - 1) % 2 - 0.5) * (w / 2)
		local by = y - math.floor((i - 1) / 2) * 112
		local wide = i == #list and i % 2 == 1
		if wide then bx = cx end
		local on = s[o[1]] and true or false
		K.button({ id = "set_" .. o[1], x = bx, y = by, w = wide and w - 16 or w / 2 - 16, h = 100, kind = on and "green" or "steel", text = t("set_" .. o[1]), icon = o[2], sub = t(on and "on" or "off"), subcolor = on and col.white or col.dim, left = true, size = 32, on = function() app.send("setting", o[1]) end })
	end
	local by = y - 336
	K.text(cx - w / 2 + 14, by, t("set_sens"), 32, col.text, { pivot = "w", w = w * 0.42 })
	K.button({ id = "sens_less", x = cx + w * 0.08, y = by, w = 92, h = 84, text = "–", size = 48, off = s.sens <= 0.45, on = function() app.send("sens", -0.2) end })
	K.text(cx + w * 0.24, by, math.floor(s.sens * 100 + 0.5) .. "%", 38, col.gold)
	K.button({ id = "sens_more", x = cx + w * 0.40, y = by, w = 92, h = 84, text = "+", size = 48, off = s.sens >= 2.35, on = function() app.send("sens", 0.2) end })
end

local LANG_NAME = { ru = "Русский", en = "English", tr = "Türkçe", es = "Español", pt = "Português", de = "Deutsch", }

function M.settings()
	local w, h = 860, 872
	local cx, cy = frame(w, h, t("settings"))
	close_button(cx, cy, w, h)
	toggles(cx, cy + 256, w - 90)
	local by = cy - 188
	local langs = {}
	for _, c in ipairs(i18n.LANGS) do if i18n.packs[c] then langs[#langs + 1] = c end end
	local at = 1
	for i, c in ipairs(langs) do if c == i18n.lang then at = i end end
	K.text(cx - w / 2 + 60, by, t("language"), 32, col.text, { pivot = "w", w = w * 0.36 })
	K.button({ id = "lang", x = cx + w * 0.20, y = by, w = 380, h = 84, text = LANG_NAME[i18n.lang] or i18n.lang, size = 34, on = function() app.send("lang", langs[at % #langs + 1]) end })
	K.text(cx, cy - 306, t("credits"), 21, col.dim, { w = w - 90, wrap = true, h = 130 })
end

function M.pause()
	local w, h = 860, 912
	local cx, cy = frame(w, h, t("pause"))
	toggles(cx, cy + 282, w - 90)
	K.button({ id = "resume", x = cx, y = cy - 192, w = w - 96, h = 124, kind = "main", text = t("resume"), icon = "i_play", size = 54, on = function() app.send("resume") end })
	K.button({ id = "give_up", x = cx, y = cy - 340, w = w - 96, h = 100, kind = "red", text = t("give_up"), icon = "i_exit", size = 38, on = function() app.send("give_up") end })
end

function M.revive()
	local w, h = 800, 560
	local cx, cy = frame(w, h, t("revive_t"))
	K.icon(cx, cy + 74, 150, "i_heart", col.red)
	K.text(cx, cy - 40, t("revive_d"), 34, col.text, { w = w - 120, wrap = true, h = 90 })
	K.button({ id = "revive", x = cx, y = cy - 142, w = w - 110, h = 124, kind = "green", text = t("revive_b"), icon = "i_ad", size = 46, on = function() app.send("revive") end })
	K.button({ id = "no_revive", x = cx, y = cy - 238, w = 340, h = 66, kind = "none", text = t("no_thanks"), size = 30, tcolor = col.dim, on = function() app.send("no_revive") end })
end

function M.gift()
	local w, h = 1180, 660
	local cx, cy = frame(w, h, t("gift_t"))
	close_button(cx, cy, w, h)
	local day = gifts.day_index(P.data)
	local step = (w - 90) / 7
	for i = 1, 7 do
		local g = gifts.list[i]
		local x = cx - w / 2 + 45 + (i - 0.5) * step
		local on = i == day
		K.box(x, cy + 34, step - 12, 290, on and "card_on" or i < day and "panel_dark" or "card")
		K.text(x, cy + 144, t("day_n", i), 29, on and col.gold or col.dim, { w = step - 24 })
		local a = i < day and 0.4 or 1
		if g.scrap then K.icon(x, cy + (g.gears and 66 or 34), g.gears and 64 or 90, "cur_scrap", col.white, { a = a }) K.text(x, cy + (g.gears and 22 or -38), num(gifts.scale(g.scrap, P.tier())), 32, col.gold, { a = a }) end
		if g.gears then K.icon(x, cy + (g.scrap and -34 or 34), g.scrap and 58 or 90, "cur_gears", col.white, { a = a }) K.text(x, cy + (g.scrap and -78 or -38), "+" .. g.gears, 32, col.blue, { a = a }) end
		if i < day then K.icon(x, cy + 20, 76, "i_check", col.green, { top = true }) end
	end
	if app.ads then
		K.button({ id = "gift_x2", x = cx - 230, y = cy - 226, w = 430, h = 118, kind = "green", text = t("take_x2"), icon = "i_ad", size = 40, on = function() app.send("gift", 2) end })
		K.button({ id = "gift_take", x = cx + 230, y = cy - 226, w = 430, h = 118, kind = "main", text = t("take"), size = 44, on = function() app.send("gift", 1) end })
	else K.button({ id = "gift_take", x = cx, y = cy - 226, w = 520, h = 118, kind = "main", text = t("take"), size = 48, on = function() app.send("gift", 1) end }) end
end

function M.board()
	local b = app.board_data or { state = "wait" }
	local w, h = 900, 960
	local cx, cy = frame(w, h, t("board_t"))
	close_button(cx, cy, w, h)
	if b.state ~= "ok" then K.text(cx, cy + 60, t("board_" .. b.state), 36, col.dim, { w = w - 160, wrap = true })
	else
		-- десять строк; своя видна, даже если она ниже
		local list, mine = {}, nil
		for i, r in ipairs(b.rows) do
			r.place = r.rank or i
			if i <= 9 or r.me and #list < 10 then list[#list + 1] = r end
			if r.me then mine = r end
		end
		if #list == 9 and b.rows[10] and not (mine and mine == list[10]) then list[10] = b.rows[10] end
		for i, r in ipairs(list) do
			local y = cy + 316 - (i - 1) * 66
			K.box(cx, y, w - 90, 60, r.me and "card_on" or "card")
			K.text(cx - w / 2 + 96, y, r.place, 32, r.place <= 3 and col.gold or col.dim, { w = 80 })
			K.text(cx - w / 2 + 156, y, r.name ~= "" and r.name or t(r.me and "board_me" or "board_anon"), 32, r.me and col.gold or col.text, { pivot = "w", w = 440 })
			K.text(cx + w / 2 - 76, y, t("wave_n", r.score), 32, col.text, { pivot = "e", w = 200 })
		end
	end
	if b.guest then
		K.text(cx, cy - 344, t("board_sign"), 28, col.dim, { w = w - 380, wrap = true, h = 90 })
		K.button({ id = "sign_in", x = cx, y = cy - 424, w = 360, h = 84, kind = "main", text = t("sign_in"), size = 36, on = function() app.send("sign_in") end })
	end
end

-- ============================================================= ИТОГ БОЯ
function M.result()
	local r = app.result
	local g = K.open("result")
	g.modal = true
	K.fade_in(K.box(V.w / 2, V.h / 2, V.w + 8, V.h + 8, "white", hex("080504", 0.55)), 0.3)
	local cx, cy = V.w / 2, V.h / 2 - 30
	local w, h = 1040, 700
	K.box(cx, cy, w, h, "panel")
	K.box(cx, cy + h / 2 - 15, w - 56, 12, "hazard", nil, { a = 0.9 })
	local rib = K.box(cx, cy + h / 2 + 34, 900, 120, "ribbon", r.won and hex("b8480f") or hex("4a3f38"))
	local head = K.text(cx, cy + h / 2 + 36, t(r.title), 88, r.won and col.gold or col.text, { w = 820 })
	K.pop(head, 1.8, 0.3)
	if r.sub then K.text(cx, cy + h / 2 - 64, r.sub, 36, col.text, { w = w - 120 }) end
	-- награда
	local y = cy + 160
	local list = { { "cur_scrap", r.scrap, col.gold, "scrap" }, { nil, r.xp, col.blue, "xp" } }
	if r.gears > 0 then list[3] = { "cur_gears", r.gears, col.blue, "gears" } end
	local step = math.min(300, (w - 100) / #list)
	for i, e in ipairs(list) do
		local x = cx + (i - (#list + 1) / 2) * step
		K.box(x, y, step - 18, 170, "card")
		if e[1] then K.icon(x, y + 28, 84, e[1], col.white) else K.icon(x, y + 28, 84, "i_star", col.blue) end
		local n = K.text(x, y - 50, "+" .. num(e[2]), 46, e[3], { w = step - 40 })
		K.pop(n, 0.3, 0.3, 0.15 + i * 0.12)
	end
	-- опыт и уровень
	local d = P.data
	K.text(cx - w / 2 + 60, cy + 30, t("level_n", d.level), 34, col.text, { pivot = "w" })
	local xb = K.bar(cx - w / 2 + 240, cy + 30, w - 330, 22, col.gold)
	xb.set(d.level >= stats.LEVEL_MAX and 1 or d.xp / stats.xp_to_next(d.level))
	if r.levels > 0 then
		local n = K.text(cx, cy - 20, t("level_up", r.levels * stats.POINTS_PER_LEVEL), 36, col.green, { w = w - 100 })
		K.pop(n, 0.4, 0.4, 0.5)
	end
	-- как бился
	local facts = {}
	facts[#facts + 1] = t("f_kills", r.kills)
	if r.best > 0 then facts[#facts + 1] = t("f_best", math.floor(r.best + 0.5)) end
	if r.parry > 0 then facts[#facts + 1] = t("f_parry", r.parry) end
	if r.spiked > 0 then facts[#facts + 1] = t("f_spiked", r.spiked) end
	if r.crowd > 0 then facts[#facts + 1] = t("f_crowd", num(r.crowd)) end
	K.text(cx, cy - 78, table.concat(facts, "   ·   "), 30, col.dim, { w = w - 90 })
	if r.tip and not r.won then K.text(cx, cy - 128, t(r.tip), 30, col.text, { w = w - 110, wrap = true, h = 74 })
	elseif r.unlock then K.pop(K.text(cx, cy - 128, r.unlock, 34, col.gold, { w = w - 100 }), 0.5, 0.35, 0.7) end
	-- дальше
	local by = cy - h / 2 + 100
	local x2 = app.ads and not r.doubled and r.extra > 0
	if x2 then
		K.button({ id = "x2", x = cx - 235, y = by, w = 440, h = 126, kind = "green", text = t("x2"), icon = "i_ad", sub = "+" .. num(r.extra), subcolor = col.white, size = 42, on = function() app.send("double") end })
		K.button({ id = "next", x = cx + 235, y = by, w = 440, h = 126, kind = "main", text = t(r.won and "next" or "to_camp"), size = 46, on = function() app.send("leave") end })
	else K.button({ id = "next", x = cx, y = by, w = 560, h = 126, kind = "main", text = t(r.won and "next" or "to_camp"), size = 50, on = function() app.send("leave") end }) end
end

--- Подсказка сверху на пару секунд.
function M.toast(o)
	local g = K.open("toast")
	g.passive = true
	local w = math.min(V.w - 200, K.text_w(o.text, 36) + 150)
	local y = V.h - 170
	K.box(V.w / 2, y, w, 92, "panel_dark", nil, { a = 0.96 })
	if o.icon then K.icon(V.w / 2 - w / 2 + 56, y, 54, o.icon, col.gold) end
	K.text(V.w / 2 - w / 2 + (o.icon and 98 or 40), y, o.text, 36, col.text, { pivot = "w", w = w - (o.icon and 130 or 80) })
	K.slide(g.node, 0, 60, 0.2)
end

local BAN = { win = "ffc845", bad = "ff7355", info = "f8ecd6", gift = "b5e35c" }
function M.banner(b)
	local g = K.open("banner")
	g.passive = true
	local y = V.h * 0.66
	K.fade_in(K.box(V.w / 2, y, 1100, b.sub and 190 or 130, "ribbon", hex("0b0807", 0.66)), 0.12)
	K.pop(K.text(V.w / 2, y + (b.sub and 26 or 0), b.text, 92, hex(BAN[b.kind] or BAN.info), { w = 1000 }), 1.9, 0.25)
	if b.sub then K.fade_in(K.text(V.w / 2, y - 54, b.sub, 40, col.text, { w = 960 }), 0.25, 0.12) end
end

function M.portrait()
	local g = K.open("gate")
	g.modal = true
	K.box(V.w / 2, V.h / 2, V.w * 3, V.h * 3, "white", hex("17110d", 1))
	local s = V.w / 1440
	K.box(V.w / 2, V.h / 2 + 330 * s, 760, 300, "logo")
	local n = K.box(V.w / 2, V.h / 2 - 20, 300, 300, "i_vibro", col.gold)
	gui.animate(n, "euler.z", 90, gui.EASING_INOUTBACK, 1.1, 0.5, nil, gui.PLAYBACK_LOOP_PINGPONG)
	K.text(V.w / 2, V.h / 2 - 330 * s, t("rotate"), 84, col.text, { w = V.w - 160 })
end

return M
