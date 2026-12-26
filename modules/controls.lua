-- Что просит игрок. Пишет интерфейс (gui/ui.gui_script), читает бой (modules/battle/pilot.lua).
local M = { mx = 0, my = 0, look_x = 0, look_y = 0, touch = false, locked = false, block = false, queue = {}, flick_x = 0, flick_y = 0, looked = 9 }

function M.reset()
	M.mx, M.my, M.look_x, M.look_y, M.block, M.queue, M.flick_x, M.flick_y, M.looked = 0, 0, 0, 0, false, {}, 0, 0, 9
end

function M.push(name, arg) M.queue[#M.queue + 1] = { name, arg } end

function M.take()
	local q = M.queue
	M.queue = {}
	return q
end

--- Поворот камеры в радианах: вправо и вверх.
function M.look(dx, dy)
	M.look_x, M.look_y, M.looked = M.look_x + dx, M.look_y + dy, 0
end

function M.take_look()
	local x, y = M.look_x, M.look_y
	M.look_x, M.look_y = 0, 0
	return x, y
end

--- Недавнее движение мыши: им выбирают сторону удара.
function M.flick(dx, dy) M.flick_x, M.flick_y = M.flick_x + dx, M.flick_y + dy end
function M.decay(dt)
	local k = math.exp(-13 * dt)
	M.flick_x, M.flick_y, M.looked = M.flick_x * k, M.flick_y * k, M.looked + dt
end

return M
