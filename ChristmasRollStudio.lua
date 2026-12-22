--// Credit by feby
--// Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

--// Konfigurasi
local CONFIG = {
	RemoteDelay = 1.0,      -- Jeda antar pemanggilan remote
	CycleDelay = 1.0,       -- Jeda saat remote belum siap
	InvokeTimeout = 6.0,    -- Batas tunggu InvokeServer
	SnowCount = 18,
	FrameWidth = 286,
	FrameHeight = 252,
	TopBarHeight = 42,
	AntiAfkEnabled = true,
}

local COLORS = {
	Bg = Color3.fromRGB(11, 29, 22),
	BgAccent = Color3.fromRGB(24, 62, 46),
	TopBar = Color3.fromRGB(8, 20, 15),
	Gold = Color3.fromRGB(232, 192, 98),
	GoldSoft = Color3.fromRGB(145, 118, 58),
	Crimson = Color3.fromRGB(184, 40, 56),
	Emerald = Color3.fromRGB(30, 140, 86),
	Ice = Color3.fromRGB(215, 242, 255),
	Text = Color3.fromRGB(248, 244, 234),
	MutedText = Color3.fromRGB(172, 192, 182),
	ChipBg = Color3.fromRGB(16, 40, 31),
	Success = Color3.fromRGB(145, 235, 185),
	Error = Color3.fromRGB(255, 145, 145),
}

--// Helper UI
local function create(className, props, parent)
	local obj = Instance.new(className)
	for key, value in pairs(props) do
		obj[key] = value
	end
	obj.Parent = parent
	return obj
end

local function addCorner(parent, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function addStroke(parent, color, transparency, thickness)
	return create("UIStroke", {
		Color = color,
		Transparency = transparency,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, -- garis di tepi, bukan di huruf
	}, parent)
end

--// Parent GUI (Executor & Studio)
local function getGuiParent()
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then
			return hui
		end
	end

	local okCore, coreGui = pcall(function()
		local core = game:GetService("CoreGui")
		local test = Instance.new("Folder")
		test.Parent = core
		test:Destroy()
		return core
	end)
	if okCore and coreGui then
		return coreGui
	end

	return LocalPlayer and LocalPlayer:WaitForChild("PlayerGui", 5)
end

--// Remote
local function resolveRemotes()
	local prizeWheel = ReplicatedStorage:FindFirstChild("PrizeWheel")
	if not prizeWheel then
		return nil, nil, "PrizeWheel tidak ditemukan"
	end

	local remotes = prizeWheel:FindFirstChild("Remotes")
	if not remotes then
		return nil, nil, "Folder Remotes tidak ditemukan"
	end

	local startClaim = remotes:FindFirstChild("StartClaim")
	local clickPresent = remotes:FindFirstChild("ClickPresent")
	if not startClaim or not clickPresent then
		return nil, nil, "Remote StartClaim/ClickPresent hilang"
	end

	return startClaim, clickPresent, nil
end

local _, _, remoteInitError = resolveRemotes()

local guiParent = getGuiParent()
if not guiParent then
	warn("[Christmas Roll Studio] Gagal menemukan parent GUI.")
	return
end

--// Bersihkan GUI lama
local function cleanupOldGui(container)
	local old = container and container:FindFirstChild("AutoClaimOpenBoxGUI")
	if old then
		old:Destroy()
	end
end

cleanupOldGui(guiParent)
cleanupOldGui(LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui"))

--// ScreenGui
local ScreenGui = create("ScreenGui", {
	Name = "AutoClaimOpenBoxGUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999999,
	IgnoreGuiInset = true,
}, guiParent)

--// Main Frame (warna dasar putih agar gradient tampil sesuai warna asli)
local MainFrame = create("Frame", {
	Name = "MainFrame",
	Size = UDim2.new(0, CONFIG.FrameWidth, 0, CONFIG.FrameHeight),
	Position = UDim2.new(0.5, -CONFIG.FrameWidth / 2, 0.5, -CONFIG.FrameHeight / 2),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, ScreenGui)
addCorner(MainFrame, 14)
addStroke(MainFrame, COLORS.Gold, 0.15, 1.6)
create("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, COLORS.BgAccent),
		ColorSequenceKeypoint.new(0.6, COLORS.Bg),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 22, 17)),
	}),
	Rotation = 90,
}, MainFrame)

local SnowLayer = create("Frame", {
	Name = "SnowLayer",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 1,
}, MainFrame)

--// Top Bar
local TopBar = create("Frame", {
	Name = "TopBar",
	Size = UDim2.new(1, 0, 0, CONFIG.TopBarHeight),
	BackgroundColor3 = COLORS.TopBar,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 4,
}, MainFrame)
addCorner(TopBar, 14)

local TopFill = create("Frame", {
	Size = UDim2.new(1, 0, 0, 14),
	Position = UDim2.new(0, 0, 1, -14),
	BackgroundColor3 = COLORS.TopBar,
	BorderSizePixel = 0,
	ZIndex = 3,
}, TopBar)

local Divider = create("Frame", {
	Size = UDim2.new(1, -24, 0, 1),
	Position = UDim2.new(0, 12, 1, -1),
	BackgroundColor3 = COLORS.Gold,
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
	ZIndex = 5,
}, TopBar)

create("TextLabel", {
	Size = UDim2.new(1, -92, 1, 0),
	Position = UDim2.new(0, 14, 0, 0),
	BackgroundTransparency = 1,
	Text = "🎄 Christmas Roll Studio",
	TextColor3 = COLORS.Gold,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 5,
}, TopBar)

local function topButton(text, offsetX, color)
	local button = create("TextButton", {
		Size = UDim2.new(0, 28, 0, 28),
		Position = UDim2.new(1, offsetX, 0.5, -14),
		BackgroundColor3 = color,
		Text = text,
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
		ZIndex = 6,
	}, TopBar)
	addCorner(button, 7)
	return button
end

local MinBtn = topButton("−", -68, COLORS.ChipBg)
local CloseBtn = topButton("×", -36, COLORS.Crimson)

--// Konten
local Content = create("Frame", {
	Size = UDim2.new(1, 0, 1, -CONFIG.TopBarHeight),
	Position = UDim2.new(0, 0, 0, CONFIG.TopBarHeight),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 2,
}, MainFrame)

local InfoCard = create("Frame", {
	Size = UDim2.new(1, -24, 0, 66),
	Position = UDim2.new(0, 12, 0, 10),
	BackgroundColor3 = COLORS.ChipBg,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
}, Content)
addCorner(InfoCard, 10)
addStroke(InfoCard, COLORS.GoldSoft, 0.45)

local function infoLabel(posY, text, color, font)
	return create("TextLabel", {
		Size = UDim2.new(1, -20, 0, 20),
		Position = UDim2.new(0, 10, 0, posY),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color,
		Font = font,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, InfoCard)
end

local StatusLabel = infoLabel(8,
	remoteInitError and ("Status: " .. remoteInitError) or "Status: Berhenti",
	remoteInitError and COLORS.Error or COLORS.MutedText,
	Enum.Font.GothamMedium)
local CounterLabel = infoLabel(30,
	string.format("Total Siklus: 0  •  Jeda: %.1fs", CONFIG.RemoteDelay),
	COLORS.Gold, Enum.Font.GothamBold)

local ProgressBg = create("Frame", {
	Size = UDim2.new(1, -20, 0, 4),
	Position = UDim2.new(0, 10, 1, -10),
	BackgroundColor3 = COLORS.TopBar,
	BorderSizePixel = 0,
}, InfoCard)
addCorner(ProgressBg, 2)

local ProgressFill = create("Frame", {
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = COLORS.Gold,
	BorderSizePixel = 0,
}, ProgressBg)
addCorner(ProgressFill, 2)

local ToggleBtn = create("TextButton", {
	Size = UDim2.new(1, -24, 0, 40),
	Position = UDim2.new(0, 12, 0, 86),
	BackgroundColor3 = COLORS.Crimson,
	Text = "▶ MULAI AUTO CLAIM",
	TextColor3 = COLORS.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
}, Content)
addCorner(ToggleBtn, 9)
addStroke(ToggleBtn, COLORS.Gold, 0.35)

local AfkBtn = create("TextButton", {
	Size = UDim2.new(1, -24, 0, 32),
	Position = UDim2.new(0, 12, 0, 134),
	BackgroundColor3 = COLORS.Emerald,
	Text = "",
	TextColor3 = COLORS.Text,
	Font = Enum.Font.GothamBold,
	TextSize = 12,
}, Content)
addCorner(AfkBtn, 8)

create("TextLabel", {
	Size = UDim2.new(1, -24, 0, 30),
	Position = UDim2.new(0, 12, 1, -36),
	BackgroundTransparency = 1,
	Text = "✨ StartClaim → Present 1, 2, 3\nby feby",
	TextColor3 = COLORS.MutedText,
	Font = Enum.Font.Gotham,
	TextSize = 10,
}, Content)

--// State
local isDestroyed = false
local isRunning = false
local isMinimized = false
local antiAfkEnabled = CONFIG.AntiAfkEnabled
local afkTriggers = 0
local claimCount = 0
local runToken = 0
local resizeTween = nil

local function setStatus(text, color)
	if isDestroyed then return end
	StatusLabel.Text = "Status: " .. text
	StatusLabel.TextColor3 = color or COLORS.MutedText
end

local function setProgress(step)
	if isDestroyed then return end
	TweenService:Create(ProgressFill, TweenInfo.new(0.2), { Size = UDim2.new(step / 4, 0, 1, 0) }):Play()
end

local function updateCounter()
	if isDestroyed then return end
	CounterLabel.Text = string.format("Total Siklus: %d  •  Jeda: %.1fs", claimCount, CONFIG.RemoteDelay)
end

local function updateAfkButton()
	if isDestroyed then return end
	AfkBtn.BackgroundColor3 = antiAfkEnabled and COLORS.Emerald or COLORS.ChipBg
	AfkBtn.Text = string.format("🛡 Anti-AFK: %s (%dx)", antiAfkEnabled and "AKTIF" or "MATI", afkTriggers)
end

updateAfkButton()

--// Salju
local snowflakes = {}
local rng = Random.new()

for i = 1, CONFIG.SnowCount do
	local size = rng:NextInteger(3, 7)
	local x, y = rng:NextNumber(0.02, 0.96), rng:NextNumber(-0.2, 1.0)
	local flake = create("Frame", {
		Size = UDim2.new(0, size, 0, size),
		Position = UDim2.new(x, 0, y, 0),
		BackgroundColor3 = (i % 4 == 0) and COLORS.Gold or COLORS.Ice,
		BackgroundTransparency = rng:NextNumber(0.35, 0.7),
		BorderSizePixel = 0,
	}, SnowLayer)
	addCorner(flake, size)

	table.insert(snowflakes, {
		gui = flake,
		x = x,
		y = y,
		speedY = rng:NextNumber(0.07, 0.19),
		driftAmp = rng:NextNumber(0.008, 0.025),
		driftFreq = rng:NextNumber(1.2, 2.8),
		phase = rng:NextNumber(0, math.pi * 2),
	})
end

local snowTime = 0
local snowConn = RunService.RenderStepped:Connect(function(dt)
	if isDestroyed or isMinimized then return end
	snowTime += dt
	for _, f in ipairs(snowflakes) do
		f.y += f.speedY * dt
		if f.y > 1.08 then
			f.y = -0.08
			f.x = rng:NextNumber(0.02, 0.96)
		end
		local offset = math.sin(snowTime * f.driftFreq + f.phase) * f.driftAmp
		f.gui.Position = UDim2.new(math.clamp(f.x + offset, 0, 1), 0, f.y, 0)
	end
end)

--// Anti-AFK
local idleConn
if LocalPlayer then
	idleConn = LocalPlayer.Idled:Connect(function()
		if isDestroyed or not antiAfkEnabled then return end
		pcall(function()
			local vu = game:GetService("VirtualUser")
			vu:CaptureController()
			vu:ClickButton2(Vector2.new())
			afkTriggers += 1
			updateAfkButton()
		end)
	end)
end

--// Dragging (PC & Mobile)
local dragging = false
local dragInput, dragStart, startPos

TopBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragInput = input
		dragStart = input.Position
		startPos = MainFrame.Position

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

TopBar.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
	end
end)

local dragConn = UserInputService.InputChanged:Connect(function(input)
	if input == dragInput and dragging then
		local delta = input.Position - dragStart
		MainFrame.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y
		)
	end
end)

--// Minimize
local function setBodyVisible(visible)
	Content.Visible = visible
	SnowLayer.Visible = visible
	Divider.Visible = visible
	TopFill.Visible = visible
end

MinBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	if resizeTween then
		resizeTween:Cancel()
	end

	MinBtn.Text = isMinimized and "+" or "−"
	if isMinimized then
		setBodyVisible(false)
	end

	local height = isMinimized and CONFIG.TopBarHeight or CONFIG.FrameHeight
	resizeTween = TweenService:Create(
		MainFrame,
		TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ Size = UDim2.new(0, CONFIG.FrameWidth, 0, height) }
	)
	resizeTween.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and not isMinimized and not isDestroyed then
			setBodyVisible(true)
		end
	end)
	resizeTween:Play()
end)

--// InvokeServer dengan timeout
local function isActive(token)
	return isRunning and not isDestroyed and token == runToken
end

local function safeInvoke(remote, token, ...)
	if not remote:IsA("RemoteFunction") then
		return false, remote.Name .. " bukan RemoteFunction (" .. remote.ClassName .. ")"
	end

	local args = table.pack(...)
	local done, ok, result = false, false, nil

	task.spawn(function()
		ok, result = pcall(function()
			return remote:InvokeServer(table.unpack(args, 1, args.n))
		end)
		done = true
	end)

	local elapsed = 0
	while not done do
		if not isActive(token) then
			return false, "Dihentikan"
		end
		if elapsed >= CONFIG.InvokeTimeout then
			return false, "Timeout"
		end
		elapsed += task.wait(0.1)
	end

	return ok, result
end

local function waitInterruptible(seconds, token)
	local elapsed = 0
	while elapsed < seconds do
		if not isActive(token) then
			return false
		end
		elapsed += task.wait(0.1)
	end
	return true
end

--// Loop Auto Claim
local function runAutoClaim(token)
	while isActive(token) do
		local startClaim, clickPresent, err = resolveRemotes()
		if err then
			setStatus(err, COLORS.Error)
			if not waitInterruptible(CONFIG.CycleDelay, token) then return end
			continue
		end

		local success = true

		for step = 1, 4 do
			local label = step == 1 and "StartClaim" or string.format("ClickPresent %d/3", step - 1)
			setStatus(label .. "...", COLORS.Success)
			setProgress(step)

			local ok, result
			if step == 1 then
				ok, result = safeInvoke(startClaim, token)
			else
				ok, result = safeInvoke(clickPresent, token, step - 1)
			end
			if not isActive(token) then return end

			if not ok then
				success = false
				warn("[Christmas Roll Studio] " .. label .. " gagal: " .. tostring(result))
				setStatus(label .. " gagal: " .. tostring(result), COLORS.Error)
			end

			if not waitInterruptible(CONFIG.RemoteDelay, token) then return end
			if not success then break end
		end

		if success then
			claimCount += 1
			updateCounter()
		end
	end
end

ToggleBtn.MouseButton1Click:Connect(function()
	isRunning = not isRunning
	runToken += 1

	if isRunning then
		ToggleBtn.Text = "⏹ STOP AUTO CLAIM"
		ToggleBtn.BackgroundColor3 = COLORS.Emerald
		task.spawn(runAutoClaim, runToken)
	else
		ToggleBtn.Text = "▶ MULAI AUTO CLAIM"
		ToggleBtn.BackgroundColor3 = COLORS.Crimson
		setStatus("Berhenti")
		setProgress(0)
	end
end)

AfkBtn.MouseButton1Click:Connect(function()
	antiAfkEnabled = not antiAfkEnabled
	updateAfkButton()
end)

--// Close & Cleanup
CloseBtn.MouseButton1Click:Connect(function()
	isDestroyed = true
	isRunning = false
	runToken += 1

	if resizeTween then resizeTween:Cancel() end
	snowConn:Disconnect()
	dragConn:Disconnect()
	if idleConn then idleConn:Disconnect() end

	ScreenGui:Destroy()
end)
