--[[
	MiniMenu — единый скрипт для инжекта в игру через исполнитель (executor).
	Не требует Roblox Studio, ModuleScript и серверных скриптов.

	Как использовать:
	1. Скопируй весь этот файл.
	2. Вставь в исполнитель (Delta, Solara, Fluxus, Synapse и т.п.) и запусти в игре.
	3. На компьютере меню открывается по LeftControl. На телефоне/планшете — по плавающей кнопке «Меню»: тап открывает меню, удержание (~0.45 с) включает перетаскивание кнопки.
	4. Панель можно двигать за заголовок; перетаскивание не закрывает меню.
	5. Скрипт сам определяет устройство (телефон, планшет, компьютер) и разрешение экрана и подстраивает размер меню.

	Вкладки:
	- «Главная» — Autofarm монет (скорость, порог полного мешка, авторесет) и Anti AFK;
	  Home-фарм работает с ноуклипом (сквозь стены и полы) и собирает только монеты
	  без остановок: долетает до цели, жмёт касание и сразу летит к следующей;
	- «Pulse FARM» — автофарм-хаб: статистика, настройки фарма, роли, вебхук, боксы;
	- «New AutoFarm BETA» — новый автофарм монет (после «Pulse FARM»): ноуклип-полёт
	  стоя (стойка R15), скорость в студ/с, приоритет подземных монет, карточка статистики
	  (средний доход монет/час, собрано за запуск/сессию, время фарма) и авторесет;
	- «Legit Farm» — легальный автофарм монет/конфет с авторесетом;
	- « Другие скрипты» — кнопка Anti AFK, открывающая встроенное окно Anti AFK;
	- «Настройки» — акцентный цвет (6 пресетов + HSV-ползунки) и язык (RU / EN / UK);
	- «Соц сети» — контакты разработчика.

	В левом верхнем углу идёт общий таймер автофарма (Home, New AutoFarm, Legit Farm,
	Pulse Farm, Role Farm); когда все автофармы выключены, он скрывается и сбрасывается в 00:00.
	Выбранный акцент перекрашивает саму панель, карточки, строки и плавающую кнопку.

	Совместимость: Real, Delta и другие исполнители. Все API исполнителя
	(касания, getgenv, gethui, файлы, HTTP, VirtualUser, getcustomasset) ищутся
	через Shared.ExecutorCompat и вызываются через pcall; при отсутствии функции
	скрипт не падает, а соответствующая возможность отключается с понятным статусом.
	Логотип встроен в скрипт (base64 JPEG) и пишется в MiniMenu/logo.jpg; без
	файловых API рисуется запасной чёрный квадрат с белой «L».

	Настройки сохраняются в файл MiniMenu_settings.json, если исполнитель
	поддерживает функции isfile/readfile/writefile. Если нет — работают до конца сессии.
	Пасхалка: при частом открытии меню в углу экрана появляется «ошибка».
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local TextService = game:GetService("TextService")

-- ============================================================
-- 0. Встроенный модуль Shared (переводы, цвета, настройки)
-- ============================================================

local Shared = (function()
--[[
	MiniMenuShared (ModuleScript in ReplicatedStorage)

	Общие данные и чистые функции для клиента и сервера:
	- версия и имена DataStore/удалённых объектов;
	- настройки по умолчанию, пресеты и переводы;
	- валидация настроек;
	- функции работы с цветом (HEX, HSV, контрастный текст).
]]

local Shared = {}

Shared.VERSION = "0.3.9"

Shared.REMOTE_FOLDER_NAME = "MiniMenuRemotes"
Shared.GET_SETTINGS_NAME = "GetSettings"
Shared.SAVE_SETTINGS_NAME = "SaveSettings"

Shared.DATASTORE_NAME = "MiniMenuSettings_v1"
Shared.DATASTORE_KEY_PREFIX = "User_"

-- Задержка на клиенте перед отправкой сохранения (сек).
Shared.SAVE_DEBOUNCE = 0.35
-- Минимальный интервал между записями в DataStore для одного игрока (сек).
Shared.MIN_SAVE_INTERVAL = 1.0

Shared.DEFAULT_SETTINGS = {
	accent = "#000000", -- чёрный цвет меню по умолчанию
	language = "en", -- английский по умолчанию; сохранённые настройки переопределяют язык
}

Shared.PRESETS = {
	"#8B5CF6", -- фиолетовый
	"#3B82F6", -- синий
	"#22D3EE", -- голубой
	"#10B981", -- изумрудный
	"#F97316", -- оранжевый
	"#EC4899", -- розовый
}

Shared.LANGUAGES = { "ru", "en", "uk" }

Shared.LANGUAGE_OPTIONS = {
	{ code = "ru", label = "Русский" },
	{ code = "en", label = "English" },
	{ code = "uk", label = "Українська" },
}

Shared.STRINGS = {
	ru = {
		title = "Loneliness Script",
		["tabs.home"] = "Главная",
		["tabs.newfarm"] = "New AutoFarm BETA",
		["tabs.pulse"] = "Pulse FARM",
		["tabs.legit"] = "Legit Farm",
		["tabs.other"] = " Другие скрипты",
		["tabs.settings"] = "Настройки",
		["tabs.social"] = "Соц сети",
		menuButton = "Меню",
		["hint.bugReport"] = "Нашли ошибку или баг? Напишите нам в Discord: acrilliss, сообщения принимаются 24/7",

		["status.saved"] = "Сохранено",
		["status.saving"] = "Сохранение…",
		["status.error"] = "Не удалось сохранить",
		["status.sessionOnly"] = "Только на эту сессию",

		["color.title"] = "Цвет меню",
		["color.hint"] = "Акцент для вкладок, переключателей и ползунков",
		["color.custom"] = "Свой цвет",
		["slider.hue"] = "Тон",
		["slider.saturation"] = "Насыщенность",
		["slider.brightness"] = "Яркость",

		["language.title"] = "Язык",
		["language.hint"] = "Язык интерфейса меняется сразу",

		["egg.title"] = "Ошибка",
		["egg.body"] = "Бля а может хавтит дрочить эту ебанную кнопку далбаеб??",
	},
	en = {
		title = "Loneliness Script",
		["tabs.home"] = "Home",
		["tabs.newfarm"] = "New AutoFarm BETA",
		["tabs.pulse"] = "Pulse FARM",
		["tabs.legit"] = "Legit Farm",
		["tabs.other"] = "Other scripts",
		["tabs.settings"] = "Settings",
		["tabs.social"] = "Socials",
		menuButton = "Menu",
		["hint.bugReport"] = "Found a bug? Message us on Discord: acrilliss, messages are accepted 24/7",

		["status.saved"] = "Saved",
		["status.saving"] = "Saving…",
		["status.error"] = "Couldn't save",
		["status.sessionOnly"] = "This session only",

		["color.title"] = "Menu color",
		["color.hint"] = "Accent for tabs, switches, and sliders",
		["color.custom"] = "Custom color",
		["slider.hue"] = "Hue",
		["slider.saturation"] = "Saturation",
		["slider.brightness"] = "Brightness",

		["language.title"] = "Language",
		["language.hint"] = "Interface language changes instantly",

		["egg.title"] = "Error",
		["egg.body"] = "Бля а может хавтит дрочить эту ебанную кнопку далбаеб??",
	},
	uk = {
		title = "Loneliness Script",
		["tabs.home"] = "Головна",
		["tabs.newfarm"] = "New AutoFarm BETA",
		["tabs.pulse"] = "Pulse FARM",
		["tabs.legit"] = "Legit Farm",
		["tabs.other"] = "Інші скрипти",
		["tabs.settings"] = "Налаштування",
		["tabs.social"] = "Соцмережі",
		menuButton = "Меню",
		["hint.bugReport"] = "Знайшли помилку або баг? Напишіть нам у Discord: acrilliss, повідомлення приймаються 24/7",

		["status.saved"] = "Збережено",
		["status.saving"] = "Збереження…",
		["status.error"] = "Не вдалося зберегти",
		["status.sessionOnly"] = "Лише на цю сесію",

		["color.title"] = "Колір меню",
		["color.hint"] = "Акцент для вкладок, перемикачів і повзунків",
		["color.custom"] = "Свій колір",
		["slider.hue"] = "Тон",
		["slider.saturation"] = "Насиченість",
		["slider.brightness"] = "Яскравість",

		["language.title"] = "Мова",
		["language.hint"] = "Мова інтерфейсу змінюється одразу",

		["egg.title"] = "Помилка",
		["egg.body"] = "Бля а может хавтит дрочить эту ебанную кнопку далбаеб??",
	},
}

local DARK_TEXT = Color3.fromRGB(11, 16, 32)
local WHITE = Color3.new(1, 1, 1)

function Shared.isValidLanguage(language)
	return type(language) == "string" and Shared.STRINGS[language] ~= nil
end

function Shared.translate(language, key)
	local languageStrings = Shared.STRINGS[language] or Shared.STRINGS.ru
	return languageStrings[key] or Shared.STRINGS.ru[key] or key
end

-- Приводит цвет к виду "#RRGGBB". Возвращает nil, если строка не является HEX-цветом.
function Shared.normalizeHex(value)
	if type(value) ~= "string" then
		return nil
	end
	local trimmed = string.match(value, "^%s*(.-)%s*$")
	if not string.match(trimmed, "^#?%x%x%x%x%x%x$") then
		return nil
	end
	if string.sub(trimmed, 1, 1) ~= "#" then
		trimmed = "#" .. trimmed
	end
	return string.upper(trimmed)
end

function Shared.sanitizeSettings(raw, fallback)
	local base = fallback or Shared.DEFAULT_SETTINGS
	local result = {
		accent = Shared.normalizeHex(base.accent) or Shared.DEFAULT_SETTINGS.accent,
		language = Shared.isValidLanguage(base.language) and base.language or Shared.DEFAULT_SETTINGS.language,
	}

	if type(raw) == "table" then
		local accent = Shared.normalizeHex(raw.accent)
		if accent then
			result.accent = accent
		end
		if Shared.isValidLanguage(raw.language) then
			result.language = raw.language
		end
	end

	return result
end

function Shared.settingsEqual(a, b)
	return type(a) == "table"
		and type(b) == "table"
		and a.accent == b.accent
		and a.language == b.language
end

function Shared.hexToColor3(hex)
	local normalized = Shared.normalizeHex(hex) or Shared.DEFAULT_SETTINGS.accent
	return Color3.fromHex(normalized)
end

function Shared.color3ToHex(color)
	local r = math.clamp(math.floor(color.R * 255 + 0.5), 0, 255)
	local g = math.clamp(math.floor(color.G * 255 + 0.5), 0, 255)
	local b = math.clamp(math.floor(color.B * 255 + 0.5), 0, 255)
	return string.format("#%02X%02X%02X", r, g, b)
end

-- Возвращает h (0..1), s (0..1), v (0..1).
function Shared.rgbToHsv(r, g, b)
	local maximum = math.max(r, g, b)
	local minimum = math.min(r, g, b)
	local delta = maximum - minimum

	local h = 0
	if delta > 1e-7 then
		if maximum == r then
			h = ((g - b) / delta) % 6
		elseif maximum == g then
			h = (b - r) / delta + 2
		else
			h = (r - g) / delta + 4
		end
		h /= 6
	end

	local s = if maximum <= 1e-7 then 0 else delta / maximum
	return h, s, maximum
end

function Shared.hsvToColor3(h, s, v)
	h = (h or 0) % 1
	s = math.clamp(s or 0, 0, 1)
	v = math.clamp(v or 0, 0, 1)

	local c = v * s
	local hp = h * 6
	local x = c * (1 - math.abs(hp % 2 - 1))

	local r, g, b = 0, 0, 0
	if hp < 1 then
		r, g, b = c, x, 0
	elseif hp < 2 then
		r, g, b = x, c, 0
	elseif hp < 3 then
		r, g, b = 0, c, x
	elseif hp < 4 then
		r, g, b = 0, x, c
	elseif hp < 5 then
		r, g, b = x, 0, c
	else
		r, g, b = c, 0, x
	end

	local m = v - c
	return Color3.new(r + m, g + m, b + m)
end

local function linearizeChannel(channel)
	if channel <= 0.03928 then
		return channel / 12.92
	end
	return ((channel + 0.055) / 1.055) ^ 2.4
end

function Shared.relativeLuminance(color)
	return 0.2126 * linearizeChannel(color.R)
		+ 0.7152 * linearizeChannel(color.G)
		+ 0.0722 * linearizeChannel(color.B)
end

-- Цвет текста/иконок поверх заливки акцентным цветом.
function Shared.getContrastTextColor(color)
	if Shared.relativeLuminance(color) > 0.19 then
		return DARK_TEXT
	end
	return WHITE
end

-- Достаточно светлый вариант акцента для текста/иконок на тёмном фоне.
function Shared.getAccentTextColor(color)
	local luminance = Shared.relativeLuminance(color)
	local mix = 0.28 + (1 - math.clamp(luminance / 0.45, 0, 1)) * 0.52
	return color:Lerp(WHITE, mix)
end

return Shared
end)()

-- ============================================================
-- 0.1. Shared.ExecutorCompat — единый слой совместимости с исполнителями
-- ============================================================
-- Real, Delta, Solara, Fluxus, Synapse и другие по-разному отдают функции
-- (глобально, только в getgenv(), в библиотеках syn/fluxus/krnl/delta/http),
-- а часть API (gethui, CoreGui, VirtualUser, firetouchinterest, файлы, HTTP)
-- может отсутствовать. Здесь всё ищется один раз и вызывается через pcall,
-- чтобы скрипт не падал и мог понятно деградировать.

Shared.ExecutorCompat = {}
do
	local fallbackEnv = {}
	local cachedEnv

	local function isEnvLike(value)
		if type(value) ~= "table" and type(value) ~= "userdata" then
			return false
		end
		local ok = pcall(function()
			return value.__minimenu_probe
		end)
		return ok
	end

	local function readKey(container, key)
		if container == nil then
			return nil
		end
		local ok, value = pcall(function()
			return container[key]
		end)
		if ok then
			return value
		end
		return nil
	end

	local function rawGetgenv()
		local ok, value = pcall(function()
			if type(getgenv) == "function" then
				return getgenv()
			end
			return nil
		end)
		if ok and isEnvLike(value) then
			return value
		end
		local getter = readKey(_G, "getgenv")
		if type(getter) == "function" then
			local ok2, env = pcall(getter)
			if ok2 and isEnvLike(env) then
				return env
			end
		end
		return nil
	end

	function Shared.ExecutorCompat.getenv()
		if cachedEnv then
			return cachedEnv
		end
		local env = rawGetgenv()
		if not env then
			env = isEnvLike(_G) and _G or fallbackEnv
		end
		cachedEnv = env
		return env
	end

	local function envSources()
		local list = {}
		local env = Shared.ExecutorCompat.getenv()
		list[1] = env
		if _G ~= env and isEnvLike(_G) then
			list[2] = _G
		end
		return list
	end

	local LIBRARY_NAMES = { "syn", "fluxus", "krnl", "delta", "http", "Hydroxide", "Krnl", "Fluxus" }

	local function findFunction(names, allowLibraries)
		local sources = envSources()
		for _, name in ipairs(names) do
			for _, source in ipairs(sources) do
				local value = readKey(source, name)
				if type(value) == "function" then
					return value
				end
			end
		end
		if allowLibraries == false then
			return nil
		end
		for _, libraryName in ipairs(LIBRARY_NAMES) do
			local library
			for _, source in ipairs(sources) do
				local value = readKey(source, libraryName)
				if type(value) == "table" or type(value) == "userdata" then
					library = value
					break
				end
			end
			if library ~= nil then
				for _, name in ipairs(names) do
					local value = readKey(library, name)
					if type(value) == "function" then
						return value
					end
				end
			end
		end
		return nil
	end

	Shared.ExecutorCompat.findFunction = findFunction

	local identifyFn = findFunction({ "identifyexecutor", "getexecutorname", "getexploitname" }, false)
	local identityCache
	function Shared.ExecutorCompat.identity()
		if identityCache then
			return identityCache[1], identityCache[2]
		end
		local name, version = "Unknown", ""
		if identifyFn then
			local ok, rawName, rawVersion = pcall(identifyFn)
			if ok and rawName ~= nil then
				name = tostring(rawName)
				if rawVersion ~= nil then
					version = tostring(rawVersion)
				end
			end
		end
		identityCache = { name, version }
		return name, version
	end

	-- Файловые API
	local rawIsFile = findFunction({ "isfile" }, false)
	local rawReadFile = findFunction({ "readfile" }, false)
	local rawWriteFile = findFunction({ "writefile" }, false)
	local rawIsFolder = findFunction({ "isfolder", "isdir" }, false)
	local rawMakeFolder = findFunction({ "makefolder", "mkdir" }, false)

	function Shared.ExecutorCompat.hasFileApi()
		return rawIsFile ~= nil and rawReadFile ~= nil and rawWriteFile ~= nil
	end

	function Shared.ExecutorCompat.isfile(path)
		if not rawIsFile or type(path) ~= "string" then
			return false
		end
		local ok, result = pcall(rawIsFile, path)
		return ok and result == true
	end

	function Shared.ExecutorCompat.readfile(path)
		if not rawReadFile or type(path) ~= "string" then
			return nil
		end
		local ok, result = pcall(rawReadFile, path)
		if ok and type(result) == "string" then
			return result
		end
		return nil
	end

	function Shared.ExecutorCompat.writefile(path, data)
		if not rawWriteFile or type(path) ~= "string" or type(data) ~= "string" then
			return false
		end
		local ok, result = pcall(rawWriteFile, path, data)
		return ok and result ~= false
	end

	function Shared.ExecutorCompat.isfolder(path)
		if not rawIsFolder or type(path) ~= "string" then
			return false
		end
		local ok, result = pcall(rawIsFolder, path)
		return ok and result == true
	end

	function Shared.ExecutorCompat.makefolder(path)
		if not rawMakeFolder or type(path) ~= "string" then
			return false
		end
		local ok, result = pcall(rawMakeFolder, path)
		return ok and result ~= false
	end

	function Shared.ExecutorCompat.ensureFolder(path)
		if not rawMakeFolder or type(path) ~= "string" or path == "" then
			return false
		end
		if rawIsFolder and Shared.ExecutorCompat.isfolder(path) then
			return true
		end
		return Shared.ExecutorCompat.makefolder(path)
	end

	-- getcustomasset / getsynasset
	local rawGetCustomAsset = findFunction({ "getcustomasset", "getsynasset" })
	function Shared.ExecutorCompat.hasCustomAsset()
		return rawGetCustomAsset ~= nil
	end

	function Shared.ExecutorCompat.getcustomasset(path)
		if not rawGetCustomAsset or type(path) ~= "string" then
			return nil
		end
		local ok, asset = pcall(rawGetCustomAsset, path)
		if ok and type(asset) == "string" and #asset > 0 then
			return asset
		end
		return nil
	end

	-- HTTP-запросы (syn.request / http_request / request / http.request)
	local rawHttpRequest
	local function getHttpRequest()
		if not rawHttpRequest then
			rawHttpRequest = findFunction({ "http_request", "request" })
		end
		return rawHttpRequest
	end
	function Shared.ExecutorCompat.hasHttp()
		return getHttpRequest() ~= nil
	end

	function Shared.ExecutorCompat.httpRequest(options)
		local request = getHttpRequest()
		if not request then
			return false, "no http api"
		end
		local ok, response = pcall(request, options)
		if not ok then
			return false, tostring(response)
		end
		if type(response) ~= "table" then
			return false, tostring(response)
		end
		local status = tonumber(response.StatusCode or response.status or response.Status or 0) or 0
		return status >= 200 and status < 300, status
	end

	-- firetouchinterest(toucher, touched, state): state = 1 (касание) / 0 (отпускание),
	-- оба аргумента обязаны быть BasePart (требование Real и др.).
	-- Ищем лениво: некоторые исполнители подгружают функции уже после старта скрипта.
	local rawTouch
	local function getTouch()
		if not rawTouch then
			rawTouch = findFunction({ "firetouchinterest" })
		end
		return rawTouch
	end
	function Shared.ExecutorCompat.hasTouch()
		return getTouch() ~= nil
	end

	local function isLiveBasePart(value)
		if value == nil then
			return false
		end
		local ok, result = pcall(function()
			return typeof(value) == "Instance" and value:IsA("BasePart") and value.Parent ~= nil
		end)
		return ok and result == true
	end

	function Shared.ExecutorCompat.fireTouch(toucher, touched, state)
		local fire = getTouch()
		if not fire then
			return false
		end
		if not isLiveBasePart(toucher) or not isLiveBasePart(touched) then
			return false
		end
		local numericState = 0
		if state == true or (type(state) == "number" and state > 0.5) then
			numericState = 1
		end
		local ok = pcall(fire, toucher, touched, numericState)
		return ok == true
	end

	-- Полное касание: сначала state 0, затем state 1.
	-- part — цель (монета/часть жертвы), toucher — часть персонажа/ножа.
	function Shared.ExecutorCompat.touch(part, toucher)
		if not Shared.ExecutorCompat.fireTouch(toucher, part, 0) then
			return false
		end
		Shared.ExecutorCompat.fireTouch(toucher, part, 1)
		return true
	end

	-- Скрытый родитель GUI: gethui() / get_hidden_gui() → CoreGui → PlayerGui.
	local rawGetHiddenGui = findFunction({ "gethui", "get_hidden_gui", "gethiddenui", "gethiddengui", "get_hidden_ui" })

	function Shared.ExecutorCompat.gethui()
		if not rawGetHiddenGui then
			return nil
		end
		local ok, value = pcall(rawGetHiddenGui)
		if ok and value ~= nil and typeof(value) == "Instance" then
			return value
		end
		return nil
	end

	function Shared.ExecutorCompat.hasGethui()
		return rawGetHiddenGui ~= nil
	end

	function Shared.ExecutorCompat.coreGui()
		local ok, value = pcall(function()
			return game:GetService("CoreGui")
		end)
		if ok and value ~= nil then
			return value
		end
		return nil
	end

	local rawProtect = findFunction({ "protect_gui", "protectgui" })
	function Shared.ExecutorCompat.protectGui(gui)
		if not rawProtect or gui == nil then
			return false
		end
		local ok = pcall(rawProtect, gui)
		return ok == true
	end

	function Shared.ExecutorCompat.virtualUser()
		local ok, service = pcall(function()
			return game:GetService("VirtualUser")
		end)
		if ok and service ~= nil then
			return service
		end
		return nil
	end

	local rawMouseClick = findFunction({ "mouse1click" })
	local rawMousePress = findFunction({ "mouse1press" })
	local rawMouseRelease = findFunction({ "mouse1release" })
	function Shared.ExecutorCompat.clickMouse()
		local used = false
		if rawMouseClick then
			local ok = pcall(rawMouseClick)
			used = used or ok
		end
		if rawMousePress and rawMouseRelease then
			local ok1 = pcall(rawMousePress)
			local ok2 = pcall(rawMouseRelease)
			used = used or (ok1 and ok2)
		end
		return used
	end

	function Shared.ExecutorCompat.describe()
		return {
			touch = Shared.ExecutorCompat.hasTouch(),
			http = Shared.ExecutorCompat.hasHttp(),
			files = Shared.ExecutorCompat.hasFileApi(),
			gethui = rawGetHiddenGui ~= nil,
			customAsset = rawGetCustomAsset ~= nil,
			virtualUser = Shared.ExecutorCompat.virtualUser() ~= nil,
			identify = identifyFn ~= nil,
		}
	end
end

-- Имя исполнителя и доступность ключевых API — в консоль при старте.
do
	local executorName, executorVersion = Shared.ExecutorCompat.identity()
	local api = Shared.ExecutorCompat.describe()
	print(string.format(
		"[MiniMenu] Исполнитель: %s%s | API: touch=%s, http=%s, files=%s, gethui=%s, customasset=%s, VirtualUser=%s",
		executorName,
		executorVersion ~= "" and (" v" .. executorVersion) or "",
		api.touch and "да" or "нет",
		api.http and "да" or "нет",
		api.files and "да" or "нет",
		api.gethui and "да" or "нет",
		api.customAsset and "да" or "нет",
		api.virtualUser and "да" or "нет"
	))
end

-- ============================================================
-- 1. Локальное сохранение настроек (файл исполнителя, если доступен)
-- ============================================================

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local camera = workspace.CurrentCamera
while not camera do
	task.wait()
	camera = workspace.CurrentCamera
end

local SETTINGS_FILE = "MiniMenu_settings.json"
local hasFileApi = Shared.ExecutorCompat.hasFileApi()

local saveRemote = nil
local settings = table.clone(Shared.DEFAULT_SETTINGS)
local fetchOk = false
local storageAvailable = false

if hasFileApi then
	if Shared.ExecutorCompat.isfile(SETTINGS_FILE) then
		local content = Shared.ExecutorCompat.readfile(SETTINGS_FILE)
		if type(content) == "string" and #content > 0 then
			local decodeOk, decoded = pcall(function()
				return HttpService:JSONDecode(content)
			end)
			if decodeOk and type(decoded) == "table" then
				settings = Shared.sanitizeSettings(decoded, Shared.DEFAULT_SETTINGS)
			end
		end
	end

	saveRemote = {
		InvokeServer = function(_, payload)
			local writeOk = Shared.ExecutorCompat.writefile(SETTINGS_FILE, HttpService:JSONEncode(payload))
			if writeOk then
				return { ok = true }
			end
			return { ok = false, reason = "writefile недоступен или вернул ошибку" }
		end,
	}

	fetchOk = true
	storageAvailable = true
end

-- Снимаем старые привязки клавиш, если скрипт запущен повторно.
pcall(function()
	ContextActionService:UnbindAction("MiniMenuToggle")
	ContextActionService:UnbindAction("MiniMenuClose")
end)

-- ============================================================
-- 2. Константы оформления
-- ============================================================

local PANEL_W = 560
local PANEL_H = 484
local PANEL_PADDING = 24
local CONTENT_TOP = 138
local CONTENT_W = PANEL_W - PANEL_PADDING * 2 -- 512
local CONTENT_H = PANEL_H - CONTENT_TOP - 20 -- 326

-- Пользовательский масштаб панели: при первом открытии панель сразу уменьшена до 80% базового размера.
local DEFAULT_USER_SCALE = 0.8
local MIN_USER_SCALE = 0.5
local MAX_USER_SCALE = 1.5

local TAB_TOP = 74
local TAB_H = 48
local TAB_W = CONTENT_W
local TAB_PAD = 4
local TAB_SLOT_W = (TAB_W - TAB_PAD * 2) / 7 -- 72 (7 вкладок)

local TRACK_X = 102
local TRACK_W = 350
local SLIDER_PAD = 9

local LANG_PAD = 4
local LANG_SLOT_W = (CONTENT_W - LANG_PAD * 2) / 3 -- 168

local COLORS = {
	white = Color3.fromRGB(255, 255, 255),
	text = Color3.fromRGB(244, 246, 255),
	textSoft = Color3.fromRGB(184, 193, 219),
	textMuted = Color3.fromRGB(141, 151, 181),
	textFaint = Color3.fromRGB(124, 135, 168),
	tabIdle = Color3.fromRGB(169, 178, 204),
	tabHover = Color3.fromRGB(224, 231, 250),
	icon = Color3.fromRGB(210, 218, 238),
	keyText = Color3.fromRGB(199, 208, 232),
	backdrop = Color3.fromRGB(3, 5, 12),
}

local STATUS_COLORS = {
	saved = Color3.fromRGB(134, 239, 172),
	saving = Color3.fromRGB(252, 211, 77),
	error = Color3.fromRGB(252, 165, 165),
	sessionOnly = Color3.fromRGB(148, 163, 184),
}

local SLIDER_LABEL_KEYS = {
	h = "slider.hue",
	s = "slider.saturation",
	v = "slider.brightness",
}

local TAB_ORDER = { "home", "pulse", "newfarm", "legit", "other", "settings", "social" }
local TAB_INDEX = { home = 1, pulse = 2, newfarm = 3, legit = 4, other = 5, settings = 6, social = 7 }

local HUE_SEQUENCE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
	ColorSequenceKeypoint.new(1 / 6, Color3.fromRGB(255, 255, 0)),
	ColorSequenceKeypoint.new(2 / 6, Color3.fromRGB(0, 255, 0)),
	ColorSequenceKeypoint.new(3 / 6, Color3.fromRGB(0, 255, 255)),
	ColorSequenceKeypoint.new(4 / 6, Color3.fromRGB(0, 0, 255)),
	ColorSequenceKeypoint.new(5 / 6, Color3.fromRGB(255, 0, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
})

local currentAccent = Shared.hexToColor3(settings.accent)
local currentContrast = Shared.getContrastTextColor(currentAccent)
local currentAccentText = Shared.getAccentTextColor(currentAccent)

local hsv = {}
do
	local h, sat, val = Shared.rgbToHsv(currentAccent.R, currentAccent.G, currentAccent.B)
	hsv.h, hsv.s, hsv.v = h, sat, val
end

local activeTab = "home"
local saveStatus = "saved"

-- ============================================================
-- 3. Вспомогательные функции: создание объектов и твины
-- ============================================================

local UI = {}
function UI.corner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = if typeof(radius) == "number" then UDim.new(0, radius) else radius
	c.Parent = parent
	return c
end

function UI.stroke(parent, color, transparency, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or COLORS.white
	s.Transparency = transparency or 0.88
	s.Thickness = thickness or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function UI.colorSequence(points)
	local keypoints = {}
	for _, point in ipairs(points) do
		table.insert(keypoints, ColorSequenceKeypoint.new(point[1], point[2]))
	end
	return ColorSequence.new(keypoints)
end

function UI.transparencySequence(points)
	local keypoints = {}
	for _, point in ipairs(points) do
		table.insert(keypoints, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	return NumberSequence.new(keypoints)
end

function UI.addGradient(parent, colors, transparencyPoints, rotation)
	local g = Instance.new("UIGradient")
	g.Color = colors or ColorSequence.new(COLORS.white)
	g.Transparency = if transparencyPoints then UI.transparencySequence(transparencyPoints) else NumberSequence.new(0)
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

function UI.newFrame(props)
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	for key, value in pairs(props) do
		if key ~= "Parent" then
			f[key] = value
		end
	end
	f.Parent = props.Parent -- Parent ставим последним: меньше пересчётов при создании
	return f
end

function UI.newLabel(props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Font = Enum.Font.Gotham
	l.TextColor3 = COLORS.text
	l.TextSize = 14
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	for key, value in pairs(props) do
		if key ~= "Parent" then
			l[key] = value
		end
	end
	l.Parent = props.Parent
	return l
end

function UI.newButton(props)
	local b = Instance.new("TextButton")
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.BorderSizePixel = 0
	b.Text = ""
	b.Font = Enum.Font.GothamMedium
	b.TextColor3 = COLORS.text
	b.TextXAlignment = Enum.TextXAlignment.Center
	b.TextYAlignment = Enum.TextYAlignment.Center
	b.TextSize = 14
	for key, value in pairs(props) do
		if key ~= "Parent" then
			b[key] = value
		end
	end
	b.Parent = props.Parent
	return b
end

-- Твины переиспользуются: одинаковые анимации не создают новые Tween и TweenInfo.
-- Всё в одной таблице Tw: не тратим регистры основного чанка.
local Tw = {
	active = setmetatable({}, { __mode = "k" }),
	cache = setmetatable({}, { __mode = "k" }),
	infos = {},
	maxCached = 24,
}

function Tw.info(duration, style, direction)
	local key = duration .. "|" .. style.Name .. "|" .. direction.Name
	local info = Tw.infos[key]
	if not info then
		info = TweenInfo.new(duration, style, direction)
		Tw.infos[key] = info
	end
	return info
end

function Tw.cancel(obj, prop)
	local perObject = Tw.active[obj]
	if not perObject then
		return
	end
	local entry = perObject[prop]
	if entry then
		perObject[prop] = nil
		if entry.tween.PlaybackState == Enum.PlaybackState.Playing then
			entry.tween:Cancel()
		end
	end
end

function Tw.isActive(obj, prop)
	local perObject = Tw.active[obj]
	return perObject ~= nil and perObject[prop] ~= nil
end

function Tw.set(obj, prop, value)
	Tw.cancel(obj, prop)
	if obj[prop] ~= value then
		obj[prop] = value
	end
end

function Tw.tween(obj, prop, value, duration, style, direction)
	duration = duration or 0.25
	style = style or Enum.EasingStyle.Quad
	direction = direction or Enum.EasingDirection.Out

	local perObject = Tw.active[obj]
	if not perObject then
		perObject = {}
		Tw.active[obj] = perObject
	end

	local old = perObject[prop]
	if old then
		perObject[prop] = nil
		if old.tween.PlaybackState == Enum.PlaybackState.Playing then
			old.tween:Cancel()
		end
	end

	local cache = Tw.cache[obj]
	if not cache then
		cache = { count = 0 }
		Tw.cache[obj] = cache
	end

	local cacheKey = prop .. "|" .. duration .. "|" .. style.Name .. "|" .. direction.Name .. "|" .. tostring(value)
	local entry = cache[cacheKey]
	if not entry then
		local tween = TweenService:Create(obj, Tw.info(duration, style, direction), { [prop] = value })
		entry = { tween = tween }
		tween.Completed:Connect(function(state)
			if state ~= Enum.PlaybackState.Completed then
				return
			end
			-- Если этот же твин уже перезапущен, старое событие не должно сбрасывать активность.
			if tween.PlaybackState == Enum.PlaybackState.Playing then
				return
			end
			if perObject[prop] == entry then
				perObject[prop] = nil
			end
		end)
		if cache.count < Tw.maxCached then
			cache[cacheKey] = entry
			cache.count += 1
		end
	end

	perObject[prop] = entry
	entry.tween:Play()
	return entry.tween
end

local function tr(key)
	return Shared.translate(settings.language, key)
end

-- ============================================================
-- 3.2. Мост для перенесённых вкладок и автофармов
-- ============================================================

-- Одна таблица-мост, чтобы не тратить локальные регистры основного чанка
-- (их и так почти 200). Перенесённые вкладки забирают её поля как локальные
-- переменные, а акцент theme синхронизируется в applyTheme.
Shared.MigratedBridge = {
	theme = {
		background = Color3.fromRGB(14, 19, 38),
		surface = Color3.fromRGB(24, 32, 58),
		surfaceSoft = Color3.fromRGB(36, 46, 78),
		stroke = Color3.fromRGB(58, 70, 108),
		text = COLORS.text,
		muted = COLORS.textMuted,
		accent = currentAccent,
	},
	listeners = {},
	tweenFast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	tweenMed = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	players = Players,
	runService = RunService,
	tweenService = TweenService,
	userInputService = UserInputService,
	player = player,
	playerGui = playerGui,
	virtualUser = Shared.ExecutorCompat.virtualUser(),
}

-- ============================================================
-- 3.1. Определение устройства и разрешения экрана
-- ============================================================

local PHONE_MAX_SHORT_SIDE = 600 -- меньшая сторона экрана (px): меньше — телефон, больше — планшет

local function getViewportSize()
	local viewport = camera.ViewportSize
	return Vector2.new(math.max(viewport.X, 1), math.max(viewport.Y, 1))
end

-- Возвращает "computer", "phone" или "tablet".
local function detectDeviceType()
	local touch = UserInputService.TouchEnabled == true
	local keyboard = UserInputService.KeyboardEnabled == true
	local mouse = UserInputService.MouseEnabled == true

	local preferred = nil
	pcall(function()
		preferred = UserInputService.PreferredInput
	end)

	local prefersTouch = preferred == Enum.PreferredInput.Touch
	local touchOnly = touch and not keyboard and not mouse
	-- Компьютер с тачскрином тоже имеет клавиатуру и мышь — считаем его компьютером.
	local hasDesktopInput = keyboard and mouse

	if hasDesktopInput or (not prefersTouch and not touchOnly) then
		return "computer"
	end

	local viewport = getViewportSize()
	if math.min(viewport.X, viewport.Y) < PHONE_MAX_SHORT_SIDE then
		return "phone"
	end
	return "tablet"
end

local deviceType = detectDeviceType()
local screenResolution = getViewportSize()
local viewportW = screenResolution.X
local viewportH = screenResolution.Y

-- ============================================================
-- 4. Построение интерфейса
-- ============================================================

-- Родитель GUI: gethui()/get_hidden_gui() → CoreGui → PlayerGui.
-- В мобильных исполнителях (например, Delta) CoreGui/gethui могут быть
-- недоступны — каждый вариант проверяется, при ошибке берётся следующий.
Shared.GuiHost = {}
do
	-- Локальный алиас живёт только внутри блока: не тратим регистр основного чанка.
	local GuiHost = Shared.GuiHost
	local Players = game:GetService("Players")

	function GuiHost.candidates()
		local list = {}
		local hidden = Shared.ExecutorCompat.gethui()
		if hidden then
			list[#list + 1] = hidden
		end
		local core = Shared.ExecutorCompat.coreGui()
		if core and core ~= hidden then
			list[#list + 1] = core
		end
		-- PlayerGui ищем сами: блок одинаково работает и в основном скрипте, и в ModuleScript.
		local playerGui
		local ok, player = pcall(function()
			return Players.LocalPlayer
		end)
		if ok and player then
			playerGui = player:FindFirstChildOfClass("PlayerGui")
			if not playerGui then
				local okWait, waited = pcall(function()
					return player:WaitForChild("PlayerGui", 5)
				end)
				if okWait then
					playerGui = waited
				end
			end
		end
		if playerGui then
			list[#list + 1] = playerGui
		end
		return list
	end

	function GuiHost.destroyOld(names)
		local seen = {}
		for _, parent in ipairs(GuiHost.candidates()) do
			if not seen[parent] then
				seen[parent] = true
				for _, name in ipairs(names) do
					local child = parent:FindFirstChild(name)
					while child do
						pcall(function()
							child:Destroy()
						end)
						child = parent:FindFirstChild(name)
					end
				end
			end
		end
	end

	function GuiHost.parent(gui)
		for _, parent in ipairs(GuiHost.candidates()) do
			local ok = pcall(function()
				gui.Parent = parent
			end)
			if ok and gui.Parent == parent then
				return parent
			end
		end
		return nil
	end
end

-- Чистим окна прошлых запусков во всех возможных родителях.
Shared.GuiHost.destroyOld({ "MiniMenu", "AntiAFK", "Rice" })

-- Убираем блюр, оставшийся от старых версий скрипта.
local oldBlur = Lighting:FindFirstChild("MiniMenuBlur")
if oldBlur then
	oldBlur:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MiniMenu"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 100
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Enabled = true
Shared.ExecutorCompat.protectGui(screenGui)

screenGui:SetAttribute("DeviceType", deviceType)
screenGui:SetAttribute("ScreenWidth", math.floor(screenResolution.X))
screenGui:SetAttribute("ScreenHeight", math.floor(screenResolution.Y))
print(string.format(
	"[MiniMenu] Устройство: %s, разрешение экрана: %dx%d",
	deviceType,
	math.floor(screenResolution.X),
	math.floor(screenResolution.Y)
))

-- ============================================================
-- 4.0. Угловой таймер автофарма
-- ============================================================
-- Один общий накопитель на все автофармы (Главная, Legit Farm, Pulse Auto Farm
-- вместе с MapFarm и 4 тумблера Role Farm). Не считает Anti AFK, Auto Prestige
-- и Auto Open. Когда активен хотя бы один источник — бейдж виден и время идёт;
-- когда выключены все — бейдж скрывается и таймер сбрасывается в 00:00.

Shared.MigratedBridge.farmTimer = {}
do
	local FarmTimer = Shared.MigratedBridge.farmTimer
	local sources = {}
	local running = false
	local elapsed = 0
	local displaySeconds = -1
	local lastClock = 0
	local badge, timeLabel, badgeDot, badgeStroke

	local function guiInset()
		local ok, inset = pcall(function()
			local topbar = GuiService.TopbarInset
			if topbar and typeof(topbar) == "Rect" then
				return Vector2.new(topbar.Min.X, topbar.Min.Y)
			end
		end)
		if ok and inset then
			return inset
		end
		local ok2, topLeft = pcall(function()
			return GuiService:GetGuiInset()
		end)
		if ok2 and typeof(topLeft) == "Vector2" then
			return topLeft
		end
		return Vector2.new(0, 0)
	end

	local function formatTime(total)
		local seconds = math.max(0, math.floor(total))
		local hours = math.floor(seconds / 3600)
		local minutes = math.floor((seconds % 3600) / 60)
		local secs = seconds % 60
		if hours > 0 then
			return string.format("%d:%02d:%02d", hours, minutes, secs)
		end
		return string.format("%02d:%02d", minutes, secs)
	end

	do
		local inset = guiInset()
		badge = UI.newFrame({
			Name = "FarmTimer",
			AnchorPoint = Vector2.new(0, 0),
			Position = UDim2.fromOffset(12 + inset.X, 12 + inset.Y),
			Size = UDim2.fromOffset(104, 30),
			BackgroundColor3 = Color3.fromRGB(14, 19, 38),
			BackgroundTransparency = 0.06,
			Visible = false,
			ZIndex = 40,
			Parent = screenGui,
		})
		UI.corner(badge, 15)
		badgeStroke = UI.stroke(badge, currentAccent, 0.35, 1)
		badgeDot = UI.newFrame({
			Name = "Dot",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(7, 7),
			BackgroundColor3 = currentAccent,
			ZIndex = 41,
			Parent = badge,
		})
		UI.corner(badgeDot, UDim.new(1, 0))
		timeLabel = UI.newLabel({
			Name = "Time",
			Position = UDim2.fromOffset(26, 0),
			Size = UDim2.new(1, -34, 1, 0),
			Text = "00:00",
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = COLORS.text,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 41,
			Parent = badge,
		})
	end

	local function refreshSources()
		local any = false
		for _, active in pairs(sources) do
			if active then
				any = true
				break
			end
		end
		if any and not running then
			running = true
			elapsed = 0
			displaySeconds = 0
			lastClock = os.clock()
			timeLabel.Text = "00:00"
			badge.Visible = true
		elseif not any and running then
			running = false
			elapsed = 0
			displaySeconds = -1
			timeLabel.Text = "00:00"
			badge.Visible = false
		end
	end

	-- Обновление времени: реальный dt с Heartbeat, без ручной накрутки.
	RunService.Heartbeat:Connect(function(stepDt)
		if not running then
			return
		end
		local now = os.clock()
		local dt = tonumber(stepDt) or 0
		if dt <= 0 or dt > 1 then
			dt = math.max(0, now - lastClock)
		end
		lastClock = now
		elapsed += dt
		local seconds = math.floor(elapsed)
		if seconds ~= displaySeconds then
			displaySeconds = seconds
			timeLabel.Text = formatTime(elapsed)
		end
	end)

	function FarmTimer.set(source, active)
		if type(source) ~= "string" or source == "" then
			return
		end
		local value = active == true
		if value then
			sources[source] = true
		else
			sources[source] = nil
		end
		refreshSources()
	end

	function FarmTimer.isActive(source)
		if source ~= nil then
			return sources[source] == true
		end
		return running
	end

	function FarmTimer.elapsed()
		return elapsed
	end

	function FarmTimer.format(total)
		return formatTime(total)
	end

	-- Для перекраски из applyTheme.
	FarmTimer.badge = badge
	FarmTimer.badgeDot = badgeDot
	FarmTimer.badgeStroke = badgeStroke
	FarmTimer.timeLabel = timeLabel
end

-- Прозрачный фон (закрывает меню только чистый клик/тап по нему).
-- Frame, а не TextButton: кнопка перехватывает нажатия мыши даже при Active = false,
-- а неактивный Frame не мешает вращать камеру при открытом меню.
local backdrop = Instance.new("Frame")
backdrop.Name = "Backdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.Position = UDim2.fromScale(0, 0)
backdrop.BackgroundColor3 = COLORS.backdrop
backdrop.BackgroundTransparency = 1
backdrop.BorderSizePixel = 0
backdrop.Active = false -- не перекрываем камеру: клики вне панели проходят в игру
backdrop.Visible = false
backdrop.ZIndex = 10
backdrop.Parent = screenGui

-- Корень панели: двигается и масштабируется целиком
local panelRoot = UI.newFrame({
	Name = "PanelRoot",
	Size = UDim2.fromOffset(PANEL_W, PANEL_H),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 24),
	Visible = false,
	ZIndex = 11,
	Parent = screenGui,
})

local panelScale = Instance.new("UIScale")
panelScale.Scale = 0.92
panelScale.Parent = panelRoot

local function makeGlow(name, extraX, extraY, radius, transparency, zIndex)
	local glow = UI.newFrame({
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, extraX, 1, extraY),
		BackgroundColor3 = currentAccent,
		BackgroundTransparency = transparency,
		ZIndex = zIndex,
		Parent = panelRoot,
	})
	UI.corner(glow, radius)
	return glow
end

local shadow = UI.newFrame({
	Name = "Shadow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 14),
	Size = UDim2.new(1, 4, 1, 6),
	BackgroundColor3 = Color3.fromRGB(0, 0, 0),
	BackgroundTransparency = 0.42,
	ZIndex = 0,
	Parent = panelRoot,
})
UI.corner(shadow, 26)

local glowFar = makeGlow("GlowFar", 64, 64, 40, 0.965, 1)
local glowMid = makeGlow("GlowMid", 32, 38, 32, 0.94, 2)
local glowNear = makeGlow("GlowNear", 12, 14, 27, 0.90, 3)

-- Стеклянная поверхность панели
local surface = UI.newFrame({
	Name = "Surface",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = COLORS.white,
	BackgroundTransparency = 0,
	Active = false, -- не перехватывает ввод: камера вращается и над панелью
	ZIndex = 4,
	Parent = panelRoot,
})
UI.corner(surface, 24)
Shared.MigratedBridge.surfaceGradient = UI.addGradient(
	surface,
	UI.colorSequence({
		{ 0, Color3.fromRGB(27, 36, 64) },
		{ 0.55, Color3.fromRGB(14, 19, 38) },
		{ 1, Color3.fromRGB(9, 12, 23) },
	}),
	{ { 0, 0.03 }, { 0.55, 0.07 }, { 1, 0.13 } },
	115
)
UI.stroke(surface, COLORS.white, 0.88, 1)

-- Заголовок: логотип
local brandMark = UI.newFrame({
	Name = "BrandMark",
	Position = UDim2.fromOffset(24, 21),
	Size = UDim2.fromOffset(36, 36),
	BackgroundColor3 = currentAccent,
	ClipsDescendants = true,
	ZIndex = 2,
	Parent = surface,
})
UI.corner(brandMark, 11)
UI.stroke(brandMark, COLORS.white, 0.85, 1)

local brandSheen = UI.newFrame({
	Name = "Sheen",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = COLORS.white,
	ZIndex = 4,
	Parent = brandMark,
})
UI.corner(brandSheen, 11)
UI.addGradient(brandSheen, ColorSequence.new(COLORS.white), { { 0, 0.72 }, { 0.55, 0.97 }, { 1, 1 } }, 90)

-- Логотип в шапке: чёрный квадрат с белой «L» (get_preview_url.jpg) встроен
-- в скрипт как base64. При первом запуске файл пишется в рабочую папку
-- исполнителя (MiniMenu/logo.jpg), затем getcustomasset возвращает ассет.
-- Если файловых API или getcustomasset нет — рисуем запасной чёрный квадрат с «L».
do
	local BRAND_LOGO_BASE64 = [=[/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAUDBAQEAwUEBAQFBQUGBwwIBwcHBw8LCwkMEQ8SEhEPERETFhwXExQaFRERGCEYGh0dHx8fExciJCIeJBweHx7/2wBDAQUFBQcGBw4ICA4eFBEUHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh4eHh7/wAARCAQABAADAREAAhEBAxEB/8QAHAABAQEBAQEBAQEAAAAAAAAAAAECCQYHAwUI/8QASBABAAECAwQFCAYIBAQHAAAAAAERQQMGIQIHCDEEdZWy0gUWFzhWscHREhUyN1FlGCcoRlVXhbM2QmGBR1KhoiIlRXGRlKP/xAAWAQEBAQAAAAAAAAAAAAAAAAAAAgH/xAAbEQEBAQEBAAMAAAAAAAAAAAAAARECEjJBQv/aAAwDAQACEQMRAD8A/wAaCQUAAyC0BQBINBoCUBQSgFAUYDQASACgSDUoNUSAyKWgFAKAoAAkAAAAGgwFAJQFGAxKCjQCgKAAAAJBoMABoMBSaAoAkAFAwGpQFAAABNAKAokFAkGgAAJQaoAkGgAAwAFAAkAGgwGgAAwGgwAAAAGg1NAKAokAABKClGAwABKCigFAUAASAAADQayDQAAAAAAAAAAAAAAAAAAAAJUFGA0AEgoAAAAAAAAAAAAAAAAAAAABNAUSACgAAASCgEoCgAAAAACQAUAAAAAAACQUAAADAAaAAAAAlAUASCgAAAAAAAAAAAAAAASlBSgAAAAAAAAAAAACQUCQEoKUAAAAAAAASCgAAAAAAAAAAAAAAE0BQAAAABIKAAASgKCUA0BQAAAATQFAEgoAAAAAAAAAAAoJABQAJBQAJABQAAAAAAAACWkFAAAABKAtBIKAABKUFKJBQCUBRINBoJABQAAAAAACWkFAAAAAoAJTQUaAokFAAAkAAAAoAKAAAAAAASwKAJBQAAAAACaAoAAAAAAAAAAAkFAAAkFAzAaAAAAAAAAAAAAAACQUACUsKUAEqCiQAUAAAAAAACQUAAAACQUAACQAUAlpBRIAKBIANwGAoAEgAAoAAABKAoAAAkFAAAAAAAAAAAAAAAwGgAkAkUAAAAlAKAagoAAAkFAkFAAAAAAAAAAAAAAkFAAAAAAAAAAAAAAkAAAFAAkFAAAAkAFAAAAkAFAAAAkFAAkFAAAAAkAAFAAAAAAkFAAAAAAAAAAAAkAAFAkFAAAAkAFAAAAAAJYFAAAAABKAoAAAAkAFAAAAAFYAAABLAoAAAJoCgAAAAAAAAAAAAAAAAAAAAAAAAAACQAUAAAAAAAAAAlgUAASCgAAAAAAAAAAAAAASCgAAAAAASCgAASCgSAAACgASCgSCgAAASCgASAlhSgAACQAUAAAAAAAAAAAACUsKUAASACgAAAAAAAAAAAAAAEtIKAAAAAJBQJBQJBQCWkFAAEgoAAAAEgMigGgBIAKAAAAAAAAAAAAAAAAAAAAAAAAAAAAAZBoAAAASAAAAACgSCgAAASAACgAAAAAAAASAACgSACgEtIKAAAAAAAAAAAAAAJBQAAAAAAJBQAAAAAAAAAAAAAAAAAAAJBQAAAAAAAAAAAAJAABQAAAAAAAAAAAAAAAAAAAAAAAAAACaAoAAAAAAkFAAAlNBSgCQUCQUAAAAAAAACQUAACQAAUAAAAAAAAAAACQUDMBgKSwKAAAAAAAAAAJABQAAJBQJABQAAAAAAAAJBQAAAJAZFNAACQUAAAACQAAUCQAAUAAACQAUAACQUAAAAAAAAAAACQAUAAAAAACQAAUAAACQAAUyDQAAAAAAkAAFAAAkFAAkFAAAAAAAAAAAAAAAAJYFAAAAAAAAAAEgoAAAAAAEgAoAAAAAAAAAAAAEgAoAAAAAAAAEgAMimhIKAAAAAAAAAAAAAAAAAAAAAAAAAAAAABIKAAABIKAAAABIKAAAAAAAAABIKAAAAAAAABICXFKAAAAAJBQAAAAAMSw1QAZBoAAAAAAAAAAAAAYDAUAAAAAACQUAACQUAAACQAUACQAAUCQAAAUACQAAUAAAAAAAAAACQAAUCQUAAACQUAAAACWRTQkAFAAAkFAAAAAkFAAAAAAAAAAAAkFAAkFAAAAAAAAAAAAAJQFAAAEgJYUoAAAAAAAAAAAAAAAAAAAxLDVAAAAEgoAAAAAEgAoAEgoEgoAAAAAAAAEgoAAAAAAAEgJYUoAkABKilAAEgAoAAEgoEgoAAAEgAAoAAAAAEgoAABLSCjAaAACQAUAAAyDQyA0AAEg0GgAAAAAAAkFJUC0goAkABLClAAAAAAAAAAAAAAEgAAoAAAAAAAAAAAAEgAAoAAAAAEgAAAoAAAAAEgoAAAAAAAAAEgoEgAoAAAAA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gAAAAAoAEgA2AwABLCiwKAAAAJABQJAAKgAAAugIAKBIAAABQUAugk0FIJAAAXQEFAkBdAQAUAugIAC6AaAgkFAkGgwAAAAABdBSCSkCgAF0EoAAAKABIAAKBKaCmtAQSAAAADQYUgUuglAAAAABQJAAAAAAAAAAAAAABQJAABQAAJAAAAABQJBQAJAAABQAAJSwpQAXQSgoEgoAAEgAAAAAAAoAAAAAAAAAAAAAAAAAEgAoEgAoEgoAAEgAAAAAAAAAAAoAAEgAAAoAEgAoEgAAoEgAAAAAAAoAEgAAALoKQAASAAAAAACgSAAAAAAAAAAAAAAAACgSACgSACkoCiQAAUAAAAAAAAAAAAAAAAAAAAAAACQUAAAAAAAAAAAAAAAAAAAAAAAAAAugIAAAAAAAAAAC0EoKAAAAAAAAAAAAAAAAAAAAKSAAAAAAAAABFwAAAAABIKAAAAABIBQUAAAAAAAAAAAACQAUAASAAAAAAAAAAAAAAAAAAAAAAABUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAASACgAAAASugpAAAAAAAAAAAAAIuAC6AaAgAFQAAAAAXQEABdAQAAAF0ApAIACxyBAAJAAAAAAAEgoAAAAAAAABdAQSACgAAF0AqJQUAACQAUAAAAAAAAuzIGgIAAAAAAAAAAAAC6AgLNAQAAF0BAAAAAXQEBdANAQF0BAAAAAAAXQEAAB/9k=]=]
	local BRAND_LOGO_BYTES = 19493

	local function decodeBase64(input)
	if type(input) ~= "string" or #input == 0 then
		return nil
	end
	local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local lookup = {}
	for index = 1, #alphabet do
		lookup[string.byte(alphabet, index)] = index - 1
	end
	local output = {}
	local length = 0
	local accumulator = 0
	local bits = 0
	for index = 1, #input do
		local value = lookup[string.byte(input, index)]
		if value ~= nil then
			-- Чистая арифметика без битовых операторов: работает в любой Luau.
			accumulator = accumulator * 64 + value
			bits += 6
			while bits >= 8 do
				bits -= 8
				local power = 2 ^ bits
				local byte = math.floor(accumulator / power)
				accumulator -= byte * power
				length += 1
				output[length] = string.char(byte)
			end
		end
	end
	return table.concat(output, "", 1, length)
end

	local brandFallback = UI.newFrame({
		Name = "LogoFallback",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(5, 5, 6),
		ZIndex = 3,
		Visible = true,
		Parent = brandMark,
	})
	UI.corner(brandFallback, 11)
	UI.newLabel({
		Name = "Letter",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.47),
		Size = UDim2.fromScale(1, 1),
		Text = "L",
		Font = Enum.Font.GothamBlack,
		TextSize = 22,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 4,
		Parent = brandFallback,
	})

	local brandImage = Instance.new("ImageLabel")
	brandImage.Name = "Logo"
	brandImage.Position = UDim2.fromOffset(0, 0)
	brandImage.Size = UDim2.fromScale(1, 1)
	brandImage.BackgroundTransparency = 1
	brandImage.BorderSizePixel = 0
	brandImage.ScaleType = Enum.ScaleType.Crop
	brandImage.ZIndex = 2
	brandImage.Image = ""
	brandImage.Visible = false
	brandImage.Parent = brandMark
	UI.corner(brandImage, 11)

	local function resolveBrandLogo()
		if not Shared.ExecutorCompat.hasCustomAsset() or not Shared.ExecutorCompat.hasFileApi() then
			return nil
		end
		local folder = "MiniMenu"
		local logoFile = folder .. "/logo.jpg"
		local existing = nil
		if Shared.ExecutorCompat.isfile(logoFile) then
			existing = Shared.ExecutorCompat.readfile(logoFile)
		end
		if type(existing) ~= "string" or #existing ~= BRAND_LOGO_BYTES then
			local bytes = decodeBase64(BRAND_LOGO_BASE64)
			if type(bytes) ~= "string" or #bytes ~= BRAND_LOGO_BYTES then
				return nil
			end
			Shared.ExecutorCompat.ensureFolder(folder)
			if not Shared.ExecutorCompat.writefile(logoFile, bytes) then
				return nil
			end
		end
		return Shared.ExecutorCompat.getcustomasset(logoFile)
	end

	local brandLogoAsset = resolveBrandLogo()
	if brandLogoAsset then
		brandImage.Image = brandLogoAsset
		brandImage.Visible = true
		brandFallback.Visible = false
	end
end

local titleLabel = UI.newLabel({
	Name = "Title",
	Position = UDim2.fromOffset(72, 19),
	Size = UDim2.fromOffset(300, 24),
	Text = "",
	Font = Enum.Font.GothamBold,
	TextSize = 20,
	TextColor3 = COLORS.text,
	Parent = surface,
})

local subtitleLabel = UI.newLabel({
	Name = "Subtitle",
	Position = UDim2.fromOffset(73, 43),
	Size = UDim2.fromOffset(220, 14),
	Text = "Updated 31.12.26",
	Font = Enum.Font.GothamMedium,
	TextSize = 10,
	TextColor3 = COLORS.textFaint,
	Parent = surface,
})

local statusLabel = UI.newLabel({
	Name = "Status",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -72, 0, 29),
	Size = UDim2.fromOffset(270, 18),
	Text = "",
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = STATUS_COLORS.sessionOnly,
	Parent = surface,
	ZIndex = 2,
})

-- Кнопка закрытия
local closeButton = UI.newButton({
	Name = "CloseButton",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 22),
	Size = UDim2.fromOffset(34, 34),
	BackgroundColor3 = COLORS.white,
	BackgroundTransparency = 0.94,
	Parent = surface,
	ZIndex = 3,
})
UI.corner(closeButton, 10)
UI.stroke(closeButton, COLORS.white, 0.92, 1)

local closeIcon = UI.newFrame({
	Name = "Icon",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(14, 14),
	Parent = closeButton,
})
for _, angle in ipairs({ 45, -45 }) do
	local bar = UI.newFrame({
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(14, 2),
		BackgroundColor3 = COLORS.icon,
		Rotation = angle,
		Parent = closeIcon,
	})
	UI.corner(bar, 1)
end

-- Зона перетаскивания панели: вся поверхность панели ниже интерактивных элементов по ZIndex,
-- поэтому панель можно тащить за заголовок и любые свободные места, а кнопки/вкладки/ползунки остаются кликабельными.
local dragArea = UI.newFrame({
	Name = "DragArea",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromScale(1, 1),
	Active = false, -- InputBegan работает и без Active, а ПКМ-камера не блокируется
	ZIndex = 1,
	Parent = surface,
})

-- Панель вкладок
local tabBar = UI.newFrame({
	Name = "TabBar",
	Position = UDim2.fromOffset(PANEL_PADDING, TAB_TOP),
	Size = UDim2.fromOffset(TAB_W, TAB_H),
	BackgroundColor3 = COLORS.white,
	BackgroundTransparency = 0.945,
	ZIndex = 2,
	Parent = surface,
})
UI.corner(tabBar, 14)
UI.stroke(tabBar, COLORS.white, 0.93, 1)

local tabPill = UI.newFrame({
	Name = "Pill",
	Position = UDim2.fromOffset(TAB_PAD, TAB_PAD),
	Size = UDim2.new(0, TAB_SLOT_W, 0, TAB_H - TAB_PAD * 2),
	BackgroundColor3 = currentAccent,
	ClipsDescendants = true,
	ZIndex = 1,
	Parent = tabBar,
})
UI.corner(tabPill, 11)
UI.stroke(tabPill, COLORS.white, 0.86, 1)

local tabPillSheen = UI.newFrame({
	Name = "Sheen",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = COLORS.white,
	ZIndex = 1,
	Parent = tabPill,
})
UI.corner(tabPillSheen, 11)
UI.addGradient(tabPillSheen, ColorSequence.new(COLORS.white), { { 0, 0.80 }, { 0.55, 0.96 }, { 1, 1 } }, 90)

local tabs = {}
for index, tabName in ipairs(TAB_ORDER) do
	local tabButton = UI.newButton({
		Name = tabName .. "Tab",
		Position = UDim2.fromOffset(TAB_PAD + (index - 1) * TAB_SLOT_W, TAB_PAD),
		Size = UDim2.new(0, TAB_SLOT_W, 0, TAB_H - TAB_PAD * 2),
		Text = "",
		Font = Enum.Font.GothamBold,
		TextScaled = true, -- автоподгонка под узкий слот (72 px)
		TextWrapped = true, -- «New AutoFarm BETA» переносится в две строки
		TextSize = 13,
		TextColor3 = if index == 1 then currentContrast else COLORS.tabIdle,
		Parent = tabBar,
		ZIndex = 2,
	})
	local textSizeConstraint = Instance.new("UITextSizeConstraint")
	textSizeConstraint.MaxTextSize = 13
	textSizeConstraint.MinTextSize = 6
	textSizeConstraint.Parent = tabButton
	tabs[tabName] = tabButton
end

-- Контентная область и страницы вкладок
local contentArea = UI.newFrame({
	Name = "Content",
	Position = UDim2.fromOffset(PANEL_PADDING, CONTENT_TOP),
	Size = UDim2.fromOffset(CONTENT_W, CONTENT_H),
	ZIndex = 2,
	Parent = surface,
})

local pages = {}
for index, tabName in ipairs(TAB_ORDER) do
	local page = Instance.new("CanvasGroup")
	page.Name = tabName .. "Page"
	page.Size = UDim2.fromScale(1, 1)
	page.Position = UDim2.fromScale(0, 0)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.GroupTransparency = if index == 1 then 0 else 1
	page.Visible = index == 1
	page.ZIndex = index
	page.Parent = contentArea
	pages[tabName] = page
end

-- Содержимое «Главной» и остальных перенесённых вкладок создаётся в разделе 10.

local settingsPage = pages.settings

-- --- Секция «Цвет меню» ---
local colorTitle = UI.newLabel({
	Name = "ColorTitle",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromOffset(280, 20),
	Text = "",
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = COLORS.text,
	Parent = settingsPage,
})

local colorHint = UI.newLabel({
	Name = "ColorHint",
	Position = UDim2.fromOffset(0, 22),
	Size = UDim2.fromOffset(480, 15),
	Text = "",
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = COLORS.textMuted,
	Parent = settingsPage,
})

local swatches = {}
for i, hex in ipairs(Shared.PRESETS) do
	local normalized = Shared.normalizeHex(hex)
	local swatchColor = Shared.hexToColor3(normalized)
	local swatchContrast = Shared.getContrastTextColor(swatchColor)

	local swatchButton = UI.newButton({
		Name = "Preset" .. i,
		Position = UDim2.fromOffset((i - 1) * 42, 45),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = COLORS.white,
		BackgroundTransparency = 1,
		Parent = settingsPage,
	})
	UI.corner(swatchButton, 11)
	local swatchRing = UI.stroke(swatchButton, COLORS.white, 1, 2)

	local swatchFill = UI.newFrame({
		Name = "Fill",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = swatchColor,
		BackgroundTransparency = 0,
		Parent = swatchButton,
	})
	UI.corner(swatchFill, 8)
	UI.stroke(swatchFill, COLORS.white, 0.82, 1)

	-- Галочка нарисована двумя полосками, чтобы не зависеть от шрифтовых символов.
	local check = UI.newFrame({
		Name = "Check",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(14, 14),
		Visible = false,
		Parent = swatchFill,
	})
	local checkShort = UI.newFrame({
		Name = "Short",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(5, 9),
		Size = UDim2.fromOffset(6, 2),
		BackgroundColor3 = swatchContrast,
		Rotation = 45,
		Parent = check,
	})
	UI.corner(checkShort, 1)
	local checkLong = UI.newFrame({
		Name = "Long",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(9.5, 7.5),
		Size = UDim2.fromOffset(9, 2),
		BackgroundColor3 = swatchContrast,
		Rotation = -45,
		Parent = check,
	})
	UI.corner(checkLong, 1)

	table.insert(swatches, {
		button = swatchButton,
		ring = swatchRing,
		fill = swatchFill,
		check = check,
		hex = normalized,
		color = swatchColor,
		selected = false,
	})
end

local customLabel = UI.newLabel({
	Name = "CustomLabel",
	Position = UDim2.fromOffset(0, 88),
	Size = UDim2.fromOffset(250, 18),
	Text = "",
	Font = Enum.Font.GothamMedium,
	TextSize = 13,
	TextColor3 = COLORS.textSoft,
	Parent = settingsPage,
})

local hexLabel = UI.newLabel({
	Name = "HexLabel",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 88),
	Size = UDim2.fromOffset(130, 18),
	Text = settings.accent,
	Font = Enum.Font.RobotoMono,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = currentAccentText,
	Parent = settingsPage,
})

-- --- Ползунки HSV ---
local sliders = {}
local sliderDefs = {
	{ key = "h", row = 0 },
	{ key = "s", row = 1 },
	{ key = "v", row = 2 },
}

for _, def in ipairs(sliderDefs) do
	local row = UI.newFrame({
		Name = "Row_" .. def.key,
		Position = UDim2.fromOffset(0, 111 + def.row * 31),
		Size = UDim2.fromOffset(CONTENT_W, 24),
		Parent = settingsPage,
	})

	local label = UI.newLabel({
		Name = "Label",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(98, 24),
		Text = "",
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextColor3 = COLORS.textSoft,
		Parent = row,
	})

	local hit = UI.newButton({
		Name = "Track",
		Position = UDim2.fromOffset(TRACK_X, 0),
		Size = UDim2.fromOffset(TRACK_W, 24),
		Parent = row,
		ZIndex = 2,
	})

	-- Дорожка уже зоны нажатия на SLIDER_PAD с каждой стороны:
	-- центр ползунка ходит ровно от левого края дорожки до правого.
	local rail = UI.newFrame({
		Name = "Rail",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, SLIDER_PAD, 0.5, 0),
		Size = UDim2.new(1, -SLIDER_PAD * 2, 0, 8),
		BackgroundColor3 = COLORS.white,
		BackgroundTransparency = 0,
		Parent = hit,
	})
	UI.corner(rail, UDim.new(1, 0))
	UI.stroke(rail, COLORS.white, 0.84, 1)

	local railGradient = Instance.new("UIGradient")
	railGradient.Rotation = 0
	if def.key == "h" then
		railGradient.Color = HUE_SEQUENCE
	else
		railGradient.Color = ColorSequence.new(COLORS.white)
	end
	railGradient.Parent = rail

	local handle = UI.newFrame({
		Name = "Handle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, SLIDER_PAD, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = COLORS.white,
		Parent = hit,
		ZIndex = 2,
	})
	UI.corner(handle, UDim.new(1, 0))
	local handleStroke = UI.stroke(handle, currentAccentText, 0, 3)

	local handleScale = Instance.new("UIScale")
	handleScale.Scale = 1
	handleScale.Parent = handle

	local valueLabel = UI.newLabel({
		Name = "Value",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(50, 24),
		Text = "",
		Font = Enum.Font.RobotoMono,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = COLORS.textMuted,
		Parent = row,
	})

	sliders[def.key] = {
		row = row,
		label = label,
		hit = hit,
		rail = rail,
		railGradient = railGradient,
		handle = handle,
		handleStroke = handleStroke,
		handleScale = handleScale,
		valueLabel = valueLabel,
		dragging = false,
	}
end

local divider = UI.newFrame({
	Name = "Divider",
	Position = UDim2.fromOffset(0, 210),
	Size = UDim2.fromOffset(CONTENT_W, 1),
	BackgroundColor3 = COLORS.white,
	BackgroundTransparency = 0.9,
	Parent = settingsPage,
})

-- --- Секция «Язык» ---
local languageTitle = UI.newLabel({
	Name = "LanguageTitle",
	Position = UDim2.fromOffset(0, 222),
	Size = UDim2.fromOffset(280, 20),
	Text = "",
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = COLORS.text,
	Parent = settingsPage,
})

local languageHint = UI.newLabel({
	Name = "LanguageHint",
	Position = UDim2.fromOffset(0, 244),
	Size = UDim2.fromOffset(480, 15),
	Text = "",
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = COLORS.textMuted,
	Parent = settingsPage,
})

local langBar = UI.newFrame({
	Name = "LanguageBar",
	Position = UDim2.fromOffset(0, 269),
	Size = UDim2.fromOffset(CONTENT_W, 42),
	BackgroundColor3 = COLORS.white,
	BackgroundTransparency = 0.945,
	Parent = settingsPage,
})
UI.corner(langBar, 13)
UI.stroke(langBar, COLORS.white, 0.93, 1)

local initialLangIndex = 1
for i, option in ipairs(Shared.LANGUAGE_OPTIONS) do
	if option.code == settings.language then
		initialLangIndex = i
		break
	end
end

local langPill = UI.newFrame({
	Name = "Pill",
	Position = UDim2.fromOffset(LANG_PAD + (initialLangIndex - 1) * LANG_SLOT_W, LANG_PAD),
	Size = UDim2.new(0, LANG_SLOT_W, 0, 34),
	BackgroundColor3 = currentAccent,
	ClipsDescendants = true,
	Parent = langBar,
})
UI.corner(langPill, 10)
UI.stroke(langPill, COLORS.white, 0.86, 1)

local langPillSheen = UI.newFrame({
	Name = "Sheen",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = COLORS.white,
	Parent = langPill,
})
UI.corner(langPillSheen, 10)
UI.addGradient(langPillSheen, ColorSequence.new(COLORS.white), { { 0, 0.80 }, { 0.55, 0.96 }, { 1, 1 } }, 90)

local langButtons = {}
for i, option in ipairs(Shared.LANGUAGE_OPTIONS) do
	local langButton = UI.newButton({
		Name = "Lang_" .. option.code,
		Position = UDim2.fromOffset(LANG_PAD + (i - 1) * LANG_SLOT_W, LANG_PAD),
		Size = UDim2.new(0, LANG_SLOT_W, 0, 34),
		Text = option.label,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = if option.code == settings.language then currentContrast else COLORS.tabIdle,
		Parent = langBar,
		ZIndex = 2,
	})
	langButtons[option.code] = langButton
end

-- --- Ручка изменения размера панели (правый нижний угол) ---
local resizeHandle = UI.newFrame({
	Name = "ResizeHandle",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -5, 1, -5),
	Size = UDim2.fromOffset(30, 30),
	BackgroundColor3 = COLORS.white,
	BackgroundTransparency = 1,
	Active = false, -- не перехватывает ввод: камера вращается и над ручкой
	ZIndex = 20,
	Parent = surface,
})
UI.corner(resizeHandle, 8)

local resizeDots = {}
for i, offset in ipairs({ 20, 14, 8 }) do
	local dot = UI.newFrame({
		Name = "Dot" .. i,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -offset, 1, -offset),
		Size = UDim2.fromOffset(3, 3),
		BackgroundColor3 = COLORS.textMuted,
		BackgroundTransparency = 0.35,
		ZIndex = 2,
		Parent = resizeHandle,
	})
	UI.corner(dot, UDim.new(1, 0))
	resizeDots[i] = dot
end

local function setResizeHandleHover(hover)
	Tw.tween(resizeHandle, "BackgroundTransparency", if hover then 0.9 else 1, 0.16)
	for _, dot in ipairs(resizeDots) do
		Tw.tween(dot, "BackgroundTransparency", if hover then 0.08 else 0.35, 0.16)
	end
end
resizeHandle.MouseEnter:Connect(function()
	setResizeHandleHover(true)
end)
resizeHandle.MouseLeave:Connect(function()
	setResizeHandleHover(false)
end)

-- --- Плавающая кнопка открытия ---
local useKeyBadge = deviceType == "computer"
local openWidth = if useKeyBadge then 176 else 128
local openHeight = 48

-- По умолчанию кнопка стоит в центре экрана; позиция хранится как точка её правого нижнего угла (AnchorPoint = 1, 1).
local initialOpenViewport = screenResolution
local openPos = Vector2.new(
	initialOpenViewport.X / 2 + openWidth / 2,
	initialOpenViewport.Y / 2 + openHeight / 2
)
local openMoved = false

local openRoot = UI.newFrame({
	Name = "OpenRoot",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.fromOffset(openPos.X, openPos.Y),
	Size = UDim2.fromOffset(openWidth, openHeight),
	ZIndex = 20,
	Parent = screenGui,
})

local function clampOpenPosXY(x, y)
	local minX = math.min(openWidth + 4, viewportW)
	local maxX = math.max(viewportW - 4, minX)
	local minY = math.min(openHeight + 4, viewportH)
	local maxY = math.max(viewportH - 4, minY)
	return math.clamp(x, minX, maxX), math.clamp(y, minY, maxY)
end

local function clampOpenPos(pos)
	local x, y = clampOpenPosXY(pos.X, pos.Y)
	return Vector2.new(x, y)
end

local function applyOpenPos()
	openPos = clampOpenPos(openPos)
	openRoot.Position = UDim2.fromOffset(openPos.X, openPos.Y)
end

openPos = clampOpenPos(openPos)
openRoot.Position = UDim2.fromOffset(openPos.X, openPos.Y)

local openScale = Instance.new("UIScale")
openScale.Scale = 1
openScale.Parent = openRoot

local openGlow = UI.newFrame({
	Name = "Glow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, 10, 1, 10),
	BackgroundColor3 = currentAccent,
	BackgroundTransparency = 0.82,
	ZIndex = 1,
	Parent = openRoot,
})
UI.corner(openGlow, 22)

local openButton = UI.newButton({
	Name = "OpenButton",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = COLORS.white,
	BackgroundTransparency = 0,
	Parent = openRoot,
	ZIndex = 2,
})
UI.corner(openButton, 16)
UI.stroke(openButton, COLORS.white, 0.85, 1)
Shared.MigratedBridge.openGradient = UI.addGradient(
	openButton,
	UI.colorSequence({
		{ 0, Color3.fromRGB(29, 39, 70) },
		{ 1, Color3.fromRGB(12, 17, 32) },
	}),
	{ { 0, 0.04 }, { 1, 0.12 } },
	90
)

local openIconX = if useKeyBadge then 18 else 22
local openLabelX = if useKeyBadge then 46 else 50

local openIcon = UI.newFrame({
	Name = "Icon",
	Position = UDim2.fromOffset(openIconX, 0),
	Size = UDim2.fromOffset(18, 48),
	Parent = openButton,
})

local openIconBars = {}
local openBarDefs = {
	{ y = 15, w = 15 },
	{ y = 22, w = 10 },
	{ y = 29, w = 15 },
}
for i, barDef in ipairs(openBarDefs) do
	local bar = UI.newFrame({
		Name = "Bar" .. i,
		Position = UDim2.fromOffset(0, barDef.y),
		Size = UDim2.fromOffset(barDef.w, 3),
		BackgroundColor3 = currentAccentText,
		Parent = openIcon,
	})
	UI.corner(bar, UDim.new(1, 0))
	table.insert(openIconBars, bar)
end

local openLabel = UI.newLabel({
	Name = "Label",
	Position = UDim2.fromOffset(openLabelX, 0),
	Size = UDim2.fromOffset(80, 48),
	Text = "",
	Font = Enum.Font.GothamMedium,
	TextSize = 15,
	TextColor3 = COLORS.text,
	Parent = openButton,
})

-- Полоска-прогресс удержания (появляется только при удержании пальцем)
local openHoldTrack = UI.newFrame({
	Name = "HoldTrack",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -7),
	Size = UDim2.new(1, -28, 0, 3),
	BackgroundColor3 = COLORS.white,
	BackgroundTransparency = 0.86,
	Visible = false,
	Parent = openButton,
	ZIndex = 3,
})
UI.corner(openHoldTrack, UDim.new(1, 0))

local openHoldFill = UI.newFrame({
	Name = "Fill",
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = currentAccentText,
	BackgroundTransparency = 0,
	Parent = openHoldTrack,
	ZIndex = 3,
})
UI.corner(openHoldFill, UDim.new(1, 0))

if useKeyBadge then
	local keyBadge = UI.newFrame({
		Name = "KeyBadge",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(46, 22),
		BackgroundColor3 = COLORS.white,
		BackgroundTransparency = 0.92,
		Parent = openButton,
	})
	UI.corner(keyBadge, 7)
	UI.newLabel({
		Name = "KeyLabel",
		Size = UDim2.fromScale(1, 1),
		Text = "LCtrl",
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextColor3 = COLORS.keyText,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = keyBadge,
	})
end

-- ============================================================
-- 4.1. Пасхалка: «ошибка» в углу экрана при частом открытии меню
-- ============================================================

local EGG = {
	OPEN_THRESHOLD = 25, -- каждое 25-е открытие меню
	VISIBLE_TIME = 8, -- сколько секунд висит «ошибка»
	BODY_TEXT = "Бля а может хавтит дрочить эту ебанную кнопку далбаеб??",
}

local EGG_COLORS = {
	cardTop = Color3.fromRGB(52, 18, 26),
	cardBottom = Color3.fromRGB(24, 10, 15),
	border = Color3.fromRGB(248, 113, 113),
	iconBg = Color3.fromRGB(127, 29, 29),
	icon = Color3.fromRGB(254, 202, 202),
	title = Color3.fromRGB(254, 202, 202),
	text = Color3.fromRGB(255, 241, 242),
	close = Color3.fromRGB(254, 202, 202),
}

local eggRoot = UI.newFrame({
	Name = "EasterEggToast",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -20, 0, 16),
	Size = UDim2.fromOffset(360, 104),
	BackgroundColor3 = COLORS.white,
	BackgroundTransparency = 0,
	Active = false, -- не перехватывает ввод (камера вращается и над уведомлением)
	Visible = false,
	ZIndex = 60,
	Parent = screenGui,
})
UI.corner(eggRoot, 14)
UI.addGradient(
	eggRoot,
	UI.colorSequence({
		{ 0, EGG_COLORS.cardTop },
		{ 1, EGG_COLORS.cardBottom },
	}),
	{ { 0, 0.04 }, { 1, 0.08 } },
	115
)
UI.stroke(eggRoot, EGG_COLORS.border, 0.45, 1)

local eggIconBg = UI.newFrame({
	Name = "IconBg",
	Position = UDim2.fromOffset(14, 14),
	Size = UDim2.fromOffset(34, 34),
	BackgroundColor3 = EGG_COLORS.iconBg,
	BackgroundTransparency = 0.15,
	ZIndex = 2,
	Parent = eggRoot,
})
UI.corner(eggIconBg, 10)
UI.stroke(eggIconBg, EGG_COLORS.border, 0.72, 1)

UI.newLabel({
	Name = "IconLabel",
	Size = UDim2.fromScale(1, 1),
	Text = "!",
	Font = Enum.Font.GothamBold,
	TextSize = 22,
	TextColor3 = EGG_COLORS.icon,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 3,
	Parent = eggIconBg,
})

local eggTitle = UI.newLabel({
	Name = "Title",
	Position = UDim2.fromOffset(58, 14),
	Size = UDim2.new(1, -58 - 40, 0, 18),
	Text = tr("egg.title"),
	Font = Enum.Font.GothamBold,
	TextSize = 15,
	TextColor3 = EGG_COLORS.title,
	ZIndex = 2,
	Parent = eggRoot,
})

local eggBody = UI.newLabel({
	Name = "Body",
	Position = UDim2.fromOffset(58, 36),
	Size = UDim2.new(1, -58 - 16, 0, 48),
	Text = EGG.BODY_TEXT,
	Font = Enum.Font.GothamMedium,
	TextSize = 13,
	TextColor3 = EGG_COLORS.text,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	ZIndex = 2,
	Parent = eggRoot,
})

local eggClose = UI.newButton({
	Name = "CloseButton",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 10),
	Size = UDim2.fromOffset(24, 24),
	BackgroundColor3 = COLORS.white,
	BackgroundTransparency = 0.93,
	ZIndex = 4,
	Parent = eggRoot,
})
UI.corner(eggClose, 8)
UI.stroke(eggClose, COLORS.white, 0.92, 1)

local eggCloseIcon = UI.newFrame({
	Name = "Icon",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(10, 10),
	ZIndex = 1,
	Parent = eggClose,
})
for _, angle in ipairs({ 45, -45 }) do
	local bar = UI.newFrame({
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(10, 2),
		BackgroundColor3 = EGG_COLORS.close,
		Rotation = angle,
		Parent = eggCloseIcon,
	})
	UI.corner(bar, 1)
end

local eggToken = 0
local eggFinalX = -20
local eggFinalY = 16
local eggSlideOffset = 46

local eggMetrics = {
	width = -1,
	top = 0,
	height = 0,
	textWidth = 0,
	bodyHeight = 0,
	insetY = nil,
}

local function getEggMetrics()
	local margin = if deviceType == "phone" then 12 else 20
	local width = math.clamp(viewportW - margin * 2, 230, 380)
	local cache = eggMetrics

	if cache.width ~= width then
		local textWidth = width - 58 - 16
		local bodyHeight = 66
		local ok, bounds = pcall(function()
			return TextService:GetTextSize(EGG.BODY_TEXT, 13, Enum.Font.GothamMedium, Vector2.new(textWidth, 10000))
		end)
		if ok and typeof(bounds) == "Vector2" then
			bodyHeight = math.ceil(bounds.Y)
		end
		cache.width = width
		cache.textWidth = textWidth
		cache.bodyHeight = bodyHeight
		cache.height = 36 + bodyHeight + 14
	end

	if cache.insetY == nil then
		local insetY = 0
		pcall(function()
			local inset = GuiService:GetGuiInset()
			if typeof(inset) == "Vector2" then
				insetY = inset.Y
			end
		end)
		cache.insetY = insetY
		cache.top = math.max(insetY, 0) + 12
	end

	return margin, cache.top, width, cache.height, cache.textWidth, cache.bodyHeight
end

local function layoutEasterEgg(applyPosition)
	local margin, top, width, height, textWidth, bodyHeight = getEggMetrics()
	eggFinalX = -margin
	eggFinalY = top
	eggRoot.Size = UDim2.fromOffset(width, height)
	eggBody.Size = UDim2.fromOffset(textWidth, bodyHeight)
	if applyPosition and eggRoot.Visible then
		Tw.cancel(eggRoot, "Position")
		eggRoot.Position = UDim2.new(1, eggFinalX, 0, eggFinalY)
	end
end

local function hideEasterEgg()
	if not eggRoot.Visible then
		return
	end
	eggToken += 1
	local token = eggToken

	Tw.cancel(eggRoot, "Position")
	Tw.cancel(eggRoot, "Rotation")
	eggRoot.Rotation = 0

	local slideOut = Tw.tween(
		eggRoot,
		"Position",
		UDim2.new(1, eggSlideOffset, 0, eggFinalY),
		0.22,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	slideOut.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and token == eggToken then
			eggRoot.Visible = false
			eggRoot.Rotation = 0
		end
	end)
end

local function showEasterEgg()
	eggToken += 1
	local token = eggToken

	layoutEasterEgg(false)
	eggTitle.Text = tr("egg.title")
	eggBody.Text = tr("egg.body")

	Tw.cancel(eggRoot, "Position")
	Tw.cancel(eggRoot, "Rotation")
	eggRoot.Rotation = 0
	eggRoot.Visible = true
	eggRoot.Position = UDim2.new(1, eggSlideOffset, 0, eggFinalY)

	local slideIn = Tw.tween(
		eggRoot,
		"Position",
		UDim2.new(1, eggFinalX, 0, eggFinalY),
		0.3,
		Enum.EasingStyle.Quint,
		Enum.EasingDirection.Out
	)

	-- Короткая «тряска» после появления, как у настоящего окна ошибки
	slideIn.Completed:Once(function(state)
		if state ~= Enum.PlaybackState.Completed or token ~= eggToken or not eggRoot.Visible then
			return
		end
		task.delay(0.02, function()
			if token == eggToken and eggRoot.Visible then
				Tw.tween(eggRoot, "Rotation", 1.3, 0.05)
			end
		end)
		task.delay(0.08, function()
			if token == eggToken and eggRoot.Visible then
				Tw.tween(eggRoot, "Rotation", -1.0, 0.06)
			end
		end)
		task.delay(0.15, function()
			if token == eggToken and eggRoot.Visible then
				Tw.tween(eggRoot, "Rotation", 0.5, 0.06)
			end
		end)
		task.delay(0.22, function()
			if token == eggToken and eggRoot.Visible then
				Tw.tween(eggRoot, "Rotation", 0, 0.06)
			end
		end)
	end)

	task.delay(EGG.VISIBLE_TIME, function()
		if token == eggToken then
			hideEasterEgg()
		end
	end)
end

eggClose.Activated:Connect(hideEasterEgg)
eggClose.MouseEnter:Connect(function()
	Tw.tween(eggClose, "BackgroundTransparency", 0.86, 0.14)
end)
eggClose.MouseLeave:Connect(function()
	Tw.tween(eggClose, "BackgroundTransparency", 0.93, 0.18)
end)

local menuOpenCount = 0

local function registerMenuOpen()
	menuOpenCount += 1
	if menuOpenCount % EGG.OPEN_THRESHOLD == 0 then
		showEasterEgg()
	end
end

-- ============================================================
-- 4.2. Подсказка о багах (тост в левом нижнем углу)
-- ============================================================

local HINT = {
	MIN_DELAY = 60 * 60, -- первый и последующие показы: раз в 1–7 часов
	MAX_DELAY = 7 * 60 * 60,
	VISIBLE_TIME = 12,
	MARGIN = if deviceType == "phone" then 12 else 20,
}
local HINT_COLORS = {
	cardTop = Color3.fromRGB(23, 26, 38),
	cardBottom = Color3.fromRGB(13, 15, 24),
	accent = Color3.fromRGB(88, 101, 242),
	accentSoft = Color3.fromRGB(114, 137, 218),
	text = Color3.fromRGB(237, 241, 255),
	faint = Color3.fromRGB(174, 183, 214),
}

local hintRoot = UI.newFrame({
	Name = "BugReportHint",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, -420, 1, -HINT.MARGIN),
	Size = UDim2.fromOffset(360, 64),
	BackgroundColor3 = Color3.fromRGB(16, 18, 28),
	BackgroundTransparency = 0.03,
	Visible = false,
	ZIndex = 55,
	Parent = screenGui,
})
UI.corner(hintRoot, 12)
UI.addGradient(
	hintRoot,
	UI.colorSequence({
		{ 0, HINT_COLORS.cardTop },
		{ 1, HINT_COLORS.cardBottom },
	}),
	{ { 0, 0.05 }, { 1, 0.09 } },
	115
)
UI.stroke(hintRoot, HINT_COLORS.accent, 0.35, 1)

local hintIcon = UI.newFrame({
	Name = "Icon",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.5, 0),
	Size = UDim2.fromOffset(32, 32),
	BackgroundColor3 = HINT_COLORS.accent,
	BackgroundTransparency = 0.05,
	ZIndex = 2,
	Parent = hintRoot,
})
UI.corner(hintIcon, 9)
UI.stroke(hintIcon, HINT_COLORS.accentSoft, 0.55, 1)

UI.newLabel({
	Name = "IconLabel",
	Size = UDim2.fromScale(1, 1),
	Text = "D",
	Font = Enum.Font.GothamBold,
	TextSize = 17,
	TextColor3 = HINT_COLORS.text,
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 3,
	Parent = hintIcon,
})

local hintLabel = UI.newLabel({
	Name = "Text",
	Position = UDim2.fromOffset(58, 8),
	Size = UDim2.new(1, -58 - 32, 1, -16),
	Text = "",
	Font = Enum.Font.GothamMedium,
	TextSize = 12,
	TextColor3 = HINT_COLORS.text,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Center,
	ZIndex = 2,
	Parent = hintRoot,
})

local hintClose = UI.newButton({
	Name = "CloseButton",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -8, 0, 8),
	Size = UDim2.fromOffset(20, 20),
	BackgroundColor3 = HINT_COLORS.text,
	BackgroundTransparency = 0.92,
	ZIndex = 3,
	Parent = hintRoot,
})
UI.corner(hintClose, 6)
UI.stroke(hintClose, HINT_COLORS.text, 0.9, 1)

local hintCloseIcon = UI.newFrame({
	Name = "Icon",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(8, 8),
	ZIndex = 1,
	Parent = hintClose,
})
for _, angle in ipairs({ 45, -45 }) do
	local bar = UI.newFrame({
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(8, 2),
		BackgroundColor3 = HINT_COLORS.faint,
		Rotation = angle,
		ZIndex = 2,
		Parent = hintCloseIcon,
	})
	UI.corner(bar, 1)
end

local hintVisible = false
local hintDestroyed = false
local hintToken = 0
local hintWidth = 360
local showHint
local scheduleHint

local function layoutHint(applyPosition)
	hintWidth = math.clamp(viewportW - HINT.MARGIN * 2, 200, 360)
	local text = tr("hint.bugReport")
	local textWidth = hintWidth - 58 - 32
	local textHeight = 40
	local ok, bounds = pcall(function()
		return TextService:GetTextSize(text, 12, Enum.Font.GothamMedium, Vector2.new(textWidth, 10000))
	end)
	if ok and typeof(bounds) == "Vector2" then
		textHeight = math.ceil(bounds.Y)
	end
	hintRoot.Size = UDim2.fromOffset(hintWidth, math.max(64, textHeight + 20))
	if applyPosition and hintRoot.Visible then
		Tw.cancel(hintRoot, "Position")
		hintRoot.Position = UDim2.new(0, HINT.MARGIN, 1, -HINT.MARGIN)
	end
end

local function hideHint(animate)
	if not hintVisible then
		return
	end
	hintVisible = false
	Tw.cancel(hintRoot, "Position")
	if not animate then
		hintRoot.Visible = false
		return
	end
	Tw.tween(
		hintRoot,
		"Position",
		UDim2.new(0, -hintWidth - 40, 1, -HINT.MARGIN),
		0.28,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	task.delay(0.3, function()
		if not hintVisible then
			hintRoot.Visible = false
		end
	end)
end

showHint = function(token)
	if hintDestroyed then
		return
	end
	layoutHint(false)
	hintLabel.Text = tr("hint.bugReport")
	hintRoot.Visible = true
	hintVisible = true
	Tw.cancel(hintRoot, "Position")
	hintRoot.Position = UDim2.new(0, -hintWidth - 40, 1, -HINT.MARGIN)
	Tw.tween(
		hintRoot,
		"Position",
		UDim2.new(0, HINT.MARGIN, 1, -HINT.MARGIN),
		0.35,
		Enum.EasingStyle.Back,
		Enum.EasingDirection.Out
	)
	task.delay(HINT.VISIBLE_TIME, function()
		if token ~= hintToken or not hintVisible then
			return
		end
		hideHint(true)
		task.delay(0.35, function()
			if token == hintToken and not hintDestroyed then
				scheduleHint()
			end
		end)
	end)
end

scheduleHint = function()
	if hintDestroyed then
		return
	end
	hintToken += 1
	local token = hintToken
	task.delay(math.random(HINT.MIN_DELAY, HINT.MAX_DELAY), function()
		if token ~= hintToken or hintDestroyed then
			return
		end
		showHint(token)
	end)
end

hintClose.Activated:Connect(function()
	if not hintVisible or hintDestroyed then
		return
	end
	hintToken += 1
	local token = hintToken
	hideHint(true)
	task.delay(0.35, function()
		if token == hintToken and not hintDestroyed then
			scheduleHint()
		end
	end)
end)
hintClose.MouseEnter:Connect(function()
	Tw.tween(hintClose, "BackgroundTransparency", 0.86, 0.14)
end)
hintClose.MouseLeave:Connect(function()
	Tw.tween(hintClose, "BackgroundTransparency", 0.92, 0.18)
end)

-- ============================================================
-- 5. Тема: список элементов, перекрашиваемых под акцент
-- ============================================================

local themeTargets = {
	accent = {},
	contrast = {},
	accentText = {},
	surface = {},
	surfaceSoft = {},
	stroke = {},
	background = {},
}

local function addThemeTarget(obj, prop, kind)
	local group = themeTargets[kind]
	if not group then
		-- Неизвестная группа: не роняем скрипт, просто игнорируем.
		return
	end
	group[#group + 1] = { obj = obj, prop = prop }
end

addThemeTarget(tabPill, "BackgroundColor3", "accent")
addThemeTarget(brandMark, "BackgroundColor3", "accent")
addThemeTarget(Shared.MigratedBridge.farmTimer.badge, "BackgroundColor3", "surface")
addThemeTarget(Shared.MigratedBridge.farmTimer.badgeStroke, "Color", "accent")
addThemeTarget(Shared.MigratedBridge.farmTimer.badgeDot, "BackgroundColor3", "accent")
addThemeTarget(langPill, "BackgroundColor3", "accent")
addThemeTarget(glowFar, "BackgroundColor3", "accent")
addThemeTarget(glowMid, "BackgroundColor3", "accent")
addThemeTarget(glowNear, "BackgroundColor3", "accent")
addThemeTarget(openGlow, "BackgroundColor3", "accent")
for _, bar in ipairs(openIconBars) do
	addThemeTarget(bar, "BackgroundColor3", "accentText")
end
addThemeTarget(openHoldFill, "BackgroundColor3", "accentText")
addThemeTarget(hexLabel, "TextColor3", "accentText")
for _, key in ipairs({ "h", "s", "v" }) do
	addThemeTarget(sliders[key].handleStroke, "Color", "accentText")
end

-- ============================================================
-- 6. Статус сохранения, переводы и переключение вкладок
-- ============================================================

local function setSaveStatus(status)
	saveStatus = status
	statusLabel.Text = tr("status." .. status)
	local color = STATUS_COLORS[status] or STATUS_COLORS.sessionOnly
	Tw.tween(statusLabel, "TextColor3", color, 0.2)
end

local saveDebounceToken = 0
local saveWorkerRunning = false

local function scheduleSave()
	if not saveRemote then
		if saveStatus ~= "sessionOnly" then
			setSaveStatus("sessionOnly")
		end
		return
	end

	saveDebounceToken += 1
	local token = saveDebounceToken
	if saveStatus ~= "saving" then
		setSaveStatus("saving")
	end

	-- Один фоновый воркер на все изменения (без нового task.delay на каждое движение ползунка).
	if saveWorkerRunning then
		return
	end
	saveWorkerRunning = true

	task.spawn(function()
		while true do
			task.wait(Shared.SAVE_DEBOUNCE)
			if token == saveDebounceToken then
				break
			end
			token = saveDebounceToken
		end
		saveWorkerRunning = false

		local payload = {
			accent = settings.accent,
			language = settings.language,
		}
		local ok, result = pcall(function()
			return saveRemote:InvokeServer(payload)
		end)

		if token ~= saveDebounceToken then
			return
		end

		if ok and type(result) == "table" and result.ok == true then
			setSaveStatus("saved")
		else
			if not ok then
				warn("[MiniMenu] Ошибка сохранения:", result)
			end
			setSaveStatus("error")
		end
	end)
end

local function applyLanguage()
	titleLabel.Text = tr("title")

	for tabName, tabButton in pairs(tabs) do
		tabButton.Text = tr("tabs." .. tabName)
	end

	statusLabel.Text = tr("status." .. saveStatus)

	colorTitle.Text = tr("color.title")
	colorHint.Text = tr("color.hint")
	customLabel.Text = tr("color.custom")

	languageTitle.Text = tr("language.title")
	languageHint.Text = tr("language.hint")

	eggTitle.Text = tr("egg.title")
	eggBody.Text = EGG.BODY_TEXT
	if eggRoot.Visible then
		layoutEasterEgg(true)
	end

	for key, slider in pairs(sliders) do
		slider.label.Text = tr(SLIDER_LABEL_KEYS[key])
	end

	openLabel.Text = tr("menuButton")

	hintLabel.Text = tr("hint.bugReport")
	if hintRoot.Visible then
		layoutHint(true)
	end
end

local function applyThemeProp(obj, prop, value, animate)
	if animate then
		if obj[prop] ~= value or Tw.isActive(obj, prop) then
			Tw.tween(obj, prop, value, 0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
	else
		Tw.set(obj, prop, value)
	end
end

local function applyThemeGroup(targets, value, animate)
	for i = 1, #targets do
		local target = targets[i]
		applyThemeProp(target.obj, target.prop, value, animate)
	end
end

local function applyTheme(accentColor, animate)
	currentAccent = accentColor
	currentContrast = Shared.getContrastTextColor(accentColor)
	currentAccentText = Shared.getAccentTextColor(accentColor)

	-- Производная тёмная палитра из акцента: панель, карточки, строки и
	-- плавающая кнопка окрашиваются в тот же оттенок, что и акцент.
	local hue, saturation = Shared.rgbToHsv(accentColor.R, accentColor.G, accentColor.B)
	if saturation < 0.08 then
		-- Чёрный/серый акцент: сохраняем фирменный тёмно-синий оттенок оформления.
		hue = 228 / 360
	end
	local tint = math.clamp(saturation, 0.42, 0.78)
	local function shade(value)
		return Shared.hsvToColor3(hue, tint, value)
	end
	local palette = {
		background = shade(0.075),
		surface = shade(0.145),
		surfaceSoft = shade(0.23),
		stroke = shade(0.36),
		top = shade(0.27),
		bottom = shade(0.055),
		openTop = shade(0.29),
		openBottom = shade(0.075),
	}
	local theme = Shared.MigratedBridge.theme
	-- Таблицу темы обновляем до listeners: создаваемые/перерисовываемые
	-- элементы сразу читают актуальные surface/surfaceSoft/stroke/background.
	theme.background = palette.background
	theme.surface = palette.surface
	theme.surfaceSoft = palette.surfaceSoft
	theme.stroke = palette.stroke
	theme.top = palette.top
	theme.bottom = palette.bottom
	theme.accent = accentColor
	theme.accentText = currentAccentText
	theme.contrast = currentContrast

	applyThemeGroup(themeTargets.accent, currentAccent, animate)
	applyThemeGroup(themeTargets.contrast, currentContrast, animate)
	applyThemeGroup(themeTargets.accentText, currentAccentText, animate)
	applyThemeGroup(themeTargets.surface, palette.surface, animate)
	applyThemeGroup(themeTargets.surfaceSoft, palette.surfaceSoft, animate)
	applyThemeGroup(themeTargets.stroke, palette.stroke, animate)
	applyThemeGroup(themeTargets.background, palette.background, animate)

	-- Градиенты и базовые цвета самой панели и плавающей кнопки.
	surface.BackgroundColor3 = palette.background
	openButton.BackgroundColor3 = palette.openTop
	local bridge = Shared.MigratedBridge
	if bridge.surfaceGradient then
		bridge.surfaceGradient.Color = UI.colorSequence({
			{ 0, palette.top },
			{ 0.55, palette.surface },
			{ 1, palette.bottom },
		})
	end
	if bridge.openGradient then
		bridge.openGradient.Color = UI.colorSequence({
			{ 0, palette.openTop },
			{ 1, palette.openBottom },
		})
	end

	-- Синхронизируем тему с перенесёнными вкладками и автофармами.
	for i = 1, #Shared.MigratedBridge.listeners do
		Shared.MigratedBridge.listeners[i]()
	end

	local activeTabButton = tabs[activeTab]
	if activeTabButton then
		applyThemeProp(activeTabButton, "TextColor3", currentContrast, animate)
	end

	local activeLangButton = langButtons[settings.language]
	if activeLangButton then
		applyThemeProp(activeLangButton, "TextColor3", currentContrast, animate)
	end
end

local function refreshSwatches()
	-- settings.accent всегда нормализован (sanitizeSettings / applyColor).
	local activeHex = settings.accent

	for _, swatch in ipairs(swatches) do
		local selected = swatch.hex == activeHex
		if swatch.selected ~= selected then
			swatch.selected = selected

			if selected then
				swatch.ring.Transparency = 0
				swatch.check.Visible = true
				Tw.tween(swatch.fill, "Size", UDim2.fromOffset(20, 20), 0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			else
				swatch.ring.Transparency = 1
				swatch.check.Visible = false
				Tw.tween(swatch.fill, "Size", UDim2.fromOffset(24, 24), 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			end
		end
	end
end

local function sliderPosition(normalized)
	local x = SLIDER_PAD + math.clamp(normalized, 0, 1) * (TRACK_W - SLIDER_PAD * 2)
	return UDim2.new(0, x, 0.5, 0)
end

local sliderVisuals = {
	lastSHue = -1,
	lastVHue = -1,
	lastVSat = -1,
}

local function updateSliderHandle(slider, normalized, animate)
	if animate then
		Tw.tween(slider.handle, "Position", sliderPosition(normalized), 0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	else
		Tw.set(slider.handle, "Position", sliderPosition(normalized))
	end
end

local function setLabelText(label, text)
	if label.Text ~= text then
		label.Text = text
	end
end

-- changedKey задаётся при перетаскивании одного ползунка: обновляем только его и нужные градиенты.
local function updateSliderVisuals(animate, changedKey)
	local cache = sliderVisuals
	local updateS = changedKey == nil or changedKey == "h"
	local updateV = changedKey == nil or changedKey == "h" or changedKey == "s"

	if updateS and cache.lastSHue ~= hsv.h then
		cache.lastSHue = hsv.h
		sliders.s.railGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(1, Shared.hsvToColor3(hsv.h, 1, 1)),
		})
	end
	if updateV and (cache.lastVHue ~= hsv.h or cache.lastVSat ~= hsv.s) then
		cache.lastVHue = hsv.h
		cache.lastVSat = hsv.s
		sliders.v.railGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(0, 0, 0)),
			ColorSequenceKeypoint.new(1, Shared.hsvToColor3(hsv.h, hsv.s, 1)),
		})
	end

	if changedKey == nil then
		updateSliderHandle(sliders.h, hsv.h, animate)
		updateSliderHandle(sliders.s, hsv.s, animate)
		updateSliderHandle(sliders.v, hsv.v, animate)
		setLabelText(sliders.h.valueLabel, string.format("%d°", math.floor(hsv.h * 360 + 0.5) % 360))
		setLabelText(sliders.s.valueLabel, string.format("%d%%", math.floor(hsv.s * 100 + 0.5)))
		setLabelText(sliders.v.valueLabel, string.format("%d%%", math.floor(hsv.v * 100 + 0.5)))
		return
	end

	if changedKey == "h" then
		updateSliderHandle(sliders.h, hsv.h, false)
		setLabelText(sliders.h.valueLabel, string.format("%d°", math.floor(hsv.h * 360 + 0.5) % 360))
	elseif changedKey == "s" then
		updateSliderHandle(sliders.s, hsv.s, false)
		setLabelText(sliders.s.valueLabel, string.format("%d%%", math.floor(hsv.s * 100 + 0.5)))
	elseif changedKey == "v" then
		updateSliderHandle(sliders.v, hsv.v, false)
		setLabelText(sliders.v.valueLabel, string.format("%d%%", math.floor(hsv.v * 100 + 0.5)))
	end
end

local function applyColor(color, animate, changedKey)
	local hex = Shared.color3ToHex(color)
	settings.accent = hex
	if hexLabel.Text ~= hex then
		hexLabel.Text = hex
	end
	applyTheme(color, animate)
	refreshSwatches()
	updateSliderVisuals(animate, changedKey)
end

local function setLanguage(code, animate)
	if not Shared.isValidLanguage(code) then
		return
	end

	settings.language = code
	applyLanguage()

	local index = 1
	for i, option in ipairs(Shared.LANGUAGE_OPTIONS) do
		if option.code == code then
			index = i
			break
		end
	end

	local pillPosition = UDim2.fromOffset(LANG_PAD + (index - 1) * LANG_SLOT_W, LANG_PAD)
	if animate then
		Tw.tween(langPill, "Position", pillPosition, 0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	else
		Tw.set(langPill, "Position", pillPosition)
	end

	for optionCode, button in pairs(langButtons) do
		local target = if optionCode == code then currentContrast else COLORS.tabIdle
		if animate then
			Tw.tween(button, "TextColor3", target, 0.22)
		else
			Tw.set(button, "TextColor3", target)
		end
	end
end

local pageToken = 0

local function setPagesInstant(tabName)
	for name, page in pairs(pages) do
		Tw.cancel(page, "GroupTransparency")
		Tw.cancel(page, "Position")
		page.Position = UDim2.fromScale(0, 0)
		page.GroupTransparency = if name == tabName then 0 else 1
		page.Visible = name == tabName
	end
end

local function switchTab(tabName, instant)
	if not pages[tabName] or not tabs[tabName] then
		return
	end
	if tabName == activeTab and not instant then
		return
	end

	local oldTab = activeTab
	local oldIndex = TAB_INDEX[oldTab] or 1
	local newIndex = TAB_INDEX[tabName] or 1
	local direction = if newIndex >= oldIndex then 1 else -1
	activeTab = tabName

	local pillPosition = UDim2.fromOffset(TAB_PAD + (newIndex - 1) * TAB_SLOT_W, TAB_PAD)
	if instant then
		Tw.set(tabPill, "Position", pillPosition)
	else
		Tw.tween(tabPill, "Position", pillPosition, 0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	end

	for name, button in pairs(tabs) do
		local targetColor = if name == tabName then currentContrast else COLORS.tabIdle
		if instant then
			Tw.set(button, "TextColor3", targetColor)
		else
			Tw.tween(button, "TextColor3", targetColor, 0.22)
		end
	end

	if instant then
		pageToken += 1
		setPagesInstant(tabName)
		return
	end

	local oldPage = pages[oldTab]
	local newPage = pages[tabName]
	if not oldPage or not newPage or oldPage == newPage then
		pageToken += 1
		setPagesInstant(tabName)
		return
	end

	pageToken += 1
	local token = pageToken

	-- Сбрасываем страницы, не участвующие в новом переходе (защита от быстрых кликов).
	for _, page in pairs(pages) do
		if page ~= oldPage and page ~= newPage then
			Tw.cancel(page, "GroupTransparency")
			Tw.cancel(page, "Position")
			page.Visible = false
			page.Position = UDim2.fromScale(0, 0)
			page.GroupTransparency = 1
		end
	end

	Tw.cancel(oldPage, "GroupTransparency")
	Tw.cancel(oldPage, "Position")
	Tw.cancel(newPage, "GroupTransparency")
	Tw.cancel(newPage, "Position")

	oldPage.Visible = true
	oldPage.Position = UDim2.fromScale(0, 0)
	oldPage.GroupTransparency = 0

	newPage.Visible = true
	newPage.Position = UDim2.new(0, direction * 24, 0, 0)
	newPage.GroupTransparency = 1

	Tw.tween(oldPage, "GroupTransparency", 1, 0.16)
	Tw.tween(oldPage, "Position", UDim2.new(0, -direction * 24, 0, 0), 0.2)
	Tw.tween(newPage, "GroupTransparency", 0, 0.24)
	Tw.tween(newPage, "Position", UDim2.fromScale(0, 0), 0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

	task.delay(0.2, function()
		if token ~= pageToken then
			return
		end
		oldPage.Visible = false
		oldPage.Position = UDim2.fromScale(0, 0)
		oldPage.GroupTransparency = 1
	end)
end

-- ============================================================
-- 7. Открытие, закрытие и адаптивный масштаб
-- ============================================================

local function getPanelMargin()
	if deviceType == "phone" then
		return 14
	elseif deviceType == "tablet" then
		return 24
	end
	return 28
end

local function getFitScale()
	local margin = getPanelMargin()
	local scaleX = (viewportW - margin * 2) / PANEL_W
	local scaleY = (viewportH - margin * 2) / PANEL_H
	return math.min(scaleX, scaleY)
end

local function getBaseScale()
	-- Панель в 2 раза больше прежней (исходный размер до уменьшения).
	return math.clamp(math.min(1, getFitScale()), 0.3, 1)
end

local baseScale = getBaseScale()
local userScale = DEFAULT_USER_SCALE -- старт: 80% базового размера, дальше меняется только вручную
local isOpen = false
local motionToken = 0
local sliderDragStoppers = {}

local function getMaxUserScale()
	-- Не даём панели выйти за границы экрана; минимум — базовый размер.
	local fitLimit = math.min(MAX_USER_SCALE, getFitScale() / baseScale)
	return math.max(1, fitLimit)
end

local function clampUserScale(value)
	return math.clamp(value, MIN_USER_SCALE, getMaxUserScale())
end

local function getTargetScale()
	return baseScale * userScale
end

local function clampPanelCenterXY(x, y)
	local scale = getTargetScale()
	local halfW = (PANEL_W * scale) * 0.5
	local halfH = (PANEL_H * scale) * 0.5
	local halfViewportW = viewportW * 0.5
	local halfViewportH = viewportH * 0.5
	local minX = math.min(halfW, halfViewportW)
	local maxX = math.max(viewportW - halfW, halfViewportW)
	local minY = math.min(halfH, halfViewportH)
	local maxY = math.max(viewportH - halfH, halfViewportH)
	return math.clamp(x, minX, maxX), math.clamp(y, minY, maxY)
end

local function clampPanelCenter(center)
	local x, y = clampPanelCenterXY(center.X, center.Y)
	return Vector2.new(x, y)
end

local panelCenter = Vector2.new(viewportW / 2, viewportH / 2)
local panelMoved = false -- пользователь уже двигал панель
local panelDragging = false
local panelDragStarted = false
local PANEL_DRAG_SLOP = 4
local PANEL_DRAG_SLOP_SQ = PANEL_DRAG_SLOP * PANEL_DRAG_SLOP
local panelDragStart = Vector2.new(0, 0)
local panelDragStartCenter = Vector2.new(0, 0)
local panelMoveConn = nil
local panelEndConn = nil
local panelRenderConn = nil
local panelPointerX = 0
local panelPointerY = 0
local panelPointerDirty = false

-- Применяем перетаскивание панели не чаще одного раза за кадр.
local function flushPanelDrag()
	if not panelDragging or not panelPointerDirty then
		return
	end
	panelPointerDirty = false
	local dx = panelPointerX - panelDragStart.X
	local dy = panelPointerY - panelDragStart.Y
	if not panelDragStarted then
		if dx * dx + dy * dy < PANEL_DRAG_SLOP_SQ then
			return
		end
		panelDragStarted = true
		panelMoved = true
	end
	local x, y = clampPanelCenterXY(panelDragStartCenter.X + dx, panelDragStartCenter.Y + dy)
	panelCenter = Vector2.new(x, y)
	panelRoot.Position = UDim2.fromOffset(x, y)
end

local function stopPanelDrag()
	if not panelDragging then
		return
	end
	panelDragging = false
	panelDragStarted = false
	panelPointerDirty = false
	if panelMoveConn then
		panelMoveConn:Disconnect()
		panelMoveConn = nil
	end
	if panelEndConn then
		panelEndConn:Disconnect()
		panelEndConn = nil
	end
	if panelRenderConn then
		panelRenderConn:Disconnect()
		panelRenderConn = nil
	end
end

-- Изменение размера панели за ручку в правом нижнем углу.
local panelResizing = false
local panelResizeStarted = false
local PANEL_RESIZE_SLOP = 3
local PANEL_RESIZE_SLOP_SQ = PANEL_RESIZE_SLOP * PANEL_RESIZE_SLOP
local panelResizeStart = Vector2.new(0, 0)
local panelResizeStartScale = 1
local panelResizeStartW = 0
local panelResizeStartH = 0
local panelResizeDenom = 1
local panelResizeTopLeft = Vector2.new(0, 0)
local panelResizeMoveConn = nil
local panelResizeEndConn = nil
local panelResizeRenderConn = nil
local panelResizePointerX = 0
local panelResizePointerY = 0
local panelResizePointerDirty = false

-- Масштаб применяем не чаще раза за кадр; верхний левый угол панели остаётся на месте.
local function flushPanelResize()
	if not panelResizing or not panelResizePointerDirty then
		return
	end
	panelResizePointerDirty = false
	local dx = panelResizePointerX - panelResizeStart.X
	local dy = panelResizePointerY - panelResizeStart.Y
	if not panelResizeStarted then
		if dx * dx + dy * dy < PANEL_RESIZE_SLOP_SQ then
			return
		end
		panelResizeStarted = true
		panelMoved = true
	end

	local ratio = 1 + (dx * panelResizeStartW + dy * panelResizeStartH) / panelResizeDenom
	local minScale = baseScale * MIN_USER_SCALE
	local maxScale = baseScale * getMaxUserScale()
	local newScale = math.clamp(panelResizeStartScale * ratio, minScale, maxScale)
	userScale = newScale / baseScale

	local cx = panelResizeTopLeft.X + PANEL_W * newScale * 0.5
	local cy = panelResizeTopLeft.Y + PANEL_H * newScale * 0.5
	cx, cy = clampPanelCenterXY(cx, cy)
	panelCenter = Vector2.new(cx, cy)
	panelRoot.Position = UDim2.fromOffset(cx, cy)
	panelScale.Scale = newScale
end

local function stopPanelResize()
	if not panelResizing then
		return
	end
	panelResizing = false
	panelResizeStarted = false
	panelResizePointerDirty = false
	if panelResizeMoveConn then
		panelResizeMoveConn:Disconnect()
		panelResizeMoveConn = nil
	end
	if panelResizeEndConn then
		panelResizeEndConn:Disconnect()
		panelResizeEndConn = nil
	end
	if panelResizeRenderConn then
		panelResizeRenderConn:Disconnect()
		panelResizeRenderConn = nil
	end
end

-- Состояние нажатия/перетаскивания плавающей кнопки «Меню»
local OPEN_HOLD_TIME = 0.45 -- телефон/планшет: сколько держать кнопку, чтобы включить перетаскивание
local OPEN_TOUCH_CANCEL_SLOP = 10 -- движение пальцем до задержки отменяет нажатие
local OPEN_MOUSE_DRAG_SLOP = 6 -- ПК: сдвиг мышью сразу начинает перетаскивание
local OPEN_TOUCH_CANCEL_SLOP_SQ = OPEN_TOUCH_CANCEL_SLOP * OPEN_TOUCH_CANCEL_SLOP
local OPEN_MOUSE_DRAG_SLOP_SQ = OPEN_MOUSE_DRAG_SLOP * OPEN_MOUSE_DRAG_SLOP

local openPressed = false
local openPressInputType = nil
local openPressToken = 0
local openDragReady = false
local openDragging = false
local openDragStart = Vector2.new(0, 0)
local openDragStartPos = Vector2.new(0, 0)
local openRenderConn = nil
local openMoveConn = nil
local openEndConn = nil
local openPointerX = 0
local openPointerY = 0
local openPointerDirty = false

-- Перетаскивание плавающей кнопки тоже применяем не чаще раза за кадр.
local function flushOpenDrag()
	if not openDragging or not openPointerDirty then
		return
	end
	openPointerDirty = false
	local x, y = clampOpenPosXY(
		openDragStartPos.X + (openPointerX - openDragStart.X),
		openDragStartPos.Y + (openPointerY - openDragStart.Y)
	)
	openPos = Vector2.new(x, y)
	openRoot.Position = UDim2.fromOffset(x, y)
end

local function hideOpenHoldProgress()
	Tw.cancel(openHoldFill, "Size")
	openHoldFill.Size = UDim2.new(0, 0, 1, 0)
	openHoldTrack.Visible = false
end

local function showOpenHoldProgress()
	openHoldTrack.Visible = true
	Tw.cancel(openHoldFill, "Size")
	openHoldFill.Size = UDim2.new(0, 0, 1, 0)
	Tw.tween(
		openHoldFill,
		"Size",
		UDim2.new(1, 0, 1, 0),
		OPEN_HOLD_TIME,
		Enum.EasingStyle.Linear,
		Enum.EasingDirection.Out
	)
end

local function resetOpenPress(animate)
	openPressToken += 1
	openPressed = false
	openPressInputType = nil
	openDragReady = false
	openDragging = false
	openPointerDirty = false
	if openRenderConn then
		openRenderConn:Disconnect()
		openRenderConn = nil
	end
	if openMoveConn then
		openMoveConn:Disconnect()
		openMoveConn = nil
	end
	if openEndConn then
		openEndConn:Disconnect()
		openEndConn = nil
	end
	hideOpenHoldProgress()

	if openRoot.Visible and not isOpen then
		if animate then
			Tw.tween(openScale, "Scale", 1, 0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			Tw.tween(openGlow, "BackgroundTransparency", 0.82, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		else
			Tw.cancel(openScale, "Scale")
			Tw.cancel(openGlow, "BackgroundTransparency")
			openScale.Scale = 1
			openGlow.BackgroundTransparency = 0.82
		end
	end
end

-- Закрытие по фону: только чистый клик/тап именно по фону.
-- Перетаскивание панели/кнопки/ползунков и отпускание пальца где угодно меню не закрывают.
local BACKDROP_TAP_SLOP = 12
local BACKDROP_TAP_SLOP_SQ = BACKDROP_TAP_SLOP * BACKDROP_TAP_SLOP
local backdropPressed = false
local backdropPressType = nil
local backdropPressX = 0
local backdropPressY = 0
local backdropMoveConn = nil
local backdropEndConn = nil

local function cancelBackdropPress()
	backdropPressed = false
	backdropPressType = nil
	if backdropMoveConn then
		backdropMoveConn:Disconnect()
		backdropMoveConn = nil
	end
	if backdropEndConn then
		backdropEndConn:Disconnect()
		backdropEndConn = nil
	end
end

local ACTIONS = {
	TOGGLE = "MiniMenuToggle",
	CLOSE = "MiniMenuClose",
	ESCAPE_PRIORITY = Enum.ContextActionPriority.High.Value + 10,
}

local function closeMenu()
	if not isOpen then
		return
	end

	isOpen = false
	motionToken += 1
	local token = motionToken

	cancelBackdropPress()
	ContextActionService:UnbindAction(ACTIONS.CLOSE)
	for _, stopDrag in ipairs(sliderDragStoppers) do
		stopDrag()
	end
	stopPanelDrag()
	stopPanelResize()

	backdrop.Active = false
	Tw.cancel(backdrop, "BackgroundTransparency")
	Tw.cancel(panelRoot, "Position")
	Tw.cancel(panelScale, "Scale")
	backdrop.BackgroundTransparency = 1

	Tw.tween(panelRoot, "Position", UDim2.fromOffset(panelCenter.X, panelCenter.Y + 18), 0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

	local scaleTween = Tw.tween(
		panelScale,
		"Scale",
		getTargetScale() * 0.93,
		0.24,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)

	scaleTween.Completed:Once(function(state)
		if state ~= Enum.PlaybackState.Completed or token ~= motionToken or isOpen then
			return
		end

		panelRoot.Visible = false
		backdrop.Visible = false
		backdrop.BackgroundTransparency = 1

		openRoot.Visible = true
		Tw.cancel(openScale, "Scale")
		openScale.Scale = 0.86
		Tw.tween(openScale, "Scale", 1, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		Tw.tween(openGlow, "BackgroundTransparency", 0.82, 0.2)
	end)
end

local function onEscapeAction(_, inputState)
	if inputState == Enum.UserInputState.Begin then
		closeMenu()
	end
	return Enum.ContextActionResult.Sink
end

local function openMenu()
	if isOpen then
		return
	end

	resetOpenPress(false)
	isOpen = true
	motionToken += 1
	local token = motionToken

	-- Прячем плавающую кнопку
	Tw.cancel(openScale, "Scale")
	Tw.tween(openScale, "Scale", 0.86, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	task.delay(0.14, function()
		if token == motionToken and isOpen then
			openRoot.Visible = false
			Tw.set(openScale, "Scale", 1)
		end
	end)

	Tw.cancel(backdrop, "BackgroundTransparency")
	backdrop.Visible = true
	backdrop.Active = false
	backdrop.BackgroundTransparency = 1

	baseScale = getBaseScale()
	userScale = clampUserScale(userScale)
	local targetScale = getTargetScale()
	if not panelMoved then
		panelCenter = Vector2.new(viewportW / 2, viewportH / 2)
	end
	panelCenter = clampPanelCenter(panelCenter)

	Tw.cancel(panelRoot, "Position")
	Tw.cancel(panelScale, "Scale")
	panelRoot.Visible = true
	panelRoot.Position = UDim2.fromOffset(panelCenter.X, panelCenter.Y + 24)
	panelScale.Scale = targetScale * 0.92

	-- Без затемнения и блюра: фон остаётся полностью прозрачным.
	Tw.tween(panelRoot, "Position", UDim2.fromOffset(panelCenter.X, panelCenter.Y), 0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	Tw.tween(panelScale, "Scale", targetScale, 0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

	ContextActionService:BindActionAtPriority(ACTIONS.CLOSE, onEscapeAction, false, ACTIONS.ESCAPE_PRIORITY, Enum.KeyCode.Escape)
	registerMenuOpen()
end

local function onToggleAction(_, inputState)
	if UserInputService:GetFocusedTextBox() then
		return Enum.ContextActionResult.Pass
	end

	if inputState == Enum.UserInputState.Begin then
		if isOpen then
			closeMenu()
		else
			openMenu()
		end
	end

	return Enum.ContextActionResult.Sink
end

if deviceType == "computer" then
	ContextActionService:BindAction(ACTIONS.TOGGLE, onToggleAction, false, Enum.KeyCode.LeftControl)
end

camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	screenResolution = getViewportSize()
	viewportW = screenResolution.X
	viewportH = screenResolution.Y
	screenGui:SetAttribute("ScreenWidth", math.floor(viewportW))
	screenGui:SetAttribute("ScreenHeight", math.floor(viewportH))

	stopPanelResize()
	baseScale = getBaseScale()
	userScale = clampUserScale(userScale)
	local targetScale = getTargetScale()

	if not panelMoved then
		panelCenter = Vector2.new(viewportW / 2, viewportH / 2)
	else
		panelCenter = clampPanelCenter(panelCenter)
	end

	Tw.cancel(panelRoot, "Position")
	if isOpen then
		Tw.tween(panelScale, "Scale", targetScale, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		if panelDragging then
			panelRoot.Position = UDim2.fromOffset(panelCenter.X, panelCenter.Y)
		else
			Tw.tween(panelRoot, "Position", UDim2.fromOffset(panelCenter.X, panelCenter.Y), 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
	else
		Tw.cancel(panelScale, "Scale")
		panelRoot.Position = UDim2.fromOffset(panelCenter.X, panelCenter.Y + 24)
		panelScale.Scale = targetScale * 0.92
	end

	if not openMoved then
		openPos = Vector2.new(viewportW / 2 + openWidth / 2, viewportH / 2 + openHeight / 2)
	end
	applyOpenPos()
	layoutEasterEgg(true)
	layoutHint(hintVisible)
end)

-- ============================================================
-- 8. Обработчики элементов управления
-- ============================================================

-- Закрытие по фону: только чистый клик/тап по самому фону без смещения.
-- Если начал тянуть панель, кнопку или ползунок — меню не закроется.
backdrop.InputBegan:Connect(function(input)
	if not isOpen then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	-- Ввод проходит сквозь неактивные Frame, поэтому клики по самой панели игнорируем.
	local scale = panelScale.Scale
	if math.abs(input.Position.X - panelCenter.X) <= PANEL_W * scale * 0.5
		and math.abs(input.Position.Y - panelCenter.Y) <= PANEL_H * scale * 0.5 then
		return
	end

	cancelBackdropPress()
	backdropPressed = true
	backdropPressType = input.UserInputType
	backdropPressX = input.Position.X
	backdropPressY = input.Position.Y

	backdropMoveConn = UserInputService.InputChanged:Connect(function(changed)
		if not backdropPressed then
			return
		end
		if backdropPressType == Enum.UserInputType.MouseButton1 then
			if changed.UserInputType ~= Enum.UserInputType.MouseMovement then
				return
			end
			if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				cancelBackdropPress()
				return
			end
		elseif changed.UserInputType ~= Enum.UserInputType.Touch then
			return
		end

		local dx = changed.Position.X - backdropPressX
		local dy = changed.Position.Y - backdropPressY
		if dx * dx + dy * dy > BACKDROP_TAP_SLOP_SQ then
			cancelBackdropPress()
		end
	end)

	backdropEndConn = UserInputService.InputEnded:Connect(function(ended)
		if not backdropPressed then
			return
		end
		local endsPress = if backdropPressType == Enum.UserInputType.MouseButton1
			then ended.UserInputType == Enum.UserInputType.MouseButton1
			else ended.UserInputType == Enum.UserInputType.Touch
		if not endsPress then
			return
		end

		local dx = ended.Position.X - backdropPressX
		local dy = ended.Position.Y - backdropPressY
		local cleanTap = dx * dx + dy * dy <= BACKDROP_TAP_SLOP_SQ
		cancelBackdropPress()

		if cleanTap and isOpen and not panelDragging and not panelResizing then
			closeMenu()
		end
	end)
end)

closeButton.Activated:Connect(closeMenu)

-- Перетаскивание панели за заголовок (никогда не закрывает меню)
dragArea.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if not isOpen or panelDragging or panelResizing then
		return
	end

	cancelBackdropPress()
	panelDragging = true
	panelDragStarted = false
	panelDragStart = Vector2.new(input.Position.X, input.Position.Y)
	panelPointerX = input.Position.X
	panelPointerY = input.Position.Y
	panelPointerDirty = false

	-- Берём центр из Position панели, а не из AbsolutePosition:
	-- AbsolutePosition считается от нижней границы топбара и даёт сдвиг вверх.
	Tw.cancel(panelRoot, "Position")
	local pos = panelRoot.Position
	panelDragStartCenter = Vector2.new(
		pos.X.Scale * viewportW + pos.X.Offset,
		pos.Y.Scale * viewportH + pos.Y.Offset
	)
	panelCenter = clampPanelCenter(panelDragStartCenter)

	panelRenderConn = RunService.RenderStepped:Connect(flushPanelDrag)

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		panelMoveConn = UserInputService.InputChanged:Connect(function(changed)
			if changed.UserInputType ~= Enum.UserInputType.MouseMovement then
				return
			end
			if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				panelPointerX = changed.Position.X
				panelPointerY = changed.Position.Y
				panelPointerDirty = true
			else
				stopPanelDrag()
			end
		end)
		panelEndConn = UserInputService.InputEnded:Connect(function(ended)
			if ended.UserInputType == Enum.UserInputType.MouseButton1 then
				panelPointerX = ended.Position.X
				panelPointerY = ended.Position.Y
				panelPointerDirty = true
				flushPanelDrag()
				stopPanelDrag()
			end
		end)
	else
		panelMoveConn = UserInputService.InputChanged:Connect(function(changed)
			if changed.UserInputType == Enum.UserInputType.Touch then
				panelPointerX = changed.Position.X
				panelPointerY = changed.Position.Y
				panelPointerDirty = true
			end
		end)
		panelEndConn = UserInputService.InputEnded:Connect(function(ended)
			if ended.UserInputType == Enum.UserInputType.Touch then
				panelPointerX = ended.Position.X
				panelPointerY = ended.Position.Y
				panelPointerDirty = true
				flushPanelDrag()
				stopPanelDrag()
			end
		end)
	end
end)

-- Изменение размера панели за ручку в правом нижнем углу (не закрывает меню)
resizeHandle.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if not isOpen or panelResizing then
		return
	end

	cancelBackdropPress()
	stopPanelDrag()
	for _, stopDrag in ipairs(sliderDragStoppers) do
		stopDrag()
	end

	panelResizing = true
	panelResizeStarted = false
	panelResizeStart = Vector2.new(input.Position.X, input.Position.Y)
	panelResizePointerX = input.Position.X
	panelResizePointerY = input.Position.Y
	panelResizePointerDirty = false

	Tw.cancel(panelRoot, "Position")
	Tw.cancel(panelScale, "Scale")
	baseScale = getBaseScale()
	userScale = clampUserScale(userScale)
	panelCenter = clampPanelCenter(panelCenter)

	local startScale = getTargetScale()
	panelRoot.Position = UDim2.fromOffset(panelCenter.X, panelCenter.Y)
	panelScale.Scale = startScale
	panelResizeStartScale = startScale
	panelResizeStartW = PANEL_W * startScale
	panelResizeStartH = PANEL_H * startScale
	panelResizeDenom = panelResizeStartW * panelResizeStartW + panelResizeStartH * panelResizeStartH
	panelResizeTopLeft = Vector2.new(
		panelCenter.X - panelResizeStartW * 0.5,
		panelCenter.Y - panelResizeStartH * 0.5
	)

	panelResizeRenderConn = RunService.RenderStepped:Connect(flushPanelResize)

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		panelResizeMoveConn = UserInputService.InputChanged:Connect(function(changed)
			if changed.UserInputType ~= Enum.UserInputType.MouseMovement then
				return
			end
			if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				panelResizePointerX = changed.Position.X
				panelResizePointerY = changed.Position.Y
				panelResizePointerDirty = true
			else
				stopPanelResize()
			end
		end)
		panelResizeEndConn = UserInputService.InputEnded:Connect(function(ended)
			if ended.UserInputType == Enum.UserInputType.MouseButton1 then
				panelResizePointerX = ended.Position.X
				panelResizePointerY = ended.Position.Y
				panelResizePointerDirty = true
				flushPanelResize()
				stopPanelResize()
			end
		end)
	else
		panelResizeMoveConn = UserInputService.InputChanged:Connect(function(changed)
			if changed.UserInputType == Enum.UserInputType.Touch then
				panelResizePointerX = changed.Position.X
				panelResizePointerY = changed.Position.Y
				panelResizePointerDirty = true
			end
		end)
		panelResizeEndConn = UserInputService.InputEnded:Connect(function(ended)
			if ended.UserInputType == Enum.UserInputType.Touch then
				panelResizePointerX = ended.Position.X
				panelResizePointerY = ended.Position.Y
				panelResizePointerDirty = true
				flushPanelResize()
				stopPanelResize()
			end
		end)
	end
end)

-- Плавающая кнопка «Меню»
-- ПК: клик — открыть меню, перетаскивание мышью — сдвинуть кнопку.
-- Телефон/планшет: тап — открыть меню, удержание (~0.45 с) — включить перетаскивание.
local function onOpenPointerChanged(changed)
	if not openPressed then
		return
	end

	if openPressInputType == Enum.UserInputType.MouseButton1 then
		if changed.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
			resetOpenPress(true)
			return
		end

		local px = changed.Position.X
		local py = changed.Position.Y
		if not openDragging then
			local dx = px - openDragStart.X
			local dy = py - openDragStart.Y
			if dx * dx + dy * dy < OPEN_MOUSE_DRAG_SLOP_SQ then
				return
			end
			openDragging = true
			openDragReady = true
			openMoved = true
			Tw.cancel(openScale, "Scale")
			Tw.cancel(openGlow, "BackgroundTransparency")
			Tw.set(openScale, "Scale", 1.06)
			Tw.tween(openGlow, "BackgroundTransparency", 0.6, 0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
		openPointerX = px
		openPointerY = py
		openPointerDirty = true
	elseif openPressInputType == Enum.UserInputType.Touch and changed.UserInputType == Enum.UserInputType.Touch then
		local px = changed.Position.X
		local py = changed.Position.Y
		if not openDragReady then
			local dx = px - openDragStart.X
			local dy = py - openDragStart.Y
			if dx * dx + dy * dy > OPEN_TOUCH_CANCEL_SLOP_SQ then
				-- Слишком рано повели палец: это не тап и ещё не удержание
				resetOpenPress(true)
			end
			return
		end
		openPointerX = px
		openPointerY = py
		openPointerDirty = true
	end
end

local function onOpenPointerEnded(ended)
	if not openPressed then
		return
	end

	if openPressInputType == Enum.UserInputType.MouseButton1 then
		if ended.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		local wasDragging = openDragging
		if wasDragging then
			openPointerX = ended.Position.X
			openPointerY = ended.Position.Y
			openPointerDirty = true
			flushOpenDrag()
		end
		resetOpenPress(wasDragging)
		if not wasDragging and openRoot.Visible and not isOpen then
			openMenu()
		end
	elseif openPressInputType == Enum.UserInputType.Touch then
		if ended.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local wasDragging = openDragging or openDragReady
		if openDragging then
			flushOpenDrag()
		end
		local isTap = not wasDragging
		resetOpenPress(wasDragging)
		if isTap and openRoot.Visible and not isOpen then
			openMenu()
		end
	end
end

openButton.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	if not openRoot.Visible or isOpen or openPressed then
		return
	end

	Tw.cancel(openScale, "Scale")
	Tw.cancel(openGlow, "BackgroundTransparency")
	Tw.cancel(openHoldFill, "Size")
	openPressed = true
	openPressInputType = input.UserInputType
	openDragReady = false
	openDragging = false
	openDragStart = Vector2.new(input.Position.X, input.Position.Y)
	openDragStartPos = openPos
	openPointerX = input.Position.X
	openPointerY = input.Position.Y
	openPointerDirty = false
	openPressToken += 1
	local token = openPressToken

	-- Слушатели живут только пока кнопка зажата (не грузят InputChanged/InputEnded постоянно).
	openRenderConn = RunService.RenderStepped:Connect(flushOpenDrag)
	openMoveConn = UserInputService.InputChanged:Connect(onOpenPointerChanged)
	openEndConn = UserInputService.InputEnded:Connect(onOpenPointerEnded)

	if input.UserInputType == Enum.UserInputType.Touch then
		openScale.Scale = 0.96
		showOpenHoldProgress()
		task.delay(OPEN_HOLD_TIME, function()
			if token ~= openPressToken or not openPressed or isOpen or not openRoot.Visible then
				return
			end
			-- Палец удержан достаточно долго — включаем режим перетаскивания
			openDragReady = true
			openDragging = true
			openMoved = true
			hideOpenHoldProgress()
			Tw.cancel(openScale, "Scale")
			Tw.cancel(openGlow, "BackgroundTransparency")
			Tw.tween(openScale, "Scale", 1.08, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			Tw.tween(openGlow, "BackgroundTransparency", 0.52, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end)
	else
		openScale.Scale = 0.98
	end
end)

closeButton.MouseEnter:Connect(function()
	Tw.tween(closeButton, "BackgroundTransparency", 0.86, 0.15)
end)
closeButton.MouseLeave:Connect(function()
	Tw.tween(closeButton, "BackgroundTransparency", 0.94, 0.2)
end)

openButton.MouseEnter:Connect(function()
	if not openRoot.Visible or isOpen or openPressed or openDragging then
		return
	end
	Tw.tween(openScale, "Scale", 1.04, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Tw.tween(openGlow, "BackgroundTransparency", 0.72, 0.16)
end)
openButton.MouseLeave:Connect(function()
	if not openRoot.Visible or isOpen or openPressed or openDragging then
		return
	end
	Tw.tween(openScale, "Scale", 1, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Tw.tween(openGlow, "BackgroundTransparency", 0.82, 0.2)
end)

local function bindTab(tabName, tabButton)
	tabButton.MouseEnter:Connect(function()
		if activeTab ~= tabName then
			Tw.tween(tabButton, "TextColor3", COLORS.tabHover, 0.16)
		end
	end)
	tabButton.MouseLeave:Connect(function()
		if activeTab ~= tabName then
			Tw.tween(tabButton, "TextColor3", COLORS.tabIdle, 0.18)
		end
	end)
	tabButton.Activated:Connect(function()
		switchTab(tabName, false)
	end)
end

for tabName, tabButton in pairs(tabs) do
	bindTab(tabName, tabButton)
end

local function bindLangButton(code, button)
	button.MouseEnter:Connect(function()
		if settings.language ~= code then
			Tw.tween(button, "TextColor3", COLORS.tabHover, 0.16)
		end
	end)
	button.MouseLeave:Connect(function()
		if settings.language ~= code then
			Tw.tween(button, "TextColor3", COLORS.tabIdle, 0.18)
		end
	end)
	button.Activated:Connect(function()
		if settings.language == code then
			return
		end
		setLanguage(code, true)
		scheduleSave()
	end)
end

for code, button in pairs(langButtons) do
	bindLangButton(code, button)
end

local function bindSwatch(swatch)
	local button = swatch.button
	local fill = swatch.fill

	button.MouseEnter:Connect(function()
		local hoverSize = if swatch.selected then UDim2.fromOffset(22, 22) else UDim2.fromOffset(27, 27)
		Tw.tween(fill, "Size", hoverSize, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end)
	button.MouseLeave:Connect(function()
		local restSize = if swatch.selected then UDim2.fromOffset(20, 20) else UDim2.fromOffset(24, 24)
		Tw.tween(fill, "Size", restSize, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	end)
	button.Activated:Connect(function()
		local presetColor = swatch.color
		local h, s, v = Shared.rgbToHsv(presetColor.R, presetColor.G, presetColor.B)
		hsv.h, hsv.s, hsv.v = h, s, v
		applyColor(presetColor, true)
		scheduleSave()
	end)
end

for _, swatch in ipairs(swatches) do
	bindSwatch(swatch)
end

local function sliderValueFromX(slider, xPos)
	-- Считаем по фактической дорожке: так значение точное при любом масштабе экрана
	local absX = slider.rail.AbsolutePosition.X
	local absWidth = math.max(slider.rail.AbsoluteSize.X, 1)
	return math.clamp((xPos - absX) / absWidth, 0, 1)
end

local function bindSlider(sliderKey, slider)
	local moveConn = nil
	local endConn = nil
	local renderConn = nil
	local dragType = nil
	local pendingX = 0
	local pendingDirty = false
	local sliderChanged = false

	local function applyFromX(xPos)
		local normalized = sliderValueFromX(slider, xPos)
		if normalized == hsv[sliderKey] then
			return
		end
		hsv[sliderKey] = normalized
		sliderChanged = true
		local color = Shared.hsvToColor3(hsv.h, hsv.s, hsv.v)
		applyColor(color, false, sliderKey)
	end

	local function flushPending()
		if not pendingDirty or not slider.dragging then
			return
		end
		pendingDirty = false
		applyFromX(pendingX)
	end

	local function stopDrag()
		if not slider.dragging then
			return
		end
		flushPending()
		slider.dragging = false
		dragType = nil
		pendingDirty = false
		if moveConn then
			moveConn:Disconnect()
			moveConn = nil
		end
		if endConn then
			endConn:Disconnect()
			endConn = nil
		end
		if renderConn then
			renderConn:Disconnect()
			renderConn = nil
		end
		Tw.tween(slider.handleScale, "Scale", 1, 0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		-- Сохранение запускаем один раз после отпускания, а не на каждое движение.
		if sliderChanged then
			sliderChanged = false
			scheduleSave()
		end
	end

	slider.hit.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if slider.dragging or not isOpen then
			return
		end

		slider.dragging = true
		dragType = input.UserInputType
		sliderChanged = false
		pendingDirty = false
		Tw.tween(slider.handleScale, "Scale", 1.28, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		applyFromX(input.Position.X)

		renderConn = RunService.RenderStepped:Connect(flushPending)
		if dragType == Enum.UserInputType.MouseButton1 then
			moveConn = UserInputService.InputChanged:Connect(function(changed)
				if changed.UserInputType ~= Enum.UserInputType.MouseMovement then
					return
				end
				if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
					pendingX = changed.Position.X
					pendingDirty = true
				else
					stopDrag()
				end
			end)
			endConn = UserInputService.InputEnded:Connect(function(ended)
				if ended.UserInputType == Enum.UserInputType.MouseButton1 then
					pendingDirty = false
					applyFromX(ended.Position.X)
					stopDrag()
				end
			end)
		else
			moveConn = UserInputService.InputChanged:Connect(function(changed)
				if dragType == Enum.UserInputType.Touch and changed.UserInputType == Enum.UserInputType.Touch then
					pendingX = changed.Position.X
					pendingDirty = true
				end
			end)
			endConn = UserInputService.InputEnded:Connect(function(ended)
				if dragType == Enum.UserInputType.Touch and ended.UserInputType == Enum.UserInputType.Touch then
					stopDrag()
				end
			end)
		end
	end)

	slider.hit.MouseEnter:Connect(function()
		if not slider.dragging then
			Tw.tween(slider.handleScale, "Scale", 1.12, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
	end)
	slider.hit.MouseLeave:Connect(function()
		if not slider.dragging then
			Tw.tween(slider.handleScale, "Scale", 1, 0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end
	end)

	table.insert(sliderDragStoppers, stopDrag)
end

for key, slider in pairs(sliders) do
	bindSlider(key, slider)
end

-- ============================================================
-- 9. Начальное состояние и очистка
-- ============================================================

do
	local guiParent = Shared.GuiHost.parent(screenGui)
	if guiParent then
		print("[MiniMenu] GUI размещён в: " .. tostring(guiParent.Name or guiParent.ClassName or "?"))
	else
		warn("[MiniMenu] Не удалось определить родителя GUI — меню может быть не видно")
	end
end

applyTheme(currentAccent, false)
applyLanguage()
refreshSwatches()
updateSliderVisuals(false)
switchTab("home", true)

local initialStatus = "sessionOnly"
if saveRemote and fetchOk and storageAvailable then
	initialStatus = "saved"
end
setSaveStatus(initialStatus)

-- Первая подсказка появится в случайный момент через 1–7 часов,
-- затем пауза снова выбирается случайно в этом диапазоне.
scheduleHint()

screenGui.Destroying:Connect(function()
	stopPanelResize()
	hintDestroyed = true
	hintToken += 1
	hintVisible = false
end)

-- ============================================================
-- 10. Перенесённые вкладки: Главная, Pulse FARM, Legit Farm, Другие скрипты, Соц сети
-- ============================================================

-- screenGui и pages создаются после моста — докладываем их в таблицу.
Shared.MigratedBridge.screenGui = screenGui
Shared.MigratedBridge.pages = pages

local function installMigratedTabs()
	local bridge = Shared.MigratedBridge
	local THEME = bridge.theme
	local accentListeners = bridge.listeners
	local tweenFast = bridge.tweenFast
	local tweenMed = bridge.tweenMed
	local Players = bridge.players
	local RunService = bridge.runService
	local TweenService = bridge.tweenService
	local UserInputService = bridge.userInputService
	local player = bridge.player
	local playerGui = bridge.playerGui
	local VirtualUser = bridge.virtualUser
	local screenGui = bridge.screenGui
	local pages = bridge.pages
	local gui = screenGui

local function createToggle(page, text, default, callback)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = THEME.surface
	row.BorderSizePixel = 0
	row.Parent = page
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	addThemeTarget(row, "BackgroundColor3", "surface")

	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(14, 0)
	label.Size = UDim2.new(1, -80, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 14
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = THEME.text
	label.Text = text
	label.Parent = row

	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(1, 0.5)
	track.Position = UDim2.new(1, -14, 0.5, 0)
	track.Size = UDim2.fromOffset(40, 22)
	track.BackgroundColor3 = THEME.surfaceSoft
	track.BorderSizePixel = 0
	track.Parent = row
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Position = UDim2.new(0, 3, 0.5, 0)
	knob.Size = UDim2.fromOffset(16, 16)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.ZIndex = 2
	knob.Parent = track
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local state = default

	local function render()
		TweenService:Create(track, tweenFast, {
			BackgroundColor3 = state and THEME.accent or THEME.surfaceSoft,
		}):Play()
		TweenService:Create(knob, tweenFast, {
			Position = UDim2.new(0, state and 21 or 3, 0.5, 0),
			BackgroundColor3 = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(220, 222, 230),
		}):Play()
	end

	local button = Instance.new("TextButton")
	button.Text = ""
	button.BackgroundTransparency = 1
	button.Size = UDim2.fromScale(1, 1)
	button.ZIndex = 3
	button.Parent = row
	button.Activated:Connect(function()
		state = not state
		render()
		callback(state)
	end)

	table.insert(accentListeners, render)

	render()
	return row
end

local function createSlider(page, text, min, max, default, callback)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 60)
	row.BackgroundColor3 = THEME.surface
	row.BorderSizePixel = 0
	row.Parent = page
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	addThemeTarget(row, "BackgroundColor3", "surface")

	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(14, 10)
	label.Size = UDim2.new(1, -80, 0, 16)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = THEME.text
	label.Text = text
	label.Parent = row

	local valueLabel = Instance.new("TextLabel")
	valueLabel.AnchorPoint = Vector2.new(1, 0)
	valueLabel.Position = UDim2.new(1, -14, 0, 10)
	valueLabel.Size = UDim2.fromOffset(64, 16)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Font = Enum.Font.GothamBold
	valueLabel.TextSize = 12
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.TextColor3 = THEME.accentText or THEME.accent
	valueLabel.Parent = row

	local bar = Instance.new("Frame")
	bar.Position = UDim2.new(0, 14, 0, 40)
	bar.Size = UDim2.new(1, -28, 0, 6)
	bar.BackgroundColor3 = THEME.surfaceSoft
	bar.BorderSizePixel = 0
	bar.Parent = row
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
	addThemeTarget(bar, "BackgroundColor3", "surfaceSoft")

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = THEME.accent
	fill.BorderSizePixel = 0
	fill.Parent = bar
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Position = UDim2.new(1, 0, 0.5, 0)
	knob.Size = UDim2.fromOffset(14, 14)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.BorderSizePixel = 0
	knob.ZIndex = 2
	knob.Parent = fill
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local hitbox = Instance.new("TextButton")
	hitbox.Position = UDim2.new(0, 14, 0, 32)
	hitbox.Size = UDim2.new(1, -28, 0, 22)
	hitbox.BackgroundTransparency = 1
	hitbox.Text = ""
	hitbox.ZIndex = 3
	hitbox.Parent = row

	local value = math.clamp(default, min, max)

	local function format(number)
		if max - min >= 10 then
			return string.format("%d", math.floor(number + 0.5))
		end
		return string.format("%.1f", number)
	end

	local function update(newValue, notify)
		value = math.clamp(newValue, min, max)
		local alpha = (value - min) / (max - min)
		fill.Size = UDim2.fromScale(alpha, 1)
		valueLabel.Text = format(value)
		if notify then
			callback(value)
		end
	end

	local function setFromX(x)
		local alpha = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		update(min + (max - min) * alpha, true)
	end

	local dragging = false
	hitbox.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging
			and (input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	table.insert(accentListeners, function()
		fill.BackgroundColor3 = THEME.accent
		valueLabel.TextColor3 = THEME.accentText or THEME.accent
	end)

	update(value, false)

	local function setValue(newValue)
		update(newValue, true)
	end

	return row, setValue
end

local function createToggleButton(page, text, default, callback)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 44)
	button.BackgroundColor3 = THEME.surface
	button.AutoButtonColor = false
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.Text = text
	button.Parent = page
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = THEME.accent
	stroke.Thickness = 1
	stroke.Transparency = 0.6
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local state = default

	local function render()
		button.TextColor3 = state and Color3.fromRGB(255, 255, 255) or (THEME.accentText or THEME.accent)
		stroke.Transparency = state and 1 or 0.6
		TweenService:Create(button, tweenFast, {
			BackgroundColor3 = state and THEME.accent or THEME.surface,
		}):Play()
	end

	button.MouseEnter:Connect(function()
		if not state then
			TweenService:Create(button, tweenFast, { BackgroundColor3 = THEME.surfaceSoft }):Play()
		end
	end)
	button.MouseLeave:Connect(function()
		if not state then
			TweenService:Create(button, tweenFast, { BackgroundColor3 = THEME.surface }):Play()
		end
	end)

	local function applyState(newState, notify)
		newState = newState == true
		if state == newState then
			return
		end
		state = newState
		render()
		if notify and type(callback) == "function" then
			callback(state)
		end
	end

	button.Activated:Connect(function()
		applyState(not state, true)
	end)

	table.insert(accentListeners, function()
		stroke.Color = THEME.accent
		render()
	end)

	render()
	return button, function(value) applyState(value, true) end, function() return state end
end

-- Обычная кнопка действия (не переключатель): используется для запуска скриптов.
local function createActionButton(page, text, callback)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 44)
	button.BackgroundColor3 = THEME.surface
	button.AutoButtonColor = false
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.Text = text
	button.TextColor3 = THEME.accentText or THEME.accent
	button.Parent = page
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
	addThemeTarget(button, "BackgroundColor3", "surface")

	local stroke = Instance.new("UIStroke")
	stroke.Color = THEME.accent
	stroke.Thickness = 1
	stroke.Transparency = 0.6
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	button.MouseEnter:Connect(function()
		TweenService:Create(button, tweenFast, { BackgroundColor3 = THEME.surfaceSoft }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, tweenFast, { BackgroundColor3 = THEME.surface }):Play()
	end)
	button.Activated:Connect(function()
		if type(callback) == "function" then
			callback()
		end
	end)

	table.insert(accentListeners, function()
		stroke.Color = THEME.accent
		button.TextColor3 = THEME.accentText or THEME.accent
	end)

	return button
end

	-- Страницы источника — прокручиваемые списки; создаём такие же внутри страниц MiniMenu.
	local function makeMigratedHost(page)
		local host = Instance.new("ScrollingFrame")
		host.Name = "Content"
		host.Size = UDim2.fromScale(1, 1)
		host.BackgroundTransparency = 1
		host.BorderSizePixel = 0
		host.Active = false -- не перехватывает ПКМ: камера вращается над списком
		host.ScrollBarThickness = 4
		host.ScrollBarImageColor3 = THEME.stroke
		addThemeTarget(host, "ScrollBarImageColor3", "stroke")
		host.ScrollBarImageTransparency = 0.3
		host.ScrollingDirection = Enum.ScrollingDirection.Y
		host.AutomaticCanvasSize = Enum.AutomaticSize.Y
		host.CanvasSize = UDim2.new(0, 0, 0, 0)
		host.Parent = page

		local pagePadding = Instance.new("UIPadding")
		pagePadding.PaddingRight = UDim.new(0, 8)
		pagePadding.Parent = host

		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 8)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = host
		return host
	end

	local mainPage = makeMigratedHost(pages.home)
	local pulseFarmPage = makeMigratedHost(pages.pulse)
	local legitPage = makeMigratedHost(pages.legit)
	local otherPage = makeMigratedHost(pages.other)
	local socialPage = makeMigratedHost(pages.social)

-- ============================ Другие скрипты: Anti AFK ============================
-- Вкладка « Другие скрипты»: одна кнопка «Anti AFK» открывает встроенное окно
-- (переименованный Rice Anti-Afk без строки автора).
local antiAfkGui
local antiAfkIdledConnection
local antiAfkIdledOwner

local function antiAfkDisconnect()
	if antiAfkIdledConnection then
		antiAfkIdledConnection:Disconnect()
		antiAfkIdledConnection = nil
	end
	antiAfkIdledOwner = nil
end

local function antiAfkDestroyWindows()
	antiAfkDisconnect()
	local old = antiAfkGui
	antiAfkGui = nil
	if old then
		pcall(function()
			old:Destroy()
		end)
	end

	-- Убираем и окна, оставшиеся от прошлых запусков/старого скрипта,
	-- во всех возможных родителях (gethui/CoreGui/PlayerGui).
	Shared.GuiHost.destroyOld({ "Rice", "AntiAFK" })
end

local function antiAfkPulse()
	-- Один импульс VirtualUser в ответ на Idled (без устаревшего ожидания).
	local virtualUser = VirtualUser or Shared.ExecutorCompat.virtualUser()
	if not virtualUser then
		return
	end

	local camera = workspace.CurrentCamera
	local cameraFrame = (camera and camera.CFrame) or CFrame.new()
	pcall(function()
		virtualUser:Button2Down(Vector2.new(0, 0), cameraFrame)
	end)
	task.wait(1)
	pcall(function()
		virtualUser:Button2Up(Vector2.new(0, 0), cameraFrame)
	end)
end

local function launchAntiAfk()
	-- Повторный запуск не плодит окна и подключения: старые удаляем/отключаем.
	antiAfkDestroyWindows()

	local rice = Instance.new("ScreenGui")
	rice.Name = "AntiAFK"
	rice.ResetOnSpawn = false
	rice.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- gethui()/CoreGui → PlayerGui; если ни один вариант недоступен — выходим.
	Shared.ExecutorCompat.protectGui(rice)
	local guiParent = Shared.GuiHost.parent(rice)
	if not guiParent or not rice.Parent then
		return nil
	end
	antiAfkGui = rice

	local main = Instance.new("Frame")
	main.Name = "Main"
	main.Parent = rice
	main.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	main.BorderSizePixel = 0
	main.Position = UDim2.new(0.321207851, 0, 0.409807354, 0)
	main.Size = UDim2.new(0, 295, 0, 116)
	main.Visible = false
	main.Active = true
	main.Draggable = true

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Parent = main
	title.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
	title.BorderSizePixel = 0
	title.Size = UDim2.new(0, 295, 0, 16)
	title.Font = Enum.Font.GothamBold
	title.Text = "Anti AFK"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextScaled = true
	title.TextSize = 12
	title.TextWrapped = true

	-- Строка автора (TextLabel) намеренно не создаётся: окно без подписи.

	local activate = Instance.new("TextButton")
	activate.Name = "Activate"
	activate.Parent = main
	activate.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	activate.BorderColor3 = Color3.fromRGB(27, 42, 53)
	activate.BorderSizePixel = 0
	activate.Position = UDim2.new(0.0330629945, 0, 0.243326917, 0)
	activate.Size = UDim2.new(0, 274, 0, 59)
	activate.Font = Enum.Font.GothamBold
	activate.Text = "Activate"
	activate.TextColor3 = Color3.fromRGB(0, 255, 127)
	activate.TextSize = 43
	activate.TextStrokeColor3 = Color3.fromRGB(102, 255, 115)
	activate.TextStrokeTransparency = 0 -- обводка текста должна быть видимой

	local activateCorner = Instance.new("UICorner")
	activateCorner.Parent = activate

	activate.MouseButton1Down:Connect(function()
		if not rice.Parent then
			return
		end
		-- Переподключаем ровно один обработчик Idled: повторные нажатия
		-- не создают дублирующихся подключений VirtualUser.
		antiAfkDisconnect()
		antiAfkIdledOwner = rice
		antiAfkIdledConnection = player.Idled:Connect(function()
			antiAfkPulse()
		end)
	end)

	local openClose = Instance.new("TextButton")
	openClose.Name = "Open/Close"
	openClose.Parent = rice
	openClose.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	openClose.Position = UDim2.new(0.353924811, 0, 0.921739101, 0)
	openClose.Size = UDim2.new(0, 247, 0, 35)
	openClose.Font = Enum.Font.GothamBold
	openClose.Text = "Open/Close"
	openClose.TextColor3 = Color3.fromRGB(255, 255, 255)
	openClose.TextSize = 14

	local openCloseCorner = Instance.new("UICorner")
	openCloseCorner.Parent = openClose

	openClose.MouseButton1Click:Connect(function()
		if main and main.Parent then
			main.Visible = not main.Visible
		end
	end)

	-- При уничтожении окна отключаем его обработчик Idled и чистим ссылки.
	rice.Destroying:Connect(function()
		if antiAfkIdledOwner == rice then
			antiAfkDisconnect()
		end
		if antiAfkGui == rice then
			antiAfkGui = nil
		end
	end)

	return rice
end

local antiAfkLaunchButton = createActionButton(otherPage, "Anti AFK", launchAntiAfk)
antiAfkLaunchButton.Name = "AntiAFKButton"

-- При уничтожении меню закрываем и окно Anti AFK вместе с его подключением Idled.
screenGui.Destroying:Connect(function()
	antiAfkDestroyWindows()
end)

local FARM_SPEED = 20
local FARM_MIN_SPEED = 8
local FARM_MAX_SPEED = 40
local FARM_REACH = 0.5
local FARM_SCAN_CHUNK = 500
local FARM_SWEEP_INTERVAL = 20
local FARM_DRIFT = 6
local FARM_TOUCH_CHECK = 0.5 -- фоновое подтверждение касания, сек
local FARM_READY_DELAY = 0.25 -- пауза перед повтором неудачной цели, сек
local FARM_SKIP_TIME = 60 -- пропуск цели после FARM_FAIL_LIMIT неудач, сек
local FARM_FAIL_LIMIT = 3
local FARM_MAX_ITERATIONS = 8 -- сколько монет можно обработать за один кадр
local FARM_RESET_COOLDOWN = 10
local FARM_COLLECTED_TTL = 10
local FARM_BAG_FULL = 50
local FARM_BAG_MIN = 10
local FARM_BAG_MAX = 500
local FARM_LIE_ANGLE = 90
local FARM_ROLE_WORDS = {
	text = {
		murderer = { "murderer", "murder", "убийца", "убийц", "маньяк" },
		sheriff = { "sheriff", "шериф" },
		innocent = { "innocent", "невин", "мирный" },
	},
}

-- Autofarm на вкладке «Главная»: только монеты — слова в имени части или её
-- родителя (без учёта регистра). Конфеты и сладости сюда не входят.
local FARM_WORDS = {
	"coin",
	"moneda",
	"монет",
}

local FARM_IGNORED = { "gui", "display", "shop", "label", "button", "icon", "text", "sign" }

local farmRunning = false
local farmStepConnection
local farmAddedConnection
local farmRemovedConnection
local farmCharacterConnection
local farmFlightActive = false
local farmFlightCharacter
local farmCollisions = {}
local farmCharacterParts = {}
local farmRecords = {}
local farmScanner
local farmNextSweepAt = 0
local farmTarget
local farmLastCharacter
local farmAutoReset = true -- полный мешок: ресет и фарм монет дальше
local farmRole = "unknown"
local farmRoleAt = 0
local farmPendingTouches = {}
local farmCollected = setmetatable({}, { __mode = "k" })
local farmFailParts = setmetatable({}, { __mode = "k" })
local farmFailStreak = 0
local farmResetAt = 0
local farmResetCount = 0
local farmFullNote = ""
local farmResetPendingAt = 0
local farmResetPendingCharacter
local farmResetSawDead = false
local farmResetDeadAt = 0
local farmHudAt = 0
local farmHudHits = 0
local farmHudClear = 0
local farmHudCacheAt = -math.huge
local farmHudCache = {}
local farmFullLatch = false
local farmStatsLast
local farmStatsGrowing = {}
local farmCapStuck = 0
local farmWatchAt = 0
local farmWatchLast
local farmStatGainAt = {}
local farmStatusLabel
local farmStatusAt = 0

-- string.lower в Roblox не трогает кириллицу, поэтому опускаем регистр сами.
local function farmLower(text)
	local lowered = string.lower(text)
	lowered = string.gsub(lowered, "\208([\144-\159])", function(second)
		return "\208" .. string.char(string.byte(second) + 32)
	end)
	lowered = string.gsub(lowered, "\208([\160-\175])", function(second)
		return "\209" .. string.char(string.byte(second) - 32)
	end)
	lowered = string.gsub(lowered, "\208\129", "\209\145")
	return lowered
end

local function farmMatches(part)
	if not part:IsA("BasePart") then
		return false
	end

	local name = farmLower(part.Name)
	local parent = part.Parent
	local parentName = parent and farmLower(parent.Name) or ""

	local matched = false
	for index = 1, #FARM_WORDS do
		local word = FARM_WORDS[index]
		if string.find(name, word, 1, true) or string.find(parentName, word, 1, true) then
			matched = true
			break
		end
	end
	if not matched then
		return false
	end

	for index = 1, #FARM_IGNORED do
		local word = FARM_IGNORED[index]
		if string.find(name, word, 1, true) or string.find(parentName, word, 1, true) then
			return false
		end
	end

	local character = player.Character
	if character and part:IsDescendantOf(character) then
		return false
	end

	local ancestor = part:FindFirstAncestorOfClass("Model")
	if ancestor and ancestor:FindFirstChildOfClass("Humanoid") then
		return false
	end

	if math.max(part.Size.X, part.Size.Y, part.Size.Z) > 50 then
		return false
	end

	return true
end

-- ============================ Legit Farm ============================
-- Летает (персонаж стоит) к ближайшей монете / снежинке / конфете и собирает без остановки.
local legitFullDetector

local function installLegitFarm(page)
	local COLLECT_WORDS = {"coin", "candy", "candies", "snow", "flake", "sweet", "moneda", "монет", "конфет", "снеж"}
	local IGNORE_WORDS = {"gui", "display", "shop", "label", "button", "icon", "text", "sign"}
	local RANGE = 600
	local REACH = 1.5
	local STUCK_TIME = 2
	local DRIFT = 8
	local TOUCH_WAIT = 1

	local state = {
		enabled = false,
		speed = 20,
		target = nil,
		character = nil,
		align = nil,
		attachment = nil,
		orientation = nil,
		collisions = {},
		skip = setmetatable({}, { __mode = "k" }),
		count = 0,
		statusAt = 0,
		killOnFull = true,
		fullUntil = 0,
		killIndex = 0,
		killAt = 0,
		autoReset = true,
		resetAt = 0,
		resetCount = 0,
		murderer = false,
		rigCharacter = nil,
		candidates = {},
		candidateSet = setmetatable({}, { __mode = "k" }),
		deadCandidates = 0,
		addQueue = {},
		addHead = 1,
		scanSource = nil,
		flightAt = 0,
		anchor = nil,
		collectAt = 0,
		addedConnection = nil,
		removedConnection = nil,
		knifeAt = 0,
		freezeAt = 0,
		frozenCharacter = nil,
		scanAt = 0,
		lastScanAt = 0,
		idle = false,
		idleAt = 0,
		bestDistance = math.huge,
		progressAt = 0,
		touchAt = 0,
		waiting = false,
		roundKnown = false,
		roundActive = false,
		remotesFound = false,
		waitAt = 0,
		counted = setmetatable({}, { __mode = "k" }),
	}

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 26)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = THEME.text
	title.Text = "Legit Farm"
	title.Parent = page

	local hint = Instance.new("TextLabel")
	hint.Size = UDim2.new(1, 0, 0, 46)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.Gotham
	hint.TextSize = 11
	hint.TextWrapped = true
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.TextColor3 = THEME.muted
	hint.Text = "Летает к ближайшей монете, снежинке или конфете и собирает без остановки. Не включай одновременно с другими фермами."
	hint.Parent = page

	local status = Instance.new("TextLabel")
	status.Size = UDim2.new(1, 0, 0, 20)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.GothamMedium
	status.TextSize = 11
	status.TextXAlignment = Enum.TextXAlignment.Left
	status.TextColor3 = THEME.muted
	status.Text = "Статус: выключено"
	status.Parent = page

	local function setStatus(text)
		status.Text = text
	end

	local function renderStatus(mode)
		setStatus(string.format("Статус: %s · Собрано: %d", mode, state.count))
	end

	local function releaseAlign()
		if state.align then
			pcall(function() state.align:Destroy() end)
			state.align = nil
		end
		if state.orientation then
			pcall(function() state.orientation:Destroy() end)
			state.orientation = nil
		end
		if state.attachment then
			pcall(function() state.attachment:Destroy() end)
			state.attachment = nil
		end
	end

	local function ensureAlign(hrp)
		if state.align and state.align.Parent == hrp
			and state.orientation and state.orientation.Parent == hrp
			and state.attachment and state.attachment.Parent == hrp then
			return state.align
		end
		releaseAlign()
		local attachment = Instance.new("Attachment")
		attachment.Parent = hrp
		local align = Instance.new("AlignPosition")
		align.Mode = Enum.PositionAlignmentMode.OneAttachment
		align.Attachment0 = attachment
		align.MaxForce = 1e6
		align.Responsiveness = 200
		align.MaxVelocity = state.speed
		align.Position = hrp.Position
		align.Parent = hrp
		-- Жёстко держим поворот: персонаж летит стоя и не вертится.
		local orientation = Instance.new("AlignOrientation")
		orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
		orientation.Attachment0 = attachment
		orientation.MaxTorque = 1e6
		orientation.Responsiveness = 200
		orientation.CFrame = hrp.CFrame
		orientation.Parent = hrp
		state.align, state.orientation, state.attachment = align, orientation, attachment
		return align
	end

	local function restoreCollisions()
		for part, canCollide in pairs(state.collisions) do
			if part.Parent then
				pcall(function() part.CanCollide = canCollide end)
			end
		end
		state.collisions = {}
	end

	local function freeze(character)
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") then
				if state.collisions[part] == nil then
					state.collisions[part] = part.CanCollide
				end
				if part.CanCollide then
					part.CanCollide = false
				end
			end
		end
	end

	local function matches(part)
		if not part:IsA("BasePart") or not part.CanTouch or part.Transparency >= 0.99 then
			return false
		end
		-- Крупные части (пол, стены, декорации) отсекаем сразу, ещё до строк.
		local size = part.Size
		if math.max(size.X, size.Y, size.Z) > 50 then
			return false
		end

		local name = farmLower(part.Name)
		local parent = part.Parent
		local parentName = parent and parent.Name and farmLower(parent.Name) or ""
		local matched = false
		for index = 1, #COLLECT_WORDS do
			local word = COLLECT_WORDS[index]
			if string.find(name, word, 1, true) or string.find(parentName, word, 1, true) then
				matched = true
				break
			end
		end
		if not matched then
			return false
		end
		for index = 1, #IGNORE_WORDS do
			if string.find(name, IGNORE_WORDS[index], 1, true) then
				return false
			end
		end

		-- Части персонажей (игроков/NPC) проверяем только для уже подходящих
		-- по имени частей — иначе это лишние вызовы для каждой детали карты.
		if parent then
			if parent:FindFirstChildOfClass("Humanoid") then
				return false
			end
			if Players:GetPlayerFromCharacter(parent) then
				return false
			end
		end
		return true
	end

	-- Кэш целей: детали находятся один раз (порциями по кадрам) и дальше
	-- поддерживаются событиями. Полного workspace:GetDescendants() в кадре нет.
	local SCAN_CHUNK = 200
	local SCAN_INTERVAL = 20

	local function clearCandidates()
		state.candidates = {}
		state.candidateSet = setmetatable({}, { __mode = "k" })
		state.deadCandidates = 0
		state.addQueue = {}
		state.addHead = 1
	end

	local function addCandidate(part)
		if not part.Parent then
			return false
		end
		if state.candidateSet[part] then
			return false
		end
		if not matches(part) then
			return false
		end
		state.candidateSet[part] = true
		state.candidates[#state.candidates + 1] = part
		return true
	end

	local function removeCandidate(part)
		if state.candidateSet[part] then
			state.candidateSet[part] = nil
			state.deadCandidates = state.deadCandidates + 1
		end
	end

	-- Новые детали из DescendantAdded разбираем порциями, а не все сразу.
	local function processQueue()
		local queue = state.addQueue
		local processed = 0
		while state.addHead <= #queue and processed < 40 do
			local part = queue[state.addHead]
			queue[state.addHead] = nil
			state.addHead = state.addHead + 1
			processed = processed + 1
			if part.Parent then
				addCandidate(part)
			end
		end
		if state.addHead > #queue then
			state.addQueue = {}
			state.addHead = 1
		end
	end

	local function compactCandidates()
		local list = state.candidates
		local set = state.candidateSet
		local write = 0
		for read = 1, #list do
			local part = list[read]
			if set[part] and part.Parent then
				write = write + 1
				list[write] = part
			else
				set[part] = nil
			end
		end
		for index = #list, write + 1, -1 do
			list[index] = nil
		end
		state.deadCandidates = 0
	end

	-- Плавное сканирование мира: несколько сотен узлов за кадр, без фризов.
	local function startScan()
		if state.scanSource then
			return
		end
		state.scanSource = coroutine.create(function()
			local stack = { workspace }
			local processed = 0
			while #stack > 0 do
				local node = table.remove(stack)
				if node ~= workspace.CurrentCamera and node ~= workspace.Terrain then
					local children = node:GetChildren()
					if node:IsA("BasePart") then
						addCandidate(node)
					end
					for index = #children, 1, -1 do
						stack[#stack + 1] = children[index]
					end
				end
				processed = processed + 1
				if processed % SCAN_CHUNK == 0 then
					coroutine.yield()
				end
			end
			state.scanSource = nil
		end)
	end

	local function stopScan()
		state.scanSource = nil
	end

	local function connectEvents()
		if state.addedConnection then
			return
		end
		state.addedConnection = workspace.DescendantAdded:Connect(function(part)
			-- Не проверяем имя прямо в событии: при загрузке карты событий
			-- сотни, и разбор каждого имени даёт заметный фриз. Складываем
			-- части в очередь, а в кадре обрабатываем небольшими порциями.
			if state.enabled and part:IsA("BasePart") then
				state.addQueue[#state.addQueue + 1] = part
			end
		end)
		state.removedConnection = workspace.DescendantRemoving:Connect(function(part)
			removeCandidate(part)
		end)
	end

	local function disconnectEvents()
		if state.addedConnection then
			state.addedConnection:Disconnect()
			state.addedConnection = nil
		end
		if state.removedConnection then
			state.removedConnection:Disconnect()
			state.removedConnection = nil
		end
	end

	local function pickNearest(position)
		if state.deadCandidates > 0 then
			compactCandidates()
		end
		local best, bestDistance
		local list = state.candidates
		local set = state.candidateSet
		for index = 1, #list do
			local part = list[index]
			if set[part] and not state.skip[part] then
				if not part.Parent or part.Transparency >= 0.99 then
					removeCandidate(part)
				else
					local delta = part.Position - position
					local distance = delta.Magnitude
					if distance <= RANGE and (not bestDistance or distance < bestDistance) then
						best, bestDistance = part, distance
					end
				end
			end
		end
		return best
	end

	-- firetouchinterest ищется через Shared.ExecutorCompat (глобально, getgenv(), syn/fluxus/...),
	-- вызовы идут через pcall с проверкой BasePart и явным state 0/1.
	local function touch(part, hrp)
		return Shared.ExecutorCompat.touch(part, hrp)
	end

	local VICTIM_PARTS = {"HumanoidRootPart", "UpperTorso", "Torso", "LowerTorso", "Head"}

	local function findKnife(character)
		if not character then
			return nil
		end
		for _, name in ipairs({"Knife", "Dagger"}) do
			local tool = character:FindFirstChild(name)
			if tool and tool:IsA("Tool") then
				return tool
			end
		end
		for _, tool in ipairs(character:GetChildren()) do
			if tool:IsA("Tool") and string.find(farmLower(tool.Name), "нож", 1, true) then
				return tool
			end
		end
		local backpack = player:FindFirstChild("Backpack")
		if not backpack then
			return nil
		end
		for _, name in ipairs({"Knife", "Dagger"}) do
			local tool = backpack:FindFirstChild(name)
			if tool and tool:IsA("Tool") then
				return tool
			end
		end
		for _, tool in ipairs(backpack:GetChildren()) do
			if tool:IsA("Tool") and string.find(farmLower(tool.Name), "нож", 1, true) then
				return tool
			end
		end
		return nil
	end

	local function hasKnife(character)
		return findKnife(character) ~= nil
	end

	local function equipKnife(character, humanoid)
		local knife = findKnife(character)
		if not knife then
			return nil
		end
		if knife.Parent ~= character then
			pcall(function() humanoid:EquipTool(knife) end)
			if knife.Parent ~= character then
				pcall(function() knife.Parent = character end)
			end
		end
		return knife, knife:FindFirstChild("Handle") or knife:FindFirstChildWhichIsA("BasePart")
	end

	local function livePlayers(position)
		local list = {}
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player then
				local character = other.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if humanoid and humanoid.Health > 0 and root then
					list[#list + 1] = {player = other, character = character, humanoid = humanoid, root = root,
						distance = (root.Position - position).Magnitude}
				end
			end
		end
		table.sort(list, function(a, b) return a.distance < b.distance end)
		return list
	end

	local function swing(knife)
		pcall(function() knife:Activate() end)
		Shared.ExecutorCompat.clickMouse()
	end

	local function hit(knife, handle, target)
		if handle and Shared.ExecutorCompat.hasTouch() then
			for _, name in ipairs(VICTIM_PARTS) do
				local part = target.character:FindFirstChild(name)
				if part then
					Shared.ExecutorCompat.fireTouch(handle, part, 0)
					Shared.ExecutorCompat.fireTouch(handle, part, 1)
					Shared.ExecutorCompat.fireTouch(part, handle, 0)
					Shared.ExecutorCompat.fireTouch(part, handle, 1)
				end
			end
		end
	end

	-- Аналог "Kill all on full bag (murder role)" из Pulse FARM.
	-- Персонаж стоит на месте, удар дистанционный (firetouchinterest), без задержек.
	local function killAll(character, humanoid, align, hrp)
		align.Position = hrp.Position
		local knife, handle = equipKnife(character, humanoid)
		if not knife then
			return "мешок полон (нет ножа)"
		end
		local targets = livePlayers(hrp.Position)
		if #targets == 0 then
			return "мешок полон (убийца)"
		end
		-- Каждый кадр бьём следующего живого игрока по кругу: никакой задержки.
		state.killIndex = (state.killIndex % #targets) + 1
		hit(knife, handle, targets[state.killIndex])
		swing(knife)
		return "мешок полон (убийца)"
	end

	-- Авторесет (перенесён с «Главной»). Убийце он запрещён — у него автокилл.
	local function resetCharacter()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return false
		end
		pcall(function() humanoid.Health = 0 end)
		if humanoid.Health > 0 then
			pcall(function() character:BreakJoints() end)
		end
		return true
	end

	local function requestReset()
		state.murderer = hasKnife(player.Character)
		if state.murderer then
			renderStatus("убийца — ресет заблокирован")
			return false
		end
		if not resetCharacter() then
			return false
		end
		state.resetCount = state.resetCount + 1
		state.resetAt = os.clock() + 2
		state.fullUntil = 0
		renderStatus("полный мешок → авторесет")
		return true
	end

	-- Включаем «полётный» режим: персонаж висит и летит.
	-- Обход всех частей персонажа делаем не каждый кадр, а раз в 2 секунды.
	local function engage(character, humanoid)
		if not humanoid.PlatformStand then
			humanoid.PlatformStand = true
		end
		if humanoid.AutoRotate then
			humanoid.AutoRotate = false
		end
		local now = os.clock()
		if state.frozenCharacter ~= character or now - state.freezeAt >= 5 then
			state.frozenCharacter = character
			state.freezeAt = now
			freeze(character)
		end
		state.idle = false
		state.idleAt = 0
	end

	-- Целей нет (лобби, между раундами): отпускаем персонажа, чтобы он не висел
	-- замороженным столбом и мог нормально ходить.
	local function disengage()
		releaseAlign()
		restoreCollisions()
		state.frozenCharacter = nil
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.PlatformStand = false
			humanoid.AutoRotate = true
		end
		state.idle = true
	end

	-- Счётчик собранного: одна и та же цель не считается дважды
	-- (касание + серверное событие о сборе).
	local function markCollected(part)
		if not part or state.counted[part] then
			return
		end
		state.counted[part] = true
		state.count = state.count + 1
	end

	local function step()
		if not state.enabled then
			return
		end

		-- Сканируем мир маленькими порциями: один шаг корутины за кадр.
		local scan = state.scanSource
		if scan then
			local ok = coroutine.resume(scan)
			if not ok or coroutine.status(scan) == "dead" then
				state.scanSource = nil
			end
		end
		processQueue()

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if not character or not humanoid or not hrp or humanoid.Health <= 0 then
			state.target = nil
			releaseAlign()
			state.character = nil
			state.idle = false
			state.idleAt = 0
			return
		end

		if state.character ~= character then
			state.character = character
			releaseAlign()
			restoreCollisions()
			state.idle = false
			state.idleAt = 0
			state.scanAt = 0
			state.bestDistance = math.huge
			state.progressAt = 0
			state.touchAt = 0
			-- Новый спавн: стоим и ждём начала раунда, пока на карте нет целей.
			state.waiting = true
			state.waitAt = 0
		end

		-- Всегда R15: RigType выставляем один раз на персонажа.
		if state.rigCharacter ~= character then
			state.rigCharacter = character
			pcall(function() humanoid.RigType = Enum.HumanoidRigType.R15 end)
		end

		local now = os.clock()

		-- Лобби / между раундами: персонаж просто стоит АФК.
		-- Ни фарма, ни авторесета, ни автокилла; цели в лобби игнорируются.
		if state.waiting then
			state.target = nil
			state.fullUntil = 0
			if state.waitAt == 0 then
				state.waitAt = now
			end
			if not state.idle then
				disengage()
			end
			if now >= state.scanAt then
				state.scanAt = now + 1
				if state.roundKnown then
					-- Раунд/лобби известен из событий игры: выходим из ожидания
					-- только когда раунд реально начался.
					if state.roundActive then
						state.waiting = false
						state.waitAt = 0
					else
						-- В лобби цели не копим: память не растёт.
						if #state.candidates > 0 or state.deadCandidates > 0 then
							clearCandidates()
						end
						stopScan()
					end
				elseif not state.remotesFound or now - state.waitAt > 60 then
					-- Событий игры нет (не MM2 или они не приходят):
					-- определяем начало раунда по целям. Скан — не чаще раза в 5 с.
					if now - state.lastScanAt >= 5 then
						state.lastScanAt = now
						startScan()
					end
					if #state.candidates > 0 or hasKnife(character) then
						state.waiting = false
						state.waitAt = 0
					end
				end
			end
			if now - state.statusAt >= 0.5 then
				state.statusAt = now
				renderStatus(state.roundKnown and "лобби — АФК" or "жду начала раунда")
			end
			return
		end

		local full = legitFullDetector ~= nil
			and (state.killOnFull or state.autoReset)
			and legitFullDetector(now) == true
		if full then
			state.fullUntil = now + 2
		end
		-- Нож ищем не каждый кадр: обход рюкзака раз в 0.35 с вполне достаточно.
		if now - state.knifeAt >= 0.35 then
			state.knifeAt = now
			state.murderer = hasKnife(character)
		end

		if now <= state.fullUntil then
			engage(character, humanoid)
			local align = ensureAlign(hrp)
			align.MaxVelocity = state.speed
			if state.murderer then
				-- Убийца: авторесет запрещён, вместо него автокилл.
				if state.killOnFull then
					-- Удары не чаще 10 раз в секунду: каждый кадр — лишняя нагрузка.
					if now - state.killAt >= 0.1 then
						state.killAt = now
						local note = killAll(character, humanoid, align, hrp)
						if now - state.statusAt >= 0.5 then
							state.statusAt = now
							renderStatus(note)
						end
					end
				else
					align.Position = hrp.Position
					if now - state.statusAt >= 0.5 then
						state.statusAt = now
						renderStatus("мешок полон (убийца)")
					end
				end
				return
			end
			-- Невиновный / шериф: авторесет.
			if state.autoReset and now >= state.resetAt then
				requestReset()
				return
			end
			align.Position = hrp.Position
			if now - state.statusAt >= 0.5 then
				state.statusAt = now
				renderStatus("мешок полон")
			end
			return
		end

		-- Летим прямо в конфету по всем осям. CFrame-движение дешевле физики
		-- AlignPosition и не даёт персонажу «зависать» на месте.
		local flying = false
		if now >= state.scanAt then
			state.scanAt = now + SCAN_INTERVAL
			if #state.candidates < 8 then
				startScan()
			end
		end

		-- Цель собрана или исчезла.
		if state.target and (not state.target.Parent or state.target.Transparency >= 0.99) then
			markCollected(state.target)
			state.skip[state.target] = true
			removeCandidate(state.target)
			state.target = nil
			state.anchor = nil
			state.collectAt = 0
		end

		-- Цель уехала к мешку или её унёс другой игрок: не гонимся за ней.
		if state.target and state.anchor
			and (state.target.Position - state.anchor).Magnitude > DRIFT then
			state.skip[state.target] = true
			removeCandidate(state.target)
			state.target = nil
			state.anchor = nil
			state.collectAt = 0
		end

		if not state.target then
			state.target = pickNearest(hrp.Position)
			state.anchor = state.target and state.target.Position or nil
			state.bestDistance = math.huge
			state.progressAt = now
			state.touchAt = 0
			state.collectAt = 0
		end

		local part = state.target
		if part then
			state.idleAt = 0
			engage(character, humanoid)
			if state.align then
				releaseAlign()
			end
			flying = true

			local partPos = part.Position
			local delta = partPos - hrp.Position
			local distance = delta.Magnitude
			local radius = math.max(part.Size.X, part.Size.Y, part.Size.Z) * 0.5
			local reach = REACH + radius

			if distance <= reach then
				-- Стоим вплотную к конфете и ждём, пока сервер её уберёт.
				hrp.CFrame = CFrame.new(partPos)
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
				touch(part, hrp)
				if state.collectAt == 0 then
					state.collectAt = now
					state.bestDistance = distance
				elseif now - state.collectAt >= TOUCH_WAIT then
					-- Не исчезла за секунду — значит это декорация, пропускаем.
					state.skip[part] = true
					removeCandidate(part)
					state.target = nil
					state.anchor = nil
					state.collectAt = 0
				end
			else
				local frameDelta = math.min(math.max(now - state.flightAt, 0), 0.1)
				local moveDelta = state.speed * frameDelta
				if moveDelta < 0.01 then
					moveDelta = math.min(state.speed / 60, distance)
				end
				moveDelta = math.min(moveDelta, distance)
				local stepPos = hrp.Position + Vector3.new(
					delta.X / distance * moveDelta,
					delta.Y / distance * moveDelta,
					delta.Z / distance * moveDelta
				)
				hrp.CFrame = CFrame.new(stepPos)
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero

				-- Антизалипание: цель не приближается — берём следующую.
				if distance < state.bestDistance - 1 then
					state.bestDistance = distance
					state.progressAt = now
				elseif now - state.progressAt > STUCK_TIME then
					state.skip[part] = true
					state.target = nil
					state.anchor = nil
					state.progressAt = now
				end
			end
		end
		state.flightAt = now

		if not flying then
			-- Целей нет: не держим персонажа в полёте.
			if state.idleAt == 0 then
				state.idleAt = now
			end
			if not state.idle and now - state.idleAt >= 0.5 then
				disengage()
			end
			if now - state.statusAt >= 0.5 then
				state.statusAt = now
				renderStatus(state.idle and "целей нет — жду" or "поиск цели")
			end
			return
		end

		if now - state.statusAt >= 0.5 then
			state.statusAt = now
			renderStatus(state.target == nil and "собирает" or "летит к цели")
		end
	end

	local function setEnabled(value)
		state.enabled = value == true
		Shared.MigratedBridge.farmTimer.set("legit", state.enabled)
		if state.enabled then
			state.target = nil
			state.count = 0
			state.counted = setmetatable({}, { __mode = "k" })
			state.skip = setmetatable({}, { __mode = "k" })
			state.collisions = {}
			state.fullUntil = 0
			state.killIndex = 0
			state.killAt = 0
			state.resetAt = 0
			clearCandidates()
			stopScan()
			state.frozenCharacter = nil
			state.knifeAt = 0
			state.scanAt = 0
			state.idle = false
			state.idleAt = 0
			state.bestDistance = math.huge
			state.progressAt = 0
			state.touchAt = 0
			state.flightAt = 0
			state.anchor = nil
			state.collectAt = 0
			state.waiting = true
			state.waitAt = 0
			connectEvents()
			startScan()
			renderStatus("жду начала раунда")
			if not Shared.ExecutorCompat.hasTouch() then
				renderStatus("нет API касаний (firetouchinterest)")
			end
		else
			state.target = nil
			releaseAlign()
			restoreCollisions()
			disconnectEvents()
			stopScan()
			clearCandidates()
			state.frozenCharacter = nil
			state.character = nil
			state.idle = false
			state.idleAt = 0
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.PlatformStand = false
				humanoid.AutoRotate = true
			end
			setStatus("Статус: выключено")
		end
	end

	RunService.Heartbeat:Connect(step)

	createToggle(page, "Включить Legit Farm", false, setEnabled)
	createSlider(page, "Скорость", 8, 40, state.speed, function(value)
		state.speed = math.floor(value + 0.5)
		if state.align then
			state.align.MaxVelocity = state.speed
		end
	end)
	createToggle(page, "Kill all on full bag (murder role)", true, function(value)
		state.killOnFull = value == true
		state.fullUntil = 0
		state.killIndex = 0
		state.killAt = 0
	end)

	-- ============================ Авторесет (перенесён с «Главной») ============================
	createToggle(page, "Авторесет (полный мешок)", true, function(value)
		state.autoReset = value == true
		state.fullUntil = 0
		state.resetAt = 0
	end)

	local resetInfo = Instance.new("TextLabel")
	resetInfo.Size = UDim2.new(1, 0, 0, 30)
	resetInfo.BackgroundTransparency = 1
	resetInfo.Font = Enum.Font.Gotham
	resetInfo.TextSize = 11
	resetInfo.TextWrapped = true
	resetInfo.TextXAlignment = Enum.TextXAlignment.Left
	resetInfo.TextYAlignment = Enum.TextYAlignment.Center
	resetInfo.TextColor3 = THEME.muted
	resetInfo.Text = "Авторесет: включён"
	resetInfo.Parent = page

	local resetNow = Instance.new("TextButton")
	resetNow.Size = UDim2.new(1, 0, 0, 32)
	resetNow.BackgroundColor3 = THEME.surface
	resetNow.AutoButtonColor = false
	resetNow.Font = Enum.Font.GothamMedium
	resetNow.TextSize = 13
	resetNow.TextColor3 = THEME.accentText or THEME.accent
	resetNow.Text = "Ресетнуть сейчас"
	resetNow.Parent = page
	Instance.new("UICorner", resetNow).CornerRadius = UDim.new(0, 8)
	addThemeTarget(resetNow, "BackgroundColor3", "surface")

	resetNow.MouseEnter:Connect(function()
		resetNow.BackgroundColor3 = THEME.surfaceSoft
	end)
	resetNow.MouseLeave:Connect(function()
		resetNow.BackgroundColor3 = THEME.surface
	end)
	resetNow.Activated:Connect(function()
		state.resetAt = 0
		requestReset()
	end)

	table.insert(accentListeners, function()
		resetNow.TextColor3 = THEME.accentText or THEME.accent
	end)

	task.spawn(function()
		while resetInfo.Parent do
			if not state.enabled then
				resetInfo.TextColor3 = THEME.muted
				resetInfo.Text = "Авторесет: ожидание (Legit Farm выключен)"
			elseif state.murderer then
				resetInfo.TextColor3 = THEME.muted
				resetInfo.Text = "Убийца: авторесет заблокирован · работает автокилл"
			elseif state.autoReset then
				resetInfo.TextColor3 = THEME.accentText or THEME.accent
				resetInfo.Text = "Авторесет: включён · сбросов " .. state.resetCount
			else
				resetInfo.TextColor3 = THEME.muted
				resetInfo.Text = "Авторесет: выключен"
			end
			task.wait(0.5)
		end
	end)

	-- ============================ Раунд / лобби ============================
	-- Раунд определяется по событиям игры (MM2), а не по наличию целей:
	-- иначе монеты/конфеты, лежащие в лобби, включали бы фарм. В лобби
	-- персонаж просто стоит АФК.
	task.spawn(function()
		local ok, storage = pcall(function()
			return game:GetService("ReplicatedStorage")
		end)
		if not ok or not storage then
			return
		end
		local remotes = storage:FindFirstChild("Remotes") or storage:WaitForChild("Remotes", 15)
		if not remotes then
			return
		end
		local gameplay = remotes:FindFirstChild("Gameplay") or remotes:WaitForChild("Gameplay", 15)
		if not gameplay then
			return
		end
		state.remotesFound = true

		local function listen(name, callback)
			local remote = gameplay:FindFirstChild(name)
			if remote then
				pcall(function()
					remote.OnClientEvent:Connect(function() callback() end)
				end)
			end
		end

		local function roundStarted()
			state.roundKnown = true
			state.roundActive = true
			state.waiting = false
			state.scanAt = 0
		end

		listen("RoundStart", roundStarted)
		listen("CoinsStarted", roundStarted)
		listen("RoundEndFade", function()
			-- Раунд закончился: отпускаем персонажа, в лобби он просто стоит.
			state.roundKnown = true
			state.roundActive = false
			state.waiting = true
			state.target = nil
			clearCandidates()
			stopScan()
			state.frozenCharacter = nil
			state.scanAt = 0
			state.idle = false
			state.fullUntil = 0
			state.waitAt = 0
			releaseAlign()
			restoreCollisions()
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.PlatformStand = false
				humanoid.AutoRotate = true
			end
		end)
		listen("CoinCollected", function()
			-- Собрали монету/конфету: сразу переключаемся на следующую.
			local target = state.target
			local character = player.Character
			local hrp = character and character:FindFirstChild("HumanoidRootPart")
			if target and hrp and (target.Position - hrp.Position).Magnitude <= REACH * 2 then
				markCollected(target)
				state.skip[target] = true
				removeCandidate(target)
				state.target = nil
				state.touchAt = 0
			end
		end)
	end)
end

installLegitFarm(legitPage)

local function farmAddRecord(part)
	if not part or not part:IsA("BasePart") or not part.Parent then
		return nil
	end
	local now = os.clock()
	local collectedUntil = farmCollected[part]
	if collectedUntil then
		if collectedUntil > now then
			return nil
		end
		farmCollected[part] = nil
	end

	local record = farmRecords[part]
	if record then
		record.pos = part.Position
		return record
	end

	local size = part.Size
	record = {
		part = part,
		pos = part.Position,
		radius = math.min(size.X, size.Y, size.Z) * 0.5,
		readyAt = 0,
		attempts = 0,
		fails = 0,
		best = math.huge,
		progressAt = 0,
	}
	farmRecords[part] = record
	return record
end

local function farmDropRecord(part)
	if not part or not farmRecords[part] then
		return
	end
	farmRecords[part] = nil
	if farmTarget and farmTarget.part == part then
		farmTarget = nil
	end
end

local function farmNewScanner()
	local stack = { workspace }
	local processed = 0

	return coroutine.create(function()
		while #stack > 0 do
			local node = table.remove(stack)
			if node and node.Parent then
				local children = node:GetChildren()
				if node ~= workspace.CurrentCamera and node ~= workspace.Terrain then
					local record = farmRecords[node]
					if record then
						record.pos = node.Position
					elseif farmMatches(node) then
						farmAddRecord(node)
					end
					for index = #children, 1, -1 do
						stack[#stack + 1] = children[index]
					end
				end
			end
			processed = processed + 1
			if processed % FARM_SCAN_CHUNK == 0 then
				coroutine.yield()
			end
		end
	end)
end

local function farmIsPending(part)
	for index = 1, #farmPendingTouches do
		if farmPendingTouches[index].part == part then
			return true
		end
	end
	return false
end

local function farmFindTarget(position)
	local now = os.clock()
	local bestRecord
	local bestDistance = math.huge

	for part, record in pairs(farmRecords) do
		if not part or not part.Parent or not part:IsA("BasePart") then
			if part then
				farmRecords[part] = nil
			end
		elseif record.readyAt <= now
			and not farmIsPending(part)
			and not (farmCollected[part] and farmCollected[part] > now) then
			local partPos = part.Position
			local distance = (partPos - position).Magnitude
			-- Ноуклип: летим к ближайшей монете в любом направлении — без
			-- ограничений по высоте и дальности, сквозь стены и полы.
			if distance < bestDistance then
				if part.Transparency < 0.99 and part.CanTouch then
					record.pos = partPos
					bestRecord = record
					bestDistance = distance
				else
					-- Мусор (декорации, невидимые части) убираем сразу,
					-- иначе поиск следующей монеты застревал надолго.
					farmRecords[part] = nil
				end
			end
		end
	end

	if bestRecord then
		bestRecord.pos = bestRecord.part.Position
		return bestRecord
	end

	return nil
end

local function farmTrackCharacter(character)
	if farmCharacterConnection then
		farmCharacterConnection:Disconnect()
		farmCharacterConnection = nil
	end

	for part in pairs(farmCollisions) do
		if not part.Parent then
			farmCollisions[part] = nil
		end
	end

	farmCharacterParts = {}
	if not character then
		return
	end

	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			farmCharacterParts[part] = true
			if farmCollisions[part] == nil then
				farmCollisions[part] = part.CanCollide
			end
		end
	end

	farmCharacterConnection = character.DescendantAdded:Connect(function(part)
		if part:IsA("BasePart") then
			farmCharacterParts[part] = true
			if farmCollisions[part] == nil then
				farmCollisions[part] = part.CanCollide
			end
		end
	end)
end

local function farmRestoreCollisions()
	local old = farmCollisions
	farmCollisions = {}
	for part, canCollide in pairs(old) do
		if part and part.Parent then
			pcall(function()
				part.CanCollide = canCollide
			end)
		end
	end
end

-- Завершаем полёт: возвращаем персонажу обычную физику и обнуляем скорости.
-- Полёт идёт напрямую через CFrame, без физических constraint'ов.
local function farmStopFlight(targetCharacter)
	farmFlightActive = false
	farmFlightCharacter = nil
	farmRestoreCollisions()
	local character = targetCharacter or player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		pcall(function()
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
		end)
	end
	if humanoid then
		pcall(function()
			humanoid.PlatformStand = false
			humanoid.AutoRotate = true
		end)
	end
end

-- Готовит персонажа к CFrame-полёту (без физических constraint'ов).
local function farmEnsureAlign(hrp)
	if not hrp or not hrp:IsA("BasePart") or not hrp.Parent then
		return false
	end
	farmFlightActive = true
	farmFlightCharacter = hrp.Parent
	return true
end

-- Поза «лежа на спине»: заваливаем персонажа назад, лицом вверх.
local function farmLieFrame(position)
	return CFrame.new(position) * CFrame.Angles(math.rad(FARM_LIE_ANGLE), 0, 0)
end

-- Касание монеты через Shared.ExecutorCompat: pcall, проверка BasePart, явные state 0/1.
local function farmTouch(part, hrp)
	if not part or not part.Parent or not hrp or not hrp.Parent then
		return false
	end
	return Shared.ExecutorCompat.touch(part, hrp)
end

local function farmStatsSnapshot()
	local snapshot = {}
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		return snapshot
	end
	for _, child in ipairs(stats:GetChildren()) do
		if child:IsA("ValueBase") then
			local value = tonumber(child.Value)
			if value then
				snapshot[child.Name] = value
			end
		end
	end
	return snapshot
end

local function farmNoteCollection()
	local snapshot = farmStatsSnapshot()
	local gained = false
	local capped = false
	local previousSnapshot = farmStatsLast

	if previousSnapshot then
		for name, value in pairs(snapshot) do
			local previous = previousSnapshot[name]
			if previous then
				if value > previous then
					gained = true
					farmStatsGrowing[name] = true
				elseif value == previous
					and value == FARM_BAG_FULL
					and farmStatsGrowing[name] then
					capped = true
				end
			end
		end
	end
	farmStatsLast = snapshot

	if gained then
		farmCapStuck = 0
		farmFullLatch = false
	elseif capped then
		farmCapStuck = farmCapStuck + 1
	else
		farmCapStuck = 0
	end

	return farmCapStuck >= 2
end

local farmHudCounters = setmetatable({}, { __mode = "k" })

local farmFullWords = {
	"полон", -- полон / переполнен
	"полн", -- полный / заполнен
	"нет места",
	"full",
	"no space",
}

-- Общий список для Legit Farm: там по-прежнему фармятся монеты, снежинки и конфеты.
local farmBagWords = {
	"меш",
	"сумк",
	"конфет",
	"койн",
	"инвентар",
	"candy",
	"candies",
	"coin",
	"bag",
	"inventory",
}

-- Autofarm на «Главной» фармит только монеты: конфетные подписи не считаем.
local farmCoinBagWords = {
	"меш",
	"сумк",
	"койн",
	"инвентар",
	"coin",
	"bag",
	"inventory",
}

local function farmTextHasAny(text, words)
	if type(text) ~= "string" or #text == 0 or #text > 64 then
		return false
	end
	local lowered = farmLower(text)
	for _, word in ipairs(words) do
		if string.find(lowered, word, 1, true) then
			return true
		end
	end
	return false
end

local function farmTextHasBag(text, words)
	return farmTextHasAny(text, words or farmBagWords)
end

local function farmTextHasFull(text, words)
	if type(text) ~= "string" or #text == 0 or #text > 64 then
		return false
	end

	local lowered = farmLower(text)
	-- Явные признаки полного мешка.
	if string.find(lowered, "полон", 1, true)
		or string.find(lowered, "переполн", 1, true)
		or string.find(lowered, "нет места", 1, true)
		or string.find(lowered, "no space", 1, true) then
		return true
	end

	-- «полный»/«full» засчитываем только рядом со словом про мешок:
	-- иначе любая надпись вида «Full» в интерфейсе даёт ложный сброс.
	if farmTextHasBag(text, words)
		and (string.find(lowered, "полн", 1, true)
			or string.find(lowered, "full", 1, true)) then
		return true
	end

	return false
end

-- Возвращает true, если число в надписи доросло до «полного мешка»
-- и держится на этом значении (просто проходящее число, например таймер, не считается).
local function farmHudTrack(label, number)
	local value = tonumber(number)
	if not value then
		return nil, false, false
	end

	local state = farmHudCounters[label]
	if not state then
		state = { value = value, grew = false }
		farmHudCounters[label] = state
		return value, false, false
	end

	local previous = state.value
	if value < previous then
		state.value = value
		state.grew = false
	elseif value > previous then
		state.value = value
		state.grew = true
	end

	return value, state.grew, value == previous
end

local function farmHudCounter(label, number)
	local value, grew, same = farmHudTrack(label, number)
	return value ~= nil and value == FARM_BAG_FULL and grew and same
end

local function farmFraction(text)
	local lowered = farmLower(text)
	local current, maximum = string.match(lowered, "(%d+)%s*/%s*(%d+)")
	if current then
		return tonumber(current), tonumber(maximum), true
	end
	current, maximum = string.match(lowered, "(%d+)%s*из%s*(%d+)")
	if not current then
		current, maximum = string.match(lowered, "(%d+)%s+of%s+(%d+)")
	end
	return tonumber(current), tonumber(maximum), false
end

local function farmHudCheckText(label, text, bagWords)
	if type(text) ~= "string" or #text == 0 or #text > 64 then
		return false
	end

	-- «Мешок полон», «Bag Full», «нет места» и т.п.
	if farmTextHasFull(text, bagWords) then
		return true
	end

	-- «50/50», «47 / 50», «50 из 50»
	local cur, max, slash = farmFraction(text)
	if cur and max and max > 0 then
		local bagFraction = (slash and max == FARM_BAG_FULL) or farmTextHasBag(text, bagWords)
		if bagFraction then
			local value, grew, same = farmHudTrack(label, cur)
			if value and value >= max and grew and same then
				return true
			end
		end
	end

	local trimmed = string.match(text, "^%s*(.-)%s*$") or text

	-- число целиком: «50»
	if tonumber(trimmed) then
		return farmHudCounter(label, trimmed)
	end

	-- «(50)» — одно число без букв
	local only = string.match(trimmed, "^[^%d]*(%d+)[^%d]*$")
	if only
		and not string.find(trimmed, "%%")
		and not string.find(trimmed, "%a")
		and not string.find(trimmed, "[\208\209]") then
		return farmHudCounter(label, only)
	end

	-- «Монеты: 50», «Coins 50»
	if farmTextHasBag(trimmed, bagWords) then
		local number = string.match(trimmed, "(%d+)")
		if number then
			return farmHudCounter(label, number)
		end
	end

	return false
end

local function farmHudLabelVisible(label)
	local node = label
	while node and node ~= playerGui do
		if node:IsA("GuiObject") and not node.Visible then
			return false
		end
		node = node.Parent
	end
	return true
end

local function farmHudCollect(now)
	-- Кэш короткий: сообщение «мешок полон» может появиться и исчезнуть
	-- за пару секунд, нельзя сканировать HUD раз в 2 секунды.
	if now - farmHudCacheAt < 0.25 then
		return farmHudCache
	end
	farmHudCacheAt = now
	local list = {}
	local function scan(node)
		for _, child in ipairs(node:GetChildren()) do
			-- Своё окно в HUD не считаем: там много подписей с цифрами.
			if child ~= gui then
				if child:IsA("GuiObject") then
					if child.Visible then
						if child:IsA("TextLabel") or child:IsA("TextButton") then
							list[#list + 1] = child
						end
						scan(child)
					end
				else
					scan(child)
				end
			end
		end
	end
	scan(playerGui)
	farmHudCache = list
	return list
end

-- Полный мешок для «Главной»: только монетные подписи, без конфет.
local function farmHudFull(now)
	if now - farmHudAt < 0.5 then
		return false
	end
	farmHudAt = now

	local hit = false
	local strongHit = false
	for _, label in ipairs(farmHudCollect(now)) do
		if label.Parent
			and label.Visible
			and label.TextTransparency < 0.9
			and farmHudLabelVisible(label)
			and farmHudCheckText(label, label.Text, farmCoinBagWords) then
			hit = true
			-- Явное «мешок полон / bag full / нет места» может висеть
			-- меньше секунды. Такое сообщение засчитываем сразу,
			-- иначе авторесет вообще не срабатывает.
			if farmTextHasFull(label.Text, farmCoinBagWords) then
				strongHit = true
			end
		end
	end

	if hit then
		farmHudHits = farmHudHits + 1
		farmHudClear = 0
	else
		farmHudHits = 0
		farmHudClear = farmHudClear + 1
		if farmHudClear >= 2 then
			farmFullLatch = false
		end
	end

	if (strongHit or farmHudHits >= 2) and not farmFullLatch then
		farmFullLatch = true
		farmFullNote = "мешок полон: " .. tostring(FARM_BAG_FULL) .. " (HUD)"
		return true
	end
	return false
end

-- Legit Farm использует тот же разбор HUD, что и старый фарм, но проверяет
-- «мешок полон» непрерывно (а не один раз по защёлке) и со словами про конфеты.
-- Проверка не чаще двух раз в секунду: разбор всех надписей каждый кадр — лишняя нагрузка.
local legitBagAt = 0
local function legitBagScan(now)
	if now - legitBagAt < 0.5 then
		return false
	end
	legitBagAt = now
	for _, label in ipairs(farmHudCollect(now)) do
		if label.Parent
			and label.Visible
			and label.TextTransparency < 0.9
			and farmHudLabelVisible(label)
			and farmHudCheckText(label, label.Text, farmBagWords) then
			return true
		end
	end
	return false
end

legitFullDetector = legitBagScan

-- Определение роли только по явным данным игры (атрибуты/StringValue).
-- Инструменты и HUD не используем: они давали ложное «убийца»
-- и блокировали авторесет.
local function farmRoleFromText(text)
	if type(text) ~= "string" or #text == 0 or #text > 64 then
		return nil
	end
	local lowered = farmLower(text)
	for _, word in ipairs(FARM_ROLE_WORDS.text.murderer) do
		if string.find(lowered, word, 1, true) then
			return "murderer"
		end
	end
	for _, word in ipairs(FARM_ROLE_WORDS.text.sheriff) do
		if string.find(lowered, word, 1, true) then
			return "sheriff"
		end
	end
	for _, word in ipairs(FARM_ROLE_WORDS.text.innocent) do
		if string.find(lowered, word, 1, true) then
			return "innocent"
		end
	end
	return nil
end

local function farmUpdateRole(now)
	if now - farmRoleAt < 0.5 then
		return farmRole
	end
	farmRoleAt = now

	local previousRole = farmRole
	local character = player.Character

	local attrRole
	for _, node in ipairs({ player, character }) do
		if node then
			local value = node:GetAttribute("Role")
				or node:GetAttribute("role")
				or node:GetAttribute("RoleName")
			if type(value) == "string" then
				attrRole = farmRoleFromText(value)
				if attrRole then
					break
				end
			end
		end
	end

	if not attrRole then
		for _, node in ipairs({ player, character }) do
			if node then
				for _, child in ipairs(node:GetChildren()) do
					if child:IsA("StringValue")
						and (child.Name == "Role" or child.Name == "RoleName") then
						attrRole = farmRoleFromText(child.Value)
						if attrRole then
							break
						end
					end
				end
			end
			if attrRole then
				break
			end
		end
	end

	if attrRole then
		farmRole = attrRole
	else
		-- Игра не сообщает роль — считаем неизвестной, ресет разрешён.
		farmRole = "unknown"
	end

	if farmRole ~= previousRole then
		-- Смена роли: даём ресету шанс сработать заново.
		farmFullLatch = false
		farmFullNote = ""
	end

	return farmRole
end

local function farmKillCharacter()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return false
	end

	-- Уже мёртв — значит, респавн и так запущен. Раньше это считалось
	-- ошибкой, из-за чего авторесет «залипал».
	if humanoid.Health <= 0 then
		return true
	end

	local function dead()
		return humanoid.Health <= 0
	end

	pcall(function()
		humanoid.Health = 0
	end)
	if dead() then
		return true
	end

	pcall(function()
		humanoid:TakeDamage(humanoid.MaxHealth * 10 + 1e6)
	end)
	if dead() then
		return true
	end

	pcall(function()
		humanoid:ChangeState(Enum.HumanoidStateType.Dead)
	end)
	if dead() then
		return true
	end

	pcall(function()
		character:BreakJoints()
	end)
	if dead() then
		return true
	end

	return false
end


local function farmRequestReset(now, note)
	if now < farmResetAt then
		return false
	end

	-- Убийце ресет не нужен (и вреден): он теряет роль/раунд.
	-- Проверяем роль принудительно, без 0.5-секундного кэша,
	-- чтобы не ресетнуть убийцу из-за устаревшего «unknown».
	farmRoleAt = 0
	farmUpdateRole(now)
	if farmRole == "murderer" then
		farmFullNote = "ты убийца — ресет не нужен"
		return false
	end

	local character = player.Character
	farmFailStreak = 0
	farmFailParts = setmetatable({}, { __mode = "k" })
	farmPendingTouches = {}
	farmCapStuck = 0
	farmHudHits = 0
	farmHudClear = 0
	farmHudCacheAt = -math.huge
	farmHudCache = {}
	farmHudCounters = setmetatable({}, { __mode = "k" })
	farmStatsGrowing = {}
	farmStatsLast = farmStatsSnapshot()
	farmWatchAt = 0
	farmWatchLast = nil
	farmStatGainAt = {}
	farmTarget = nil

	for _, record in pairs(farmRecords) do
		record.readyAt = 0
		record.attempts = 0
		record.fails = 0
		record.best = math.huge
		record.progressAt = 0
	end

	if not farmKillCharacter() then
		-- Убить не вышло. Раньше тут всё равно тратился 10-секундный
		-- кулдаун и взводился latch — авторесет больше не пробовал.
		farmFullLatch = false
		farmResetAt = now + 1
		farmFullNote = "не смог зареспавнить"
		return false
	end

	farmResetAt = now + FARM_RESET_COOLDOWN
	farmFullLatch = true
	farmFullNote = note or ""

	-- Счётчик увеличиваем только после того, как убедимся, что персонаж
	-- реально сменился/возродился (проверка в farmUpdate).
	farmResetPendingAt = now
	farmResetPendingCharacter = character
	farmResetSawDead = false
	farmResetDeadAt = 0
	return true
end

local function farmResumeScanner(now)
	if farmScanner then
		if coroutine.status(farmScanner) == "suspended" then
			local ok = coroutine.resume(farmScanner)
			if not ok then
				farmScanner = nil
			end
			return
		end
		farmScanner = nil
	end

	if now >= farmNextSweepAt then
		farmScanner = farmNewScanner()
		farmNextSweepAt = now + FARM_SWEEP_INTERVAL
	end
end


local function farmUpdate(stepDt)
	if not farmRunning then
		return
	end

	local now = os.clock()
	local dt = tonumber(stepDt) or (1 / 60)
	if dt <= 0 then
		dt = 1 / 60
	elseif dt > 0.1 then
		dt = 0.1
	end
	farmResumeScanner(now)
	farmUpdateRole(now)

	if farmStatusLabel and now - farmStatusAt >= 0.25 then
		farmStatusAt = now
		if not Shared.ExecutorCompat.hasTouch() then
			farmStatusLabel.Text = "Фарм монет • нет API касаний (firetouchinterest)"
		elseif farmResetPendingAt > 0 then
			farmStatusLabel.Text = "Фарм монет • ресет..."
		elseif farmRole == "murderer" and farmFullNote ~= "" then
			farmStatusLabel.Text = farmFullNote
		else
			farmStatusLabel.Text = "Фарм монет • ресетов: " .. tostring(farmResetCount)
		end
	end

	-- Проверка, что авторесет реально сработал. Клиентский kill иногда
	-- не принимается сервером — тогда персонаж не меняется, и раньше
	-- авторесет молча считался успешным и больше не пытался.
	if farmResetPendingAt > 0 then
		local current = player.Character
		local currentHumanoid = current and current:FindFirstChildOfClass("Humanoid")
		if current ~= farmResetPendingCharacter
			or not currentHumanoid
			or currentHumanoid.Health <= 0 then
			if not farmResetSawDead then
				farmResetSawDead = true
				farmResetDeadAt = now
			end
		end

		if current ~= farmResetPendingCharacter then
			-- персонаж заменился — респавн точно прошёл
			farmResetPendingAt = 0
			farmResetSawDead = false
			farmResetCount = farmResetCount + 1
		elseif farmResetSawDead and currentHumanoid and currentHumanoid.Health > 0 then
			-- тот же персонаж ожил (респавн на месте). Требуем, чтобы он
			-- пробыл мёртвым хотя бы полсекунды — иначе это просто
			-- сервер вернул здоровье, и kill не сработал.
			if now - farmResetDeadAt >= 0.5 then
				farmResetPendingAt = 0
				farmResetSawDead = false
				farmResetCount = farmResetCount + 1
			else
				farmResetPendingAt = 0
				farmResetSawDead = false
				farmFullLatch = false
				farmResetAt = now + 1
				farmFullNote = "ресет не сработал"
			end
		elseif now - farmResetPendingAt > 8 then
			-- персонаж так и не умер — kill не сработал, пробуем позже
			farmResetPendingAt = 0
			farmResetSawDead = false
			farmFullLatch = false
			farmResetAt = now + 1
			farmFullNote = "ресет не сработал"
		end
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local hrp = character and character:FindFirstChild("HumanoidRootPart")

	if not character or not humanoid or not hrp or not hrp:IsA("BasePart") or humanoid.Health <= 0 then
		if farmLastCharacter then
			local previous = farmLastCharacter
			farmLastCharacter = nil
			farmTarget = nil
			farmStopFlight(previous)
		end
		return
	end

	if farmLastCharacter ~= character then
		if farmLastCharacter then
			farmStopFlight(farmLastCharacter)
		end
		farmLastCharacter = character
		farmTarget = nil
		farmTrackCharacter(character)
	end

	-- Резервное определение полного мешка. Если игра не пишет
	-- «мешок полон» текстом, смотрим на счётчик: он дошёл до лимита
	-- и не растёт 8 секунд — значит, мешок полон.
	if now - farmWatchAt >= 1 then
		farmWatchAt = now
		local snapshot = farmStatsSnapshot()
		for name, value in pairs(snapshot) do
			local previous = farmWatchLast and farmWatchLast[name]
			if previous and value > previous then
				farmStatGainAt[name] = now
			elseif previous
				and value == previous
				and value == FARM_BAG_FULL
				and farmStatGainAt[name]
				and now - farmStatGainAt[name] >= 8
				and farmAutoReset
				and not farmFullLatch then
				farmWatchLast = snapshot
				farmRequestReset(now, "счётчик " .. name .. " замер на " .. tostring(value))
				return
			end
		end
		farmWatchLast = snapshot
	end

	if farmAutoReset and farmHudFull(now) then
		-- Роль проверит сам farmRequestReset и, если это убийца,
		-- покажет причину в статусе.
		farmRequestReset(now, farmFullNote ~= "" and farmFullNote or "написано «полный мешок»")
		return
	end

	-- Ноуклип: части персонажа не сталкиваются ни с чем, пол не держит.
	for part in pairs(farmCharacterParts) do
		if part and part.Parent then
			if farmCollisions[part] == nil then
				farmCollisions[part] = part.CanCollide
			end
			if part.CanCollide then
				part.CanCollide = false
			end
		else
			farmCharacterParts[part] = nil
		end
	end

	if not humanoid.PlatformStand then
		humanoid.PlatformStand = true
	end
	if humanoid.AutoRotate then
		humanoid.AutoRotate = false
	end

	if not farmEnsureAlign(hrp) then
		return
	end

	-- Подтверждение касаний в фоне: ждём исчезновения/смещения части или роста счётчика.
	-- Неудачное касание не блокирует выбор следующей цели.
	for index = #farmPendingTouches, 1, -1 do
		local pending = farmPendingTouches[index]
		local part = pending.part
		local collected = false
		if not part or not part.Parent then
			collected = true
		elseif part.Transparency >= 0.99 or (part.Position - pending.pos).Magnitude > FARM_DRIFT then
			collected = true
		elseif pending.stats then
			local snapshot = farmStatsSnapshot()
			for name, value in pairs(snapshot) do
				local before = pending.stats[name]
				if before and value > before then
					collected = true
					break
				end
			end
		end

		if collected then
			table.remove(farmPendingTouches, index)
			farmFailStreak = 0
			farmFailParts = setmetatable({}, { __mode = "k" })
			if part then
				if farmRecords[part] then
					farmRecords[part] = nil
				end
				farmCollected[part] = now + FARM_COLLECTED_TTL
			end
			local capped = farmNoteCollection()
			if capped and farmAutoReset and not farmFullLatch then
				farmRequestReset(now, "счётчик замер на " .. tostring(FARM_BAG_FULL))
				return
			end
		elseif now - pending.at >= FARM_TOUCH_CHECK then
			table.remove(farmPendingTouches, index)
			local record = farmRecords[part]
			if record then
				record.fails = (record.fails or 0) + 1
				if record.fails >= FARM_FAIL_LIMIT then
					-- Монета не исчезает после касаний: скорее всего, это
					-- декорация. Пропускаем её, чтобы не залипать на ней.
					record.fails = 0
					record.readyAt = now + FARM_SKIP_TIME
				else
					record.readyAt = now + FARM_READY_DELAY
				end
			end
			if part and not farmFailParts[part] then
				farmFailParts[part] = true
				farmFailStreak = farmFailStreak + 1
			end
		end
	end

	-- Проверка текущей цели: исчезла/уехала — сбрасываем, без пауз и Stall-ожиданий.
	if farmTarget then
		local part = farmTarget.part
		if not part or not part.Parent or part.Transparency >= 0.99 then
			if part then
				farmRecords[part] = nil
				farmCollected[part] = now + FARM_COLLECTED_TTL
			end
			farmTarget = nil
			local capped = farmNoteCollection()
			if capped and farmAutoReset and not farmFullLatch then
				farmRequestReset(now, "счётчик замер на " .. tostring(FARM_BAG_FULL))
				return
			end
		elseif (part.Position - farmTarget.anchor).Magnitude > FARM_DRIFT then
			-- монета уехала (её уже подобрали / унесли) — за ней не гонимся
			farmTarget.pos = part.Position
			farmTarget.readyAt = now + 10
			farmTarget = nil
		else
			farmTarget.pos = part.Position
		end
	end

	-- Движение без остановок: за кадр тратим FARM_SPEED * dt, долетаем до монеты,
	-- жмём касание и остатком шага летим к следующей (до FARM_MAX_ITERATIONS).
	local budget = FARM_SPEED * dt
	local position = hrp.Position
	local moved = false

	for _ = 1, FARM_MAX_ITERATIONS do
		if not farmTarget then
			farmTarget = farmFindTarget(position)
			if not farmTarget then
				break
			end
			farmTarget.anchor = farmTarget.pos
			farmTarget.fails = farmTarget.fails or 0
		end

		local part = farmTarget.part
		if not part or not part.Parent or part.Transparency >= 0.99 then
			if part then
				farmRecords[part] = nil
				farmCollected[part] = now + FARM_COLLECTED_TTL
			end
			farmTarget = nil
			continue
		end

		local targetPos = part.Position
		farmTarget.pos = targetPos
		local delta = targetPos - position
		local distance = delta.Magnitude
		local reach = FARM_REACH + (farmTarget.radius or 0)

		if distance <= reach or distance <= budget + reach then
			-- Долетаем (или уже стоим) в зоне цели: тратим расстояние и жмём касание.
			if distance > reach then
				budget = math.max(0, budget - distance)
			end
			position = targetPos
			moved = true
			hrp.CFrame = farmLieFrame(position)
			local statsBefore = farmStatsSnapshot()
			local attempts = (farmTarget.attempts or 0) + 1
			farmTarget.attempts = attempts
			if farmTouch(part, hrp) then
				farmTarget.readyAt = now + FARM_TOUCH_CHECK + FARM_READY_DELAY * math.min(attempts, 4)
				farmPendingTouches[#farmPendingTouches + 1] = {
					part = part,
					pos = targetPos,
					at = now,
					stats = statsBefore,
				}
				if #farmPendingTouches > 8 then
					table.remove(farmPendingTouches, 1)
				end
			else
				-- В исполнителе нет firetouchinterest — не считаем касание успешным.
				farmTarget.fails = (farmTarget.fails or 0) + 1
				if farmTarget.fails >= FARM_FAIL_LIMIT then
					farmTarget.fails = 0
					farmTarget.readyAt = now + FARM_SKIP_TIME
				else
					farmTarget.readyAt = now + FARM_READY_DELAY
				end
			end
			farmTarget = nil
		else
			-- До цели в этом кадре не долетаем: летим на весь оставшийся шаг.
			position = position + Vector3.new(
				delta.X / distance * budget,
				delta.Y / distance * budget,
				delta.Z / distance * budget
			)
			moved = true
			budget = 0
			break
		end
	end

	-- Держим корень лёжа в текущей позиции: без прижима к полу и рейкастов.
	hrp.CFrame = farmLieFrame(moved and position or hrp.Position)
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
end

local function farmStop()
	farmRunning = false
	Shared.MigratedBridge.farmTimer.set("home", false)

	if farmStepConnection then
		farmStepConnection:Disconnect()
		farmStepConnection = nil
	end
	if farmAddedConnection then
		farmAddedConnection:Disconnect()
		farmAddedConnection = nil
	end
	if farmRemovedConnection then
		farmRemovedConnection:Disconnect()
		farmRemovedConnection = nil
	end
	if farmCharacterConnection then
		farmCharacterConnection:Disconnect()
		farmCharacterConnection = nil
	end

	farmScanner = nil
	farmNextSweepAt = 0
	farmTarget = nil
	local previousCharacter = farmLastCharacter
	farmLastCharacter = nil
	farmPendingTouches = {}
	farmCollected = setmetatable({}, { __mode = "k" })
	farmFailParts = setmetatable({}, { __mode = "k" })
	farmFailStreak = 0
	farmHudAt = 0
	farmHudHits = 0
	farmHudClear = 0
	farmHudCacheAt = -math.huge
	farmHudCache = {}
	farmHudCounters = setmetatable({}, { __mode = "k" })
	farmFullLatch = false
	farmCapStuck = 0
	farmStatsGrowing = {}
	farmStatsLast = nil
	farmResetPendingAt = 0
	farmResetPendingCharacter = nil
	farmResetSawDead = false
	farmResetDeadAt = 0
	farmWatchAt = 0
	farmWatchLast = nil
	farmStatGainAt = {}
	farmStopFlight(previousCharacter)
	farmCollisions = {}
	farmCharacterParts = {}
	farmRecords = {}
	farmResetCount = 0
	farmFullNote = ""
	if farmStatusLabel then
		farmStatusLabel.Text = "Фарм монет • выключен"
	end
end

local function farmStart()
	if farmRunning then
		farmStop()
	end

	-- Подчищаем возможные старые подключения/полёт от прошлого запуска.
	if farmStepConnection then
		farmStepConnection:Disconnect()
		farmStepConnection = nil
	end
	if farmAddedConnection then
		farmAddedConnection:Disconnect()
		farmAddedConnection = nil
	end
	if farmRemovedConnection then
		farmRemovedConnection:Disconnect()
		farmRemovedConnection = nil
	end
	if farmCharacterConnection then
		farmCharacterConnection:Disconnect()
		farmCharacterConnection = nil
	end

	farmRunning = true
	Shared.MigratedBridge.farmTimer.set("home", true)
	farmRecords = {}
	farmTarget = nil
	farmLastCharacter = nil
	farmFlightActive = false
	farmFlightCharacter = nil
	farmPendingTouches = {}
	farmCollected = setmetatable({}, { __mode = "k" })
	farmFailParts = setmetatable({}, { __mode = "k" })
	farmFailStreak = 0
	farmHudAt = 0
	farmHudHits = 0
	farmHudClear = 0
	farmHudCacheAt = -math.huge
	farmHudCache = {}
	farmHudCounters = setmetatable({}, { __mode = "k" })
	farmFullLatch = false
	farmCapStuck = 0
	farmStatsGrowing = {}
	farmStatsLast = farmStatsSnapshot()
	farmRole = "unknown"
	farmRoleAt = 0
	farmResetAt = 0
	farmResetPendingAt = 0
	farmResetPendingCharacter = nil
	farmResetSawDead = false
	farmResetDeadAt = 0
	farmResetCount = 0
	farmFullNote = ""
	if farmStatusLabel then
		farmStatusLabel.Text = "Фарм монет • идёт сбор"
	end
	farmWatchAt = 0
	farmWatchLast = nil
	farmStatGainAt = {}
	farmScanner = farmNewScanner()
	farmNextSweepAt = os.clock() + FARM_SWEEP_INTERVAL

	farmAddedConnection = workspace.DescendantAdded:Connect(function(part)
		if farmRunning and farmMatches(part) then
			farmAddRecord(part)
		end
	end)
	farmRemovedConnection = workspace.DescendantRemoving:Connect(function(part)
		if part then
			farmDropRecord(part)
		end
	end)

	farmStepConnection = RunService.Stepped:Connect(function(_, stepDt)
		farmUpdate(stepDt)
	end)
end

local farmControl = {}

local autofarmButton, setAutofarmButton = createToggleButton(mainPage, "Autofarm", false, function(state)
	if state then
		-- Взаимное исключение с New AutoFarm BETA: два фарма не летают одновременно.
		if farmControl.newOff then
			pcall(farmControl.newOff)
		end
		farmStart()
	else
		farmStop()
	end
end)
farmControl.homeOff = function()
	setAutofarmButton(false)
end
autofarmButton.LayoutOrder = 1

local farmSettingsHeader = Instance.new("TextButton")
farmSettingsHeader.Size = UDim2.new(1, 0, 0, 24)
farmSettingsHeader.BackgroundTransparency = 1
farmSettingsHeader.BorderSizePixel = 0
farmSettingsHeader.AutoButtonColor = false
farmSettingsHeader.Font = Enum.Font.GothamBold
farmSettingsHeader.TextSize = 13
farmSettingsHeader.TextXAlignment = Enum.TextXAlignment.Left
farmSettingsHeader.TextColor3 = THEME.muted
farmSettingsHeader.Text = "▾ Настройки автофарма"
farmSettingsHeader.LayoutOrder = 2
farmSettingsHeader.Parent = mainPage

local farmSettingsPadding = Instance.new("UIPadding")
farmSettingsPadding.PaddingLeft = UDim.new(0, 4)
farmSettingsPadding.Parent = farmSettingsHeader

local farmSettingsBody = Instance.new("Frame")
farmSettingsBody.Size = UDim2.new(1, 0, 0, 0)
farmSettingsBody.BackgroundTransparency = 1
farmSettingsBody.BorderSizePixel = 0
farmSettingsBody.ClipsDescendants = true
farmSettingsBody.LayoutOrder = 3
farmSettingsBody.Parent = mainPage

local farmSettingsLayout = Instance.new("UIListLayout")
farmSettingsLayout.Padding = UDim.new(0, 8)
farmSettingsLayout.SortOrder = Enum.SortOrder.LayoutOrder
farmSettingsLayout.Parent = farmSettingsBody

local farmSpeedRow = createSlider(farmSettingsBody, "Скорость фарма", FARM_MIN_SPEED, FARM_MAX_SPEED, FARM_SPEED, function(value)
	FARM_SPEED = math.floor(value + 0.5)
end)
farmSpeedRow.LayoutOrder = 3

local farmBagRow = createSlider(farmSettingsBody, "Мешок полон на", FARM_BAG_MIN, FARM_BAG_MAX, FARM_BAG_FULL, function(value)
	FARM_BAG_FULL = math.floor(value + 0.5)
end)
farmBagRow.LayoutOrder = 4

local farmAutoResetRow = createToggle(farmSettingsBody, "Авторесет при полном мешке", true, function(state)
	farmAutoReset = state
	-- Защёлка сбрасывается, чтобы новый режим сработал сразу.
	farmFullLatch = false
	if not state then
		farmFullNote = ""
	end
end)
farmAutoResetRow.LayoutOrder = 5

farmStatusLabel = Instance.new("TextLabel")
farmStatusLabel.Size = UDim2.new(1, 0, 0, 28)
farmStatusLabel.BackgroundTransparency = 1
farmStatusLabel.Font = Enum.Font.GothamMedium
farmStatusLabel.TextSize = 12
farmStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
farmStatusLabel.TextColor3 = THEME.accentText or THEME.accent
farmStatusLabel.Text = "Фарм монет • выключен"
farmStatusLabel.LayoutOrder = 6
farmStatusLabel.Parent = farmSettingsBody

table.insert(accentListeners, function()
	farmStatusLabel.TextColor3 = THEME.accentText or THEME.accent
end)

local farmSettingsRows = {
	farmSpeedRow,
	farmBagRow,
	farmAutoResetRow,
	farmStatusLabel,
}
local farmSettingsOpen = true
local farmSettingsTween

local farmSettingsHeight = 0
for index, row in ipairs(farmSettingsRows) do
	farmSettingsHeight = farmSettingsHeight + row.Size.Y.Offset
	if index > 1 then
		farmSettingsHeight = farmSettingsHeight + farmSettingsLayout.Padding.Offset
	end
end

local function setFarmSettingsOpen(open, instant)
	farmSettingsOpen = open
	if farmSettingsTween then
		farmSettingsTween:Cancel()
		farmSettingsTween = nil
	end

	if open then
		for _, row in ipairs(farmSettingsRows) do
			row.Visible = true
		end
	end

	local targetHeight = open and farmSettingsHeight or 0
	if instant then
		farmSettingsBody.Size = UDim2.new(1, 0, 0, targetHeight)
		if not open then
			for _, row in ipairs(farmSettingsRows) do
				row.Visible = false
			end
		end
	else
		local tween = TweenService:Create(farmSettingsBody, tweenMed, {
			Size = UDim2.new(1, 0, 0, targetHeight),
		})
		farmSettingsTween = tween
		tween.Completed:Connect(function(playbackState)
			if farmSettingsTween == tween then
				farmSettingsTween = nil
			end
			if playbackState == Enum.PlaybackState.Completed and not farmSettingsOpen then
				for _, row in ipairs(farmSettingsRows) do
					row.Visible = false
				end
			end
		end)
		tween:Play()
	end

	farmSettingsHeader.Text = open and "▾ Настройки автофарма" or "▸ Настройки автофарма"
end

farmSettingsHeader.Activated:Connect(function()
	setFarmSettingsOpen(not farmSettingsOpen, false)
end)
farmSettingsHeader.MouseEnter:Connect(function()
	farmSettingsHeader.TextColor3 = THEME.text
end)
farmSettingsHeader.MouseLeave:Connect(function()
	farmSettingsHeader.TextColor3 = THEME.muted
end)
setFarmSettingsOpen(true, true)

-- ============================ New AutoFarm BETA ============================
-- Новая вкладка «New AutoFarm BETA» (после «Pulse FARM»). Отдельный движок,
-- не зависящий от старого Autofarm на «Главной»: плавный ноуклип-полёт стоя
-- (персонаж R15 летит в обычной вертикальной стойке, без наклона),
-- приоритет подземных монет, карточка статистики и авторесет при полном мешке.
do
	local function __nfInstall()
	local newFarmPage = makeMigratedHost(pages.newfarm)

	local NF_SPEED_DEFAULT = 20
	local NF_SPEED_MIN = 8
	local NF_SPEED_MAX = 40
	local NF_REACH = 0.5
	local NF_SCAN_CHUNK = 500
	local NF_SWEEP_INTERVAL = 20
	local NF_DRIFT = 6
	local NF_TOUCH_CHECK = 0.5
	local NF_READY_DELAY = 0.25
	local NF_SKIP_TIME = 60
	local NF_FAIL_LIMIT = 3
	local NF_MAX_ITERATIONS = 8
	local NF_UNDERGROUND_DEPTH = 8
	local NF_RESET_COOLDOWN = 10
	local NF_COLLECTED_TTL = 10
	local NF_BAG_MIN = 10
	local NF_BAG_MAX = 500
	local NF_COIN_WORDS = { "coin", "монет", "moneda", "money", "cash" }
	local NF_BAG_WORDS = { "меш", "сумк", "рюкзак", "инвентар", "bag", "inventory", "coin", "койн", "монет" }

	local NF = {
		speed = NF_SPEED_DEFAULT,
		underground = false,
		autoReset = true,
		bagFull = 50,
		running = false,
		records = {},
		target = nil,
		pending = {},
		collected = setmetatable({}, { __mode = "k" }),
		failParts = setmetatable({}, { __mode = "k" }),
		characterParts = {},
		collisions = {},
		lastCharacter = nil,
		surfaceY = nil,
		scanner = nil,
		nextSweepAt = 0,
		stepConnection = nil,
		addedConnection = nil,
		removedConnection = nil,
		characterConnection = nil,
		sessionCoins = 0,
		runCoins = 0,
		runSeconds = 0,
		statMode = false,
		coinTotal = nil,
		watchAt = 0,
		watchLast = nil,
		statsGrowing = false,
		statGainAt = 0,
		fullLatch = false,
		fullNote = "",
		resetAt = 0,
		resetCount = 0,
		resetPendingAt = 0,
		resetPendingCharacter = nil,
		resetSawDead = false,
		resetDeadAt = 0,
		hudAt = 0,
		hudCacheAt = -math.huge,
		hudCache = {},
		hudHits = 0,
		hudClear = 0,
		cardAt = 0,
		statusAt = 0,
	}

	local statusLabel
	local statAvg, statRun, statSession, statTime

	local function nfSnapshot()
		local snapshot = {}
		local stats = player:FindFirstChild("leaderstats")
		if not stats then
			return snapshot
		end
		for _, child in ipairs(stats:GetChildren()) do
			if child:IsA("ValueBase") then
				local value = tonumber(child.Value)
				if value then
					snapshot[child.Name] = value
				end
			end
		end
		return snapshot
	end

	local function nfCoinTotal(snapshot)
		local total = 0
		local found = false
		for name, value in pairs(snapshot) do
			local lowered = farmLower(tostring(name))
			for _, word in ipairs(NF_COIN_WORDS) do
				if string.find(lowered, word, 1, true) then
					total = total + value
					found = true
					break
				end
			end
		end
		return total, found
	end

	local function nfFormatDuration(total)
		local farmTimer = Shared.MigratedBridge.farmTimer
		if farmTimer and type(farmTimer.format) == "function" then
			return farmTimer.format(total)
		end
		return "00:00"
	end

	local function nfRefreshCard()
		if not statAvg then
			return
		end
		local avg = 0
		if NF.runSeconds >= 1 then
			avg = math.floor(NF.runCoins / NF.runSeconds * 3600 + 0.5)
		end
		statAvg.Text = "Средний доход: " .. tostring(avg) .. " монет/ч"
		statRun.Text = "Собрано за запуск: " .. tostring(NF.runCoins)
		statSession.Text = "Собрано за сессию: " .. tostring(NF.sessionCoins)
		statTime.Text = "Фарм идёт: " .. nfFormatDuration(NF.runSeconds)
	end

	local function nfSetStatus(text)
		if statusLabel then
			statusLabel.Text = text
		end
	end

	local function nfAddRecord(part)
		if not part or not part:IsA("BasePart") or not part.Parent then
			return nil
		end
		local now = os.clock()
		local collectedUntil = NF.collected[part]
		if collectedUntil then
			if collectedUntil > now then
				return nil
			end
			NF.collected[part] = nil
		end

		local record = NF.records[part]
		if record then
			record.pos = part.Position
			return record
		end

		local size = part.Size
		record = {
			part = part,
			pos = part.Position,
			radius = math.min(size.X, size.Y, size.Z) * 0.5,
			readyAt = 0,
			attempts = 0,
			fails = 0,
		}
		NF.records[part] = record
		return record
	end

	local function nfDropRecord(part)
		if not part or not NF.records[part] then
			return
		end
		NF.records[part] = nil
		if NF.target and NF.target.part == part then
			NF.target = nil
		end
	end

	local function nfNewScanner()
		local stack = { workspace }
		local processed = 0

		return coroutine.create(function()
			while #stack > 0 do
				local node = table.remove(stack)
				if node and node.Parent then
					local children = node:GetChildren()
					if node ~= workspace.CurrentCamera and node ~= workspace.Terrain then
						local record = NF.records[node]
						if record then
							record.pos = node.Position
						elseif farmMatches(node) then
							nfAddRecord(node)
						end
						for index = #children, 1, -1 do
							stack[#stack + 1] = children[index]
						end
					end
				end
				processed = processed + 1
				if processed % NF_SCAN_CHUNK == 0 then
					coroutine.yield()
				end
			end
		end)
	end

	local function nfResumeScanner(now)
		if NF.scanner then
			if coroutine.status(NF.scanner) == "suspended" then
				local ok = coroutine.resume(NF.scanner)
				if not ok then
					NF.scanner = nil
				end
				return
			end
			NF.scanner = nil
		end

		if now >= NF.nextSweepAt then
			NF.scanner = nfNewScanner()
			NF.nextSweepAt = now + NF_SWEEP_INTERVAL
		end
	end

	local function nfIsPending(part)
		for index = 1, #NF.pending do
			if NF.pending[index].part == part then
				return true
			end
		end
		return false
	end

	local function nfIsUnderground(pos)
		return NF.surfaceY ~= nil and pos.Y < NF.surfaceY - NF_UNDERGROUND_DEPTH
	end

	-- Приоритет: при включённом «Подземном фарме» сначала монеты под полом,
	-- при выключенном — сначала на поверхности; если приоритетных нет,
	-- берём остальные, поэтому фарм никогда не встаёт.
	local function nfFindTarget(position)
		local now = os.clock()
		local bestRecord
		local bestDistance = math.huge
		local bestPriority = 2
		local wantUnder = NF.underground == true

		for part, record in pairs(NF.records) do
			if not part or not part.Parent or not part:IsA("BasePart") then
				if part then
					NF.records[part] = nil
				end
			elseif record.readyAt <= now
				and not nfIsPending(part)
				and not (NF.collected[part] and NF.collected[part] > now) then
				local partPos = part.Position
				if part.Transparency < 0.99 and part.CanTouch then
					record.pos = partPos
					local priority = if nfIsUnderground(partPos) == wantUnder then 0 else 1
					local distance = (partPos - position).Magnitude
					if priority < bestPriority or (priority == bestPriority and distance < bestDistance) then
						bestRecord = record
						bestDistance = distance
						bestPriority = priority
					end
				else
					NF.records[part] = nil
				end
			end
		end

		if bestRecord then
			bestRecord.pos = bestRecord.part.Position
			return bestRecord
		end
		return nil
	end

	local function nfTrackCharacter(character)
		if NF.characterConnection then
			NF.characterConnection:Disconnect()
			NF.characterConnection = nil
		end

		for part in pairs(NF.collisions) do
			if not part.Parent then
				NF.collisions[part] = nil
			end
		end

		NF.characterParts = {}
		if not character then
			return
		end

		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") then
				NF.characterParts[part] = true
				if NF.collisions[part] == nil then
					NF.collisions[part] = part.CanCollide
				end
			end
		end

		NF.characterConnection = character.DescendantAdded:Connect(function(part)
			if part:IsA("BasePart") then
				NF.characterParts[part] = true
				if NF.collisions[part] == nil then
					NF.collisions[part] = part.CanCollide
				end
			end
		end)
	end

	local function nfRestoreCollisions()
		local old = NF.collisions
		NF.collisions = {}
		for part, canCollide in pairs(old) do
			if part and part.Parent then
				pcall(function()
					part.CanCollide = canCollide
				end)
			end
		end
	end

	local function nfStopFlight(targetCharacter)
		nfRestoreCollisions()
		local character = targetCharacter or player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			pcall(function()
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
		end
		if humanoid then
			pcall(function()
				humanoid.PlatformStand = false
				humanoid.AutoRotate = true
			end)
		end
	end

	-- Стойка R15: персонаж летит вертикально, как будто просто стоит и двигается,
	-- без наклона/поворота (CFrame.new(position) — единичный поворот, Y вверх).
	local function nfStandFrame(position)
		return CFrame.new(position)
	end

	local function nfTouch(part, hrp)
		if not part or not part.Parent or not hrp or not hrp.Parent then
			return false
		end
		return Shared.ExecutorCompat.touch(part, hrp)
	end

	local function nfCollectHud(now)
		if now - NF.hudCacheAt < 0.25 then
			return NF.hudCache
		end
		NF.hudCacheAt = now
		local list = {}
		local function scan(node)
			for _, child in ipairs(node:GetChildren()) do
				if child ~= gui then
					if child:IsA("GuiObject") then
						if child.Visible then
							if child:IsA("TextLabel") or child:IsA("TextButton") then
								list[#list + 1] = child
							end
							scan(child)
						end
					else
						scan(child)
					end
				end
			end
		end
		scan(playerGui)
		NF.hudCache = list
		return list
	end

	local function nfLabelVisible(label)
		local node = label
		while node and node ~= playerGui do
			if node:IsA("GuiObject") and not node.Visible then
				return false
			end
			node = node.Parent
		end
		return true
	end

	local function nfHasWord(text, words)
		for _, word in ipairs(words) do
			if string.find(text, word, 1, true) then
				return true
			end
		end
		return false
	end

	local function nfLabelIsFull(text)
		if type(text) ~= "string" or #text == 0 or #text > 64 then
			return false
		end
		local lowered = farmLower(text)
		if string.find(lowered, "полон", 1, true)
			or string.find(lowered, "переполн", 1, true)
			or string.find(lowered, "нет места", 1, true)
			or string.find(lowered, "no space", 1, true) then
			return true
		end
		local bag = nfHasWord(lowered, NF_BAG_WORDS)
		if bag and (string.find(lowered, "полн", 1, true) or string.find(lowered, "full", 1, true)) then
			return true
		end
		if bag then
			local current, maximum = string.match(lowered, "(%d+)%s*/%s*(%d+)")
			if current and maximum and tonumber(maximum) == NF.bagFull and tonumber(current) >= tonumber(maximum) then
				return true
			end
		end
		return false
	end

	local function nfHudFull(now)
		if now - NF.hudAt < 0.5 then
			return false
		end
		NF.hudAt = now

		local hit = false
		for _, label in ipairs(nfCollectHud(now)) do
			if label.Parent
				and label.Visible
				and label.TextTransparency < 0.9
				and nfLabelVisible(label)
				and nfLabelIsFull(label.Text) then
				hit = true
				break
			end
		end

		if hit then
			NF.hudHits = NF.hudHits + 1
			NF.hudClear = 0
		else
			NF.hudHits = 0
			NF.hudClear = NF.hudClear + 1
			if NF.hudClear >= 2 then
				NF.fullLatch = false
			end
		end

		if hit and not NF.fullLatch then
			NF.fullLatch = true
			NF.fullNote = "мешок полон: " .. tostring(NF.bagFull) .. " (HUD)"
			return true
		end
		return false
	end

	local function nfIsMurderer()
		local nodes = { player, player.Character }
		for _, node in ipairs(nodes) do
			if node then
				for _, attribute in ipairs({ "Role", "role", "RoleName" }) do
					local value = node:GetAttribute(attribute)
					if type(value) == "string" then
						local lowered = farmLower(value)
						if string.find(lowered, "murder", 1, true)
							or string.find(lowered, "убийц", 1, true)
							or string.find(lowered, "маньяк", 1, true) then
							return true
						end
					end
				end
			end
		end
		return false
	end

	local function nfKillCharacter()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not character or not humanoid then
			return false
		end
		if humanoid.Health <= 0 then
			return true
		end

		local function dead()
			return humanoid.Health <= 0
		end

		pcall(function()
			humanoid.Health = 0
		end)
		if dead() then
			return true
		end
		pcall(function()
			humanoid:TakeDamage(humanoid.MaxHealth * 10 + 1e6)
		end)
		if dead() then
			return true
		end
		pcall(function()
			humanoid:ChangeState(Enum.HumanoidStateType.Dead)
		end)
		if dead() then
			return true
		end
		pcall(function()
			character:BreakJoints()
		end)
		return dead()
	end

	local function nfRequestReset(now, note)
		if now < NF.resetAt then
			return false
		end
		if nfIsMurderer() then
			NF.fullNote = "ты убийца — ресет не нужен"
			return false
		end

		local character = player.Character
		NF.failParts = setmetatable({}, { __mode = "k" })
		NF.pending = {}
		NF.hudHits = 0
		NF.hudClear = 0
		NF.hudCacheAt = -math.huge
		NF.hudCache = {}
		NF.watchAt = 0
		NF.watchLast = nil
		NF.statsGrowing = false
		NF.statGainAt = 0
		NF.target = nil
		for _, record in pairs(NF.records) do
			record.readyAt = 0
			record.attempts = 0
			record.fails = 0
		end

		if not nfKillCharacter() then
			NF.fullLatch = false
			NF.resetAt = now + 1
			NF.fullNote = "не смог зареспавнить"
			return false
		end

		NF.resetAt = now + NF_RESET_COOLDOWN
		NF.fullLatch = true
		NF.fullNote = note or ""
		NF.resetPendingAt = now
		NF.resetPendingCharacter = character
		NF.resetSawDead = false
		NF.resetDeadAt = 0
		return true
	end

	local function nfUpdate(stepDt)
		if not NF.running then
			return
		end

		local now = os.clock()
		local dt = tonumber(stepDt) or (1 / 60)
		if dt <= 0 then
			dt = 1 / 60
		elseif dt > 0.1 then
			dt = 0.1
		end
		NF.runSeconds = NF.runSeconds + dt
		nfResumeScanner(now)

		-- Статистика: дельта «монетных» leaderstats; если их нет — считаем
		-- подтверждённые касания (в блоке pending ниже).
		local snapshot = nfSnapshot()
		local total, found = nfCoinTotal(snapshot)
		if found then
			if not NF.statMode then
				NF.statMode = true
				NF.coinTotal = total
			end
			if NF.coinTotal == nil then
				NF.coinTotal = total
			end
			local delta = total - NF.coinTotal
			NF.coinTotal = total
			if delta > 0 then
				NF.sessionCoins = NF.sessionCoins + delta
				NF.runCoins = NF.runCoins + delta
				NF.statsGrowing = true
				NF.statGainAt = now
			end
		end

		if statusLabel and now - NF.statusAt >= 0.25 then
			NF.statusAt = now
			local text
			if not Shared.ExecutorCompat.hasTouch() then
				text = "New AutoFarm • нет API касаний (firetouchinterest)"
			elseif NF.resetPendingAt > 0 then
				text = "New AutoFarm • ресет..."
			elseif string.find(NF.fullNote, "убийца", 1, true) then
				text = "New AutoFarm • " .. NF.fullNote
			else
				text = "New AutoFarm • идёт сбор • ресетов: " .. tostring(NF.resetCount)
			end
			if statusLabel.Text ~= text then
				statusLabel.Text = text
			end
		end

		if now - NF.cardAt >= 0.25 then
			NF.cardAt = now
			nfRefreshCard()
		end

		-- Подтверждение авторесета: персонаж реально сменился/возродился.
		if NF.resetPendingAt > 0 then
			local current = player.Character
			local currentHumanoid = current and current:FindFirstChildOfClass("Humanoid")
			if current ~= NF.resetPendingCharacter
				or not currentHumanoid
				or currentHumanoid.Health <= 0 then
				if not NF.resetSawDead then
					NF.resetSawDead = true
					NF.resetDeadAt = now
				end
			end

			if current ~= NF.resetPendingCharacter then
				NF.resetPendingAt = 0
				NF.resetSawDead = false
				NF.resetCount = NF.resetCount + 1
				NF.fullLatch = false
			elseif NF.resetSawDead and currentHumanoid and currentHumanoid.Health > 0 then
				if now - NF.resetDeadAt >= 0.5 then
					NF.resetPendingAt = 0
					NF.resetSawDead = false
					NF.resetCount = NF.resetCount + 1
					NF.fullLatch = false
				else
					NF.resetPendingAt = 0
					NF.resetSawDead = false
					NF.fullLatch = false
					NF.resetAt = now + 1
					NF.fullNote = "ресет не сработал"
				end
			elseif now - NF.resetPendingAt > 8 then
				NF.resetPendingAt = 0
				NF.resetSawDead = false
				NF.fullLatch = false
				NF.resetAt = now + 1
				NF.fullNote = "ресет не сработал"
			end
		end

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local hrp = character and character:FindFirstChild("HumanoidRootPart")

		if not character or not humanoid or not hrp or not hrp:IsA("BasePart") or humanoid.Health <= 0 then
			if NF.lastCharacter then
				local previous = NF.lastCharacter
				NF.lastCharacter = nil
				NF.target = nil
				nfStopFlight(previous)
			end
			return
		end

		if NF.lastCharacter ~= character then
			if NF.lastCharacter then
				nfStopFlight(NF.lastCharacter)
			end
			NF.lastCharacter = character
			NF.target = nil
			nfTrackCharacter(character)
			-- Порог подземного приоритета: Y персонажа после спавна минус 8 студов.
			NF.surfaceY = hrp.Position.Y
		end

		-- Резервное определение полного мешка по счётчику.
		if now - NF.watchAt >= 1 then
			NF.watchAt = now
			if found then
				local previous = NF.watchLast
				if previous ~= nil then
					if total > previous then
						NF.statGainAt = now
					elseif total == previous
						and total >= NF.bagFull
						and NF.statsGrowing
						and now - NF.statGainAt >= 8
						and NF.autoReset
						and not NF.fullLatch then
						NF.watchLast = total
						if nfRequestReset(now, "счётчик " .. tostring(total) .. " замер на " .. tostring(NF.bagFull)) then
							return
						end
					end
				end
				NF.watchLast = total
			end
		end

		if NF.autoReset and nfHudFull(now) then
			if nfRequestReset(now, NF.fullNote ~= "" and NF.fullNote or "написано «полный мешок»") then
				return
			end
		end

		-- Ноуклип: части персонажа не сталкиваются ни с чем, пол не держит.
		for part in pairs(NF.characterParts) do
			if part and part.Parent then
				if NF.collisions[part] == nil then
					NF.collisions[part] = part.CanCollide
				end
				if part.CanCollide then
					part.CanCollide = false
				end
			else
				NF.characterParts[part] = nil
			end
		end

		if not humanoid.PlatformStand then
			humanoid.PlatformStand = true
		end
		if humanoid.AutoRotate then
			humanoid.AutoRotate = false
		end

		-- Подтверждение касаний в фоне: цель исчезла/сдвинулась или вырос счётчик.
		for index = #NF.pending, 1, -1 do
			local pending = NF.pending[index]
			local part = pending.part
			local collected = false
			if not part or not part.Parent then
				collected = true
			elseif part.Transparency >= 0.99 or (part.Position - pending.pos).Magnitude > NF_DRIFT then
				collected = true
			elseif pending.stats then
				local current = nfSnapshot()
				for name, value in pairs(current) do
					local before = pending.stats[name]
					if before and value > before then
						collected = true
						break
					end
				end
			end

			if collected then
				table.remove(NF.pending, index)
				NF.failParts = setmetatable({}, { __mode = "k" })
				if part then
					NF.records[part] = nil
					NF.collected[part] = now + NF_COLLECTED_TTL
				end
				if not NF.statMode then
					NF.sessionCoins = NF.sessionCoins + 1
					NF.runCoins = NF.runCoins + 1
				end
			elseif now - pending.at >= NF_TOUCH_CHECK then
				table.remove(NF.pending, index)
				local record = NF.records[part]
				if record then
					record.fails = (record.fails or 0) + 1
					if record.fails >= NF_FAIL_LIMIT then
						record.fails = 0
						record.readyAt = now + NF_SKIP_TIME
					else
						record.readyAt = now + NF_READY_DELAY
					end
				end
			end
		end

		-- Проверка текущей цели: исчезла/уехала — сбрасываем без пауз.
		if NF.target then
			local part = NF.target.part
			if not part or not part.Parent or part.Transparency >= 0.99 then
				if part then
					NF.records[part] = nil
					NF.collected[part] = now + NF_COLLECTED_TTL
				end
				NF.target = nil
			elseif (part.Position - NF.target.anchor).Magnitude > NF_DRIFT then
				NF.target.pos = part.Position
				NF.target.readyAt = now + 10
				NF.target = nil
			else
				NF.target.pos = part.Position
			end
		end

		-- Движение без остановок: бюджет speed * dt; остаток шага идёт следующей монете.
		local budget = NF.speed * dt
		local position = hrp.Position
		local moved = false

		for _ = 1, NF_MAX_ITERATIONS do
			if not NF.target then
				NF.target = nfFindTarget(position)
				if not NF.target then
					break
				end
				NF.target.anchor = NF.target.pos
			end

			local part = NF.target.part
			if not part or not part.Parent or part.Transparency >= 0.99 then
				if part then
					NF.records[part] = nil
					NF.collected[part] = now + NF_COLLECTED_TTL
				end
				NF.target = nil
				continue
			end

			local targetPos = part.Position
			NF.target.pos = targetPos
			local delta = targetPos - position
			local distance = delta.Magnitude
			local reach = NF_REACH + (NF.target.radius or 0)

			if distance <= reach or distance <= budget + reach then
				if distance > reach then
					budget = math.max(0, budget - distance)
				end
				position = targetPos
				moved = true
				hrp.CFrame = nfStandFrame(position)
				local statsBefore = nfSnapshot()
				local attempts = (NF.target.attempts or 0) + 1
				NF.target.attempts = attempts
				if nfTouch(part, hrp) then
					NF.target.readyAt = now + NF_TOUCH_CHECK + NF_READY_DELAY * math.min(attempts, 4)
					NF.pending[#NF.pending + 1] = {
						part = part,
						pos = targetPos,
						at = now,
						stats = statsBefore,
					}
					if #NF.pending > 8 then
						table.remove(NF.pending, 1)
					end
				else
					NF.target.fails = (NF.target.fails or 0) + 1
					if NF.target.fails >= NF_FAIL_LIMIT then
						NF.target.fails = 0
						NF.target.readyAt = now + NF_SKIP_TIME
					else
						NF.target.readyAt = now + NF_READY_DELAY
					end
				end
				NF.target = nil
			else
				position = position + Vector3.new(
					delta.X / distance * budget,
					delta.Y / distance * budget,
					delta.Z / distance * budget
				)
				moved = true
				budget = 0
				break
			end
		end

		hrp.CFrame = nfStandFrame(moved and position or hrp.Position)
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end

	local function nfStop()
		NF.running = false
		Shared.MigratedBridge.farmTimer.set("newfarm", false)

		if NF.stepConnection then
			NF.stepConnection:Disconnect()
			NF.stepConnection = nil
		end
		if NF.addedConnection then
			NF.addedConnection:Disconnect()
			NF.addedConnection = nil
		end
		if NF.removedConnection then
			NF.removedConnection:Disconnect()
			NF.removedConnection = nil
		end
		if NF.characterConnection then
			NF.characterConnection:Disconnect()
			NF.characterConnection = nil
		end

		NF.scanner = nil
		NF.nextSweepAt = 0
		NF.target = nil
		local previousCharacter = NF.lastCharacter
		NF.lastCharacter = nil
		NF.surfaceY = nil
		NF.pending = {}
		NF.collected = setmetatable({}, { __mode = "k" })
		NF.failParts = setmetatable({}, { __mode = "k" })
		NF.hudAt = 0
		NF.hudHits = 0
		NF.hudClear = 0
		NF.hudCacheAt = -math.huge
		NF.hudCache = {}
		NF.fullLatch = false
		NF.statsGrowing = false
		NF.statGainAt = 0
		NF.resetPendingAt = 0
		NF.resetPendingCharacter = nil
		NF.resetSawDead = false
		NF.resetDeadAt = 0
		NF.watchAt = 0
		NF.watchLast = nil
		NF.records = {}
		NF.resetCount = 0
		NF.fullNote = ""
		NF.coinTotal = nil
		NF.statMode = false
		nfStopFlight(previousCharacter)
		NF.collisions = {}
		NF.characterParts = {}
		NF.cardAt = 0
		NF.statusAt = 0
		nfRefreshCard()
		nfSetStatus("New AutoFarm • выключен")
	end

	local function nfStart()
		if NF.running then
			nfStop()
		end

		if NF.stepConnection then
			NF.stepConnection:Disconnect()
			NF.stepConnection = nil
		end
		if NF.addedConnection then
			NF.addedConnection:Disconnect()
			NF.addedConnection = nil
		end
		if NF.removedConnection then
			NF.removedConnection:Disconnect()
			NF.removedConnection = nil
		end
		if NF.characterConnection then
			NF.characterConnection:Disconnect()
			NF.characterConnection = nil
		end

		NF.running = true
		Shared.MigratedBridge.farmTimer.set("newfarm", true)
		NF.records = {}
		NF.target = nil
		NF.lastCharacter = nil
		NF.surfaceY = nil
		NF.pending = {}
		NF.collected = setmetatable({}, { __mode = "k" })
		NF.failParts = setmetatable({}, { __mode = "k" })
		NF.hudAt = 0
		NF.hudHits = 0
		NF.hudClear = 0
		NF.hudCacheAt = -math.huge
		NF.hudCache = {}
		NF.fullLatch = false
		NF.fullNote = ""
		NF.resetAt = 0
		NF.resetCount = 0
		NF.resetPendingAt = 0
		NF.resetPendingCharacter = nil
		NF.resetSawDead = false
		NF.resetDeadAt = 0
		NF.watchAt = 0
		NF.watchLast = nil
		NF.statsGrowing = false
		NF.statGainAt = 0
		NF.coinTotal = nil
		NF.statMode = false
		NF.runCoins = 0
		NF.runSeconds = 0
		NF.cardAt = 0
		NF.statusAt = 0

		local snapshot = nfSnapshot()
		local total, found = nfCoinTotal(snapshot)
		if found then
			NF.statMode = true
			NF.coinTotal = total
		end

		nfRefreshCard()
		nfSetStatus("New AutoFarm • идёт сбор")
		NF.scanner = nfNewScanner()
		NF.nextSweepAt = os.clock() + NF_SWEEP_INTERVAL

		NF.addedConnection = workspace.DescendantAdded:Connect(function(part)
			if NF.running and farmMatches(part) then
				nfAddRecord(part)
			end
		end)
		NF.removedConnection = workspace.DescendantRemoving:Connect(function(part)
			if part then
				nfDropRecord(part)
			end
		end)

		NF.stepConnection = RunService.Stepped:Connect(function(_, stepDt)
			nfUpdate(stepDt)
		end)
	end

	-- Карточка статистики (как в референсе): доход в час, за запуск, за сессию, время.
	local statsCard = Instance.new("Frame")
	statsCard.Name = "NewFarmStats"
	statsCard.Size = UDim2.new(1, 0, 0, 108)
	statsCard.BackgroundColor3 = THEME.surface
	statsCard.BorderSizePixel = 0
	statsCard.LayoutOrder = 1
	statsCard.Parent = newFarmPage
	Instance.new("UICorner", statsCard).CornerRadius = UDim.new(0, 8)
	addThemeTarget(statsCard, "BackgroundColor3", "surface")

	local statsTitle = Instance.new("TextLabel")
	statsTitle.Name = "Title"
	statsTitle.Position = UDim2.fromOffset(14, 8)
	statsTitle.Size = UDim2.new(1, -28, 0, 18)
	statsTitle.BackgroundTransparency = 1
	statsTitle.Font = Enum.Font.GothamBold
	statsTitle.TextSize = 14
	statsTitle.TextXAlignment = Enum.TextXAlignment.Left
	statsTitle.TextColor3 = THEME.text
	statsTitle.Text = "New AutoFarm BETA"
	statsTitle.Parent = statsCard

	local function newStatLine(name, y)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.Position = UDim2.fromOffset(14, y)
		label.Size = UDim2.new(1, -28, 0, 16)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamMedium
		label.TextSize = 12
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = THEME.text
		label.Text = ""
		label.Parent = statsCard
		return label
	end

	statAvg = newStatLine("Average", 30)
	statRun = newStatLine("Run", 46)
	statSession = newStatLine("Session", 62)
	statTime = newStatLine("Time", 78)
	statAvg.TextColor3 = THEME.accentText or THEME.accent
	table.insert(accentListeners, function()
		statAvg.TextColor3 = THEME.accentText or THEME.accent
	end)

	local newFarmButton, setNewFarmButton = createToggleButton(newFarmPage, "Включить New AutoFarm", false, function(state)
		if state then
			-- Взаимное исключение со старым Autofarm на «Главной».
			if farmControl.homeOff then
				pcall(farmControl.homeOff)
			end
			nfStart()
		else
			nfStop()
		end
	end)
	newFarmButton.Name = "NewFarmToggle"
	newFarmButton.LayoutOrder = 2
	farmControl.newOff = function()
		setNewFarmButton(false)
	end

	local newSpeedRow = createSlider(newFarmPage, "Скорость фарма", NF_SPEED_MIN, NF_SPEED_MAX, NF_SPEED_DEFAULT, function(value)
		NF.speed = math.floor(value + 0.5)
	end)
	newSpeedRow.LayoutOrder = 3

	local newSpeedHint = Instance.new("TextLabel")
	newSpeedHint.Name = "SpeedHint"
	newSpeedHint.Size = UDim2.new(1, 0, 0, 16)
	newSpeedHint.BackgroundTransparency = 1
	newSpeedHint.Font = Enum.Font.Gotham
	newSpeedHint.TextSize = 11
	newSpeedHint.TextXAlignment = Enum.TextXAlignment.Left
	newSpeedHint.TextColor3 = THEME.muted
	newSpeedHint.Text = "Студ/сек · рекомендуется до 20"
	newSpeedHint.LayoutOrder = 4
	newSpeedHint.Parent = newFarmPage

	local newUndergroundRow = createToggle(newFarmPage, "Подземный фарм", false, function(state)
		NF.underground = state == true
	end)
	newUndergroundRow.Name = "UndergroundFarm"
	newUndergroundRow.LayoutOrder = 5

	local newBagRow = createSlider(newFarmPage, "Мешок полон на", NF_BAG_MIN, NF_BAG_MAX, NF.bagFull, function(value)
		NF.bagFull = math.floor(value + 0.5)
	end)
	newBagRow.LayoutOrder = 6

	local newAutoResetRow = createToggle(newFarmPage, "Авторесет при полном мешке", true, function(state)
		NF.autoReset = state == true
		NF.fullLatch = false
		if not NF.autoReset then
			NF.fullNote = ""
		end
	end)
	newAutoResetRow.LayoutOrder = 7

	statusLabel = Instance.new("TextLabel")
	statusLabel.Name = "NewFarmStatus"
	statusLabel.Size = UDim2.new(1, 0, 0, 28)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Font = Enum.Font.GothamMedium
	statusLabel.TextSize = 12
	statusLabel.TextWrapped = true
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.TextColor3 = THEME.accentText or THEME.accent
	statusLabel.Text = "New AutoFarm • выключен"
	statusLabel.LayoutOrder = 8
	statusLabel.Parent = newFarmPage

	table.insert(accentListeners, function()
		statusLabel.TextColor3 = THEME.accentText or THEME.accent
	end)

	nfRefreshCard()
	end
	__nfInstall()
end

local antiAfkConnection
local antiAfkToken = 0

local function jump()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Jump = true
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end

local function setAntiAfk(state)
	if antiAfkConnection then
		antiAfkConnection:Disconnect()
		antiAfkConnection = nil
	end

	antiAfkToken = antiAfkToken + 1

	if not state then
		return
	end

	antiAfkConnection = player.Idled:Connect(function()
		local virtualUser = VirtualUser or Shared.ExecutorCompat.virtualUser()
		if not virtualUser then
			return
		end
		local cam = workspace.CurrentCamera
		local camFrame = (cam and cam.CFrame) or CFrame.new()
		pcall(function()
			virtualUser:Button2Down(Vector2.new(0, 0), camFrame)
		end)
		task.wait(1)
		pcall(function()
			virtualUser:Button2Up(Vector2.new(0, 0), camFrame)
		end)
	end)

	local token = antiAfkToken
	task.spawn(function()
		while antiAfkToken == token do
			jump()
			task.wait(45)
		end
	end)
end

local antiAfkButton = createToggleButton(mainPage, "Anti AFK", false, setAntiAfk)
antiAfkButton.LayoutOrder = 8

local placeholder = Instance.new("TextLabel")
placeholder.Size = UDim2.new(1, 0, 0, 20)
placeholder.BackgroundTransparency = 1
placeholder.Font = Enum.Font.Gotham
placeholder.TextSize = 13
placeholder.TextWrapped = true
placeholder.TextXAlignment = Enum.TextXAlignment.Center
placeholder.TextColor3 = THEME.muted
placeholder.Text = "Скоро здесь что-то будет"
placeholder.LayoutOrder = 9
placeholder.Parent = mainPage


	-- ============================ Соц сети ============================
local socialTitle = Instance.new("TextLabel")
socialTitle.Size = UDim2.new(1, 0, 0, 30)
socialTitle.BackgroundTransparency = 1
socialTitle.Font = Enum.Font.GothamBold
socialTitle.TextSize = 14
socialTitle.TextXAlignment = Enum.TextXAlignment.Left
socialTitle.TextColor3 = THEME.text
socialTitle.Text = "Соц сети Разработчика/Кодера"
socialTitle.LayoutOrder = 1
socialTitle.Parent = socialPage

local function createSocialRow(order, text)
	local row = Instance.new("TextLabel")
	row.Size = UDim2.new(1, 0, 0, 36)
	row.BackgroundColor3 = THEME.surface
	row.BorderSizePixel = 0
	row.Font = Enum.Font.GothamMedium
	row.TextSize = 14
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.TextColor3 = THEME.text
	row.Text = text
	row.LayoutOrder = order
	row.Parent = socialPage
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
	addThemeTarget(row, "BackgroundColor3", "surface")
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
	padding.Parent = row
	return row
end

createSocialRow(2, "Tiktok: money_caoff")
createSocialRow(3, "Telegram: money_caoff")
createSocialRow(4, "Discord: b1che")

local socialFooter = Instance.new("TextLabel")
socialFooter.Size = UDim2.new(1, 0, 0, 54)
socialFooter.BackgroundTransparency = 1
socialFooter.Font = Enum.Font.Gotham
socialFooter.TextSize = 12
socialFooter.TextWrapped = true
socialFooter.TextXAlignment = Enum.TextXAlignment.Center
socialFooter.TextYAlignment = Enum.TextYAlignment.Center
socialFooter.TextColor3 = THEME.muted
socialFooter.Text = "Подпишитесь пожалуйста, я кучу нервов убил на это говно"
socialFooter.LayoutOrder = 5
socialFooter.Parent = socialPage

local function pfInstallPulseFarm()
	local page = pulseFarmPage
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- ============================ UI helpers ============================
	local function tone(name)
		if name == "Warning" then return Color3.fromRGB(255, 176, 32) end
		if name == "Success" then return Color3.fromRGB(88, 214, 141) end
		if name == "Info" then return Color3.fromRGB(96, 170, 255) end
		if name == "Accent" then return THEME.accentText or THEME.accent end
		return THEME.text
	end

	local activeToasts = {}
	local function toast(options)
		options = type(options) == "table" and options or {}
		for index = #activeToasts, 1, -1 do
			if not activeToasts[index].Parent then table.remove(activeToasts, index) end
		end
		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(1, 1)
		frame.Position = UDim2.new(1, -18, 1, -18 - #activeToasts * 62)
		frame.Size = UDim2.fromOffset(240, 54)
		frame.BackgroundColor3 = THEME.surface
		frame.BorderSizePixel = 0
		frame.ZIndex = 60
		frame.Parent = gui
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
		addThemeTarget(frame, "BackgroundColor3", "surface")
		local stroke = Instance.new("UIStroke")
		stroke.Color = options.Kind == "error" and Color3.fromRGB(255, 96, 96)
			or (options.Kind == "success" and Color3.fromRGB(88, 214, 141) or THEME.accent)
		stroke.Thickness = 1
		stroke.Parent = frame
		local title = Instance.new("TextLabel")
		title.Position = UDim2.fromOffset(12, 8)
		title.Size = UDim2.new(1, -24, 0, 18)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBold
		title.TextSize = 13
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextColor3 = THEME.text
		title.Text = tostring(options.Title or "")
		title.ZIndex = 61
		title.Parent = frame
		local body = Instance.new("TextLabel")
		body.Position = UDim2.fromOffset(12, 26)
		body.Size = UDim2.new(1, -24, 0, 20)
		body.BackgroundTransparency = 1
		body.Font = Enum.Font.Gotham
		body.TextSize = 11
		body.TextXAlignment = Enum.TextXAlignment.Left
		body.TextColor3 = THEME.muted
		body.Text = tostring(options.Text or "")
		body.ZIndex = 61
		body.Parent = frame
		table.insert(activeToasts, frame)
		task.delay(tonumber(options.Duration) or 3, function()
			if frame.Parent then frame:Destroy() end
		end)
		return frame
	end

	local function input(page, options)
		options = type(options) == "table" and options or {}
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 62)
		row.BackgroundColor3 = THEME.surface
		row.BorderSizePixel = 0
		row.LayoutOrder = nextOrder()
		row.Parent = page
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
		addThemeTarget(row, "BackgroundColor3", "surface")

		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromOffset(14, 8)
		label.Size = UDim2.new(1, -28, 0, 18)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamMedium
		label.TextSize = 13
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = THEME.text
		label.Text = tostring(options.Text or "")
		label.Parent = row

		local box = Instance.new("TextBox")
		box.Position = UDim2.fromOffset(14, 30)
		box.Size = UDim2.new(1, -28, 0, 24)
		box.BackgroundColor3 = THEME.surfaceSoft
		box.BorderSizePixel = 0
		box.Font = Enum.Font.Gotham
		box.TextSize = 12
		box.TextXAlignment = Enum.TextXAlignment.Left
		box.ClearTextOnFocus = false
		box.TextColor3 = THEME.text
		box.PlaceholderColor3 = THEME.muted
		box.PlaceholderText = tostring(options.Placeholder or "")
		box.Text = tostring(options.Default or "")
		box.Parent = row
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
		addThemeTarget(box, "BackgroundColor3", "surfaceSoft")
		local padding = Instance.new("UIPadding")
		padding.PaddingLeft = UDim.new(0, 8)
		padding.Parent = box

		local function notify()
			if type(options.Callback) == "function" then pcall(options.Callback, box.Text) end
		end
		box:GetPropertyChangedSignal("Text"):Connect(function()
			if options.Live then notify() end
		end)
		box.FocusLost:Connect(notify)
		return row
	end

	local function grid(page, options)
		options = type(options) == "table" and options or {}
		local columns = math.max(1, math.floor(tonumber(options.Columns) or 2))
		local height = tonumber(options.Height) or 66
		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, 0, 0, 0)
		frame.AutomaticSize = Enum.AutomaticSize.Y
		frame.BackgroundTransparency = 1
		frame.BorderSizePixel = 0
		frame.LayoutOrder = nextOrder()
		frame.Parent = page
		local layout = Instance.new("UIGridLayout")
		layout.CellSize = UDim2.new(1 / columns, -6, 0, height)
		layout.CellPadding = UDim2.fromOffset(6, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.FillDirectionMaxCells = columns
		layout.Parent = frame

		local object = {}
		function object:Card(cardOptions)
			cardOptions = type(cardOptions) == "table" and cardOptions or {}
			local card = Instance.new("Frame")
			card.BackgroundColor3 = THEME.surface
			card.BorderSizePixel = 0
			card.LayoutOrder = nextOrder()
			card.Parent = frame
			Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)
			addThemeTarget(card, "BackgroundColor3", "surface")
			local name = Instance.new("TextLabel")
			name.Position = UDim2.fromOffset(12, 8)
			name.Size = UDim2.new(1, -24, 0, 14)
			name.BackgroundTransparency = 1
			name.Font = Enum.Font.GothamMedium
			name.TextSize = 11
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.TextColor3 = THEME.muted
			name.Text = tostring(cardOptions.Name or "")
			name.Parent = card
			local value = Instance.new("TextLabel")
			value.Position = UDim2.fromOffset(12, 24)
			value.Size = UDim2.new(1, -24, 0, 28)
			value.BackgroundTransparency = 1
			value.Font = Enum.Font.GothamBold
			value.TextSize = 20
			value.TextXAlignment = Enum.TextXAlignment.Left
			value.TextColor3 = tone(cardOptions.Tone)
			value.Text = tostring(cardOptions.Value or "-")
			value.Parent = card
			return {
				Set = function(self, text)
					value.Text = tostring(text == nil and "-" or text)
				end,
			}
		end
		return object
	end

	local section = {}
	local lastHeader
	section.Sub = function(self, text)
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 0, 20)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextSize = 12
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = THEME.muted
		label.Text = tostring(text or "")
		label.LayoutOrder = nextOrder()
		label.Parent = page
		return label
	end
	section.Header = function(self, text)
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 0, 26)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextSize = 14
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = THEME.text
		label.Text = tostring(text or "")
		label.LayoutOrder = nextOrder()
		label.Parent = page
		local object = {Frame = label}
		function object:Input(options)
			return input(page, options)
		end
		lastHeader = object
		return object
	end
	section.LastSection = function()
		return lastHeader
	end
	section.Note = function(self, text)
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 0, 30)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.Gotham
		label.TextSize = 11
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.TextColor3 = THEME.muted
		label.Text = tostring(text or "")
		label.LayoutOrder = nextOrder()
		label.Parent = page
		return label
	end
	section.Toggle = function(self, options)
		options = type(options) == "table" and options or {}
		local row = createToggle(page, tostring(options.Text or ""), options.Default == true, function(value)
			if type(options.Callback) == "function" then pcall(options.Callback, value) end
		end)
		row.LayoutOrder = nextOrder()
		return row
	end
	section.Slider = function(self, options)
		options = type(options) == "table" and options or {}
		local step = 10 ^ (tonumber(options.Decimals) or 0)
		local row = createSlider(page, tostring(options.Text or ""), tonumber(options.Min) or 0, tonumber(options.Max) or 1,
			tonumber(options.Default) or 0, function(value)
				if type(options.Callback) == "function" then
					pcall(options.Callback, math.floor(value * step + 0.5) / step)
				end
			end)
		row.LayoutOrder = nextOrder()
		return row
	end
	section.Dropdown = function(self, options)
		options = type(options) == "table" and options or {}
		local list = type(options.Options) == "table" and options.Options or {}
		local selected = 1
		for index, option in ipairs(list) do
			if option.code == options.Default then selected = index end
		end
		local row = Instance.new("TextButton")
		row.Size = UDim2.new(1, 0, 0, 44)
		row.BackgroundColor3 = THEME.surface
		row.AutoButtonColor = false
		row.Text = ""
		row.LayoutOrder = nextOrder()
		row.Parent = page
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
		addThemeTarget(row, "BackgroundColor3", "surface")
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromOffset(14, 0)
		label.Size = UDim2.new(1, -120, 1, 0)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamMedium
		label.TextSize = 13
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = THEME.text
		label.Text = tostring(options.Text or "")
		label.Parent = row
		local value = Instance.new("TextLabel")
		value.AnchorPoint = Vector2.new(1, 0.5)
		value.Position = UDim2.new(1, -14, 0.5, 0)
		value.Size = UDim2.fromOffset(100, 20)
		value.BackgroundTransparency = 1
		value.Font = Enum.Font.GothamBold
		value.TextSize = 12
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.TextColor3 = THEME.accentText or THEME.accent
		value.Parent = row
		addThemeTarget(value, "TextColor3", "accentText")
		local function render()
			local option = list[selected]
			value.Text = option and tostring(option.label or option.code) or "-"
		end
		row.Activated:Connect(function()
			if #list == 0 then return end
			selected = selected % #list + 1
			render()
			local option = list[selected]
			if option and type(options.Callback) == "function" then pcall(options.Callback, option.code) end
		end)
		render()
		return row
	end
	section.Button = function(self, options)
		options = type(options) == "table" and options or {}
		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1, 0, 0, 40)
		button.BackgroundColor3 = THEME.accent
		button.AutoButtonColor = false
		button.Font = Enum.Font.GothamBold
		button.TextSize = 13
		button.TextColor3 = currentContrast
		button.Text = tostring(options.Text or "")
		button.LayoutOrder = nextOrder()
		button.Parent = page
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
		addThemeTarget(button, "BackgroundColor3", "accent")
		addThemeTarget(button, "TextColor3", "contrast")
		button.Activated:Connect(function()
			if type(options.Callback) == "function" then
				local ok, err = pcall(options.Callback)
				if not ok then toast({Title = tostring(err), Kind = "error", Duration = 4}) end
			end
		end)
		return button
	end
	section.Grid = function(self, options)
		return grid(page, options)
	end

	-- ============================ Environment shim ============================
	-- Все API исполнителя идут через Shared.ExecutorCompat: pcall, поиск в getgenv()/_G
	-- и библиотеках, а при отсутствии функции — nil (код проверяет наличие).
	local hasFiles = Shared.ExecutorCompat.hasFileApi()
	local environment = {
		task = task,
		os = os,
		tick = (type(tick) == "function" and tick) or os.clock,
		Vector3 = Vector3,
		CFrame = CFrame,
		Enum = Enum,
		Instance = Instance,
		RaycastParams = RaycastParams,
		OverlapParams = OverlapParams,
		DateTime = DateTime,
		game = game,
		workspace = workspace,
		pcall = pcall,
		require = require,
		http = game:GetService("HttpService"),
		_G = Shared.ExecutorCompat.getenv(),
		getgenv = function() return Shared.ExecutorCompat.getenv() end,
		isfile = hasFiles and function(path) return Shared.ExecutorCompat.isfile(path) end or nil,
		readfile = hasFiles and function(path) return Shared.ExecutorCompat.readfile(path) end or nil,
		writefile = hasFiles and function(path, data) return Shared.ExecutorCompat.writefile(path, data) end or nil,
		isfolder = Shared.ExecutorCompat.findFunction({ "isfolder", "isdir" }, false) and function(path) return Shared.ExecutorCompat.isfolder(path) end or nil,
		makefolder = Shared.ExecutorCompat.findFunction({ "makefolder", "mkdir" }, false) and function(path) return Shared.ExecutorCompat.makefolder(path) end or nil,
		firetouchinterest = Shared.ExecutorCompat.hasTouch() and function(a, b, state) return Shared.ExecutorCompat.fireTouch(a, b, state) end or nil,
		httpRequest = Shared.ExecutorCompat.httpRequest,
		hasTouch = Shared.ExecutorCompat.hasTouch,
	}

	-- ============================ Context ============================
	local context = {
		environment = environment,
		player = player,
		players = Players,
		workspace = workspace,
		storage = game:GetService("ReplicatedStorage"),
		collection = game:GetService("CollectionService"),
		http = game:GetService("HttpService"),
		runService = RunService,
		guiService = game:GetService("GuiService"),
		coreGui = Shared.ExecutorCompat.coreGui(),
		translation = {tr = function(value)
			if value == nil then return nil end
			return tostring(value)
		end},
		connect = function(signal, callback)
			if not signal then return {Disconnect = function() end} end
			return signal:Connect(callback)
		end,
		isAlive = function()
			return gui ~= nil and gui.Parent ~= nil
		end,
		configuration = {
			farm = {method = "Under Map", speed = 21, tpSpeed = 25, fastSpeed = 24,
				zShoot = true, zKill = true, zFling = true},
			boxes = {id = "Halloween2026Box", cur = "Auto", delay = 1, anim = false},
			ui = {lang = "en"},
		},
		window = {Notify = toast},
		section = section,
		state = {},
	}

	-- ============================ Role data ============================
	local RoleData = {}
	function RoleData.infer(target)
		local character = target.Character
		if not character then return end
		for _, tool in ipairs(character:GetChildren()) do
			if not tool:IsA("Tool") then continue end
			local name = string.lower(tool.Name)
			if string.find(name, "knife", 1, true) then return "Murderer" end
			if string.find(name, "gun", 1, true) then return "Sheriff" end
		end
	end
	function RoleData.source(target)
		local state = target.state
		if state.source then return state.source end
		local storage = target.storage
		local function fromFolder(folder)
			return RoleData._load(target.environment, folder and folder:FindFirstChild("CurrentRoundClient"))
		end
		state.source = fromFolder(storage:FindFirstChild("Modules"))
			or RoleData._load(target.environment, storage:FindFirstChild("CurrentRoundClient"))
			or fromFolder(storage:FindFirstChild("Client"))
		if state.source then return state.source end
		local modules = storage:FindFirstChild("Modules")
		local client = modules and modules:FindFirstChild("Client")
		state.source = fromFolder(client)
		return state.source
	end
	function RoleData.refresh(target)
		local state = target.state
		local source = RoleData.source(target)
		if source then
			local ok, roles = target.environment.pcall(function() return source.GetLatestPlayerData() end)
			if ok and type(roles) == "table" then state.roles = roles end
			return
		end
		local roles = {}
		for _, targetPlayer in ipairs(target.players:GetPlayers()) do
			local role = RoleData.infer(targetPlayer)
			if not role then continue end
			local character = targetPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local dead = humanoid and humanoid.Health <= 0 or false
			roles[targetPlayer.Name] = {Role = role, Dead = dead, Killed = false}
		end
		state.roles = roles
	end
	function RoleData._load(env, module)
		if not module or not module:IsA("ModuleScript") then return end
		local ok, source = env.pcall(env.require, module)
		if not ok or type(source) ~= "table" or type(source.GetLatestPlayerData) ~= "function" then return end
		return source
	end

	local RoleCache = {}
	function RoleCache.create(target)
		local env = target.environment
		local state = target.state
		state.refreshing = false
		state.lastRefresh = 0
		return function()
			if not state.refreshing and env.os.clock() - state.lastRefresh >= 0.25 then
				state.refreshing = true
				env.task.spawn(function()
					env.pcall(target.refresh)
					state.lastRefresh = env.os.clock()
					state.refreshing = false
				end)
			end
			return state.roles
		end
	end

	function RoleData.create(target)
		local state = {roles = {}}
		local data = {environment = target.environment, storage = target.storage, players = target.players, state = state}
		local getRoles = RoleCache.create({
			environment = target.environment,
			state = state,
			refresh = function() RoleData.refresh(data) end,
		})
		return getRoles, state
	end

	local getRoles = RoleData.create(context)
	context.roles = getRoles

	-- ============================ Aim / Sheriff helpers ============================
	local AimTarget = {}
	function AimTarget.murderer(target, roles)
		local genv = target.environment.getgenv and target.environment.getgenv()
		local duel = genv and rawget(genv, "__pulseDuel")
		if duel and duel.on and duel.pick then return duel.pick() end
		for _, targetPlayer in target.players:GetPlayers() do
			local role = roles[targetPlayer.Name]
			if targetPlayer == target.player or not role or role.Role ~= "Murderer" or role.Dead == true or role.Killed == true then continue end
			local character = targetPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart") then return targetPlayer, character end
		end
		return nil
	end

	local SheriffRuntime = {}
	function SheriffRuntime.gun(target)
		local character = target.player.Character
		local equipped = character and character:FindFirstChild("Gun")
		if equipped then return equipped end
		local backpack = target.player:FindFirstChild("Backpack")
		return backpack and backpack:FindFirstChild("Gun") or nil
	end

	-- ============================ Gun drop finder ============================
	local dropWatch = {active = false, parts = setmetatable({}, {__mode = "k"})}
	local function rememberDrop(part)
		if part.Name == "GunDrop" and part:IsA("BasePart") then dropWatch.parts[part] = true end
	end
	local function findDrop()
		if not dropWatch.active then
			dropWatch.active = true
			workspace.DescendantAdded:Connect(rememberDrop)
			for _, part in ipairs(workspace:GetDescendants()) do rememberDrop(part) end
		end
		for part in pairs(dropWatch.parts) do
			if part.Parent and part.Name == "GunDrop" and part:IsDescendantOf(workspace) then return part end
			dropWatch.parts[part] = nil
		end
		return nil
	end
	context.drops = {findDrop = findDrop}

	-- ============================ Farm modules ============================
local FarmState = {}
local FARM_ROLES = {Zombie = true, Survivor = true, Vampire = true, Hunter = true, Villager = true, Freezer = true, Runner = true}
local FARM_OPTIONS = {"respawnOnFull", "antiFling", "avoidMurder", "autoFling", "killAura", "pickGun", "shootOnFull"}

function FarmState.create(context)
	local state = {enabled = false, round = false, active = false, session = 0, total = 0, rate = 0,
		respawnOnFull = false, antiFling = false, avoidMurder = false, autoFling = false, killAura = true,
		pickGun = true, shootOnFull = true, collected = {}, full = {}, skipped = {}, containers = {}, containersAt = 0,
		bagItems = {}, bagAt = 0, coinsStarted = 0, knownRound = false, forcedFull = false}
	local environment = context.environment
	pcall(function()
		if not environment.isfile or not environment.readfile or not environment.isfile("PulseFarmMM2_config.json") then return end
		local saved = context.http:JSONDecode(environment.readfile("PulseFarmMM2_config.json"))
		if type(saved) ~= "table" then return end
		for _, key in FARM_OPTIONS do if type(saved[key]) == "boolean" then state[key] = saved[key] end end
		if type(saved.totalCoins) == "number" then state.total = saved.totalCoins end
	end)
	return state
end

function FarmState.save(context, state)
	if type(context.environment.writefile) ~= "function" then return end
	pcall(function()
		local saved = {totalCoins = state.total}
		for _, key in FARM_OPTIONS do saved[key] = state[key] end
		context.environment.writefile("PulseFarmMM2_config.json", context.http:JSONEncode(saved))
	end)
end

function FarmState.roundStart(state, now, coinsStarted)
	state.round, state.skipped = true, {}
	if not coinsStarted then state.collected = {} end
	table.clear(state.full)
	state.forcedFull, state.coinsStarted, state.knownRound = false, coinsStarted and now or 0, true
	if not coinsStarted then state.active = false end
end

function FarmState.roundEnd(state)
	state.round, state.active, state.collected, state.forcedFull, state.coinsStarted = false, false, {}, false, 0
end

function FarmState.coinCollected(state, now, kind, count, maximum)
	if state.coinsStarted == 0 then state.coinsStarted = now end
	if type(kind) == "string" and type(count) == "number" and type(maximum) == "number" then state.full[kind] = count >= maximum end
	local name = type(kind) == "string" and kind or "Coin"
	local previous = state.collected[name] or 0
	if not state.knownRound and state.collected[name] == nil and type(count) == "number" and count > 1 then previous = count - 1 end
	local added = 1
	if type(count) == "number" then
		added = count >= previous and count - previous or count
		state.collected[name] = count
	end
	if added > 0 then state.session, state.total, state.dirty = state.session + added, state.total + added, true end
	return added
end

function FarmState.refreshBag(context, state)
	local gui = context.player:FindFirstChild("PlayerGui")
	local main = gui and gui:FindFirstChild("MainGUI")
	local game = main and main:FindFirstChild("Game")
	state.bag, state.bagItems = game and game:FindFirstChild("CoinBags") or nil, {}
	if not state.bag then return end
	for _, item in state.bag:GetDescendants() do
		if item.Name == "Full" and item:IsA("GuiObject") and not item:FindFirstAncestorWhichIsA("LuaSourceContainer") then
			table.insert(state.bagItems, item)
		end
	end
end

function FarmState.isFull(context, state, now)
	if state.forcedFull then return true end
	if state.coinsStarted == 0 then return false end
	local any, all = false, true
	for _, full in state.full do any = true; if not full then all = false end end
	if any and all then return true end
	if now - state.coinsStarted < 2 then return false end
	if not state.bag or not state.bag.Parent or now - state.bagAt > 2 then
		state.bagAt = now
		FarmState.refreshBag(context, state)
	end
	if not state.bag or not state.bag.Visible then return false end
	for _, item in state.bagItems do if item.Parent and item.Visible then return true end end
	return false
end

function FarmState.validCoin(context, state, coin)
	if context.environment.getgenv().__pulseAntiCoin or not coin or not coin.Parent or not coin:IsA("BasePart") then return false end
	if not coin:FindFirstChild("TouchInterest") or coin:GetAttribute("Collected") or state.skipped[coin] then return false end
	local id = coin:GetAttribute("CoinID")
	if id ~= nil and state.full[id] then return false end
	return true
end

function FarmState.containers(context, state, now)
	if now - state.containersAt < 0.5 then return state.containers end
	state.containersAt = now
	local containers, seen = {}, {}
	for _, object in context.workspace:GetChildren() do
		local container = object:FindFirstChild("CoinContainer")
		if container and not seen[container] then seen[container] = true; table.insert(containers, container) end
	end
	for _, coin in context.collection:GetTagged("ServerCoinPart") do
		local container = coin.Parent
		if container and not seen[container] and container ~= context.workspace and container:IsDescendantOf(context.workspace) then
			seen[container] = true
			table.insert(containers, container)
		end
	end
	state.containers = containers
	return containers
end

function FarmState.canFarm(context, state, roles)
	if context.environment.getgenv().__pulseRoleFarmHold or type(roles) ~= "table" then return false end
	local role = roles[context.player.Name]
	if not role or not role.Role then return false end
	if role.Dead ~= true and role.Killed ~= true then return true end
	local character = context.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return FARM_ROLES[tostring(role.Role)] == true and humanoid ~= nil and humanoid.Health > 0
end

local FarmMotion = {}

function FarmMotion.create()
	return {phase = "idle", gotT = 0, learn = {}, tries = 0, got = 0, fails = 0, info = {}, skip = {}, pending = {},
		att = {}, gapT = 4.5, tp = {}, containerAt = 0, containers = {}, filterAt = 0}
end

function FarmMotion.parts(character)
	local parts = {}
	if not character then return parts end
	local head = character:FindFirstChild("Head")
	if head then table.insert(parts, head) end
	for _, child in character:GetChildren() do
		if not child:IsA("Accessory") then continue end
		local handle = child:FindFirstChild("Handle")
		if handle then table.insert(parts, handle) end
	end
	for _, name in {"UpperTorso", "Torso", "HumanoidRootPart", "LowerTorso"} do
		local part = character:FindFirstChild(name)
		if part then table.insert(parts, part) end
	end
	return parts
end

function FarmMotion.touch(context, character, coin)
	local environment = context.environment
	if type(environment.firetouchinterest) ~= "function" or not character or not coin or not coin.Parent then return end
	local globals = environment.getgenv()
	if globals.__pulseInvis and globals.__pulseInvis.active then globals.__pulseInvisPause = environment.os.clock() + 0.35 end
	for _, part in FarmMotion.parts(character) do
		pcall(function() environment.firetouchinterest(part, coin, 0); environment.firetouchinterest(part, coin, 1) end)
	end
end

function FarmMotion.containers(context, state, motion, now)
	if now - motion.containerAt > 1 then
		motion.containerAt = now
		motion.containers = FarmState.containers(context, state, now)
	end
	return motion.containers
end

function FarmMotion.rayParams(context, state, motion, now)
	if not motion.rayParams then
		motion.rayParams = context.environment.RaycastParams.new()
		motion.rayParams.FilterType = context.environment.Enum.RaycastFilterType.Exclude
		pcall(function() motion.rayParams.RespectCanCollide = true end)
	end
	if now - motion.filterAt > 1 then
		motion.filterAt = now
		local ignored = {}
		for _, player in context.players:GetPlayers() do if player.Character then table.insert(ignored, player.Character) end end
		for _, container in FarmMotion.containers(context, state, motion, now) do table.insert(ignored, container) end
		motion.rayParams.FilterDescendantsInstances = ignored
	end
	return motion.rayParams
end

function FarmMotion.floor(context, state, motion, position, offset, depth, now)
	local vector = context.environment.Vector3
	local hit = context.workspace:Raycast(position + vector.new(0, offset or 0.5, 0), vector.new(0, -(depth or 50), 0),
		FarmMotion.rayParams(context, state, motion, now))
	return hit and hit.Position.Y or nil
end

function FarmMotion.coinInfo(context, state, motion, coin, now)
	if motion.info[coin] then return motion.info[coin] end
	local position = coin.Position
	local surface = FarmMotion.floor(context, state, motion, position, 0.5, 40, now) or position.Y - 3
	local hide = context.environment.Vector3.new(position.X, surface - 3.8, position.Z)
	local info = {surf = surface, hide = hide, exposed = FarmMotion.floor(context, state, motion, hide, 0, 7, now) ~= nil}
	motion.info[coin] = info
	return info
end

function FarmMotion.murderPenalty(state, position, murderer)
	if not murderer then return 0 end
	local distance = (position - murderer).Magnitude
	if distance < 24 then return state.avoidMurder and 1000000 or 300 end
	if distance < 48 then return (48 - distance) * 2 end
	return 0
end

function FarmMotion.choose(context, state, motion, position, murderer, now)
	local chosen, lowest
	for _, container in FarmMotion.containers(context, state, motion, now) do
		if not container.Parent then continue end
		for _, coin in container:GetChildren() do
			if not FarmState.validCoin(context, state, coin) or (motion.skip[coin] or 0) >= now or motion.pending[coin] then continue end
			local info = FarmMotion.coinInfo(context, state, motion, coin, now)
			local score = (info.hide - position).Magnitude + math.max(0, coin.Position.Y - info.hide.Y) * 1.2
			if info.exposed then score += 25 end
			score += FarmMotion.murderPenalty(state, coin.Position, murderer)
			if not lowest or score < lowest then chosen, lowest = coin, score end
		end
	end
	if chosen and state.avoidMurder and lowest >= 1000000 then return nil end
	return chosen, lowest
end

function FarmMotion.jump(context, motion, root, destination, forced, now)
	if not forced and (destination - root.Position).Magnitude <= 1000 then return false end
	root.CFrame = context.environment.CFrame.new(destination)
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = context.environment.Vector3.zero, context.environment.Vector3.zero
	motion.goT, motion.jumps = now, (motion.jumps or 0) + 1
	return true
end

function FarmMotion.hideAt(context, state, motion, root, now)
	local floor = FarmMotion.floor(context, state, motion, root.Position, 9, 30, now)
	if not floor then return root.Position end
	local position = root.Position
	return context.environment.Vector3.new(position.X, math.min(position.Y, floor - 3.8), position.Z)
end

function FarmMotion.canShootAt(context, position, root)
	local environment, workspace = context.environment, context.workspace
	local character = root.Parent
	local head = character and character:FindFirstChild("Head")
	if not head then return true end
	local attachment = root:FindFirstChild("GunRaycastAttachment")
	local ray = environment.RaycastParams.new()
	ray.FilterType, ray.FilterDescendantsInstances = environment.Enum.RaycastFilterType.Exclude, {character}
	if not attachment then
		local overlap = environment.OverlapParams.new()
		overlap.FilterType, overlap.FilterDescendantsInstances = environment.Enum.RaycastFilterType.Exclude, {character}
		return #workspace:GetPartBoundsInBox(environment.CFrame.new(position + environment.Vector3.new(0, 1, 0)),
			environment.Vector3.new(5, 4.5, 5), overlap) == 0
	end
	local vector, frame = environment.Vector3, environment.CFrame
	local headLocal, muzzle = root.CFrame:PointToObjectSpace(head.Position), attachment.CFrame
	local offsets = {vector.zero, vector.new(0.2, 0, 0), vector.new(-0.2, 0, 0), vector.new(0, 0.2, 0), vector.new(0, -0.2, 0)}
	local function clear(pose)
		local endpoint = (pose * muzzle).Position
		for _, offset in offsets do
			local origin = pose * (headLocal + offset)
			local direction = endpoint - origin
			if direction.Magnitude > 0.001 and workspace:Raycast(origin, direction * ((direction.Magnitude + 0.6) / direction.Magnitude), ray) then return false end
		end
		return true
	end
	for index = 0, 7 do
		local pose = frame.new(position) * frame.Angles(0, index * math.pi / 4, 0)
		if clear(pose) and clear(pose * frame.Angles(0, math.rad(25), 0)) and clear(pose * frame.Angles(0, -math.rad(25), 0)) then return true end
	end
	return false
end

function FarmMotion.findShootSpot(context, root, position, startDepth)
	local vector = context.environment.Vector3
	local minimum = context.workspace.FallenPartsDestroyHeight + 25
	local depth = startDepth or 0
	for offset = depth, depth + 48, 2 do
		local candidate = position - vector.new(0, offset, 0)
		if candidate.Y < minimum then break end
		if FarmMotion.canShootAt(context, candidate, root) then return candidate, offset end
	end
	return position - vector.new(0, depth, 0), depth
end

function FarmMotion.shootSpot(context, state, motion, root, now)
	local spot = motion.spot
	local vector = context.environment.Vector3
	if not spot or vector.new(spot.X - root.Position.X, 0, spot.Z - root.Position.Z).Magnitude > 10 then
		motion.spotBase = FarmMotion.hideAt(context, state, motion, root, now)
		motion.spot, motion.spotD = FarmMotion.findShootSpot(context, root, motion.spotBase, 0)
		motion.spotT = now
		return motion.spot
	end
	if (spot - root.Position).Magnitude < 1 and now - (motion.spotT or 0) > 1 then
		local guard = rawget(context.environment.getgenv(), "__pulseMuzzle")
		if type(guard) == "table" and guard.at and now - guard.at < 0.2 and guard.blocked then
			motion.spot, motion.spotD = FarmMotion.findShootSpot(context, root, motion.spotBase or spot, (motion.spotD or 0) + 2)
		end
		motion.spotT = now
	end
	return motion.spot
end

function FarmMotion.skip(context, state, coin)
	state.skipped[coin] = true
	context.environment.task.delay(30, function() state.skipped[coin] = nil end)
end

function FarmMotion.underMap(context, state, motion, options)
	local now, root, velocity, gyro, character = options.time, options.root, options.velocity, options.gyro, options.character
	local murderer, gun = options.murderer, options.gun
	local speed = math.clamp(tonumber(context.configuration.farm.speed) or 21, 8, 30)
	local coin = motion.coin
	if gun then coin = gun end
	if not gun then
		if coin and not FarmState.validCoin(context, state, coin) then
			if motion.phase == "rise" and motion.riseFrom then
				table.insert(motion.learn, coin.Position.Y - root.Position.Y)
				if #motion.learn > 60 then table.remove(motion.learn, 1) end
			end
			motion.got, motion.coin, motion.phase, coin = motion.got + 1, nil, "go", nil
		end
		if not coin or motion.phase == "go" and now - (motion.pickT or 0) > 0.3 then
			motion.pickT = now
			local candidate, score = FarmMotion.choose(context, state, motion, root.Position, murderer, now)
			if candidate and candidate ~= coin then
				local current
				if coin and FarmState.validCoin(context, state, coin) then
					local info = FarmMotion.coinInfo(context, state, motion, coin, now)
					current = (info.hide - root.Position).Magnitude + math.max(0, coin.Position.Y - info.hide.Y) * 1.2
						+ (info.exposed and 25 or 0) + FarmMotion.murderPenalty(state, coin.Position, murderer)
				end
				if not current or score + 6 < current then
					motion.coin, motion.phase, motion.goT, motion.tries, coin = candidate, "go", now, motion.tries + 1, candidate
				end
			end
		end
	end
	if not coin then
		FarmMotion.move(context, root, velocity, gyro, FarmMotion.hideAt(context, state, motion, root, now), options.delta, speed)
		motion.phase = "wait"
		return
	end
	local info = FarmMotion.coinInfo(context, state, motion, coin, now)
	if motion.phase ~= "rise" then
		if motion.phase ~= "go" then motion.phase, motion.goT = "go", now end
		local force = state.firstJump and coin ~= gun
		if force then state.firstJump = false end
		FarmMotion.jump(context, motion, root, info.hide, force, now)
		local distance = FarmMotion.move(context, root, velocity, gyro, info.hide, options.delta, speed)
		if distance < 0.7 then motion.phase, motion.riseFrom, motion.dwellFrom = "rise", now, nil; return end
		if now - (motion.goT or now) > distance / math.max(speed, 1) + 4 then
			FarmMotion.skip(context, state, coin)
			motion.coin, motion.gunTarget, motion.fails, motion.phase = nil, nil, motion.fails + 1, "go"
		end
		return
	end
	if murderer and coin ~= gun then
		local distance = context.environment.Vector3.new(coin.Position.X - murderer.X, 0, coin.Position.Z - murderer.Z).Magnitude
		if distance < 12 then motion.skip[coin], motion.coin, motion.phase = now + 3, nil, "go"; return end
	end
	local attempts = motion.att[coin] or 0
	local gap = math.max(0.6, motion.gapT - 0.45 * attempts)
	local destination = context.environment.Vector3.new(info.hide.X, math.max(coin.Position.Y - gap, info.hide.Y), info.hide.Z)
	local distance = FarmMotion.move(context, root, velocity, gyro, destination, options.delta, speed)
	if now - (motion.touchAt or 0) >= 1 / 30 then motion.touchAt = now; FarmMotion.touch(context, character, coin) end
	if distance < 0.3 then
		motion.dwellFrom = motion.dwellFrom or now
		if now - motion.dwellFrom >= 0.1 + (coin == gun and 0.25 or 0) then
			motion.att[coin] = attempts + 1
			if attempts + 1 >= 4 then FarmMotion.skip(context, state, coin); motion.fails += 1 end
			if attempts + 1 < 4 then motion.pending[coin] = {t = now + 0.9, gap = gap} end
			if coin == gun then motion.gunTarget = nil end
			motion.coin, motion.dwellFrom, motion.phase = nil, nil, "go"
			return
		end
	end
	if now - (motion.riseFrom or now) > 1.4 then
		FarmMotion.skip(context, state, coin)
		if coin == gun then motion.gunTarget = nil end
		motion.coin, motion.fails, motion.phase = nil, motion.fails + 1, "go"
	end
end

function FarmMotion.fast(context, state, motion, options)
	local now, root, velocity, gyro, character = options.time, options.root, options.velocity, options.gyro, options.character
	local gun, murderer = options.gun, options.murderer
	local speed = math.clamp(tonumber(context.configuration.farm.fastSpeed) or 24, 8, 30)
	local coin = motion.coin
	if coin and coin ~= gun and (not FarmState.validCoin(context, state, coin) or motion.pending[coin]) then
		if not FarmState.validCoin(context, state, coin) then motion.got += 1 end
		motion.coin, coin = nil, nil
	end
	local target = gun
	if not target then
		if not coin or now - (motion.pickT or 0) > 0.3 then
			motion.pickT = now
			local best, lowest
			for _, container in FarmMotion.containers(context, state, motion, now) do
				if not container.Parent then continue end
				for _, candidate in container:GetChildren() do
					if not FarmState.validCoin(context, state, candidate) or (motion.skip[candidate] or 0) >= now or motion.pending[candidate] then continue end
					local score = (candidate.Position - root.Position).Magnitude + FarmMotion.murderPenalty(state, candidate.Position, murderer)
					if not lowest or score < lowest then best, lowest = candidate, score end
				end
			end
			if best and state.avoidMurder and lowest >= 1000000 then best = nil end
			if best and best ~= coin and (not coin or lowest + 6 < (coin.Position - root.Position).Magnitude + FarmMotion.murderPenalty(state, coin.Position, murderer)) then
				motion.coin, motion.goT, motion.tries, coin = best, now, motion.tries + 1, best
			end
		end
		target = coin
	end
	if not target then velocity.Velocity, motion.phase = context.environment.Vector3.zero, "wait"; return end
	motion.phase = "go"
	local force = state.firstJump and target ~= gun
	if force then state.firstJump = false end
	FarmMotion.jump(context, motion, root, target.Position, force, now)
	local distance = FarmMotion.move(context, root, velocity, gyro, target.Position, options.delta, speed)
	if distance < 4 then FarmMotion.touch(context, character, target) end
	if distance < 1 then
		motion.dwellFrom = motion.dwellFrom or now
		if now - motion.dwellFrom >= (target == gun and 0.25 or 0.05) then
			if target == gun then motion.gunTarget = nil end
			if target ~= gun then motion.pending[target] = {t = now + 0.9} end
			motion.coin, motion.dwellFrom = nil, nil
		end
		return
	end
	motion.dwellFrom = nil
	if now - (motion.goT or now) > distance / speed + 4 then
		FarmMotion.skip(context, state, target)
		if target == gun then motion.gunTarget = nil end
		motion.coin, motion.fails = nil, motion.fails + 1
	end
end

function FarmMotion.setTouch(context, state, motion, target, now)
	local teleport = motion.tp
	teleport.ct = teleport.ct or {}
	for coin in teleport.ct do
		if coin ~= target and coin.Parent then continue end
		if coin.Parent then pcall(function() coin.CanTouch = true end) end
		teleport.ct[coin] = nil
	end
	for _, container in FarmMotion.containers(context, state, motion, now) do
		if not container.Parent then continue end
		for _, coin in container:GetChildren() do
			if coin == target or teleport.ct[coin] or not coin:IsA("BasePart") or not coin.CanTouch or not coin:FindFirstChild("TouchInterest") then continue end
			teleport.ct[coin] = true
			pcall(function() coin.CanTouch = false end)
		end
	end
end

function FarmMotion.restoreTouch(motion)
	local teleport = motion.tp
	if not teleport or not teleport.ct then return end
	for coin in teleport.ct do
		if coin.Parent and not coin:GetAttribute("Collected") then pcall(function() coin.CanTouch = true end) end
	end
	teleport.ct = nil
end

function FarmMotion.teleportPick(context, state, motion, now, murderer, previous, current)
	local coins, teleport = {}, motion.tp
	for _, container in FarmMotion.containers(context, state, motion, now) do
		if not container.Parent then continue end
		for _, coin in container:GetChildren() do
			if not FarmState.validCoin(context, state, coin) or (motion.skip[coin] or 0) >= now then continue end
			table.insert(coins, coin)
			teleport.valid = teleport.valid or setmetatable({}, {__mode = "k"})
			teleport.valid[coin] = true
		end
	end
	if #coins == 0 then return nil end
	if previous and (coins[1].Position - previous).Magnitude > 1000 then previous = nil end
	local best, lowest, currentScore
	for _, coin in coins do
		local nearest, second, third = math.huge, math.huge, math.huge
		for _, other in coins do
			if other == coin then continue end
			local distance = (other.Position - coin.Position).Magnitude
			if distance < nearest then nearest, second, third = distance, nearest, second; continue end
			if distance < second then second, third = distance, second; continue end
			if distance < third then third = distance end
		end
		local score = previous and ((coin.Position - previous).Magnitude + 0.25 * (math.min(nearest, 120) + math.min(second, 120)))
			or math.min(nearest, 300) + math.min(second, 300) + math.min(third, 300)
		score += FarmMotion.murderPenalty(state, coin.Position, murderer)
		if coin == current then currentScore = score end
		if not lowest or score < lowest then best, lowest = coin, score end
	end
	if best and state.avoidMurder and lowest >= 1000000 then return nil end
	return best, lowest, currentScore
end

function FarmMotion.home(context, motion, now)
	if motion.homeCF and now - (motion.homeAt or 0) < 5 then return motion.homeCF end
	motion.homeAt, motion.homeCF = now, nil
	local lobby = context.workspace:FindFirstChild("Lobby")
	local spawns = lobby and lobby:FindFirstChild("Spawns")
	if not spawns then return nil end
	local total, count = context.environment.Vector3.zero, 0
	for _, part in spawns:GetDescendants() do
		if part:IsA("BasePart") then total, count = total + part.Position, count + 1 end
	end
	if count > 0 then motion.homeCF = context.environment.CFrame.new(total / count + context.environment.Vector3.new(0, 4, 0)) end
	return motion.homeCF
end

function FarmMotion.teleportReference(context, state, motion, root, now, tickTime)
	local teleport = motion.tp
	if teleport.lastAt == nil then
		teleport.lastAt = motion.evAt or 0
		if motion.evAt and now - motion.evAt < 20 then teleport.lastPos = motion.evPos end
		teleport.seenEv = motion.evAt or 0
		if not motion.evAt and state.coinsStarted > 0 and tickTime - state.coinsStarted > 5 then teleport.cold = now + 2.5 end
	end
	local event = motion.evAt
	if not event or event <= (teleport.seenEv or 0) then return end
	teleport.seenEv = event
	if event <= teleport.lastAt then return end
	teleport.lastAt = event
	if teleport.touchC and event - (teleport.touchT or 0) < 1.5 then teleport.lastPos = teleport.touchC.Position; return end
	local position, nearest, selected = root and root.Position, nil, nil
	for coin in teleport.valid or {} do
		if not coin.Parent or not coin:GetAttribute("Collected") or not position then continue end
		local distance = (coin.Position - position).Magnitude
		if distance < 14 and (not nearest or distance < nearest) then nearest, selected = distance, coin end
	end
	if selected then teleport.lastPos = selected.Position; return end
	teleport.lastPos, teleport.cold = nil, event + 3
end

function FarmMotion.teleport(context, state, motion, options)
	local now, root, velocity, character, gun = options.time, options.root, options.velocity, options.character, options.gun
	local teleport = motion.tp
	local home = FarmMotion.home(context, motion, now) or teleport.start
	teleport.start = teleport.start or root.CFrame
	velocity.Velocity = context.environment.Vector3.zero
	FarmMotion.teleportReference(context, state, motion, root, now, options.tickTime)
	local function returnHome(phase, force)
		motion.phase = phase
		if home and (force or (root.Position - home.Position).Magnitude > 6) then root.CFrame = home end
		root.AssemblyLinearVelocity = context.environment.Vector3.zero
	end
	if teleport.cold and not gun and now < teleport.cold then returnHome("wait"); return end
	local coin = teleport.coin
	if coin then
		local isGun = coin == gun
		local collected = isGun and (coin.Parent == nil or options.hasGun) or not isGun and not FarmState.validCoin(context, state, coin)
		local done = false
		if collected then
			if isGun then motion.gunTarget = nil end
			if not isGun and coin:GetAttribute("Collected") then motion.got += 1 end
			if not isGun and teleport.touching then
				if now > teleport.lastAt then teleport.lastAt = now end
				teleport.lastPos = coin.Position
				local latency = now - (teleport.at or now)
				if latency > 0 and latency < 0.6 then motion.tpLat = math.clamp((motion.tpLat or 0.1) * 0.8 + latency * 0.2, 0.03, 0.3) end
			end
			done = true
		end
		if not collected then
			if teleport.touching and now - teleport.at > 0.9 then
				FarmMotion.skip(context, state, coin)
				motion.fails += 1
				if isGun then motion.gunTarget = nil end
				done = true
			end
			if gun and not isGun then done = true end
		end
		if done then teleport.coin, teleport.touching = nil, false; returnHome("home", true); return end
	end
	if options.full and not gun then returnHome("full"); return end
	if not teleport.coin then
		local target = gun or FarmMotion.teleportPick(context, state, motion, now, options.murderer, teleport.lastPos)
		if not target then returnHome("home"); return end
		teleport.coin, teleport.touching, teleport.at = target, false, now
		teleport.hide = target == gun and target.Position or FarmMotion.coinInfo(context, state, motion, target, now).hide
		motion.tries += 1
		FarmMotion.setTouch(context, state, motion, target, now)
		teleport.ctAt = now
	end
	coin = teleport.coin
	if now - (teleport.ctAt or 0) > 0.1 then
		teleport.ctAt = now
		FarmMotion.setTouch(context, state, motion, coin, now)
	end
	local isGun = coin == gun
	if not isGun and not teleport.touching and now - (teleport.rpAt or 0) > 0.2 then
		teleport.rpAt = now
		local target, score, currentScore = FarmMotion.teleportPick(context, state, motion, now, options.murderer, teleport.lastPos, coin)
		if target and target ~= coin and (not currentScore or score + 2 < currentScore) then
			coin, teleport.coin, teleport.at = target, target, now
			teleport.hide = FarmMotion.coinInfo(context, state, motion, target, now).hide
			FarmMotion.setTouch(context, state, motion, target, now)
			teleport.ctAt = now
		end
	end
	local arrival = now
	if not isGun and teleport.lastPos and (coin.Position - teleport.lastPos).Magnitude < 1000 then
		local speed = math.clamp(tonumber(context.configuration.farm.tpSpeed) or 25, 10, 30)
		arrival = math.max(teleport.lastAt, teleport.lastAt + (coin.Position - teleport.lastPos).Magnitude / speed - 0.4 * (motion.tpLat or 0.1))
	end
	if not teleport.touching and now < arrival - 0.35 then returnHome("wait"); return end
	root.CFrame = context.environment.CFrame.new(teleport.hide)
	root.AssemblyLinearVelocity = context.environment.Vector3.zero
	if teleport.touching or now >= arrival then
		if not teleport.touching then teleport.touching, teleport.at = true, now end
		teleport.touchC, teleport.touchT = coin, now
		FarmMotion.touch(context, character, coin)
		motion.phase = "tp"
		return
	end
	motion.phase = "wait"
end

function FarmMotion.ensureMover(context, root, humanoid, withoutGyro)
	local environment = context.environment
	local velocity = root:FindFirstChild("PulseFarmBV")
	if not velocity then
		velocity = environment.Instance.new("BodyVelocity")
		velocity.Name, velocity.MaxForce, velocity.P = "PulseFarmBV", environment.Vector3.new(9e9, 9e9, 9e9), 30000
		velocity.Velocity = environment.Vector3.zero
		velocity:SetAttribute("PulseMine", true)
		velocity.Parent = root
	end
	local gyro = root:FindFirstChild("PulseFarmBG")
	if withoutGyro and gyro then pcall(function() gyro:Destroy() end); gyro = nil end
	if not withoutGyro and not gyro then
		gyro = environment.Instance.new("BodyGyro")
		gyro.Name, gyro.MaxTorque, gyro.P = "PulseFarmBG", environment.Vector3.new(9e9, 9e9, 9e9), 30000
		gyro:SetAttribute("PulseMine", true)
		gyro.CFrame = environment.CFrame.lookAt(root.Position, root.Position + environment.Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z + 1e-4))
		gyro.Parent = root
	end
	if humanoid and not humanoid.PlatformStand then pcall(function() humanoid.PlatformStand = true end) end
	return velocity, gyro
end

function FarmMotion.move(context, root, velocity, gyro, destination, delta, speed)
	local direction = destination - root.Position
	local distance = direction.Magnitude
	velocity.Velocity = distance < 0.05 and context.environment.Vector3.zero or direction.Unit * math.min(speed, distance / math.max(delta, 1 / 60))
	local horizontal = context.environment.Vector3.new(direction.X, 0, direction.Z)
	if gyro and horizontal.Magnitude > 0.4 then gyro.CFrame = context.environment.CFrame.lookAt(root.Position, root.Position + horizontal.Unit) end
	return distance
end

function FarmMotion.reset(context, motion, character)
	pcall(function()
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root then
			for _, name in {"PulseFarmBV", "PulseFarmBG"} do local object = root:FindFirstChild(name); if object then object:Destroy() end end
		end
		if humanoid and humanoid.PlatformStand then
			humanoid.PlatformStand = false
			if humanoid.Health > 0 then humanoid:ChangeState(context.environment.Enum.HumanoidStateType.GettingUp) end
		end
	end)
	if motion.ctRestore then pcall(motion.ctRestore) end
	motion.phase, motion.coin, motion.hold = "idle", nil, nil
end

function FarmMotion.updatePending(context, state, motion, now)
	for coin, entry in motion.pending do
		if type(entry) ~= "table" then continue end
		if FarmState.validCoin(context, state, coin) then
			if now > entry.t then
				motion.pending[coin] = nil
				motion.gapT, motion.miss = math.max(1, motion.gapT - 0.25), (motion.miss or 0) + 1
			end
			continue
		end
		motion.pending[coin] = nil
		motion.gapT, motion.ok = math.min(6, motion.gapT + 0.08), (motion.ok or 0) + 1
	end
end

local FarmRuntime = {}

FarmRuntime.MapFarm = {}

function FarmRuntime.MapFarm.create(context)
	local environment = context.environment
	local farm = {file = "PulseHub/mm2_mapfarm.json", data = {}, dirty = false, K = 1.3, first = setmetatable({}, {__mode = "k"})}
	farm.SEED = {house2 = 20.1, hospital3 = 21.7, office3 = 23.4, mansion2 = 24.7, hotel2 = 24.8, bank2 = 25,
		policestation = 25.2, factory = 26.5, biolab = 27, manor = 27.4, barn = 29.2, researchfacility = 29.9,
		vampirescastle = 30.2, farmhouse = 30.9, spaceship = 31.9, mineshaft = 34.7, workplace = 39, milbase = 41.8}
	pcall(function()
		if type(environment.isfile) ~= "function" or not environment.isfile(farm.file) then return end
		local data = context.http:JSONDecode(environment.readfile(farm.file))
		if type(data) == "table" then farm.data = data end
	end)
	farm.alias = type(farm.data.__alias) == "table" and farm.data.__alias or {}
	farm.data.__alias = farm.alias
	if farm.alias.hotel == nil then farm.alias.hotel = "hotel2" end
	if farm.alias.vampirecastle == nil then farm.alias.vampirecastle = "vampirescastle" end
	farm.key = function(name) return (string.lower(tostring(name or "")):gsub("[^%w]", "")) end
	farm.rec = function(key)
		if type(farm.data[key]) ~= "table" then farm.data[key] = {h = 0, d = 0, nn = 0, nnN = 0} end
		return farm.data[key]
	end
	farm.merge = function(key, target)
		farm.alias[key] = target
		local source = farm.data[key]
		if type(source) == "table" then
			local result = farm.rec(target)
			for _, field in {"h", "d", "nn", "nnN"} do result[field] = (tonumber(result[field]) or 0) + (tonumber(source[field]) or 0) end
			farm.data[key] = nil
		end
		farm.dirty = true
	end
	farm.guess = function(key, exists)
		for _, suffix in {"2", "3"} do if exists(key .. suffix) then return key .. suffix end end
		local base = key:match("^(.-)%d+$")
		if base and base ~= "" and exists(base) then return base end
		return nil
	end
	farm.fix = function(exists)
		local merges = {}
		for key, record in farm.data do
			if key == "__alias" or type(record) ~= "table" or exists(key) then continue end
			local target = type(farm.alias[key]) == "string" and farm.alias[key] or farm.guess(key, exists)
			if target then table.insert(merges, {key, target}) end
		end
		for _, pair in merges do farm.merge(pair[1], pair[2]) end
	end
	farm.ckey = function(name, map)
		local key = farm.key(name)
		if type(farm.alias[key]) == "string" then return farm.alias[key] end
		local vote = rawget(environment.getgenv(), "__pulseVoteDbg")
		if not vote or type(vote.isKey) ~= "function" or vote.isKey(key) then return key end
		local guess = farm.guess(key, vote.isKey)
		if guess then farm.merge(key, guess); return guess end
		local win, first = vote.lastWin, map and farm.first[map]
		if not first or type(win) ~= "table" or type(win.k) ~= "string" or not vote.isKey(win.k) then return key end
		local time = tonumber(win.t) or 0
		if first < time - 1 or first - time >= 120 then return key end
		if farm.alias[win.k] ~= nil then return key end
		farm.merge(key, win.k)
		return win.k
	end
	farm.measured = function(key)
		local record = farm.data[key]
		return type(record) == "table" and ((tonumber(record.h) or 0) >= 12 or (tonumber(record.nnN) or 0) >= 3) or false
	end
	farm.map = function()
		for _, map in context.workspace:GetChildren() do
			if not map:IsA("Model") or not map:FindFirstChild("CoinContainer") then continue end
			if not farm.first[map] then farm.first[map] = environment.os.clock() end
			return map
		end
		return nil
	end
	farm.at = function()
		local motion = rawget(environment.getgenv(), "__pulseFarmUF")
		local teleport = motion and motion.tp
		if teleport and teleport.touchC and teleport.touchC.Parent and environment.os.clock() - (teleport.touchT or 0) < 1.5 then
			return teleport.touchC.Position
		end
		local character = context.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		return root and root.Position or nil
	end
	farm.hop = function()
		local now, map, position = environment.os.clock(), farm.map(), farm.at()
		if position and map and farm.lp and farm.lk == map.Name and now - (farm.lt or 0) < 6 then
			local distance = (position - farm.lp).Magnitude
			if distance < 400 then
				local record = farm.rec(farm.ckey(map.Name, map))
				record.h = (tonumber(record.h) or 0) + 1
				record.d = (tonumber(record.d) or 0) + distance
				if record.h > 400 then record.h, record.d = record.h / 2, record.d / 2 end
				farm.dirty = true
			end
		end
		farm.lp, farm.lt, farm.lk = position, now, map and map.Name or nil
	end
	farm.calib = function()
		local hops, nearest = 0, 0
		for _, record in farm.data do
			if type(record) ~= "table" or (tonumber(record.h) or 0) < 15 or (tonumber(record.nnN) or 0) < 3 then continue end
			hops += record.d / record.h
			nearest += record.nn / record.nnN
		end
		if hops > 0 and nearest > 0 then farm.K = math.clamp(hops / nearest, 0.8, 3) end
	end
	farm.hopOf = function(key)
		local record = farm.data[key]
		if type(record) == "table" then
			if (tonumber(record.h) or 0) >= 12 then return record.d / record.h end
			if (tonumber(record.nnN) or 0) >= 3 then return record.nn / record.nnN * farm.K end
		end
		return farm.SEED[key]
	end
	farm.save = function()
		if not farm.dirty or type(environment.writefile) ~= "function" then return end
		farm.dirty = false
		pcall(function()
			if type(environment.isfolder) == "function" and not environment.isfolder("PulseHub") and type(environment.makefolder) == "function" then
				environment.makefolder("PulseHub")
			end
			environment.writefile(farm.file, context.http:JSONEncode(farm.data))
		end)
	end
	return farm
end

function FarmRuntime.MapFarm.sample(farm)
	local map = farm.map()
	local container = map and map:FindFirstChild("CoinContainer")
	if not container then return end
	local positions = {}
	for _, coin in container:GetChildren() do
		if coin:IsA("BasePart") and coin:FindFirstChild("TouchInterest") and not coin:GetAttribute("Collected") then
			table.insert(positions, coin.Position)
		end
	end
	if #positions < 8 then return end
	local total = 0
	for index, position in positions do
		local nearest = math.huge
		for other, target in positions do
			if index ~= other then nearest = math.min(nearest, (position - target).Magnitude) end
		end
		total += math.min(nearest, 300)
	end
	local record = farm.rec(farm.ckey(map.Name, map))
	record.nn = (tonumber(record.nn) or 0) + total / #positions
	record.nnN = (tonumber(record.nnN) or 0) + 1
	if record.nnN > 200 then record.nn, record.nnN = record.nn / 2, record.nnN / 2 end
	farm.dirty = true
end

function FarmRuntime.MapFarm.install(context, active)
	local farm, environment = FarmRuntime.MapFarm.create(context), context.environment
	environment.getgenv().__pulseMapFarm = farm
	environment.task.spawn(function()
		local saved = environment.os.clock()
		while active() do
			environment.task.wait(3)
			pcall(FarmRuntime.MapFarm.sample, farm)
			if environment.os.clock() - saved > 20 then
				saved = environment.os.clock()
				pcall(farm.calib)
				farm.save()
			end
		end
	end)
	return farm
end

function FarmRuntime.zombie(context)
	local duel = rawget(context.environment.getgenv(), "__pulseDuel")
	if type(duel) == "table" and duel.on and duel.mode == "Zombie" then return duel end
	return nil
end

function FarmRuntime.zombieTarget(context, motion, root, duel)
	if not duel or duel.mine ~= "prey" or context.configuration.farm.zShoot == false then return nil end
	local best, bestDistance, current, currentDistance
	for _, player in context.players:GetPlayers() do
		if not duel.isFoe(player) then continue end
		local character = duel.alive(player)
		local target = character and character:FindFirstChild("HumanoidRootPart")
		if not target or target.Position.Y <= context.workspace.FallenPartsDestroyHeight + 30 then continue end
		local distance = (target.Position - root.Position).Magnitude
		if not bestDistance or distance < bestDistance then best, bestDistance = character, distance end
		if character == motion.zCur then current, currentDistance = character, distance end
	end
	if current and best ~= current and currentDistance < bestDistance + 8 then best = current end
	motion.zCur = best
	return best
end

function FarmRuntime.zombieFling(context, state, motion, duel, root, now)
	local environment, globals = context.environment, context.environment.getgenv()
	local fling = rawget(globals, "__pulseFlingPersist")
	if state.flinging or environment.tick() - (state.lastFling or 0) < 1 or type(fling) ~= "function" then return end
	motion.zfs = motion.zfs or {}
	local best, lowest
	for _, player in context.players:GetPlayers() do
		if not duel.isFoe(player) or now < (motion.zfs[player] or 0) then continue end
		local character = duel.alive(player)
		local target = character and character:FindFirstChild("HumanoidRootPart")
		if not target or target.Position.Y <= context.workspace.FallenPartsDestroyHeight + 30 then continue end
		local backpack = player:FindFirstChildOfClass("Backpack")
		local gun = character:FindFirstChild("Gun") or backpack and backpack:FindFirstChild("Gun")
		local score = (target.Position - root.Position).Magnitude + (gun and 0 or 100000)
		if not lowest or score < lowest then best, lowest = player, score end
	end
	if not best then return end
	state.flinging, state.lastFling = true, environment.tick()
	local antiFling = state.antiFling
	state.antiFling = false
	environment.task.spawn(function()
		local ok, result = pcall(fling, best, {time = 12, stop = function()
			local character = context.player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			return not state.enabled or not state.round or not humanoid or humanoid.Health <= 0 or not FarmRuntime.zombie(context)
				or not duel.isFoe(best) or context.configuration.farm.zFling == false
		end})
		state.antiFling, state.flinging, state.lastFling = antiFling, false, environment.tick()
		if not ok or not result then motion.zfs[best] = environment.os.clock() + 6 end
	end)
end

function FarmRuntime.killAll(context)
	local character, environment = context.player.Character, context.environment
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then return end
	local knife = character:FindFirstChild("Knife")
	if not knife then
		local backpack = context.player:FindFirstChild("Backpack")
		knife = backpack and backpack:FindFirstChild("Knife")
		if knife and knife:IsA("Tool") then knife.Parent = character end
	end
	if not knife then return end
	local handle = knife:FindFirstChild("Handle") or knife:FindFirstChildWhichIsA("BasePart")
	if not handle or not environment.firetouchinterest then return end
	for _, player in context.players:GetPlayers() do
		if player == context.player or not player.Character then continue end
		local target = player.Character
		local targetHumanoid, targetRoot = target:FindFirstChild("Humanoid"), target:FindFirstChild("HumanoidRootPart")
		if not targetHumanoid or targetHumanoid.Health <= 0 or not targetRoot then continue end
		for _, name in {"HumanoidRootPart", "UpperTorso", "Torso", "LowerTorso", "Head"} do
			local part = target:FindFirstChild(name)
			if not part then continue end
			pcall(function()
				environment.firetouchinterest(handle, part, 0)
				environment.firetouchinterest(handle, part, 1)
				environment.firetouchinterest(part, handle, 0)
				environment.firetouchinterest(part, handle, 1)
			end)
		end
		pcall(function() knife:Activate() end)
	end
end

function FarmRuntime.shoot(context, motion, target)
	local character = context.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not target or not character or not humanoid or humanoid.Health <= 0 then return false end
	if not character:FindFirstChild("Gun") then
		local backpack = context.player:FindFirstChild("Backpack")
		local gun = backpack and backpack:FindFirstChild("Gun")
		if not gun then return false end
		pcall(function() humanoid:EquipTool(gun) end)
		return true
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local gyro = root and root:FindFirstChild("PulseFarmBG")
	if gyro then pcall(function() gyro:Destroy() end) end
	local globals = context.environment.getgenv()
	local aim = rawget(globals, "__pulseAimX")
	if aim and aim.alive and type(aim.fireFor) == "function" then
		if (type(aim.ready) ~= "function" or aim.ready()) and not aim.queued
			and not (aim.pending and not aim.pending.dead and context.environment.os.clock() - (aim.pending.t or 0) < 0.5) then
			local ok, sent = pcall(aim.fireFor, target, true, false)
			if ok and sent then motion.shots, motion.shotAt = (motion.shots or 0) + 1, context.environment.os.clock() end
		end
		return true
	end
	if type(globals.__pulseShotMurder) == "function" then pcall(globals.__pulseShotMurder) end
	return true
end

function FarmRuntime.resetMotion(motion)
	FarmMotion.restoreTouch(motion)
	motion.coin, motion.hold, motion.gunTarget = nil, nil, nil
	motion.info, motion.skip, motion.pending, motion.att, motion.tp = {}, {}, {}, {}, {}
	if motion.phase ~= "idle" then motion.phase = "go" end
end

function FarmRuntime.setEnabled(context, state, motion, enabled)
	state.enabled = enabled
	-- Угловой таймер: Pulse Auto Farm (включая MapFarm) — один общий источник.
	Shared.MigratedBridge.farmTimer.set("pulse", enabled == true)
	local globals = context.environment.getgenv()
	local antiCoin = globals.__pulseAntiCoinInfo
	if enabled and globals.__pulseAntiCoin and antiCoin and type(antiCoin.set) == "function" then
		state.restoreAntiCoin = true
		pcall(antiCoin.set, false)
	end
	if not enabled and state.restoreAntiCoin then
		state.restoreAntiCoin = false
		if antiCoin and type(antiCoin.set) == "function" then pcall(antiCoin.set, true) end
	end
	if enabled then state.firstJump = true; return end
	state.active = false
	FarmMotion.reset(context, motion, context.player.Character)
end

function FarmRuntime.tick(context, state, motion, runtime, delta)
	local environment, globals = context.environment, context.environment.getgenv()
	local now, tickTime = environment.os.clock(), environment.tick()
	local character = context.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local alive = humanoid and humanoid.Health > 0
	if now - runtime.roundAt >= 0.5 then
		runtime.roundAt = now
		for _, container in FarmState.containers(context, state, now) do
			if not container.Parent or #container:GetChildren() == 0 then continue end
			if state.coinsStarted == 0 then state.coinsStarted = tickTime end
			if not state.round then state.round, state.firstJump = true, true end
			break
		end
		local ok, roles = pcall(context.roles)
		state.active = state.enabled and alive and ok and FarmState.canFarm(context, state, roles) or false
	end
	if state.enabled and state.round and alive and not state.active and motion.phase ~= "idle" then
		motion.cfLost = motion.cfLost or now
		if now - motion.cfLost < 1.5 then
			if root and humanoid then
				local velocity = FarmMotion.ensureMover(context, root, humanoid, false)
				velocity.Velocity = environment.Vector3.zero
			end
			return
		end
	end
	if not state.enabled or not state.round or not alive or state.active then motion.cfLost = nil end
	if not state.enabled or not state.round or not state.active or not alive or not root or state.flinging then
		if motion.phase ~= "idle" then FarmMotion.reset(context, motion, character) end
		return
	end
	if globals.__pulseManualFling or globals.__pulseTouchFlinging then
		if motion.phase ~= "idle" then FarmMotion.reset(context, motion, character) end
		return
	end
	FarmMotion.updatePending(context, state, motion, now)
	local ok, roles = pcall(context.roles)
	local murderer
	if ok and type(roles) == "table" then
		local _, target = AimTarget.murderer(context, roles)
		local targetRoot = target and target:FindFirstChild("HumanoidRootPart")
		murderer = targetRoot and targetRoot.Position
	end
	local full = FarmState.isFull(context, state, tickTime)
	local duel = FarmRuntime.zombie(context)
	local hasGun = SheriffRuntime.gun(context) ~= nil
	local zombieTarget = hasGun and not motion.gunTarget and FarmRuntime.zombieTarget(context, motion, root, duel) or nil
	motion.zTarget = zombieTarget
	local handled = false
	if duel and duel.mine == "hunt" then
		handled = true
		if not full then motion.zkN, motion.zkT = nil, nil end
		if full then
			local keepKilling = false
			local killPass = rawget(globals, "__pulseKillPass")
			if context.configuration.farm.zKill ~= false and type(killPass) == "function" and killPass() then
				local count = 0
				for _, player in context.players:GetPlayers() do if duel.isFoe(player) and duel.alive(player) then count += 1 end end
				if count ~= motion.zkN then motion.zkN, motion.zkT = count, now end
				keepKilling = now - (motion.zkT or 0) <= 10
			end
			if not keepKilling and context.configuration.farm.zFling ~= false then FarmRuntime.zombieFling(context, state, motion, duel, root, now) end
		end
	end
	if duel and duel.mine == "prey" and not (state.respawnOnFull and full) then
		handled = true
		if zombieTarget and zombieTarget.Parent and hasGun and now - (motion.shootT or 0) >= 0.15 then
			motion.shootT = now
			pcall(FarmRuntime.shoot, context, motion, zombieTarget)
		end
	end
	if full and not handled then
		local role = ok and type(roles) == "table" and roles[context.player.Name]
		local isMurderer = role and role.Role and tostring(role.Role):lower():find("murder") ~= nil
		if isMurderer and state.killAura then
			pcall(FarmRuntime.killAll, context)
			handled = true
		end
		if not handled and state.shootOnFull and SheriffRuntime.gun(context) and murderer then
			local _, target = AimTarget.murderer(context, roles)
			if target and now - (motion.shootT or 0) >= 0.2 then motion.shootT = now; pcall(FarmRuntime.shoot, context, motion, target) end
			handled = target ~= nil
		end
		if not handled and state.respawnOnFull and not state.forcedFull and not state.respawnPending and tickTime - (state.lastRespawn or 0) > 3 then
			state.respawnPending = true
			environment.task.delay(0.4, function()
				state.respawnPending = false
				if not FarmState.isFull(context, state, environment.tick()) or state.forcedFull then return end
				local current = context.player.Character
				local currentHumanoid = current and current:FindFirstChildOfClass("Humanoid")
				if not currentHumanoid or currentHumanoid.Health <= 0 then return end
				state.active, currentHumanoid.Health, state.lastRespawn, state.forcedFull = false, 0, environment.tick(), true
				table.clear(state.full)
			end)
		end
	end
	if now - runtime.gunAt >= 0.15 then
		runtime.gunAt = now
		local drop = state.pickGun and context.drops.findDrop() or nil
		local role = ok and type(roles) == "table" and roles[context.player.Name]
		if not drop or SheriffRuntime.gun(context) or not role or tostring(role.Role) ~= "Innocent" or role.Dead == true or role.Killed == true then
			motion.gunTarget, motion.gunSince = nil, nil
		end
		if drop and not SheriffRuntime.gun(context) and role and tostring(role.Role) == "Innocent" and role.Dead ~= true and role.Killed ~= true then
			if motion.gunSeen ~= drop then motion.gunSeen, motion.gunSince = drop, now end
			FarmMotion.touch(context, character, drop)
			if now - motion.gunSince > 0.8 and motion.gunTarget ~= drop then
				motion.gunTarget, motion.info[drop], motion.phase, motion.goT = drop, nil, "go", now
			end
		end
	end
	local gun = motion.gunTarget
	if gun and (not gun.Parent or not state.pickGun) then motion.gunTarget, gun = nil, nil end
	local method = context.configuration.farm.method
	if method ~= "Teleport" and method ~= "Fast" then method = "Under Map" end
	local aim = zombieTarget and rawget(globals, "__pulseAimX")
	local zombieReady = zombieTarget and type(aim) == "table" and aim.alive and type(aim.ready) == "function" and aim.ready() and now >= (motion.zSkip or 0)
	if zombieReady then
		motion.zSince = motion.zSince or now
		if now - motion.zSince > 3 then motion.zSkip, motion.zSince, zombieReady = now + 2, nil, false end
	end
	if not zombieReady and motion.zSince then
		motion.zSince = nil
		if motion.phase == "zshoot" then motion.phase, motion.goT = "go", now end
	end
	local zombieShooting = zombieReady and method == "Under Map"
	local shooting = full and not gun and state.shootOnFull and hasGun and murderer ~= nil
	local velocity, gyro = FarmMotion.ensureMover(context, root, humanoid, shooting)
	if zombieShooting and gyro then pcall(function() gyro:Destroy() end); gyro = nil end
	if method ~= motion.lastMethod then
		motion.lastMethod, motion.coin, motion.hold, motion.dwellFrom = method, nil, nil, nil
		FarmMotion.restoreTouch(motion)
		motion.tp = {}
	end
	if method == "Teleport" and shooting then
		if (root.Position - murderer).Magnitude > 120 then
			local near = murderer + environment.Vector3.new(14, 0, 0)
			local floor = FarmMotion.floor(context, state, motion, near, 6, 40, now)
			if floor then
				root.CFrame = environment.CFrame.new(environment.Vector3.new(near.X, floor - 3.8, near.Z))
				root.AssemblyLinearVelocity, motion.spot = environment.Vector3.zero, nil
			end
		end
		motion.phase, motion.coin, motion.tp.coin = "full", nil, nil
		FarmMotion.move(context, root, velocity, gyro, FarmMotion.shootSpot(context, state, motion, root, now), delta,
			math.clamp(tonumber(context.configuration.farm.speed) or 21, 8, 30))
		return
	end
	if full and not gun and method ~= "Teleport" then
		motion.phase, motion.coin = "full", nil
		if shooting or zombieTarget then
			FarmMotion.move(context, root, velocity, gyro, FarmMotion.shootSpot(context, state, motion, root, now), delta,
				math.clamp(tonumber(context.configuration.farm.speed) or 21, 8, 30))
			return
		end
		if not motion.hold or (motion.hold - root.Position).Magnitude > 60 then motion.hold = FarmMotion.hideAt(context, state, motion, root, now) end
		FarmMotion.move(context, root, velocity, gyro, motion.hold, delta, math.clamp(tonumber(context.configuration.farm.speed) or 21, 8, 30))
		return
	end
	if zombieShooting then
		motion.phase = "zshoot"
		FarmMotion.move(context, root, velocity, gyro, FarmMotion.shootSpot(context, state, motion, root, now), delta,
			math.clamp(tonumber(context.configuration.farm.speed) or 21, 8, 30))
		return
	end
	motion.hold, motion.spot = nil, nil
	local options = {time = now, tickTime = tickTime, root = root, velocity = velocity, gyro = gyro, character = character,
		delta = delta, gun = gun, murderer = murderer, full = full, hasGun = SheriffRuntime.gun(context) ~= nil}
	if method == "Teleport" then state.firstJump = false; FarmMotion.teleport(context, state, motion, options); return end
	if method == "Fast" then FarmMotion.fast(context, state, motion, options); return end
	FarmMotion.underMap(context, state, motion, options)
end

function FarmRuntime.install(context)
	local environment, globals = context.environment, context.environment.getgenv()
	globals.PULSE_FARM_MM2_VERSION = (globals.PULSE_FARM_MM2_VERSION or 0) + 1
	local generation = globals.PULSE_FARM_MM2_VERSION
	globals.PULSE_FARM_MM2_HEARTBEAT = true
	local state, motion = FarmState.create(context), FarmMotion.create()
	motion.ctRestore = function() FarmMotion.restoreTouch(motion) end
	globals.__pulseFarmUF = motion
	local api = {}
	api.setEnabled = function(value) FarmRuntime.setEnabled(context, state, motion, value) end
	api.getEnabled = function() return state.enabled end
	local setters = {Respawn = "respawnOnFull", AntiFling = "antiFling", Avoid = "avoidMurder", AutoFling = "autoFling",
		KillAura = "killAura", PickGun = "pickGun", ShootFull = "shootOnFull"}
	for name, key in setters do
		api["set" .. name] = function(value) state[key] = value; FarmState.save(context, state) end
		api["get" .. name] = function() return state[key] end
	end
	api.getSession = function() return state.session end
	api.getTotal = function() return state.total end
	api.getRate = function() return state.rate end
	api.getStatus = function()
		if not state.round then return "waiting" end
		if not state.active then return "spectating" end
		return FarmState.isFull(context, state, environment.tick()) and "full" or "farming"
	end
	globals.__pulseFarmAPI = api
	local function active() return globals.PULSE_FARM_MM2_HEARTBEAT and globals.PULSE_FARM_MM2_VERSION == generation and context.isAlive() end
	local mapFarm = FarmRuntime.MapFarm.install(context, active)
	local runtime = {roundAt = 0, gunAt = 0}
	context.connect(context.runService.Heartbeat, function(delta)
		if not active() then return end
		local ok, message = pcall(FarmRuntime.tick, context, state, motion, runtime, delta)
		if not ok then motion.err = tostring(message); FarmMotion.reset(context, motion, context.player.Character) end
	end)
	context.connect(context.runService.Stepped, function()
		if not active() or motion.phase == "idle" then return end
		local character = context.player.Character
		if not character then return end
		local parts
		if type(globals.__pulseNoclipParts) == "function" then
			local ok, result = pcall(globals.__pulseNoclipParts, character)
			if ok and type(result) == "table" then parts = result end
		end
		if not parts then
			parts = {}
			for _, part in character:GetDescendants() do if part:IsA("BasePart") then table.insert(parts, part) end end
		end
		for _, part in parts do if part.Parent and part.CanCollide then part.CanCollide = false end end
	end)
	environment.task.spawn(function()
		local remotes = context.storage:WaitForChild("Remotes", 20)
		local gameplay = remotes and remotes:WaitForChild("Gameplay", 20)
		if not gameplay or not active() then return end
		local function listen(name, callback)
			local remote = gameplay:FindFirstChild(name)
			if remote then context.connect(remote.OnClientEvent, callback) end
		end
		listen("RoundStart", function()
			FarmState.roundStart(state, environment.tick(), false)
			state.firstJump = true
			FarmRuntime.resetMotion(motion)
		end)
		listen("CoinsStarted", function()
			FarmState.roundStart(state, environment.tick(), true)
			state.firstJump = true
			FarmRuntime.resetMotion(motion)
		end)
		listen("RoundEndFade", function() FarmState.roundEnd(state) end)
		listen("CoinCollected", function(kind, count, maximum)
			if state.enabled then pcall(mapFarm.hop) end
			motion.evAt = environment.os.clock()
			local character = context.player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			motion.evPos = motion.tp.touchC and motion.tp.touchC.Parent and motion.evAt - (motion.tp.touchT or 0) < 1.5
				and motion.tp.touchC.Position or root and root.Position or nil
			FarmState.coinCollected(state, environment.tick(), kind, count, maximum)
		end)
	end)
	environment.task.spawn(function()
		local history, elapsed, last = {}, 0, environment.tick()
		while active() do
			local now = environment.tick()
			if state.enabled then
				elapsed += math.min(now - last, 10)
				table.insert(history, {elapsed, state.session})
				while #history > 2 and elapsed - history[1][1] > 3600 do table.remove(history, 1) end
				local interval = history[#history][1] - history[1][1]
				if interval >= 30 then state.rate = math.max(0, math.floor((history[#history][2] - history[1][2]) / interval * 60 + 0.5)) end
			end
			environment.task.wait(2)
			last = now
		end
	end)
	environment.task.spawn(function()
		while active() do
			environment.task.wait(5)
			if state.dirty then state.dirty = false; FarmState.save(context, state) end
		end
	end)
	local function stop()
		FarmRuntime.setEnabled(context, state, motion, false)
		if globals.PULSE_FARM_MM2_VERSION == generation then globals.PULSE_FARM_MM2_HEARTBEAT = false end
	end
	return state, motion, api, stop
end

FarmRuntime.Webhook = {}
FarmRuntime.Webhook.icons = {coin = "", candy = "", mm2 = ""}
FarmRuntime.Webhook.prestiges = {[0] = "", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"}
FarmRuntime.Webhook.statuses = {waiting = "Waiting", farming = "Farming", spectating = "Spectating", full = "Full bag"}

function FarmRuntime.Webhook.valid(url)
	return type(url) == "string" and (url:match("^https?://[%w%.%-]*discord%.com/api/webhooks/%d+/[%w%-_]+") ~= nil
		or url:match("^https?://[%w%.%-]*discordapp%.com/api/webhooks/%d+/[%w%-_]+") ~= nil)
end

function FarmRuntime.Webhook.number(value)
	local number = math.floor(tonumber(value) or 0)
	local text = tostring(math.abs(number)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if text:sub(1, 1) == "," then text = text:sub(2) end
	return (number < 0 and "-" or "") .. text
end

function FarmRuntime.Webhook.duration(value)
	local seconds = math.max(0, math.floor(value))
	local hours, minutes = math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)
	if hours > 0 then return string.format("%dh %02dm", hours, minutes) end
	return string.format("%dm %02ds", minutes, seconds % 60)
end

function FarmRuntime.Webhook.load(context)
	local environment = context.environment
	local settings = {url = "", on = false, every = 10}
	pcall(function()
		if not environment.isfile or not environment.isfile("PulseHub/mm2_webhook.json") then return end
		local data = context.http:JSONDecode(environment.readfile("PulseHub/mm2_webhook.json"))
		if type(data) ~= "table" then return end

		if type(data.url) == "string" then settings.url = data.url end
		settings.on = data.on == true
		settings.every = math.clamp(tonumber(data.every) or 10, 1, 60)
	end)
	return settings
end

function FarmRuntime.Webhook.save(state)
	local environment = state.context.environment
	pcall(function()
		if environment.isfolder and environment.makefolder and not environment.isfolder("PulseHub") then environment.makefolder("PulseHub") end
		environment.writefile("PulseHub/mm2_webhook.json", state.context.http:JSONEncode(state.cfg))
	end)
end

function FarmRuntime.Webhook.getIcons(state)
	if state.icons then return state.icons end

	local context, environment = state.context, state.context.environment
	state.icons = FarmRuntime.Webhook.icons
	pcall(function()
		local response = context.http:JSONDecode(environment.game:HttpGet("https://thumbnails.roblox.com/v1/assets?assetIds=3150319038,121588790682191&returnPolicy=PlaceHolder&size=250x250&format=Png&isCircular=false"))
		local icons = table.clone(FarmRuntime.Webhook.icons)
		for _, item in response.data or {} do
			if item.state ~= "Completed" or type(item.imageUrl) ~= "string" then continue end
			if item.targetId == 3150319038 then icons.coin = item.imageUrl end
			if item.targetId == 121588790682191 then icons.candy = item.imageUrl end
		end

		response = context.http:JSONDecode(environment.game:HttpGet("https://thumbnails.roblox.com/v1/places/gameicons?placeIds=142823291&returnPolicy=PlaceHolder&size=256x256&format=Png&isCircular=false"))
		local item = response.data and response.data[1]
		if item and item.state == "Completed" and type(item.imageUrl) == "string" then icons.mm2 = item.imageUrl end
		state.icons = icons
	end)
	return state.icons
end

function FarmRuntime.Webhook.profile(state)
	local context, environment = state.context, state.context.environment
	local result = {}
	pcall(function()
		local modules = context.storage:FindFirstChild("Modules")
		local profile = environment.require(modules:FindFirstChild("ProfileData"))
		local levels = environment.require(modules:FindFirstChild("LevelModule"))
		local materials = profile.Materials and profile.Materials.Owned or {}
		result.coins = tonumber(materials.Coins)

		local latest, candy
		for name, value in materials do
			local year = type(name) == "string" and tonumber(name:match("^Candies(%d+)$"))
			if year and tonumber(value) and (not latest or year > latest) then latest, candy = year, name end
		end
		if candy then result.candies = tonumber(materials[candy]) end
		result.level = tonumber(levels.GetLevel(profile.NewXP))
		result.prestige = tonumber(profile.Prestige) or 0
	end)
	return result
end

function FarmRuntime.Webhook.embed(state, kind, reason)
	local context, environment = state.context, state.context.environment
	local api = environment.getgenv().__pulseFarmAPI
	local icons = FarmRuntime.Webhook.getIcons(state)
	local session = api and api.getSession and api.getSession() or 0
	local rate = api and api.getRate and api.getRate() or 0
	local total = api and api.getTotal and api.getTotal() or 0
	local status = api and api.getStatus and api.getStatus() or "waiting"
	local profile = FarmRuntime.Webhook.profile(state)
	local number = FarmRuntime.Webhook.number
	local fields = {
		{name = "Session", value = "**+" .. number(session) .. "**", inline = true},
		{name = "Per hour", value = "~" .. number(rate * 60), inline = true},
		{name = "Since last report", value = "+" .. number(math.max(session - (state.lastSess or 0), 0)), inline = true},
	}
	if profile.candies ~= nil then table.insert(fields, {name = "Candies", value = number(profile.candies), inline = true}) end
	if profile.coins then table.insert(fields, {name = "Coins", value = number(profile.coins), inline = true}) end
	table.insert(fields, {name = "All-time farmed", value = number(total), inline = true})
	if profile.level then
		local prestige = FarmRuntime.Webhook.prestiges[profile.prestige or 0] or tostring(profile.prestige)
		table.insert(fields, {name = "Level", value = tostring(profile.level) .. (prestige ~= "" and " В· " .. prestige or ""), inline = true})
	end
	table.insert(fields, {name = "Status", value = FarmRuntime.Webhook.statuses[status] or tostring(status), inline = true})
	table.insert(fields, {name = "Runtime", value = FarmRuntime.Webhook.duration(environment.os.clock() - state.startAt), inline = true})

	local title = kind == "test" and "Webhook Connected" or "Auto Farm Report"
	local color = profile.candies ~= nil and 16753920 or 16104778
	local description = string.format("**Player** `%s`\n**Server** `%s`", context.player.Name, tostring(environment.game.JobId):sub(1, 8))
	local embed = {title = title, description = description, color = color, fields = fields,
		footer = {text = "pulsehub.gg"}, timestamp = environment.DateTime.now():ToIsoDate()}
	if type(icons.mm2) == "string" and icons.mm2 ~= "" then
		embed.author = {name = "Murder Mystery 2 | Pulse Hub", icon_url = icons.mm2}
	else
		embed.author = {name = "Murder Mystery 2 | Pulse Hub"}
	end
	local thumbnail = profile.candies ~= nil and icons.candy or icons.coin
	if type(thumbnail) == "string" and thumbnail ~= "" then embed.thumbnail = {url = thumbnail} end
	if type(icons.coin) == "string" and icons.coin ~= "" then embed.footer.icon_url = icons.coin end
	return embed
end

function FarmRuntime.Webhook.post(state, payload)
	if not Shared.ExecutorCompat.hasHttp() then return false, "no http" end

	local body = state.context.http:JSONEncode(payload)
	local ok, status = Shared.ExecutorCompat.httpRequest({Url = state.cfg.url, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = body})
	if not ok then return false, tostring(status) end
	return true, status
end

function FarmRuntime.Webhook.send(state, kind, reason)
	if not FarmRuntime.Webhook.valid(state.cfg.url) then return false, "url" end

	local embed = FarmRuntime.Webhook.embed(state, kind, reason)
	local payload = {username = "Pulse Hub", embeds = {embed}}
	local avatar = (state.icons or FarmRuntime.Webhook.icons).mm2
	if type(avatar) == "string" and avatar ~= "" then payload.avatar_url = avatar end
	local success, code = FarmRuntime.Webhook.post(state, payload)
	if success then
		state.sent += 1
		local api = state.context.environment.getgenv().__pulseFarmAPI
		state.lastSess = api and api.getSession and api.getSession() or state.lastSess
	end
	state.lastCode = code
	return success, code
end

function FarmRuntime.Webhook.step(state)
	if not state.cfg.on or not FarmRuntime.Webhook.valid(state.cfg.url) then return end

	local environment = state.context.environment
	local api = environment.getgenv().__pulseFarmAPI
	local now = environment.os.clock()
	if not (api and api.getEnabled and api.getEnabled()) then state.lastSent = now; return end
	if now - state.lastSent < state.cfg.every * 60 then return end

	state.lastSent = now
	FarmRuntime.Webhook.send(state, "report")
end

function FarmRuntime.Webhook.controls(state, requestedSection)
	local context, settings = state.context, state.cfg
	local section, translation, environment = requestedSection or context.section, context.translation, context.environment
	section:Sub("Webhook")
	section:Header("Webhook")
	pcall(function()
		local native = section:LastSection()
		if not native or not native.Input then return end
		native:Input({Text = translation.tr("Webhook URL"), Placeholder = "https://discord.com/api/webhooks/...", Default = settings.url, Live = true, Callback = function(value)
			settings.url = tostring(value or ""):gsub("^%s+", ""):gsub("%s+$", "")
			FarmRuntime.Webhook.save(state)
		end})
	end)
	section:Toggle({Text = "Send Farm Stats", Default = settings.on, NoSave = true, Callback = function(value)
		settings.on = value == true
		if settings.on then state.lastSent = environment.os.clock() end
		FarmRuntime.Webhook.save(state)
	end})
	section:Slider({Text = "Every", Min = 1, Max = 60, Default = settings.every, Decimals = 0, Suffix = " min", NoSave = true, Callback = function(value)
		settings.every = math.clamp(tonumber(value) or 10, 1, 60)
		FarmRuntime.Webhook.save(state)
	end})
	section:Button({Text = "Send Test", Callback = function()
		environment.task.spawn(function()
			if not FarmRuntime.Webhook.valid(settings.url) then
				pcall(function() context.window:Notify({Title = translation.tr("Invalid webhook URL"), Kind = "error", Duration = 3}) end)
				return
			end
			local ok, code = FarmRuntime.Webhook.send(state, "test")
			pcall(function() context.window:Notify({Title = translation.tr(ok and "Sent" or "Send failed"), Text = ok and "" or tostring(code),
				Kind = ok and "success" or "error", Duration = 3}) end)
		end)
	end})
end

function FarmRuntime.Webhook.install(context)
	local environment = context.environment
	local now = environment.os.clock()
	local state = {context = context, cfg = FarmRuntime.Webhook.load(context), lastSent = now, lastSess = 0, startAt = now, sent = 0}
	state.send = function(kind, reason) return FarmRuntime.Webhook.send(state, kind, reason) end
	environment.getgenv().__pulseFarmWebhook = state
	environment.getgenv().__pulseFarmWebhookUI = function(section) FarmRuntime.Webhook.controls(state, section) end
	environment.task.spawn(function() FarmRuntime.Webhook.getIcons(state) end)
	environment.task.spawn(function()
		while not state.closed and context.isAlive() do
			environment.task.wait(5)
			pcall(FarmRuntime.Webhook.step, state)
		end
	end)
	FarmRuntime.Webhook.controls(state)
	return state, function() state.closed = true end
end

function FarmRuntime.controls(context, api)
	local section, settings, environment = context.section, context.configuration.farm, context.environment
	section:Header("Stats")
	local grid = section:Grid({Columns = 2, Height = 66, MinWidth = 150})
	local cards = {}
	for _, options in {{"Session", "Accent", "timer"}, {"Coins / day", "Warning", "coins"},
		{"Total", "Info", "wallet"}, {"Status", "Success", "activity"}} do
		pcall(function() cards[options[1]] = grid:Card({Name = options[1], Value = "-", Tone = options[2], Icon = options[3]}) end)
	end
	section:Header("Farm")
	section:Dropdown({Text = "Farm Method", Options = {{code = "Under Map", label = "Under Map"},
		{code = "Teleport", label = "Teleport"}, {code = "Fast", label = "Fast"}}, Default = settings.method or "Under Map",
		Callback = function(value) if value == "Under Map" or value == "Teleport" or value == "Fast" then settings.method = value end end})
	for _, option in {{"Farm Speed", "speed", 8, 30, 21}, {"Teleport Speed", "tpSpeed", 10, 30, 25}, {"Fast Speed", "fastSpeed", 8, 30, 24}} do
		section:Slider({Text = option[1], Min = option[3], Max = option[4], Decimals = 0,
			Default = math.clamp(tonumber(settings[option[2]]) or option[5], option[3], option[4]),
			Callback = function(value) settings[option[2]] = value end})
	end
	section:Toggle({Text = "Auto Farm", Default = false, Callback = api.setEnabled})
	for _, option in {{"Pick Up Gun", "PickGun", true}, {"Shoot Murderer on full bag", "ShootFull", true},
		{"Auto-Respawn on full bag", "Respawn", false}, {"Avoid Murderer", "Avoid", false},
		{"Kill all on full bag (murder role)", "KillAura", false}} do
		section:Toggle({Text = option[1], Default = option[3], Callback = api["set" .. option[2]]})
	end
	for _, option in {{"Zombies: shoot as Survivor", "zShoot"}, {"Zombies: Kill All as Zombie", "zKill"},
		{"Zombies: fling gun holders after reset", "zFling"}} do
		section:Toggle({Text = option[1], Default = settings[option[2]] ~= false, Callback = function(value) settings[option[2]] = not not value end})
	end
	local function format(value)
		value = math.floor(value)
		if value >= 1000000 then return string.format("%.1fm", value / 1000000) end
		if value >= 1000 then return string.format("%.1fk", value / 1000) end
		return tostring(value)
	end
	environment.task.spawn(function()
		local labels = {waiting = "Waiting", farming = "Farming", spectating = "Spectating", full = "Full bag"}
		while context.isAlive() do
			environment.task.wait(0.4)
			pcall(function()
				local values = {Session = format(api.getSession()), ["Coins / day"] = format(api.getRate() * 1440),
					Total = format(api.getTotal()), Status = context.translation.tr(labels[api.getStatus()] or api.getStatus())}
				for name, card in cards do if card then card:Set(values[name]) end end
			end)
		end
	end)
end

local RoleFarm = {}

function RoleFarm.hold(context, state, value)
	value = not not value
	if value then state.acted = true end
	if state.holding == value then return end
	state.holding = value
	context.environment.getgenv().__pulseRoleFarmHold = value or nil
end

function RoleFarm.mine(context)
	local ok, roles = pcall(context.roles)
	if not ok or type(roles) ~= "table" then return nil, {} end
	local role = roles[context.player.Name]
	if type(role) ~= "table" or not role.Role or role.Dead == true or role.Killed == true then return nil, roles end
	return tostring(role.Role), roles
end

function RoleFarm.who(context, roles, roleName)
	for name, role in roles do
		if type(role) ~= "table" or not role.Role or role.Dead == true or role.Killed == true
			or not tostring(role.Role):lower():find(roleName) then continue end
		local player = context.players:FindFirstChild(name)
		local character = player and player ~= context.player and player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then return player, character end
	end
	return nil, nil
end

function RoleFarm.lobby(context)
	local lobby = context.workspace:FindFirstChild("RegularLobby") or context.workspace:FindFirstChild("Lobby")
	if not lobby then return nil end
	local spawns = lobby:FindFirstChild("Spawns")
	local spawn = spawns and spawns:FindFirstChildWhichIsA("BasePart") or lobby:FindFirstChildWhichIsA("SpawnLocation", true)
	return spawn and spawn.CFrame + context.environment.Vector3.new(0, 4, 0) or nil
end

function RoleFarm.toLobby(context, state)
	local character = context.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local destination = RoleFarm.lobby(context)
	if not root or not destination then return false end
	if (root.Position - destination.Position).Magnitude < 300 then return true end
	pcall(function()
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = context.environment.Vector3.zero, context.environment.Vector3.zero
		root.CFrame = destination
	end)
	state.lastTp = context.environment.os.clock()
	return true
end

function RoleFarm.gun(context)
	local character = context.player.Character
	local gun = character and character:FindFirstChild("Gun")
	if gun then return gun, true end
	local backpack = context.player:FindFirstChildOfClass("Backpack")
	return backpack and backpack:FindFirstChild("Gun"), false
end

function RoleFarm.shoot(context, state, roles)
	local _, target = RoleFarm.who(context, roles, "murder")
	if not target then return false end
	local gun, equipped = RoleFarm.gun(context)
	if not gun then return false end
	if not equipped then
		local character = context.player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then pcall(function() humanoid:EquipTool(gun) end) end
		return true
	end
	state.target = target.Name
	local globals = context.environment.getgenv()
	local aim = rawget(globals, "__pulseAimX")
	if type(aim) == "table" and aim.alive and type(aim.fireFor) == "function" then
		pcall(aim.fireFor, target, false, false)
		return true
	end
	if type(globals.__pulseShotMurder) == "function" then pcall(globals.__pulseShotMurder) end
	return true
end

function RoleFarm.stabAll(context, roles)
	local environment, character = context.environment, context.player.Character
	local knife = character and character:FindFirstChild("Knife")
	if not knife then
		local backpack = context.player:FindFirstChildOfClass("Backpack")
		local stored = backpack and backpack:FindFirstChild("Knife")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if stored and stored:IsA("Tool") and humanoid then pcall(function() humanoid:EquipTool(stored) end) end
		knife = character and character:FindFirstChild("Knife")
	end
	if not knife or not environment.firetouchinterest then return 0 end
	local handle = knife:FindFirstChild("Handle") or knife:FindFirstChildWhichIsA("BasePart")
	if not handle then return 0 end
	local count = 0
	for _, player in context.players:GetPlayers() do
		local role = player ~= context.player and roles[player.Name]
		if type(role) ~= "table" or role.Dead == true or role.Killed == true then continue end
		local target = player.Character
		local humanoid = target and target:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then continue end
		count += 1
		for _, name in {"HumanoidRootPart", "UpperTorso", "Torso", "LowerTorso", "Head"} do
			local part = target:FindFirstChild(name)
			if not part then continue end
			pcall(function()
				environment.firetouchinterest(handle, part, 0)
				environment.firetouchinterest(handle, part, 1)
				environment.firetouchinterest(part, handle, 0)
				environment.firetouchinterest(part, handle, 1)
			end)
		end
	end
	if count > 0 then pcall(function() knife:Activate() end) end
	return count
end

function RoleFarm.touch(context, drop)
	local character, environment = context.player.Character, context.environment
	if not character or not drop or not environment.firetouchinterest then return end
	for _, part in character:GetChildren() do
		if not part:IsA("BasePart") then continue end
		pcall(function() environment.firetouchinterest(part, drop, 0); environment.firetouchinterest(part, drop, 1) end)
	end
end

function RoleFarm.grab(context, state)
	local drop = context.drops.findDrop()
	if not drop then return false end
	local function alive()
		local character = context.player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return humanoid and humanoid.Health > 0
	end
	local started = context.environment.os.clock()
	while context.environment.os.clock() - started < 0.6 and drop.Parent and not RoleFarm.gun(context) and alive() do
		RoleFarm.touch(context, drop)
		context.runService.Heartbeat:Wait()
	end
	if RoleFarm.gun(context) then return true end
	if not drop.Parent then return false end
	local character = context.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	started = context.environment.os.clock()
	while context.environment.os.clock() - started < 1.2 and drop.Parent and not RoleFarm.gun(context) and alive() do
		pcall(function()
			root.AssemblyLinearVelocity = context.environment.Vector3.zero
			root.CFrame = context.environment.CFrame.new(drop.Position + context.environment.Vector3.new(0, 2.5, 0))
		end)
		RoleFarm.touch(context, drop)
		context.runService.Heartbeat:Wait()
	end
	local picked = RoleFarm.gun(context) ~= nil
	RoleFarm.toLobby(context, state)
	return picked
end

function RoleFarm.count(context, state, roles)
	for name, role in roles do
		if name == context.player.Name or type(role) ~= "table" then continue end
		if role.Dead ~= true and role.Killed ~= true then state.seen[name] = true; continue end
		if not state.seen[name] then continue end
		state.seen[name] = nil
		if state.state == "Killing" or state.state == "Shooting" and state.target == name then state.kills += 1 end
	end
end

function RoleFarm.expInnocent(context, state, roles)
	if RoleFarm.gun(context) then
		RoleFarm.toLobby(context, state)
		state.state = "Shooting"
		RoleFarm.shoot(context, state, roles)
		return
	end
	local _, sheriff = RoleFarm.who(context, roles, "sheriff")
	if not sheriff then _, sheriff = RoleFarm.who(context, roles, "hero") end
	local now = context.environment.os.clock()
	if sheriff and now >= state.flingWait and (state.flung[sheriff] or 0) < 4 then
		state.flung[sheriff] = (state.flung[sheriff] or 0) + 1
		state.state = "Flinging"
		local fling = rawget(context.environment.getgenv(), "__pulseFlingDown")
		local ok, result = false, nil
		if type(fling) == "function" then ok, result = pcall(fling, sheriff, 0.8, {home = RoleFarm.lobby(context)}) end
		state.flingWait = context.environment.os.clock() + (ok and result == true and 2.5 or 0.5)
		RoleFarm.toLobby(context, state)
		return
	end
	if context.drops.findDrop() then state.state = "Picking Gun"; RoleFarm.grab(context, state); return end
	RoleFarm.toLobby(context, state)
	state.state = "Surviving"
end

function RoleFarm.step(context, state)
	local enabled = state.on
	if not (enabled.inno or enabled.sheriff or enabled.murder or enabled.exp) then
		state.state, state.role = "Off", nil
		RoleFarm.hold(context, state, false)
		return
	end
	local role, roles = RoleFarm.mine(context)
	state.role = role
	local character = context.player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not role or not humanoid or humanoid.Health <= 0 then
		state.state = "Waiting"
		RoleFarm.hold(context, state, false)
		if not role then table.clear(state.seen) end
		return
	end
	RoleFarm.count(context, state, roles)
	local name = role:lower()
	if name:find("murder") and (enabled.murder or enabled.exp) then
		RoleFarm.hold(context, state, true)
		state.state = "Killing"
		RoleFarm.stabAll(context, roles)
		return
	end
	if name == "sheriff" and (enabled.sheriff or enabled.exp) or name == "hero" and enabled.exp then
		RoleFarm.hold(context, state, true)
		RoleFarm.toLobby(context, state)
		state.state = "Shooting"
		RoleFarm.shoot(context, state, roles)
		return
	end
	if name == "hero" and enabled.inno then
		RoleFarm.hold(context, state, true)
		RoleFarm.toLobby(context, state)
		state.state = "Surviving"
		return
	end
	if name ~= "hero" and not name:find("murder") and name ~= "sheriff" and enabled.exp then
		RoleFarm.hold(context, state, true)
		RoleFarm.expInnocent(context, state, roles)
		return
	end
	if name ~= "hero" and not name:find("murder") and name ~= "sheriff" and enabled.inno then
		RoleFarm.hold(context, state, true)
		RoleFarm.toLobby(context, state)
		state.state = "Surviving"
		return
	end
	RoleFarm.hold(context, state, false)
	state.state = "Waiting"
end

function RoleFarm.install(context)
	local environment, globals = context.environment, context.environment.getgenv()
	local state = {on = {inno = false, sheriff = false, murder = false, exp = false}, state = "Off", role = nil,
		log = {}, drops = {}, holding = false, acted = false, wins = 0, kills = 0, seen = {},
		flung = setmetatable({}, {__mode = "k"}), flingWait = 0, lastTp = 0, conns = {}}
	state.say = function(message)
		table.insert(state.log, string.format("%s %s", environment.os.date("%H:%M:%S"), tostring(message)))
		if #state.log > 40 then table.remove(state.log, 1) end
	end
	state.mine = function() return RoleFarm.mine(context) end
	state.hold = function(value) RoleFarm.hold(context, state, value) end
	state.step = function() return RoleFarm.step(context, state) end
	state.toLobby = function() return RoleFarm.toLobby(context, state) end
	state.gun = function() return RoleFarm.gun(context) end
	state.shoot = function(roles) return RoleFarm.shoot(context, state, roles) end
	state.stabAll = function(roles) return RoleFarm.stabAll(context, roles) end
	globals.__pulseRoleFarm = state
	environment.task.spawn(function()
		while context.isAlive() do
			environment.task.wait(0.1)
			local ok, message = pcall(RoleFarm.step, context, state)
			if not ok then pcall(state.say, "ERR " .. tostring(message)); environment.task.wait(1) end
		end
		RoleFarm.hold(context, state, false)
	end)
	environment.task.spawn(function()
		local remotes = context.storage:WaitForChild("Remotes", 30)
		local gameplay = remotes and remotes:WaitForChild("Gameplay", 30)
		local victory = gameplay and gameplay:WaitForChild("VictoryScreen", 30)
		if not victory or not context.isAlive() then return end
		table.insert(state.conns, context.connect(victory.OnClientEvent, function(_, mode, winner)
			local sounds = rawget(globals, "__pulseGameSounds")
			local winners = type(sounds) == "table" and sounds.WIN and sounds.WIN[tostring(mode)]
			if state.acted and winners and winners[tostring(winner)] == true then state.wins += 1 end
			pcall(state.say, "END " .. tostring(mode) .. " " .. tostring(winner))
			state.acted = false
		end))
	end)
	local function stop()
		state.on.inno, state.on.sheriff, state.on.murder, state.on.exp = false, false, false, false
		for _, key in ipairs({ "inno", "sheriff", "murder", "exp" }) do
			Shared.MigratedBridge.farmTimer.set("role_" .. key, false)
		end
		RoleFarm.hold(context, state, false)
		for _, connection in state.conns do pcall(function() connection:Disconnect() end) end
		globals.__pulseRoleFarmUI = nil
	end
	return state, stop
end

function RoleFarm.controls(context, state)
	local section, environment = context.section, context.environment
	section:Sub("Role")
	section:Header("Stats")
	local grid, cards = section:Grid({Columns = 2, Height = 66, MinWidth = 150}), {}
	for _, options in {{"Role", "Accent", "user-round"}, {"Status", "Success", "activity"},
		{"Wins", "Warning", "trophy"}, {"Kills", "Info", "swords"}, {"Level", "Accent", "chart-no-axes-column"},
		{"Prestige", "Warning", "crown"}} do
		pcall(function() cards[options[1]] = grid:Card({Name = options[1], Value = "-", Tone = options[2], Icon = options[3]}) end)
	end
	section:Header("Role Farm")
	for _, option in {{"Innocent Win Farm", "inno"}, {"Sheriff Win Farm", "sheriff"},
		{"Murderer Kill Farm", "murder"}, {"EXP Farm", "exp"}} do
		section:Toggle({Text = option[1], Default = false, Callback = function(value)
			state.on[option[2]] = value
			Shared.MigratedBridge.farmTimer.set("role_" .. option[2], value == true)
		end})
	end
	local prestige = {on = false, last = 0, done = 0}
	state.prestige = prestige
	section:Toggle({Text = "Auto Prestige", Default = false, Callback = function(value) prestige.on = not not value end})
	local numerals = {[0] = "0", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"}
	local function level()
		if prestige.pd == nil then
			prestige.pd = false
			pcall(function()
				local modules = context.storage:WaitForChild("Modules", 5)
				prestige.lm = environment.require(modules:WaitForChild("LevelModule", 5))
				prestige.pd = environment.require(modules:WaitForChild("ProfileData", 5))
			end)
		end
		if not prestige.pd or not prestige.lm then return nil, nil end
		local ok, value = pcall(prestige.lm.GetLevel, prestige.pd.NewXP)
		return ok and tonumber(value) or nil, tonumber(prestige.pd.Prestige) or 0
	end
	environment.task.spawn(function()
		while context.isAlive() do
			environment.task.wait(2)
			pcall(function()
				local current, rank = level()
				if not current then return end
				prestige.level, prestige.pres = current, rank
				if not prestige.on or current < 100 or rank >= 10 or environment.os.clock() - prestige.last <= 15 then return end
				local remotes = context.storage:FindFirstChild("Remotes")
				local inventory = remotes and remotes:FindFirstChild("Inventory")
				local remote = inventory and inventory:FindFirstChild("Prestige")
				if not remote or not remote:IsA("RemoteEvent") then return end
				prestige.last = environment.os.clock()
				remote:FireServer()
				prestige.done += 1
			end)
		end
	end)
	environment.task.spawn(function()
		while context.isAlive() do
			environment.task.wait(0.4)
			pcall(function()
				local values = {Role = state.role and context.translation.tr(state.role) or "-", Status = context.translation.tr(state.state),
					Wins = state.wins, Kills = state.kills, Level = prestige.level or "-",
					Prestige = prestige.pres and (numerals[prestige.pres] or tostring(prestige.pres)) or "-"}
				for name, card in cards do if card then card:Set(tostring(values[name])) end end
			end)
		end
	end)
end

local BoxFarm = {}
local BOX_CURRENCIES = {"HalloweenKey2026", "Key", "Candies2026", "Coins"}
local BOX_LABELS = {Candies2026 = "Candies", HalloweenKey2026 = "Halloween Key", Coins = "Coins", Key = "Key", Gems = "Gems"}

function BoxFarm.data(context, state)
	if not state.database then
		pcall(function()
			local database = context.storage:FindFirstChild("Database")
			state.database = context.environment.require(database:FindFirstChild("Sync"))
		end)
	end
	if not state.profile then
		pcall(function()
			local modules = context.storage:FindFirstChild("Modules")
			state.profile = context.environment.require(modules:FindFirstChild("ProfileData"))
		end)
	end
	return state.database, state.profile
end

function BoxFarm.catalog(context, state)
	local database = BoxFarm.data(context, state)
	local boxes = {}
	if not database then return boxes end
	for id, item in database.NewShop or {} do
		if type(item) ~= "table" or item.Type ~= "MysteryBox" or type(item.Price) ~= "table" or item.Price.Robux ~= nil or next(item.Price) == nil then continue end
		local description = database.MysteryBox and database.MysteryBox[id]
		table.insert(boxes, {id = id, name = tostring(description and (description.ItemName or description.Name) or id),
			price = item.Price, order = tonumber(item.LayoutOrder) or 999})
	end
	if #boxes == 0 then
		for id, item in database.Shop and database.Shop.Weapons or {} do
			local description = database.MysteryBox and database.MysteryBox[id]
			if not description or type(item) ~= "table" or type(item.Price) ~= "table" or item.Price.Robux ~= nil then continue end
			table.insert(boxes, {id = id, name = tostring(description.ItemName or description.Name or id), price = item.Price, order = 999})
		end
	end
	table.sort(boxes, function(first, second)
		if first.order ~= second.order then return first.order < second.order end
		return first.name < second.name
	end)
	return boxes
end

function BoxFarm.balance(context, state, currency)
	local _, profile = BoxFarm.data(context, state)
	if not profile then return 0 end
	local value
	pcall(function() value = profile[currency] end)
	if type(value) ~= "number" then pcall(function() value = profile.Materials.Owned[currency] end) end
	if type(value) ~= "number" then pcall(function() value = profile.Weapons.Owned[currency] end) end
	return tonumber(value) or 0
end

function BoxFarm.currency(context, state, box)
	if not box then return nil end
	local selected = context.configuration.boxes.cur
	if selected ~= "Auto" then
		local price = box.price[selected]
		if price and BoxFarm.balance(context, state, selected) >= price then return selected, price end
		return nil, price, selected
	end
	local first
	for _, currency in BOX_CURRENCIES do
		local price = box.price[currency]
		if not price then continue end
		first = first or currency
		if BoxFarm.balance(context, state, currency) >= price then return currency, price end
	end
	return nil, nil, first
end

function BoxFarm.find(context, state, id)
	for _, box in BoxFarm.catalog(context, state) do if box.id == id then return box end end
	return nil
end

function BoxFarm.open(context, state)
	local settings = context.configuration.boxes
	local box = BoxFarm.find(context, state, settings.id)
	if not box then state.state = "Off"; return false end
	local currency = BoxFarm.currency(context, state, box)
	if not currency then state.state = "Not enough"; return false end
	state.state = "Opening"
	local remotes = context.storage:FindFirstChild("Remotes")
	local shop = remotes and remotes:FindFirstChild("Shop")
	local open = shop and shop:FindFirstChild("OpenCrate")
	if not open then state.state = "Off"; return false end
	local ok, reward = pcall(function() return open:InvokeServer(box.id, "MysteryBox", currency) end)
	if not ok or not reward then state.state = "Not enough"; return false end
	state.opened, state.last = state.opened + 1, reward
	local database = BoxFarm.data(context, state)
	local weapon = database and database.Weapons and database.Weapons[reward]
	state.lastName, state.lastRarity = tostring(weapon and (weapon.ItemName or weapon.Name) or reward), weapon and weapon.Rarity or nil
	if settings.anim then
		pcall(function()
			local controller = shop:FindFirstChild("BoxController")
			if controller then controller:Fire({{MysteryBoxId = box.id, RewardedItemId = reward}}) end
		end)
	end
	local rare = {Legendary = true, Godly = true, Ancient = true, Unique = true, Vintage = true, Chroma = true}
	if state.lastRarity and rare[tostring(state.lastRarity)] then
		pcall(function()
			local nova = context.environment.getgenv().__pulseMM2Nova
			if nova and nova.Notify then nova:Notify({Title = tostring(state.lastRarity) .. ": " .. state.lastName, Kind = "success"}) end
		end)
	end
	return true
end

function BoxFarm.install(context)
	local settings, environment = context.configuration, context.environment
	settings.boxes = type(settings.boxes) == "table" and settings.boxes or {}
	if type(settings.boxes.id) ~= "string" then settings.boxes.id = "Halloween2026Box" end
	if type(settings.boxes.cur) ~= "string" then settings.boxes.cur = "Auto" end
	if tonumber(settings.boxes.delay) == nil then settings.boxes.delay = 1 end
	local state = {on = false, opened = 0, state = "Off", busy = false}
	state.openOnce = function() return BoxFarm.open(context, state) end
	environment.getgenv().__pulseBoxes = state
	environment.task.spawn(function()
		while context.isAlive() do
			if state.on and not state.busy then
				state.busy = true
				local ok, opened = pcall(BoxFarm.open, context, state)
				state.busy = false
				environment.task.wait(ok and opened and math.clamp(tonumber(settings.boxes.delay) or 1, 0.5, 10) or 2.5)
				continue
			end
			if not state.on and not state.busy then state.state = "Off" end
			environment.task.wait(0.3)
		end
	end)
	return state, function() state.on = false; environment.getgenv().__pulseBoxUI = nil end
end

function BoxFarm.controls(context, state)
	local section, settings, environment = context.section, context.configuration.boxes, context.environment
	section:Sub("Boxes")
	section:Header("Stats")
	local grid, cards = section:Grid({Columns = 2, Height = 66, MinWidth = 150}), {}
	for _, options in {{"Opened", "Accent", "package-open"}, {"Status", "Success", "activity"},
		{"Balance", "Warning", "wallet"}, {"Last Drop", "Info", "gift"}} do
		pcall(function() cards[options[1]] = grid:Card({Name = context.translation.tr(options[1]), Value = "-", Tone = options[2], Icon = options[3]}) end)
	end
	section:Header("Boxes")
	local options = {}
	for _, box in BoxFarm.catalog(context, state) do table.insert(options, {code = box.id, label = box.name}) end
	if #options == 0 then options[1] = {code = "Halloween2026Box", label = "Halloween Box '26"} end
	section:Dropdown({Text = "Box", Options = options, Default = settings.id, Callback = function(value) if type(value) == "string" then settings.id = value end end})
	section:Dropdown({Text = "Pay With", Options = {{code = "Auto", label = "Auto"}, {code = "Candies2026", label = "Candies"},
		{code = "HalloweenKey2026", label = "Halloween Key"}, {code = "Coins", label = "Coins"},
		{code = "Key", label = "Key"}, {code = "Gems", label = "Gems"}}, Default = settings.cur,
		Callback = function(value) if type(value) == "string" then settings.cur = value end end})
	section:Slider({Text = "Open Delay", Min = 0.5, Max = 5, Default = math.clamp(tonumber(settings.delay) or 1, 0.5, 5), Decimals = 1, Suffix = " s",
		Callback = function(value) settings.delay = value end})
	section:Toggle({Text = "Show Animation", Default = settings.anim == true, Callback = function(value) settings.anim = not not value end})
	section:Toggle({Text = "Auto Open", Default = false, Callback = function(value) state.on = not not value end})
	section:Button({Text = "Open Once", Callback = function()
		if state.busy then return end
		environment.task.spawn(function() state.busy = true; pcall(BoxFarm.open, context, state); state.busy = false end)
	end})
	environment.task.spawn(function()
		while context.isAlive() do
			environment.task.wait(0.5)
			pcall(function()
				local box = BoxFarm.find(context, state, settings.id)
				local currency, _, fallback = BoxFarm.currency(context, state, box)
				currency = currency or fallback
				local balance = currency and tostring(math.floor(BoxFarm.balance(context, state, currency))) .. " "
					.. context.translation.tr(BOX_LABELS[currency] or currency) or "-"
				local values = {Opened = tostring(state.opened), Status = context.translation.tr(state.state), Balance = balance, ["Last Drop"] = state.lastName}
				for name, card in cards do if card and values[name] then card:Set(values[name]) end end
			end)
		end
	end)
end


	-- ============================ Wiring ============================
	section:Note("Autofarm из внешнего MM2-хаба. Не включай одновременно со старым Autofarm на вкладке «Главная».")
	local runtimeState, motion, api, stopRuntime = FarmRuntime.install(context)
	FarmRuntime.controls(context, api)
	local roleState, stopRole = RoleFarm.install(context)
	RoleFarm.controls(context, roleState)
	local boxState, stopBoxes = BoxFarm.install(context)
	BoxFarm.controls(context, boxState)
	FarmRuntime.Webhook.install(context)
end

	pfInstallPulseFarm()
end

installMigratedTabs()
