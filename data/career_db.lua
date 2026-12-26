-- Карьера: три арены по восемь боёв. foes — классы и именные бойцы (#имя), allies — сколько наёмников выходит с игроком
-- (если наёмников нет, распорядитель даёт новичков), waves — волны подряд.
-- kind: duel, team, waves, boss — для значка и подсказки.
local M = {}

M.arenas = {
	{ id = "scrap_pit", tier = 1, fame = 0, fights = {
		{ kind = "duel", foes = { "thug" }, scrap = 90, xp = 40, weak = 0.75, hp = 2.1, calm = 0.45 },
		{ kind = "duel", foes = { "shieldman" }, scrap = 120, xp = 55, weak = 0.85, hp = 1.3, calm = 0.7 },
		{ kind = "duel", foes = { "thug", "thug" }, scrap = 160, xp = 70, weak = 0.80 },
		{ kind = "boss", foes = { "#wheel" }, scrap = 280, xp = 110, gears = 1 },
		{ kind = "team", foes = { "thug", "shieldman", "hurler" }, allies = 2, scrap = 240, xp = 100 },
		{ kind = "waves", waves = { { "thug", "thug" }, { "spearman", "thug" }, { "brute" } }, scrap = 320, xp = 130, weak = 0.85 },
		{ kind = "team", foes = { "brute", "shieldman", "spearman", "hurler" }, allies = 3, scrap = 360, xp = 150 },
		{ kind = "boss", foes = { "#barrel" }, scrap = 700, xp = 260, gears = 4, weak = 0.92 },
	} },
	{ id = "dune_colosseum", tier = 2, fame = 8, fights = {
		{ kind = "duel", foes = { "netman" }, scrap = 320, xp = 140 },
		{ kind = "duel", foes = { "shieldman", "shooter" }, scrap = 380, xp = 170, weak = 0.80 },
		{ kind = "team", foes = { "thug", "netman", "shieldman", "shooter" }, allies = 3, scrap = 440, xp = 190 },
		{ kind = "boss", foes = { "#twin_a", "#twin_b" }, scrap = 700, xp = 280, gears = 2, weak = 0.9 },
		{ kind = "waves", waves = { { "thug", "duelist" }, { "shieldman", "spearman" }, { "brute", "hurler" } }, scrap = 620, xp = 260, weak = 0.85 },
		{ kind = "duel", foes = { "brute", "netman" }, scrap = 560, xp = 240, weak = 0.74 },
		{ kind = "team", foes = { "brute", "brute", "shieldman", "spearman", "shooter" }, allies = 3, scrap = 760, xp = 320, weak = 0.88 },
		{ kind = "boss", foes = { "#captain" }, scrap = 1500, xp = 520, gears = 6 },
	} },
	{ id = "grand_reactor", tier = 3, fame = 16, fights = {
		{ kind = "duel", foes = { "duelist", "shieldman" }, scrap = 760, xp = 320, weak = 0.64 },
		{ kind = "team", foes = { "shooter", "shooter", "shieldman", "shieldman" }, allies = 3, scrap = 860, xp = 360 },
		{ kind = "waves", waves = { { "thug", "thug", "hurler" }, { "duelist", "spearman" }, { "brute", "shieldman" } }, scrap = 1000, xp = 420, weak = 0.55 },
		{ kind = "boss", foes = { "#welder" }, scrap = 1300, xp = 480, gears = 3 },
		{ kind = "team", foes = { "brute", "netman", "duelist", "shieldman", "shooter" }, allies = 3, scrap = 1200, xp = 500 },
		{ kind = "duel", foes = { "brute", "duelist" }, scrap = 1150, xp = 480, weak = 0.66 },
		{ kind = "waves", waves = { { "spearman", "shieldman" }, { "duelist", "netman" }, { "brute", "brute" }, { "#wheel" } }, scrap = 1600, xp = 620, weak = 0.57 },
		{ kind = "boss", foes = { "#foreman" }, scrap = 3500, xp = 1200, gears = 12 },
	} },
}
M.FIGHTS = 24
M.REPLAY = 0.35 -- за бой, который уже выигран, платят меньше

-- Турнир: оружие выдают по жребию, до боя можно поставить лом на себя.
M.tournament = {
	fame = 4,
	bets = { 0, 100, 300, 1000 },
	odds = 3, -- ставка возвращается втройне
	rounds = {
		{ size = 4, teams = 2 }, -- 4 на 4
		{ size = 2, teams = 2 }, -- 2 на 2
		{ size = 1, teams = 2 }, -- финал один на один
	},
	scrap = { 220, 480, 1000 }, -- за победу в турнире по уровню арены
	gears = { 1, 2, 4 },
	xp = { 120, 260, 520 },
	kits = {
		{ weapon = "pipe", shield = "lid" }, { weapon = "machete", shield = "stop" }, { weapon = "trident" },
		{ weapon = "bat" }, { weapon = "knives" }, { weapon = "gladius", shield = "scutum" }, { weapon = "blade" },
		{ weapon = "trident", ranged = "net" }, { weapon = "signaxe", shield = "tire" }, { weapon = "machete", ranged = "javelin" },
	},
}

-- Побоище: каждый за себя, платят за каждого сбитого.
M.brawl = { fame = 2, total = 12, alive = 6, per_kill = { 22, 48, 90 }, win = { 160, 380, 760 }, xp_kill = { 12, 24, 44 } }

-- Орда: волны без конца, рекорд идёт в таблицу.
M.horde = {
	fame = 6, per_wave = { 40, 90, 170 }, xp_wave = { 18, 38, 70 },
	pool = { { "thug", 1 }, { "hurler", 1.2 }, { "shieldman", 1.4 }, { "spearman", 1.4 }, { "duelist", 1.6 }, { "netman", 1.5 }, { "shooter", 1.3 }, { "brute", 2.2 } },
}

return M
