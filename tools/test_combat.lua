-- Pure-Lua combat mechanics test (no engine required).
-- Run: luajit -e "package.path='./?.lua;'..package.path" tools/test_combat.lua
package.path = "./?.lua;" .. package.path

local combat = require("modules.combat_system")
local ai = require("modules.ai_brain")
local stats = require("modules.stats_calculator")

math.randomseed(7)

local errors = 0
local function check(cond, msg)
	if not cond then
		errors = errors + 1
		print("FAIL: " .. msg)
	end
end

local function has_event(world, kind)
	for _, ev in ipairs(world.events) do
		if ev.type == kind then return ev end
	end
	return nil
end

local function make_world()
	local w = combat.new_world(12, {})
	w.events = {}
	return w
end

local function make_attacker(world, x, z)
	return combat.add_unit(world, {
		team = 1, is_player = true, x = x or 0, z = z or 0,
		hp = 100, max_hp = 100, armor = 0, r = 0.45, face = 0,
		speed = 0, atk_rate = 1, atk_str = 10,
		str = 10, agi = 10, dmg_base = 20,
		reach = 2.0, arc = 110, windup = 0.10, recovery = 0.20,
		attack_cost = 5, max_combo = 4,
		damage_type = "cut", thrust_type = "pierce", heavy_type = "blunt",
		weight = 1.0,
		attacks = combat.build_attacks({ arc = 110, damage_type = "cut", thrust_type = "pierce", heavy_type = "blunt" }),
	})
end

local function make_target(world, x, z, shielded)
	return combat.add_unit(world, {
		team = 2, x = x or 0, z = z or -1.3,
		hp = 100, max_hp = 100, armor = 0, r = 0.45,
		face = math.pi, speed = 0, atk_rate = 1,
		str = 10, agi = 10, dmg_base = 10,
		reach = 2.0, arc = 100, windup = 0.2, recovery = 0.3,
		shield = shielded and { block = 0.7 } or nil,
	})
end

local function step(world, seconds, dt)
	dt = dt or 0.02
	local n = math.max(1, math.ceil(seconds / dt))
	for _ = 1, n do combat.step(world, dt) end
end

-- 1. Baseline hit -------------------------------------------------------------
do
	local w = make_world()
	local a = make_attacker(w)
	local t = make_target(w)
	check(combat.start_attack(a), "attack starts")
	step(w, 0.4)
	check(t.hp < 100, "unblocked hit deals damage")
	check(has_event(w, "hit") ~= nil, "hit event emitted")
	check(has_event(w, "slash") ~= nil, "slash event emitted")
end

-- 2. Normal block: reduced damage, attacker block-stun -----------------------
do
	local w = make_world()
	local a = make_attacker(w)
	local t = make_target(w, 0, -1.3, true)
	t.state = "block"
	t.guard_held = true
	t.parry_t = 0
	check(combat.start_attack(a), "attack starts vs block")
	step(w, 0.14)
	local block = has_event(w, "block")
	check(block ~= nil, "block event emitted")
	check(t.hp < 100 and t.hp > 70, "block reduces but does not fully remove damage")
	check(a.state == "recover" and a.blockstun > 0, "block puts attacker into block-stun")
	check(t.stamina < t.max_stamina, "block costs stamina")
end

-- 3. Perfect parry: no damage + attacker stagger ------------------------------
do
	local w = make_world()
	local a = make_attacker(w)
	local t = make_target(w, 0, -1.3, true)
	t.state = "block"
	t.guard_held = true
	t.parry_t = combat.PARRY_WINDOW
	check(combat.start_attack(a), "attack starts vs parry")
	step(w, 0.3)
	check(has_event(w, "parry") ~= nil, "parry event emitted")
	check(t.hp == 100, "parry negates damage")
	check(a.state == "stagger", "parry staggers attacker")
end

-- 4. Chamber: attacking into an incoming wind-up -------------------------------
do
	local w = make_world()
	local a = make_attacker(w)
	local t = make_target(w, 0, -1.3, false)
	t.state = "attack"
	t.t = 0.05
	t.hit_done = false
	t.cur_windup = 0.4
	local before = t.hp
	combat.deal_damage(w, t, a, 30, "melee", { damage_type = "cut" })
	check(has_event(w, "chamber") ~= nil, "chamber event emitted")
	check(t.hp == before, "chamber negates damage")
	check(a.state == "stagger", "chamber staggers attacker")
end

-- 5. Kick opens a guard --------------------------------------------------------
do
	local w = make_world()
	local a = make_attacker(w)
	local t = make_target(w, 0, -1.1, true)
	t.state = "block"
	t.guard_held = true
	t.parry_t = 0
	check(combat.start_kick(a), "kick starts")
	step(w, 0.5)
	check(has_event(w, "kick") ~= nil, "kick event emitted")
	check(has_event(w, "guard_break") ~= nil, "kick breaks guard")
	check(t.state == "stagger", "kicked guard user is staggered")
end

-- 6. Guard break by stamina ----------------------------------------------------
do
	local w = make_world()
	local t = make_target(w, 0, 0, true)
	t.state = "block"
	t.guard_held = true
	t.parry_t = 0
	t.stamina = 0.3
	step(w, 0.25)
	check(has_event(w, "guard_break") ~= nil, "guard break at zero stamina")
	check(t.state == "stagger", "guard-broken unit is staggered")
end

-- 7. Feint cancels wind-up into guard ------------------------------------------
do
	local w = make_world()
	local a = make_attacker(w)
	check(combat.start_attack(a), "feint attack starts")
	step(w, 0.02)
	combat.set_guard(a, true, true)
	check(a.state == "block", "feint goes into guard")
	step(w, 0.05)
	check(has_event(w, "feint") ~= nil, "feint event emitted")
end

-- 8. Damage type vs armour -----------------------------------------------------
do
	local function avg(kind)
		local sum = 0
		for _ = 1, 200 do
			sum = sum + stats.calculate_flat_damage(30, 0.3, kind, 1, 1)
		end
		return sum / 200
	end
	local cut = avg("cut")
	local pierce = avg("pierce")
	local blunt = avg("blunt")
	check(pierce > cut, "pierce penetrates more than cut")
	check(blunt > pierce, "blunt penetrates more than pierce")
end

-- 9. Speed bonus is directional ------------------------------------------------
do
	local w = make_world()
	local a = make_attacker(w)
	local t = make_target(w)
	a.vx, a.vz = 0, -6
	local before = t.hp
	check(combat.start_attack(a), "moving attack starts")
	step(w, 0.3)
	check(t.hp < before, "moving attack hits")
	local hit = has_event(w, "hit")
	check(hit and hit.speed_bonus and hit.speed_bonus > 1.0, "closing speed gives a damage bonus")
end

-- 10. AI closes the distance and lands an attack -------------------------------
do
	local w = make_world()
	local p = make_attacker(w, 0, 0)
	p.speed = 0
	local e = make_target(w, 0, -5)
	e.kind = "raider"
	e.speed = 3.5
	e.reach = 2.0
	e.ai = nil
	ai.init_unit(e, "melee")
	for _ = 1, 400 do
		ai.update(w, p, 0.02)
		combat.step(w, 0.02)
	end
	check(p.hp < 100, "melee AI eventually hits the player")
	check(e.x * e.x + e.z * e.z > 0, "AI unit moved")
end

if errors > 0 then
	print("combat test failed: " .. errors)
	os.exit(1)
end
print("combat test OK")
