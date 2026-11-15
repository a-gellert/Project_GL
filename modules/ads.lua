-- modules/ads.lua
-- Poki SDK integration wrapper according to official Poki Developer guidelines.
-- Supports both HTML5/WebGL (poki_sdk extension) and local/desktop mock testing.

local M = {}

M.debug = false

local is_gameplay = false
local is_ad_active = false
local listeners = { on_start = {}, on_end = {} }

local function log(...)
	if M.debug then
		print("[PokiSDK]", ...)
	end
end

local function has_poki()
	return poki_sdk ~= nil
end

local function set_audio_muted(muted)
	local gain = muted and 0.0 or 1.0
	pcall(function()
		sound.set_group_gain(hash("master"), gain)
	end)
	pcall(function()
		sound.set_group_gain("master", gain)
	end)
end

local function notify_ad_start()
	is_ad_active = true
	set_audio_muted(true)
	for _, fn in ipairs(listeners.on_start) do
		pcall(fn)
	end
end

local function notify_ad_end()
	if not is_ad_active then
		-- Poki may resolve without a START event in edge cases; make sure the
		-- audio is not left muted.
		set_audio_muted(false)
		return
	end
	is_ad_active = false
	set_audio_muted(false)
	for _, fn in ipairs(listeners.on_end) do
		pcall(fn)
	end
end

function M.on_ad_start(fn)
	table.insert(listeners.on_start, fn)
end

function M.on_ad_end(fn)
	table.insert(listeners.on_end, fn)
end

function M.is_active()
	return is_ad_active
end

function M.is_playing()
	return is_gameplay
end

-- Signals that player has actively entered gameplay (can control character).
-- Must NOT be called during menus, level intros, or loading screens.
function M.gameplay_start()
	if is_gameplay then
		log("gameplay_start() ignored: already running")
		return
	end
	is_gameplay = true
	log(">> gameplay_start()")
	if has_poki() then
		pcall(poki_sdk.gameplay_start)
	end
end

-- Signals that gameplay has paused or stopped (menu open, death, round victory, ads).
function M.gameplay_stop()
	if not is_gameplay then
		log("gameplay_stop() ignored: already stopped")
		return
	end
	is_gameplay = false
	log("<< gameplay_stop()")
	if has_poki() then
		pcall(poki_sdk.gameplay_stop)
	end
end

-- Interstitial / Commercial Break
-- Must be called between gameplay sessions (e.g. between matches).
-- callback() is called when the ad resolves, finishes, or is skipped.
function M.interstitial(callback)
	callback = callback or function() end
	log("Requesting commercial_break...")

	-- Always stop gameplay before triggering an ad break
	if is_gameplay then
		M.gameplay_stop()
	end

	if not has_poki() then
		log("MOCK commercial_break started (desktop mode)")
		notify_ad_start()
		-- Simulate short ad break on desktop for easy testing
		timer.delay(0.25, false, function()
			notify_ad_end()
			log("MOCK commercial_break finished.")
			callback()
		end)
		return
	end

	local resolved = false
	local function finish()
		if resolved then return end
		resolved = true
		notify_ad_end()
		callback()
	end
	-- Safety net: a lost SDK callback must not soft-lock the camp gate.
	timer.delay(45, false, function()
		if not resolved then
			log("commercial_break: timeout, resuming")
			finish()
		end
	end)
	poki_sdk.commercial_break(function(self_or_status, status)
		local s = status or self_or_status
		log("commercial_break status:", s)

		if s == poki_sdk.COMMERCIAL_BREAK_START then
			log("commercial_break: AD PLAYING -> audio muted")
			notify_ad_start()
		elseif s == poki_sdk.COMMERCIAL_BREAK_SUCCESS then
			log("commercial_break: AD SUCCESS/RESOLVED -> audio unmuted")
			finish()
		end
	end)
end

-- Rewarded Break
-- callback(rewarded: boolean)
-- size: "small" | "medium" | "large" (defaults to "small")
function M.rewarded(callback, size)
	callback = callback or function() end
	size = size or "small"
	log("Requesting rewarded_break (" .. size .. ")...")

	-- Always stop gameplay before triggering an ad break
	if is_gameplay then
		M.gameplay_stop()
	end

	if not has_poki() then
		log("MOCK rewarded_break started (desktop mode)")
		notify_ad_start()
		timer.delay(0.25, false, function()
			notify_ad_end()
			log("MOCK rewarded_break finished: reward granted!")
			callback(true)
		end)
		return
	end

	local resolved = false
	local function finish(rewarded)
		if resolved then return end
		resolved = true
		notify_ad_end()
		callback(rewarded)
	end
	-- Safety net for a dropped SDK callback: deny the reward instead of
	-- leaving the defeat/results window waiting forever.
	timer.delay(60, false, function()
		if not resolved then
			log("rewarded_break: timeout, no reward")
			finish(false)
		end
	end)
	poki_sdk.rewarded_break(size, function(self_or_status, status)
		local s = status or self_or_status
		log("rewarded_break status:", s)

		if s == poki_sdk.REWARDED_BREAK_START then
			log("rewarded_break: AD PLAYING -> audio muted")
			notify_ad_start()
		elseif s == poki_sdk.REWARDED_BREAK_SUCCESS then
			log("rewarded_break: AD SUCCESS -> reward granted!")
			finish(true)
		elseif s == poki_sdk.REWARDED_BREAK_ERROR then
			log("rewarded_break: AD ERROR / DISMISSED -> no reward.")
			finish(false)
		end
	end)
end

-- Sends a custom analytics event to Poki (e.g. progress, shop interaction)
function M.measure(category, what, action)
	log("measure:", category, what, action)
	if has_poki() and poki_sdk.measure then
		pcall(poki_sdk.measure, category, what or "", action or "")
	end
end

-- Captures and reports an error to Poki
function M.capture_error(error_message)
	log("capture_error:", error_message)
	if has_poki() and poki_sdk.capture_error then
		pcall(poki_sdk.capture_error, tostring(error_message))
	end
end

function M.set_debug(enabled)
	M.debug = enabled
	if has_poki() and poki_sdk.set_debug then
		pcall(poki_sdk.set_debug, enabled)
	end
end

-- Init check
if has_poki() then
	log("Poki SDK initialized via extension-poki-sdk.")
	if poki_sdk.set_debug then
		pcall(poki_sdk.set_debug, M.debug)
	end
else
	log("Running off-portal (poki_sdk global not found). Mock simulation active.")
end

return M
