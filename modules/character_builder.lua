-- Builds a character from the skinned Shieldwall model.
--
-- The GLB in assets/models/shieldwall/characters.glb contains one shared
-- skeleton, all body archetypes and every weapon/shield/helmet/back variant.
-- Variants are separate skinned meshes on the same skeleton, so switching
-- equipment is just model.set_mesh_enabled() and everything keeps animating.
local palette = require("modules.palette")
local presets = require("data.npc_presets")
local weapons_db = require("data.weapons_db")
local armor_db = require("data.armor_db")
local anim = require("modules.char_anim")

local M = {}

local BODY_VARIANTS = {
	"body_scrapper", "body_raider", "body_juggernaut",
	"body_warlord", "body_egyptian", "body_hoplite",
}

local SLOTS = {
	weapon = {
		"weapon_pipe", "weapon_machete", "weapon_bat", "weapon_saw",
		"weapon_shiv", "weapon_claw", "weapon_hammer", "weapon_crossbow",
		"weapon_harpoon", "weapon_dart", "weapon_spear", "weapon_khopesh",
	},
	shield = {
		"shield_stop", "shield_manhole", "shield_door", "shield_round", "shield_egyptian",
	},
	helmet = { "helm_goggles", "helm_centurion", "helm_welding", "helm_bandana", "helm_egyptian", "helm_warlord" },
	back = { "back_quiver", "back_pack" },
}

-- Preset id -> body archetype. Presets can override this with `body = "..."`.
local PRESET_BODY = {
	blacksmith = "juggernaut",
	trainer = "hoplite",
	merchant = "scrapper",
	boss_tier_1 = "juggernaut",
	boss_tier_2 = "egyptian",
	boss_tier_3 = "warlord",
	runner = "scrapper",
	minion = "scrapper",
	raider = "raider",
	thrower = "raider",
	mutant = "juggernaut",
	brute = "juggernaut",
	gladiator_a = "hoplite",
	gladiator_b = "hoplite",
}

local ARMOR_BODY = {
	rags = "scrapper",
	tire_vest = "raider",
	sheet_steel = "hoplite",
	cyber_barbarian = "warlord",
}

local HIDDEN_POS = vmath.vector3(0, -100, 0)
local WHITE = vmath.vector4(1, 1, 1, 1)
local FLASH_TIME = 0.08

local function set_mesh(view, name, on)
	if view.visible[name] == on then return end
	view.visible[name] = on
	model.set_mesh_enabled(view.model, name, on)
end

local function apply_body(view, variant)
	variant = variant or "raider"
	if view.body == variant then return end
	view.body = variant
	for _, name in ipairs(BODY_VARIANTS) do
		set_mesh(view, name, name == "body_" .. variant)
	end
end

-- ids: table returned by collectionfactory.create
function M.attach(ids)
	local view = {
		ids = {}, visible = {}, active = {}, base = {},
		flash = 0, telegraph = false, scale = 1, body = nil,
	}
	view.id = ids[hash("/model")]
	view.model = msg.url(nil, view.id, "model")
	view.root = ids[hash("/root")]
	view.ids.shadow = ids[hash("/shadow")]
	view.ids.shadow_soft = ids[hash("/shadow_soft")]
	for _, name in ipairs(BODY_VARIANTS) do
		view.visible[name] = false
		model.set_mesh_enabled(view.model, name, false)
	end
	for _, variants in pairs(SLOTS) do
		for _, name in ipairs(variants) do
			view.visible[name] = false
			model.set_mesh_enabled(view.model, name, false)
		end
	end
	return view
end

-- Equips one variant in a slot. Passing nil hides the whole slot.
function M.set_slot(view, slot, variant, color_name)
	local variants = SLOTS[slot]
	if not variants then return false end
	local current = view.active[slot]
	if current == variant then return true end
	if current then
		set_mesh(view, current, false)
		view.active[slot] = nil
	end
	if not variant then return false end
	local found = false
	for _, name in ipairs(variants) do
		if name == variant then found = true break end
	end
	if not found then return false end
	set_mesh(view, variant, true)
	view.active[slot] = variant
	return true
end

local function apply_sockets(view, sockets)
	local s = sockets or {}
	local head_item = s.head and presets.items[s.head]
	M.set_slot(view, "helmet", head_item and head_item.model)
	local right = s.hand_r and presets.items[s.hand_r]
	M.set_slot(view, "weapon", right and right.model)
	local left = s.hand_l and presets.items[s.hand_l]
	M.set_slot(view, "shield", left and left.model)
	local back = s.back and presets.items[s.back]
	M.set_slot(view, "back", back and back.model)
end

function M.apply_preset(view, preset_id)
	local p = presets.presets[preset_id] or presets.presets.raider
	apply_body(view, p.archetype or PRESET_BODY[preset_id] or "raider")
	apply_sockets(view, p.sockets)
	view.scale = p.scale or 1
	go.set_scale(view.scale, view.root)
	return p
end

-- Player look: armor tier picks the body archetype; gear picks the meshes.
function M.apply_player(view, profile_data)
	local armor = armor_db.get(profile_data.armor)
	apply_body(view, ARMOR_BODY[armor.id] or "scrapper")
	M.set_slot(view, "helmet", armor.look.helmet_model)

	local melee = weapons_db.get(profile_data.melee) or weapons_db.get("rusty_pipe")
	local visual = melee.visual or {}
	M.set_slot(view, "weapon", visual.model)

	local shield = weapons_db.shields[profile_data.shield or ""]
	M.set_slot(view, "shield", shield and shield.model)

	local secondary = weapons_db.get(profile_data.secondary)
	if secondary and secondary.kind == "throw" then
		M.set_slot(view, "back", "back_quiver")
	else
		M.set_slot(view, "back", nil)
	end
	view.scale = 1
	go.set_scale(1, view.root)
end

function M.set_weapon_visual(view, weapon_id)
	local w = weapons_db.get(weapon_id)
	if w and w.visual then
		M.set_slot(view, "weapon", w.visual.model)
	end
end

function M.hide(view)
	go.set_position(HIDDEN_POS, view.root)
	if view.enabled ~= false then
		view.enabled = false
		msg.post(view.id, "disable")
	end
end

-- Enables the model and resets transient visual state.  Callers apply the
-- preset/player look afterwards.
function M.show(view)
	if view.enabled ~= true then
		view.enabled = true
		msg.post(view.id, "enable")
	end
	view.flash = 0
	view.telegraph = false
	view.anim = nil
	view.anim_state = nil
	view.last_state = nil
	go.set(view.model, "tint", WHITE)
	go.set_rotation(vmath.quat(), view.root)
	go.set_scale(view.scale or 1, view.root)
	if view.ids.shadow then go.set_rotation(vmath.quat(), view.ids.shadow) end
	if view.ids.shadow_soft then go.set_rotation(vmath.quat(), view.ids.shadow_soft) end
end

local function restore_colors(view)
	go.set(view.model, "tint", WHITE)
end

function M.flash(view, color)
	local c = color or palette.get("white")
	go.set(view.model, "tint", c)
	view.flash = FLASH_TIME
end

function M.set_telegraph(view, on)
	if view.telegraph == on then return end
	view.telegraph = on
	if view.flash > 0 then return end
	go.set(view.model, "tint", on and palette.get("telegraph") or WHITE)
end

function M.animate(view, u, dt, flash_dt)
	if view.flash > 0 then
		view.flash = view.flash - (flash_dt or dt)
		if view.flash <= 0 then
			restore_colors(view)
			view.telegraph = false
		end
	end
	anim.animate(view, u, dt)
end

-- Static pose helper for camp idlers: alternate idle and attack.
function M.idle_loop(view, u, dt)
	anim.idle_loop(view, u, dt)
end

return M
