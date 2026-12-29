-- Размер экрана в единицах интерфейса: высота 1080, ширина какая получится (не уже 1440; стоя — 1100).
local M = { w = 1920, h = 1080, s = 1, win_w = 0, win_h = 0, rev = 0 }
M.MIN_W, M.MIN_H, M.TALL_W = 1440, 1080, 1100

function M.fit(win_w, win_h)
	if win_w <= 0 or win_h <= 0 then return 1920, 1080, 1 end
	local s = math.min(win_h / M.MIN_H, win_w / (win_w > win_h and M.MIN_W or M.TALL_W))
	return win_w / s, win_h / s, s
end

function M.update(win_w, win_h)
	if win_w == M.win_w and win_h == M.win_h then return false end
	M.win_w, M.win_h = win_w, win_h
	M.w, M.h, M.s = M.fit(win_w, win_h)
	M.rev = M.rev + 1
	return true
end

--- Экран стоит вертикально.
function M.tall() return M.win_h >= M.win_w end
--- На сколько ниже тогда начинаются надписи боя.
function M.drop() return M.tall() and 130 or 0 end

--- Координаты ввода (движок растягивает их на 1920 × 1080) → единицы интерфейса.
function M.point(ax, ay) return ax / 1920 * M.w, ay / 1080 * M.h end

return M
