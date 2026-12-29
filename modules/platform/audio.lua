-- Звук. Молчит, если звук выключил игрок, площадка, реклама или свёрнута вкладка: причины считаются отдельно.
local packs = require("modules.view.packs")
local M = { on = {} }

local reasons = {}          -- почему молчим
local last, users = {}, { sound = true, music = true }
local track, vol = nil, 0
local MUSIC = 0.34

-- имя → { файл компонента, громкость, сколько вариантов }
local SFX = {
	swing = { 3, 0.5 }, swing_big = { 2, 0.7 }, hit = { 3, 0.9 }, hit_big = { 2, 1.0 }, metal = { 3, 0.8 }, wood = { 2, 0.8 }, parry = { 1, 1.0 },
	kick = { 1, 0.9 }, step = { 2, 0.16 }, dash = { 1, 0.5 }, shot = { 1, 0.8 }, stick = { 1, 0.6 }, fall = { 1, 0.9 }, fire = { 1, 0.7 },
	cheer = { 2, 0.6 }, boo = { 1, 0.5 }, horn = { 1, 0.8 }, gong = { 1, 0.8 }, breaks = { 1, 1.0 }, pickup = { 1, 0.6 },
	click = { 1, 0.6 }, coin = { 1, 0.6 }, buy = { 1, 0.8 }, forge = { 1, 0.9 }, level = { 1, 0.9 }, deny = { 1, 0.5 },
}

local function silent() return next(reasons) ~= nil end

local function apply()
	if not sound then return end
	pcall(sound.set_group_gain, hash("master"), silent() and 0 or 1)
end

local function set(why, on) reasons[why] = on or nil apply() end
function M.set_host_paused(v) set("host", v) end
function M.set_host_muted(v) set("muted", v) end
function M.set_ad_paused(v) set("ad", v) end
function M.set_hidden(v) set("hidden", v) end

function M.configure(s) users.sound, users.music = s.sound ~= false, s.music ~= false end

-- две мелодии приходят с пакетами (modules/view/packs.lua): пока пакета нет, вместо них тишина
local PACK = { music_camp = "camp", music_fight2 = "arenas" }
local function url(name)
	if PACK[name] then return msg.url("pack_" .. PACK[name], "/pack", name) end
	return msg.url("main", "/audio", name)
end

--- gain — громче или тише обычного, speed — выше или ниже.
function M.play(name, gain, speed)
	local d = SFX[name]
	if not d or not users.sound or silent() then return end
	local now = socket.gettime()
	if last[name] and now - last[name] < 0.045 then return end
	last[name] = now
	local n = d[1] > 1 and name .. math.random(d[1]) or name
	pcall(sound.play, url(n), { gain = d[2] * (gain or 1), speed = (speed or 1) * (0.94 + math.random() * 0.12) })
end

--- Гул трибун: 0 — тишина, 1 — ревут.
function M.crowd(level) M.crowd_want = level end
local amb, amb_on = 0, false
local function crowd_update(dt)
	local want = users.sound and M.crowd_want or 0
	amb = amb + (want - amb) * (1 - math.exp(-(want > amb and 6 or 1.2) * dt))
	local on = amb > 0.02 or want > 0
	if on ~= amb_on then
		amb_on = on
		pcall(on and sound.play or sound.stop, url("amb_crowd"), on and { gain = 0 } or nil)
	end
	if on then pcall(sound.set_gain, url("amb_crowd"), 0.5 * amb) end
end

--- Музыка: "camp", "fight" или "fight2"; старая затихает, новая нарастает.
function M.music(name) M.want = name end

function M.update(dt)
	crowd_update(dt)
	local want = users.music and M.want or nil
	local pack = want and PACK["music_" .. want]
	if pack and not packs.have(pack) then want = nil end
	if track ~= want then
		vol = vol - dt * 1.4
		if vol <= 0 or not track then
			if track then pcall(sound.stop, url("music_" .. track)) end
			track, vol = want, 0
			if track then pcall(sound.play, url("music_" .. track), { gain = 0 }) end
		end
	elseif vol < 1 then vol = math.min(1, vol + dt * 0.8) end
	if track then pcall(sound.set_gain, url("music_" .. track), MUSIC * vol * vol * (M.duck or 1)) end
end

M.SFX = SFX
return M
