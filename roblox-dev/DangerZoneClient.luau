-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  위험구역 파밍 & 약탈전 — ② 클라이언트 스크립트 (HUD · 대시 · 공격)     ║
-- ║  붙여넣는 곳 : Explorer → StarterPlayer → StarterPlayerScripts         ║
-- ║              → LocalScript 하나 (종류는 꼭 LocalScript!)               ║
-- ╚══════════════════════════════════════════════════════════════════════╝
--
--  [이 스크립트가 하는 일]
--   • 화면 위에 현재 구역(안전구역 / 위험구역 / 구역 밖), 가방 칸(3 / 10), 보유 코인 표시
--   • E키 또는 오른쪽 아래 '대시' 버튼 → 대시
--   • 위험구역에서 검을 들고 클릭(또는 F키 / '공격' 버튼) → 서버에 공격 요청
--   • 서버가 보내 주는 메시지(정산 완료, 가방 가득 참 등)를 화면에 잠깐 띄움
--
--  ※ 서버 스크립트(DangerZoneServer)를 먼저 넣어야 동작합니다.
--     (서버가 DZ_Attack / DZ_Notify / DZ_Swing 이라는 RemoteEvent 를 자동으로 만들어요)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- 서버 스크립트가 만들어 주는 RemoteEvent 3개를 기다림
local AttackRemote = ReplicatedStorage:WaitForChild("DZ_Attack", 20)
local NotifyRemote = ReplicatedStorage:WaitForChild("DZ_Notify", 20)
local SwingRemote  = ReplicatedStorage:WaitForChild("DZ_Swing", 20)
if not (AttackRemote and NotifyRemote and SwingRemote) then
	warn("[위험구역] 서버 스크립트(DangerZoneServer)를 먼저 넣어 주세요. RemoteEvent 를 찾지 못했어요.")
	return
end

local SWORD_NAME = "약탈용 검"

-- ── 색상 ──
local COLOR_PANEL   = Color3.fromRGB(18, 21, 31)
local COLOR_TEXT    = Color3.fromRGB(240, 243, 250)
local COLOR_MUTED   = Color3.fromRGB(150, 158, 178)
local COLOR_SAFE    = Color3.fromRGB(70, 225, 140)
local COLOR_DANGER  = Color3.fromRGB(255, 85, 85)
local COLOR_OUTSIDE = Color3.fromRGB(160, 168, 190)
local COLOR_GOLD    = Color3.fromRGB(255, 205, 70)
local COLOR_GOOD    = Color3.fromRGB(95, 230, 150)
local COLOR_WARN    = Color3.fromRGB(255, 190, 70)
local COLOR_BAD     = Color3.fromRGB(255, 110, 110)
local COLOR_HIT     = Color3.fromRGB(255, 235, 150)

-- 12345 → "12,345"
local function formatNumber(amount)
	local text = tostring(math.floor(tonumber(amount) or 0))
	local grouped = string.gsub(string.reverse(text), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(grouped), "^,", ""))
end

-- ══════════════════════════════════════════════════════════════════════
-- 🖥 1. HUD 만들기 — ScreenGui 를 코드로 직접 만듭니다 (Ui 편집 필요 없음!)
-- ══════════════════════════════════════════════════════════════════════
local oldGui = playerGui:FindFirstChild("DangerZoneHUD")
if oldGui then oldGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "DangerZoneHUD"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function makeTextLabel(parent, text, fontSize, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.GothamBold
	label.TextSize = fontSize
	label.TextColor3 = color or COLOR_TEXT
	label.Text = text
	label.Parent = parent
	return label
end

local function addCorner(parent, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius
	corner.Parent = parent
	return corner
end

-- ── 1-1. 위험구역일 때 화면 가장자리가 빨갛게 빛나는 테두리 ──
local vignette = Instance.new("Frame")
vignette.Name = "DangerVignette"
vignette.Size = UDim2.fromScale(1, 1)
vignette.BackgroundTransparency = 1
vignette.BorderSizePixel = 0
vignette.Parent = gui

local vignetteStroke = Instance.new("UIStroke")
vignetteStroke.Thickness = 8
vignetteStroke.Color = COLOR_DANGER
vignetteStroke.Transparency = 1
vignetteStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
vignetteStroke.Parent = vignette

-- ── 1-2. 화면 위 가운데: 현재 구역 표시 (안전구역 / 위험구역 / 구역 밖) ──
local zonePill = Instance.new("Frame")
zonePill.Name = "ZonePill"
zonePill.AnchorPoint = Vector2.new(0.5, 0)
zonePill.Position = UDim2.new(0.5, 0, 0, 16)
zonePill.Size = UDim2.fromOffset(230, 50)
zonePill.BackgroundColor3 = COLOR_PANEL
zonePill.BackgroundTransparency = 0.08
zonePill.BorderSizePixel = 0
zonePill.Parent = gui
addCorner(zonePill, UDim.new(1, 0))

local zonePillStroke = Instance.new("UIStroke")
zonePillStroke.Thickness = 2
zonePillStroke.Color = COLOR_OUTSIDE
zonePillStroke.Transparency = 0.15
zonePillStroke.Parent = zonePill

local zoneDot = Instance.new("Frame")
zoneDot.Name = "ZoneDot"
zoneDot.AnchorPoint = Vector2.new(0, 0.5)
zoneDot.Position = UDim2.new(0, 20, 0.5, 0)
zoneDot.Size = UDim2.fromOffset(16, 16)
zoneDot.BackgroundColor3 = COLOR_OUTSIDE
zoneDot.BorderSizePixel = 0
zoneDot.Parent = zonePill
addCorner(zoneDot, UDim.new(1, 0))

local zoneLabel = makeTextLabel(zonePill, "확인 중...", 22, COLOR_TEXT)
zoneLabel.Name = "ZoneLabel"
zoneLabel.Position = UDim2.new(0, 46, 0, 0)
zoneLabel.Size = UDim2.new(1, -58, 1, 0)
zoneLabel.TextXAlignment = Enum.TextXAlignment.Left

-- ── 1-3. 왼쪽 위: 보유 코인 ──
local cashPanel = Instance.new("Frame")
cashPanel.Name = "CashPanel"
cashPanel.Position = UDim2.new(0, 18, 0, 16)
cashPanel.Size = UDim2.fromOffset(196, 80)
cashPanel.BackgroundColor3 = COLOR_PANEL
cashPanel.BackgroundTransparency = 0.08
cashPanel.BorderSizePixel = 0
cashPanel.Parent = gui
addCorner(cashPanel, UDim.new(0, 14))

local cashStroke = Instance.new("UIStroke")
cashStroke.Color = Color3.fromRGB(255, 255, 255)
cashStroke.Transparency = 0.85
cashStroke.Thickness = 1
cashStroke.Parent = cashPanel

local cashTitle = makeTextLabel(cashPanel, "보유 코인", 13, COLOR_MUTED)
cashTitle.Position = UDim2.fromOffset(16, 10)
cashTitle.Size = UDim2.fromOffset(164, 18)
cashTitle.TextXAlignment = Enum.TextXAlignment.Left

local cashValue = makeTextLabel(cashPanel, "0", 30, COLOR_GOLD)
cashValue.Name = "CashValue"
cashValue.Position = UDim2.fromOffset(16, 30)
cashValue.Size = UDim2.fromOffset(164, 40)
cashValue.TextXAlignment = Enum.TextXAlignment.Left

-- ── 1-4. 오른쪽 위: 가방 (미정산 전리품) ──
local bagPanel = Instance.new("Frame")
bagPanel.Name = "BagPanel"
bagPanel.AnchorPoint = Vector2.new(1, 0)
bagPanel.Position = UDim2.new(1, -18, 0, 16)
bagPanel.Size = UDim2.fromOffset(238, 96)
bagPanel.BackgroundColor3 = COLOR_PANEL
bagPanel.BackgroundTransparency = 0.08
bagPanel.BorderSizePixel = 0
bagPanel.Parent = gui
addCorner(bagPanel, UDim.new(0, 14))

local bagStroke = Instance.new("UIStroke")
bagStroke.Color = Color3.fromRGB(255, 255, 255)
bagStroke.Transparency = 0.85
bagStroke.Thickness = 1
bagStroke.Parent = bagPanel

local bagTitle = makeTextLabel(bagPanel, "가방 (미정산 전리품)", 13, COLOR_MUTED)
bagTitle.Position = UDim2.fromOffset(16, 10)
bagTitle.Size = UDim2.fromOffset(206, 18)
bagTitle.TextXAlignment = Enum.TextXAlignment.Right

local bagValue = makeTextLabel(bagPanel, "0 / 10", 26, COLOR_TEXT)
bagValue.Name = "BagValue"
bagValue.Position = UDim2.fromOffset(16, 28)
bagValue.Size = UDim2.fromOffset(206, 32)
bagValue.TextXAlignment = Enum.TextXAlignment.Right

local bagWorth = makeTextLabel(bagPanel, "정산 예상: 0 코인", 13, COLOR_MUTED, Enum.Font.Gotham)
bagWorth.Name = "BagWorth"
bagWorth.Position = UDim2.fromOffset(16, 60)
bagWorth.Size = UDim2.fromOffset(206, 18)
bagWorth.TextXAlignment = Enum.TextXAlignment.Right

local bagBarBg = Instance.new("Frame")
bagBarBg.Name = "BagBarBg"
bagBarBg.Position = UDim2.fromOffset(16, 82)
bagBarBg.Size = UDim2.fromOffset(206, 8)
bagBarBg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
bagBarBg.BackgroundTransparency = 0.85
bagBarBg.BorderSizePixel = 0
bagBarBg.Parent = bagPanel
addCorner(bagBarBg, UDim.new(1, 0))

local bagBarFill = Instance.new("Frame")
bagBarFill.Name = "BagBarFill"
bagBarFill.Size = UDim2.new(0, 0, 1, 0)
bagBarFill.BackgroundColor3 = COLOR_GOLD
bagBarFill.BorderSizePixel = 0
bagBarFill.Parent = bagBarBg
addCorner(bagBarFill, UDim.new(1, 0))

-- ── 1-5. 가운데 위: 서버가 보내는 메시지(토스트)가 잠깐 뜨는 곳 ──
local toastContainer = Instance.new("Frame")
toastContainer.Name = "Toasts"
toastContainer.AnchorPoint = Vector2.new(0.5, 0)
toastContainer.Position = UDim2.new(0.5, 0, 0, 76)
toastContainer.Size = UDim2.new(1, 0, 0, 0)
toastContainer.AutomaticSize = Enum.AutomaticSize.Y
toastContainer.BackgroundTransparency = 1
toastContainer.Parent = gui

local toastLayout = Instance.new("UIListLayout")
toastLayout.FillDirection = Enum.FillDirection.Vertical
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
toastLayout.VerticalAlignment = Enum.VerticalAlignment.Top
toastLayout.Padding = UDim.new(0, 6)
toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
toastLayout.Parent = toastContainer

-- ── 1-6. 화면 가운데: 구역에 들어갈 때 크게 뜨는 배너 ──
local banner = Instance.new("TextLabel")
banner.Name = "ZoneBanner"
banner.AnchorPoint = Vector2.new(0.5, 0.5)
banner.Position = UDim2.new(0.5, 0, 0.3, 0)
banner.Size = UDim2.fromOffset(700, 64)
banner.BackgroundTransparency = 1
banner.Font = Enum.Font.GothamBold
banner.TextSize = 36
banner.TextColor3 = COLOR_TEXT
banner.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
banner.TextStrokeTransparency = 0.4
banner.TextTransparency = 1
banner.Text = ""
banner.Parent = gui

-- ── 1-7. 오른쪽 아래: 공격 / 대시 버튼 ──
local buttonArea = Instance.new("Frame")
buttonArea.Name = "Buttons"
buttonArea.AnchorPoint = Vector2.new(1, 1)
buttonArea.Position = UDim2.new(1, -20, 1, -20)
buttonArea.Size = UDim2.fromOffset(240, 114)
buttonArea.BackgroundTransparency = 1
buttonArea.Parent = gui

local function makeCircleButton(name, positionX, backgroundColor, borderColor, mainText, hintText)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Position = UDim2.fromOffset(positionX, 0)
	button.Size = UDim2.fromOffset(114, 114)
	button.BackgroundColor3 = backgroundColor
	button.BackgroundTransparency = 0.15
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.Font = Enum.Font.GothamBold
	button.TextSize = 22
	button.TextColor3 = COLOR_TEXT
	button.Text = mainText
	button.Parent = buttonArea
	addCorner(button, UDim.new(1, 0))

	local stroke = Instance.new("UIStroke")
	stroke.Color = borderColor
	stroke.Transparency = 0.25
	stroke.Thickness = 2.5
	stroke.Parent = button

	local hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.BackgroundTransparency = 1
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -18)
	hint.Size = UDim2.fromOffset(110, 18)
	hint.Font = Enum.Font.Gotham
	hint.TextSize = 13
	hint.TextColor3 = Color3.fromRGB(255, 255, 255)
	hint.TextTransparency = 0.25
	hint.Text = hintText
	hint.Parent = button

	return button
end

local attackBtn = makeCircleButton("AttackButton", 0, Color3.fromRGB(150, 55, 55), Color3.fromRGB(255, 120, 120), "공격", "클릭 · F")
local dashBtn = makeCircleButton("DashButton", 126, Color3.fromRGB(50, 95, 150), Color3.fromRGB(120, 190, 255), "대시", "E 키")

-- ══════════════════════════════════════════════════════════════════════
-- 💬 2. 토스트 / 배너 보여 주기
-- ══════════════════════════════════════════════════════════════════════
local toastOrder = 0

local function showToast(message, kind)
	toastOrder = toastOrder + 1

	local textColor = COLOR_TEXT
	if kind == "good" then
		textColor = COLOR_GOOD
	elseif kind == "warn" then
		textColor = COLOR_WARN
	elseif kind == "bad" then
		textColor = COLOR_BAD
	elseif kind == "hit" then
		textColor = COLOR_HIT
	end

	-- 토스트가 너무 많이 쌓이면 오래된 것부터 정리 (최대 4개)
	local existing = {}
	for _, child in ipairs(toastContainer:GetChildren()) do
		if child:IsA("TextLabel") then
			table.insert(existing, child)
		end
	end
	while #existing >= 4 do
		local oldest = table.remove(existing, 1)
		if oldest then oldest:Destroy() end
	end

	local toast = Instance.new("TextLabel")
	toast.Name = "Toast"
	toast.LayoutOrder = toastOrder
	toast.Size = UDim2.new(0, 460, 0, 0)
	toast.AutomaticSize = Enum.AutomaticSize.Y
	toast.BackgroundColor3 = COLOR_PANEL
	toast.BackgroundTransparency = 0.12
	toast.BorderSizePixel = 0
	toast.Font = Enum.Font.GothamBold
	toast.TextSize = 17
	toast.TextColor3 = textColor
	toast.TextWrapped = true
	toast.Text = message
	toast.Parent = toastContainer
	addCorner(toast, UDim.new(0, 12))

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 9)
	padding.PaddingBottom = UDim.new(0, 9)
	padding.PaddingLeft = UDim.new(0, 14)
	padding.PaddingRight = UDim.new(0, 14)
	padding.Parent = toast

	-- 3초 뒤 스르륵 사라지기
	task.delay(3, function()
		if not toast.Parent then return end
		TweenService:Create(toast, TweenInfo.new(0.5), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		task.wait(0.55)
		if toast.Parent then
			toast:Destroy()
		end
	end)
end

local bannerToken = 0

local function showBanner(text, color)
	bannerToken = bannerToken + 1
	local token = bannerToken

	banner.Text = text
	banner.TextColor3 = color
	banner.TextTransparency = 0
	banner.Position = UDim2.new(0.5, 0, 0.32, 0)
	TweenService:Create(banner, TweenInfo.new(0.25), { Position = UDim2.new(0.5, 0, 0.3, 0) }):Play()

	task.delay(1.6, function()
		if token ~= bannerToken then return end
		local fade = TweenService:Create(banner, TweenInfo.new(0.4), { TextTransparency = 1 })
		fade:Play()
		fade.Completed:Connect(function()
			if token == bannerToken then
				banner.Text = ""
			end
		end)
	end)
end

-- ══════════════════════════════════════════════════════════════════════
-- 🔄 3. HUD 내용 갱신 (서버가 올려 준 Attribute 를 읽어서 표시)
-- ══════════════════════════════════════════════════════════════════════
local lastZone = nil

local function updateZoneUI(showChangeBanner)
	local zone = player:GetAttribute("Zone") or "outside"

	local zoneText = "구역 밖"
	local zoneColor = COLOR_OUTSIDE
	if zone == "safe" then
		zoneText = "안전구역"
		zoneColor = COLOR_SAFE
	elseif zone == "danger" then
		zoneText = "위험구역"
		zoneColor = COLOR_DANGER
	end

	zoneLabel.Text = zoneText
	zoneDot.BackgroundColor3 = zoneColor
	zonePillStroke.Color = zoneColor

	if zone == "danger" then
		TweenService:Create(vignetteStroke, TweenInfo.new(0.3), { Transparency = 0.35 }):Play()
	else
		TweenService:Create(vignetteStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	end

	if showChangeBanner and lastZone and lastZone ~= zone then
		if zone == "danger" then
			showBanner("위험구역 진입! PvP 켜짐", COLOR_DANGER)
		elseif zone == "safe" and lastZone == "danger" then
			showBanner("안전구역 도착 — 자동 정산!", COLOR_SAFE)
		end
	end

	lastZone = zone
end

local function updateBagUI()
	local count = player:GetAttribute("BagCount") or 0
	local capacity = math.max(player:GetAttribute("BagMax") or 10, 1)
	local worth = player:GetAttribute("BagValue") or 0
	local isFull = count >= capacity

	bagValue.Text = tostring(count) .. " / " .. tostring(capacity)
	bagValue.TextColor3 = isFull and COLOR_DANGER or COLOR_TEXT
	bagWorth.Text = "정산 예상: " .. formatNumber(worth) .. " 코인"
	bagBarFill.Size = UDim2.new(math.clamp(count / capacity, 0, 1), 0, 1, 0)
	bagBarFill.BackgroundColor3 = isFull and COLOR_DANGER or COLOR_GOLD
end

local function updateCashUI()
	cashValue.Text = formatNumber(player:GetAttribute("Cash") or 0)
end

-- ══════════════════════════════════════════════════════════════════════
-- ⚔️ 4. 공격 / 대시
-- ══════════════════════════════════════════════════════════════════════
local lastAttackRequest = -999
local lastDash = -999

-- 공격할 때 눈앞에 잠깐 번쩍이는 칼자국 효과 (내 화면에만 보임)
local function playSlashEffect()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local slash = Instance.new("Part")
	slash.Name = "DZ_SlashEffect"
	slash.Anchored = true
	slash.CanCollide = false
	slash.CanTouch = false
	slash.CanQuery = false
	slash.CastShadow = false
	slash.Material = Enum.Material.Neon
	slash.Color = Color3.fromRGB(255, 240, 180)
	slash.Transparency = 0.25
	slash.Size = Vector3.new(5.5, 0.4, 1.2)
	slash.CFrame = root.CFrame * CFrame.new(0, 0.3, -3.2) * CFrame.Angles(0, 0, math.rad(25))
	slash.Parent = workspace

	local tween = TweenService:Create(slash, TweenInfo.new(0.16), { Transparency = 1, Size = Vector3.new(6.5, 0.1, 1.6) })
	tween:Play()
	tween.Completed:Connect(function()
		slash:Destroy()
	end)
	task.delay(0.5, function()
		if slash.Parent then slash:Destroy() end
	end)
end

local function requestAttack()
	local cooldown = player:GetAttribute("AttackCooldown") or 0.6
	local now = os.clock()
	if now - lastAttackRequest < cooldown then return end
	lastAttackRequest = now
	AttackRemote:FireServer()
	playSlashEffect()
end

local function tryDash()
	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end

	local cooldown = player:GetAttribute("DashCooldown") or 2.5
	local now = os.clock()
	if now - lastDash < cooldown then return end
	lastDash = now

	-- 지금 걷고 있는 방향으로 대시 (가만히 있으면 카메라가 보는 방향으로)
	local direction = humanoid.MoveDirection
	if direction.Magnitude < 0.05 then
		local camera = workspace.CurrentCamera
		if camera then
			direction = camera.CFrame.LookVector
		end
	end
	direction = Vector3.new(direction.X, 0, direction.Z)
	if direction.Magnitude < 0.05 then return end
	direction = direction.Unit

	local dashSpeed = 95
	local velocity = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(direction.X * dashSpeed, math.max(velocity.Y, 0), direction.Z * dashSpeed)
end

-- 키보드 : E = 대시, F = 공격
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.E then
		tryDash()
	elseif input.KeyCode == Enum.KeyCode.F then
		requestAttack()
	end
end)

-- 화면 버튼 : 대시 / 공격
dashBtn.Activated:Connect(tryDash)
attackBtn.Activated:Connect(requestAttack)

-- 검을 들고 클릭하면 Tool.Activated 가 울림 → 공격!
local boundTools = {}

local function hookTool(child)
	if child:IsA("Tool") and child.Name == SWORD_NAME and not boundTools[child] then
		boundTools[child] = true
		child.Activated:Connect(requestAttack)
	end
end

local function hookToolContainer(container)
	if not container then return end
	container.ChildAdded:Connect(function(child)
		hookTool(child)
	end)
	for _, child in ipairs(container:GetChildren()) do
		hookTool(child)
	end
end

hookToolContainer(player:WaitForChild("Backpack", 10))
player.CharacterAdded:Connect(function(character)
	hookToolContainer(character)
end)
if player.Character then
	hookToolContainer(player.Character)
end

-- 버튼 위에 남은 대시 쿨다운 표시 (매 프레임 갱신)
RunService.RenderStepped:Connect(function()
	local now = os.clock()

	local dashCooldown = player:GetAttribute("DashCooldown") or 2.5
	local dashRemaining = lastDash + dashCooldown - now
	if dashRemaining > 0 then
		dashBtn.Text = string.format("%.1f초", dashRemaining)
		dashBtn.BackgroundTransparency = 0.45
	else
		dashBtn.Text = "대시"
		dashBtn.BackgroundTransparency = 0.15
	end

	local attackCooldown = player:GetAttribute("AttackCooldown") or 0.6
	local attackRemaining = lastAttackRequest + attackCooldown - now
	if attackRemaining > 0 then
		attackBtn.BackgroundTransparency = 0.45
	else
		attackBtn.BackgroundTransparency = 0.15
	end
end)

-- ══════════════════════════════════════════════════════════════════════
-- 📡 5. 서버가 보내는 신호 받기 + Attribute 변화 감지
-- ══════════════════════════════════════════════════════════════════════
NotifyRemote.OnClientEvent:Connect(function(message, kind)
	showToast(tostring(message), kind)
end)

SwingRemote.OnClientEvent:Connect(function(hitName, damage)
	if hitName then
		showToast("명중! " .. tostring(hitName) .. " 에게 " .. tostring(damage or 0) .. " 대미지", "hit")
	end
end)

player:GetAttributeChangedSignal("Zone"):Connect(function()
	updateZoneUI(true)
end)
player:GetAttributeChangedSignal("BagCount"):Connect(updateBagUI)
player:GetAttributeChangedSignal("BagMax"):Connect(updateBagUI)
player:GetAttributeChangedSignal("BagValue"):Connect(updateBagUI)
player:GetAttributeChangedSignal("Cash"):Connect(updateCashUI)

-- 첫 화면 그리기
updateZoneUI(false)
updateBagUI()
updateCashUI()
showToast("안전구역(초록 바닥)에서 시작! 빨간 위험구역에 들어가면 PvP 가 켜져요.", "info")
