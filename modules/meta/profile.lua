-- Всё, что игрок накопил: сохранение на устройстве и в облаке площадки.
local items = require("data.items_db")
local db = require("data.fighters_db")
local career = require("data.career_db")
local stats = require("modules.battle.stats")

local M = {}
local VERSION = 2
local FILE = "ludus"
local storage -- площадка; ставит game.script, в тестах — nil

function M.defaults()
	return {
		version = VERSION, saves = 0,
		level = 1, xp = 0, points = 0, attrs = { str = 0, agi = 0, vit = 0, sta = 0 },
		scrap = 150, gears = 0,
		gear = { weapon = "pipe", shield = "", ranged = "javelin", helm = "", torso = "rags", arms = "", legs = "loin", boots = "", back = "" },
		owned = { ["weapon:pipe"] = true, ["ranged:javelin"] = true, ["torso:rags"] = true, ["legs:loin"] = true },
		up = {}, seen = {},
		look = { face = "angry", hair = "mohawk", beard = "none", skin = 2, hair_color = 5, cloth = 1, accent = 1 },
		career = 0,             -- сколько боёв карьеры пройдено подряд
		mercs = {}, squad = {}, -- наёмники: { [id] = { level, xp } }, кто идёт в бой
		cups = 0, brawls = 0, horde_best = 0, fights = 0, wins = 0, kills = 0, spiked = 0, parries = 0, losses_row = 0,
		tips = {}, gifts = { day = 0, streak = 0 },
		settings = { sound = true, music = true, assist = true, left = false, sens = 1, shake = true, shadow = true },
	}
end

M.data = M.defaults()

local function merge(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" and type(dst[k]) == "table" then merge(dst[k], v)
		elseif dst[k] == nil or type(dst[k]) == type(v) then dst[k] = v end
	end
	return dst
end

--- Сохранение из файла или облака: чего нет — берётся из значений по умолчанию, чужое и битое отбрасывается.
function M.sane(raw)
	if type(raw) ~= "table" or raw.version ~= VERSION then return nil end
	local d = merge(M.defaults(), raw)
	for _, s in ipairs(items.slots) do
		local id = d.gear[s.id]
		if not items.get(s.id, id) or not d.owned[items.key(s.id, id)] then
			d.gear[s.id] = s.id == "weapon" and "pipe" or s.id == "legs" and "loin" or ""
		end
	end
	d.career = math.max(0, math.min(career.FIGHTS, math.floor(d.career)))
	for k, v in pairs(d.up) do d.up[k] = math.max(0, math.min(items.UPGRADE_MAX, math.floor(tonumber(v) or 0))) end
	return d
end

local function path() return sys.get_save_file("scrap_pit", FILE) end

function M.load()
	local ok, raw = pcall(function() return sys.load(path()) end)
	M.data = ok and M.sane(raw) or M.defaults()
	return M.data
end

-- Какое сохранение дальше: сначала карьера, потом число боёв, при равенстве — более свежее.
local function ahead(a, b)
	if a.career ~= b.career then return a.career > b.career end
	if a.fights ~= b.fights then return a.fights > b.fights end
	return a.saves > b.saves
end

--- Облако: берём то сохранение, в котором больше сделано. Вызывать при запуске и после входа в аккаунт:
--- пока облако не прочитано, в него ничего не пишется.
function M.sync(platform, done)
	storage = platform
	M.cloud_ok = false
	platform.load_cloud(FILE, function(text, status)
		local changed = false
		if status == "ok" then
			local ok, raw = pcall(function() return type(text) == "string" and json.decode(text) or text end)
			local cloud = ok and M.sane(raw)
			if cloud and ahead(cloud, M.data) then M.data, changed = cloud, true end
		end
		M.cloud_ok = status == "ok" or status == "empty" -- не прочитали — не затираем
		if done then done(changed) end
	end)
end

function M.save()
	M.data.saves = M.data.saves + 1
	if not sys then return end
	pcall(function() sys.save(path(), M.data) end)
	if storage and M.cloud_ok then storage.save_cloud(FILE, json.encode(M.data)) end
end

function M.reset()
	local keep = M.data.settings
	local saves = M.data.saves
	M.data = M.defaults()
	M.data.settings, M.data.saves = keep, saves
	M.save()
end

-- ================================================================ ВЕЩИ
function M.owns(slot, id) return M.data.owned[items.key(slot, id)] == true end
function M.level_of(slot, id) return M.data.up[items.key(slot, id)] or 0 end

--- С какого уровня арены доступна вещь: старшие открываются с победой над хозяином предыдущей арены.
function M.tier() return math.min(3, math.floor(M.data.career / 8) + 1) end

function M.can_buy(slot, id)
	local it = items.get(slot, id)
	if not it or M.owns(slot, id) then return false, "owned" end
	if it.tier > M.tier() then return false, "tier" end
	if M.data.scrap < it.price then return false, "scrap" end
	if M.data.gears < (it.gears or 0) then return false, "gears" end
	return true
end

function M.buy(slot, id)
	local ok, why = M.can_buy(slot, id)
	if not ok then return false, why end
	local it = items.get(slot, id)
	M.data.scrap, M.data.gears = M.data.scrap - it.price, M.data.gears - (it.gears or 0)
	M.data.owned[items.key(slot, id)] = true
	M.equip(slot, id)
	M.save()
	return true
end

--- Надеть. Двуручное и парное убирает щит за спину сделки: щит остаётся купленным, но не надет.
function M.equip(slot, id)
	local g = M.data.gear
	if id ~= "" and not M.owns(slot, id) then return false end
	if id == "" and (slot == "weapon" or slot == "legs") then return false end
	if slot == "shield" and id ~= "" and not items.can_hold_shield(g.weapon) then
		-- щит просит одноручное: берём лучшее из своего
		local best
		for _, w in ipairs(items.weapon_order) do
			if M.owns("weapon", w) and items.can_hold_shield(w) and (not best or items.weapons[w].price > items.weapons[best].price) then best = w end
		end
		g.weapon = best or "pipe"
	end
	g[slot] = id
	if slot == "weapon" and not items.can_hold_shield(id) then g.shield_was, g.shield = g.shield ~= "" and g.shield or g.shield_was, ""
	elseif slot == "weapon" and g.shield == "" and g.shield_was and M.owns("shield", g.shield_was) then g.shield = g.shield_was end
	return true
end

function M.upgrade(slot, id)
	local lvl = M.level_of(slot, id)
	if not M.owns(slot, id) or lvl >= items.UPGRADE_MAX then return false, "max" end
	local scrap, gears = items.upgrade_cost(items.get(slot, id), lvl)
	if M.data.scrap < scrap then return false, "scrap" end
	if M.data.gears < gears then return false, "gears" end
	M.data.scrap, M.data.gears = M.data.scrap - scrap, M.data.gears - gears
	M.data.up[items.key(slot, id)] = lvl + 1
	M.save()
	return true
end

-- ================================================================ НАВЫКИ
function M.add_xp(n)
	local d, up = M.data, 0
	d.xp = d.xp + n
	while d.level < stats.LEVEL_MAX and d.xp >= stats.xp_to_next(d.level) do
		d.xp = d.xp - stats.xp_to_next(d.level)
		d.level, up = d.level + 1, up + 1
		d.points = d.points + stats.POINTS_PER_LEVEL
	end
	return up
end

function M.spend_point(attr)
	local d = M.data
	if d.points <= 0 or d.attrs[attr] >= stats.ATTR_MAX then return false end
	d.points, d.attrs[attr] = d.points - 1, d.attrs[attr] + 1
	M.save()
	return true
end

--- Цифры бойца игрока; gear — примерить другое снаряжение.
function M.stats(gear) return stats.build(gear or M.data.gear, M.data.attrs, M.data.up) end

-- ============================================================== НАЁМНИКИ
function M.merc_def(id)
	for _, m in ipairs(db.mercs) do if m.id == id then return m end end
end

function M.hire(id)
	local m, d = M.merc_def(id), M.data
	if not m or d.mercs[id] then return false, "owned" end
	if m.tier > M.tier() then return false, "tier" end
	if d.scrap < m.price then return false, "scrap" end
	if d.gears < (m.gears or 0) then return false, "gears" end
	d.scrap, d.gears = d.scrap - m.price, d.gears - (m.gears or 0)
	d.mercs[id] = { level = 1, xp = 0 }
	if #d.squad < db.SQUAD_MAX then d.squad[#d.squad + 1] = id end
	M.save()
	return true
end

function M.in_squad(id)
	for i, v in ipairs(M.data.squad) do if v == id then return i end end
end

function M.toggle_squad(id)
	local d, i = M.data, M.in_squad(id)
	if i then table.remove(d.squad, i)
	elseif d.mercs[id] and #d.squad < db.SQUAD_MAX then d.squad[#d.squad + 1] = id
	else return false end
	M.save()
	return true
end

function M.merc_xp_to_next(level) return 40 + level * 35 end

function M.merc_gain(id, xp)
	local m = M.data.mercs[id]
	if not m or m.level >= db.MERC_LEVEL_MAX then return 0 end
	local up = 0
	m.xp = m.xp + xp
	while m.level < db.MERC_LEVEL_MAX and m.xp >= M.merc_xp_to_next(m.level) do
		m.xp, m.level, up = m.xp - M.merc_xp_to_next(m.level), m.level + 1, up + 1
	end
	return up
end

return M
