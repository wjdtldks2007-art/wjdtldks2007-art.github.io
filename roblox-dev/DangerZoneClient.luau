-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  위험구역 파밍 & 약탈전 — ② 클라이언트 스크립트 (2단계 + 3단계 + 한/영) ║
-- ║  붙여넣는 곳 : Explorer → StarterPlayer → StarterPlayerScripts         ║
-- ║              → LocalScript 하나 (종류는 꼭 LocalScript!)               ║
-- ╚══════════════════════════════════════════════════════════════════════╝
--
--  [이 스크립트가 하는 일]
--   • 화면 HUD — 현재 구역 · 가방 · 보유 코인 · 실시간 미션 카드 · 공격/대시/상점 버튼
--   • 🛒 상점 창 — [코인 업그레이드] 탭 + [💎 VIP 패스 (로벅스)] 탭 (B 키 / 상점 부스에 가까이 가면 자동 열림)
--   • 위험구역에서 검을 들고 클릭(또는 F키 / '공격' 버튼) → 서버에 공격 요청
--   • 3D 안내 문구(게이트·상점·힐링 패드·랭킹판·전리품·보급 상자·보스)와 캐릭터 머리 위 칭호를
--     이 플레이어의 언어로 표시 (한국어 / English 자동)
--   • 서버가 보내 주는 메시지(정산 완료, 미션 완료, 보급 상자 등)를 화면에 토스트로 표시
--
--  ※ 서버 스크립트(DangerZoneServer)를 먼저 넣어야 동작합니다.
--     (서버가 DZ_Attack / DZ_Notify / DZ_Swing / DZ_Shop RemoteEvent 와 DZ_ShopConfig 를 자동으로 만들어요)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalizationService = nil
local okLocalization, localizationOrErr = pcall(function()
	return game:GetService("LocalizationService")
end)
if okLocalization then
	LocalizationService = localizationOrErr
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- 서버 스크립트가 만들어 주는 RemoteEvent 4개를 기다림
local AttackRemote = ReplicatedStorage:WaitForChild("DZ_Attack", 20)
local NotifyRemote = ReplicatedStorage:WaitForChild("DZ_Notify", 20)
local SwingRemote  = ReplicatedStorage:WaitForChild("DZ_Swing", 20)
local ShopRemote   = ReplicatedStorage:WaitForChild("DZ_Shop", 20)
if not (AttackRemote and NotifyRemote and SwingRemote and ShopRemote) then
	warn("[위험구역] 서버 스크립트(DangerZoneServer)를 먼저 넣어 주세요. RemoteEvent 를 찾지 못했어요.")
	return
end

local ShopConfig = ReplicatedStorage:WaitForChild("DZ_ShopConfig", 15)
if not ShopConfig then
	warn("[위험구역] 상점 설정(DZ_ShopConfig)을 찾지 못했어요. 서버 스크립트를 새 버전으로 붙여넣어 주세요.")
	return
end

-- ══════════════════════════════════════════════════════════════════════
-- 🌐 0. 언어 자동 감지 — player.LocaleId / LocalizationService.RobloxLocaleId
--    "ko" 로 시작하면 한국어, 그 외 모든 언어는 English!
-- ══════════════════════════════════════════════════════════════════════
local function detectLanguage()
	local raw = ""
	local okPlayerLocale, playerLocale = pcall(function()
		return player.LocaleId
	end)
	if okPlayerLocale and playerLocale ~= nil and tostring(playerLocale) ~= "" then
		raw = tostring(playerLocale)
	else
		local okService, serviceLocale = pcall(function()
			return LocalizationService and LocalizationService.RobloxLocaleId
		end)
		if okService and serviceLocale ~= nil then
			raw = tostring(serviceLocale)
		end
	end
	if raw == "" then return "ko" end
	if string.sub(string.lower(raw), 1, 2) == "ko" then
		return "ko"
	end
	return "en"
end

local LANG = detectLanguage()

local TEXT = {
	zoneSafe = { ko = "안전구역", en = "Safe Zone" },
	zoneDanger = { ko = "위험구역", en = "Danger Zone" },
	zoneOutside = { ko = "구역 밖", en = "Outside" },
	zoneChecking = { ko = "확인 중...", en = "Loading..." },
	cashTitle = { ko = "보유 코인", en = "Coins" },
	bagTitle = { ko = "가방 (미정산 전리품)", en = "Bag (unsettled loot)" },
	bagWorth = { ko = "정산 예상: %s 코인", en = "Estimated: %s coins" },
	shopButton = { ko = "🛒 상점  (B)", en = "🛒 Shop  (B)" },
	attack = { ko = "공격", en = "Attack" },
	dash = { ko = "대시", en = "Dash" },
	attackHint = { ko = "클릭 · F", en = "Click · F" },
	dashHint = { ko = "E 키", en = "E key" },
	dashSeconds = { ko = "%.1f초", en = "%.1fs" },
	bannerDanger = { ko = "위험구역 진입! PvP 켜짐", en = "Danger Zone! PvP ON" },
	bannerSafe = { ko = "안전구역 도착 — 자동 정산!", en = "Safe Zone — auto settled!" },
	hitToast = { ko = "명중! %s 에게 %s 대미지", en = "Hit! %s for %s damage" },
	welcomeToast = {
		ko = "안전구역에서 시작! B(🛒 상점)로 업그레이드하고 빨간 위험구역에서 파밍하세요.",
		en = "Start in the Safe Zone! Press B (🛒 Shop) to upgrade, then farm in the red Danger Zone.",
	},
	shopTitle = { ko = "🛒 안전기지 상점", en = "🛒 Safe Base Shop" },
	shopCash = { ko = "보유 코인: %s", en = "Coins: %s" },
	tabUpgrades = { ko = "코인 업그레이드", en = "Coin Upgrades" },
	tabPasses = { ko = "💎 VIP 패스 (로벅스)", en = "💎 VIP Passes (Robux)" },
	shopInfoUpgrades = {
		ko = "안전구역에서만 구매할 수 있어요 · 업그레이드는 자동 저장돼요",
		en = "Buy in the Safe Zone only · Upgrades are saved automatically",
	},
	shopInfoPasses = {
		ko = "로벅스(Robux)로 사는 영구 VIP 패스예요 · 보유 중이면 혜택이 바로 적용!",
		en = "Permanent VIP passes bought with Robux · perks apply instantly!",
	},
	levelFmt = { ko = "Lv%d / %d", en = "Lv%d / %d" },
	maxLevel = { ko = "최대 레벨!", en = "MAX Level!" },
	buyPrice = { ko = "구매 · %s 코인", en = "Buy · %s coins" },
	notEnoughBtn = { ko = "코인 부족 · %s", en = "Need %s coins" },
	maxBtn = { ko = "MAX", en = "MAX" },
	effectArrow = { ko = "Lv%d %s  →  Lv%d %s", en = "Lv%d %s  →  Lv%d %s" },
	shopSafeOnly = { ko = "안전구역에서만 구매할 수 있어요!", en = "You can only buy in the Safe Zone!" },
	passPermanent = { ko = "영구 혜택", en = "Permanent perk" },
	owned = { ko = "보유 중 ✅", en = "Owned ✅" },
	buyRobux = { ko = "로벅스로 구매", en = "Buy with Robux" },
	idNeeded = { ko = "ID 설정 필요", en = "ID needed" },
	idNeededBtn = { ko = "게임패스 ID 넣기 안내", en = "How to set Game Pass ID" },
	missionHeader = { ko = "🎯 실시간 미션", en = "🎯 Live Missions" },
	mission_loot = { ko = "전리품 %d개 모으기", en = "Collect %d loot items" },
	mission_settle = { ko = "안전구역에 %s 코인 정산", en = "Settle %s coins in Safe Zone" },
	mission_event = { ko = "보급 상자 열기 · 보스 처치", en = "Open a supply drop / beat the boss" },
	missionValue = { ko = "Lv%d · %d/%d · +%s", en = "Lv%d · %d/%d · +%s" },
	world_gate = { ko = "⚠ 위험구역 입구 ⚠", en = "⚠ DANGER ZONE ENTRANCE ⚠" },
	world_shop = { ko = "🛒 상점 · 상점 주인", en = "🛒 SHOP · Shopkeeper" },
	world_heal = { ko = "💚 힐링 패드 · 서 있으면 체력 회복", en = "💚 HEAL PAD · Stand here to restore HP" },
	world_supplyzone = { ko = "📦 보급 지대", en = "📦 SUPPLY ZONE" },
	world_supplydrop = { ko = "📦 대박 보급 상자", en = "📦 MEGA SUPPLY DROP" },
	world_supplydropHint = { ko = "다가가서 2초 기다리면 열려요! %d%%", en = "Stay close for 2s to open! %d%%" },
	world_boss = { ko = "🤖 위험구역 순찰 보스", en = "🤖 Danger Zone Patrol Boss" },
	world_bossHp = { ko = "체력 %d / %d", en = "HP %d / %d" },
	world_rankHeader = { ko = "🏆 실시간 코인 랭킹 TOP 8", en = "🏆 LIVE COIN RANKING TOP 8" },
	world_rankEmpty = { ko = "아직 기록이 없어요 — 첫 정산의 주인공이 되어 보세요!", en = "No records yet — be the first to settle!" },
	world_rankRow = { ko = "%d. %s — %s 코인 · %s", en = "%d. %s — %s coins · %s" },
	loot_coin = { ko = "코인", en = "Coin" },
	loot_gem = { ko = "보석", en = "Gem" },
	loot_relic = { ko = "황금 유물", en = "Golden Relic" },
	rank1 = { ko = "초보 약탈자", en = "Rookie" },
	rank2 = { ko = "숙련 사냥꾼", en = "Hunter" },
	rank3 = { ko = "강철 전사", en = "Knight" },
	rank4 = { ko = "위험구역 제왕", en = "Overlord" },
}

local function T(key, ...)
	local entry = TEXT[key]
	local value = key
	if entry then
		value = entry[LANG] or entry.en or entry.ko or key
	end
	if select("#", ...) > 0 then
		local ok, formatted = pcall(string.format, value, ...)
		if ok then
			return formatted
		end
	end
	return value
end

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

local SWORD_SLASH_COLORS = {
	Color3.fromRGB(255, 240, 180),
	Color3.fromRGB(205, 225, 255),
	Color3.fromRGB(120, 240, 255),
	Color3.fromRGB(255, 215, 70),
}

-- 어떤 레벨의 검이든 클릭 공격을 연결하기 위한 검 이름 목록 (한/영)
local SWORD_NAMES = {
	["약탈용 검"] = true, ["강철 검"] = true, ["사이버 블레이드"] = true, ["황금 대검"] = true,
	["Loot Sword"] = true, ["Steel Sword"] = true, ["Cyber Blade"] = true, ["Golden Greatsword"] = true,
}

-- 12345 → "12,345"
local function formatNumber(amount)
	local text = tostring(math.floor(tonumber(amount) or 0))
	local grouped = string.gsub(string.reverse(text), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(grouped), "^,", ""))
end

local function splitList(text)
	local list = {}
	for token in string.gmatch(tostring(text or ""), "[^,]+") do
		table.insert(list, token)
	end
	return list
end

local function parseNumberList(text)
	local list = {}
	for token in string.gmatch(tostring(text or ""), "[^,]+") do
		table.insert(list, tonumber(token) or 0)
	end
	return list
end

local function parseTextList(text)
	local list = {}
	for token in string.gmatch(tostring(text or ""), "[^|]+") do
		local value = token
		if value ~= "" then
			table.insert(list, value)
		end
	end
	return list
end

local function forEachDescendant(container, fn)
	for _, child in ipairs(container:GetChildren()) do
		fn(child)
		if #child:GetChildren() > 0 then
			forEachDescendant(child, fn)
		end
	end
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

local function addStroke(parent, color, thickness, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness or 1
	stroke.Transparency = transparency or 0.15
	stroke.Parent = parent
	return stroke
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
zonePill.Size = UDim2.fromOffset(250, 50)
zonePill.BackgroundColor3 = COLOR_PANEL
zonePill.BackgroundTransparency = 0.08
zonePill.BorderSizePixel = 0
zonePill.Parent = gui
addCorner(zonePill, UDim.new(1, 0))
local zonePillStroke = addStroke(zonePill, COLOR_OUTSIDE, 2, 0.15)

local zoneDot = Instance.new("Frame")
zoneDot.Name = "ZoneDot"
zoneDot.AnchorPoint = Vector2.new(0, 0.5)
zoneDot.Position = UDim2.new(0, 20, 0.5, 0)
zoneDot.Size = UDim2.fromOffset(16, 16)
zoneDot.BackgroundColor3 = COLOR_OUTSIDE
zoneDot.BorderSizePixel = 0
zoneDot.Parent = zonePill
addCorner(zoneDot, UDim.new(1, 0))

local zoneLabel = makeTextLabel(zonePill, T("zoneChecking"), 22, COLOR_TEXT)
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
addStroke(cashPanel, Color3.fromRGB(255, 255, 255), 1, 0.85)

local cashTitle = makeTextLabel(cashPanel, T("cashTitle"), 13, COLOR_MUTED)
cashTitle.Name = "CashTitle"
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
addStroke(bagPanel, Color3.fromRGB(255, 255, 255), 1, 0.85)

local bagTitle = makeTextLabel(bagPanel, T("bagTitle"), 13, COLOR_MUTED)
bagTitle.Name = "BagTitle"
bagTitle.Position = UDim2.fromOffset(16, 10)
bagTitle.Size = UDim2.fromOffset(206, 18)
bagTitle.TextXAlignment = Enum.TextXAlignment.Right

local bagValue = makeTextLabel(bagPanel, "0 / 10", 26, COLOR_TEXT)
bagValue.Name = "BagValue"
bagValue.Position = UDim2.fromOffset(16, 28)
bagValue.Size = UDim2.fromOffset(206, 32)
bagValue.TextXAlignment = Enum.TextXAlignment.Right

local bagWorth = makeTextLabel(bagPanel, T("bagWorth", "0"), 13, COLOR_MUTED, Enum.Font.Gotham)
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
toastContainer.ZIndex = 30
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

-- ── 1-7. 왼쪽 위(보유 코인 아래): 🛒 상점 버튼 ──
local shopButton = Instance.new("TextButton")
shopButton.Name = "ShopButton"
shopButton.Position = UDim2.new(0, 18, 0, 104)
shopButton.Size = UDim2.fromOffset(196, 46)
shopButton.BackgroundColor3 = Color3.fromRGB(54, 44, 104)
shopButton.BackgroundTransparency = 0.06
shopButton.BorderSizePixel = 0
shopButton.AutoButtonColor = true
shopButton.Font = Enum.Font.GothamBold
shopButton.TextSize = 17
shopButton.TextColor3 = COLOR_GOLD
shopButton.Text = T("shopButton")
shopButton.Parent = gui
addCorner(shopButton, UDim.new(0, 14))
addStroke(shopButton, COLOR_GOLD, 1.5, 0.35)

-- ── 1-8. 왼쪽 위(상점 버튼 아래): 실시간 미션 카드 (3단계) ──
local missionCard = Instance.new("Frame")
missionCard.Name = "MissionCard"
missionCard.Position = UDim2.new(0, 18, 0, 158)
missionCard.Size = UDim2.fromOffset(238, 172)
missionCard.BackgroundColor3 = COLOR_PANEL
missionCard.BackgroundTransparency = 0.1
missionCard.BorderSizePixel = 0
missionCard.Parent = gui
addCorner(missionCard, UDim.new(0, 14))
addStroke(missionCard, Color3.fromRGB(255, 255, 255), 1, 0.85)

local missionHeader = makeTextLabel(missionCard, T("missionHeader"), 13, COLOR_GOLD)
missionHeader.Name = "MissionHeader"
missionHeader.Position = UDim2.fromOffset(14, 8)
missionHeader.Size = UDim2.fromOffset(210, 18)
missionHeader.TextXAlignment = Enum.TextXAlignment.Left

local missionRows = {}
for index = 1, 3 do
	local row = Instance.new("Frame")
	row.Name = "MissionRow" .. index
	row.Position = UDim2.fromOffset(10, 30 + (index - 1) * 46)
	row.Size = UDim2.fromOffset(218, 42)
	row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	row.BackgroundTransparency = 0.94
	row.BorderSizePixel = 0
	row.Parent = missionCard
	addCorner(row, UDim.new(0, 9))

	local label = makeTextLabel(row, "", 12.5, COLOR_TEXT)
	label.Name = "MissionLabel"
	label.Position = UDim2.fromOffset(8, 4)
	label.Size = UDim2.fromOffset(204, 17)
	label.TextXAlignment = Enum.TextXAlignment.Left

	local barBg = Instance.new("Frame")
	barBg.Name = "MissionBarBg"
	barBg.Position = UDim2.fromOffset(8, 26)
	barBg.Size = UDim2.fromOffset(112, 7)
	barBg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	barBg.BackgroundTransparency = 0.82
	barBg.BorderSizePixel = 0
	barBg.Parent = row
	addCorner(barBg, UDim.new(1, 0))

	local barFill = Instance.new("Frame")
	barFill.Name = "MissionBarFill"
	barFill.Size = UDim2.new(0, 0, 1, 0)
	barFill.BackgroundColor3 = COLOR_GOOD
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	addCorner(barFill, UDim.new(1, 0))

	local value = makeTextLabel(row, "", 11.5, COLOR_GOLD)
	value.Name = "MissionValue"
	value.Position = UDim2.fromOffset(120, 20)
	value.Size = UDim2.fromOffset(92, 18)
	value.TextXAlignment = Enum.TextXAlignment.Right

	missionRows[index] = { Row = row, Label = label, BarFill = barFill, Value = value }
end

-- ── 1-9. 오른쪽 아래: 공격 / 대시 버튼 ──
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
	addStroke(button, borderColor, 2.5, 0.25)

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

local attackBtn = makeCircleButton("AttackButton", 0, Color3.fromRGB(150, 55, 55), Color3.fromRGB(255, 120, 120), T("attack"), T("attackHint"))
local dashBtn = makeCircleButton("DashButton", 126, Color3.fromRGB(50, 95, 150), Color3.fromRGB(120, 190, 255), T("dash"), T("dashHint"))

-- ══════════════════════════════════════════════════════════════════════
-- 🛒 2. 상점 창 — [코인 업그레이드] 탭 + [💎 VIP 패스 (로벅스)] 탭
-- ══════════════════════════════════════════════════════════════════════
-- 아래에서 정의될 함수들을 먼저 선언 (상점 행 버튼이 참조하므로)
local showToast
local isShopOpen = false
local isSafeZone
local openShop
local closeShop
local toggleShop

local LEVEL_ATTRIBUTES = { bag = "BagLevel", sword = "SwordLevel", speed = "SpeedLevel", health = "HealthLevel" }

local shopWindow = Instance.new("Frame")
shopWindow.Name = "ShopWindow"
shopWindow.AnchorPoint = Vector2.new(0.5, 0.5)
shopWindow.Position = UDim2.new(0.5, 0, 0.5, 0)
shopWindow.Size = UDim2.new(1, -32, 1, -80)
shopWindow.BackgroundColor3 = COLOR_PANEL
shopWindow.BackgroundTransparency = 0.03
shopWindow.BorderSizePixel = 0
shopWindow.Visible = false
shopWindow.Active = true
shopWindow.ZIndex = 20
shopWindow.Parent = gui
addCorner(shopWindow, UDim.new(0, 22))
addStroke(shopWindow, COLOR_GOLD, 1.6, 0.55)
local shopSizeConstraint = Instance.new("UISizeConstraint")
shopSizeConstraint.MaxSize = Vector2.new(620, 560)
shopSizeConstraint.Parent = shopWindow

local shopTitle = makeTextLabel(shopWindow, T("shopTitle"), 24, COLOR_TEXT)
shopTitle.Name = "ShopTitle"
shopTitle.Position = UDim2.fromOffset(22, 16)
shopTitle.Size = UDim2.fromOffset(320, 34)
shopTitle.TextXAlignment = Enum.TextXAlignment.Left

local shopCash = makeTextLabel(shopWindow, T("shopCash", "0"), 18, COLOR_GOLD)
shopCash.Name = "ShopCash"
shopCash.AnchorPoint = Vector2.new(1, 0)
shopCash.Position = UDim2.new(1, -66, 0, 20)
shopCash.Size = UDim2.fromOffset(240, 28)
shopCash.TextXAlignment = Enum.TextXAlignment.Right

local shopCloseButton = Instance.new("TextButton")
shopCloseButton.Name = "ShopCloseButton"
shopCloseButton.AnchorPoint = Vector2.new(1, 0)
shopCloseButton.Position = UDim2.new(1, -14, 0, 12)
shopCloseButton.Size = UDim2.fromOffset(40, 40)
shopCloseButton.BackgroundColor3 = Color3.fromRGB(40, 46, 66)
shopCloseButton.BackgroundTransparency = 0.1
shopCloseButton.BorderSizePixel = 0
shopCloseButton.Font = Enum.Font.GothamBold
shopCloseButton.TextSize = 18
shopCloseButton.TextColor3 = COLOR_TEXT
shopCloseButton.Text = "✕"
shopCloseButton.Parent = shopWindow
addCorner(shopCloseButton, UDim.new(0, 12))

local tabUpgrades = Instance.new("TextButton")
tabUpgrades.Name = "TabUpgrades"
tabUpgrades.Position = UDim2.fromOffset(18, 62)
tabUpgrades.Size = UDim2.fromOffset(190, 40)
tabUpgrades.BorderSizePixel = 0
tabUpgrades.Font = Enum.Font.GothamBold
tabUpgrades.TextSize = 14.5
tabUpgrades.Text = T("tabUpgrades")
tabUpgrades.Parent = shopWindow
addCorner(tabUpgrades, UDim.new(0, 12))

local tabPasses = Instance.new("TextButton")
tabPasses.Name = "TabPasses"
tabPasses.Position = UDim2.fromOffset(214, 62)
tabPasses.Size = UDim2.fromOffset(230, 40)
tabPasses.BorderSizePixel = 0
tabPasses.Font = Enum.Font.GothamBold
tabPasses.TextSize = 14.5
tabPasses.Text = T("tabPasses")
tabPasses.Parent = shopWindow
addCorner(tabPasses, UDim.new(0, 12))

local shopInfo = makeTextLabel(shopWindow, T("shopInfoUpgrades"), 13, COLOR_MUTED, Enum.Font.Gotham)
shopInfo.Name = "ShopInfo"
shopInfo.Position = UDim2.fromOffset(22, 108)
shopInfo.Size = UDim2.new(1, -44, 0, 22)
shopInfo.TextXAlignment = Enum.TextXAlignment.Left

local function makeRowsContainer(name)
	-- ScrollingFrame: 휴대폰처럼 화면이 작아도 상점 목록을 스크롤할 수 있어요!
	local container = Instance.new("ScrollingFrame")
	container.Name = name
	container.Position = UDim2.fromOffset(14, 136)
	container.Size = UDim2.new(1, -28, 1, -150)
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.ScrollingEnabled = true
	container.ScrollBarThickness = 4
	container.CanvasSize = UDim2.new(0, 0, 0, 0)
	container.AutomaticCanvasSize = Enum.AutomaticSize.Y
	container.Parent = shopWindow

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = container
	return container
end

local upgradeRows = makeRowsContainer("UpgradeRows")
local passRows = makeRowsContainer("PassRows")
passRows.Visible = false

local function makeShopRow(container, name, order, iconText)
	local row = Instance.new("Frame")
	row.Name = name
	row.LayoutOrder = order
	row.Size = UDim2.new(1, 0, 0, 86)
	row.BackgroundColor3 = Color3.fromRGB(24, 29, 46)
	row.BackgroundTransparency = 0.05
	row.BorderSizePixel = 0
	row.Parent = container
	addCorner(row, UDim.new(0, 14))
	addStroke(row, Color3.fromRGB(255, 255, 255), 1, 0.85)

	local icon = makeTextLabel(row, iconText, 32, COLOR_TEXT)
	icon.Name = "IconLabel"
	icon.Position = UDim2.fromOffset(10, 14)
	icon.Size = UDim2.fromOffset(52, 52)

	local nameLabel = makeTextLabel(row, "", 17, COLOR_TEXT)
	nameLabel.Name = "NameLabel"
	nameLabel.Position = UDim2.fromOffset(68, 7)
	nameLabel.Size = UDim2.new(1, -240, 0, 22)
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left

	local levelLabel = makeTextLabel(row, "", 12.5, COLOR_GOLD)
	levelLabel.Name = "LevelLabel"
	levelLabel.Position = UDim2.fromOffset(68, 29)
	levelLabel.Size = UDim2.fromOffset(260, 18)
	levelLabel.TextXAlignment = Enum.TextXAlignment.Left

	local effectLabel = makeTextLabel(row, "", 13, COLOR_MUTED, Enum.Font.Gotham)
	effectLabel.Name = "EffectLabel"
	effectLabel.Position = UDim2.fromOffset(68, 50)
	effectLabel.Size = UDim2.new(1, -236, 0, 28)
	effectLabel.TextXAlignment = Enum.TextXAlignment.Left
	effectLabel.TextWrapped = true

	local buyButton = Instance.new("TextButton")
	buyButton.Name = "BuyButton"
	buyButton.AnchorPoint = Vector2.new(1, 0.5)
	buyButton.Position = UDim2.new(1, -12, 0.5, 0)
	buyButton.Size = UDim2.fromOffset(156, 46)
	buyButton.BorderSizePixel = 0
	buyButton.Font = Enum.Font.GothamBold
	buyButton.TextSize = 14
	buyButton.TextColor3 = Color3.fromRGB(6, 16, 31)
	buyButton.Text = ""
	buyButton.Parent = row
	addCorner(buyButton, UDim.new(0, 12))

	return { Row = row, NameLabel = nameLabel, LevelLabel = levelLabel, EffectLabel = effectLabel, BuyButton = buyButton }
end

-- 업그레이드 행 4개 만들기 (설정은 서버가 DZ_ShopConfig 로 보내 줘요)
local upgradeRefs = {}
local upgradeOrder = splitList(ShopConfig:GetAttribute("Order"))
for index, key in ipairs(upgradeOrder) do
	local config = ShopConfig:FindFirstChild(key)
	if config then
		local row = makeShopRow(upgradeRows, "Row_" .. key, index, tostring(config:GetAttribute("Icon") or "⭐"))
		local displayName
		if LANG == "ko" then
			displayName = config:GetAttribute("DisplayName_ko")
		else
			displayName = config:GetAttribute("DisplayName_en")
		end
		row.NameLabel.Text = tostring(displayName or key)
		upgradeRefs[key] = {
			Row = row,
			BuyButton = row.BuyButton,
			LevelLabel = row.LevelLabel,
			EffectLabel = row.EffectLabel,
			DisplayName = tostring(displayName or key),
			MaxLevel = tonumber(config:GetAttribute("MaxLevel")) or 5,
			Prices = parseNumberList(config:GetAttribute("Prices")),
			EffectLabels = parseTextList(LANG == "ko" and config:GetAttribute("EffectLabels_ko") or config:GetAttribute("EffectLabels_en")),
			LevelAttribute = LEVEL_ATTRIBUTES[key] or (string.upper(string.sub(key, 1, 1)) .. string.sub(key, 2) .. "Level"),
		}
		row.BuyButton.Activated:Connect(function()
			if not isShopOpen or not isSafeZone() then
				showToast(T("shopSafeOnly"), "warn")
				return
			end
			ShopRemote:FireServer("upgrade", key)
		end)
	end
end

-- VIP 패스 행 4개 만들기
local passRefs = {}
local passOrder = splitList(ShopConfig:GetAttribute("PassOrder"))
for index, key in ipairs(passOrder) do
	local config = ShopConfig:FindFirstChild("pass_" .. key)
	if config then
		local row = makeShopRow(passRows, "PassRow_" .. key, index, tostring(config:GetAttribute("Icon") or "💎"))
		local displayName
		local desc
		if LANG == "ko" then
			displayName = config:GetAttribute("DisplayName_ko")
			desc = config:GetAttribute("Desc_ko")
		else
			displayName = config:GetAttribute("DisplayName_en")
			desc = config:GetAttribute("Desc_en")
		end
		row.NameLabel.Text = tostring(displayName or key)
		passRefs[key] = {
			Row = row,
			BuyButton = row.BuyButton,
			LevelLabel = row.LevelLabel,
			EffectLabel = row.EffectLabel,
			Desc = tostring(desc or ""),
			GamepassId = tonumber(config:GetAttribute("GamepassId")) or 0,
		}
		row.BuyButton.Activated:Connect(function()
			ShopRemote:FireServer("pass", key)
		end)
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 💬 3. 토스트 / 배너 보여 주기
-- ══════════════════════════════════════════════════════════════════════
local toastOrder = 0

function showToast(message, kind)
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
	elseif kind == "event" then
		textColor = COLOR_GOLD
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
	toast.Size = UDim2.new(0, 480, 0, 0)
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
-- 🔄 4. HUD 내용 갱신 (서버가 올려 준 Attribute 를 읽어서 표시)
-- ══════════════════════════════════════════════════════════════════════
local lastZone = nil

local function updateZoneUI(showChangeBanner)
	local zone = player:GetAttribute("Zone") or "outside"

	local zoneText = T("zoneOutside")
	local zoneColor = COLOR_OUTSIDE
	if zone == "safe" then
		zoneText = T("zoneSafe")
		zoneColor = COLOR_SAFE
	elseif zone == "danger" then
		zoneText = T("zoneDanger")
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
			showBanner(T("bannerDanger"), COLOR_DANGER)
		elseif zone == "safe" and lastZone == "danger" then
			showBanner(T("bannerSafe"), COLOR_SAFE)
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
	bagWorth.Text = T("bagWorth", formatNumber(worth))
	bagBarFill.Size = UDim2.new(math.clamp(count / capacity, 0, 1), 0, 1, 0)
	bagBarFill.BackgroundColor3 = isFull and COLOR_DANGER or COLOR_GOLD
end

local function updateCashUI()
	cashValue.Text = formatNumber(player:GetAttribute("Cash") or 0)
end

-- 미션 카드 갱신 (3단계)
local function getMissionTargetText(index, target)
	if index == 1 then
		return T("mission_loot", target)
	elseif index == 2 then
		return T("mission_settle", formatNumber(target))
	end
	return T("mission_event")
end

local function updateMissionsUI()
	for index = 1, 3 do
		local refs = missionRows[index]
		if refs then
			local progress = player:GetAttribute("Mission" .. index .. "Progress") or 0
			local target = math.max(player:GetAttribute("Mission" .. index .. "Target") or 5, 1)
			local reward = player:GetAttribute("Mission" .. index .. "Reward") or 0
			local tier = player:GetAttribute("Mission" .. index .. "Tier") or 1
			refs.Label.Text = getMissionTargetText(index, target)
			refs.BarFill.Size = UDim2.new(math.clamp(progress / target, 0, 1), 0, 1, 0)
			refs.Value.Text = T("missionValue", tier, math.min(progress, target), target, formatNumber(reward))
		end
	end
end

-- 상점 UI 갱신 (2·3단계)

local function refreshUpgradesUI()
	local cash = player:GetAttribute("Cash") or 0
	shopCash.Text = T("shopCash", formatNumber(cash))
	for _, key in ipairs(upgradeOrder) do
		local refs = upgradeRefs[key]
		if refs then
			local level = player:GetAttribute(refs.LevelAttribute) or 1
			refs.LevelLabel.Text = T("levelFmt", level, refs.MaxLevel)
			local currentLabel = refs.EffectLabels[level] or ""
			local nextLabel = refs.EffectLabels[level + 1]
			if level >= refs.MaxLevel then
				refs.EffectLabel.Text = currentLabel .. " · " .. T("maxLevel")
				refs.BuyButton.Text = T("maxBtn")
				refs.BuyButton.Active = false
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(60, 68, 90)
				refs.BuyButton.TextColor3 = Color3.fromRGB(190, 198, 215)
			else
				local price = refs.Prices[level] or 0
				refs.EffectLabel.Text = T("effectArrow", level, currentLabel, level + 1, nextLabel or "")
				refs.BuyButton.Active = true
				if cash >= price then
					refs.BuyButton.Text = T("buyPrice", formatNumber(price))
					refs.BuyButton.BackgroundColor3 = Color3.fromRGB(90, 180, 255)
					refs.BuyButton.TextColor3 = Color3.fromRGB(6, 16, 31)
				else
					refs.BuyButton.Text = T("notEnoughBtn", formatNumber(price))
					refs.BuyButton.BackgroundColor3 = Color3.fromRGB(82, 54, 64)
					refs.BuyButton.TextColor3 = Color3.fromRGB(255, 200, 200)
				end
			end
		end
	end
end

local function refreshPassesUI()
	for _, key in ipairs(passOrder) do
		local refs = passRefs[key]
		if refs then
			local owned = player:GetAttribute("Pass_" .. key) == true
			refs.LevelLabel.Text = T("passPermanent")
			refs.EffectLabel.Text = refs.Desc
			if owned then
				refs.BuyButton.Text = T("owned")
				refs.BuyButton.Active = false
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(46, 92, 70)
				refs.BuyButton.TextColor3 = Color3.fromRGB(170, 255, 210)
			elseif refs.GamepassId <= 0 then
				refs.BuyButton.Text = T("idNeededBtn")
				refs.BuyButton.Active = true
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(96, 76, 42)
				refs.BuyButton.TextColor3 = Color3.fromRGB(255, 226, 160)
			else
				refs.BuyButton.Text = T("buyRobux")
				refs.BuyButton.Active = true
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(255, 205, 70)
				refs.BuyButton.TextColor3 = Color3.fromRGB(40, 24, 0)
			end
		end
	end
end

local function refreshShopUI()
	refreshUpgradesUI()
	refreshPassesUI()
end

local function setShopTab(tabName)
	if tabName == "passes" then
		upgradeRows.Visible = false
		passRows.Visible = true
		shopInfo.Text = T("shopInfoPasses")
		tabUpgrades.BackgroundColor3 = Color3.fromRGB(38, 44, 66)
		tabUpgrades.TextColor3 = COLOR_MUTED
		tabPasses.BackgroundColor3 = COLOR_GOLD
		tabPasses.TextColor3 = Color3.fromRGB(40, 24, 0)
	else
		upgradeRows.Visible = true
		passRows.Visible = false
		shopInfo.Text = T("shopInfoUpgrades")
		tabUpgrades.BackgroundColor3 = COLOR_GOLD
		tabUpgrades.TextColor3 = Color3.fromRGB(40, 24, 0)
		tabPasses.BackgroundColor3 = Color3.fromRGB(38, 44, 66)
		tabPasses.TextColor3 = COLOR_MUTED
	end
	refreshShopUI()
end

function isSafeZone()
	return (player:GetAttribute("Zone") or "outside") == "safe"
end

function openShop()
	if not isSafeZone() then
		showToast(T("shopSafeOnly"), "warn")
		return
	end
	isShopOpen = true
	shopWindow.Visible = true
	refreshShopUI()
end

function closeShop()
	isShopOpen = false
	shopWindow.Visible = false
end

function toggleShop()
	if isShopOpen then
		closeShop()
	else
		openShop()
	end
end

setShopTab("upgrades")
shopButton.Activated:Connect(toggleShop)
shopCloseButton.Activated:Connect(closeShop)
tabUpgrades.Activated:Connect(function()
	setShopTab("upgrades")
end)
tabPasses.Activated:Connect(function()
	setShopTab("passes")
end)

-- ══════════════════════════════════════════════════════════════════════
-- ⚔️ 5. 공격 / 대시
-- ══════════════════════════════════════════════════════════════════════
local lastAttackRequest = -999
local lastDash = -999

-- 공격할 때 눈앞에 잠깐 번쩍이는 칼자국 효과 (내 화면에만 보임)
local function playSlashEffect()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local swordLevel = math.clamp(player:GetAttribute("SwordLevel") or 1, 1, #SWORD_SLASH_COLORS)
	local attackRange = player:GetAttribute("AttackRange") or 9
	local slash = Instance.new("Part")
	slash.Name = "DZ_SlashEffect"
	slash.Anchored = true
	slash.CanCollide = false
	slash.CanTouch = false
	slash.CanQuery = false
	slash.CastShadow = false
	slash.Material = Enum.Material.Neon
	slash.Color = SWORD_SLASH_COLORS[swordLevel]
	slash.Transparency = 0.25
	slash.Size = Vector3.new(attackRange * 0.62, 0.4, 1.2)
	slash.CFrame = root.CFrame * CFrame.new(0, 0.3, -(attackRange * 0.36)) * CFrame.Angles(0, 0, math.rad(25))
	slash.Parent = workspace

	local tween = TweenService:Create(slash, TweenInfo.new(0.16), { Transparency = 1, Size = Vector3.new(attackRange * 0.72, 0.1, 1.6) })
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

-- 키보드 : E = 대시, F = 공격, B = 상점, Escape = 상점 닫기
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.E then
		tryDash()
	elseif input.KeyCode == Enum.KeyCode.F then
		requestAttack()
	elseif input.KeyCode == Enum.KeyCode.B then
		toggleShop()
	elseif input.KeyCode == Enum.KeyCode.Escape then
		if isShopOpen then closeShop() end
	end
end)

-- 화면 버튼 : 대시 / 공격
dashBtn.Activated:Connect(tryDash)
attackBtn.Activated:Connect(requestAttack)

-- 검을 들고 클릭하면 Tool.Activated 가 울림 → 공격! (검 이름이 아니라 속성 DZ_Sword 로 구분 → 어떤 레벨 검이든 OK)
local boundTools = {}

local function hookTool(child)
	if child:IsA("Tool") and not boundTools[child] and (child:GetAttribute("DZ_Sword") == true or SWORD_NAMES[child.Name] == true) then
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
		dashBtn.Text = T("dashSeconds", dashRemaining)
		dashBtn.BackgroundTransparency = 0.45
	else
		dashBtn.Text = T("dash")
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
-- 📡 6. 서버가 보내는 신호 받기 + Attribute 변화 감지
-- ══════════════════════════════════════════════════════════════════════
NotifyRemote.OnClientEvent:Connect(function(message, kind)
	showToast(tostring(message), kind)
end)

SwingRemote.OnClientEvent:Connect(function(hitName, damage)
	if hitName then
		showToast(T("hitToast", tostring(hitName), tostring(damage or 0)), "hit")
	end
end)

player:GetAttributeChangedSignal("Zone"):Connect(function()
	updateZoneUI(true)
	if not isSafeZone() and isShopOpen then
		closeShop()
		showToast(T("shopSafeOnly"), "warn")
	end
end)
player:GetAttributeChangedSignal("BagCount"):Connect(updateBagUI)
player:GetAttributeChangedSignal("BagMax"):Connect(updateBagUI)
player:GetAttributeChangedSignal("BagValue"):Connect(updateBagUI)
player:GetAttributeChangedSignal("Cash"):Connect(function()
	updateCashUI()
	if isShopOpen then refreshShopUI() end
end)
for _, attributeName in ipairs({
	"BagLevel", "SwordLevel", "SpeedLevel", "HealthLevel",
	"Pass_bag2x", "Pass_cash2x", "Pass_protect", "Pass_superDash",
}) do
	player:GetAttributeChangedSignal(attributeName):Connect(function()
		if isShopOpen then refreshShopUI() end
	end)
end
for index = 1, 3 do
	for _, suffix in ipairs({ "Progress", "Target", "Reward", "Tier" }) do
		player:GetAttributeChangedSignal("Mission" .. index .. suffix):Connect(updateMissionsUI)
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🌐 7. 3D 안내 문구 · 랭킹판 · 전리품 이름표 · 머리 위 칭호를 내 언어로!
-- ══════════════════════════════════════════════════════════════════════
local WORLD_OFFSETS = { gate = 0, shop = 0, heal = 3.0, supplyzone = 3.4, supplydrop = 4.0, boss = 5.6, loot = 1.6 }
-- 3D 글자 크기는 픽셀(Offset)이 아니라 '스터드(Scale)' 단위! 멀리서는 자연스럽게 작아지고 가까이 가야 읽힘
local WORLD_SIZES = {
	gate = { 4.2, 1.1 },
	shop = { 3.4, 0.9 },
	heal = { 3.0, 0.75 },
	supplyzone = { 3.0, 0.75 },
	supplydrop = { 3.8, 1.5 },
	boss = { 4.0, 1.4 },
	loot = { 1.9, 0.55 },
}
-- 이 거리(스터드)를 벗어나면 3D 글자를 아예 표시하지 않아 멀리서 글자가 겹쳐 보이지 않음
local WORLD_MAX_DISTANCE = { gate = 32, shop = 22, heal = 20, supplyzone = 24, supplydrop = 32, boss = 35, loot = 18 }
-- 아주 가까이 붙어도 글자가 너무 커지지 않게 최대 폰트 크기(px) 제한
local WORLD_TEXT_MAX_SIZE = { gate = 26, shop = 24, heal = 22, supplyzone = 22, supplydrop = 24, boss = 24, loot = 18 }
local TITLE_SIZE_STUDS = { 2.4, 0.6 }
local TITLE_MAX_DISTANCE = 24
local TITLE_TEXT_MAX_SIZE = 20
local WORLD_COLORS  = {
	gate = Color3.fromRGB(255, 220, 120),
	shop = Color3.fromRGB(255, 225, 120),
	heal = Color3.fromRGB(150, 255, 190),
	supplyzone = Color3.fromRGB(255, 220, 130),
	supplydrop = Color3.fromRGB(255, 240, 160),
	boss = Color3.fromRGB(255, 150, 150),
	loot = Color3.fromRGB(255, 255, 255),
}

local worldGuiCache = {}

local function ensureBillboardLabel(part, kind)
	local entry = worldGuiCache[part]
	if entry and entry.label and entry.gui and entry.gui.Parent then
		return entry
	end
	local studSize = WORLD_SIZES[kind] or { 3.0, 0.8 }
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "DZ_LocalSign"
	billboard.Size = UDim2.new(studSize[1], 0, studSize[2], 0)   -- 스터드(Scale) 단위
	billboard.StudsOffset = Vector3.new(0, WORLD_OFFSETS[kind] or 2.6, 0)
	billboard.MaxDistance = WORLD_MAX_DISTANCE[kind] or 22       -- 가까이 가야 보이게
	billboard.AlwaysOnTop = false                               -- 멀리서 벽·구조물에 가려지면 표시 안 함
	billboard.Adornee = part
	billboard.Parent = part

	local label = Instance.new("TextLabel")
	label.Name = "LocalizedText"
	label.Size = UDim2.fromScale(0.96, 0.94)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextWrapped = true
	label.TextColor3 = WORLD_COLORS[kind] or Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.25
	label.Text = ""
	local sizeLimit = Instance.new("UITextSizeConstraint")
	sizeLimit.Name = "TextSizeLimit"
	sizeLimit.MaxTextSize = WORLD_TEXT_MAX_SIZE[kind] or 22
	sizeLimit.MinTextSize = 4
	sizeLimit.Parent = label
	label.Parent = billboard

	entry = { gui = billboard, label = label, kind = kind }
	worldGuiCache[part] = entry
	return entry
end

local function getWorldSignText(part)
	local kind = part:GetAttribute("DZ_WorldText")
	if kind == "gate" then
		return T("world_gate")
	elseif kind == "shop" then
		return T("world_shop")
	elseif kind == "heal" then
		return T("world_heal")
	elseif kind == "supplyzone" then
		return T("world_supplyzone")
	elseif kind == "supplydrop" then
		local progress = math.floor((tonumber(part:GetAttribute("OpenProgress")) or 0) * 100)
		return T("world_supplydrop") .. "\n" .. T("world_supplydropHint", progress)
	elseif kind == "boss" then
		local hp = tonumber(part:GetAttribute("BossHealth")) or 0
		local maxHp = tonumber(part:GetAttribute("BossMaxHealth")) or 0
		return T("world_boss") .. "\n" .. T("world_bossHp", math.floor(hp), math.floor(maxHp))
	elseif kind == "loot" then
		local lootKey = tostring(part:GetAttribute("DZ_LootKey") or "coin")
		local value = part:GetAttribute("DZ_LootValue") or 0
		return T("loot_" .. lootKey) .. "  " .. tostring(value)
	end
	return nil
end

-- 랭킹판 SurfaceGui 에 내 언어로 랭킹 글자 채우기 (서버가 RankingRows 속성을 실시간 갱신)
local function buildRankingText(board)
	local lines = { T("world_rankHeader") }
	local rows = tostring(board:GetAttribute("RankingRows") or "")
	local rowCount = 0
	for row in string.gmatch(rows, "[^;]+") do
		local rank, name, cash, tier = string.match(row, "([^|]+)|([^|]+)|([^|]+)|([^|]+)")
		if rank then
			rowCount = rowCount + 1
			local tierNumber = tonumber(tier) or 1
			local rankName = T("rank" .. tostring(tierNumber))
			table.insert(lines, T("world_rankRow", tonumber(rank) or rowCount, name, formatNumber(tonumber(cash) or 0), rankName))
		end
	end
	if rowCount == 0 then
		table.insert(lines, T("world_rankEmpty"))
	end
	return table.concat(lines, "\n")
end

local rankingTextLabels = {}

local function updateRankingBoard(board)
	local surface = board:FindFirstChild("RankingSurface")
	if not surface then
		surface = Instance.new("SurfaceGui")
		surface.Name = "RankingSurface"
		surface.Face = Enum.NormalId.Back
		surface.CanvasSize = Vector2.new(900, 400)
		surface.Parent = board
	end
	local label = rankingTextLabels[surface]
	if not label or not label.Parent then
		label = Instance.new("TextLabel")
		label.Name = "RankingLocalText"
		label.Size = UDim2.fromScale(0.94, 0.92)
		label.Position = UDim2.fromScale(0.03, 0.04)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextSize = 26
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.TextColor3 = Color3.fromRGB(235, 242, 255)
		label.Text = ""
		label.Parent = surface
		rankingTextLabels[surface] = label
	end
	local text = buildRankingText(board)
	if label.Text ~= text then
		label.Text = text
	end
end

local function scanWorldText()
	local map = workspace:FindFirstChild("GeneratedMap")
	if map then
		forEachDescendant(map, function(child)
			if child:IsA("BasePart") then
				local kind = child:GetAttribute("DZ_WorldText")
				if kind == "ranking" then
					updateRankingBoard(child)
				elseif kind ~= nil then
					local entry = ensureBillboardLabel(child, kind)
					local text = getWorldSignText(child)
					if text and entry.label.Text ~= text then
						entry.label.Text = text
					end
				end
			end
		end)
	end

	-- 전리품 이름표 (LootItems 폴더)
	local lootFolder = workspace:FindFirstChild("LootItems")
	if lootFolder then
		for _, child in ipairs(lootFolder:GetChildren()) do
			if child:IsA("BasePart") and child:GetAttribute("DZ_WorldText") == "loot" then
				local entry = ensureBillboardLabel(child, "loot")
				local text = getWorldSignText(child)
				if text and entry.label.Text ~= text then
					entry.label.Text = text
				end
			end
		end
	end

	-- 대박 보급 상자 (workspace 바로 아래)
	local supplyDrop = workspace:FindFirstChild("DZ_SupplyDrop")
	if supplyDrop then
		local entry = ensureBillboardLabel(supplyDrop, "supplydrop")
		local text = getWorldSignText(supplyDrop)
		if text and entry.label.Text ~= text then
			entry.label.Text = text
		end
	end

	-- 순찰 보스 (DZ_Boss 모델 안의 Body 파트)
	local bossModel = workspace:FindFirstChild("DZ_Boss")
	if bossModel then
		forEachDescendant(bossModel, function(child)
			if child:IsA("BasePart") and child:GetAttribute("DZ_WorldText") == "boss" then
				local entry = ensureBillboardLabel(child, "boss")
				local text = getWorldSignText(child)
				if text and entry.label.Text ~= text then
					entry.label.Text = text
				end
			end
		end)
	end
end

-- 캐릭터 머리 위 칭호 (모든 플레이어에게 — 보는 사람의 언어로 표시!)
local titleGuis = {}

local function scanRankTitles()
	for _, otherPlayer in ipairs(Players:GetPlayers()) do
		local character = otherPlayer.Character
		local holder = character and (character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart"))
		if holder then
			local tier = otherPlayer:GetAttribute("RankTier") or 1
			local entry = titleGuis[holder]
			if not entry or not entry.gui.Parent then
				local guiLabel = Instance.new("BillboardGui")
				guiLabel.Name = "DZ_TitleGui"
				guiLabel.Size = UDim2.new(TITLE_SIZE_STUDS[1], 0, TITLE_SIZE_STUDS[2], 0)   -- 스터드(Scale) 단위
				guiLabel.StudsOffset = Vector3.new(0, 2.6, 0)
				guiLabel.MaxDistance = TITLE_MAX_DISTANCE
				guiLabel.AlwaysOnTop = false
				guiLabel.Adornee = holder
				guiLabel.Parent = holder

				local label = Instance.new("TextLabel")
				label.Name = "DZ_TitleLabel"
				label.Size = UDim2.fromScale(0.96, 0.94)
				label.BackgroundTransparency = 1
				label.Font = Enum.Font.GothamBold
				label.TextScaled = true
				label.TextColor3 = COLOR_GOLD
				label.TextStrokeTransparency = 0.25
				label.Text = ""
				local titleSizeLimit = Instance.new("UITextSizeConstraint")
				titleSizeLimit.Name = "TextSizeLimit"
				titleSizeLimit.MaxTextSize = TITLE_TEXT_MAX_SIZE
				titleSizeLimit.MinTextSize = 4
				titleSizeLimit.Parent = label
				label.Parent = guiLabel

				entry = { gui = guiLabel, label = label }
				titleGuis[holder] = entry
			end
			local titleText = T("rank" .. tostring(math.clamp(tier, 1, 4)))
			if entry.label.Text ~= titleText then
				entry.label.Text = titleText
			end
		end
	end
end

-- 상점 부스 가까이 가면 자동으로 상점 열기 (B 키 / 상점 버튼으로도 열 수 있어요)
local AUTO_OPEN_RADIUS = 9
local AUTO_CLOSE_RADIUS = 13
local nearShopBooth = false
local cachedShopBooth = nil

local function findShopBooth()
	if cachedShopBooth and cachedShopBooth.Parent then
		return cachedShopBooth
	end
	cachedShopBooth = nil
	local map = workspace:FindFirstChild("GeneratedMap")
	if not map then return nil end
	forEachDescendant(map, function(child)
		if not cachedShopBooth and child:IsA("BasePart") and child.Name == "ShopBooth" then
			cachedShopBooth = child
		end
	end)
	return cachedShopBooth
end

task.spawn(function()
	while true do
		task.wait(0.25)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local booth = root and findShopBooth()
		if root and booth then
			local offset = root.Position - booth.Position
			local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
			if distance <= AUTO_OPEN_RADIUS then
				if not nearShopBooth then
					nearShopBooth = true
					if isSafeZone() and not isShopOpen then
						openShop()
					end
				end
			elseif distance > AUTO_CLOSE_RADIUS then
				if nearShopBooth then
					nearShopBooth = false
					if isShopOpen then
						closeShop()
					end
				end
			end
		end
	end
end)

-- 3D 글자·랭킹판·전리품 이름표·머리 위 칭호 주기적으로 갱신 (0.4초마다)
task.spawn(function()
	while true do
		local ok, err = pcall(scanWorldText)
		if not ok then warn("[위험구역] 3D 글자 갱신 오류:", err) end
		local okTitle, titleErr = pcall(scanRankTitles)
		if not okTitle then warn("[위험구역] 칭호 갱신 오류:", titleErr) end
		task.wait(0.4)
	end
end)

-- 첫 화면 그리기
updateZoneUI(false)
updateBagUI()
updateCashUI()
updateMissionsUI()
refreshShopUI()
scanWorldText()
scanRankTitles()
showToast(T("welcomeToast"), "info")
