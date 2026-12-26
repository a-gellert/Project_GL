-- Сохранение и облако: чьё сохранение побеждает и не затирается ли чужой прогресс.
-- Запуск из корня проекта: luajit tools/test_profile.lua
package.path = "./?.lua;" .. package.path
json = { encode = function(t) return t end, decode = function(t) return t end }
sys = { load = function() return {} end, save = function() end, get_save_file = function() return "x" end, get_config_string = function(_, d) return d end }
local P = require("modules.meta.profile")
local checks, failed = 0, 0
local function ok(c, name) checks = checks + 1 if not c then failed = failed + 1 print("FAIL " .. name) end end

-- подставное облако: ответ приходит, когда скажут
local function cloud(data, status)
	local c = { data = data, writes = 0 }
	function c.load_cloud(_, done) c.answer = function() done(c.data, status or (c.data and "ok" or "empty")) end end
	function c.save_cloud(_, v) c.data = v c.writes = c.writes + 1 end
	return c
end
local function copy(t) local r = {} for k, v in pairs(t) do r[k] = type(v) == "table" and copy(v) or v end return r end
local function save(career, fights, saves) local d = P.defaults() d.career, d.fights, d.saves = career, fights, saves return d end

-- новичок на втором устройстве: облако впереди, хотя сохранений здесь больше
P.data = save(1, 2, 90)
local c = cloud(save(12, 30, 40))
P.sync(c, function() end)
P.save()
ok(c.writes == 0, "до ответа облака в него не пишут")
c.answer()
ok(P.data.career == 12, "взяли облачное сохранение")
P.save()
ok(c.writes == 1 and c.data.career == 12, "дальше пишем в облако")

-- местное впереди
P.data = save(9, 20, 10)
c = cloud(save(3, 9, 99))
P.sync(c, function() end) c.answer()
ok(P.data.career == 9, "местное сохранение дальше — оставляем")

-- равный прогресс: берём свежее
P.data = save(5, 8, 10) P.data.scrap = 1
local fresh = save(5, 8, 11) fresh.scrap = 777
c = cloud(fresh)
P.sync(c, function() end) c.answer()
ok(P.data.scrap == 777, "при равном прогрессе берём более свежее")

-- облако не прочиталось: не затираем
P.data = save(2, 3, 5)
c = cloud(save(20, 60, 200), "error")
P.sync(c, function() end) c.answer()
P.save()
ok(c.writes == 0 and c.data.career == 20, "ошибка чтения — в облако не пишем")

-- вход в аккаунт посреди игры: повторная сверка снова закрывает запись
c = cloud(nil)
P.data = save(1, 1, 3)
P.sync(c, function() end) c.answer() P.save()
ok(c.writes == 1, "пустое облако заполняется")
local c2 = cloud(copy(save(16, 40, 70)))
P.sync(c2, function() end) P.save()
ok(c2.writes == 0, "после входа сначала читаем")
c2.answer()
ok(P.data.career == 16, "после входа подхватили прогресс аккаунта")
print(checks .. " checks, " .. failed .. " failed")
os.exit(failed == 0 and 0 or 1)
