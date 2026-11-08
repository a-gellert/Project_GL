-- Match mode definitions. Add a mode by registering one table in
-- modules/match_modes.lua; the arena only calls the hooks below.
local arenas_db = require("data.arenas_db")
local weapons_db = require("data.weapons_db")
local i18n = require("modules.i18n")

local M = {}

local function copy(list)
	local out = {}
	for _, v in ipairs(list) do out[#out + 1] = v end
	return out
end

local function tournament_round(ctx, index)
	local r = arenas_db.series[index]
	if not r then return nil end
	local list = {}
	if r.horde then
		for _ = 1, math.max(6, ctx.def.team_size) do list[#list + 1] = "minion" end
	else
		list = copy(r.enemies)
	end
	return list, r.title_key and i18n.t(r.title_key) or r.title
end

local function survival_round(ctx, index)
	local w = arenas_db.survival[index]
	if not w then return nil end
	local list = copy(w)
	-- bigger arenas bring bigger waves
	for _ = 1, math.max(0, ctx.def.team_size - 5) do
		list[#list + 1] = w[math.random(#w)]
	end
	return list, i18n.t("hud_wave", index, #arenas_db.survival)
end

M.tournament = {
	id = "tournament",
	total = function(ctx) return #arenas_db.series end,
	round = tournament_round,
	reward = function(ctx, r, victory)
		if victory then
			r.scrap = r.scrap + ctx.def.win_credits
			r.xp = r.xp + math.floor(ctx.def.win_credits * 0.6)
			if ctx.on_series_win then ctx.on_series_win(ctx) end
		end
	end,
}

M.survival = {
	id = "survival",
	total = function(ctx) return #arenas_db.survival end,
	round = survival_round,
	reward = function(ctx, r, victory)
		if victory then
			r.scrap = r.scrap + ctx.def.win_credits
			r.xp = r.xp + math.floor(ctx.def.win_credits * 0.6)
		end
	end,
}

M.sparring = {
	id = "sparring",
	total = function() return 1 end,
	round = function(ctx, index)
		if index > 1 then return nil end
		return { "raider" }, i18n.t("round_sparring")
	end,
	reward = function() end,
}

-- Warband-style arena brawl: several hidden teams, free-for-all, fighters
-- spawn in waves and the last side standing wins. The player is alone.
M.arena = {
	id = "arena",
	total = function() return 1 end,
	start = function(ctx)
		ctx.ffa = true
		ctx.arena_total = 12 + math.min(4, ctx.def.team_size or 5)
		ctx.arena_spawned = 0
		ctx.arena_spawn_timer = 0.4
		for i = 1, 4 do
			ctx.spawn_arena(i)
			ctx.arena_spawned = i
		end
		ctx.phase = "fight"
		ctx.set_round_title(i18n.t("hud_brawl"))
		ctx.banner(i18n.t("banner_brawl"))
		ctx.open_gate(true)
		ctx.begin_gameplay(ctx.match.first)
		return true
	end,
	update = function(ctx, dt)
		if ctx.arena_spawned < ctx.arena_total then
			if ctx.arena_alive() < 5 then
				ctx.arena_spawn_timer = (ctx.arena_spawn_timer or 0) - dt
				if ctx.arena_spawn_timer <= 0 then
					ctx.arena_spawned = ctx.arena_spawned + 1
					ctx.spawn_arena(ctx.arena_spawned)
					ctx.arena_spawn_timer = 0.85
				end
			end
		elseif ctx.arena_alive() == 0 then
			ctx.finish(true)
			return true
		end
		return true
	end,
	reward = function(ctx, r, victory)
		if victory then
			r.scrap = r.scrap + math.floor(ctx.def.win_credits * 0.6)
			r.xp = r.xp + math.floor(ctx.def.win_credits * 0.35)
		end
	end,
}

M.challenge = {
	id = "challenge",
	total = function() return 1 end,
	rules = function(ctx)
		local ch = ctx.challenge
		if not ch then return end
		ctx.player.melee_enabled = ch.melee ~= false
		ctx.player.throw_enabled = ch.throw ~= false
		if ch.kills then
			local darts = weapons_db.get("rebar_dart")
			ctx.player.secondary = darts
			ctx.player.ammo, ctx.player.ammo_max = 5, 5
		end
		if ch.survive and not ctx.player.shield then
			ctx.player.shield = { block = 0.8 }
		end
	end,
	start = function(ctx)
		local ch = ctx.challenge
		if not ch then return false end
		ctx.spawn_queue = {}
		ctx.phase = "fight"
		local title = i18n.challenge_title(ctx.match.challenge)
		ctx.set_round_title(title)
		ctx.banner(title)
		ctx.open_gate(true)
		ctx.begin_gameplay(ctx.match.first)
		return true
	end,
	update = function(ctx, dt)
		local ch = ctx.challenge
		if not ch then return false end
		if ch.survive then
			ctx.challenge_time = ctx.challenge_time + dt
			if ctx.challenge_time >= ch.survive then
				ctx.finish(true)
				return true
			end
		end
		if ch.kills and ctx.challenge_kills >= ch.kills then
			ctx.finish(true)
			return true
		end
		ctx.spawn_timer = (ctx.spawn_timer or 1) - dt
		if ctx.spawn_timer <= 0 and ctx.alive_enemies() < ctx.challenge_keep then
			ctx.spawn(ch.enemy)
			ctx.spawn_timer = 1.2
		end
		return true
	end,
	on_kill = function(ctx)
		if ctx.challenge and ctx.challenge.kills then
			ctx.challenge_kills = ctx.challenge_kills + 1
		end
	end,
	reward = function(ctx, r, victory)
		if victory then
			r.scrap = r.scrap + (ctx.challenge.reward_scrap or 0)
			r.gears = r.gears + (ctx.challenge.reward_gears or 0)
			r.xp = r.xp + 60
		end
	end,
}

return M
