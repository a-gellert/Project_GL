-- Обучение: по одной подсказке за раз, исчезает, когда игрок сделал то, что она просит.
local K = require("gui.kit")
local V = require("modules.ui.view")
local app = require("modules.app")
local profile = require("modules.meta.profile")
local i18n = require("modules.platform.i18n")
local M = {}

-- fight — с какого боя карьеры, need — что сделать, icon, when — условие показа.
local function foe_state(m, s)
	for _, u in ipairs(m.w.units) do
		if u.alive and u.team ~= 1 and u.state == s and (u.x - m.player.x) ^ 2 + (u.z - m.player.z) ^ 2 < 14 then return true end
	end
end
local function near_foe(m)
	for _, u in ipairs(m.w.units) do if u.alive and u.team ~= 1 and (u.x - m.player.x) ^ 2 + (u.z - m.player.z) ^ 2 < 12 then return true end end
end
local LIST = {
	{ id = "move", fight = 1, icon = "i_boots" },
	{ id = "look", fight = 1, icon = "i_mouse", pc = true },
	{ id = "attack", fight = 1, icon = "i_attack", when = near_foe },
	{ id = "block", fight = 1, icon = "i_block", when = function(m) return near_foe(m) and m.time > 5 end },
	{ id = "kick", fight = 2, icon = "i_kick", when = function(m) return foe_state(m, "block") end },
	{ id = "dodge", fight = 2, icon = "i_dodge", when = near_foe },
	{ id = "side", fight = 3, icon = "i_attack", when = near_foe },
	{ id = "throw", fight = 3, icon = "i_throw", when = function(m) return m.player.st.ranged ~= nil and not near_foe(m) end },
	{ id = "spikes", fight = 4, icon = "i_spikes", when = near_foe, time = 6 },
	{ id = "orders", fight = 5, icon = "i_charge", time = 6 },
}

local cur, cur_t

function M.build(h)
	cur = nil
	K.close("tip")
end

function M.did(id)
	if cur and cur.id == id and cur_t > 0.4 then cur.done = true end
	local d = profile.data
	if not d.tips[id] and (id == "kick" or id == "throw" or id == "dodge" or id == "side") then d.tips[id] = 1 end
end

local function show(c)
	K.open("tip")
	K.groups.tip.passive = true
	local key = (app.touch and "tip_" or "tipk_") .. c.id
	if app.touch and profile.data.settings.left and i18n.has(key .. "_l") then key = key .. "_l" end
	local s = i18n.t(key)
	local w = math.min(980, V.w - 60, K.text_w(s, 38) + 190)
	local x, y = V.w / 2, V.h - V.drop() - (V.drop() > 0 and 330 or 206)
	local a = K.box(x, y, w, 100, "panel_dark", nil, { a = 0.94 })
	K.icon(x - w / 2 + 62, y, 66, c.icon, K.C.gold)
	K.text(x - w / 2 + 110, y, s, 38, K.C.text, { pivot = "w", w = w - 150 })
	K.pop(a, 0.85, 0.2)
end

function M.update(h, dt)
	local m = app.match
	if not m or m.mode ~= "career" then return end
	if cur then
		cur_t = cur_t + dt
		if cur.done or (cur.time and cur_t > cur.time) or m.phase ~= "fight" and m.phase ~= "intro" then
			profile.data.tips[cur.id] = 1
			if m.phase ~= "fight" and m.phase ~= "intro" and not cur.done then profile.data.tips[cur.id] = nil end
			cur.done = nil
			cur = nil
			K.close("tip")
			M.wait = 0.5
		end
		return
	end
	if (M.wait or 0) > 0 then M.wait = M.wait - dt return end
	if m.phase ~= "fight" then return end
	for _, c in ipairs(LIST) do
		if c.fight <= m.req.fight and not profile.data.tips[c.id] and not (c.pc and app.touch) and (not c.when or c.when(m)) then
			cur, cur_t = c, 0
			show(c)
			return
		end
	end
end

return M
