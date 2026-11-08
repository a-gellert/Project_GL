-- Tiny content registry. Adding a weapon/enemy/armor/etc. is one define() call.
-- Stores preserve insertion order and support tags, so UI categories and
-- gameplay lists no longer hard-code "melee_order" style tables.
local M = {}

local stores = {}

local function store(name)
	local s = stores[name]
	if not s then
		s = { items = {}, order = {}, by_tag = {} }
		stores[name] = s
	end
	return s
end

-- define("weapon", "rusty_pipe", { ... }, { tags = { "melee" } })
function M.define(store_name, id, def, opts)
	assert(id and id ~= "", "registry: id required")
	opts = opts or {}
	local s = store(store_name)
	assert(not s.items[id], "registry: duplicate " .. store_name .. "." .. id)
	def.id = id
	def.tags = def.tags or {}
	for _, tag in ipairs(opts.tags or {}) do
		def.tags[tag] = true
		local list = s.by_tag[tag]
		if not list then
			list = {}
			s.by_tag[tag] = list
		end
		list[#list + 1] = id
	end
	def.sort = opts.sort or (#s.order + 1)
	s.items[id] = def
	s.order[#s.order + 1] = id
	return def
end

function M.define_all(store_name, defs, meta)
	for _, id in ipairs(meta and meta.order or {}) do
		if defs[id] then
			M.define(store_name, id, defs[id], meta and meta[id])
		end
	end
	-- allow unordered additions: anything omitted from `order` is appended alphabetically
	local rest = {}
	for id in pairs(defs) do
		if not store(store_name).items[id] then rest[#rest + 1] = id end
	end
	table.sort(rest)
	for _, id in ipairs(rest) do
		M.define(store_name, id, defs[id], meta and meta[id])
	end
end

function M.get(store_name, id)
	local s = stores[store_name]
	return s and s.items[id] or nil
end

function M.ids(store_name, tag)
	local s = stores[store_name]
	if not s then return {} end
	local list = tag and s.by_tag[tag] or s.order
	local out = {}
	for i, id in ipairs(list) do out[i] = id end
	return out
end

function M.each(store_name, tag)
	local s = stores[store_name]
	if not s then return function() end end
	local list = tag and s.by_tag[tag] or s.order
	local i = 0
	return function()
		i = i + 1
		local id = list[i]
		return id and s.items[id], id
	end
end

function M.count(store_name, tag)
	local s = stores[store_name]
	if not s then return 0 end
	return #(tag and s.by_tag[tag] or s.order)
end

function M.table(store_name)
	local s = stores[store_name]
	return s and s.items or {}
end

return M
