local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Телефон/планшет: есть сенсорный ввод.
local isMobile = UserInputService.TouchEnabled

local THEME = {
	background = Color3.fromRGB(22, 23, 28),
	surface = Color3.fromRGB(32, 34, 42),
	surfaceSoft = Color3.fromRGB(44, 47, 57),
	stroke = Color3.fromRGB(58, 62, 74),
	text = Color3.fromRGB(238, 240, 245),
	muted = Color3.fromRGB(138, 144, 160),
	accent = Color3.fromRGB(112, 96, 255),
}

local accentListeners = {}
-- Элементы, которым запрещено менять цвет при смене темы (образцы акцента).
local themeLocked = {}
-- Функция подсветки активного образца в строке "Цвет акцента" (появляется позже).
local accentSwatchSelect
local menuWidth, menuHeight = 520, 340

local tweenFast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local tweenMed = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local old = playerGui:FindFirstChild("ModernMenu")
if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "ModernMenu"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = playerGui

local shadow = Instance.new("Frame")
shadow.AnchorPoint = Vector2.new(0.5, 0.5)
shadow.Position = UDim2.fromScale(0.5, 0.5)
shadow.Size = UDim2.fromOffset(menuWidth + 20, menuHeight + 22)
shadow.BackgroundColor3 = Color3.new(0, 0, 0)
shadow.BackgroundTransparency = 0.65
shadow.BorderSizePixel = 0
shadow.ZIndex = 0
shadow.Parent = gui
Instance.new("UICorner", shadow).CornerRadius = UDim.new(0, 18)

local root = Instance.new("Frame")
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
root.Size = UDim2.fromOffset(menuWidth, menuHeight)
root.BackgroundColor3 = THEME.background
root.BorderSizePixel = 0
root.ClipsDescendants = true
root.Parent = gui
Instance.new("UICorner", root).CornerRadius = UDim.new(0, 14)

local rootStroke = Instance.new("UIStroke")
rootStroke.Color = THEME.stroke
rootStroke.Thickness = 1
rootStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
rootStroke.Parent = root

-- На телефоне меню не влезает в экран целиком — уменьшаем его.
if isMobile then
	local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
		or Vector2.new(800, 600)
	local fit = math.min(1, (viewport.X - 24) / menuWidth, (viewport.Y - 24) / menuHeight)
	local rootScale = Instance.new("UIScale")
	rootScale.Scale = fit
	rootScale.Parent = root
	local shadowScale = Instance.new("UIScale")
	shadowScale.Scale = fit
	shadowScale.Parent = shadow
end

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 44)
header.BackgroundTransparency = 1
header.Parent = root

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(16, 0)
title.Size = UDim2.new(1, -60, 1, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = THEME.text
title.Text = "Coca Cola Script"
title.Parent = header

local closeButton = Instance.new("TextButton")
closeButton.AnchorPoint = Vector2.new(1, 0.5)
closeButton.Position = UDim2.new(1, -10, 0.5, 0)
closeButton.Size = UDim2.fromOffset(26, 26)
closeButton.BackgroundColor3 = THEME.surface
closeButton.AutoButtonColor = false
closeButton.Font = Enum.Font.GothamBold
closeButton.Text = "×"
closeButton.TextSize = 18
closeButton.TextColor3 = THEME.muted
closeButton.Parent = header
Instance.new("UICorner", closeButton).CornerRadius = UDim.new(0, 8)

local separator = Instance.new("Frame")
separator.Position = UDim2.fromOffset(0, 44)
separator.Size = UDim2.new(1, 0, 0, 1)
separator.BackgroundColor3 = THEME.stroke
separator.BackgroundTransparency = 0.4
separator.BorderSizePixel = 0
separator.Parent = root

local sidebar = Instance.new("Frame")
sidebar.Position = UDim2.fromOffset(12, 56)
sidebar.Size = UDim2.new(0, 140, 1, -96)
sidebar.BackgroundTransparency = 1
sidebar.Parent = root

local sidebarLayout = Instance.new("UIListLayout")
sidebarLayout.Padding = UDim.new(0, 6)
sidebarLayout.SortOrder = Enum.SortOrder.LayoutOrder
sidebarLayout.Parent = sidebar

local content = Instance.new("Frame")
content.Position = UDim2.fromOffset(164, 56)
content.Size = UDim2.new(1, -176, 1, -96)
content.BackgroundTransparency = 1
content.Parent = root

local hint = Instance.new("TextLabel")
hint.AnchorPoint = Vector2.new(0, 1)
hint.Position = UDim2.new(0, 14, 1, -10)
hint.Size = UDim2.new(1, -28, 0, 16)
hint.BackgroundTransparency = 1
hint.Font = Enum.Font.Gotham
hint.TextSize = 11
hint.TextXAlignment = Enum.TextXAlignment.Left
hint.TextColor3 = THEME.muted
hint.Text = isMobile and "Кнопка «МЕНЮ» — открыть / закрыть"
	or "Left Ctrl — открыть / закрыть"
hint.Parent = root

local tabs = {}
local pages = {}
local activeTab

local function selectTab(name)
	if activeTab == name then
		return
	end
	activeTab = name
	for tabName, button in pairs(tabs) do
		local selected = tabName == name
		TweenService:Create(button, tweenFast, {
			BackgroundColor3 = selected and THEME.accent or THEME.surface,
			TextColor3 = selected and Color3.fromRGB(255, 255, 255) or THEME.muted,
		}):Play()
	end
	for pageName, page in pairs(pages) do
		page.Visible = pageName == name
	end
end

local function refreshTabs()
	for tabName, button in pairs(tabs) do
		local selected = tabName == activeTab
		button.BackgroundColor3 = selected and THEME.accent or THEME.surface
		button.TextColor3 = selected and Color3.fromRGB(255, 255, 255) or THEME.muted
	end
end

local function setAccent(color)
	THEME.accent = color
	for _, listener in ipairs(accentListeners) do
		listener()
	end
	refreshTabs()
end

local function createTab(name)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, 0, 0, 36)
	button.BackgroundColor3 = THEME.surface
	button.AutoButtonColor = false
	button.Font = Enum.Font.GothamMedium
	button.TextSize = 14
	button.TextXAlignment = Enum.TextXAlignment.Left
	button.TextColor3 = THEME.muted
	button.Text = name
	button.Parent = sidebar
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 14)
	padding.Parent = button

	local page = Instance.new("ScrollingFrame")
	page.Name = name
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = THEME.stroke
	page.ScrollBarImageTransparency = 0.3
	page.ScrollingDirection = Enum.ScrollingDirection.Y
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.Visible = false
	page.Parent = content

	local pagePadding = Instance.new("UIPadding")
	pagePadding.PaddingRight = UDim.new(0, 8)
	pagePadding.Parent = page

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	button.Activated:Connect(function()
		selectTab(name)
	end)

	tabs[name] = button
	pages[name] = page
	return page
end

local function createToggle(page, text, default, callback)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = THEME.surface
	row.BorderSizePixel = 0
	row.Parent = page
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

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
	valueLabel.TextColor3 = THEME.accent
	valueLabel.Parent = row

	local bar = Instance.new("Frame")
	bar.Position = UDim2.new(0, 14, 0, 40)
	bar.Size = UDim2.new(1, -28, 0, 6)
	bar.BackgroundColor3 = THEME.surfaceSoft
	bar.BorderSizePixel = 0
	bar.Parent = row
	Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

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
		valueLabel.TextColor3 = THEME.accent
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
		button.TextColor3 = state and Color3.fromRGB(255, 255, 255) or THEME.accent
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
	button.Activated:Connect(function()
		state = not state
		render()
		callback(state)
	end)

	table.insert(accentListeners, function()
		stroke.Color = THEME.accent
		render()
	end)

	render()
	return button
end

local draggingWindow = false
local dragStart
local startPosition

header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		draggingWindow = true
		dragStart = input.Position
		startPosition = root.Position
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if draggingWindow
		and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		root.Position = UDim2.new(
			startPosition.X.Scale,
			startPosition.X.Offset + delta.X,
			startPosition.Y.Scale,
			startPosition.Y.Offset + delta.Y
		)
		shadow.Position = root.Position
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		draggingWindow = false
	end
end)

local isOpen = true
local mobileButton

local function setOpen(state)
	if isOpen == state then
		return
	end
	isOpen = state
	if state then
		root.Visible = true
		shadow.Visible = true
		if mobileButton then
			mobileButton.Visible = false
		end
		root.Size = UDim2.fromOffset(menuWidth - 28, menuHeight - 18)
		shadow.Size = UDim2.fromOffset(menuWidth + 20, menuHeight + 22)
		shadow.BackgroundTransparency = 1
		TweenService:Create(root, tweenMed, {
			Size = UDim2.fromOffset(menuWidth, menuHeight),
		}):Play()
		TweenService:Create(shadow, tweenMed, { BackgroundTransparency = 0.65 }):Play()
	else
		local tween = TweenService:Create(root, tweenMed, {
			Size = UDim2.fromOffset(menuWidth - 28, menuHeight - 18),
		})
		tween:Play()
		TweenService:Create(shadow, tweenMed, { BackgroundTransparency = 1 }):Play()
		tween.Completed:Connect(function()
			if not isOpen then
				root.Visible = false
				shadow.Visible = false
				if mobileButton then
					mobileButton.Visible = isMobile
				end
			end
		end)
	end
end

closeButton.Activated:Connect(function()
	setOpen(false)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.KeyCode == Enum.KeyCode.LeftControl then
		-- Работает даже если игра сама обрабатывает Ctrl (например, присесть),
		-- но не мешает вводу текста.
		if not UserInputService:GetFocusedTextBox() then
			setOpen(not isOpen)
		end
		return
	end
	if gameProcessed then
		return
	end
end)

-- Кнопка для телефона: открывает меню, когда оно закрыто.
if isMobile then
	-- На телефоне меню стартует закрытым, чтобы не закрывать весь экран.
	isOpen = false
	root.Visible = false
	shadow.Visible = false

	mobileButton = Instance.new("TextButton")
	mobileButton.Name = "MenuButton"
	mobileButton.AnchorPoint = Vector2.new(0, 0)
	mobileButton.Position = UDim2.new(0, 14, 0, 60)
	mobileButton.Size = UDim2.fromOffset(72, 44)
	mobileButton.BackgroundColor3 = THEME.accent
	mobileButton.BackgroundTransparency = 0.1
	mobileButton.AutoButtonColor = false
	mobileButton.Font = Enum.Font.GothamBold
	mobileButton.Text = "МЕНЮ"
	mobileButton.TextSize = 13
	mobileButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	mobileButton.Visible = true
	mobileButton.Parent = gui
	Instance.new("UICorner", mobileButton).CornerRadius = UDim.new(0, 12)
	Instance.new("UIStroke", mobileButton).Color = THEME.stroke
	mobileButton.Activated:Connect(function()
		setOpen(true)
	end)
end

local mainPage = createTab("Главная")
local pulseFarmPage = createTab("Pulse FARM")
local legitPage = createTab("Legit Farm")

local FARM_SPEED = 20
local FARM_MIN_SPEED = 8
local FARM_MAX_SPEED = 40
local FARM_REACH = 0.5
local FARM_RETOUCH = 1.5
local FARM_MAX_RANGE = 400
local FARM_MAX_Y_DIFF = 25
local FARM_SCAN_CHUNK = 500
local FARM_SWEEP_INTERVAL = 20
local FARM_DRIFT = 6
local FARM_STALL = 1.5
local FARM_TOUCH_CHECK = 2
local FARM_FAIL_LIMIT = 3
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

local FARM_WORDS = {
	"coin",
	"candy",
	"candies",
	"sweet",
	"moneda",
	"монет",
	"конфет",
}

local FARM_IGNORED = { "gui", "display", "shop", "label", "button", "icon", "text", "sign" }

local farmRunning = false
local farmStepConnection
local farmAddedConnection
local farmRemovedConnection
local farmCharacterConnection
local farmAlign
local farmOrientation
local farmAttachment
local farmCollisions = {}
local farmCharacterParts = {}
local farmRecords = {}
local farmScanner
local farmNextSweepAt = 0
local farmTarget
local farmNextSelectAt = 0
local farmLastCharacter
local farmAutoReset = false -- авторесет перенесён в Legit Farm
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

	-- firetouchinterest есть не во всех исполнителях и лежит в разных местах:
	-- глобально, в syn/fluxus или в getgenv(). Ищем все варианты, но результат
	-- запоминаем — незачем искать функцию на каждое касание.
	local cachedTouch
	local function touchFunction()
		if cachedTouch then
			return cachedTouch
		end
		if type(firetouchinterest) == "function" then
			cachedTouch = firetouchinterest
			return cachedTouch
		end
		local environment
		if type(getgenv) == "function" then
			local ok, value = pcall(getgenv)
			if ok then environment = value end
		end
		if type(environment) ~= "table" then environment = _G end
		if type(environment) == "table" then
			if type(environment.firetouchinterest) == "function" then
				cachedTouch = environment.firetouchinterest
				return cachedTouch
			end
			for _, name in ipairs({"syn", "fluxus", "krnl"}) do
				local library = environment[name]
				if type(library) == "table" and type(library.firetouchinterest) == "function" then
					cachedTouch = library.firetouchinterest
					return cachedTouch
				end
			end
		end
		return nil
	end

	local function touch(part, hrp)
		local fire = touchFunction()
		if not fire then
			return false
		end
		pcall(fire, hrp, part, 0)
		pcall(fire, hrp, part, 1)
		return true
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
		if type(mouse1click) == "function" then pcall(mouse1click) end
		if type(mouse1press) == "function" and type(mouse1release) == "function" then
			pcall(mouse1press)
			pcall(mouse1release)
		end
	end

	local function hit(knife, handle, target)
		local fire = touchFunction()
		if fire and handle then
			for _, name in ipairs(VICTIM_PARTS) do
				local part = target.character:FindFirstChild(name)
				if part then
					pcall(fire, handle, part, 0)
					pcall(fire, handle, part, 1)
					pcall(fire, part, handle, 0)
					pcall(fire, part, handle, 1)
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
	resetNow.TextColor3 = THEME.accent
	resetNow.Text = "Ресетнуть сейчас"
	resetNow.Parent = page
	Instance.new("UICorner", resetNow).CornerRadius = UDim.new(0, 8)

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
		resetNow.TextColor3 = THEME.accent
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
				resetInfo.TextColor3 = THEME.accent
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
	if not farmRecords[part] then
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
			processed = processed + 1
			if processed % FARM_SCAN_CHUNK == 0 then
				coroutine.yield()
			end
		end
	end)
end

local function farmFindTarget(position)
	local now = os.clock()
	local bestRecord
	local bestDistance = math.huge

	for part, record in pairs(farmRecords) do
		if not part.Parent then
			farmRecords[part] = nil
		elseif record.readyAt <= now then
			local partPos = part.Position
			local delta = partPos - position
			local distance = delta.Magnitude
			-- Не берём цели сильно выше/ниже персонажа: именно из-за них
			-- он улетал в небо или проваливался далеко от карты.
			if distance <= FARM_MAX_RANGE
				and math.abs(delta.Y) <= FARM_MAX_Y_DIFF
				and distance < bestDistance then
				if part.Transparency < 0.99 and part.CanTouch then
					record.pos = partPos
					bestRecord = record
					bestDistance = distance
				else
					-- Мусор (декорации, невидимые части) убираем сразу,
					-- иначе поиск следующей конфеты застревал надолго.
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

local function farmClearAlign()
	if farmAlign then
		farmAlign:Destroy()
		farmAlign = nil
	end
	if farmOrientation then
		farmOrientation:Destroy()
		farmOrientation = nil
	end
	if farmAttachment then
		farmAttachment:Destroy()
		farmAttachment = nil
	end
end

local function farmRestoreCollisions()
	for part, canCollide in pairs(farmCollisions) do
		if part.Parent then
			part.CanCollide = canCollide
		else
			farmCollisions[part] = nil
		end
	end
end

local function farmEnsureAlign(hrp)
	if farmAlign and farmAlign.Parent == hrp
		and farmOrientation and farmOrientation.Parent == hrp then
		return
	end
	farmClearAlign()

	farmAttachment = Instance.new("Attachment")
	farmAttachment.Parent = hrp

	farmAlign = Instance.new("AlignPosition")
	farmAlign.Mode = Enum.PositionAlignmentMode.OneAttachment
	farmAlign.Attachment0 = farmAttachment
	farmAlign.MaxForce = 1e6
	farmAlign.Responsiveness = 200
	farmAlign.MaxVelocity = FARM_SPEED
	farmAlign.Position = hrp.Position
	farmAlign.Parent = hrp

	farmOrientation = Instance.new("AlignOrientation")
	farmOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	farmOrientation.Attachment0 = farmAttachment
	farmOrientation.MaxTorque = 1e6
	farmOrientation.Responsiveness = 60
	farmOrientation.CFrame = hrp.CFrame
	farmOrientation.Parent = hrp
end

-- Поза «лежа на спине»: заваливаем персонажа назад, лицом вверх.
local function farmLieFrame(position)
	return CFrame.new(position) * CFrame.Angles(math.rad(FARM_LIE_ANGLE), 0, 0)
end

local function farmTouch(part, hrp)
	if type(firetouchinterest) ~= "function" then
		return false
	end
	pcall(firetouchinterest, hrp, part, 0)
	pcall(firetouchinterest, hrp, part, 1)
	return true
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

local function farmTextHasBag(text)
	return farmTextHasAny(text, farmBagWords)
end

local function farmTextHasFull(text)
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
	if farmTextHasBag(text)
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

local function farmHudCheckText(label, text)
	if type(text) ~= "string" or #text == 0 or #text > 64 then
		return false
	end

	-- «Мешок полон», «Bag Full», «нет места» и т.п.
	if farmTextHasFull(text) then
		return true
	end

	-- «50/50», «47 / 50», «50 из 50»
	local cur, max, slash = farmFraction(text)
	if cur and max and max > 0 then
		local bagFraction = (slash and max == FARM_BAG_FULL) or farmTextHasBag(text)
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

	-- «🍬 50», «(50)» — одно число без букв
	local only = string.match(trimmed, "^[^%d]*(%d+)[^%d]*$")
	if only
		and not string.find(trimmed, "%%")
		and not string.find(trimmed, "%a")
		and not string.find(trimmed, "[\208\209]") then
		return farmHudCounter(label, only)
	end

	-- «Конфеты: 50», «Coins 50»
	if farmTextHasBag(trimmed) then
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
			and farmHudCheckText(label, label.Text) then
			hit = true
			-- Явное «мешок полон / bag full / нет места» может висеть
			-- меньше секунды. Такое сообщение засчитываем сразу,
			-- иначе авторесет вообще не срабатывает.
			if farmTextHasFull(label.Text) then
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
-- «мешок полон» непрерывно (а не один раз по защёлке). Проверка не чаще
-- двух раз в секунду: разбор всех надписей каждый кадр — лишняя нагрузка.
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
			and farmHudCheckText(label, label.Text) then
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
	farmNextSelectAt = 0

	for _, record in pairs(farmRecords) do
		record.readyAt = 0
		record.attempts = 0
		record.best = math.huge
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


local function farmUpdate()
	if not farmRunning then
		return
	end

	local now = os.clock()
	farmResumeScanner(now)
	farmUpdateRole(now)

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

	if not character or not humanoid or not hrp or humanoid.Health <= 0 then
		if farmLastCharacter then
			farmLastCharacter = nil
			farmTarget = nil
			farmClearAlign()
			farmRestoreCollisions()
		end
		return
	end

	if farmLastCharacter ~= character then
		farmLastCharacter = character
		farmTarget = nil
		farmNextSelectAt = 0
		farmClearAlign()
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

	for part in pairs(farmCharacterParts) do
		if part.Parent then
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

	farmEnsureAlign(hrp)
	farmAlign.MaxVelocity = FARM_SPEED
	if farmOrientation then
		farmOrientation.CFrame = farmLieFrame(hrp.Position)
	end

	for index = #farmPendingTouches, 1, -1 do
		local pending = farmPendingTouches[index]
		local part = pending.part
		local collected = not part.Parent
			or part.Transparency >= 0.99
			or (part.Position - pending.pos).Magnitude > FARM_DRIFT
		if collected then
			table.remove(farmPendingTouches, index)
			farmFailStreak = 0
			farmFailParts = setmetatable({}, { __mode = "k" })
			farmRecords[part] = nil
			farmCollected[part] = now + FARM_COLLECTED_TTL
			local capped = farmNoteCollection()
			if capped and farmAutoReset and not farmFullLatch then
				farmRequestReset(now, "счётчик замер на " .. tostring(FARM_BAG_FULL))
				return
			end
			if farmTarget and farmTarget.part == part then
				farmTarget = nil
			end
		elseif now - pending.at >= FARM_TOUCH_CHECK then
			table.remove(farmPendingTouches, index)
			local record = farmRecords[part]
			if record then
				record.fails = (record.fails or 0) + 1
				if record.fails >= FARM_FAIL_LIMIT then
					-- Конфета не исчезает после касаний: скорее всего это
					-- декорация. Пропускаем её, чтобы не залипать на ней.
					record.fails = 0
					record.readyAt = now + 60
				end
			end
			if not farmFailParts[part] then
				farmFailParts[part] = true
				farmFailStreak = farmFailStreak + 1
			end
		end
	end

	if farmTarget then
		local part = farmTarget.part
		if not part.Parent then
			farmRecords[part] = nil
			farmTarget = nil
		elseif (part.Position - farmTarget.anchor).Magnitude > FARM_DRIFT then
			-- конфета уехала (её уже подобрали / унесли) — за ней не гонимся
			farmTarget.pos = part.Position
			farmTarget.readyAt = now + 10
			farmTarget = nil
		else
			farmTarget.pos = part.Position
			local distance = (farmTarget.pos - hrp.Position).Magnitude
			if distance < farmTarget.best - 0.5 then
				farmTarget.best = distance
				farmTarget.progressAt = now
			elseif now - farmTarget.progressAt > FARM_STALL then
				farmTarget.readyAt = now + 10
				farmTarget = nil
			end
		end
	end

	if not farmTarget and now >= farmNextSelectAt then
		farmTarget = farmFindTarget(hrp.Position)
		if farmTarget then
			farmTarget.anchor = farmTarget.pos
			farmTarget.best = (farmTarget.pos - hrp.Position).Magnitude
			farmTarget.progressAt = now
			farmNextSelectAt = now
		else
			farmNextSelectAt = now + 0.15
		end
	end

	local targetPos = farmTarget and farmTarget.pos or hrp.Position
	local distance = (targetPos - hrp.Position).Magnitude
	local reach = FARM_REACH + (farmTarget and farmTarget.radius or 0)

	if farmTarget and distance <= reach then
		local part = farmTarget.part
		local touchPos = part.Position
		local fireStarted = farmTouch(part, hrp)
		farmTarget.attempts = farmTarget.attempts + 1
		farmTarget.readyAt = now + FARM_TOUCH_CHECK + FARM_RETOUCH * math.min(farmTarget.attempts, 4)
		if fireStarted then
			farmPendingTouches[#farmPendingTouches + 1] = {
				part = part,
				pos = touchPos,
				at = now,
			}
			if #farmPendingTouches > 8 then
				table.remove(farmPendingTouches, 1)
			end
		end
		farmTarget = nil
		farmNextSelectAt = now
	else
		farmAlign.MaxVelocity = FARM_SPEED
		if math.abs(targetPos.Y - hrp.Position.Y) > FARM_MAX_Y_DIFF then
			-- Цель резко выше или ниже: движемся только по горизонтали,
			-- иначе персонаж улетает вверх / уходит под карту.
			farmAlign.Position = Vector3.new(targetPos.X, hrp.Position.Y, targetPos.Z)
		else
			farmAlign.Position = targetPos
		end
	end
end

local function farmStop()
	farmRunning = false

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
	farmTarget = nil
	farmLastCharacter = nil
	farmPendingTouches = {}
	farmCollected = setmetatable({}, { __mode = "k" })
	farmFailParts = setmetatable({}, { __mode = "k" })
	farmFailStreak = 0
	farmHudHits = 0
	farmHudClear = 0
	farmFullLatch = false
	farmCapStuck = 0
	farmStatsGrowing = {}
	farmResetPendingAt = 0
	farmResetPendingCharacter = nil
	farmResetSawDead = false
	farmResetDeadAt = 0
	farmClearAlign()
	farmRestoreCollisions()
	farmCollisions = {}
	farmCharacterParts = {}
	farmRecords = {}

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.PlatformStand = false
		humanoid.AutoRotate = true
	end
end

local function farmStart()
	if farmRunning then
		farmStop()
	end

	farmRunning = true
	farmRecords = {}
	farmTarget = nil
	farmPendingTouches = {}
	farmFailParts = setmetatable({}, { __mode = "k" })
	farmFailStreak = 0
	farmHudHits = 0
	farmHudClear = 0
	farmHudCacheAt = -math.huge
	farmHudCache = {}
	farmFullLatch = false
	farmCapStuck = 0
	farmStatsGrowing = {}
	farmStatsLast = farmStatsSnapshot()
	farmResetAt = 0
	farmResetPendingAt = 0
	farmResetPendingCharacter = nil
	farmResetSawDead = false
	farmResetDeadAt = 0
	farmScanner = farmNewScanner()
	farmNextSweepAt = os.clock() + FARM_SWEEP_INTERVAL

	farmAddedConnection = workspace.DescendantAdded:Connect(function(part)
		if farmRunning and farmMatches(part) then
			farmAddRecord(part)
		end
	end)
	farmRemovedConnection = workspace.DescendantRemoving:Connect(function(part)
		farmDropRecord(part)
	end)

	farmStepConnection = RunService.Stepped:Connect(farmUpdate)
end

local autofarmButton = createToggleButton(mainPage, "Autofarm", false, function(state)
	if state then
		farmStart()
	else
		farmStop()
	end
end)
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
	if farmAlign then
		farmAlign.MaxVelocity = FARM_SPEED
	end
end)
farmSpeedRow.LayoutOrder = 3

local farmBagRow = createSlider(farmSettingsBody, "Мешок полон на", FARM_BAG_MIN, FARM_BAG_MAX, FARM_BAG_FULL, function(value)
	FARM_BAG_FULL = math.floor(value + 0.5)
end)
farmBagRow.LayoutOrder = 4

local farmSettingsRows = {
	farmSpeedRow,
	farmBagRow,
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
		VirtualUser:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
		task.wait(1)
		VirtualUser:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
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

local settingsPage = createTab("Настройки")

local function applySize()
	root.Size = UDim2.fromOffset(menuWidth, menuHeight)
	shadow.Size = UDim2.fromOffset(menuWidth + 20, menuHeight + 22)
end

local function createColorRow(page)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 68)
	row.BackgroundColor3 = THEME.surface
	row.BorderSizePixel = 0
	row.Parent = page
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(14, 10)
	label.Size = UDim2.new(1, -28, 0, 16)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = THEME.text
	label.Text = "Цвет акцента"
	label.Parent = row

	local strip = Instance.new("Frame")
	strip.Position = UDim2.fromOffset(12, 32)
	strip.Size = UDim2.new(1, -24, 0, 26)
	strip.BackgroundTransparency = 1
	strip.Parent = row
	local stripLayout = Instance.new("UIListLayout")
	stripLayout.FillDirection = Enum.FillDirection.Horizontal
	stripLayout.Padding = UDim.new(0, 8)
	stripLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	stripLayout.Parent = strip

	local palette = {
		Color3.fromRGB(112, 96, 255),
		Color3.fromRGB(64, 132, 255),
		Color3.fromRGB(46, 196, 182),
		Color3.fromRGB(76, 200, 120),
		Color3.fromRGB(255, 150, 60),
		Color3.fromRGB(240, 80, 120),
	}

	local swatches = {}

	for _, color in ipairs(palette) do
		local swatch = Instance.new("TextButton")
		swatch.Size = UDim2.fromOffset(24, 24)
		swatch.BackgroundColor3 = color
		swatch.AutoButtonColor = false
		swatch.Text = ""
		swatch.Parent = strip
		Instance.new("UICorner", swatch).CornerRadius = UDim.new(1, 0)

		local outline = Instance.new("UIStroke")
		outline.Color = Color3.fromRGB(255, 255, 255)
		outline.Thickness = 2
		outline.Transparency = 1
		outline.Parent = swatch
		themeLocked[swatch] = true

		swatch.Activated:Connect(function()
			setAccent(color)
			for _, other in ipairs(swatches) do
				local stroke = other:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Transparency = other == swatch and 0 or 1
				end
			end
		end)

		table.insert(swatches, swatch)
	end

	local first = swatches[1]
	local firstStroke = first and first:FindFirstChildOfClass("UIStroke")
	if firstStroke then
		firstStroke.Transparency = 0
	end

	-- Нужно для кнопки "Сбросить оформление": вернуть подсветку на первый цвет.
	accentSwatchSelect = function(index)
		for position, other in ipairs(swatches) do
			local stroke = other:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = position == index and 0 or 1
			end
		end
	end

	return row
end

createSlider(settingsPage, "Ширина меню", 400, 760, menuWidth, function(value)
	menuWidth = math.floor(value + 0.5)
	applySize()
end)
createSlider(settingsPage, "Высота меню", 260, 520, menuHeight, function(value)
	menuHeight = math.floor(value + 0.5)
	applySize()
end)
createColorRow(settingsPage)

-- ============================ Оформление меню ============================
-- Раздел сделан по мотивам Appearance из большого скрипта, но переписан под
-- это меню: меняются только цвета/масштаб/скругление, логика не затрагивается.
local function buildMenuLook(page)
	local defaults = {
		background = Color3.fromRGB(22, 23, 28),
		surface = Color3.fromRGB(32, 34, 42),
		surfaceSoft = Color3.fromRGB(44, 47, 57),
		stroke = Color3.fromRGB(58, 62, 74),
		text = Color3.fromRGB(238, 240, 245),
		muted = Color3.fromRGB(138, 144, 160),
		accent = Color3.fromRGB(112, 96, 255),
	}

	local presets = {
		{name = "Тёмная",
			background = Color3.fromRGB(22, 23, 28), surface = Color3.fromRGB(32, 34, 42),
			surfaceSoft = Color3.fromRGB(44, 47, 57), stroke = Color3.fromRGB(58, 62, 74),
			text = Color3.fromRGB(238, 240, 245), muted = Color3.fromRGB(138, 144, 160),
			accent = Color3.fromRGB(112, 96, 255)},
		{name = "Полночь",
			background = Color3.fromRGB(12, 14, 20), surface = Color3.fromRGB(20, 23, 32),
			surfaceSoft = Color3.fromRGB(30, 34, 46), stroke = Color3.fromRGB(45, 51, 67),
			text = Color3.fromRGB(232, 236, 246), muted = Color3.fromRGB(128, 138, 158),
			accent = Color3.fromRGB(92, 120, 255)},
		{name = "Светлая",
			background = Color3.fromRGB(236, 238, 244), surface = Color3.fromRGB(250, 251, 255),
			surfaceSoft = Color3.fromRGB(228, 231, 240), stroke = Color3.fromRGB(202, 207, 222),
			text = Color3.fromRGB(32, 36, 48), muted = Color3.fromRGB(108, 116, 134),
			accent = Color3.fromRGB(92, 86, 235)},
		{name = "Неон",
			background = Color3.fromRGB(8, 10, 16), surface = Color3.fromRGB(16, 18, 28),
			surfaceSoft = Color3.fromRGB(26, 30, 44), stroke = Color3.fromRGB(41, 45, 65),
			text = Color3.fromRGB(236, 240, 255), muted = Color3.fromRGB(126, 136, 164),
			accent = Color3.fromRGB(0, 220, 200)},
		{name = "Алая",
			background = Color3.fromRGB(24, 14, 18), surface = Color3.fromRGB(36, 20, 26),
			surfaceSoft = Color3.fromRGB(50, 28, 36), stroke = Color3.fromRGB(66, 36, 46),
			text = Color3.fromRGB(248, 236, 240), muted = Color3.fromRGB(168, 132, 144),
			accent = Color3.fromRGB(235, 64, 92)},
		{name = "Золото",
			background = Color3.fromRGB(22, 20, 14), surface = Color3.fromRGB(34, 31, 22),
			surfaceSoft = Color3.fromRGB(48, 44, 30), stroke = Color3.fromRGB(64, 58, 40),
			text = Color3.fromRGB(248, 244, 232), muted = Color3.fromRGB(170, 160, 132),
			accent = Color3.fromRGB(240, 190, 70)},
		{name = "Океан",
			background = Color3.fromRGB(12, 18, 26), surface = Color3.fromRGB(20, 30, 42),
			surfaceSoft = Color3.fromRGB(30, 44, 60), stroke = Color3.fromRGB(42, 60, 80),
			text = Color3.fromRGB(232, 242, 252), muted = Color3.fromRGB(130, 152, 176),
			accent = Color3.fromRGB(56, 160, 255)},
	}

	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, 0, 0, 0)
	container.AutomaticSize = Enum.AutomaticSize.Y
	container.BackgroundTransparency = 1
	container.LayoutOrder = 51
	container.Visible = false
	container.Parent = page

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = container

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, 0, 0, 22)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 13
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextColor3 = THEME.text
	titleLabel.Text = "Тема меню"
	titleLabel.LayoutOrder = 1
	titleLabel.Parent = container

	local strip = Instance.new("Frame")
	strip.Size = UDim2.new(1, 0, 0, math.ceil(#presets / 2) * 38)
	strip.BackgroundTransparency = 1
	strip.LayoutOrder = 2
	strip.Parent = container

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -4, 0, 30)
	grid.CellPadding = UDim2.new(0, 8, 0, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = strip

	-- Перекрашивает уже созданные элементы: старый цвет -> новый цвет.
	local function applyPalette(colors)
		local map = {}
		for key, fallback in pairs(defaults) do
			local oldValue = THEME[key]
			local newValue = colors[key] or fallback
			if newValue ~= oldValue then
				map[oldValue] = newValue
			end
			THEME[key] = newValue
		end

		setAccent(THEME.accent)
		refreshTabs()

		for _, object in ipairs(gui:GetDescendants()) do
			if not themeLocked[object] then
				if object:IsA("GuiObject") then
					local mapped = map[object.BackgroundColor3]
					if mapped then
						object.BackgroundColor3 = mapped
					end
				end
				if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
					local mapped = map[object.TextColor3]
					if mapped then
						object.TextColor3 = mapped
					end
				end
				if object:IsA("ScrollingFrame") then
					local mapped = map[object.ScrollBarImageColor3]
					if mapped then
						object.ScrollBarImageColor3 = mapped
					end
				end
				if object:IsA("UIStroke") then
					local mapped = map[object.Color]
					if mapped then
						object.Color = mapped
					end
				end
			end
		end
	end

	-- Масштаб: умножаем поверх уже существующего масштаба (важно для телефона).
	local rootScaleBase, shadowScaleBase
	local function applyScale(multiplier)
		local function ensure(container2)
			local uiScale = container2:FindFirstChildOfClass("UIScale")
			if not uiScale then
				uiScale = Instance.new("UIScale")
				uiScale.Parent = container2
			end
			return uiScale
		end

		local rootScale = ensure(root)
		if not rootScaleBase then
			rootScaleBase = rootScale.Scale
		end
		rootScale.Scale = rootScaleBase * multiplier

		local shadowScale = ensure(shadow)
		if not shadowScaleBase then
			shadowScaleBase = shadowScale.Scale
		end
		shadowScale.Scale = shadowScaleBase * multiplier
	end

	-- Скругление: запоминаем исходные радиусы, чтобы пилюли/круги не ломались.
	local cornerBase
	local function applyCorners(multiplier)
		if not cornerBase then
			cornerBase = {}
			for _, object in ipairs(gui:GetDescendants()) do
				if object:IsA("UICorner") then
					cornerBase[object] = object.CornerRadius
				end
			end
		end
		for object, cornerRadius in pairs(cornerBase) do
			object.CornerRadius = UDim.new(cornerRadius.Scale,
				math.floor(cornerRadius.Offset * multiplier + 0.5))
		end
	end

	local function createActionButton(parent, text, callback)
		local button = Instance.new("TextButton")
		button.Size = UDim2.new(1, 0, 0, 40)
		button.BackgroundColor3 = THEME.surface
		button.AutoButtonColor = false
		button.Font = Enum.Font.GothamBold
		button.TextSize = 13
		button.TextColor3 = THEME.accent
		button.Text = text
		button.Parent = parent
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)

		local stroke = Instance.new("UIStroke")
		stroke.Color = THEME.accent
		stroke.Thickness = 1
		stroke.Transparency = 0.5
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button

		table.insert(accentListeners, function()
			button.TextColor3 = THEME.accent
			stroke.Color = THEME.accent
		end)

		button.Activated:Connect(callback)
		return button
	end

	local scaleRow, setScaleValue = createSlider(container, "Масштаб меню", 0.8, 1.2, 1, function(value)
		applyScale(value)
	end)
	scaleRow.LayoutOrder = 3

	local cornerRow, setCornerValue = createSlider(container, "Скругление углов", 0.4, 1.5, 1, function(value)
		applyCorners(value)
	end)
	cornerRow.LayoutOrder = 4

	local presetButtons = {}

	local function selectPreset(button)
		for _, other in ipairs(presetButtons) do
			local stroke = other:FindFirstChildOfClass("UIStroke")
			if stroke then
				stroke.Transparency = other == button and 0 or 1
			end
		end
	end

	for index, preset in ipairs(presets) do
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(0, 0)
		button.BackgroundColor3 = preset.accent
		button.AutoButtonColor = false
		button.Font = Enum.Font.GothamBold
		button.TextSize = 12
		button.TextColor3 = Color3.fromRGB(255, 255, 255)
		button.Text = preset.name
		button.LayoutOrder = index
		button.Parent = strip
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Thickness = 2
		stroke.Transparency = 1
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = button

		themeLocked[button] = true

		button.Activated:Connect(function()
			applyPalette(preset)
			selectPreset(button)
		end)

		table.insert(presetButtons, button)
	end

	selectPreset(presetButtons[1])

	local resetButton = createActionButton(container, "Сбросить оформление", function()
		applyPalette(defaults)
		if setScaleValue then
			setScaleValue(1)
		end
		if setCornerValue then
			setCornerValue(1)
		end
		if accentSwatchSelect then
			accentSwatchSelect(1)
		end
		selectPreset(presetButtons[1])
	end)
	resetButton.LayoutOrder = 5

	return container
end

local menuLookBox = buildMenuLook(settingsPage)

createToggleButton(settingsPage, "Оформление меню", false, function(state)
	if menuLookBox then
		menuLookBox.Visible = state
	end
end).LayoutOrder = 50

local socialPage = createTab("Соц сети")
tabs["Главная"].LayoutOrder = 1
tabs["Pulse FARM"].LayoutOrder = 2
tabs["Legit Farm"].LayoutOrder = 3
tabs["Настройки"].LayoutOrder = 4
tabs["Соц сети"].LayoutOrder = 5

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
		if name == "Accent" then return THEME.accent end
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
		value.TextColor3 = THEME.accent
		value.Parent = row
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
		button.TextColor3 = Color3.fromRGB(255, 255, 255)
		button.Text = tostring(options.Text or "")
		button.LayoutOrder = nextOrder()
		button.Parent = page
		Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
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
	local globals = (type(getgenv) == "function" and getgenv()) or _G
	local function exec(name)
		local ok, value = pcall(function() return globals[name] end)
		if ok and value ~= nil then return value end
		ok, value = pcall(function() return _G[name] end)
		return ok and value or nil
	end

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
		_G = _G,
		getgenv = function() return globals end,
		isfile = exec("isfile"),
		readfile = exec("readfile"),
		writefile = exec("writefile"),
		isfolder = exec("isfolder"),
		makefolder = exec("makefolder"),
		firetouchinterest = exec("firetouchinterest"),
		syn = exec("syn"),
		fluxus = exec("fluxus"),
		http_request = exec("http_request"),
		request = exec("request"),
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
		coreGui = game:GetService("CoreGui"),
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
	local environment = state.context.environment
	local request = environment.syn and environment.syn.request or environment.http_request or environment.request or environment.http and environment.http.request
	if type(request) ~= "function" then return false, "no http" end

	local body = state.context.http:JSONEncode(payload)
	local ok, response = pcall(request, {Url = state.cfg.url, Method = "POST", Headers = {["Content-Type"] = "application/json"}, Body = body})
	if not ok then return false, tostring(response) end

	local status = type(response) == "table" and tonumber(response.StatusCode or response.status) or 0
	return status >= 200 and status < 300, status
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
		section:Toggle({Text = option[1], Default = false, Callback = function(value) state.on[option[2]] = value end})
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

selectTab("Главная")
