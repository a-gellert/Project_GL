-- Правила управления пальцами. Без движка: проверяется в tools/test_controls.lua. Единицы — modules/ui/view.lua.
local M = {}

M.STICK_R, M.STICK_DEAD = 118, 0.10
M.DRAG = 46            -- палец ушёл с кнопки удара дальше — это выбор стороны
M.SWIPE = 0.0042       -- поворот камеры на единицу пути пальца, рад

--- Отклонение стика. Основание тянется за пальцем: большой палец не упирается в край.
function M.stick(bx, by, x, y)
	local dx, dy = x - bx, y - by
	local d = math.sqrt(dx * dx + dy * dy)
	if d > M.STICK_R then
		local k = (d - M.STICK_R) / d
		bx, by = bx + dx * k, by + dy * k
		dx, dy, d = x - bx, y - by, M.STICK_R
	end
	local n = d / M.STICK_R
	if n < M.STICK_DEAD then return 0, 0, bx, by end
	-- чуть наклонил — шаг, дальше половины — бег
	local s = math.min(1, (n - M.STICK_DEAD) / (0.62 - M.STICK_DEAD) * 0.85 + 0.15)
	return dx / d * s, dy / d * s, bx, by
end

--- Сторона удара по движению: вправо, влево, вверх (сверху), вниз (укол).
function M.dir(dx, dy, dead)
	if dx * dx + dy * dy < dead * dead then return nil end
	if math.abs(dx) >= math.abs(dy) then return dx > 0 and "right" or "left" end
	return dy > 0 and "over" or "thrust"
end

-- Кнопки боя: смещения от угла экрана, где большой палец правой руки.
M.BTN = {
	attack = { x = 208, y = 214, d = 250 },
	block  = { x = 428, y = 150, d = 178 },
	dodge  = { x = 412, y = 350, d = 158 },
	kick   = { x = 236, y = 446, d = 150 },
	throw  = { x = 602, y = 226, d = 146 },
}

--- Центры кнопок; left — кнопки под левой рукой, стик справа.
function M.layout(w, left)
	local out = {}
	for id, b in pairs(M.BTN) do out[id] = { x = left and b.x or w - b.x, y = b.y, d = b.d } end
	return out
end

function M.stick_home(w, left) return left and w - 270 or 270, 250 end

return M
