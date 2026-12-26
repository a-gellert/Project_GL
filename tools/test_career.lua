-- Проходит карьеру ботом вместо игрока: видно, где стена и хватает ли денег.
--   luajit tools/test_career.lua [умение 0.8…1.3] [сколько прохождений]
package.path = "./?.lua;" .. package.path
math.atan2 = math.atan2 or math.atan
local P = require("modules.meta.profile")
local items = require("data.items_db")
local db = require("data.fighters_db")
local career = require("data.career_db")
local M = require("modules.battle.match")
local C = require("modules.battle.combat")
local AI = require("modules.battle.ai")

local skill, runs = tonumber(arg[1] or "1") or 1, tonumber(arg[2] or "3") or 3
local checks, failed = 0, 0
local function ok(c, name) checks = checks + 1 if not c then failed = failed + 1 print("FAIL " .. name) end end

local function hero()
	local d, squad = P.data, {}
	for i, id in ipairs(d.squad) do squad[i] = { id = id, level = d.mercs[id].level } end
	return { gear = d.gear, attrs = d.attrs, up = d.up, look = d.look, squad = squad, losses_row = d.losses_row }
end

local function play(req, seed, limit)
	local m = M.new(req, hero(), seed)
	local t = 0
	local brain = { aggr = 0.7, guard = 0.55, react = 0.26, mix = 0.5, kick = 0.25, dodge = 0.12 }
	while t < (limit or 240) do
		if m.player and not m.player.ai then AI.init(m.player, brain, skill) end
		M.update(m, 1 / 60)
		M.take_events(m)
		if m.phase == "down" then M.give_up(m) end
		if m.phase == "won" or m.phase == "lost" then return m, t end
		t = t + 1 / 60
	end
	return m, t
end

-- Тратит разумно: сначала самое дешёвое улучшение силы на лом.
local function shop()
	local d = P.data
	while d.points > 0 do
		local a = ({ "str", "vit", "agi", "sta" })[d.level % 4 + 1]
		if not P.spend_point(a) then break end
	end
	for _ = 1, 40 do
		local best, best_v
		for _, s in ipairs(items.slots) do
			local t, order = items.table_of(s.id)
			for _, id in ipairs(order) do
				local it = t[id]
				if P.can_buy(s.id, id) and it.price > 0 then
					local v
					local cur = items.get(s.id, d.gear[s.id])
					if s.id == "weapon" then v = (it.dmg / (it.up + it.swing + it.back) - cur.dmg / (cur.up + cur.swing + cur.back)) * 14 if items.can_hold_shield(id) ~= items.can_hold_shield(d.gear.weapon) then v = v - 60 end
					elseif s.id == "shield" then v = items.can_hold_shield(d.gear.weapon) and (it.hp - (cur and cur.hp or 0)) * 1.1 or 0
					elseif s.id == "ranged" then v = 0
					else v = (it.armor - (cur and cur.armor or 0)) * 14 end
					v = v / it.price
					if v > 0.02 and (not best or v > best_v) then best, best_v = { s.id, id }, v end
				end
			end
		end
		if best then P.buy(best[1], best[2])
		else
			local did
			for _, m in ipairs(db.mercs) do if P.hire(m.id) then did = true end end
			for _, s in ipairs({ "weapon", "torso", "shield", "helm" }) do
				local id = d.gear[s]
				if id ~= "" and P.level_of(s, id) < P.tier() + 1 and P.upgrade(s, id) then did = true end
			end
			if not did then break end
		end
	end
end

local total_try, walls = 0, {}
for run = 1, runs do
	P.data = P.defaults()
	local line, guard, sum_t = {}, 0, 0
	while P.data.career < career.FIGHTS and guard < 260 do
		guard = guard + 1
		shop()
		local n = P.data.career + 1
		local m, t = play({ mode = "career", fight = n }, run * 7717 + guard * 131)
		sum_t = sum_t + t
		ok(m.phase == "won" or m.phase == "lost", "бой " .. n .. " закончился")
		P.data.scrap, P.data.gears = P.data.scrap + m.scrap, P.data.gears + (m.gears or 0)
		P.add_xp(m.xp)
		for _, id in ipairs(P.data.squad) do P.merc_gain(id, 20 * m.tier) end
		walls[n] = walls[n] or { 0, 0, 0 }
		walls[n][1], walls[n][3] = walls[n][1] + 1, walls[n][3] + t
		if m.won then P.data.career, P.data.losses_row = n, 0 walls[n][2] = walls[n][2] + 1 else P.data.losses_row = P.data.losses_row + 1 end
	end
	total_try = total_try + guard
	print(("прохождение %d: боёв %d, пройдено %d, уровень %d, лом %d, шестерни %d, минут боя %.0f, оружие %s, броня %s/%s, отряд %d"):format(run, guard, P.data.career, P.data.level, P.data.scrap, P.data.gears, sum_t / 60, P.data.gear.weapon, P.data.gear.torso, P.data.gear.helm, #P.data.squad))
end
local out = {}
for n = 1, career.FIGHTS do local w = walls[n] if w then out[#out + 1] = ("%d:%.1f(%.0fс)"):format(n, w[1] / math.max(1, w[2]), w[3] / w[1]) end end
print("попыток на победу и длительность: " .. table.concat(out, " "))

for _, req in ipairs({ { mode = "tournament", arena = 1, bet = 100 }, { mode = "tournament", arena = 2 }, { mode = "brawl", arena = 1 }, { mode = "brawl", arena = 3 }, { mode = "horde", arena = 1 }, { mode = "spar", arena = 1 } }) do
	local win, time, scrap = 0, 0, 0
	for s = 1, 6 do
		local m, t = play(req, s * 977, 600)
		ok(m.phase == "won" or m.phase == "lost", req.mode .. " закончился")
		if m.won then win = win + 1 end
		time, scrap = time + t, scrap + m.scrap
	end
	print(("%s, арена %d: побед %d из 6, %.0f с, лом %.0f"):format(req.mode, req.arena, win, time / 6, scrap / 6))
end
print(("%d checks, %d failed"):format(checks, failed))
os.exit(failed == 0 and 0 or 1)
