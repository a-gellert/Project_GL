-- Проверка переводов: одинаковые ключи, одинаковые подстановки, все буквы есть в шрифте.
-- Запуск из корня проекта: luajit tools/check_lang.lua
package.path = "./?.lua;" .. package.path
local LANGS = require("modules.platform.i18n").LANGS
local bad = 0
local function fail(...) bad = bad + 1 print("FAIL", string.format(...)) end

local function marks(s)
	local r = {}
	for m in s:gmatch("%%[%d%.]*[sdf]") do r[#r + 1] = m end
	return table.concat(r, " ")
end
local function chars(s, fn)
	for c in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do fn(c) end
end

-- буквы, которые есть в шрифте интерфейса
local font = {}
local f = assert(io.open("assets/fonts/main.font", "rb"))
local src = f:read("*a") f:close()
local list = src:match('characters: "(.-[^\\])"\n') or ""
list = list:gsub("\\(%d%d%d)", function(o) return string.char(tonumber(o, 8)) end):gsub('\\(["\\])', "%1")
chars(list, function(c) font[c] = true end)

local base = require("data.lang.ru")
local n = 0
for _ in pairs(base) do n = n + 1 end
for _, code in ipairs(LANGS) do
	local pack = require("data.lang." .. code)
	for k, v in pairs(base) do
		if pack[k] == nil then fail("%s: нет ключа %s", code, k)
		elseif marks(pack[k]) ~= marks(v) then fail("%s: %s: подстановки «%s» вместо «%s»", code, k, marks(pack[k]), marks(v)) end
	end
	for k, v in pairs(pack) do
		if base[k] == nil then fail("%s: лишний ключ %s", code, k) end
		chars(v, function(c) if c ~= "\n" and not font[c] then fail("%s: %s: буквы «%s» нет в шрифте", code, k, c) end end)
	end
end
print(string.format("%d языков, %d ключей, ошибок: %d", #LANGS, n, bad))
os.exit(bad == 0 and 0 or 1)
