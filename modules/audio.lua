-- Thin SFX layer. Components live on the arena/camp game objects.
-- Throttling keeps a 12-enemy horde from stacking ten identical hits per frame.
local profile = require("modules.profile")

local M = {}

local last = {}
local gain = 1

local STATIC = {
	swing = "#sfx_swing",
	swing_heavy = "#sfx_swing_heavy",
	hit = "#sfx_hit",
	block = "#sfx_block",
	parry = "#sfx_parry",
	slam = "#sfx_slam",
	dash = "#sfx_dash",
	death = "#sfx_death",
	click = "#sfx_click",
}

M.names = STATIC

local function sound_enabled()
	local settings = profile.data and profile.data.settings
	return not (settings and settings.sound == false)
end

function M.play(name, opts)
	opts = opts or {}
	local url = opts.url or STATIC[name]
	if not url or not sound_enabled() then return end
	local now = socket.gettime()
	local throttle = opts.throttle or 0.035
	if last[name] and now - last[name] < throttle then
		return
	end
	last[name] = now
	local props = { gain = (opts.gain or 1) * gain }
	if opts.speed then props.speed = opts.speed end
	pcall(sound.play, url, props)
end

function M.set_gain(v)
	gain = math.max(0, math.min(1, v or 1))
end

function M.reset()
	last = {}
end

return M
