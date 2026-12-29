-- Пакеты, которых нет в основном архиве: packs/<имя>.zip рядом со страницей. Первый бой начинается без них,
-- они качаются, пока игрок дерётся. Пакет живёт в памяти до закрытия вкладки, браузер хранит свою копию.
-- Зовёт только main/main.script: ответы http, liveupdate и collectionproxy приходят ему.
local M = {}
M.LIST = { "camp", "arenas" }
local state = {}   -- имя → "load" (качается), "open" (коллекция создаётся), "on"
local wait = {}    -- имя → кого позвать

local function split()
	return liveupdate and liveupdate.is_built_with_excluded_files and liveupdate.is_built_with_excluded_files()
end

local function open(name)
	state[name] = "open"
	msg.post("/packs#" .. name, "async_load")
end

local function get(name, try)
	state[name] = "load"
	local function again(why)
		print("WARNING: пакет " .. name .. ": " .. why)
		timer.delay(math.min(8, try * 1.5), false, function() get(name, try + 1) end)
	end
	local file = (html5 and "/tmp_" or sys.get_save_file("scrap_pit", "")) .. name .. ".zip"
	local url = "packs/" .. name .. ".zip?v=" .. sys.get_config_string("packs.version", "1")
	http.request(url, "GET", function(_, _, r)
		if r.status ~= 200 and r.status ~= 304 then return again("ответ " .. tostring(r.status)) end
		local f = io.open(file, "wb")
		if not f then return again("файл не записать") end
		f:write(r.response)
		f:close()
		liveupdate.add_mount("pack_" .. name, "zip:" .. file, 10 + #name, function(_, _, _, result)
			if result == liveupdate.LIVEUPDATE_OK then open(name) else again("не подключился, " .. tostring(result)) end
		end)
	end, nil, nil, { timeout = 90 })
end

function M.have(name) return state[name] == "on" end

--- done() — когда пакет готов. Не скачался — пробуем, пока не получится.
function M.need(name, done)
	if state[name] == "on" then if done then done() end return end
	wait[name] = wait[name] or {}
	if done then table.insert(wait[name], done) end
	if not state[name] then if split() then get(name, 1) else open(name) end end
end

local LOADED, ON = hash("proxy_loaded"), hash("pack_on")
--- Сообщения main.script; true — было наше.
function M.message(id, sender)
	if id == LOADED then msg.post(sender, "enable") return true end
	if id ~= ON then return false end
	for _, name in ipairs(M.LIST) do
		if msg.url("pack_" .. name .. ":/pack").socket == sender.socket then
			state[name] = "on"
			local list = wait[name] or {}
			wait[name] = nil
			for _, f in ipairs(list) do f(name) end
		end
	end
	return true
end

return M
