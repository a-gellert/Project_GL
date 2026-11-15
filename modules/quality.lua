-- Device quality profile. Everything is decided once at boot and then read by
-- the arena/camp so the web build scales from phones to desktop without
-- gameplay changes.
local M = {}

local function detect_mobile()
	local info = sys.get_sys_info()
	if info.system_name == "Android" or info.system_name == "iPhone OS" then
		return true
	end
	if html5 then
		local ok, res = pcall(html5.run, [[(function() {
			try {
				var touch = ('ontouchstart' in window) || (navigator.maxTouchPoints || 0) > 0;
				var coarse = window.matchMedia && window.matchMedia('(pointer: coarse)').matches;
				return (touch && coarse) ? '1' : '0';
			} catch (e) { return '0'; }
		})()]])
		return ok and res == "1"
	end
	return false
end

function M.detect()
	M.mobile = detect_mobile()
	if M.mobile then
		M.char_pool = 16
		M.dart_pool = 24
		M.fx_pool = 40
		M.anim_near = 10
		M.fx_scale = 0.65
		M.shake_scale = 0.7
		M.dpr_scale = 0.75
	else
		M.char_pool = 20
		M.dart_pool = 32
		M.fx_pool = 64
		M.anim_near = 15
		M.fx_scale = 1
		M.shake_scale = 1
		M.dpr_scale = 1
	end
	return M
end

function M.is_mobile()
	if M.mobile == nil then M.detect() end
	return M.mobile
end

return M
