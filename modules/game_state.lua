-- Shared runtime state between scripts (shared_state = 1 in game.project).
-- The arena writes `hud`, the combat GUI reads it; GUIs push `requests` back.
local M = {}

-- What the arena should run next. mode: tournament | survival | challenge | sparring | arena
M.next_match = { mode = "tournament", arena = 1 }

-- Last match outcome, shown in the camp.
M.last_result = nil

-- Camp camera focus: nil | "blacksmith" | "trainer" | "merchant" | "gate"
M.camp_focus = nil
-- Nearby interactable written by scenes/camp/camp.script:
-- { id, title, x, y } where x/y are screen-space pixels for the floating prompt.
M.camp_prompt = nil
M.camp_interact_id = nil
-- Mobile camp joystick (-1..1). Keyboard camp movement lives in camp.script.
M.camp_move_x = 0
M.camp_move_y = 0

M.hud = {}
M.requests = {}

function M.reset_hud()
	M.hud = {
		hp = 1, hp_max = 1, stamina = 1, stamina_max = 1,
		ammo = 0, ammo_max = 0, reload = 0, secondary_title = "",
		round_title = "", enemies_left = 0,
		boss_name = nil, boss_hp = 0,
		banner = nil, banner_id = 0,
		hint = nil,
		prompt_pickup = false,
		aiming = false, aim_charge = 0,
		floaters = {},
		combo = 0, combo_t = 0,
		damage_flash = 0,
		window = nil, -- nil | "defeat" | "results" | "pause"
		result = nil,
		can_revive = false,
		melee_enabled = true, throw_enabled = true,
		low_hp = false,
		has_shield = false,
		guarding = false, guard_broken = false, guard_style = "weapon",
	}
	M.requests = {}
end

function M.push_request(name, args)
	table.insert(M.requests, { name = name, args = args })
end

function M.pop_requests()
	local r = M.requests
	M.requests = {}
	return r
end

-- Floating numbers: world position + text, the GUI projects and animates them.
function M.add_floater(x, y, z, text, color)
	table.insert(M.hud.floaters, { x = x, y = y, z = z, text = text, color = color })
end

M.reset_hud()

return M
