-- Соперники и наёмники. Класс задаёт оружие и повадки, уровень арены — снаряжение и цифры.
-- ai: aggr — как часто лезет, guard — как хорошо защищается, react — задержка реакции, с,
--     mix — меняет направление удара, kick — любит пинать, keep — держит дистанцию (стрелки).
local M = {}

M.classes = {
	thug = {
		hp = 62, str = 0, speed = 4.0, weapons = { { "pipe", "machete" }, { "machete", "signaxe" }, { "mace", "signaxe" } },
		ai = { aggr = 0.70, guard = 0.30, react = 0.34, mix = 0.35, kick = 0.10 },
	},
	shieldman = {
		hp = 78, str = 0, speed = 3.6, weapons = { { "pipe", "wrench" }, { "gladius", "signaxe" }, { "mace", "gladius" } },
		shields = { { "lid", "stop" }, { "scutum", "tire" }, { "door", "manhole" } },
		ai = { aggr = 0.48, guard = 0.72, react = 0.26, mix = 0.40, kick = 0.22 },
	},
	spearman = {
		hp = 70, str = 0, speed = 3.7, weapons = { { "trident" }, { "trident" }, { "trident" } },
		shields = { { "lid" }, { "stop", "scutum" }, { "scutum" } },
		ai = { aggr = 0.55, guard = 0.55, react = 0.28, mix = 0.20, kick = 0.12 },
	},
	netman = {
		hp = 68, str = 0, speed = 4.1, weapons = { { "trident" }, { "trident" }, { "trident" } }, ranged = "net",
		ai = { aggr = 0.60, guard = 0.35, react = 0.30, mix = 0.25, kick = 0.15 },
	},
	brute = {
		hp = 122, str = 1, speed = 3.2, scale = 1.14, poise = 26, weapons = { { "bat" }, { "blade", "sledge" }, { "sledge", "glaive" } },
		ai = { aggr = 0.62, guard = 0.25, react = 0.38, mix = 0.30, kick = 0.18 },
	},
	duelist = {
		hp = 64, str = 0, speed = 4.6, weapons = { { "knives" }, { "knives" }, { "claws" } },
		ai = { aggr = 0.85, guard = 0.38, react = 0.24, mix = 0.60, kick = 0.08, dodge = 0.35 },
	},
	shooter = {
		hp = 52, str = 0, speed = 3.8, weapons = { { "machete" }, { "machete" }, { "gladius" } }, ranged = "crossbow",
		ai = { aggr = 0.55, guard = 0.25, react = 0.34, mix = 0.20, kick = 0.05, keep = 9 },
	},
	hurler = {
		hp = 58, str = 0, speed = 3.9, weapons = { { "pipe" }, { "machete" }, { "gladius" } }, ranged = "javelin", shields = { { "lid" }, { "stop" }, { "scutum" } },
		ai = { aggr = 0.55, guard = 0.45, react = 0.30, mix = 0.25, kick = 0.08, keep = 7 },
	},
}

-- Именные бойцы: подобраны вручную, у каждого своя манера.
M.champions = {
	wheel = { -- Колесо: прячется за покрышкой, бьёт щитом
		class = "shieldman", hp = 150, scale = 1.06, poise = 14, tier = 1,
		gear = { weapon = "wrench", shield = "tire", helm = "biker", torso = "tire", arms = "tire", legs = "pants", boots = "leather" },
		look = { face = "grim", beard = "full", skin = 3, hair_color = 1, cloth = 7, accent = 1 },
		ai = { guard = 0.80, kick = 0.35 },
	},
	barrel = { -- Бочка: хозяин первой арены
		class = "brute", hp = 260, scale = 1.34, poise = 40, tier = 1, boss = true,
		gear = { weapon = "sledge", helm = "bucket", torso = "tire", arms = "spikes", legs = "pants", boots = "steel", back = "pack" },
		look = { face = "mad", beard = "full", skin = 2, hair_color = 5, cloth = 6, accent = 1 },
		ai = { aggr = 0.66, react = 0.32 },
	},
	twin_a = {
		class = "duelist", hp = 150, scale = 0.98, tier = 2,
		gear = { weapon = "knives", helm = "goggles", torso = "straps", arms = "wraps", legs = "skirt", boots = "wraps" },
		look = { face = "paint", hair = "mohawk", skin = 6, hair_color = 5, cloth = 9, accent = 3 },
	},
	twin_b = {
		class = "duelist", hp = 150, scale = 0.98, tier = 2,
		gear = { weapon = "knives", torso = "straps", arms = "wraps", legs = "skirt", boots = "wraps" },
		look = { face = "paint", hair = "mohawk", skin = 6, hair_color = 8, cloth = 5, accent = 3 },
	},
	captain = { -- Капитан Киль: глефа, длинные размахи
		class = "brute", hp = 400, scale = 1.28, poise = 46, tier = 2, boss = true,
		gear = { weapon = "glaive", ranged = "net", helm = "legion", torso = "chain", arms = "plate", legs = "skirt", boots = "leather", back = "cape" },
		look = { face = "patch", beard = "braid", skin = 3, hair_color = 6, cloth = 2, accent = 3 },
		ai = { aggr = 0.72, guard = 0.45, react = 0.27, mix = 0.5 },
	},
	welder = { -- Сварщик: люк вместо щита
		class = "shieldman", hp = 270, scale = 1.12, poise = 24, tier = 3,
		gear = { weapon = "mace", shield = "manhole", helm = "welding", torso = "plate", arms = "exhaust", legs = "pants", boots = "steel" },
		look = { face = "grim", skin = 2, cloth = 3, accent = 4 },
		ai = { guard = 0.86, react = 0.20, kick = 0.35 },
	},
	foreman = { -- Прораб: чемпион Реактора
		class = "brute", hp = 560, scale = 1.40, poise = 60, tier = 3, boss = true,
		gear = { weapon = "saw", helm = "warlord", torso = "hazard", arms = "exhaust", legs = "plates", boots = "steel", back = "flag" },
		look = { face = "mad", beard = "none", skin = 7, cloth = 3, accent = 4 },
		ai = { aggr = 0.80, guard = 0.55, react = 0.22, mix = 0.6, kick = 0.3 },
	},
}

-- Наёмники: идут с игроком в командные бои. Растут, пока дерутся.
M.mercs = {
	{ id = "merc_shield", class = "shieldman", price = 450, tier = 1, look = { face = "grim", beard = "moustache", skin = 2, hair_color = 2 } },
	{ id = "merc_spear", class = "spearman", price = 700, tier = 1, look = { face = "scar", hair = "topknot", skin = 4, hair_color = 1 } },
	{ id = "merc_brute", class = "brute", price = 1100, tier = 2, look = { face = "mad", beard = "braid", skin = 1, hair_color = 5 } },
	{ id = "merc_shooter", class = "shooter", price = 1300, tier = 2, look = { face = "patch", hair = "long", skin = 3, hair_color = 4 } },
	{ id = "merc_duelist", class = "duelist", price = 1900, tier = 3, gears = 4, look = { face = "paint", hair = "dreads", skin = 5, hair_color = 1 } },
}
M.SQUAD_MAX = 3
M.MERC_LEVEL_MAX = 10

-- Чем обвешан рядовой боец: чем выше арена, тем больше железа. "" — слот пуст.
M.tier_gear = {
	{ helm = { "", "", "pot", "bucket", "goggles", "cone" }, torso = { "rags", "rags", "straps", "tire" }, arms = { "", "wraps", "tire" }, legs = { "loin", "pants" }, boots = { "", "wraps", "leather" }, back = { "", "", "", "pack" } },
	{ helm = { "", "goggles", "hockey", "biker", "gasmask", "welding" }, torso = { "straps", "tire", "chain" }, arms = { "wraps", "tire", "spikes", "plate" }, legs = { "pants", "skirt" }, boots = { "wraps", "leather", "steel" }, back = { "", "", "cape", "flag" } },
	{ helm = { "biker", "welding", "legion", "murmillo", "gasmask" }, torso = { "chain", "plate", "plate" }, arms = { "spikes", "plate", "exhaust" }, legs = { "skirt", "plates" }, boots = { "leather", "steel" }, back = { "", "cape", "flag" } },
}

-- Цвета команд: игрок и его отряд носят цвет игрока, чужие — эти.
M.team_cloth = { [2] = 1, [3] = 2, [4] = 3, [5] = 4, [6] = 5 }

return M
