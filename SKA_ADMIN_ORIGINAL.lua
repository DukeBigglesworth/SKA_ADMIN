-- Schweins Kill All - Aesthetic + Working Color Picker + Bring Murderer

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Teams = game:GetService("Teams")
local Lighting = game:GetService("Lighting")

local localPlayer = Players.LocalPlayer
local PlayerGui = localPlayer:WaitForChild("PlayerGui")

-- States
local active = false
local espEnabled = false
local fullbrightEnabled = false
local connection = nil
local isMinimized = false
local showSettings = false

local highlights = {}
local pardoned = {
	["HiddenSinner"] = true,
	["nightluff"] = true,
	["btbeezy_333"] = true,
	["bteezy_333"] = true,
}

local DISTANCE_IN_FRONT = 5

local Theme = {
	Background = Color3.fromRGB(255, 228, 235),
	Text = Color3.fromRGB(70, 35, 50),
	Border = Color3.fromRGB(255, 130, 160),
	Accent = Color3.fromRGB(255, 130, 160),
	Murderer = Color3.fromRGB(255, 80, 110),
	Sheriff = Color3.fromRGB(90, 150, 255),
	Alive = Color3.fromRGB(90, 210, 140),
	BgImage = "",
	MiniImage = "",
}

local function isPardoned(name)
	return pardoned[name] == true
end

-- Cleanup
if _G.BringScriptConnection then _G.BringScriptConnection:Disconnect() end
if _G.BringUI then _G.BringUI:Destroy() end

-------------------------------------------------
-- MAIN UI (more aesthetic)
-------------------------------------------------
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SchweinsKillAll"
screenGui.ResetOnSpawn = false
screenGui.Parent = PlayerGui
_G.BringUI = screenGui

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, 280, 0, 390)
main.Position = UDim2.new(1, -300, 1, -420)
main.BackgroundColor3 = Theme.Background
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Parent = screenGui

local mainCorner = Instance.new("UICorner", main)
mainCorner.CornerRadius = UDim.new(0, 18)

local mainStroke = Instance.new("UIStroke", main)
mainStroke.Color = Theme.Border
mainStroke.Thickness = 2
mainStroke.Transparency = 0.2

-- Soft shadow
local shadow = Instance.new("ImageLabel")
shadow.Size = UDim2.new(1, 40, 1, 40)
shadow.Position = UDim2.new(0, -20, 0, -15)
shadow.BackgroundTransparency = 1
shadow.Image = "rbxassetid://1316045217"
shadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
shadow.ImageTransparency = 0.7
shadow.ScaleType = Enum.ScaleType.Slice
shadow.SliceCenter = Rect.new(10, 10, 118, 118)
shadow.ZIndex = -1
shadow.Parent = main

local bgImage = Instance.new("ImageLabel")
bgImage.Size = UDim2.new(1, 0, 1, 0)
bgImage.BackgroundTransparency = 1
bgImage.ImageTransparency = 0.6
bgImage.ScaleType = Enum.ScaleType.Crop
bgImage.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -95, 0, 30)
title.Position = UDim2.new(0, 16, 0, 12)
title.BackgroundTransparency = 1
title.Text = "Schweins Kill All"
title.TextColor3 = Theme.Text
title.Font = Enum.Font.GothamBold
title.TextSize = 17
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = main

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -32, 0, 18)
status.Position = UDim2.new(0, 16, 0, 40)
status.BackgroundTransparency = 1
status.Text = "Bring: OFF  |  ESP: OFF"
status.TextColor3 = Theme.Text
status.Font = Enum.Font.Gotham
status.TextSize = 12
status.Parent = main

local function createButton(text, y, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -32, 0, 34)
	b.Position = UDim2.new(0, 16, 0, y)
	b.BackgroundColor3 = color
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.AutoButtonColor = false
	b.Parent = main
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 11)
	
	-- subtle hover
	b.MouseEnter:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3 = color:Lerp(Color3.new(1,1,1), 0.15)}):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.15), {BackgroundColor3 = color}):Play()
	end)
	return b
end

local bringBtn     = createButton("ENABLE BRING", 68, Color3.fromRGB(70, 175, 95))
local murdererBtn  = createButton("BRING MURDERER ONLY", 108, Color3.fromRGB(220, 70, 95))
local espBtn       = createButton("ENABLE ESP", 148, Color3.fromRGB(120, 120, 140))
local aliveBtn     = createButton("JOIN ALIVE", 188, Color3.fromRGB(65, 135, 220))
local settingsBtn  = createButton("⚙  THEMES & SETTINGS", 228, Color3.fromRGB(85, 85, 105))
local fbBtn        = createButton("FULLBRIGHT: OFF", 268, Color3.fromRGB(95, 95, 115))

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 30, 0, 30)
minBtn.Position = UDim2.new(1, -72, 0, 12)
minBtn.BackgroundColor3 = Theme.Accent
minBtn.Text = "–"
minBtn.TextColor3 = Color3.new(1,1,1)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 18
minBtn.Parent = main
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 9)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -36, 0, 12)
closeBtn.BackgroundColor3 = Color3.fromRGB(210, 55, 75)
closeBtn.Text = "×"
closeBtn.TextColor3 = Color3.new(1,1,1)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 18
closeBtn.Parent = main
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 9)

-- Mini Button
local mini = Instance.new("ImageButton")
mini.Size = UDim2.new(0, 56, 0, 56)
mini.Position = UDim2.new(1, -72, 1, -95)
mini.BackgroundColor3 = Theme.Accent
mini.Image = ""
mini.Visible = false
mini.Parent = screenGui
Instance.new("UICorner", mini).CornerRadius = UDim.new(1, 0)

local miniLabel = Instance.new("TextLabel")
miniLabel.Size = UDim2.new(1, 0, 1, 0)
miniLabel.BackgroundTransparency = 1
miniLabel.Text = "🌸"
miniLabel.TextSize = 28
miniLabel.Parent = mini

-------------------------------------------------
-- SETTINGS PANEL (dark elegant style)
-------------------------------------------------
local settings = Instance.new("Frame")
settings.Size = UDim2.new(0, 360, 0, 500)
settings.Position = UDim2.new(0.5, -180, 0.5, -250)
settings.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
settings.Visible = false
settings.Parent = screenGui
Instance.new("UICorner", settings).CornerRadius = UDim.new(0, 16)

local sStroke = Instance.new("UIStroke", settings)
sStroke.Color = Color3.fromRGB(70, 70, 90)
sStroke.Thickness = 1.5

local sTitle = Instance.new("TextLabel")
sTitle.Size = UDim2.new(1, -50, 0, 38)
sTitle.Position = UDim2.new(0, 16, 0, 8)
sTitle.BackgroundTransparency = 1
sTitle.Text = "Themes & Customization"
sTitle.TextColor3 = Color3.fromRGB(245, 245, 255)
sTitle.Font = Enum.Font.GothamBold
sTitle.TextSize = 18
sTitle.Parent = settings

local sClose = Instance.new("TextButton")
sClose.Size = UDim2.new(0, 32, 0, 32)
sClose.Position = UDim2.new(1, -40, 0, 10)
sClose.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
sClose.Text = "×"
sClose.TextColor3 = Color3.new(1,1,1)
sClose.Font = Enum.Font.GothamBold
sClose.TextSize = 18
sClose.Parent = settings
Instance.new("UICorner", sClose).CornerRadius = UDim.new(0, 8)

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -24, 1, -58)
scroll.Position = UDim2.new(0, 12, 0, 50)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.CanvasSize = UDim2.new(0, 0, 0, 980)
scroll.Parent = settings

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 10)
list.Parent = scroll

local function section(text)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 24)
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = Color3.fromRGB(160, 160, 185)
	l.Font = Enum.Font.GothamBold
	l.TextSize = 13
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = scroll
end

-------------------------------------------------
-- WORKING VISUAL COLOR PICKER
-------------------------------------------------
local function openColorPicker(startColor, callback)
	local picker = Instance.new("Frame")
	picker.Size = UDim2.new(0, 320, 0, 380)
	picker.Position = UDim2.new(0.5, -160, 0.5, -190)
	picker.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
	picker.Parent = screenGui
	Instance.new("UICorner", picker).CornerRadius = UDim.new(0, 14)

	local pTitle = Instance.new("TextLabel")
	pTitle.Size = UDim2.new(1, -40, 0, 34)
	pTitle.Position = UDim2.new(0, 14, 0, 6)
	pTitle.BackgroundTransparency = 1
	pTitle.Text = "Color Picker"
	pTitle.TextColor3 = Color3.new(1,1,1)
	pTitle.Font = Enum.Font.GothamBold
	pTitle.TextSize = 16
	pTitle.Parent = picker

	local pClose = Instance.new("TextButton")
	pClose.Size = UDim2.new(0, 30, 0, 30)
	pClose.Position = UDim2.new(1, -36, 0, 8)
	pClose.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
	pClose.Text = "×"
	pClose.TextColor3 = Color3.new(1,1,1)
	pClose.Font = Enum.Font.GothamBold
	pClose.Parent = picker
	Instance.new("UICorner", pClose).CornerRadius = UDim.new(0, 7)

	-- Big Preview
	local preview = Instance.new("Frame")
	preview.Size = UDim2.new(0, 290, 0, 50)
	preview.Position = UDim2.new(0.5, -145, 0, 48)
	preview.BackgroundColor3 = startColor
	preview.Parent = picker
	Instance.new("UICorner", preview).CornerRadius = UDim.new(0, 10)

	local selected = startColor
	local h, s, v = Color3.toHSV(startColor)

	-- Hue Bar (rainbow)
	local hueBar = Instance.new("Frame")
	hueBar.Size = UDim2.new(0, 290, 0, 22)
	hueBar.Position = UDim2.new(0.5, -145, 0, 115)
	hueBar.BackgroundColor3 = Color3.new(1,1,1)
	hueBar.Parent = picker
	Instance.new("UICorner", hueBar).CornerRadius = UDim.new(0, 6)

	-- Create rainbow gradient using multiple frames
	for i = 0, 29 do
		local seg = Instance.new("Frame")
		seg.Size = UDim2.new(1/30, 0, 1, 0)
		seg.Position = UDim2.new(i/30, 0, 0, 0)
		seg.BackgroundColor3 = Color3.fromHSV(i/30, 1, 1)
		seg.BorderSizePixel = 0
		seg.Parent = hueBar
	end

	local hueCursor = Instance.new("Frame")
	hueCursor.Size = UDim2.new(0, 8, 1, 6)
	hueCursor.Position = UDim2.new(h, -4, 0, -3)
	hueCursor.BackgroundColor3 = Color3.new(1,1,1)
	hueCursor.BorderSizePixel = 2
	hueCursor.BorderColor3 = Color3.new(0,0,0)
	hueCursor.Parent = hueBar
	Instance.new("UICorner", hueCursor).CornerRadius = UDim.new(0, 4)

	-- Saturation / Value Square
	local svSquare = Instance.new("Frame")
	svSquare.Size = UDim2.new(0, 290, 0, 140)
	svSquare.Position = UDim2.new(0.5, -145, 0, 150)
	svSquare.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
	svSquare.Parent = picker
	Instance.new("UICorner", svSquare).CornerRadius = UDim.new(0, 8)

	-- White to transparent overlay for saturation
	local whiteOverlay = Instance.new("Frame")
	whiteOverlay.Size = UDim2.new(1, 0, 1, 0)
	whiteOverlay.BackgroundColor3 = Color3.new(1,1,1)
	whiteOverlay.Parent = svSquare
	local whiteGrad = Instance.new("UIGradient")
	whiteGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1)
	})
	whiteGrad.Parent = whiteOverlay

	-- Black overlay for value
	local blackOverlay = Instance.new("Frame")
	blackOverlay.Size = UDim2.new(1, 0, 1, 0)
	blackOverlay.BackgroundColor3 = Color3.new(0,0,0)
	blackOverlay.Parent = svSquare
	local blackGrad = Instance.new("UIGradient")
	blackGrad.Rotation = 90
	blackGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0)
	})
	blackGrad.Parent = blackOverlay

	local svCursor = Instance.new("Frame")
	svCursor.Size = UDim2.new(0, 14, 0, 14)
	svCursor.Position = UDim2.new(s, -7, 1-v, -7)
	svCursor.BackgroundColor3 = Color3.new(1,1,1)
	svCursor.BorderSizePixel = 2
	svCursor.BorderColor3 = Color3.new(0,0,0)
	svCursor.Parent = svSquare
	Instance.new("UICorner", svCursor).CornerRadius = UDim.new(1, 0)

	local function updateColor()
		selected = Color3.fromHSV(h, s, v)
		preview.BackgroundColor3 = selected
		svSquare.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
	end

	-- Hue input
	hueBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local rel = math.clamp((input.Position.X - hueBar.AbsolutePosition.X) / hueBar.AbsoluteSize.X, 0, 1)
			h = rel
			hueCursor.Position = UDim2.new(h, -4, 0, -3)
			updateColor()
		end
	end)

	-- SV input
	svSquare.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local relX = math.clamp((input.Position.X - svSquare.AbsolutePosition.X) / svSquare.AbsoluteSize.X, 0, 1)
			local relY = math.clamp((input.Position.Y - svSquare.AbsolutePosition.Y) / svSquare.AbsoluteSize.Y, 0, 1)
			s = relX
			v = 1 - relY
			svCursor.Position = UDim2.new(s, -7, 1-v, -7)
			updateColor()
		end
	end)

	local confirm = Instance.new("TextButton")
	confirm.Size = UDim2.new(0, 140, 0, 36)
	confirm.Position = UDim2.new(0.5, -70, 1, -50)
	confirm.BackgroundColor3 = Color3.fromRGB(70, 170, 100)
	confirm.Text = "Select Color"
	confirm.TextColor3 = Color3.new(1,1,1)
	confirm.Font = Enum.Font.GothamBold
	confirm.TextSize = 14
	confirm.Parent = picker
	Instance.new("UICorner", confirm).CornerRadius = UDim.new(0, 9)

	confirm.MouseButton1Click:Connect(function()
		callback(selected)
		picker:Destroy()
	end)

	pClose.MouseButton1Click:Connect(function()
		picker:Destroy()
	end)
end

-------------------------------------------------
-- SETTINGS CONTENT
-------------------------------------------------
section("PRESET THEMES")

local presets = {
	{Name = "Sakura", BG = Color3.fromRGB(255,228,235), Text = Color3.fromRGB(70,35,50), Border = Color3.fromRGB(255,130,160)},
	{Name = "Dark",   BG = Color3.fromRGB(25,25,32), Text = Color3.fromRGB(230,230,240), Border = Color3.fromRGB(110,110,130)},
	{Name = "Hacker", BG = Color3.fromRGB(6,12,8), Text = Color3.fromRGB(0,255,100), Border = Color3.fromRGB(0,180,70)},
	{Name = "Ocean",  BG = Color3.fromRGB(12,28,50), Text = Color3.fromRGB(170,220,255), Border = Color3.fromRGB(50,140,220)},
	{Name = "Royal",  BG = Color3.fromRGB(30,15,50), Text = Color3.fromRGB(230,200,255), Border = Color3.fromRGB(150,80,220)},
	{Name = "Blood",  BG = Color3.fromRGB(30,6,10), Text = Color3.fromRGB(255,180,180), Border = Color3.fromRGB(200,40,60)},
}

for _, p in ipairs(presets) do
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 34)
	b.BackgroundColor3 = p.Border
	b.Text = p.Name
	b.TextColor3 = Color3.new(1,1,1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.Parent = scroll
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 9)
	b.MouseButton1Click:Connect(function()
		Theme.Background = p.BG
		Theme.Text = p.Text
		Theme.Border = p.Border
		Theme.Accent = p.Border
		applyTheme()
	end)
end

section("CUSTOM COLORS")

local function addColorRow(name, key)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(1, 0, 0, 38)
	holder.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
	holder.Parent = scroll
	Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 9)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.55, 0, 1, 0)
	label.Position = UDim2.new(0, 14, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = name
	label.TextColor3 = Color3.fromRGB(230, 230, 245)
	label.Font = Enum.Font.Gotham
	label.TextSize = 13
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = holder

	local preview = Instance.new("TextButton")
	preview.Size = UDim2.new(0, 90, 0, 26)
	preview.Position = UDim2.new(1, -104, 0.5, -13)
	preview.BackgroundColor3 = Theme[key]
	preview.Text = ""
	preview.Parent = holder
	Instance.new("UICorner", preview).CornerRadius = UDim.new(0, 7)

	preview.MouseButton1Click:Connect(function()
		openColorPicker(Theme[key], function(c)
			Theme[key] = c
			if key == "Border" then Theme.Accent = c end
			preview.BackgroundColor3 = c
			applyTheme()
		end)
	end)
end

addColorRow("Background Color", "Background")
addColorRow("Text Color", "Text")
addColorRow("Border / Accent", "Border")
addColorRow("Murderer Outline", "Murderer")
addColorRow("Sheriff Outline", "Sheriff")
addColorRow("Alive Outline", "Alive")

section("IMAGES")

local function addUrlBox(placeholder, callback)
	local box = Instance.new("TextBox")
	box.Size = UDim2.new(1, 0, 0, 36)
	box.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
	box.PlaceholderText = placeholder
	box.Text = ""
	box.TextColor3 = Color3.fromRGB(220, 220, 235)
	box.Font = Enum.Font.Gotham
	box.TextSize = 12
	box.ClearTextOnFocus = false
	box.Parent = scroll
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 8)
	return box
end

local bgUrl = addUrlBox("Main background image URL...")
local miniUrl = addUrlBox("Mini button icon URL...")

local applyImg = Instance.new("TextButton")
applyImg.Size = UDim2.new(1, 0, 0, 34)
applyImg.BackgroundColor3 = Color3.fromRGB(65, 130, 200)
applyImg.Text = "Apply Images"
applyImg.TextColor3 = Color3.new(1,1,1)
applyImg.Font = Enum.Font.GothamBold
applyImg.TextSize = 13
applyImg.Parent = scroll
Instance.new("UICorner", applyImg).CornerRadius = UDim.new(0, 9)

applyImg.MouseButton1Click:Connect(function()
	if bgUrl.Text ~= "" then
		Theme.BgImage = bgUrl.Text
		bgImage.Image = bgUrl.Text
	end
	if miniUrl.Text ~= "" then
		Theme.MiniImage = miniUrl.Text
		mini.Image = miniUrl.Text
		miniLabel.Visible = false
	end
end)

-------------------------------------------------
-- APPLY THEME + CORE
-------------------------------------------------
function applyTheme()
	main.BackgroundColor3 = Theme.Background
	mainStroke.Color = Theme.Border
	title.TextColor3 = Theme.Text
	status.TextColor3 = Theme.Text
	minBtn.BackgroundColor3 = Theme.Accent
	mini.BackgroundColor3 = Theme.Accent
	if Theme.BgImage ~= "" then bgImage.Image = Theme.BgImage end
	if Theme.MiniImage ~= "" then
		mini.Image = Theme.MiniImage
		miniLabel.Visible = false
	else
		mini.Image = ""
		miniLabel.Visible = true
	end
end

local function updateStatus()
	status.Text = "Bring: " .. (active and "ON" or "OFF") .. "  |  ESP: " .. (espEnabled and "ON" or "OFF")
	bringBtn.Text = active and "DISABLE BRING" or "ENABLE BRING"
	bringBtn.BackgroundColor3 = active and Color3.fromRGB(200, 55, 75) or Color3.fromRGB(70, 175, 95)
	espBtn.Text = espEnabled and "DISABLE ESP" or "ENABLE ESP"
	espBtn.BackgroundColor3 = espEnabled and Theme.Accent or Color3.fromRGB(120, 120, 140)
end

local function getRole(plr)
	if not plr.Character then return "None" end
	local function has(n)
		n = n:lower()
		for _, o in ipairs(plr.Character:GetChildren()) do
			if o:IsA("Tool") and o.Name:lower():find(n) then return true end
		end
		local bp = plr:FindFirstChild("Backpack")
		if bp then
			for _, o in ipairs(bp:GetChildren()) do
				if o:IsA("Tool") and o.Name:lower():find(n) then return true end
			end
		end
		return false
	end
	if has("knife") then return "Murderer" end
	if has("gun") or has("revolver") then return "Sheriff" end
	if plr.Team and plr.Team.Name:lower():find("dead") then return "Dead" end
	return "Alive"
end

local function updateESP()
	if not espEnabled then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
			local role = getRole(plr)
			local col = role == "Murderer" and Theme.Murderer or role == "Sheriff" and Theme.Sheriff or role == "Alive" and Theme.Alive
			if col then
				local h = highlights[plr]
				if not h or not h.Parent then
					h = Instance.new("Highlight")
					h.FillTransparency = 1
					h.OutlineTransparency = 0
					h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					h.Parent = plr.Character
					highlights[plr] = h
				end
				h.OutlineColor = col
			elseif highlights[plr] then
				highlights[plr]:Destroy()
				highlights[plr] = nil
			end
		end
	end
end

local function bringAll()
	if not active then return end
	local char = localPlayer.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local cf = hrp.CFrame + hrp.CFrame.LookVector * DISTANCE_IN_FRONT
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character and not isPardoned(plr.Name) then
			local t = plr.Character:FindFirstChild("HumanoidRootPart")
			if t then
				t.CFrame = cf * CFrame.new(math.random(-2,2), 0, math.random(-2,2))
				local h = plr.Character:FindFirstChild("Humanoid")
				if h then h.WalkSpeed = 0 h.JumpPower = 0 end
			end
		end
	end
end

local function bringMurdererOnly()
	local char = localPlayer.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local cf = hrp.CFrame + hrp.CFrame.LookVector * DISTANCE_IN_FRONT

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character and getRole(plr) == "Murderer" then
			local t = plr.Character:FindFirstChild("HumanoidRootPart")
			if t then
				t.CFrame = cf * CFrame.new(0, 0, 0)
				local h = plr.Character:FindFirstChild("Humanoid")
				if h then h.WalkSpeed = 0 h.JumpPower = 0 end
				print("Brought Murderer:", plr.Name)
				return
			end
		end
	end
	warn("No Murderer found")
end

-- Connections
bringBtn.MouseButton1Click:Connect(function()
	active = not active
	if active then
		connection = RunService.Heartbeat:Connect(bringAll)
		_G.BringScriptConnection = connection
	else
		if connection then connection:Disconnect() end
	end
	updateStatus()
end)

murdererBtn.MouseButton1Click:Connect(bringMurdererOnly)

espBtn.MouseButton1Click:Connect(function()
	espEnabled = not espEnabled
	if espEnabled then
		task.spawn(function()
			while espEnabled do updateESP() task.wait(3) end
		end)
	else
		for _, h in pairs(highlights) do if h then h:Destroy() end end
		highlights = {}
	end
	updateStatus()
end)

fbBtn.MouseButton1Click:Connect(function()
	fullbrightEnabled = not fullbrightEnabled
	if fullbrightEnabled then
		Lighting.Ambient = Color3.new(1,1,1)
		Lighting.Brightness = 2
		fbBtn.Text = "FULLBRIGHT: ON"
		fbBtn.BackgroundColor3 = Color3.fromRGB(70, 175, 95)
	else
		Lighting.Ambient = Color3.fromRGB(70,70,70)
		Lighting.Brightness = 1
		fbBtn.Text = "FULLBRIGHT: OFF"
		fbBtn.BackgroundColor3 = Color3.fromRGB(95, 95, 115)
	end
end)

settingsBtn.MouseButton1Click:Connect(function()
	showSettings = not showSettings
	settings.Visible = showSettings
end)

sClose.MouseButton1Click:Connect(function()
	settings.Visible = false
	showSettings = false
end)

aliveBtn.MouseButton1Click:Connect(function()
	local t = Teams:FindFirstChild("Alive") or Teams:FindFirstChild("alive")
	if t then localPlayer.Team = t end
end)

minBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	main.Size = isMinimized and UDim2.new(0, 280, 0, 52) or UDim2.new(0, 280, 0, 390)
	minBtn.Text = isMinimized and "+" or "–"
end)

closeBtn.MouseButton1Click:Connect(function()
	main.Visible = false
	settings.Visible = false
	mini.Visible = true
end)

mini.MouseButton1Click:Connect(function()
	mini.Visible = false
	main.Visible = true
end)

-- Dragging
local function makeDrag(f)
	local dragging, start, pos
	f.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			start = i.Position
			pos = f.Position
		end
	end)
	f.InputEnded:Connect(function() dragging = false end)
	UserInputService.InputChanged:Connect(function(i)
		if dragging then
			local d = i.Position - start
			f.Position = UDim2.new(pos.X.Scale, pos.X.Offset + d.X, pos.Y.Scale, pos.Y.Offset + d.Y)
		end
	end)
end

makeDrag(main)
makeDrag(settings)
makeDrag(mini)

applyTheme()
updateStatus()
print("🌸 Schweins Kill All - Aesthetic + Working Color Picker + Bring Murderer loaded")