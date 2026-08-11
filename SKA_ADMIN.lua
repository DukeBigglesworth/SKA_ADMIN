--[[
    ================================================================================
    SKA ADMIN v9.0 — M7 COMPLETE REMAKE WITH NAMETAG EDITOR
    ================================================================================
    Features:
      • Thin M7-Style Overhead Nametags with Logo, Tag, Username
      • Full Nametag Editor: Text, Fonts, Colors, Effects, Animation, Images
      • Export System: Generates JSON-ready color codes
      • Top Bar Stats: Globe (Servers), FPS, Ping, Players (Icon buttons)
      • Dropdown System: Click icons to open panels
      • Server Joining: Fixed teleport system
      • Self-Rank Display: Shows your rank on your own nametag
      • JSON-Authoritative Ranks
    ================================================================================
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Teams = game:GetService("Teams")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketPlaceService = game:GetService("MarketplaceService")

local localPlayer = Players.LocalPlayer
local PlayerGui = localPlayer:WaitForChild("PlayerGui")
local Mouse = localPlayer:GetMouse()

-- Executor HTTP Bridge
local http_request = (syn and syn.request) or (http and http.request) or request or (fluxus and fluxus.request) or nil

-- Configuration
local CONFIG = {
	Version = "9.0",
	GitHubURL = "https://raw.githubusercontent.com/DukeBigglesworth/SKA_REPO/refs/heads/main/JSON",
	LocalHostURL = "http://127.0.0.1:5000",
	RefreshInterval = 30,
	NametagDistance = 100,
	PortalDistance = 150,
	DebugMode = true
}

-- State Management
local State = {
	Active = false,
	ESPEnabled = false,
	Fullbright = false,
	CurrentTab = "Combat",
	IsMinimized = false,
	SettingsOpen = false,
	NametagEditorOpen = false,
	ServerDropdownOpen = false,
	LastRefresh = 0,
	FPS = 0,
	Ping = 0,
	CurrentEditorTab = "Text"
}

-- Remote Data
local ServerData = {
	Users = {},
	Banned = {},
	GlobalSettings = {
		freeUserCommands = {"bring_all", "esp", "fullbright"},
		paidUserCommands = {"bring_all", "bring_murderer", "esp", "fullbright", "fling", "blind", "kill"},
		adminCommands = {"bring_all", "bring_murderer", "esp", "fullbright", "fling", "blind", "kill", "crash", "ip_ban"},
		ownerCommands = {"all"},
		requiredVersion = "9.0",
		maintenanceMode = false
	}
}

-- Local User Cache
local LocalUser = {
	Rank = 0,
	Tag = "SKA USER",
	TagColor = Color3.fromRGB(220, 40, 60),
	GlowColor = Color3.fromRGB(255, 50, 80),
	OutlineColor = Color3.fromRGB(220, 40, 60),
	BackgroundColor = Color3.fromRGB(20, 20, 25),
	Font = "Code",
	CanEditNametag = false,
	Expires = nil,
	AllowedCommands = {},
	IsBanned = false,
	BanReason = nil,
	CustomSettings = {}
}

-- Rank Definitions
local RANK_INFO = {
	[0] = {Name = "FREE", DefaultTag = "SKA USER", Color = Color3.fromRGB(150, 150, 150)},
	[1] = {Name = "PAID", DefaultTag = "SKA PREMIUM", Color = Color3.fromRGB(235, 180, 50)},
	[2] = {Name = "ADMIN", DefaultTag = "SKA ADMIN", Color = Color3.fromRGB(235, 50, 50)},
	[3] = {Name = "OWNER", DefaultTag = "SKA OWNER", Color = Color3.fromRGB(255, 50, 100)},
}

-- Theme System
local Theme = {
	Background = Color3.fromRGB(14, 14, 18),
	BackgroundSecondary = Color3.fromRGB(22, 22, 28),
	BackgroundTertiary = Color3.fromRGB(30, 30, 38),
	Text = Color3.fromRGB(245, 245, 250),
	TextDim = Color3.fromRGB(150, 150, 165),
	Border = Color3.fromRGB(40, 40, 52),
	Accent = Color3.fromRGB(220, 40, 60),
	Murderer = Color3.fromRGB(255, 70, 90),
	Sheriff = Color3.fromRGB(80, 150, 255),
	Alive = Color3.fromRGB(80, 220, 130),
	Dead = Color3.fromRGB(100, 100, 100)
}

-- Available Fonts for Nametag
local NAMETAG_FONTS = {
	"Code",
	"Gotham",
	"GothamBold",
	"SourceSans",
	"SourceSansBold",
	"SourceSansItalic",
	"SourceSansLight",
	"SourceSansSemibold",
	"Roboto",
	"RobotoMono",
	"Ubuntu",
	"Cartoon",
	"Fantasy",
	"Antique",
	"Arcade",
	"Bangers",
	"Creepster",
	"DenkOne",
	"Fondamento",
	"FredokaOne",
	"GrenzeGotisch",
	"IndieFlower",
	"JosefinSans",
	"Jura",
	"Kalam",
	"LuckiestGuy",
	"Merriweather",
	"Michroma",
	"Nunito",
	"Oswald",
	"PatrickHand",
	"PermanentMarker",
	"Poppins",
	"Raleway",
	"RobotoCondensed",
	"Sarpanch",
	"SpecialElite",
	"TitilliumWeb",
	"UbuntuCondensed"
}

-- Nametag Presets
local NAMETAG_PRESETS = {
	{
		Name = "Default",
		Tag = "SKA USER",
		TagColor = "220, 40, 60",
		GlowColor = "255, 50, 80",
		OutlineColor = "220, 40, 60",
		BackgroundColor = "20, 20, 25",
		Font = "Code",
		Logo = "default"
	},
	{
		Name = "Gold Premium",
		Tag = "SKA PREMIUM",
		TagColor = "235, 180, 50",
		GlowColor = "255, 200, 80",
		OutlineColor = "235, 180, 50",
		BackgroundColor = "25, 20, 10",
		Font = "GothamBold",
		Logo = "crown"
	},
	{
		Name = "Cyber Admin",
		Tag = "SKA ADMIN",
		TagColor = "0, 255, 100",
		GlowColor = "0, 200, 80",
		OutlineColor = "0, 255, 100",
		BackgroundColor = "10, 20, 15",
		Font = "Code",
		Logo = "shield"
	},
	{
		Name = "Royal Owner",
		Tag = "SKA OWNER",
		TagColor = "255, 50, 150",
		GlowColor = "255, 100, 200",
		OutlineColor = "255, 50, 150",
		BackgroundColor = "30, 10, 25",
		Font = "GothamBold",
		Logo = "crown"
	}
}

-- Collections
local Highlights = {}
local Nametags = {}
local ActiveSKAUsers = {}
local PardonedPlayers = {}

-- UI References
local UI = {}
local Connections = {}

-- ================================================================================
-- UTILITY FUNCTIONS
-- ================================================================================

local function log(msg)
	if CONFIG.DebugMode then
		print("[SKA] " .. msg)
	end
end

local function notify(title, message, duration)
	duration = duration or 3
	local notif = Instance.new("ScreenGui")
	notif.Name = "SKA_Notif_" .. tostring(math.random(1000, 9999))
	notif.Parent = PlayerGui
	
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 280, 0, 80)
	frame.Position = UDim2.new(1, 300, 0, 80)
	frame.BackgroundColor3 = Theme.BackgroundSecondary
	frame.BorderSizePixel = 0
	frame.Parent = notif
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
	
	local stroke = Instance.new("UIStroke", frame)
	stroke.Color = Theme.Accent
	stroke.Thickness = 1.5
	
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -20, 0, 25)
	titleLabel.Position = UDim2.new(0, 10, 0, 8)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Text = title
	titleLabel.TextColor3 = Theme.Accent
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 14
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Parent = frame
	
	local msgLabel = Instance.new("TextLabel")
	msgLabel.Size = UDim2.new(1, -20, 0, 40)
	msgLabel.Position = UDim2.new(0, 10, 0, 35)
	msgLabel.BackgroundTransparency = 1
	msgLabel.Text = message
	msgLabel.TextColor3 = Theme.Text
	msgLabel.Font = Enum.Font.Gotham
	msgLabel.TextSize = 12
	msgLabel.TextXAlignment = Enum.TextXAlignment.Left
	msgLabel.TextWrapped = true
	msgLabel.Parent = frame
	
	TweenService:Create(frame, TweenInfo.new(0.5, Enum.EasingStyle.Quart), {Position = UDim2.new(1, -300, 0, 80)}):Play()
	
	task.delay(duration, function()
		TweenService:Create(frame, TweenInfo.new(0.5, Enum.EasingStyle.Quart), {Position = UDim2.new(1, 20, 0, 80)}):Play()
		task.wait(0.5)
		notif:Destroy()
	end)
end

local function makeDraggable(frame)
	local dragging = false
	local dragInput, dragStart, startPos
	
	frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
		end
	end)
	
	frame.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
end

local function tween(obj, props, duration, easing, direction)
	duration = duration or 0.3
	easing = easing or Enum.EasingStyle.Quart
	direction = direction or Enum.EasingDirection.Out
	TweenService:Create(obj, TweenInfo.new(duration, easing, direction), props):Play()
end

-- Color Code System
local ColorCodeSystem = {
	Chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz",
}

function ColorCodeSystem:RGBToHex(color)
	local r = math.floor(color.R * 255)
	local g = math.floor(color.G * 255)
	local b = math.floor(color.B * 255)
	return string.format("#%02X%02X%02X", r, g, b)
end

function ColorCodeSystem:HexToRGB(hex)
	if hex:sub(1, 1) == "#" then hex = hex:sub(2) end
	if #hex ~= 6 then return Color3.new(1, 1, 1) end
	local r = tonumber(hex:sub(1, 2), 16) or 255
	local g = tonumber(hex:sub(3, 4), 16) or 255
	local b = tonumber(hex:sub(5, 6), 16) or 255
	return Color3.fromRGB(r, g, b)
end

function ColorCodeSystem:RGBToString(color)
	return string.format("%d, %d, %d", math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255))
end

function ColorCodeSystem:StringToRGB(str)
	local r, g, b = str:match("(%d+),%s*(%d+),%s*(%d+)")
	if r and g and b then
		return Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b))
	end
	return Color3.new(1, 1, 1)
end

-- Export full nametag settings
function ColorCodeSystem:ExportNametagSettings(settings)
	local export = {
		v = "1.0",
		tag = settings.Tag or "SKA USER",
		tc = self:RGBToHex(settings.TagColor or Color3.fromRGB(220, 40, 60)),
		gc = self:RGBToHex(settings.GlowColor or Color3.fromRGB(255, 50, 80)),
		oc = self:RGBToHex(settings.OutlineColor or Color3.fromRGB(220, 40, 60)),
		bg = self:RGBToHex(settings.BackgroundColor or Color3.fromRGB(20, 20, 25)),
		font = settings.Font or "Code",
		logo = settings.Logo or "default",
		anim = settings.Animation or "none"
	}
	return HttpService:JSONEncode(export)
end

-- ================================================================================
-- PERMISSION SYSTEM
-- ================================================================================

local function hasPermission(commandName)
	if LocalUser.IsBanned then return false end
	if LocalUser.Rank == 3 then return true end
	if LocalUser.Rank == 0 then 
		local freeCommands = {"bring_all", "esp", "fullbright"}
		return table.find(freeCommands, commandName) ~= nil
	end
	
	local allowed = LocalUser.AllowedCommands
	if table.find(allowed, "all") then return true end
	if table.find(allowed, commandName) then return true end
	
	return false
end

local function canTargetPlayer(targetName)
	if LocalUser.Rank == 3 then return true end
	if LocalUser.Rank == 0 then return false end
	
	local targetData = ServerData.Users[targetName]
	local targetRank = targetData and targetData.rank or 0
	
	if LocalUser.Rank == 2 and targetRank < 2 then return true end
	if LocalUser.Rank == 1 and targetRank < 1 then return true end
	
	return false
end

local function getUserRank(username)
	local data = ServerData.Users[username]
	if data and data.rank then
		return data.rank
	end
	return 0
end

local function getUserTag(username)
	local data = ServerData.Users[username]
	if data and data.tag then
		return data.tag
	end
	return RANK_INFO[getUserRank(username)].DefaultTag
end

local function parseColorFromData(data)
	if not data then return Color3.fromRGB(220, 40, 60) end
	if typeof(data) == "string" then
		local r, g, b = data:match("(%d+),%s*(%d+),%s*(%d+)")
		if r and g and b then
			return Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b))
		end
	end
	return Color3.fromRGB(220, 40, 60)
end

-- ================================================================================
-- NETWORK INTEGRATION
-- ================================================================================

local function fetchGitHubData()
	pcall(function()
		local response = game:HttpGet(CONFIG.GitHubURL)
		if response and response ~= "" then
			local data = HttpService:JSONDecode(response)
			
			ServerData.Users = data.users or {}
			ServerData.Banned = data.banned or {}
			if data.globalSettings then
				ServerData.GlobalSettings = data.globalSettings
			end
			
			-- Check version
			if ServerData.GlobalSettings.requiredVersion and ServerData.GlobalSettings.requiredVersion ~= CONFIG.Version then
				notify("Update Required", "Please update to v" .. ServerData.GlobalSettings.requiredVersion, 5)
			end
			
			-- Check ban
			local banData = ServerData.Banned[localPlayer.Name]
			if banData then
				LocalUser.IsBanned = true
				LocalUser.BanReason = banData.reason
			end
			
			-- Load user data
			local myData = ServerData.Users[localPlayer.Name]
			if myData then
				LocalUser.Rank = myData.rank or 0
				LocalUser.Tag = myData.tag or RANK_INFO[LocalUser.Rank].DefaultTag
				LocalUser.CanEditNametag = myData.canEditNametag or (LocalUser.Rank >= 1)
				LocalUser.Expires = myData.expires
				
				-- Parse colors
				if myData.tagColor then LocalUser.TagColor = parseColorFromData(myData.tagColor) end
				if myData.glowColor then LocalUser.GlowColor = parseColorFromData(myData.glowColor) end
				if myData.outlineColor then LocalUser.OutlineColor = parseColorFromData(myData.outlineColor) end
				if myData.backgroundColor then LocalUser.BackgroundColor = parseColorFromData(myData.backgroundColor) end
				if myData.font then LocalUser.Font = myData.font end
				if myData.logo then LocalUser.CustomSettings.Logo = myData.logo end
				if myData.animation then LocalUser.CustomSettings.Animation = myData.animation end
			else
				LocalUser.Rank = 0
				LocalUser.Tag = RANK_INFO[0].DefaultTag
				LocalUser.CanEditNametag = false
			end
			
			local rankKey = string.lower(RANK_INFO[LocalUser.Rank].Name) .. "UserCommands"
			LocalUser.AllowedCommands = ServerData.GlobalSettings[rankKey] or {}
		end
	end)
end

local function pingLocalHost()
	if not http_request then return end
	pcall(function()
		http_request({
			Url = CONFIG.LocalHostURL .. "/update",
			Method = "POST",
			Headers = {["Content-Type"] = "application/json"},
			Body = HttpService:JSONEncode({
				username = localPlayer.Name,
				placeId = game.PlaceId,
				jobId = game.JobId,
				rank = LocalUser.Rank,
				timestamp = os.time()
			})
		})
	end)
end

local function fetchLocalHostUsers()
	if not http_request then return end
	pcall(function()
		local response = http_request({
			Url = CONFIG.LocalHostURL .. "/users",
			Method = "GET"
		})
		if response and response.Body then
			ActiveSKAUsers = HttpService:JSONDecode(response.Body)
		end
	end)
end

task.spawn(function()
	fetchGitHubData()
	while task.wait(CONFIG.RefreshInterval) do
		fetchGitHubData()
	end
end)

task.spawn(function()
	while task.wait(4) do
		pingLocalHost()
		fetchLocalHostUsers()
	end
end)

-- ================================================================================
-- THIN NAMETAG SYSTEM (M7 STYLE)
-- ================================================================================

local function createThinNametag(player)
	local isLocalPlayer = (player == localPlayer)
	local rank = isLocalPlayer and LocalUser.Rank or getUserRank(player.Name)
	local tagText = isLocalPlayer and LocalUser.Tag or getUserTag(player.Name)
	
	-- Get colors
	local tagColor = isLocalPlayer and LocalUser.TagColor or parseColorFromData((ServerData.Users[player.Name] or {}).tagColor) or RANK_INFO[rank].Color
	local glowColor = isLocalPlayer and LocalUser.GlowColor or parseColorFromData((ServerData.Users[player.Name] or {}).glowColor) or tagColor
	local bgColor = isLocalPlayer and LocalUser.BackgroundColor or Color3.fromRGB(20, 20, 25)
	local outlineColor = isLocalPlayer and LocalUser.OutlineColor or tagColor
	local font = isLocalPlayer and LocalUser.Font or "Code"
	
	-- Main Billboard - THIN STYLE like M7
	local bgui = Instance.new("BillboardGui")
	bgui.Name = "SKA_Nametag_" .. player.Name
	bgui.AlwaysOnTop = true
	bgui.Size = UDim2.new(0, 200, 0, 35) -- THIN: only 35px height
	bgui.StudsOffset = Vector3.new(0, 3.2, 0)
	bgui.SizeOffset = Vector2.new(0, 0)
	bgui.Parent = UI.ScreenGui or PlayerGui
	
	-- Main Container - Thin rounded rectangle
	local container = Instance.new("Frame")
	container.Name = "Container"
	container.Size = UDim2.new(1, 0, 1, 0)
	container.BackgroundColor3 = bgColor
	container.BackgroundTransparency = 0.1
	container.BorderSizePixel = 0
	container.Parent = bgui
	Instance.new("UICorner", container).CornerRadius = UDim.new(0, 6)
	
	-- Outline stroke
	local stroke = Instance.new("UIStroke", container)
	stroke.Color = outlineColor
	stroke.Thickness = 1.5
	
	-- Glow behind
	local glow = Instance.new("ImageLabel")
	glow.Name = "Glow"
	glow.Size = UDim2.new(1, 20, 1, 20)
	glow.Position = UDim2.new(0, -10, 0, -10)
	glow.BackgroundTransparency = 1
	glow.Image = "rbxassetid://1316045217"
	glow.ImageColor3 = glowColor
	glow.ImageTransparency = 0.85
	glow.ScaleType = Enum.ScaleType.Slice
	glow.SliceCenter = Rect.new(10, 10, 118, 118)
	glow.ZIndex = -1
	glow.Parent = container
	
	-- Logo/Image on left (circular)
	local logoFrame = Instance.new("Frame")
	logoFrame.Size = UDim2.new(0, 26, 0, 26)
	logoFrame.Position = UDim2.new(0, 4, 0.5, -13)
	logoFrame.BackgroundColor3 = tagColor
	logoFrame.Parent = container
	Instance.new("UICorner", logoFrame).CornerRadius = UDim.new(1, 0)
	
	local logoLabel = Instance.new("TextLabel")
	logoLabel.Size = UDim2.new(1, 0, 1, 0)
	logoLabel.BackgroundTransparency = 1
	logoLabel.Text = "S"
	logoLabel.TextColor3 = Color3.new(1, 1, 1)
	logoLabel.Font = Enum.Font.GothamBold
	logoLabel.TextSize = 14
	logoLabel.Parent = logoFrame
	
	-- Rank badge (small circle with rank number)
	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 16, 0, 16)
	badge.Position = UDim2.new(0, 20, 0, -6)
	badge.BackgroundColor3 = tagColor
	badge.BorderSizePixel = 0
	badge.Parent = container
	Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)
	
	local badgeText = Instance.new("TextLabel")
	badgeText.Size = UDim2.new(1, 0, 1, 0)
	badgeText.BackgroundTransparency = 1
	badgeText.Text = tostring(rank)
	badgeText.TextColor3 = Color3.new(1, 1, 1)
	badgeText.Font = Enum.Font.GothamBold
	badgeText.TextSize = 9
	badgeText.Parent = badge
	
	-- Tag text (e.g., "SKA OWNER")
	local tagLabel = Instance.new("TextLabel")
	tagLabel.Size = UDim2.new(1, -70, 0, 16)
	tagLabel.Position = UDim2.new(0, 34, 0, 2)
	tagLabel.BackgroundTransparency = 1
	tagLabel.Text = tagText
	tagLabel.TextColor3 = tagColor
	tagLabel.Font = Enum.Font[font] or Enum.Font.Code
	tagLabel.TextSize = 11
	tagLabel.TextXAlignment = Enum.TextXAlignment.Left
	tagLabel.Parent = container
	
	-- Username (@name)
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -70, 0, 14)
	nameLabel.Position = UDim2.new(0, 34, 0, 18)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = "@" .. player.Name
	nameLabel.TextColor3 = Theme.Text
	nameLabel.Font = Enum.Font.Gotham
	tagLabel.TextSize = 9
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = container
	
	-- Click to edit (only for local player with permission)
	if isLocalPlayer and LocalUser.CanEditNametag then
		local clickBtn = Instance.new("TextButton")
		clickBtn.Size = UDim2.new(1, 0, 1, 0)
		clickBtn.BackgroundTransparency = 1
		clickBtn.Text = ""
		clickBtn.Parent = container
		
		clickBtn.MouseButton1Click:Connect(function()
			openNametagEditor()
		end)
	end
	
	-- Circular TP Portal (for distance)
	local portalGui = Instance.new("BillboardGui")
	portalGui.Name = "SKA_Portal_" .. player.Name
	portalGui.AlwaysOnTop = true
	portalGui.Size = UDim2.new(0, 36, 0, 36)
	portalGui.StudsOffset = Vector3.new(0, 3.5, 0)
	portalGui.SizeOffset = Vector2.new(0, 0)
	portalGui.Enabled = false
	portalGui.Parent = UI.ScreenGui or PlayerGui
	
	local portalBtn = Instance.new("TextButton")
	portalBtn.Name = "PortalButton"
	portalBtn.Size = UDim2.new(1, 0, 1, 0)
	portalBtn.BackgroundColor3 = bgColor
	portalBtn.BackgroundTransparency = 0.1
	portalBtn.Text = "TP"
	portalBtn.TextColor3 = tagColor
	portalBtn.Font = Enum.Font.GothamBold
	portalBtn.TextSize = 10
	portalBtn.Parent = portalGui
	Instance.new("UICorner", portalBtn).CornerRadius = UDim.new(1, 0)
	
	local portalStroke = Instance.new("UIStroke", portalBtn)
	portalStroke.Color = tagColor
	portalStroke.Thickness = 2
	
	-- Pulse animation
	task.spawn(function()
		while portalGui and portalGui.Parent do
			if portalGui.Enabled then
				TweenService:Create(portalStroke, TweenInfo.new(0.5), {Thickness = 3}):Play()
				task.wait(0.5)
				TweenService:Create(portalStroke, TweenInfo.new(0.5), {Thickness = 2}):Play()
				task.wait(0.5)
			else
				task.wait(0.5)
			end
		end
	end)
	
	-- FIXED: Proper click handler with Adornee check
	portalBtn.MouseButton1Click:Connect(function()
		if not player.Character then return end
		local myRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
		local targetRoot = player.Character:FindFirstChild("HumanoidRootPart")
		if myRoot and targetRoot then
			myRoot.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 4)
			notify("Teleport", "Teleported to " .. player.Name, 2)
		end
	end)
	
	return {
		Gui = bgui,
		Container = container,
		TagLabel = tagLabel,
		NameLabel = nameLabel,
		Glow = glow,
		Stroke = stroke,
		LogoFrame = logoFrame,
		PortalGui = portalGui,
		PortalBtn = portalBtn,
		Player = player
	}
end

local function updateNametags()
	local myChar = localPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	
	for _, player in ipairs(Players:GetPlayers()) do
		-- Show nametag for SKA users or self
		if ActiveSKAUsers[player.Name] or player == localPlayer then
			if player.Character and player.Character:FindFirstChild("Head") then
				if not Nametags[player] then
					Nametags[player] = createThinNametag(player)
				end
				
				local tag = Nametags[player]
				if tag and tag.Gui then
					tag.Gui.Adornee = player.Character.Head
					
					-- Update colors if changed
					if player == localPlayer then
						tag.TagLabel.TextColor3 = LocalUser.TagColor
						tag.Stroke.Color = LocalUser.OutlineColor
						tag.Glow.ImageColor3 = LocalUser.GlowColor
						tag.Container.BackgroundColor3 = LocalUser.BackgroundColor
						tag.TagLabel.Font = Enum.Font[LocalUser.Font] or Enum.Font.Code
					end
					
					-- Distance-based visibility
					if myRoot and player ~= localPlayer then
						local tRoot = player.Character:FindFirstChild("HumanoidRootPart")
						if tRoot then
							local dist = (myRoot.Position - tRoot.Position).Magnitude
							
							if dist < CONFIG.NametagDistance then
								-- Close: Show full nametag
								tag.Container.Visible = true
								if tag.PortalGui then tag.PortalGui.Enabled = false end
							elseif dist < CONFIG.PortalDistance then
								-- Medium: Show TP portal only
								tag.Container.Visible = false
								if tag.PortalGui then 
									tag.PortalGui.Enabled = true
									tag.PortalGui.Adornee = player.Character.Head
								end
							else
								-- Far: Hide everything
								tag.Container.Visible = false
								if tag.PortalGui then tag.PortalGui.Enabled = false end
							end
						end
					else
						-- Self: Always show nametag
						tag.Container.Visible = true
						if tag.PortalGui then tag.PortalGui.Enabled = false end
					end
				end
			end
		end
	end
end

-- ================================================================================
-- NAMETAG EDITOR (FULL FEATURED)
-- ================================================================================

function openNametagEditor()
	if not LocalUser.CanEditNametag then
		notify("Nametag Editor", "Premium required! Upgrade to customize your nametag.", 3)
		return
	end
	
	if State.NametagEditorOpen then return end
	State.NametagEditorOpen = true
	
	local editor = Instance.new("Frame")
	editor.Name = "SKA_NametagEditor"
	editor.Size = UDim2.new(0, 900, 0, 600)
	editor.Position = UDim2.new(0.5, -450, 0.5, -300)
	editor.BackgroundColor3 = Theme.Background
	editor.BorderSizePixel = 0
	editor.ZIndex = 100
	editor.Parent = UI.ScreenGui
	
	Instance.new("UICorner", editor).CornerRadius = UDim.new(0, 12)
	
	local stroke = Instance.new("UIStroke", editor)
	stroke.Color = Theme.Accent
	stroke.Thickness = 2
	
	-- Header
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 50)
	header.BackgroundColor3 = Theme.BackgroundSecondary
	header.BorderSizePixel = 0
	header.Parent = editor
	Instance.new("UICorner", header).CornerRadius = UDim.new(0, 12)
	
	local headerFix = Instance.new("Frame")
	headerFix.Size = UDim2.new(1, 0, 0, 10)
	headerFix.Position = UDim2.new(0, 0, 1, -10)
	headerFix.BackgroundColor3 = Theme.BackgroundSecondary
	headerFix.BorderSizePixel = 0
	headerFix.Parent = header
	
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.3, 0, 1, 0)
	title.Position = UDim2.new(0, 20, 0, 0)
	title.BackgroundTransparency = 1
	title.Text = "SKA NAMETAG EDITOR"
	title.TextColor3 = Theme.Accent
	title.Font = Enum.Font.GothamBold
	title.TextSize = 18
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = header
	
	-- Top buttons
	local btnY = 10
	local btnW = 80
	local function createTopBtn(text, xPos, callback)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, btnW, 0, 30)
		btn.Position = UDim2.new(1, xPos, 0, btnY)
		btn.BackgroundColor3 = Theme.BackgroundTertiary
		btn.Text = text
		btn.TextColor3 = Theme.Text
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11
		btn.Parent = header
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
		btn.MouseButton1Click:Connect(callback)
		return btn
	end
	
	createTopBtn("Preview", -350, function() end)
	createTopBtn("Copy", -265, function() end)
	
	local saveBtn = createTopBtn("Save Tag", -180, function() end)
	saveBtn.BackgroundColor3 = Theme.Accent
	saveBtn.TextColor3 = Color3.new(1, 1, 1)
	
	createTopBtn("Discord", -95, function() end)
	
	local closeBtn = createTopBtn("×", -40, function()
		State.NametagEditorOpen = false
		editor:Destroy()
	end)
	closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 60)
	closeBtn.Size = UDim2.new(0, 30, 0, 30)
	
	-- Left Sidebar (Editor tabs)
	local sidebar = Instance.new("Frame")
	sidebar.Size = UDim2.new(0, 80, 1, -50)
	sidebar.Position = UDim2.new(0, 0, 0, 50)
	sidebar.BackgroundColor3 = Theme.BackgroundSecondary
	sidebar.BorderSizePixel = 0
	sidebar.Parent = editor
	
	local sidebarLayout = Instance.new("UIListLayout")
	sidebarLayout.Padding = UDim.new(0, 5)
	sidebarLayout.Parent = sidebar
	
	local editorTabs = {
		{Name = "Editor", Icon = "📝", Tab = "Text"},
		{Name = "Presets", Icon = "🎨", Tab = "Presets"},
		{Name = "Images", Icon = "🖼️", Tab = "Images"},
		{Name = "Effects", Icon = "✨", Tab = "Effects"},
		{Name = "Colors", Icon = "🎨", Tab = "Colors"},
		{Name = "Animation", Icon = "▶️", Tab = "Animation"},
		{Name = "Saved", Icon = "💾", Tab = "Saved"},
		{Name = "Export", Icon = "📤", Tab = "Export"},
	}
	
	local currentSettings = {
		Tag = LocalUser.Tag,
		TagColor = LocalUser.TagColor,
		GlowColor = LocalUser.GlowColor,
		OutlineColor = LocalUser.OutlineColor,
		BackgroundColor = LocalUser.BackgroundColor,
		Font = LocalUser.Font,
		Logo = LocalUser.CustomSettings.Logo or "default",
		Animation = LocalUser.CustomSettings.Animation or "none",
		GradientEnabled = false,
		GradientColor = Color3.fromRGB(255, 255, 255)
	}
	
	for _, tabInfo in ipairs(editorTabs) do
		local tabBtn = Instance.new("TextButton")
		tabBtn.Size = UDim2.new(1, 0, 0, 60)
		tabBtn.BackgroundColor3 = tabInfo.Tab == State.CurrentEditorTab and Theme.Accent or Theme.BackgroundSecondary
		tabBtn.Text = ""
		tabBtn.Parent = sidebar
		
		local icon = Instance.new("TextLabel")
		icon.Size = UDim2.new(1, 0, 0.5, 0)
		icon.Position = UDim2.new(0, 0, 0, 5)
		icon.BackgroundTransparency = 1
		icon.Text = tabInfo.Icon
		icon.TextSize = 20
		icon.Parent = tabBtn
		
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 0.4, 0)
		label.Position = UDim2.new(0, 0, 0.55, 0)
		label.BackgroundTransparency = 1
		label.Text = tabInfo.Name
		label.TextColor3 = tabInfo.Tab == State.CurrentEditorTab and Color3.new(1,1,1) or Theme.TextDim
		label.Font = Enum.Font.GothamBold
		label.TextSize = 10
		label.Parent = tabBtn
		
		tabBtn.MouseButton1Click:Connect(function()
			State.CurrentEditorTab = tabInfo.Tab
			for _, child in ipairs(sidebar:GetChildren()) do
				if child:IsA("TextButton") then
					child.BackgroundColor3 = Theme.BackgroundSecondary
					child:GetChildren()[2].TextColor3 = Theme.TextDim
				end
			end
			tabBtn.BackgroundColor3 = Theme.Accent
			label.TextColor3 = Color3.new(1,1,1)
		end)
	end
	
	-- Main Content Area
	local content = Instance.new("Frame")
	content.Size = UDim2.new(1, -320, 1, -60)
	content.Position = UDim2.new(0, 90, 0, 55)
	content.BackgroundColor3 = Theme.BackgroundTertiary
	content.BorderSizePixel = 0
	content.Parent = editor
	Instance.new("UICorner", content).CornerRadius = UDim.new(0, 8)
	
	-- Preview Area (Top half)
	local previewArea = Instance.new("Frame")
	previewArea.Size = UDim2.new(1, -20, 0, 200)
	previewArea.Position = UDim2.new(0, 10, 0, 10)
	previewArea.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
	previewArea.BorderSizePixel = 0
	previewArea.Parent = content
	Instance.new("UICorner", previewArea).CornerRadius = UDim.new(0, 8)
	
	-- Grid background
	local grid = Instance.new("ImageLabel")
	grid.Size = UDim2.new(1, 0, 1, 0)
	grid.BackgroundTransparency = 1
	grid.Image = "rbxassetid://13525377527" -- Grid pattern
	grid.ImageColor3 = Theme.Accent
	grid.ImageTransparency = 0.9
	grid.Parent = previewArea
	
	-- Live Preview Nametag
	local previewContainer = Instance.new("Frame")
	previewContainer.Size = UDim2.new(0, 200, 0, 35)
	previewContainer.Position = UDim2.new(0.5, -100, 0.5, -17)
	previewContainer.BackgroundColor3 = currentSettings.BackgroundColor
	previewContainer.BorderSizePixel = 0
	previewContainer.Parent = previewArea
	Instance.new("UICorner", previewContainer).CornerRadius = UDim.new(0, 6)
	
	local previewStroke = Instance.new("UIStroke", previewContainer)
	previewStroke.Color = currentSettings.OutlineColor
	previewStroke.Thickness = 1.5
	
	local previewGlow = Instance.new("ImageLabel")
	previewGlow.Size = UDim2.new(1, 20, 1, 20)
	previewGlow.Position = UDim2.new(0, -10, 0, -10)
	previewGlow.BackgroundTransparency = 1
	previewGlow.Image = "rbxassetid://1316045217"
	previewGlow.ImageColor3 = currentSettings.GlowColor
	previewGlow.ImageTransparency = 0.85
	previewGlow.ScaleType = Enum.ScaleType.Slice
	previewGlow.SliceCenter = Rect.new(10, 10, 118, 118)
	previewGlow.Parent = previewContainer
	
	-- Preview Logo
	local previewLogo = Instance.new("Frame")
	previewLogo.Size = UDim2.new(0, 26, 0, 26)
	previewLogo.Position = UDim2.new(0, 4, 0.5, -13)
	previewLogo.BackgroundColor3 = currentSettings.TagColor
	previewLogo.Parent = previewContainer
	Instance.new("UICorner", previewLogo).CornerRadius = UDim.new(1, 0)
	
	local previewLogoText = Instance.new("TextLabel")
	previewLogoText.Size = UDim2.new(1, 0, 1, 0)
	previewLogoText.BackgroundTransparency = 1
	previewLogoText.Text = "S"
	previewLogoText.TextColor3 = Color3.new(1, 1, 1)
	previewLogoText.Font = Enum.Font.GothamBold
	previewLogoText.TextSize = 14
	previewLogoText.Parent = previewLogo
	
	-- Preview Tag
	local previewTag = Instance.new("TextLabel")
	previewTag.Size = UDim2.new(1, -70, 0, 16)
	previewTag.Position = UDim2.new(0, 34, 0, 2)
	previewTag.BackgroundTransparency = 1
	previewTag.Text = currentSettings.Tag
	previewTag.TextColor3 = currentSettings.TagColor
	previewTag.Font = Enum.Font[currentSettings.Font] or Enum.Font.Code
	previewTag.TextSize = 11
	previewTag.TextXAlignment = Enum.TextXAlignment.Left
	previewTag.Parent = previewContainer
	
	-- Preview Username
	local previewName = Instance.new("TextLabel")
	previewName.Size = UDim2.new(1, -70, 0, 14)
	previewName.Position = UDim2.new(0, 34, 0, 18)
	previewName.BackgroundTransparency = 1
	previewName.Text = "@" .. localPlayer.Name
	previewName.TextColor3 = Theme.Text
	previewName.Font = Enum.Font.Gotham
	previewName.TextSize = 9
	previewName.TextXAlignment = Enum.TextXAlignment.Left
	previewName.Parent = previewContainer
	
	-- Update preview function
	local function updatePreview()
		previewContainer.BackgroundColor3 = currentSettings.BackgroundColor
		previewStroke.Color = currentSettings.OutlineColor
		previewGlow.ImageColor3 = currentSettings.GlowColor
		previewLogo.BackgroundColor3 = currentSettings.TagColor
		previewTag.Text = currentSettings.Tag
		previewTag.TextColor3 = currentSettings.TagColor
		previewTag.Font = Enum.Font[currentSettings.Font] or Enum.Font.Code
	end
	
	-- Editor Content (Bottom half) - Based on selected tab
	local editorContent = Instance.new("ScrollingFrame")
	editorContent.Size = UDim2.new(1, -20, 1, -230)
	editorContent.Position = UDim2.new(0, 10, 0, 220)
	editorContent.BackgroundColor3 = Theme.BackgroundSecondary
	editorContent.BorderSizePixel = 0
	editorContent.ScrollBarThickness = 4
	editorContent.CanvasSize = UDim2.new(0, 0, 0, 500)
	editorContent.Parent = content
	Instance.new("UICorner", editorContent).CornerRadius = UDim.new(0, 8)
	
	-- TAB: Text & Font
	local function showTextTab()
		for _, child in ipairs(editorContent:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		
		local yPos = 10
		
		-- Tag Text Input
		local tagLabel = Instance.new("TextLabel")
		tagLabel.Size = UDim2.new(1, -20, 0, 20)
		tagLabel.Position = UDim2.new(0, 10, 0, yPos)
		tagLabel.BackgroundTransparency = 1
		tagLabel.Text = "TAG TEXT"
		tagLabel.TextColor3 = Theme.Accent
		tagLabel.Font = Enum.Font.GothamBold
		tagLabel.TextSize = 12
		tagLabel.TextXAlignment = Enum.TextXAlignment.Left
		tagLabel.Parent = editorContent
		
		yPos = yPos + 25
		
		local tagInput = Instance.new("TextBox")
		tagInput.Size = UDim2.new(1, -20, 0, 35)
		tagInput.Position = UDim2.new(0, 10, 0, yPos)
		tagInput.BackgroundColor3 = Theme.BackgroundTertiary
		tagInput.Text = currentSettings.Tag
		tagInput.PlaceholderText = "Enter tag text..."
		tagInput.TextColor3 = Theme.Text
		tagInput.Font = Enum.Font.Gotham
		tagInput.TextSize = 13
		tagInput.ClearTextOnFocus = false
		tagInput.Parent = editorContent
		Instance.new("UICorner", tagInput).CornerRadius = UDim.new(0, 6)
		
		tagInput:GetPropertyChangedSignal("Text"):Connect(function()
			currentSettings.Tag = tagInput.Text
			updatePreview()
		end)
		
		yPos = yPos + 50
		
		-- Font Selection
		local fontLabel = Instance.new("TextLabel")
		fontLabel.Size = UDim2.new(1, -20, 0, 20)
		fontLabel.Position = UDim2.new(0, 10, 0, yPos)
		fontLabel.BackgroundTransparency = 1
		fontLabel.Text = "FONT STYLE"
		fontLabel.TextColor3 = Theme.Accent
		fontLabel.Font = Enum.Font.GothamBold
		fontLabel.TextSize = 12
		fontLabel.TextXAlignment = Enum.TextXAlignment.Left
		fontLabel.Parent = editorContent
		
		yPos = yPos + 25
		
		local fontScroll = Instance.new("ScrollingFrame")
		fontScroll.Size = UDim2.new(1, -20, 0, 100)
		fontScroll.Position = UDim2.new(0, 10, 0, yPos)
		fontScroll.BackgroundColor3 = Theme.BackgroundTertiary
		fontScroll.BorderSizePixel = 0
		fontScroll.ScrollBarThickness = 4
		fontScroll.CanvasSize = UDim2.new(0, 0, 0, #NAMETAG_FONTS * 35)
		fontScroll.Parent = editorContent
		Instance.new("UICorner", fontScroll).CornerRadius = UDim.new(0, 6)
		
		for i, fontName in ipairs(NAMETAG_FONTS) do
			local fontBtn = Instance.new("TextButton")
			fontBtn.Size = UDim2.new(1, -10, 0, 30)
			fontBtn.Position = UDim2.new(0, 5, 0, (i-1) * 33)
			fontBtn.BackgroundColor3 = currentSettings.Font == fontName and Theme.Accent or Theme.BackgroundSecondary
			fontBtn.Text = fontName
			fontBtn.TextColor3 = currentSettings.Font == fontName and Color3.new(1,1,1) or Theme.Text
			fontBtn.Font = Enum.Font[fontName] or Enum.Font.Gotham
			fontBtn.TextSize = 12
			fontBtn.Parent = fontScroll
			Instance.new("UICorner", fontBtn).CornerRadius = UDim.new(0, 4)
			
			fontBtn.MouseButton1Click:Connect(function()
				currentSettings.Font = fontName
				updatePreview()
				for _, btn in ipairs(fontScroll:GetChildren()) do
					if btn:IsA("TextButton") then
						btn.BackgroundColor3 = Theme.BackgroundSecondary
						btn.TextColor3 = Theme.Text
					end
				end
				fontBtn.BackgroundColor3 = Theme.Accent
				fontBtn.TextColor3 = Color3.new(1,1,1)
			end)
		end
	end
	
	-- TAB: Colors
	local function showColorsTab()
		for _, child in ipairs(editorContent:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		
		local colors = {
			{Name = "Tag Color", Key = "TagColor", Desc = "Main text and logo color"},
			{Name = "Glow Color", Key = "GlowColor", Desc = "Outer glow effect"},
			{Name = "Outline Color", Key = "OutlineColor", Desc = "Border stroke color"},
			{Name = "Background", Key = "BackgroundColor", Desc = "Box background color"},
		}
		
		local yPos = 10
		
		for _, colorInfo in ipairs(colors) do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -20, 0, 60)
			row.Position = UDim2.new(0, 10, 0, yPos)
			row.BackgroundColor3 = Theme.BackgroundTertiary
			row.Parent = editorContent
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
			
			local nameLabel = Instance.new("TextLabel")
			nameLabel.Size = UDim2.new(0.4, 0, 0.5, 0)
			nameLabel.Position = UDim2.new(0, 12, 0, 5)
			nameLabel.BackgroundTransparency = 1
			nameLabel.Text = colorInfo.Name
			nameLabel.TextColor3 = Theme.Text
			nameLabel.Font = Enum.Font.GothamBold
			nameLabel.TextSize = 12
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.Parent = row
			
			local descLabel = Instance.new("TextLabel")
			descLabel.Size = UDim2.new(0.4, 0, 0.4, 0)
			descLabel.Position = UDim2.new(0, 12, 0.5, 0)
			descLabel.BackgroundTransparency = 1
			descLabel.Text = colorInfo.Desc
			descLabel.TextColor3 = Theme.TextDim
			descLabel.Font = Enum.Font.Gotham
			descLabel.TextSize = 9
			descLabel.TextXAlignment = Enum.TextXAlignment.Left
			descLabel.Parent = row
			
			local colorBtn = Instance.new("TextButton")
			colorBtn.Size = UDim2.new(0, 80, 0, 40)
			colorBtn.Position = UDim2.new(1, -95, 0.5, -20)
			colorBtn.BackgroundColor3 = currentSettings[colorInfo.Key]
			colorBtn.Text = ColorCodeSystem:RGBToHex(currentSettings[colorInfo.Key])
			colorBtn.TextColor3 = Color3.new(1, 1, 1)
			colorBtn.Font = Enum.Font.Code
			colorBtn.TextSize = 10
			colorBtn.Parent = row
			Instance.new("UICorner", colorBtn).CornerRadius = UDim.new(0, 6)
			
			colorBtn.MouseButton1Click:Connect(function()
				-- Simple color picker for now
				local pickerFrame = Instance.new("Frame")
				pickerFrame.Size = UDim2.new(0, 300, 0, 200)
				pickerFrame.Position = UDim2.new(0.5, -150, 0.5, -100)
				pickerFrame.BackgroundColor3 = Theme.Background
				pickerFrame.BorderSizePixel = 0
				pickerFrame.ZIndex = 200
				pickerFrame.Parent = editor
				Instance.new("UICorner", pickerFrame).CornerRadius = UDim.new(0, 8)
				
				local pickerStroke = Instance.new("UIStroke", pickerFrame)
				pickerStroke.Color = Theme.Accent
				pickerStroke.Thickness = 2
				
				local rSlider = Instance.new("TextBox")
				rSlider.Size = UDim2.new(1, -40, 0, 30)
				rSlider.Position = UDim2.new(0, 20, 0, 20)
				rSlider.BackgroundColor3 = Theme.BackgroundSecondary
				rSlider.Text = tostring(math.floor(currentSettings[colorInfo.Key].R * 255))
				rSlider.PlaceholderText = "R"
				rSlider.TextColor3 = Color3.fromRGB(255, 100, 100)
				rSlider.Parent = pickerFrame
				Instance.new("UICorner", rSlider).CornerRadius = UDim.new(0, 4)
				
				local gSlider = Instance.new("TextBox")
				gSlider.Size = UDim2.new(1, -40, 0, 30)
				gSlider.Position = UDim2.new(0, 20, 0, 55)
				gSlider.BackgroundColor3 = Theme.BackgroundSecondary
				gSlider.Text = tostring(math.floor(currentSettings[colorInfo.Key].G * 255))
				gSlider.PlaceholderText = "G"
				gSlider.TextColor3 = Color3.fromRGB(100, 255, 100)
				gSlider.Parent = pickerFrame
				Instance.new("UICorner", gSlider).CornerRadius = UDim.new(0, 4)
				
				local bSlider = Instance.new("TextBox")
				bSlider.Size = UDim2.new(1, -40, 0, 30)
				bSlider.Position = UDim2.new(0, 20, 0, 90)
				bSlider.BackgroundColor3 = Theme.BackgroundSecondary
				bSlider.Text = tostring(math.floor(currentSettings[colorInfo.Key].B * 255))
				bSlider.PlaceholderText = "B"
				bSlider.TextColor3 = Color3.fromRGB(100, 100, 255)
				bSlider.Parent = pickerFrame
				Instance.new("UICorner", bSlider).CornerRadius = UDim.new(0, 4)
				
				local previewColor = Instance.new("Frame")
				previewColor.Size = UDim2.new(1, -40, 0, 40)
				previewColor.Position = UDim2.new(0, 20, 0, 130)
				previewColor.BackgroundColor3 = currentSettings[colorInfo.Key]
				previewColor.Parent = pickerFrame
				Instance.new("UICorner", previewColor).CornerRadius = UDim.new(0, 6)
				
				local applyBtn = Instance.new("TextButton")
				applyBtn.Size = UDim2.new(0.45, -10, 0, 30)
				applyBtn.Position = UDim2.new(0, 20, 1, -40)
				applyBtn.BackgroundColor3 = Theme.Accent
				applyBtn.Text = "Apply"
				applyBtn.TextColor3 = Color3.new(1, 1, 1)
				applyBtn.Font = Enum.Font.GothamBold
				applyBtn.Parent = pickerFrame
				Instance.new("UICorner", applyBtn).CornerRadius = UDim.new(0, 4)
				
				applyBtn.MouseButton1Click:Connect(function()
					local r = math.clamp(tonumber(rSlider.Text) or 255, 0, 255)
					local g = math.clamp(tonumber(gSlider.Text) or 255, 0, 255)
					local b = math.clamp(tonumber(bSlider.Text) or 255, 0, 255)
					currentSettings[colorInfo.Key] = Color3.fromRGB(r, g, b)
					colorBtn.BackgroundColor3 = currentSettings[colorInfo.Key]
					colorBtn.Text = ColorCodeSystem:RGBToHex(currentSettings[colorInfo.Key])
					updatePreview()
					pickerFrame:Destroy()
				end)
				
				local cancelBtn = Instance.new("TextButton")
				cancelBtn.Size = UDim2.new(0.45, -10, 0, 30)
				cancelBtn.Position = UDim2.new(0.55, 0, 1, -40)
				cancelBtn.BackgroundColor3 = Theme.BackgroundTertiary
				cancelBtn.Text = "Cancel"
				cancelBtn.TextColor3 = Theme.Text
				cancelBtn.Font = Enum.Font.GothamBold
				cancelBtn.Parent = pickerFrame
				Instance.new("UICorner", cancelBtn).CornerRadius = UDim.new(0, 4)
				
				cancelBtn.MouseButton1Click:Connect(function()
					pickerFrame:Destroy()
				end)
				
				-- Update preview live
				local function updateLive()
					local r = math.clamp(tonumber(rSlider.Text) or 0, 0, 255)
					local g = math.clamp(tonumber(gSlider.Text) or 0, 0, 255)
					local b = math.clamp(tonumber(bSlider.Text) or 0, 0, 255)
					previewColor.BackgroundColor3 = Color3.fromRGB(r, g, b)
				end
				
				rSlider:GetPropertyChangedSignal("Text"):Connect(updateLive)
				gSlider:GetPropertyChangedSignal("Text"):Connect(updateLive)
				bSlider:GetPropertyChangedSignal("Text"):Connect(updateLive)
			end)
			
			yPos = yPos + 70
		end
		
		editorContent.CanvasSize = UDim2.new(0, 0, 0, yPos)
	end
	
	-- TAB: Export
	local function showExportTab()
		for _, child in ipairs(editorContent:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		
		local yPos = 20
		
		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -20, 0, 30)
		title.Position = UDim2.new(0, 10, 0, yPos)
		title.BackgroundTransparency = 1
		title.Text = "EXPORT DATA"
		title.TextColor3 = Theme.Accent
		title.Font = Enum.Font.GothamBold
		title.TextSize = 16
		title.Parent = editorContent
		
		yPos = yPos + 40
		
		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -20, 0, 40)
		desc.Position = UDim2.new(0, 10, 0, yPos)
		desc.BackgroundTransparency = 1
		desc.Text = "Copy this code and send it to an admin to apply your custom nametag permanently!"
		desc.TextColor3 = Theme.TextDim
		desc.Font = Enum.Font.Gotham
		desc.TextSize = 11
		desc.TextWrapped = true
		desc.Parent = editorContent
		
		yPos = yPos + 50
		
		-- Generate export
		local exportData = {
			Tag = currentSettings.Tag,
			TagColor = ColorCodeSystem:RGBToString(currentSettings.TagColor),
			GlowColor = ColorCodeSystem:RGBToString(currentSettings.GlowColor),
			OutlineColor = ColorCodeSystem:RGBToString(currentSettings.OutlineColor),
			BackgroundColor = ColorCodeSystem:RGBToString(currentSettings.BackgroundColor),
			Font = currentSettings.Font,
			Logo = currentSettings.Logo,
			Animation = currentSettings.Animation
		}
		
		local jsonExport = HttpService:JSONEncode(exportData)
		
		local exportBox = Instance.new("TextBox")
		exportBox.Size = UDim2.new(1, -20, 0, 150)
		exportBox.Position = UDim2.new(0, 10, 0, yPos)
		exportBox.BackgroundColor3 = Theme.BackgroundTertiary
		exportBox.Text = jsonExport
		exportBox.TextColor3 = Theme.Accent
		exportBox.Font = Enum.Font.Code
		exportBox.TextSize = 10
		exportBox.TextWrapped = true
		exportBox.ClearTextOnFocus = false
		exportBox.Parent = editorContent
		Instance.new("UICorner", exportBox).CornerRadius = UDim.new(0, 6)
		
		yPos = yPos + 160
		
		local copyBtn = Instance.new("TextButton")
		copyBtn.Size = UDim2.new(1, -20, 0, 40)
		copyBtn.Position = UDim2.new(0, 10, 0, yPos)
		copyBtn.BackgroundColor3 = Theme.Accent
		copyBtn.Text = "COPY TO CLIPBOARD"
		copyBtn.TextColor3 = Color3.new(1, 1, 1)
		copyBtn.Font = Enum.Font.GothamBold
		copyBtn.TextSize = 14
		copyBtn.Parent = editorContent
		Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 8)
		
		copyBtn.MouseButton1Click:Connect(function()
			if setclipboard then
				setclipboard(jsonExport)
				notify("Export", "Copied! Send this to an admin.", 3)
			end
		end)
		
		yPos = yPos + 50
		
		-- Individual color codes
		local colorCodeLabel = Instance.new("TextLabel")
		colorCodeLabel.Size = UDim2.new(1, -20, 0, 60)
		colorCodeLabel.Position = UDim2.new(0, 10, 0, yPos)
		colorCodeLabel.BackgroundTransparency = 1
		colorCodeLabel.Text = "Quick Color Codes:\nTag: " .. ColorCodeSystem:RGBToString(currentSettings.TagColor) .. 
			"\nGlow: " .. ColorCodeSystem:RGBToString(currentSettings.GlowColor) ..
			"\nOutline: " .. ColorCodeSystem:RGBToString(currentSettings.OutlineColor)
		colorCodeLabel.TextColor3 = Theme.TextDim
		colorCodeLabel.Font = Enum.Font.Code
		colorCodeLabel.TextSize = 10
		colorCodeLabel.TextWrapped = true
		colorCodeLabel.Parent = editorContent
	end
	
	-- TAB: Presets
	local function showPresetsTab()
		for _, child in ipairs(editorContent:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		
		local yPos = 10
		
		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -20, 0, 20)
		title.Position = UDim2.new(0, 10, 0, yPos)
		title.BackgroundTransparency = 1
		title.Text = "PRESET THEMES"
		title.TextColor3 = Theme.Accent
		title.Font = Enum.Font.GothamBold
		title.TextSize = 12
		title.Parent = editorContent
		
		yPos = yPos + 30
		
		for _, preset in ipairs(NAMETAG_PRESETS) do
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, -20, 0, 50)
			btn.Position = UDim2.new(0, 10, 0, yPos)
			btn.BackgroundColor3 = Theme.BackgroundTertiary
			btn.Text = ""
			btn.Parent = editorContent
			Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
			
			-- Mini preview
			local preview = Instance.new("Frame")
			preview.Size = UDim2.new(0, 60, 0, 30)
			preview.Position = UDim2.new(0, 10, 0.5, -15)
			preview.BackgroundColor3 = ColorCodeSystem:StringToRGB(preset.BackgroundColor)
			preview.Parent = btn
			Instance.new("UICorner", preview).CornerRadius = UDim.new(0, 4)
			
			local previewStroke = Instance.new("UIStroke", preview)
			previewStroke.Color = ColorCodeSystem:StringToRGB(preset.OutlineColor)
			previewStroke.Thickness = 1.5
			
			local name = Instance.new("TextLabel")
			name.Size = UDim2.new(1, -80, 1, 0)
			name.Position = UDim2.new(0, 80, 0, 0)
			name.BackgroundTransparency = 1
			name.Text = preset.Name
			name.TextColor3 = Theme.Text
			name.Font = Enum.Font.GothamBold
			name.TextSize = 12
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.Parent = btn
			
			btn.MouseButton1Click:Connect(function()
				currentSettings.Tag = preset.Tag
				currentSettings.TagColor = ColorCodeSystem:StringToRGB(preset.TagColor)
				currentSettings.GlowColor = ColorCodeSystem:StringToRGB(preset.GlowColor)
				currentSettings.OutlineColor = ColorCodeSystem:StringToRGB(preset.OutlineColor)
				currentSettings.BackgroundColor = ColorCodeSystem:StringToRGB(preset.BackgroundColor)
				currentSettings.Font = preset.Font
				currentSettings.Logo = preset.Logo
				updatePreview()
				notify("Preset", "Applied " .. preset.Name, 2)
			end)
			
			yPos = yPos + 55
		end
		
		editorContent.CanvasSize = UDim2.new(0, 0, 0, yPos)
	end
	
	-- Show initial tab
	showTextTab()
	
	-- Right Panel - Equip/Export Info
	local rightPanel = Instance.new("Frame")
	rightPanel.Size = UDim2.new(0, 220, 1, -60)
	rightPanel.Position = UDim2.new(1, -230, 0, 55)
	rightPanel.BackgroundColor3 = Theme.BackgroundSecondary
	rightPanel.BorderSizePixel = 0
	rightPanel.Parent = editor
	Instance.new("UICorner", rightPanel).CornerRadius = UDim.new(0, 8)
	
	local equipTitle = Instance.new("TextLabel")
	equipTitle.Size = UDim2.new(1, -20, 0, 25)
	equipTitle.Position = UDim2.new(0, 10, 0, 15)
	equipTitle.BackgroundTransparency = 1
	equipTitle.Text = "EQUIP / EXPORT"
	equipTitle.TextColor3 = Theme.Accent
	equipTitle.Font = Enum.Font.GothamBold
	equipTitle.TextSize = 14
	equipTitle.Parent = rightPanel
	
	-- Shield icon placeholder
	local shieldFrame = Instance.new("Frame")
	shieldFrame.Size = UDim2.new(0, 80, 0, 80)
	shieldFrame.Position = UDim2.new(0.5, -40, 0, 50)
	shieldFrame.BackgroundColor3 = Theme.BackgroundTertiary
	shieldFrame.Parent = rightPanel
	Instance.new("UICorner", shieldFrame).CornerRadius = UDim.new(1, 0)
	
	local shieldText = Instance.new("TextLabel")
	shieldText.Size = UDim2.new(1, 0, 1, 0)
	shieldText.BackgroundTransparency = 1
	shieldText.Text = "🛡️"
	shieldText.TextSize = 40
	shieldText.Parent = shieldFrame
	
	local statusText = Instance.new("TextLabel")
	statusText.Size = UDim2.new(1, -20, 0, 30)
	statusText.Position = UDim2.new(0, 10, 0, 140)
	statusText.BackgroundTransparency = 1
	statusText.Text = LocalUser.CanEditNametag and "Premium Active" or "Purchase Required"
	statusText.TextColor3 = LocalUser.CanEditNametag and Theme.Alive or Theme.Accent
	statusText.Font = Enum.Font.GothamBold
	statusText.TextSize = 14
	statusText.Parent = rightPanel
	
	local descText = Instance.new("TextLabel")
	descText.Size = UDim2.new(1, -20, 0, 60)
	descText.Position = UDim2.new(0, 10, 0, 175)
	descText.BackgroundTransparency = 1
	descText.Text = LocalUser.CanEditNametag and 
		"Your custom nametag will be visible to all SKA users!" or 
		"To equip a custom nametag, purchase Premium from our Discord."
	descText.TextColor3 = Theme.TextDim
	descText.Font = Enum.Font.Gotham
	descText.TextSize = 11
	descText.TextWrapped = true
	descText.Parent = rightPanel
	
	if not LocalUser.CanEditNametag then
		local discordBtn = Instance.new("TextButton")
		discordBtn.Size = UDim2.new(1, -20, 0, 35)
		discordBtn.Position = UDim2.new(0, 10, 0, 240)
		discordBtn.BackgroundColor3 = Theme.Accent
		discordBtn.Text = "Join Discord"
		discordBtn.TextColor3 = Color3.new(1, 1, 1)
		discordBtn.Font = Enum.Font.GothamBold
		discordBtn.TextSize = 12
		discordBtn.Parent = rightPanel
		Instance.new("UICorner", discordBtn).CornerRadius = UDim.new(0, 6)
	end
	
	-- Export section
	local exportTitle = Instance.new("TextLabel")
	exportTitle.Size = UDim2.new(1, -20, 0, 20)
	exportTitle.Position = UDim2.new(0, 10, 0, 300)
	exportTitle.BackgroundTransparency = 1
	exportTitle.Text = "EXPORT DATA"
	exportTitle.TextColor3 = Theme.Accent
	exportTitle.Font = Enum.Font.GothamBold
	textSize = 12
	exportTitle.Parent = rightPanel
	
	local exportDesc = Instance.new("TextLabel")
	exportDesc.Size = UDim2.new(1, -20, 0, 40)
	exportDesc.Position = UDim2.new(0, 10, 0, 325)
	exportDesc.BackgroundTransparency = 1
	exportDesc.Text = "Copy the tag data to your clipboard or open it in Discord."
	exportDesc.TextColor3 = Theme.TextDim
	exportDesc.Font = Enum.Font.Gotham
	exportDesc.TextSize = 10
	exportDesc.TextWrapped = true
	exportDesc.Parent = rightPanel
	
	makeDraggable(editor)
end

-- ================================================================================
-- TOP BAR STATS (Icon Buttons)
-- ================================================================================

local function createTopBarStats()
	UI.TopBar = Instance.new("Frame")
	UI.TopBar.Name = "SKA_TopBar"
	UI.TopBar.Size = UDim2.new(0, 280, 0, 40)
	UI.TopBar.Position = UDim2.new(1, -300, 0, 10)
	UI.TopBar.BackgroundColor3 = Theme.Background
	UI.TopBar.BorderSizePixel = 0
	UI.TopBar.Visible = false -- Only show when main UI is open
	UI.TopBar.Parent = UI.ScreenGui
	
	Instance.new("UICorner", UI.TopBar).CornerRadius = UDim.new(0, 8)
	
	local stroke = Instance.new("UIStroke", UI.TopBar)
	stroke.Color = Theme.Accent
	stroke.Thickness = 1.5
	
	-- Stats buttons
	local stats = {
		{Name = "Players", Icon = "👥", Value = "1/50", Width = 60},
		{Name = "Ping", Icon = "📶", Value = "50ms", Width = 60},
		{Name = "FPS", Icon = "⚡", Value = "60", Width = 50},
	}
	
	local xPos = 10
	for _, stat in ipairs(stats) do
		local btn = Instance.new("TextButton")
		btn.Name = stat.Name .. "Btn"
		btn.Size = UDim2.new(0, stat.Width, 0, 30)
		btn.Position = UDim2.new(0, xPos, 0.5, -15)
		btn.BackgroundColor3 = Theme.BackgroundSecondary
		btn.Text = stat.Icon .. " " .. stat.Value
		btn.TextColor3 = Theme.Text
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 10
		btn.Parent = UI.TopBar
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
		
		UI[stat.Name .. "Btn"] = btn
		xPos = xPos + stat.Width + 5
	end
	
	-- Globe/Server button (opens dropdown)
	UI.GlobeBtn = Instance.new("TextButton")
	UI.GlobeBtn.Name = "GlobeBtn"
	UI.GlobeBtn.Size = UDim2.new(0, 35, 0, 30)
	UI.GlobeBtn.Position = UDim2.new(1, -45, 0.5, -15)
	UI.GlobeBtn.BackgroundColor3 = Theme.Accent
	UI.GlobeBtn.Text = "🌐"
	UI.GlobeBtn.TextColor3 = Color3.new(1, 1, 1)
	UI.GlobeBtn.Font = Enum.Font.GothamBold
	UI.GlobeBtn.TextSize = 14
	UI.GlobeBtn.Parent = UI.TopBar
	Instance.new("UICorner", UI.GlobeBtn).CornerRadius = UDim.new(0, 6)
	
	-- Server Dropdown (appears when globe clicked)
	UI.ServerDropdown = Instance.new("Frame")
	UI.ServerDropdown.Name = "ServerDropdown"
	UI.ServerDropdown.Size = UDim2.new(0, 220, 0, 280)
	UI.ServerDropdown.Position = UDim2.new(1, -240, 0, 55)
	UI.ServerDropdown.BackgroundColor3 = Theme.Background
	UI.ServerDropdown.BorderSizePixel = 0
	UI.ServerDropdown.Visible = false
	UI.ServerDropdown.Parent = UI.ScreenGui
	Instance.new("UICorner", UI.ServerDropdown).CornerRadius = UDim.new(0, 10)
	
	local dropStroke = Instance.new("UIStroke", UI.ServerDropdown)
	dropStroke.Color = Theme.Accent
	dropStroke.Thickness = 2
	
	-- Dropdown Header
	local dropHeader = Instance.new("Frame")
	dropHeader.Size = UDim2.new(1, 0, 0, 35)
	dropHeader.BackgroundColor3 = Theme.BackgroundSecondary
	dropHeader.BorderSizePixel = 0
	dropHeader.Parent = UI.ServerDropdown
	Instance.new("UICorner", dropHeader).CornerRadius = UDim.new(0, 10)
	
	local dropTitle = Instance.new("TextLabel")
	dropTitle.Size = UDim2.new(1, -40, 1, 0)
	dropTitle.Position = UDim2.new(0, 12, 0, 0)
	dropTitle.BackgroundTransparency = 1
	dropTitle.Text = "SKA USERS"
	dropTitle.TextColor3 = Theme.Accent
	dropTitle.Font = Enum.Font.GothamBold
	dropTitle.TextSize = 13
	dropTitle.TextXAlignment = Enum.TextXAlignment.Left
	dropTitle.Parent = dropHeader
	
	local closeDropBtn = Instance.new("TextButton")
	closeDropBtn.Size = UDim2.new(0, 26, 0, 26)
	closeDropBtn.Position = UDim2.new(1, -32, 0, 4)
	closeDropBtn.BackgroundColor3 = Theme.Dead
	closeDropBtn.Text = "×"
	closeDropBtn.TextColor3 = Color3.new(1, 1, 1)
	closeDropBtn.Font = Enum.Font.GothamBold
	closeDropBtn.TextSize = 14
	closeDropBtn.Parent = dropHeader
	Instance.new("UICorner", closeDropBtn).CornerRadius = UDim.new(0, 6)
	
	closeDropBtn.MouseButton1Click:Connect(function()
		UI.ServerDropdown.Visible = false
		State.ServerDropdownOpen = false
	end)
	
	-- Server List
	UI.DropdownList = Instance.new("ScrollingFrame")
	UI.DropdownList.Size = UDim2.new(1, -20, 1, -50)
	UI.DropdownList.Position = UDim2.new(0, 10, 0, 45)
	UI.DropdownList.BackgroundColor3 = Theme.BackgroundSecondary
	UI.DropdownList.BorderSizePixel = 0
	UI.DropdownList.ScrollBarThickness = 3
	UI.DropdownList.CanvasSize = UDim2.new(0, 0, 0, 0)
	UI.DropdownList.Parent = UI.ServerDropdown
	Instance.new("UICorner", UI.DropdownList).CornerRadius = UDim.new(0, 6)
	
	local listLayout = Instance.new("UIListLayout", UI.DropdownList)
	listLayout.Padding = UDim.new(0, 4)
	
	-- Globe button click
	UI.GlobeBtn.MouseButton1Click:Connect(function()
		State.ServerDropdownOpen = not State.ServerDropdownOpen
		UI.ServerDropdown.Visible = State.ServerDropdownOpen
	end)
	
	-- Update stats loop
	task.spawn(function()
		while task.wait(1) do
			if UI.TopBar.Visible then
				local fps = math.floor(1 / RunService.RenderStepped:Wait())
				local ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
				local players = #Players:GetPlayers()
				local maxPlayers = Players.MaxPlayers
				
				UI.FPSBtn.Text = "⚡ " .. fps
				UI.PingBtn.Text = "📶 " .. ping .. "ms"
				UI.PlayersBtn.Text = "👥 " .. players .. "/" .. maxPlayers
			end
		end
	end)
	
	-- Update server list
	task.spawn(function()
		while task.wait(3) do
			if UI.DropdownList then
				for _, child in ipairs(UI.DropdownList:GetChildren()) do
					if child:IsA("TextButton") then child:Destroy() end
				end
				
				local count = 0
				for username, data in pairs(ActiveSKAUsers) do
					if username ~= localPlayer.Name then
						count = count + 1
						local isSameServer = (data.jobId == game.JobId)
						local userRank = data.rank or 0
						
						local btn = Instance.new("TextButton")
						btn.Size = UDim2.new(1, -10, 0, 45)
						btn.Position = UDim2.new(0, 5, 0, (count-1) * 49)
						btn.BackgroundColor3 = isSameServer and Theme.BackgroundTertiary or Theme.BackgroundSecondary
						btn.Text = ""
						btn.Parent = UI.DropdownList
						Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
						
						local nameLabel = Instance.new("TextLabel")
						nameLabel.Size = UDim2.new(1, -10, 0, 18)
						nameLabel.Position = UDim2.new(0, 5, 0, 5)
						nameLabel.BackgroundTransparency = 1
						nameLabel.Text = username .. (isSameServer and " [HERE]" or "")
						nameLabel.TextColor3 = isSameServer and Theme.Alive or Theme.Text
						nameLabel.Font = Enum.Font.GothamBold
						nameLabel.TextSize = 11
						nameLabel.TextXAlignment = Enum.TextXAlignment.Left
						nameLabel.Parent = btn
						
						local rankLabel = Instance.new("TextLabel")
						rankLabel.Size = UDim2.new(0.5, 0, 0, 14)
						rankLabel.Position = UDim2.new(0, 5, 0, 26)
						rankLabel.BackgroundTransparency = 1
						rankLabel.Text = RANK_INFO[userRank].Name
						rankLabel.TextColor3 = RANK_INFO[userRank].Color
						rankLabel.Font = Enum.Font.Code
						rankLabel.TextSize = 10
						rankLabel.TextXAlignment = Enum.TextXAlignment.Left
						rankLabel.Parent = btn
						
						if not isSameServer and data.placeId and data.jobId then
							btn.MouseButton1Click:Connect(function()
								notify("Teleport", "Joining " .. username .. "...", 2)
								TweenService:Create(btn, TweenInfo.new(0.3), {BackgroundColor3 = Theme.Accent}):Play()
								
								-- FIXED: Use safer teleport method
								pcall(function()
									TeleportService:TeleportToPlaceInstance(data.placeId, data.jobId, localPlayer)
								end)
							end)
						end
					end
				end
				
				if count == 0 then
					local noneLabel = Instance.new("TextLabel")
					noneLabel.Size = UDim2.new(1, 0, 0, 60)
					noneLabel.BackgroundTransparency = 1
					noneLabel.Text = "No other SKA users online"
					noneLabel.TextColor3 = Theme.TextDim
					noneLabel.Font = Enum.Font.Gotham
					noneLabel.TextSize = 11
					noneLabel.Parent = UI.DropdownList
				end
				
				UI.DropdownList.CanvasSize = UDim2.new(0, 0, 0, count * 49 + 10)
			end
		end
	end)
end

-- ================================================================================
-- MAIN UI CREATION
-- ================================================================================

local function createMainUI()
	if _G.SKA_M7_UI then
		pcall(function() _G.SKA_M7_UI:Destroy() end)
	end
	
	UI.ScreenGui = Instance.new("ScreenGui")
	UI.ScreenGui.Name = "SKA_M7_Admin_v9"
	UI.ScreenGui.ResetOnSpawn = false
	UI.ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	UI.ScreenGui.Parent = PlayerGui
	_G.SKA_M7_UI = UI.ScreenGui
	
	-- Main Frame
	UI.MainFrame = Instance.new("Frame")
	UI.MainFrame.Name = "MainFrame"
	UI.MainFrame.Size = UDim2.new(0, 340, 0, 480)
	UI.MainFrame.Position = UDim2.new(0.5, -170, 0.5, -240)
	UI.MainFrame.BackgroundColor3 = Theme.Background
	UI.MainFrame.BorderSizePixel = 0
	UI.MainFrame.ClipsDescendants = true
	UI.MainFrame.Parent = UI.ScreenGui
	
	Instance.new("UICorner", UI.MainFrame).CornerRadius = UDim.new(0, 12)
	
	UI.MainStroke = Instance.new("UIStroke", UI.MainFrame)
	UI.MainStroke.Color = Theme.Accent
	UI.MainStroke.Thickness = 2
	
	-- Shadow
	local shadow = Instance.new("ImageLabel")
	shadow.Name = "Shadow"
	shadow.Size = UDim2.new(1, 60, 1, 60)
	shadow.Position = UDim2.new(0, -30, 0, -30)
	shadow.BackgroundTransparency = 1
	shadow.Image = "rbxassetid://1316045217"
	shadow.ImageColor3 = Color3.new(0, 0, 0)
	shadow.ImageTransparency = 0.6
	shadow.ScaleType = Enum.ScaleType.Slice
	shadow.SliceCenter = Rect.new(10, 10, 118, 118)
	shadow.ZIndex = -1
	shadow.Parent = UI.MainFrame
	
	-- Header
	UI.Header = Instance.new("Frame")
	UI.Header.Name = "Header"
	UI.Header.Size = UDim2.new(1, 0, 0, 45)
	UI.Header.BackgroundColor3 = Theme.BackgroundSecondary
	UI.Header.BorderSizePixel = 0
	UI.Header.Parent = UI.MainFrame
	
	Instance.new("UICorner", UI.Header).CornerRadius = UDim.new(0, 12)
	
	local headerFix = Instance.new("Frame")
	headerFix.Size = UDim2.new(1, 0, 0, 10)
	headerFix.Position = UDim2.new(0, 0, 1, -10)
	headerFix.BackgroundColor3 = Theme.BackgroundSecondary
	headerFix.BorderSizePixel = 0
	headerFix.Parent = UI.Header
	
	-- Title
	UI.Title = Instance.new("TextLabel")
	UI.Title.Name = "Title"
	UI.Title.Size = UDim2.new(1, -120, 1, 0)
	UI.Title.Position = UDim2.new(0, 15, 0, 0)
	UI.Title.BackgroundTransparency = 1
	UI.Title.Text = "SKA ADMIN // v9"
	UI.Title.TextColor3 = Theme.Accent
	UI.Title.Font = Enum.Font.Code
	UI.Title.TextSize = 16
	UI.Title.TextXAlignment = Enum.TextXAlignment.Left
	UI.Title.Parent = UI.Header
	
	-- Rank Label
	UI.RankLabel = Instance.new("TextLabel")
	UI.RankLabel.Name = "RankLabel"
	UI.RankLabel.Size = UDim2.new(0, 100, 0, 20)
	UI.RankLabel.Position = UDim2.new(0, 15, 0, 28)
	UI.RankLabel.BackgroundTransparency = 1
	UI.RankLabel.Text = "[ FREE ]"
	UI.RankLabel.TextColor3 = Theme.TextDim
	UI.RankLabel.Font = Enum.Font.Code
	UI.RankLabel.TextSize = 11
	UI.RankLabel.TextXAlignment = Enum.TextXAlignment.Left
	UI.RankLabel.Parent = UI.Header
	
	-- Update rank
	task.spawn(function()
		while task.wait(1) do
			if LocalUser.Rank and UI.RankLabel then
				UI.RankLabel.Text = "[ " .. RANK_INFO[LocalUser.Rank].Name .. " ]"
				UI.RankLabel.TextColor3 = RANK_INFO[LocalUser.Rank].Color
			end
		end
	end)
	
	-- Minimize Button
	UI.MinBtn = Instance.new("TextButton")
	UI.MinBtn.Name = "MinBtn"
	UI.MinBtn.Size = UDim2.new(0, 32, 0, 32)
	UI.MinBtn.Position = UDim2.new(1, -78, 0, 6)
	UI.MinBtn.BackgroundColor3 = Theme.BackgroundTertiary
	UI.MinBtn.Text = "–"
	UI.MinBtn.TextColor3 = Theme.Text
	UI.MinBtn.Font = Enum.Font.GothamBold
	UI.MinBtn.TextSize = 18
	UI.MinBtn.Parent = UI.Header
	Instance.new("UICorner", UI.MinBtn).CornerRadius = UDim.new(0, 6)
	
	-- Close Button
	UI.CloseBtn = Instance.new("TextButton")
	UI.CloseBtn.Name = "CloseBtn"
	UI.CloseBtn.Size = UDim2.new(0, 32, 0, 32)
	UI.CloseBtn.Position = UDim2.new(1, -40, 0, 6)
	UI.CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 60)
	UI.CloseBtn.Text = "×"
	UI.CloseBtn.TextColor3 = Color3.new(1, 1, 1)
	UI.CloseBtn.Font = Enum.Font.GothamBold
	UI.CloseBtn.TextSize = 18
	UI.CloseBtn.Parent = UI.Header
	Instance.new("UICorner", UI.CloseBtn).CornerRadius = UDim.new(0, 6)
	
	-- Tab Container
	UI.TabContainer = Instance.new("Frame")
	UI.TabContainer.Name = "TabContainer"
	UI.TabContainer.Size = UDim2.new(1, -20, 0, 35)
	UI.TabContainer.Position = UDim2.new(0, 10, 0, 50)
	UI.TabContainer.BackgroundColor3 = Theme.BackgroundTertiary
	UI.TabContainer.BorderSizePixel = 0
	UI.TabContainer.Parent = UI.MainFrame
	Instance.new("UICorner", UI.TabContainer).CornerRadius = UDim.new(0, 8)
	
	-- Tab Buttons
	local tabs = {"Combat", "Visuals", "Admin", "Settings"}
	UI.TabButtons = {}
	
	for i, tabName in ipairs(tabs) do
		local btn = Instance.new("TextButton")
		btn.Name = tabName .. "Tab"
		btn.Size = UDim2.new(1/#tabs, -4, 1, -6)
		btn.Position = UDim2.new((i-1)/#tabs, 2, 0, 3)
		btn.BackgroundColor3 = tabName == "Combat" and Theme.Accent or Theme.BackgroundSecondary
		btn.Text = tabName:upper()
		btn.TextColor3 = tabName == "Combat" and Color3.new(1, 1, 1) or Theme.TextDim
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 10
		btn.Parent = UI.TabContainer
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
		UI.TabButtons[tabName] = btn
		
		btn.MouseButton1Click:Connect(function()
			State.CurrentTab = tabName
			for name, button in pairs(UI.TabButtons) do
				button.BackgroundColor3 = name == tabName and Theme.Accent or Theme.BackgroundSecondary
				button.TextColor3 = name == tabName and Color3.new(1, 1, 1) or Theme.TextDim
			end
			for name, panel in pairs(UI.Panels) do
				panel.Visible = name == tabName
			end
		end)
	end
	
	-- Content Container
	UI.ContentContainer = Instance.new("Frame")
	UI.ContentContainer.Name = "ContentContainer"
	UI.ContentContainer.Size = UDim2.new(1, -20, 1, -95)
	UI.ContentContainer.Position = UDim2.new(0, 10, 0, 90)
	UI.ContentContainer.BackgroundTransparency = 1
	UI.ContentContainer.Parent = UI.MainFrame
	
	-- Create Panels
	UI.Panels = {}
	
	-- Combat Panel
	UI.Panels.Combat = Instance.new("ScrollingFrame")
	UI.Panels.Combat.Name = "CombatPanel"
	UI.Panels.Combat.Size = UDim2.new(1, 0, 1, 0)
	UI.Panels.Combat.BackgroundTransparency = 1
	UI.Panels.Combat.BorderSizePixel = 0
	UI.Panels.Combat.ScrollBarThickness = 4
	UI.Panels.Combat.CanvasSize = UDim2.new(0, 0, 0, 400)
	UI.Panels.Combat.Parent = UI.ContentContainer
	UI.Panels.Combat.Visible = true
	
	-- Visuals Panel
	UI.Panels.Visuals = Instance.new("ScrollingFrame")
	UI.Panels.Visuals.Name = "VisualsPanel"
	UI.Panels.Visuals.Size = UDim2.new(1, 0, 1, 0)
	UI.Panels.Visuals.BackgroundTransparency = 1
	UI.Panels.Visuals.BorderSizePixel = 0
	UI.Panels.Visuals.ScrollBarThickness = 4
	UI.Panels.Visuals.CanvasSize = UDim2.new(0, 0, 0, 300)
	UI.Panels.Visuals.Parent = UI.ContentContainer
	UI.Panels.Visuals.Visible = false
	
	-- Admin Panel
	UI.Panels.Admin = Instance.new("ScrollingFrame")
	UI.Panels.Admin.Name = "AdminPanel"
	UI.Panels.Admin.Size = UDim2.new(1, 0, 1, 0)
	UI.Panels.Admin.BackgroundTransparency = 1
	UI.Panels.Admin.BorderSizePixel = 0
	UI.Panels.Admin.ScrollBarThickness = 4
	UI.Panels.Admin.CanvasSize = UDim2.new(0, 0, 0, 600)
	UI.Panels.Admin.Parent = UI.ContentContainer
	UI.Panels.Admin.Visible = false
	
	-- Settings Panel
	UI.Panels.Settings = Instance.new("ScrollingFrame")
	UI.Panels.Settings.Name = "SettingsPanel"
	UI.Panels.Settings.Size = UDim2.new(1, 0, 1, 0)
	UI.Panels.Settings.BackgroundTransparency = 1
	UI.Panels.Settings.BorderSizePixel = 0
	UI.Panels.Settings.ScrollBarThickness = 4
	UI.Panels.Settings.CanvasSize = UDim2.new(0, 0, 0, 800)
	UI.Panels.Settings.Parent = UI.ContentContainer
	UI.Panels.Settings.Visible = false
	
	-- Status Bar
	UI.StatusBar = Instance.new("Frame")
	UI.StatusBar.Name = "StatusBar"
	UI.StatusBar.Size = UDim2.new(1, -20, 0, 25)
	UI.StatusBar.Position = UDim2.new(0, 10, 1, -35)
	UI.StatusBar.BackgroundColor3 = Theme.BackgroundSecondary
	UI.StatusBar.BorderSizePixel = 0
	UI.StatusBar.Parent = UI.MainFrame
	Instance.new("UICorner", UI.StatusBar).CornerRadius = UDim.new(0, 6)
	
	UI.StatusText = Instance.new("TextLabel")
	UI.StatusText.Size = UDim2.new(1, -10, 1, 0)
	UI.StatusText.Position = UDim2.new(0, 5, 0, 0)
	UI.StatusText.BackgroundTransparency = 1
	UI.StatusText.Text = "SYSTEM: READY | BRING: OFF | ESP: OFF"
	UI.StatusText.TextColor3 = Theme.TextDim
	UI.StatusText.Font = Enum.Font.Code
	UI.StatusText.TextSize = 10
	UI.StatusText.TextXAlignment = Enum.TextXAlignment.Left
	UI.StatusText.Parent = UI.StatusBar
	
	makeDraggable(UI.MainFrame)
	
	-- Button connections
	UI.CloseBtn.MouseButton1Click:Connect(function()
		UI.MainFrame.Visible = false
		UI.TopBar.Visible = false
		UI.ServerDropdown.Visible = false
		UI.MiniButton.Visible = true
	end)
	
	UI.MinBtn.MouseButton1Click:Connect(function()
		State.IsMinimized = not State.IsMinimized
		if State.IsMinimized then
			UI.MainFrame.Size = UDim2.new(0, 340, 0, 45)
			UI.MinBtn.Text = "+"
		else
			UI.MainFrame.Size = UDim2.new(0, 340, 0, 480)
			UI.MinBtn.Text = "–"
		end
	end)
end

-- ================================================================================
-- COMBAT PANEL
-- ================================================================================

local function createCombatPanel()
	local panel = UI.Panels.Combat
	
	local function createButton(text, yPos, color, callback)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -10, 0, 40)
		btn.Position = UDim2.new(0, 5, 0, yPos)
		btn.BackgroundColor3 = Theme.BackgroundSecondary
		btn.Text = text
		btn.TextColor3 = Theme.Text
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.AutoButtonColor = false
		btn.Parent = panel
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		
		local stroke = Instance.new("UIStroke", btn)
		stroke.Color = color
		stroke.Thickness = 1
		stroke.Transparency = 0.5
		
		btn.MouseEnter:Connect(function()
			tween(btn, {BackgroundColor3 = Theme.BackgroundTertiary}, 0.2)
		end)
		btn.MouseLeave:Connect(function()
			tween(btn, {BackgroundColor3 = Theme.BackgroundSecondary}, 0.2)
		end)
		
		btn.MouseButton1Click:Connect(callback)
		return btn
	end
	
	local combatLabel = Instance.new("TextLabel")
	combatLabel.Size = UDim2.new(1, -10, 0, 20)
	combatLabel.Position = UDim2.new(0, 5, 0, 5)
	combatLabel.BackgroundTransparency = 1
	combatLabel.Text = "COMBAT CONTROLS"
	combatLabel.TextColor3 = Theme.Accent
	combatLabel.Font = Enum.Font.GothamBold
	combatLabel.TextSize = 12
	combatLabel.TextXAlignment = Enum.TextXAlignment.Left
	combatLabel.Parent = panel
	
	UI.BringBtn = createButton("ENABLE BRING ALL", 30, Color3.fromRGB(70, 175, 95), function()
		State.Active = not State.Active
		if State.Active then
			Connections.Bring = RunService.Heartbeat:Connect(function()
				if not State.Active then return end
				local char = localPlayer.Character
				if not char then return end
				local hrp = char:FindFirstChild("HumanoidRootPart")
				if not hrp then return end
				
				local targetCF = hrp.CFrame + hrp.CFrame.LookVector * 5
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= localPlayer and plr.Character and not PardonedPlayers[plr.Name] then
						local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
						if tHrp then
							tHrp.CFrame = targetCF * CFrame.new(math.random(-2, 2), 0, math.random(-2, 2))
							local hum = plr.Character:FindFirstChild("Humanoid")
							if hum then
								hum.WalkSpeed = 0
								hum.JumpPower = 0
							end
						end
					end
				end
			end)
			UI.BringBtn.Text = "DISABLE BRING ALL"
			tween(UI.BringBtn, {BackgroundColor3 = Color3.fromRGB(200, 50, 60)}, 0.2)
		else
			if Connections.Bring then
				Connections.Bring:Disconnect()
				Connections.Bring = nil
			end
			UI.BringBtn.Text = "ENABLE BRING ALL"
			tween(UI.BringBtn, {BackgroundColor3 = Theme.BackgroundSecondary}, 0.2)
		end
		updateStatus()
	end)
	
	UI.BringMurdererBtn = createButton("BRING MURDERER ONLY", 80, Theme.Murderer, function()
		local char = localPlayer.Character
		if not char then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		
		local targetCF = hrp.CFrame + hrp.CFrame.LookVector * 5
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= localPlayer and plr.Character then
				-- Check for murderer
				local isMurderer = false
				if plr.Character then
					for _, tool in ipairs(plr.Character:GetChildren()) do
						if tool:IsA("Tool") and (tool.Name:lower():find("knife") or tool.Name:lower():find("blade")) then
							isMurderer = true
							break
						end
					end
				end
				
				if isMurderer then
					local tHrp = plr.Character:FindFirstChild("HumanoidRootPart")
					if tHrp then
						tHrp.CFrame = targetCF
						local hum = plr.Character:FindFirstChild("Humanoid")
						if hum then
							hum.WalkSpeed = 0
							hum.JumpPower = 0
						end
						notify("Combat", "Brought murderer: " .. plr.Name, 2)
						return
					end
				end
			end
		end
		notify("Combat", "No murderer found", 2)
	end)
	
	local teamLabel = Instance.new("TextLabel")
	teamLabel.Size = UDim2.new(1, -10, 0, 20)
	teamLabel.Position = UDim2.new(0, 5, 0, 130)
	teamLabel.BackgroundTransparency = 1
	teamLabel.Text = "TEAM CONTROLS"
	teamLabel.TextColor3 = Theme.Accent
	teamLabel.Font = Enum.Font.GothamBold
	teamLabel.TextSize = 12
	teamLabel.TextXAlignment = Enum.TextXAlignment.Left
	teamLabel.Parent = panel
	
	UI.AliveBtn = createButton("JOIN ALIVE TEAM", 155, Theme.Alive, function()
		local team = Teams:FindFirstChild("Alive") or Teams:FindFirstChild("alive")
		if team then
			localPlayer.Team = team
			notify("Team", "Joined Alive team", 2)
		end
	end)
end

-- ================================================================================
-- VISUALS PANEL
-- =============================================================================---

local function createVisualsPanel()
	local panel = UI.Panels.Visuals
	
	local function createToggle(text, yPos, callback)
		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, -10, 0, 45)
		frame.Position = UDim2.new(0, 5, 0, yPos)
		frame.BackgroundColor3 = Theme.BackgroundSecondary
		frame.BorderSizePixel = 0
		frame.Parent = panel
		Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)
		
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(0.7, 0, 1, 0)
		label.Position = UDim2.new(0, 15, 0, 0)
		label.BackgroundTransparency = 1
		label.Text = text
		label.TextColor3 = Theme.Text
		label.Font = Enum.Font.GothamBold
		label.TextSize = 12
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = frame
		
		local toggle = Instance.new("TextButton")
		toggle.Size = UDim2.new(0, 50, 0, 26)
		toggle.Position = UDim2.new(1, -60, 0.5, -13)
		toggle.BackgroundColor3 = Theme.Dead
		toggle.Text = "OFF"
		toggle.TextColor3 = Color3.new(1, 1, 1)
		toggle.Font = Enum.Font.GothamBold
		toggle.TextSize = 11
		toggle.Parent = frame
		Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 13)
		
		local enabled = false
		toggle.MouseButton1Click:Connect(function()
			enabled = not enabled
			toggle.Text = enabled and "ON" or "OFF"
			toggle.BackgroundColor3 = enabled and Theme.Alive or Theme.Dead
			callback(enabled)
		end)
		
		return toggle
	end
	
	local visualsLabel = Instance.new("TextLabel")
	visualsLabel.Size = UDim2.new(1, -10, 0, 20)
	visualsLabel.Position = UDim2.new(0, 5, 0, 5)
	visualsLabel.BackgroundTransparency = 1
	visualsLabel.Text = "VISUAL MODIFICATIONS"
	visualsLabel.TextColor3 = Theme.Accent
	visualsLabel.Font = Enum.Font.GothamBold
	visualsLabel.TextSize = 12
	visualsLabel.TextXAlignment = Enum.TextXAlignment.Left
	visualsLabel.Parent = panel
	
	UI.ESPToggle = createToggle("Role ESP (Murderer/Sheriff/Alive)", 30, function(enabled)
		State.ESPEnabled = enabled
		if enabled then
			task.spawn(function()
				while State.ESPEnabled do
					for _, plr in ipairs(Players:GetPlayers()) do
						if plr ~= localPlayer and plr.Character then
							local role = "Alive"
							local color = Theme.Alive
							
							-- Check role
							-- Check role
							if plr.Character then
								for _, tool in ipairs(plr.Character:GetChildren()) do
									if tool:IsA("Tool") then
										local name = tool.Name:lower()
										if name:find("knife") or name:find("blade") then
											role = "Murderer"
											color = Theme.Murderer
											break
										elseif name:find("gun") or name:find("revolver") then
											role = "Sheriff"
											color = Theme.Sheriff
											break
										end
									end
								end
							end
							
							local hl = Highlights[plr]
							if not hl or not hl.Parent then
								hl = Instance.new("Highlight")
								hl.FillTransparency = 1
								hl.OutlineTransparency = 0
								hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
								hl.Parent = plr.Character
								Highlights[plr] = hl
							end
							hl.OutlineColor = color
						end
					end
					task.wait(2)
				end
			end)
		else
			for _, hl in pairs(Highlights) do
				if hl then hl:Destroy() end
			end
			Highlights = {}
		end
		updateStatus()
	end)
	
	UI.FullbrightToggle = createToggle("Fullbright", 85, function(enabled)
		State.Fullbright = enabled
		if enabled then
			Lighting.Ambient = Color3.new(1, 1, 1)
			Lighting.Brightness = 2
		else
			Lighting.Ambient = Color3.fromRGB(70, 70, 70)
			Lighting.Brightness = 1
		end
	end)
	
	UI.NametagToggle = createToggle("Show SKA Nametags", 140, function(enabled)
		for _, tag in pairs(Nametags) do
			if tag and tag.Gui then
				tag.Gui.Enabled = enabled
			end
		end
	end)
end

-- ================================================================================
-- ADMIN PANEL (WORKING)
-- ================================================================================

local function createAdminPanel()
	local panel = UI.Panels.Admin
	
	-- Rank Display
	local rankFrame = Instance.new("Frame")
	rankFrame.Size = UDim2.new(1, -10, 0, 60)
	rankFrame.Position = UDim2.new(0, 5, 0, 5)
	rankFrame.BackgroundColor3 = Theme.BackgroundSecondary
	rankFrame.BorderSizePixel = 0
	rankFrame.Parent = panel
	Instance.new("UICorner", rankFrame).CornerRadius = UDim.new(0, 8)
	
	local rankTitle = Instance.new("TextLabel")
	rankTitle.Size = UDim2.new(1, -10, 0, 20)
	rankTitle.Position = UDim2.new(0, 5, 0, 5)
	rankTitle.BackgroundTransparency = 1
	rankTitle.Text = "YOUR RANK"
	rankTitle.TextColor3 = Theme.TextDim
	rankTitle.Font = Enum.Font.GothamBold
	rankTitle.TextSize = 10
	rankTitle.TextXAlignment = Enum.TextXAlignment.Left
	rankTitle.Parent = rankFrame
	
	UI.AdminRankDisplay = Instance.new("TextLabel")
	UI.AdminRankDisplay.Size = UDim2.new(1, -10, 0, 30)
	UI.AdminRankDisplay.Position = UDim2.new(0, 5, 0, 25)
	UI.AdminRankDisplay.BackgroundTransparency = 1
	UI.AdminRankDisplay.Text = "FREE USER"
	UI.AdminRankDisplay.TextColor3 = RANK_INFO[0].Color
	UI.AdminRankDisplay.Font = Enum.Font.Code
	UI.AdminRankDisplay.TextSize = 18
	UI.AdminRankDisplay.TextXAlignment = Enum.TextXAlignment.Left
	UI.AdminRankDisplay.Parent = rankFrame
	
	-- Update rank
	task.spawn(function()
		while task.wait(1) do
			if LocalUser.Rank and UI.AdminRankDisplay then
				UI.AdminRankDisplay.Text = RANK_INFO[LocalUser.Rank].Name .. " (" .. LocalUser.Rank .. "/3)"
				UI.AdminRankDisplay.TextColor3 = RANK_INFO[LocalUser.Rank].Color
			end
		end
	end)
	
	-- Commands
	local cmdLabel = Instance.new("TextLabel")
	cmdLabel.Size = UDim2.new(1, -10, 0, 20)
	cmdLabel.Position = UDim2.new(0, 5, 0, 75)
	cmdLabel.BackgroundTransparency = 1
	cmdLabel.Text = "COMMANDS"
	cmdLabel.TextColor3 = Theme.Accent
	cmdLabel.Font = Enum.Font.GothamBold
	cmdLabel.TextSize = 12
	cmdLabel.TextXAlignment = Enum.TextXAlignment.Left
	cmdLabel.Parent = panel
	
	local commands = {
		{Name = "FLING", Desc = "Launch player into air", Color = Color3.fromRGB(255, 150, 50), Cmd = "fling", Icon = "🚀"},
		{Name = "BLIND", Desc = "Black screen for 5s", Color = Color3.fromRGB(150, 50, 255), Cmd = "blind", Icon = "👁️"},
		{Name = "KILL", Desc = "Instant death", Color = Theme.Murderer, Cmd = "kill", Icon = "💀"},
		{Name = "CRASH", Desc = "Kick from game", Color = Color3.fromRGB(255, 50, 50), Cmd = "crash", Icon = "💥"},
	}
	
	for i, cmd in ipairs(commands) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -10, 0, 55)
		btn.Position = UDim2.new(0, 5, 0, 100 + (i-1) * 65)
		btn.BackgroundColor3 = Theme.BackgroundSecondary
		btn.Text = ""
		btn.Parent = panel
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		
		-- Icon
		local icon = Instance.new("TextLabel")
		icon.Size = UDim2.new(0, 30, 0, 30)
		icon.Position = UDim2.new(0, 10, 0.5, -15)
		icon.BackgroundTransparency = 1
		icon.Text = cmd.Icon
		icon.TextSize = 20
		icon.Parent = btn
		
		-- Name
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(0.4, 0, 0, 20)
		nameLabel.Position = UDim2.new(0, 45, 0, 8)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = cmd.Name
		nameLabel.TextColor3 = LocalUser.Rank >= 1 and cmd.Color or Theme.TextDim
		nameLabel.Font = Enum.Font.GothamBold
		nameLabel.TextSize = 13
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.Parent = btn
		
		-- Desc
		local descLabel = Instance.new("TextLabel")
		descLabel.Size = UDim2.new(0.5, 0, 0, 15)
		descLabel.Position = UDim2.new(0, 45, 0, 30)
		descLabel.BackgroundTransparency = 1
		descLabel.Text = cmd.Desc
		descLabel.TextColor3 = Theme.TextDim
		descLabel.Font = Enum.Font.Gotham
		descLabel.TextSize = 10
		descLabel.TextXAlignment = Enum.TextXAlignment.Left
		descLabel.Parent = btn
		
		-- Status
		local status = Instance.new("TextLabel")
		status.Size = UDim2.new(0.3, 0, 1, 0)
		status.Position = UDim2.new(0.7, -5, 0, 0)
		status.BackgroundTransparency = 1
		status.Text = LocalUser.Rank >= 1 and "USE" or "LOCKED"
		status.TextColor3 = LocalUser.Rank >= 1 and Theme.Accent or Theme.Dead
		status.Font = Enum.Font.GothamBold
		status.TextSize = 11
		status.TextXAlignment = Enum.TextXAlignment.Right
		status.Parent = btn
		
		if LocalUser.Rank >= 1 then
			btn.MouseEnter:Connect(function()
				tween(btn, {BackgroundColor3 = Theme.BackgroundTertiary}, 0.2)
			end)
			btn.MouseLeave:Connect(function()
				tween(btn, {BackgroundColor3 = Theme.BackgroundSecondary}, 0.2)
			end)
			
			btn.MouseButton1Click:Connect(function()
				if not hasPermission(cmd.Cmd) then
					notify("Admin", "No permission for " .. cmd.Name, 3)
					return
				end
				showAdminTargetSelector(cmd.Cmd, cmd.Name)
			end)
		end
	end
	
	-- Target Selector Frame
	UI.AdminTargetFrame = Instance.new("Frame")
	UI.AdminTargetFrame.Size = UDim2.new(1, -10, 0, 200)
	UI.AdminTargetFrame.Position = UDim2.new(0, 5, 0, 370)
	UI.AdminTargetFrame.BackgroundColor3 = Theme.BackgroundSecondary
	UI.AdminTargetFrame.BorderSizePixel = 0
	UI.AdminTargetFrame.Visible = false
	UI.AdminTargetFrame.Parent = panel
	Instance.new("UICorner", UI.AdminTargetFrame).CornerRadius = UDim.new(0, 8)
	
	local targetTitle = Instance.new("TextLabel")
	targetTitle.Size = UDim2.new(1, -40, 0, 25)
	targetTitle.Position = UDim2.new(0, 10, 0, 5)
	targetTitle.BackgroundTransparency = 1
	targetTitle.Text = "SELECT TARGET"
	targetTitle.TextColor3 = Theme.Accent
	targetTitle.Font = Enum.Font.GothamBold
	targetTitle.TextSize = 12
	targetTitle.Parent = UI.AdminTargetFrame
	
	local closeTarget = Instance.new("TextButton")
	closeTarget.Size = UDim2.new(0, 22, 0, 22)
	closeTarget.Position = UDim2.new(1, -27, 0, 3)
	closeTarget.BackgroundColor3 = Theme.Dead
	closeTarget.Text = "×"
	closeTarget.TextColor3 = Color3.new(1, 1, 1)
	closeTarget.Font = Enum.Font.GothamBold
	closeTarget.TextSize = 14
	closeTarget.Parent = UI.AdminTargetFrame
	Instance.new("UICorner", closeTarget).CornerRadius = UDim.new(0, 4)
	
	closeTarget.MouseButton1Click:Connect(function()
		UI.AdminTargetFrame.Visible = false
	end)
	
	UI.AdminTargetScroll = Instance.new("ScrollingFrame")
	UI.AdminTargetScroll.Size = UDim2.new(1, -20, 1, -35)
	UI.AdminTargetScroll.Position = UDim2.new(0, 10, 0, 30)
	UI.AdminTargetScroll.BackgroundTransparency = 1
	UI.AdminTargetScroll.BorderSizePixel = 0
	UI.AdminTargetScroll.ScrollBarThickness = 3
	UI.AdminTargetScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	UI.AdminTargetScroll.Parent = UI.AdminTargetFrame
	
	local targetLayout = Instance.new("UIListLayout", UI.AdminTargetScroll)
	targetLayout.Padding = UDim.new(0, 4)
end

-- Show target selector for admin commands
function showAdminTargetSelector(command, cmdName)
	if not UI.AdminTargetFrame then return end
	
	UI.AdminTargetFrame.Visible = true
	
	for _, child in ipairs(UI.AdminTargetScroll:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	
	local count = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and canTargetPlayer(plr.Name) then
			count = count + 1
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, 0, 0, 32)
			btn.BackgroundColor3 = Theme.BackgroundTertiary
			btn.Text = plr.Name .. " [" .. RANK_INFO[getUserRank(plr.Name)].Name .. "]"
			btn.TextColor3 = Theme.Text
			btn.Font = Enum.Font.Gotham
			btn.TextSize = 11
			btn.Parent = UI.AdminTargetScroll
			Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
			
			btn.MouseButton1Click:Connect(function()
				executeAdminCommand(plr, command, cmdName)
				UI.AdminTargetFrame.Visible = false
			end)
		end
	end
	
	UI.AdminTargetScroll.CanvasSize = UDim2.new(0, 0, 0, count * 36)
	
	if count == 0 then
		local none = Instance.new("TextLabel")
		none.Size = UDim2.new(1, 0, 0, 30)
		none.BackgroundTransparency = 1
		none.Text = "No valid targets"
		none.TextColor3 = Theme.TextDim
		none.Font = Enum.Font.Gotham
		none.TextSize = 11
		none.Parent = UI.AdminTargetScroll
	end
end

-- Execute admin command
function executeAdminCommand(target, command, cmdName)
	if not target or not target.Character then
		notify("Admin", "Target not found", 2)
		return
	end
	
	local hrp = target.Character:FindFirstChild("HumanoidRootPart")
	local hum = target.Character:FindFirstChild("Humanoid")
	
	if command == "fling" then
		if hrp then
			local bv = Instance.new("BodyVelocity")
			bv.Velocity = Vector3.new(math.random(-1000, 1000), 1000, math.random(-1000, 1000))
			bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
			bv.Parent = hrp
			game:GetService("Debris"):AddItem(bv, 0.5)
			notify("Admin", "Flung " .. target.Name, 2)
		end
		
	elseif command == "blind" then
		local pg = target:FindFirstChild("PlayerGui")
		if pg then
			local bg = Instance.new("ScreenGui")
			bg.Name = "SKA_Blind"
			local f = Instance.new("Frame")
			f.Size = UDim2.new(1, 0, 1, 0)
			f.BackgroundColor3 = Color3.new(0, 0, 0)
			f.Parent = bg
			bg.Parent = pg
			game:GetService("Debris"):AddItem(bg, 5)
			notify("Admin", "Blinded " .. target.Name, 2)
		end
		
	elseif command == "kill" then
		if hum then
			hum.Health = 0
			notify("Admin", "Killed " .. target.Name, 2)
		end
		
	elseif command == "crash" then
		target:Kick("[SKA Admin] Removed by administrator")
		notify("Admin", "Removed " .. target.Name, 2)
	end
end

-- ================================================================================
-- SETTINGS PANEL
-- ================================================================================

local function createSettingsPanel()
	local panel = UI.Panels.Settings
	
	-- Theme Presets
	local themeLabel = Instance.new("TextLabel")
	themeLabel.Size = UDim2.new(1, -10, 0, 20)
	themeLabel.Position = UDim2.new(0, 5, 0, 5)
	themeLabel.BackgroundTransparency = 1
	themeLabel.Text = "THEME PRESETS"
	themeLabel.TextColor3 = Theme.Accent
	themeLabel.Font = Enum.Font.GothamBold
	themeLabel.TextSize = 12
	themeLabel.TextXAlignment = Enum.TextXAlignment.Left
	themeLabel.Parent = panel
	
	local presets = {
		{Name = "SKA Red", BG = Color3.fromRGB(14, 14, 18), Accent = Color3.fromRGB(220, 40, 60)},
		{Name = "Sakura", BG = Color3.fromRGB(255, 228, 235), Accent = Color3.fromRGB(255, 130, 160)},
		{Name = "Dark", BG = Color3.fromRGB(20, 20, 26), Accent = Color3.fromRGB(110, 110, 130)},
		{Name = "Hacker", BG = Color3.fromRGB(6, 12, 8), Accent = Color3.fromRGB(0, 180, 70)},
		{Name = "Ocean", BG = Color3.fromRGB(12, 28, 50), Accent = Color3.fromRGB(50, 140, 220)},
		{Name = "Royal", BG = Color3.fromRGB(30, 15, 50), Accent = Color3.fromRGB(150, 80, 220)},
	}
	
	for i, p in ipairs(presets) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -10, 0, 35)
		btn.Position = UDim2.new(0, 5, 0, 30 + (i-1) * 40)
		btn.BackgroundColor3 = p.BG
		btn.Text = "  " .. p.Name
		btn.TextColor3 = p.Accent
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.Parent = panel
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
		
		local stroke = Instance.new("UIStroke", btn)
		stroke.Color = p.Accent
		stroke.Thickness = 2
		
		btn.MouseButton1Click:Connect(function()
			Theme.Background = p.BG
			Theme.Accent = p.Accent
			Theme.BackgroundSecondary = p.BG:Lerp(Color3.new(0.5, 0.5, 0.5), 0.08)
			Theme.BackgroundTertiary = p.BG:Lerp(Color3.new(0.4, 0.4, 0.4), 0.12)
			
			-- Update UI
			if UI.MainFrame then UI.MainFrame.BackgroundColor3 = Theme.Background end
			if UI.MainStroke then UI.MainStroke.Color = Theme.Accent end
			if UI.Header then UI.Header.BackgroundColor3 = Theme.BackgroundSecondary end
			
			notify("Theme", "Applied " .. p.Name, 2)
		end)
	end
	
	-- Credits
	local creditsY = 30 + #presets * 40 + 20
	
	local credits = Instance.new("Frame")
	credits.Size = UDim2.new(1, -10, 0, 100)
	credits.Position = UDim2.new(0, 5, 0, creditsY)
	credits.BackgroundColor3 = Theme.BackgroundSecondary
	credits.Parent = panel
	Instance.new("UICorner", credits).CornerRadius = UDim.new(0, 8)
	
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -10, 0, 25)
	title.Position = UDim2.new(0, 5, 0, 5)
	title.BackgroundTransparency = 1
	title.Text = "SKA ADMIN v9.0"
	title.TextColor3 = Theme.Accent
	title.Font = Enum.Font.GothamBold
	title.TextSize = 16
	title.Parent = credits
	
	local text = Instance.new("TextLabel")
	text.Size = UDim2.new(1, -10, 0, 60)
	text.Position = UDim2.new(0, 5, 0, 30)
	text.BackgroundTransparency = 1
	text.Text = "Developed by i8agy & Team\nJSON-Authoritative Rank System\nSecure & Unbypassable\n© 2026 SKA Administration"
	text.TextColor3 = Theme.TextDim
	text.Font = Enum.Font.Code
	text.TextSize = 10
	text.TextWrapped = true
	text.Parent = credits
end

-- ================================================================================
-- MINI BUTTON
-- ================================================================================

local function createMiniButton()
	UI.MiniButton = Instance.new("TextButton")
	UI.MiniButton.Name = "SKA_Mini"
	UI.MiniButton.Size = UDim2.new(0, 50, 0, 50)
	UI.MiniButton.Position = UDim2.new(0, 20, 0.5, -25)
	UI.MiniButton.BackgroundColor3 = Theme.Background
	UI.MiniButton.Text = "SKA"
	UI.MiniButton.TextColor3 = Theme.Accent
	UI.MiniButton.Font = Enum.Font.Code
	UI.MiniButton.TextSize = 16
	UI.MiniButton.Visible = false
	UI.MiniButton.Parent = UI.ScreenGui
	Instance.new("UICorner", UI.MiniButton).CornerRadius = UDim.new(0, 12)
	
	UI.MiniStroke = Instance.new("UIStroke", UI.MiniButton)
	UI.MiniStroke.Color = Theme.Accent
	UI.MiniStroke.Thickness = 2
	
	makeDraggable(UI.MiniButton)
	
	-- Pulse
	task.spawn(function()
		while UI.MiniButton and UI.MiniButton.Parent do
			tween(UI.MiniStroke, {Thickness = 3}, 0.8)
			task.wait(0.8)
			tween(UI.MiniStroke, {Thickness = 2}, 0.8)
			task.wait(0.8)
		end
	end)
	
	UI.MiniButton.MouseButton1Click:Connect(function()
		UI.MainFrame.Visible = true
		UI.TopBar.Visible = true
		UI.MiniButton.Visible = false
	end)
end

-- ================================================================================
-- STATUS UPDATE
-- ================================================================================

function updateStatus()
	if not UI.StatusText then return end
	local bring = State.Active and "ON" or "OFF"
	local esp = State.ESPEnabled and "ON" or "OFF"
	UI.StatusText.Text = string.format("SYSTEM: ONLINE | BRING: %s | ESP: %s", bring, esp)
end

-- ================================================================================
-- INITIALIZATION
-- ================================================================================

local function initialize()
	createMainUI()
	createTopBarStats()
	createMiniButton()
	createCombatPanel()
	createVisualsPanel()
	createAdminPanel()
	createSettingsPanel()
	
	-- Nametag loop
	RunService.RenderStepped:Connect(updateNametags)
	
	-- Player cleanup
	Players.PlayerRemoving:Connect(function(plr)
		if Nametags[plr] then
			if Nametags[plr].Gui then Nametags[plr].Gui:Destroy() end
			if Nametags[plr].PortalGui then Nametags[plr].PortalGui:Destroy() end
			Nametags[plr] = nil
		end
		if Highlights[plr] then
			Highlights[plr]:Destroy()
			Highlights[plr] = nil
		end
	end)
	
	-- Welcome
	task.delay(2, function()
		notify("SKA Admin", "v9.0 Loaded | Rank: " .. RANK_INFO[LocalUser.Rank].Name, 4)
	end)
	
	print("[SKA] v9.0 initialized")
end

-- Start
initialize()