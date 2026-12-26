-- Свет и небо: общие для всех материалов, ставит render-скрипт по сообщению
-- msg.post("@render:", "set_theme", { id = "scrap_pit" }).

local function v(x, y, z, w) return { x, y, z, w or 1 } end

local M = {}

-- полдень на свалке
M.scrap_pit = {
	sun_dir = v(0.45, 0.78, 0.43, 0), sun_color = v(0.88, 0.79, 0.63), sky_color = v(0.45, 0.52, 0.68),
	ground_color = v(0.42, 0.31, 0.21), rim_color = v(0.55, 0.45, 0.30),
	fog_color = v(0.84, 0.71, 0.52), fog_params = v(24, 95, 0.8, 0),
	sky_top = v(0.25, 0.47, 0.78), sky_mid = v(0.60, 0.73, 0.84), sun_disc = v(1.0, 0.92, 0.68),
	sky_extra = v(0.75, 0, 0, 0), shadow_color = v(0.16, 0.08, 0.04, 0.42),
}

-- закат в дюнах
M.dune_colosseum = {
	sun_dir = v(-0.72, 0.42, 0.55, 0), sun_color = v(1.02, 0.62, 0.32), sky_color = v(0.52, 0.47, 0.72),
	ground_color = v(0.48, 0.28, 0.20), rim_color = v(0.95, 0.50, 0.24),
	fog_color = v(0.93, 0.55, 0.33), fog_params = v(24, 100, 0.85, 0),
	sky_top = v(0.22, 0.20, 0.45), sky_mid = v(0.76, 0.40, 0.42), sun_disc = v(1.0, 0.72, 0.34),
	sky_extra = v(0.9, 0, 0, 0), shadow_color = v(0.20, 0.06, 0.08, 0.45),
}

-- ночь в машинном зале
M.grand_reactor = {
	sun_dir = v(0.30, 0.85, -0.43, 0), sun_color = v(0.52, 0.62, 0.72), sky_color = v(0.30, 0.42, 0.48),
	ground_color = v(0.50, 0.28, 0.12), rim_color = v(0.30, 0.95, 0.60),
	fog_color = v(0.07, 0.15, 0.14), fog_params = v(20, 80, 0.85, 0),
	sky_top = v(0.015, 0.03, 0.06), sky_mid = v(0.05, 0.11, 0.12), sun_disc = v(0.55, 0.70, 0.80),
	sky_extra = v(0.25, 0.8, 0, 0), shadow_color = v(0.0, 0.03, 0.05, 0.50),
}

-- двор школы на закате
M.camp = {
	sun_dir = v(0.55, 0.55, 0.63, 0), sun_color = v(0.98, 0.70, 0.44), sky_color = v(0.40, 0.40, 0.62),
	ground_color = v(0.42, 0.26, 0.17), rim_color = v(0.85, 0.50, 0.26),
	fog_color = v(0.90, 0.60, 0.40), fog_params = v(20, 90, 0.8, 0),
	sky_top = v(0.22, 0.28, 0.55), sky_mid = v(0.72, 0.52, 0.55), sun_disc = v(1.0, 0.76, 0.40),
	sky_extra = v(0.85, 0, 0, 0), shadow_color = v(0.18, 0.07, 0.07, 0.42),
}

M.menu = M.camp

return M
