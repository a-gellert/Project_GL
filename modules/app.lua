-- Общее состояние: интерфейс читает и просит (send), main/main.script выполняет.
local M = {
	screen = "boot",   -- boot, camp, fight, result
	page = "home",     -- страница лагеря: home, gear, skills, squad, looks, career, cup, brawl, horde
	popup = nil,       -- settings, gift, pause, revive, level, gate…
	match = nil, req = nil, result = nil,
	cmds = {}, feed = {}, floats = {},
	touch = false, paused = false, ready = false,
}
function M.send(name, arg) M.cmds[#M.cmds + 1] = { name, arg } end
function M.take()
	local q = M.cmds
	M.cmds = {}
	return q
end
--- Всплывающая цифра или слово над точкой мира.
function M.float(x, y, z, text, kind) M.floats[#M.floats + 1] = { x = x, y = y, z = z, text = text, kind = kind } end
--- Крупная надпись по центру: волна, победа, подарок.
function M.say(text, sub, kind) M.banner = { text = text, sub = sub, kind = kind, t = 0 } end
function M.note(text, icon) M.toast = { text = text, icon = icon } end
return M
