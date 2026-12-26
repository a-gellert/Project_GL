-- Награда за вход: семь дней подряд растёт, пропустил день — счёт сначала.
local M = {}
M.list = { { scrap = 80 }, { scrap = 120 }, { gears = 1 }, { scrap = 180 }, { scrap = 240 }, { gears = 2 }, { scrap = 400, gears = 3 } }
local TIER = { 1, 2.2, 4 }
function M.scale(n, tier) return math.floor(n * TIER[tier] / 10 + 0.5) * 10 end

function M.today(utc, zone) return math.floor((utc + zone) / 86400) end
function M.ready(d, today) return today > (d.gifts.day or 0) end

--- Какой день показывать: 1…7.
function M.day_index(d) return (d.gifts.streak or 0) % 7 + 1 end

--- Перед показом: пропущенный день обнуляет серию.
function M.refresh(d, today)
	if (d.gifts.day or 0) > 0 and today - d.gifts.day > 1 then d.gifts.streak = 0 end
end

function M.take(d, today, tier, mul)
	if not M.ready(d, today) then return nil end
	local g = M.list[M.day_index(d)]
	local s, e = g.scrap and M.scale(g.scrap, tier) * mul or 0, (g.gears or 0) * mul
	d.scrap, d.gears = d.scrap + s, d.gears + e
	d.gifts.day, d.gifts.streak = today, (d.gifts.streak or 0) + 1
	return s, e
end
return M
