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
	FrameWidth = 240,
	FrameHeight = 246,
	TopBarHeight = 38,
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

-- Hentikan script daily claim versi sebelumnya
_G.DailyClaimId = nil
local oldPlayerGui = LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
local oldDailyGui = oldPlayerGui and oldPlayerGui:FindFirstChild("DailyClaimGui")
if oldDailyGui then oldDailyGui:Destroy() end

--// ScreenGui
local ScreenGui = create("ScreenGui", {
	Name = "AutoClaimOpenBoxGUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999999,
	IgnoreGuiInset = true,
}, guiParent)

--// Main Frame
local MainFrame = create("Frame", {
	Name = "MainFrame",
	AnchorPoint = Vector2.new(0.5, 0),
	Size = UDim2.new(0, CONFIG.FrameWidth, 0, CONFIG.FrameHeight),
	Position = UDim2.new(0.5, 0, 0.5, -CONFIG.FrameHeight / 2),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, ScreenGui)
addCorner(MainFrame, 16)
addStroke(MainFrame, COLORS.Gold, 0.25, 1.5)
create("UIGradient", {
	Color = ColorSequence.new(COLORS.BgAccent, COLORS.TopBar),
	Rotation = 90,
}, MainFrame)

-- Otomatis mengecil di layar kecil (cloud phone / jendela kecil)
local camera = workspace.CurrentCamera
local uiScale = create("UIScale", {}, MainFrame)
local function updateScale()
	local view = camera.ViewportSize
	uiScale.Scale = math.clamp(math.min(view.Y * 0.6 / CONFIG.FrameHeight, view.X * 0.6 / CONFIG.FrameWidth), 0.6, 1)
end
updateScale()
local scaleConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)

local SnowLayer = create("Frame", {
	Name = "SnowLayer",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	ZIndex = 1,
}, MainFrame)

--// Header
local TopBar = create("Frame", {
	Name = "TopBar",
	Size = UDim2.new(1, 0, 0, CONFIG.TopBarHeight),
	BackgroundTransparency = 1,
	Active = true,
	ZIndex = 3,
}, MainFrame)

create("TextLabel", {
	Size = UDim2.new(1, -84, 1, 0),
	Position = UDim2.new(0, 14, 0, 0),
	BackgroundTransparency = 1,
	Text = "🎄 Christmas Roll",
	TextColor3 = COLORS.Gold,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
}, TopBar)

local function topButton(text, offsetX, color)
	local button = create("TextButton", {
		Size = UDim2.new(0, 26, 0, 26),
		Position = UDim2.new(1, offsetX, 0.5, -13),
		BackgroundColor3 = color,
		Text = text,
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
	}, TopBar)
	addCorner(button, 13)
	return button
end

local MinBtn = topButton("−", -64, COLORS.ChipBg)
local CloseBtn = topButton("×", -34, COLORS.Crimson)

-- Garis permen natal (merah - putih - hijau)
local Stripe = create("Frame", {
	Size = UDim2.new(1, -28, 0, 2),
	Position = UDim2.new(0, 14, 1, -2),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
}, TopBar)
create("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, COLORS.Crimson),
		ColorSequenceKeypoint.new(0.5, COLORS.Text),
		ColorSequenceKeypoint.new(1, COLORS.Emerald),
	}),
}, Stripe)

--// Konten
local Content = create("Frame", {
	Size = UDim2.new(1, 0, 0, CONFIG.FrameHeight - CONFIG.TopBarHeight),
	Position = UDim2.new(0, 0, 0, CONFIG.TopBarHeight),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, MainFrame)

-- Baris dengan sakelar ON/OFF
local function toggleRow(posY, text, parent)
	local row = create("TextButton", {
		Size = UDim2.new(1, -24, 0, 42),
		Position = UDim2.new(0, 12, 0, posY),
		BackgroundColor3 = COLORS.ChipBg,
		BackgroundTransparency = 0.2,
		AutoButtonColor = false,
		Text = "",
	}, parent or Content)
	addCorner(row, 10)
	local stroke = addStroke(row, COLORS.GoldSoft, 0.6)

	create("TextLabel", {
		Size = UDim2.new(1, -70, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)

	local track = create("Frame", {
		Size = UDim2.new(0, 42, 0, 22),
		Position = UDim2.new(1, -52, 0.5, -11),
		BorderSizePixel = 0,
	}, row)
	addCorner(track, 11)

	local knob = create("Frame", {
		Size = UDim2.new(0, 16, 0, 16),
		BackgroundColor3 = COLORS.Text,
		BorderSizePixel = 0,
	}, track)
	addCorner(knob, 8)

	local function set(on)
		local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad)
		TweenService:Create(track, info, { BackgroundColor3 = on and COLORS.Emerald or Color3.fromRGB(70, 80, 76) }):Play()
		TweenService:Create(knob, info, { Position = UDim2.new(0, on and 23 or 3, 0, 3) }):Play()
		stroke.Color = on and COLORS.Gold or COLORS.GoldSoft
		stroke.Transparency = on and 0.15 or 0.6
	end

	set(false)
	return row, set
end

local ToggleBtn, setClaimSwitch = toggleRow(10, "🎁 Auto Claim")
local AfkBtn, setAfkSwitch = toggleRow(58, "🛡 Anti-AFK")
local DailyBtn, setDailySwitch = toggleRow(106, "📅 Claim Daily Reward")

local TimerLabel = create("TextLabel", {
	Size = UDim2.new(1, -28, 0, 16),
	Position = UDim2.new(0, 14, 0, 153),
	BackgroundTransparency = 1,
	Text = "Memuat timer...",
	TextColor3 = COLORS.Gold,
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Left,
}, Content)

local StatusLabel = create("TextLabel", {
	Size = UDim2.new(1, -90, 0, 16),
	Position = UDim2.new(0, 14, 0, 174),
	BackgroundTransparency = 1,
	Text = remoteInitError or "Berhenti",
	TextColor3 = remoteInitError and COLORS.Error or COLORS.MutedText,
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, Content)

do -- "by feby" berkilau
	local credit = create("TextLabel", {
		Size = UDim2.new(0, 72, 0, 18),
		Position = UDim2.new(1, -86, 0, 173),
		BackgroundTransparency = 1,
		Text = "✨ by feby",
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBlack,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, Content)
	create("UIStroke", { Color = COLORS.TopBar, Thickness = 1.5 }, credit)
	local kilau = create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.Gold),
			ColorSequenceKeypoint.new(0.5, COLORS.Text),
			ColorSequenceKeypoint.new(1, COLORS.Crimson),
		}),
		Offset = Vector2.new(-0.6, 0),
	}, credit)
	TweenService:Create(kilau, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Offset = Vector2.new(0.6, 0) }):Play()
end

local ProgressBg = create("Frame", {
	Size = UDim2.new(1, -28, 0, 3),
	Position = UDim2.new(0, 14, 0, 195),
	BackgroundColor3 = COLORS.ChipBg,
	BorderSizePixel = 0,
}, Content)
addCorner(ProgressBg, 2)

local ProgressFill = create("Frame", {
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = COLORS.Gold,
	BorderSizePixel = 0,
}, ProgressBg)
addCorner(ProgressFill, 2)

--// State
local isDestroyed = false
local isRunning = false
local isMinimized = false
local antiAfkEnabled = CONFIG.AntiAfkEnabled
local runToken = 0
local resizeTween = nil

local function setStatus(text, color)
	if isDestroyed then return end
	StatusLabel.Text = text
	StatusLabel.TextColor3 = color or COLORS.MutedText
end

local function setProgress(step)
	if isDestroyed then return end
	TweenService:Create(ProgressFill, TweenInfo.new(0.2), { Size = UDim2.new(step / 4, 0, 1, 0) }):Play()
end

local function updateAfkButton()
	if isDestroyed then return end
	setAfkSwitch(antiAfkEnabled)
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

	end
end

ToggleBtn.MouseButton1Click:Connect(function()
	isRunning = not isRunning
	runToken += 1

	setClaimSwitch(isRunning)
	if isRunning then
		task.spawn(runAutoClaim, runToken)
	else
		setStatus("Berhenti")
		setProgress(0)
	end
end)

AfkBtn.MouseButton1Click:Connect(function()
	antiAfkEnabled = not antiAfkEnabled
	updateAfkButton()
end)

--// Claim Daily Reward (reset 07.00 WIB = 00.00 UTC)
local dailyOn = false
local hariClaim = nil

DailyBtn.MouseButton1Click:Connect(function()
	dailyOn = not dailyOn
	setDailySwitch(dailyOn)
end)

task.spawn(function()
	while not isDestroyed and ScreenGui.Parent do
		local t = workspace:GetServerTimeNow()
		local hari = math.floor((t - 5) / 86400) -- jeda aman 5 detik
		local sisa = math.floor(86400 - (t % 86400))

		TimerLabel.Text = string.format("Reset daily dalam %02d:%02d:%02d",
			math.floor(sisa / 3600), math.floor((sisa % 3600) / 60), sisa % 60)

		-- kirim hanya sekali per hari
		if dailyOn and hari ~= hariClaim then
			local daily = ReplicatedStorage:FindFirstChild("Daily")
			local claim = daily and daily:FindFirstChild("Claim")
			if claim and claim:IsA("RemoteEvent") then
				hariClaim = hari
				claim:FireServer()
			else
				TimerLabel.Text = "Remote Daily.Claim tidak ditemukan"
			end
		end

		task.wait(0.5)
	end
end)

--// Close & Cleanup
CloseBtn.MouseButton1Click:Connect(function()
	isDestroyed = true
	isRunning = false
	runToken += 1

	if resizeTween then resizeTween:Cancel() end
	snowConn:Disconnect()
	scaleConn:Disconnect()
	dragConn:Disconnect()
	if idleConn then idleConn:Disconnect() end

	ScreenGui:Destroy()
end)

--// ===== Auto Spin + Auto Use (Steal / Gift) =====
do
	local SPIN_DELAY = 10    -- animasi spin 5 dtk + hadiah 5 dtk
	local USE_DISTANCE = 10  -- batas jarak Steal/Gift dari game
	local ITEM_SECONDS = 60  -- item hangus setelah ini
	local W, H = CONFIG.FrameWidth, CONFIG.FrameHeight
	local TOP = CONFIG.TopBarHeight

	local panel = create("Frame", {
		Name = "SpinPanel",
		Size = UDim2.new(0, W, 0, H),
		Position = UDim2.new(0.5, (W / 2 + 8) * uiScale.Scale, 0.5, -H / 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Active = true,
		ClipsDescendants = true,
	}, ScreenGui)
	addCorner(panel, 16)
	addStroke(panel, COLORS.Gold, 0.25, 1.5)
	create("UIGradient", {
		Color = ColorSequence.new(COLORS.BgAccent, COLORS.TopBar),
		Rotation = 90,
	}, panel)

	local scale = create("UIScale", { Scale = uiScale.Scale }, panel)
	uiScale:GetPropertyChangedSignal("Scale"):Connect(function()
		scale.Scale = uiScale.Scale
	end)

	-- salju
	local snow = create("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 1 }, panel)
	local flakes = {}
	for i = 1, CONFIG.SnowCount do
		local size = rng:NextInteger(3, 7)
		local dot = create("Frame", {
			Size = UDim2.new(0, size, 0, size),
			BackgroundColor3 = (i % 4 == 0) and COLORS.Gold or COLORS.Ice,
			BackgroundTransparency = rng:NextNumber(0.35, 0.7),
			BorderSizePixel = 0,
		}, snow)
		addCorner(dot, size)
		flakes[i] = { gui = dot, x = rng:NextNumber(0.02, 0.96), y = rng:NextNumber(0, 1), speed = rng:NextNumber(0.07, 0.19) }
	end
	local fallConn = RunService.RenderStepped:Connect(function(dt)
		for _, f in ipairs(flakes) do
			f.y = (f.y + f.speed * dt) % 1
			f.gui.Position = UDim2.new(f.x, 0, f.y, 0)
		end
	end)

	-- header
	local header = create("Frame", { Size = UDim2.new(1, 0, 0, TOP), BackgroundTransparency = 1, Active = true, ZIndex = 3 }, panel)
	create("TextLabel", {
		Size = UDim2.new(1, -54, 1, 0),
		Position = UDim2.new(0, 14, 0, 0),
		BackgroundTransparency = 1,
		Text = "🎡 Spin Wheel",
		TextColor3 = COLORS.Gold,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, header)
	local mini = create("TextButton", {
		Size = UDim2.new(0, 26, 0, 26),
		Position = UDim2.new(1, -34, 0.5, -13),
		BackgroundColor3 = COLORS.ChipBg,
		Text = "−",
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 16,
	}, header)
	addCorner(mini, 13)
	local line = create("Frame", {
		Size = UDim2.new(1, -28, 0, 2),
		Position = UDim2.new(0, 14, 1, -2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, header)
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, COLORS.Crimson),
			ColorSequenceKeypoint.new(0.5, COLORS.Text),
			ColorSequenceKeypoint.new(1, COLORS.Emerald),
		}),
	}, line)

	local body = create("Frame", {
		Size = UDim2.new(1, 0, 0, H - TOP),
		Position = UDim2.new(0, 0, 0, TOP),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, panel)

	local kecil = false
	mini.MouseButton1Click:Connect(function()
		kecil = not kecil
		mini.Text = kecil and "+" or "−"
		body.Visible = not kecil
		snow.Visible = not kecil
		panel.Size = UDim2.new(0, W, 0, kecil and TOP or H)
	end)

	local function chip(parent, props)
		props.BackgroundColor3 = COLORS.ChipBg
		props.BackgroundTransparency = props.BackgroundTransparency or 0.2
		props.TextColor3 = COLORS.Text
		props.Font = Enum.Font.GothamMedium
		props.TextSize = 13
		props.TextTruncate = Enum.TextTruncate.AtEnd
		local b = create("TextButton", props, parent)
		addCorner(b, 10)
		local st = addStroke(b, COLORS.GoldSoft, 0.6)
		return b, st
	end

	local spinBtn, setSpin = toggleRow(10, "🎡 Auto Spin", body)

	local function pickRow(posY, text)
		local b, st = chip(body, {
			Size = UDim2.new(1, -24, 0, 42),
			Position = UDim2.new(0, 12, 0, posY),
			Text = "   " .. text,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		return { button = b, stroke = st, default = "   " .. text }
	end

	local picks = {
		Steal = pickRow(58, "🎯 Steal: pilih pemain  ›"),
		Gift = pickRow(106, "🎁 Gift: pilih pemain  ›"),
	}

	local status = create("TextLabel", {
		Size = UDim2.new(1, -28, 0, 40),
		Position = UDim2.new(0, 14, 0, 154),
		BackgroundTransparency = 1,
		Text = "Siap",
		TextColor3 = COLORS.MutedText,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, body)

	local list = create("ScrollingFrame", {
		Size = UDim2.new(1, -24, 1, -18),
		Position = UDim2.new(0, 12, 0, 10),
		BackgroundColor3 = COLORS.TopBar,
		BorderSizePixel = 0,
		Visible = false,
		Active = true,
		ZIndex = 10,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = COLORS.Gold,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0),
	}, body)
	addCorner(list, 10)
	create("UIListLayout", { Padding = UDim.new(0, 4) }, list)

	local target = {}
	local picking = nil
	local item = nil -- item yang menunggu dipakai
	local itemExpire = 0
	local spinOn = false
	local spinToken = 0

	local function setText(text)
		if not isDestroyed then status.Text = text end
	end

	local function getRemote(name)
		local wheel = ReplicatedStorage:FindFirstChild("PrizeWheel")
		local remotes = wheel and wheel:FindFirstChild("Remotes")
		return remotes and remotes:FindFirstChild(name)
	end

	-- pakai item begitu target berada dalam jangkauan (sekali per item)
	local function rootOf(plr)
		local char = plr.Character
		return char and char:FindFirstChild("HumanoidRootPart")
	end

	local function useItem()
		if not item or isDestroyed then return end
		if os.clock() > itemExpire then
			setText(item .. " hangus (lewat 60 detik)")
			item = nil
			return
		end
		local plr = target[item] and Players:GetPlayerByUserId(target[item])
		if not plr then
			setText("Dapat " .. item .. ". Pilih target " .. item)
			return
		end
		local mine, theirs = rootOf(LocalPlayer), rootOf(plr)
		if not mine or not theirs then return end
		local jarak = (mine.Position - theirs.Position).Magnitude
		if jarak > USE_DISTANCE then
			setText(string.format("%s: dekati %s (%d stud, sisa %d dtk)",
				item, plr.DisplayName, math.floor(jarak), math.floor(itemExpire - os.clock())))
			return
		end
		local use = getRemote("UseItem")
		if not use then
			setText("Remote UseItem tidak ditemukan")
			return
		end
		local kind = item
		item = nil
		use:FireServer(plr)
		setText(kind .. " dikirim ke " .. plr.DisplayName)
	end

	task.spawn(function()
		while not isDestroyed and ScreenGui.Parent do
			useItem()
			task.wait(0.3)
		end
	end)

	-- cegah kamera game pindah ke wheel (butuh getconnections)
	local blocked = {}
	local function blockWheelCamera()
		local enter = getRemote("EnterWheel")
		if not enter or typeof(getconnections) ~= "function" then return end
		for _, c in ipairs(getconnections(enter.OnClientEvent)) do
			if not blocked[c] and pcall(function() c:Disable() end) then
				blocked[c] = true
			end
		end
	end
	local function restoreWheelCamera()
		for c in pairs(blocked) do
			pcall(function() c:Enable() end)
		end
		table.clear(blocked)
	end

	-- simpan kecepatan normal, lalu kembalikan setelah keluar wheel
	local normal = nil
	local function humanoid()
		local char = LocalPlayer.Character
		return char and char:FindFirstChildOfClass("Humanoid")
	end
	local function saveMovement()
		local hum = humanoid()
		if hum and hum.WalkSpeed > 0 then
			normal = { hum.WalkSpeed, hum.JumpPower, hum.JumpHeight }
		end
	end
	local function leaveWheel()
		local leave = getRemote("LeaveWheel")
		if leave then leave:FireServer() end
		task.wait(0.5)
		local hum = humanoid()
		if not hum then return end
		if hum.RootPart then hum.RootPart.Anchored = false end
		if normal then
			hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = normal[1], normal[2], normal[3]
		end
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		pcall(function()
			require(LocalPlayer.PlayerScripts.PlayerModule):GetControls():Enable()
		end)
	end

	-- masuk wheel lewat ProximityPrompt
	local function enterWheel()
		if typeof(fireproximityprompt) ~= "function" then return end
		local node = workspace
		for _, name in ipairs({ "ChristmasTown", "Props", "Wheel_Stand", "Extras", "SpinButtonSpot", "WheelPrompt" }) do
			node = node and node:FindFirstChild(name)
		end
		if node then
			pcall(fireproximityprompt, node)
		end
	end

	local function refreshList()
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
		local function add(text, onClick)
			local b = chip(list, { Size = UDim2.new(1, -6, 0, 30), Text = text, ZIndex = 11, BackgroundTransparency = 0 })
			b.MouseButton1Click:Connect(function()
				list.Visible = false
				onClick()
			end)
		end
		local kind = picking
		local row = picks[kind]
		add("✖ Kosongkan target", function()
			target[kind] = nil
			row.button.Text = row.default
			row.stroke.Color = COLORS.GoldSoft
		end)
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local userId, name = plr.UserId, plr.DisplayName
				add(name .. " (@" .. plr.Name .. ")", function()
					target[kind] = userId
					row.button.Text = "   " .. (kind == "Steal" and "🎯 " or "🎁 ") .. kind .. ": " .. name
					row.stroke.Color = COLORS.Gold
					useItem()
				end)
			end
		end
	end

	for kind, row in pairs(picks) do
		row.button.MouseButton1Click:Connect(function()
			picking = kind
			refreshList()
			list.Visible = true
		end)
	end

	local addedConn = Players.PlayerAdded:Connect(function()
		if list.Visible then refreshList() end
	end)
	local removingConn = Players.PlayerRemoving:Connect(function()
		task.defer(function()
			if not isDestroyed and list.Visible then refreshList() end
		end)
	end)

	spinBtn.MouseButton1Click:Connect(function()
		spinOn = not spinOn
		setSpin(spinOn)
		spinToken += 1
		if not spinOn then
			restoreWheelCamera()
			setText("Siap")
			task.spawn(leaveWheel)
			return
		end
		blockWheelCamera()

		local token = spinToken
		task.spawn(function()
			while token == spinToken and not isDestroyed do
				if item then
					task.wait(1) -- tahan spin sampai item dipakai
				else
					local spin = getRemote("Spin")
					if spin then
						blockWheelCamera()
						saveMovement()
						enterWheel()
						task.wait(1)
						if token ~= spinToken then break end
						setText("Menunggu balasan spin...")
						local res = table.pack(pcall(function() return spin:InvokeServer() end))
						local parts = {}
						for i = 2, res.n do parts[#parts + 1] = tostring(res[i]) end
						local info = table.concat(parts, ", ")
						print("[Spin]", res[1], info)
						if token == spinToken and not item then
							setText((res[1] and "Balasan spin: " or "Spin error: ") .. (info ~= "" and info or "kosong"))
						end
					else
						setText("Remote Spin tidak ditemukan")
					end
					task.wait(6) -- tunggu animasi spin selesai
					leaveWheel()
					task.wait(SPIN_DELAY - 6)
				end
			end
		end)
	end)

	local notify = getRemote("Notify")
	local notifyConn = notify and notify.OnClientEvent:Connect(function(tipe, nama)
		if tipe == "Message" then
			print("[Notify]", nama)
			if spinOn then setText(tostring(nama)) end
		elseif tipe == "Result" and (nama == "Steal" or nama == "Gift") then
			item = nama
			itemExpire = os.clock() + ITEM_SECONDS
			useItem()
		end
	end)
	if not notify then setText("Remote Notify tidak ditemukan") end

	-- selama Auto Spin ON, kamera tetap mengikuti karakter
	RunService:BindToRenderStep("FebyCamera", Enum.RenderPriority.Last.Value, function()
		if not spinOn then return end
		local cam = workspace.CurrentCamera
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and (cam.CameraType ~= Enum.CameraType.Custom or cam.CameraSubject ~= hum) then
			cam.CameraType = Enum.CameraType.Custom
			cam.CameraSubject = hum
		end
	end)

	task.spawn(leaveWheel)

	local dragFrom, startAt, dragTouch
	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragTouch, dragFrom, startAt = input, input.Position, panel.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragTouch = nil end
			end)
		end
	end)
	local moveConn = UserInputService.InputChanged:Connect(function(input)
		if dragTouch and (input == dragTouch or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = input.Position - dragFrom
			panel.Position = UDim2.new(startAt.X.Scale, startAt.X.Offset + d.X, startAt.Y.Scale, startAt.Y.Offset + d.Y)
		end
	end)

	ScreenGui.Destroying:Connect(function()
		isDestroyed = true
		fallConn:Disconnect()
		RunService:UnbindFromRenderStep("FebyCamera")
		task.spawn(leaveWheel)
		restoreWheelCamera()
		addedConn:Disconnect()
		removingConn:Disconnect()
		moveConn:Disconnect()
		if notifyConn then notifyConn:Disconnect() end
	end)
end
