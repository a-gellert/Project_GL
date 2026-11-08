-- Armor tiers ("визуальная эволюция"). Heavy armor replaces body colours and
-- adds socket pieces; `look.helmet_model` points at a generated helmet variant.
local registry = require("modules.registry")

local M = {}

local ARMORS = {
	rags = {
		title = "Лохмотья раба", armor = 0.0, price = 0,
		look = { torso = "rags", legs = "rags", belt = "leather_dark" },
	},
	tire_vest = {
		title = "Жилет из покрышек", armor = 0.12, price = 350,
		look = { torso = "tire", legs = "leather", belt = "rust", pads = "tire" },
	},
	sheet_steel = {
		title = "Листовая сталь", armor = 0.25, price = 900,
		look = { torso = "steel_dark", legs = "leather_dark", belt = "rust", pads = "steel", helmet = "rust", helmet_model = "helm_welding" },
	},
	cyber_barbarian = {
		title = "Кибер-варвар", armor = 0.4, price = 2200, gears = 3,
		look = { torso = "steel", legs = "tire", belt = "brass", pads = "brass", helmet = "steel_dark", helmet_model = "helm_centurion" },
	},
}
registry.define_all("armor", ARMORS, {
	order = { "rags", "tire_vest", "sheet_steel", "cyber_barbarian" },
	rags = { tags = { "armor" }, sort = 1 },
	tire_vest = { tags = { "armor" }, sort = 2 },
	sheet_steel = { tags = { "armor" }, sort = 3 },
	cyber_barbarian = { tags = { "armor" }, sort = 4 },
})

M.armors = registry.table("armor")
M.order = registry.ids("armor")

function M.get(id)
	return M.armors[id] or M.armors.rags
end

return M
