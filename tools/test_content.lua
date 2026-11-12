-- Pure-Lua content integrity test (no engine required).
-- Run: luajit -e "package.path='./?.lua;'..package.path" tools/test_content.lua
package.path = "./?.lua;" .. package.path

local weapons = require("data.weapons_db")
local armor = require("data.armor_db")
local enemies = require("data.enemies_db")
local presets = require("data.npc_presets")
local arenas = require("data.arenas_db")
local modes = require("modules.match_modes")

local errors = 0
local function check(cond, msg)
	if not cond then
		errors = errors + 1
		print("FAIL: " .. msg)
	end
end

local function exists(path)
	local f = io.open(path, "rb")
	if f then f:close(); return true end
	return false
end

local SHIELDWALL_MODELS = {
	-- variants baked into assets/models/shieldwall/characters.glb
	weapon_pipe = true, weapon_machete = true, weapon_bat = true, weapon_saw = true,
	weapon_shiv = true, weapon_claw = true, weapon_hammer = true, weapon_crossbow = true,
	weapon_harpoon = true, weapon_dart = true, weapon_spear = true, weapon_khopesh = true,
	shield_stop = true, shield_manhole = true, shield_door = true, shield_round = true,
	shield_egyptian = true,
	helm_goggles = true, helm_centurion = true, helm_welding = true, helm_bandana = true,
	helm_egyptian = true, helm_warlord = true,
	back_quiver = true, back_pack = true,
}

local function asset(model, where)
	check(type(model) == "string" and model ~= "", where .. ": model missing")
	if type(model) == "string" and model ~= "" then
		if SHIELDWALL_MODELS[model] then
			check(exists("assets/models/shieldwall/characters.glb"), where .. ": missing characters.glb")
			return
		end
		check(exists("assets/models/generated/" .. model .. ".go"), where .. ": missing " .. model .. ".go")
		check(exists("assets/models/generated/" .. model .. ".model"), where .. ": missing " .. model .. ".model")
	end
end

for id, w in pairs(weapons.weapons) do
	check(type(w.damage) == "number" and w.damage > 0, "weapon " .. id .. ": damage")
	check(w.kind == "melee" or w.kind == "throw" or w.kind == "ranged", "weapon " .. id .. ": kind")
	asset(w.visual and w.visual.model, "weapon " .. id)
	if w.kind == "melee" then
		local profile = weapons.melee_profile(w)
		check(#profile == 4, "weapon " .. id .. ": melee profile size")
		for i, move in ipairs(profile) do
			check(type(move.style) == "string", "weapon " .. id .. ": move " .. i .. " style")
			check(move.type == "cut" or move.type == "pierce" or move.type == "blunt",
				"weapon " .. id .. ": move " .. i .. " damage type")
		end
	end
end
for id, s in pairs(weapons.shields) do
	check(type(s.block) == "number" and s.block > 0, "shield " .. id .. ": block")
	asset(s.model, "shield " .. id)
end
for id, m in pairs(weapons.mods) do
	check(type(m.price) == "number", "mod " .. id .. ": price")
end
for id, a in pairs(armor.armors) do
	check(type(a.armor) == "number", "armor " .. id .. ": armor")
	if a.look and a.look.helmet_model then asset(a.look.helmet_model, "armor " .. id) end
end
for id, p in pairs(presets.presets) do
	check(type(p.body) == "table", "preset " .. id .. ": body")
	check(type(p.scale) == "number", "preset " .. id .. ": scale")
	for slot, item in pairs(p.sockets or {}) do
		if slot ~= "pads" then
			check(presets.items[item] ~= nil, "preset " .. id .. ": unknown item " .. tostring(item))
		end
	end
end
for id, item in pairs(presets.items) do
	asset(item.model, "item " .. id)
end
for id, e in pairs(enemies.enemies) do
	if id ~= "boss" then
		check(presets.presets[e.preset] ~= nil, "enemy " .. id .. ": preset " .. tostring(e.preset))
	end
	check(type(e.hp) == "number" and e.hp > 0, "enemy " .. id .. ": hp")
end
for i, a in ipairs(arenas.arenas) do
	check(presets.presets[a.boss] ~= nil, "arena " .. i .. ": boss preset " .. tostring(a.boss))
	check(type(a.radius) == "number" and a.radius > 5, "arena " .. i .. ": radius")
end
for i, r in ipairs(arenas.series) do
	for _, id in ipairs(r.enemies) do
		check(enemies.enemies[id] ~= nil, "series " .. i .. ": unknown enemy " .. id)
	end
end
for i, wave in ipairs(arenas.survival) do
	for _, id in ipairs(wave) do
		check(enemies.enemies[id] ~= nil, "survival " .. i .. ": unknown enemy " .. id)
	end
end
for id, ch in pairs(arenas.challenges) do
	check(enemies.enemies[ch.enemy] ~= nil, "challenge " .. id .. ": unknown enemy " .. tostring(ch.enemy))
end
for _, id in ipairs({ "tournament", "survival", "sparring", "arena", "challenge" }) do
	check(modes.get(id) ~= nil, "mode " .. id .. " missing")
end

-- Arena mode: 4 initial fighters, wave spawning, victory when all are down.
do
	local arena = modes.get("arena")
	local spawned, alive, finished = 0, 4, nil
	local ctx = {
		def = { team_size = 5, win_credits = 100 },
		match = { first = true },
		spawn_arena = function(index) spawned = spawned + 1 end,
		arena_alive = function() return alive end,
		finish = function(victory) finished = victory end,
		set_round_title = function() end,
		banner = function() end,
		open_gate = function() end,
		begin_gameplay = function() end,
	}
	check(arena.start(ctx) == true, "arena mode starts")
	check(ctx.arena_spawned == 4 and spawned == 4, "arena spawns the first wave")
	alive = 1
	arena.update(ctx, 1.0)
	check(spawned == 5, "arena spawns replacements")
	for _ = 1, 20 do arena.update(ctx, 1.0) end
	check(ctx.arena_spawned >= ctx.arena_total, "arena reaches its fighter budget")
	alive = 0
	arena.update(ctx, 1.0)
	check(finished == true, "arena finishes when everyone is down")
end

if errors > 0 then
	print("content test failed: " .. errors)
	os.exit(1)
end
print("content test OK")
