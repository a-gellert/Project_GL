-- Test suite for i18n automatic language detection and dictionary integrity.
-- Run: luajit tools/test_i18n.lua
package.path = "./?.lua;" .. package.path

local errors = 0
local function check(cond, msg)
	if not cond then
		errors = errors + 1
		print("FAIL: " .. msg)
	end
end

-- 1. Test normalize_lang
local i18n = require("modules.i18n")
local profile = require("modules.profile")

local test_cases = {
	-- 2-letter
	{ "ru", "ru" }, { "en", "en" }, { "es", "es" }, { "pt", "pt" },
	{ "de", "de" }, { "fr", "fr" }, { "it", "it" }, { "tr", "tr" },
	{ "vi", "vi" }, { "ja", "ja" }, { "zh", "zh" }, { "ko", "ko" },
	-- Locales
	{ "ru-RU", "ru" }, { "ru_RU", "ru" }, { "en-US", "en" }, { "en-GB", "en" },
	{ "es-ES", "es" }, { "es-419", "es" }, { "pt-BR", "pt" }, { "pt-PT", "pt" },
	{ "zh-CN", "zh" }, { "zh-Hans", "zh" }, { "zh-TW", "zh" },
	{ "ja-JP", "ja" }, { "ko-KR", "ko" }, { "de-DE", "de" }, { "fr-FR", "fr" },
	{ "it-IT", "it" }, { "tr-TR", "tr" }, { "vi-VN", "vi" },
	-- 3-letter ISO
	{ "rus", "ru" }, { "eng", "en" }, { "spa", "es" }, { "por", "pt" },
	{ "deu", "de" }, { "ger", "de" }, { "fra", "fr" }, { "fre", "fr" },
	{ "ita", "it" }, { "tur", "tr" }, { "vie", "vi" }, { "jpn", "ja" },
	{ "zho", "zh" }, { "chi", "zh" }, { "kor", "ko" },
	-- CIS regional
	{ "bel", "ru" }, { "ukr", "ru" }, { "kaz", "ru" }, { "be", "ru" }, { "uk", "ru" }, { "kk", "ru" },
	-- Full names
	{ "Russian", "ru" }, { "English", "en" }, { "Spanish", "es" }, { "Portuguese", "pt" },
	{ "German", "de" }, { "French", "fr" }, { "Italian", "it" }, { "Turkish", "tr" },
	{ "Vietnamese", "vi" }, { "Japanese", "ja" }, { "Chinese", "zh" }, { "Korean", "ko" },
	-- Autonyms
	{ "Русский", "ru" }, { "Español", "es" }, { "Português", "pt" }, { "Deutsch", "de" },
	{ "Français", "fr" }, { "Italiano", "it" }, { "Türkçe", "tr" }, { "Tiếng Việt", "vi" },
	{ "日本語", "ja" }, { "中文", "zh" }, { "한국어", "ko" },
	-- Quoted / whitespace
	{ ' "ru-RU" ', "ru" }, { "'en'", "en" }, { " es ", "es" },
}

for _, tc in ipairs(test_cases) do
	local res = i18n.normalize_lang(tc[1])
	check(res == tc[2], string.format("normalize_lang('%s') expected '%s', got '%s'", tc[1], tc[2], tostring(res)))
end

-- 2. Test territory_to_lang
local terr_cases = {
	{ "RU", "ru" }, { "BY", "ru" }, { "KZ", "ru" },
	{ "ES", "es" }, { "MX", "es" }, { "AR", "es" },
	{ "BR", "pt" }, { "PT", "pt" },
	{ "DE", "de" }, { "AT", "de" },
	{ "FR", "fr" }, { "IT", "it" },
	{ "TR", "tr" }, { "VN", "vi" },
	{ "JP", "ja" }, { "CN", "zh" }, { "KR", "ko" },
	{ "US", "en" }, { "GB", "en" },
}

for _, tc in ipairs(terr_cases) do
	local res = i18n.territory_to_lang(tc[1])
	check(res == tc[2], string.format("territory_to_lang('%s') expected '%s', got '%s'", tc[1], tc[2], tostring(res)))
end

-- 3. Test auto-detection scenarios with mock sys
local saved_sys = rawget(_G, "sys")
local mock_sys_info = {}
rawset(_G, "sys", {
	get_sys_info = function() return mock_sys_info end,
})

-- Scenario A: Russian Windows with English UI (common dev/gamer setup in RU)
profile.data = { lang = nil, lang_manual = false }
mock_sys_info = { language = "en", device_language = "ru", territory = "RU" }
check(i18n.detect_language() == "ru", "Scenario A: English UI + Russian locale -> ru")

-- Scenario B: English UI and English device_language, but territory RU
mock_sys_info = { language = "en", device_language = "en", territory = "RU" }
check(i18n.detect_language() == "ru", "Scenario B: Territory RU -> ru")

-- Scenario C: Pure English system
mock_sys_info = { language = "en", device_language = "en", territory = "US" }
check(i18n.detect_language() == "en", "Scenario C: US English -> en")

-- Scenario D: Japanese system
mock_sys_info = { language = "ja", device_language = "ja-JP", territory = "JP" }
check(i18n.detect_language() == "ja", "Scenario D: Japan -> ja")

-- Scenario E: Turkish system
mock_sys_info = { language = "tr", device_language = "tr-TR", territory = "TR" }
check(i18n.detect_language() == "tr", "Scenario E: Turkey -> tr")

-- Scenario F: Manual player choice in profile overrides auto-detection
profile.data = { lang = "de", lang_manual = true }
mock_sys_info = { language = "ru", device_language = "ru", territory = "RU" }
check(i18n.detect_language() == "de", "Scenario F: Manual profile lang overrides sys info")

-- Restore sys
rawset(_G, "sys", saved_sys)

-- 4. Test translations in all 12 languages
local test_keys = { "btn_strike", "btn_shield", "btn_continue", "npc_blacksmith", "gate_title", "scrap_currency",
	"hint_desktop_1", "hint_mobile_1", "hud_objective_ffa", "hud_objective_kills", "hud_objective_survive",
	"round_sparring", "round_semiboss", "round_boss", "result_scrap_double", "s_sign", "xp_stat" }
for _, lang in ipairs(i18n.LANGUAGES) do
	i18n.set_language(lang.id, false)
	for _, k in ipairs(test_keys) do
		local str = i18n.t(k)
		check(type(str) == "string" and str ~= "" and str ~= k,
			string.format("Key '%s' missing for lang '%s'", k, lang.id))
	end
end

if errors > 0 then
	print("i18n tests FAILED: " .. errors .. " errors")
	os.exit(1)
end
print("All i18n tests passed successfully!")
