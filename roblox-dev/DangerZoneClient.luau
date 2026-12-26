-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  위험구역 파밍 & 약탈전 — ② 클라이언트 스크립트 (2차 개인 기지·방어) ║
-- ║  붙여넣는 곳 : Explorer → StarterPlayer → StarterPlayerScripts         ║
-- ║              → LocalScript 하나 (종류는 꼭 LocalScript!)               ║
-- ╚══════════════════════════════════════════════════════════════════════╝
--
--  [이 스크립트가 하는 일]
--   • 화면 HUD — 현재 구역 · 가방 · 보유 코인 · 💎 보석 · 실시간 미션 카드 · 공격/대시/상점 버튼
--   • 🛒 중앙 광장 상점 창 — [🪙 코인 상점(업그레이드+무기)] / [💎 보석 상점(고급 무기·스킨·부스터·보석 충전)] / [VIP 패스] 탭
--   • 🏛️ 중앙 거래소 창 — 오늘의 시스템 시세 · 안전거래 규칙 · 유저 경매 예고
--   • 🔫 총기 사격 · 💣 수류탄 · ⚔️ 검 공격 — 총알 궤적 / 폭발 이펙트 표시
--   • 🖐 상점·거래소·무료 보급 상자는 가까이 가서 E 키(모바일 터치)로 열기 (자동으로 열리지 않음!) · 상점은 B 키로도 언제든
--   • 3D 안내 문구(거래소·상점·게이트·힐링 패드·랭킹판 2종·무료 상자·전리품·보급 상자·보스)와 머리 위 칭호+수배 별을 이 플레이어 언어로
--   • 서버가 보내 주는 메시지(정산 완료, 미션 완료, 수배/현상금, 보급 상자 등)를 화면에 토스트로 표시
--   • 🏰 [2차] 내 기지 관리 창 — 기지 업그레이드(Lv1~3) · 금고 예치/출금/이자 · 방어 시설(포탑·레이저·경비 로봇·방어막)
--   • 🛒 [2차] 상점 창을 2열 카드형 그리드(UIGridLayout)로 정돈 · 닫기 버튼(×)·토스트 겹침·첫 행 잘림 수정
--
--  ※ 서버 스크립트(DangerZoneServer)를 먼저 넣어야 동작합니다.
--     (서버가 DZ_Attack / DZ_Notify / DZ_Swing / DZ_Shop RemoteEvent 와 DZ_ShopConfig 를 자동으로 만들어요)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

pcall(function()
	local StarterGui = game:GetService("StarterGui")
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local LocalizationService = nil
local okLocalization, localizationOrErr = pcall(function()
	return game:GetService("LocalizationService")
end)
if okLocalization then
	LocalizationService = localizationOrErr
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- 서버 스크립트가 만들어 주는 RemoteEvent 들을 기다림
-- 🏰 [2차] 기지 관리 UI 핸들 모음 (Luau local 변수 200개 제한 회피 — 부품·함수를 이 테이블 하나에!)
local baseUI = { Remote = ReplicatedStorage:WaitForChild("DZ_Base", 20) }   -- [2차] 기지 관리 요청 RemoteEvent

local AttackRemote = ReplicatedStorage:WaitForChild("DZ_Attack", 20)
local NotifyRemote = ReplicatedStorage:WaitForChild("DZ_Notify", 20)
local SwingRemote  = ReplicatedStorage:WaitForChild("DZ_Swing", 20)
local ShopRemote   = ReplicatedStorage:WaitForChild("DZ_Shop", 20)
local WeaponRemote = ReplicatedStorage:WaitForChild("DZ_Weapon", 20)
local FxRemote     = ReplicatedStorage:WaitForChild("DZ_Fx", 20)
local UiRemote     = ReplicatedStorage:WaitForChild("DZ_Ui", 20)
-- 🔨🌐 [v11] 직접 건축 · 수동 한/영 전환 RemoteEvent (서버가 자동 생성)
local BuildRemote  = ReplicatedStorage:WaitForChild("DZ_Build", 20)
local LangRemote   = ReplicatedStorage:FindFirstChild("DZ_Lang")
local buildUI = {}   -- 🔨 [v11] 직접 건축 모드 핸들 (아래에서 채워요 — performPrimaryAction 이 먼저 참조하므로 미리 선언!)
if not (AttackRemote and NotifyRemote and SwingRemote and ShopRemote and WeaponRemote and FxRemote and UiRemote and baseUI.Remote) then
	warn("[위험구역] 서버 스크립트(DangerZoneServer)를 먼저 넣어 주세요. RemoteEvent 를 찾지 못했어요.")
	return
end

local ShopConfig = ReplicatedStorage:WaitForChild("DZ_ShopConfig", 15)
if not ShopConfig then
	warn("[위험구역] 상점 설정(DZ_ShopConfig)을 찾지 못했어요. 서버 스크립트를 새 버전으로 붙여넣어 주세요.")
	return
end

-- 🏰 [2차] 기지 설정(방어 시설 · 레벨) — 서버 스크립트가 자동으로 만들어요
baseUI.Config = ReplicatedStorage:FindFirstChild("DZ_BaseConfig")
if not baseUI.Config then
	baseUI.Config = ReplicatedStorage:WaitForChild("DZ_BaseConfig", 10)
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
	gemTitle = { ko = "보석 (Gem)", en = "Gems" },
	bagTitle = { ko = "가방 (미정산 전리품)", en = "Bag (unsettled loot)" },
	bagWorth = { ko = "정산 예상: %s 코인", en = "Estimated: %s coins" },
	shopButton = { ko = "🛒 상점  (B)", en = "🛒 Shop  (B)" },
	attack = { ko = "공격", en = "Attack" },
	dash = { ko = "대시", en = "Dash" },
	attackHint = { ko = "클릭 · F", en = "Click · F" },
	dashHint = { ko = "Q · Shift", en = "Q · Shift" },
	dashSeconds = { ko = "%.1f초", en = "%.1fs" },
	bannerDanger = { ko = "위험구역 진입! PvP 켜짐", en = "Danger Zone! PvP ON" },
	bannerSafe = { ko = "안전구역 도착 — 자동 정산!", en = "Safe Zone — auto settled!" },
	hitToast = { ko = "명중! %s 에게 %s 대미지", en = "Hit! %s for %s damage" },
	welcomeToast = {
		ko = "🏛️ 중앙 광장 도착! 상점·거래소·무료 상자는 가까이 가서 E 키(또는 터치)로 열고, 🛒 상점은 B 키로도 언제든 열 수 있어요. 대시는 Q/Shift!",
		en = "🏛️ Welcome to the Central Plaza! Stand near the shop, exchange or free chest and press E (or tap). B opens the shop anytime. Dash is Q/Shift!",
	},
	shopTitle = { ko = "🛒 중앙 광장 상점", en = "🛒 Central Plaza Shop" },
	shopCash = { ko = "🪙 %s   💎 %s", en = "🪙 %s   💎 %s" },
	tabUpgrades = { ko = "🪙 코인 상점", en = "🪙 Coin Shop" },
	tabGems = { ko = "💎 보석 상점", en = "💎 Gem Shop" },
	tabPasses = { ko = "VIP 패스", en = "VIP Passes" },
	tabGacha = { ko = "🎰 뽑기", en = "🎰 Gacha" },
	shopInfoGacha = { ko = "🎰 룰렛을 돌려 보상을 받아요! 서버가 확률표(합 100%)를 검증해 공정하게 뽑아요 · 안전구역에서만!", en = "🎰 Spin the wheel for rewards! The server verifies the odds — Safe Zone only!" },
	gachaInfo = { ko = "🪙 코인 룰렛(300 코인) / 💎 보석 룰렛(15💎)을 돌려 보상을 받아요! 서버가 당첨 칸을 정하고 룰렛이 그 칸에 정확히 멈춰요.", en = "Spin the Coin Wheel (300 coins) or Gem Wheel (15 gems)! The server picks the prize and the wheel stops exactly on it." },
	gachaPrizeHeader = { ko = "🎁 당첨 보상 · 확률 (PRIZES)", en = "🎁 PRIZES · ODDS" },
	gachaSpin = { ko = "🎰 %s 룰렛 돌리기", en = "🎰 SPIN %s" },
	gachaSpinShort = { ko = "🎰 룰렛 · %s", en = "🎰 Spin · %s" },
	gachaCoinWheel = { ko = "🪙 코인 휠", en = "🪙 Coin Wheel" },
	gachaGemWheel = { ko = "💎 보석 휠", en = "💎 Gem Wheel" },
	gachaWheelCoinTitle = { ko = "🪙 코인 룰렛", en = "🪙 COIN WHEEL" },
	gachaWheelGemTitle = { ko = "💎 보석 룰렛", en = "💎 GEM WHEEL" },
	gachaSpinning = { ko = "🎰 룰렛이 빙글빙글 돌아가는 중...", en = "🎰 The wheel is spinning..." },
	gachaPopupTitle = { ko = "🎰 뽑기 결과!", en = "🎰 Gacha Result!" },
	gachaPopupClose = { ko = "확인", en = "OK" },
	gachaRarity_common = { ko = "일반", en = "Common" },
	gachaRarity_uncommon = { ko = "고급", en = "Uncommon" },
	gachaRarity_rare = { ko = "희귀", en = "Rare" },
	gachaRarity_epic = { ko = "영웅", en = "Epic" },
	gachaRarity_legendary = { ko = "전설", en = "Legendary" },
	shopInfoUpgrades = {
		ko = "안전구역에서만 구매 가능 · 무기는 위험구역에서 바로 사용! · 자동 저장",
		en = "Safe Zone only · weapons work right away in the Danger Zone · auto-saved",
	},
	shopInfoGems = {
		ko = "💎 보석으로 사는 고급 무기 · 희귀 스킨 · 부스터, 그리고 로벅스로 보석 충전!",
		en = "High-tier weapons, rare skins & boosters for gems — plus Robux gem top-ups!",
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
	world_gate = { ko = "⚠ 위험구역 입구 ⚠\n⚔️ PvP · 약탈 · 보물 창고", en = "⚠ DANGER ZONE ENTRANCE ⚠\n⚔️ PvP · Looting · Treasure Vault" },
	world_shop = { ko = "🪙 코인 상점 · 무기", en = "🪙 COIN SHOP · WEAPONS" },
	world_gemshop = { ko = "💎 보석 상점", en = "💎 GEM SHOP" },
	world_exchange = { ko = "🏛️ 중앙 거래소", en = "🏛️ EXCHANGE HALL" },
	world_exchangeSub = { ko = "유저 경매장 · 오늘의 시세 보기", en = "Player Auction · Today's Prices" },
	world_exchangedesk = { ko = "🏛️ 거래소 창 열기 (E)", en = "🏛️ Open Exchange (E)" },
	world_freechest = { ko = "🎁 무료 보급 상자", en = "🎁 FREE SUPPLY CHEST" },
	world_freechestReady = { ko = "지금 받을 수 있어요! (E · 터치)", en = "Ready to claim! (E · tap)" },
	world_freechestWait = { ko = "다음 무료 보상까지 %s", en = "Next free reward in %s" },
	world_heal = { ko = "💚 힐링 패드 · 서 있으면 체력 회복", en = "💚 HEAL PAD · Stand here to restore HP" },
	world_supplyzone = { ko = "📦 보급 지대", en = "📦 SUPPLY ZONE" },
	world_supplydrop = { ko = "📦 대박 보급 상자", en = "📦 MEGA SUPPLY DROP" },
	world_supplydropHint = { ko = "다가가서 2초 기다리면 열려요! %d%%", en = "Stay close for 2s to open! %d%%" },
	world_boss = { ko = "🤖 위험구역 순찰 보스", en = "🤖 Danger Zone Patrol Boss" },
	world_bossHp = { ko = "체력 %d / %d", en = "HP %d / %d" },
	world_rankHeader = { ko = "🏆 부자 순위 · 보유 코인 TOP 8", en = "🏆 RICHEST · COINS TOP 8" },
	world_rankEmpty = { ko = "아직 기록이 없어요 — 첫 정산의 주인공이 되어 보세요!", en = "No records yet — be the first to settle!" },
	world_rankRow = { ko = "%d. %s — %s 코인 · %s", en = "%d. %s — %s coins · %s" },
	world_bountyHeader = { ko = "🚨 수배 · 현상금 순위 TOP 8", en = "🚨 WANTED & BOUNTY TOP 8" },
	world_bountyEmpty = { ko = "아직 수배자가 없어요 — 위험구역에서 범죄를 저지르면 올라가요!", en = "No wanted players yet — commit crimes in the Danger Zone!" },
	world_bountyRow = { ko = "%d. %s — 현상금 %s · ★%d · 처치 %d", en = "%d. %s — Bounty %s · ★%d · Kills %d" },
	world_exchboardHeader = { ko = "🏛️ 중앙 거래소 · 오늘의 시세", en = "🏛️ EXCHANGE HALL · TODAY'S PRICES" },
	world_exchboardNote = { ko = "가격은 서버 기준가 · 유저 경매가 열리면 시세가 실시간으로 변해요!", en = "System base prices · live player-auction prices coming soon!" },
	loot_coin = { ko = "코인", en = "Coin" },
	loot_gem = { ko = "수정", en = "Crystal" },
	loot_relic = { ko = "황금 유물", en = "Golden Relic" },
	rank1 = { ko = "초보 약탈자", en = "Rookie" },
	rank2 = { ko = "숙련 사냥꾼", en = "Hunter" },
	rank3 = { ko = "강철 전사", en = "Knight" },
	rank4 = { ko = "위험구역 제왕", en = "Overlord" },
	-- 💎🔫🚨 [1차] 보석 · 무기 · 거래소 · 수배
	wantedLabel = { ko = "🚨 ★%d · 현상금 %s", en = "🚨 ★%d · Bounty %s" },
	coinUnit = { ko = "코인", en = "coins" },
	kindRanged = { ko = "총기", en = "Gun" },
	kindThrown = { ko = "투척", en = "Thrown" },
	weaponStats = { ko = "%d뎀 · 쿨 %s초 · 사거리 %d", en = "%d dmg · %s s cooldown · range %d" },
	weaponStatsThrown = { ko = "%d뎀 폭발 · 반경 %d · 쿨 %s초", en = "%d dmg blast · radius %d · %s s cooldown" },
	buyCoinPrice = { ko = "구매 · %s 코인", en = "Buy · %s coins" },
	buyGemPrice = { ko = "구매 · %d💎", en = "Buy · %d💎" },
	notEnoughGemBtn = { ko = "보석 부족 · %d💎", en = "Need %d💎" },
	equipBtn = { ko = "장착", en = "Equip" },
	equippedBtn = { ko = "장착 중 ✅", en = "Equipped ✅" },
	skinApplyBtn = { ko = "적용", en = "Apply" },
	skinActiveBtn = { ko = "사용 중 ✅", en = "Active ✅" },
	boosterActiveBtn = { ko = "연장 · %d💎", en = "Extend · %d💎" },
	boosterRemain = { ko = "적용 중 · 남은 시간 %s", en = "Active · %s left" },
	productBtn = { ko = "💎 %d개 충전", en = "💎 Top up %d" },
	productIdBtn = { ko = "상품 ID 설정 필요", en = "Product ID needed" },
	productDesc = { ko = "로벅스로 보석 %d개 충전 · 바로 지급", en = "Top up %d gems with Robux · instant" },
	swordRowName = { ko = "약탈용 검 (근접 무기)", en = "Loot Sword (Melee)" },
	kindMelee = { ko = "근접", en = "Melee" },
	skinTag = { ko = "희귀 스킨", en = "Rare skin" },
	boosterTag = { ko = "부스터 · 10분", en = "Booster · 10 min" },
	productTag = { ko = "로벅스 보석 충전", en = "Robux gem top-up" },
	exchangeTitle = { ko = "🏛️ 중앙 거래소", en = "🏛️ Exchange Hall" },
	exchangeSub = { ko = "🛡 안전거래 구역 — 거래소 이용 중에는 PvP 가 켜지지 않아요", en = "🛡 Safe-trade zone — PvP stays OFF while using the Exchange" },
	exchangePriceHeader = { ko = "📈 오늘의 시스템 시세", en = "📈 Today's System Prices" },
	exchangePriceNote = { ko = "지금은 서버 기준가예요. 유저 간 실시간 경매가 열리면 시세가 계속 변해요!", en = "These are system base prices. Live player auctions will make prices move!" },
	exchangeListingHeader = { ko = "🏷 내 물품 등록 · 최근 거래 (준비 중)", en = "🏷 My listings · Recent trades (coming soon)" },
	exchangeListingText = {
		ko = "2차·3차 업데이트에서 유저 간 실시간 경매장이 열려요!\n· 거래 신청 및 수락   · 아이템 가격 등록\n· 사기 방지 확인창   · 최근 거래 가격 표시\n· 거래소 이용 중 PvP 불가능\n지금은 시스템 시세와 안전거래 규칙만 볼 수 있어요.",
		en = "Player-to-player live auction opens in the next update!\n· Send & accept trade requests   · Set your own prices\n· Scam-guard confirm dialog   · Recent trade prices\n· No PvP while using the Exchange\nFor now you can view system prices and safe-trade rules only.",
	},
	exchangeListingBtn = { ko = "물품 등록 (준비 중)", en = "List an item (coming soon)" },
	exchangeListingToast = { ko = "유저 간 실시간 경매는 다음 업데이트에서 열려요! 지금은 시세와 안전거래 규칙만 볼 수 있어요.", en = "Player-to-player auctions open in the next update! For now you can check prices and safe-trade rules." },
	exchangeRulesHeader = { ko = "✅ 안전거래 규칙", en = "✅ Safe-trade Rules" },
	exchangeRulesText = {
		ko = "① 거래 신청·수락은 상대가 확인해야 성립해요\n② 가격은 판매자가 직접 등록해요\n③ 사기 방지 확인창을 한 번 더 확인!\n④ 최근 거래 가격을 보고 시세를 정해요\n⑤ 거래소 이용 중 PvP 불가능 (안전구역)",
		en = "① A trade is only complete when both sides accept\n② The seller sets the price\n③ Double-check the scam-guard confirm dialog\n④ Use recent trade prices as a guide\n⑤ No PvP while using the Exchange (Safe Zone)",
	},
	-- 🏰 [2차] 개인 약탈 기지 · 금고 · 방어
	zoneBaseOwn = { ko = "내 기지", en = "My Base" },
	zoneBaseRaid = { ko = "⚠ 적 기지 침입", en = "⚠ Raiding Base" },
	bannerBaseOwn = { ko = "🏰 내 기지 도착!", en = "🏰 Back at your base!" },
	bannerBaseRaid = { ko = "⚠ 적 기지 침입! 포탑·레이저 주의", en = "⚠ Base raid! Watch for turrets & lasers" },
	baseButton = { ko = "🏰 내 기지  (G)", en = "🏰 My Base  (G)" },
	baseTeleportButton = { ko = "🏰 내 기지로 이동", en = "🏰 Go to My Base" },
	baseTeleportSafeOnly = { ko = "🏰 내 기지로 이동은 안전구역(광장)에서만 할 수 있어요!", en = "🏰 You can only teleport to your base from the Safe Zone!" },
	baseTeleportCooldown = { ko = "🏰 기지 이동 버튼이 아직 충전 중이에요 — 잠시만 기다려 주세요!", en = "🏰 Base teleport is recharging — try again in a moment." },
	baseMoveHint = { ko = "🏰 내 기지는 광장 밖 멀리 있어요! 안전구역에서 [🏰 내 기지로 이동] 버튼을 누르면 바로 이동해요.", en = "🏰 Your base is far outside the plaza! Press [🏰 Go to My Base] in the Safe Zone to jump there." },
	baseTitle = { ko = "🏰 내 기지 관리", en = "🏰 Manage My Base" },
	baseInfoLv = { ko = "기지 #%d · Lv%d %s", en = "Base #%d · Lv%d %s" },
	baseInfoVault = { ko = "🏦 금고 %s / %s 코인 · 쌓인 이자 %s 코인", en = "🏦 Vault %s / %s coins · interest %s coins" },
	baseInfoStats = { ko = "❤ 금고 체력 %d / %d · 📈 수익 +%d%% · 🚨 털린 횟수 %d", en = "❤ Vault HP %d / %d · 📈 Interest +%d%% · 🚨 Raided %d" },
	baseShieldActive = { ko = "🛡️ 약탈 보호막 작동 중 · 남은 시간 %s", en = "🛡️ Raid shield active · %s left" },
	baseUpgradeHeader = { ko = "⬆ 기지 업그레이드", en = "⬆ Base Upgrade" },
	baseUpgradeNext = { ko = "다음: Lv%d %s\n금고 한도 %s · 금고 체력 %d · 이자 %d%%", en = "Next: Lv%d %s\nVault cap %s · vault HP %d · interest %d%%" },
	baseUpgradeMax = { ko = "최고 단계 달성! 사이버 요새 🎉", en = "MAX level reached! Cyber Fortress 🎉" },
	baseUpgradeCoinBtn = { ko = "업그레이드 · %s 코인", en = "Upgrade · %s coins" },
	baseUpgradeCoinShort = { ko = "코인 부족 · %s", en = "Need %s coins" },
	baseUpgradeGemBtn = { ko = "💎 %d 로 즉시 업그레이드", en = "💎 %d instant upgrade" },
	baseUpgradeGemShort = { ko = "💎 부족 · %d", en = "Need %d💎" },
	baseUpgradeMaxBtn = { ko = "최고 레벨 ✅", en = "MAX ✅" },
	vaultHeader = { ko = "🏦 금고", en = "🏦 Vault" },
	vaultInfo = { ko = "예치금 %s 코인 · 이자 %s 코인 (한도 %s)", en = "Deposit %s coins · interest %s coins (cap %s)" },
	vaultDeposit100 = { ko = "+100 예치", en = "Deposit +100" },
	vaultDepositMax = { ko = "전액 예치", en = "Deposit Max" },
	vaultWithdraw = { ko = "출금", en = "Withdraw" },
	defHeader = { ko = "🛡 기지 방어 시설", en = "🛡 Base Defenses" },
	defLevel = { ko = "%d / %d 설치", en = "%d / %d built" },
	defBuyCoin = { ko = "설치 · %s 코인", en = "Build · %s coins" },
	defBuyGem = { ko = "설치 · %d💎", en = "Build · %d💎" },
	defBuyCoinShort = { ko = "코인 부족 · %s", en = "Need %s coins" },
	defBuyGemShort = { ko = "💎 부족 · %d", en = "Need %d💎" },
	defMax = { ko = "최대 ✅", en = "MAX ✅" },
	baseNotInBase = { ko = "🏰 내 기지 안의 단말기(E)에서만 관리할 수 있어요!", en = "🏰 Manage your base at the terminal (E) inside your own base!" },
	baseNoSlot = { ko = "🏰 아직 배정된 기지가 없어요 — 잠시 후 다시 시도해 주세요.", en = "🏰 You don't have a base yet — try again in a moment." },
	world_baseSlot = { ko = "🏰 기지 슬롯 #%d", en = "🏰 BASE SLOT #%d" },
	world_baseSlotEmpty = { ko = "빈 슬롯 · 접속하면 자동 배정!", en = "Empty slot · auto-assigned on join!" },
	world_baseSlotOwner = { ko = "%s 님의 기지 · Lv%d", en = "%s's base · Lv%d" },
	world_baseVaultOwner = { ko = "🏦 %s 님의 금고", en = "🏦 %s's vault" },
	world_baseVaultLine = { ko = "보관 %s 코인 · 이자 %s", en = "Stored %s coins · interest %s" },
	world_baseVaultShield = { ko = "🛡️ 보호막 작동 중", en = "🛡️ Shield active" },
	world_baseVaultBroken = { ko = "💥 손상됨 · 약탈 비율 ↑", en = "💥 Damaged · steal rate ↑" },
	world_baseVaultEmpty = { ko = "🏦 빈 금고 · 털 것이 없어요", en = "🏦 Empty vault · nothing to steal" },
	world_baseTerminal = { ko = "🏰 기지 관리 단말기 (E)", en = "🏰 Base Terminal (E)" },
	world_baseSky = { ko = "🏠 %s 기지", en = "🏠 %s's Base" },
	world_maintrade = { ko = "🏛️ 중앙 메인 거래소\n유저 거래 중심 · 카운터 E", en = "🏛️ GRAND TRADE HALL\nPlayer Trading Hub · Counter E" },
	world_portal = { ko = "🌀 위험구역 포털", en = "🌀 DANGER ZONE PORTAL" },
	world_portalSub = { ko = "닿으면 위험구역 입구로 워프!", en = "Touch to warp to the Danger Zone!" },
	world_gacha = { ko = "🎰 행운 뽑기", en = "🎰 LUCKY GACHA" },
	world_gachaSub = { ko = "🪙 코인 룰렛 · 💎 보석 룰렛 (E · 터치)", en = "🪙 Coin Wheel · 💎 Gem Wheel (E · tap)" },
	-- 🔨 [v11] 직접 건축 모드 · 🌐 수동 한/영 전환
	langButton = { ko = "🌐 English", en = "🌐 한국어" },
	langSwitched = { ko = "🌐 언어: 한국어로 전환했어요!", en = "🌐 Language switched to English!" },
	buildButton = { ko = "🔨 건축  (H)", en = "🔨 Build  (H)" },
	buildPaletteTitle = { ko = "🔨 건축 모드 — 클릭해 설치 · R 회전 · H 닫기 · ❌ 철거(50% 환급)", en = "🔨 Build Mode — Click to place · R rotate · H close · ❌ Remove (50% refund)" },
	buildRemove = { ko = "❌ 철거", en = "❌ Remove" },
	buildRemoveDesc = { ko = "50% 환급", en = "50% refund" },
	buildModeOn = { ko = "🔨 건축 모드 ON — 고스트를 보고 클릭해 설치! (R 회전 · H 닫기)", en = "🔨 Build Mode ON — click to place! (R rotate · H close)" },
	buildRotated = { ko = "🔄 회전 %d°", en = "🔄 Rotated %d°" },
	buildLocked = { ko = "🔨 내 기지 안에서만 건축할 수 있어요!", en = "🔨 You can only build inside your own base!" },
	buildOutOfBounds = { ko = "🚧 내 기지 밖에는 지을 수 없어요!", en = "🚧 You can't build outside your base!" },
	buildBlockedZone = { ko = "🚧 금고실 · 문 · 단말기 · 감시탑 자리에는 지을 수 없어요!", en = "🚧 Can't build on the vault room, door, terminal or watchtower!" },
	buildFloorLevel = { ko = "🟩 바닥 타일은 2층(위쪽 레벨)에만 설치할 수 있어요 — 경사로·벽 위를 클릭!", en = "🟩 Floor tiles only on the 2nd level — click on top of a ramp or wall!" },
	buildMaxBlocks = { ko = "🧱 일반 블록은 최대 %d개까지 지을 수 있어요!", en = "🧱 You can place up to %d blocks!" },
	buildMaxTurrets = { ko = "🔫 직접 배치 포탑은 최대 %d대까지예요!", en = "🔫 You can place up to %d turrets!" },
	buildMaxLasers = { ko = "⚡ 직접 배치 레이저는 최대 %d개까지예요!", en = "⚡ You can place up to %d lasers!" },
	buildOverlap = { ko = "🚧 다른 블록과 겹쳐요! 빈 칸을 골라 주세요.", en = "🚧 That spot overlaps another block! Pick an empty cell." },
	buildNoCoinsSimple = { ko = "🪙 코인이 부족해요!", en = "Not enough coins!" },
	buildNothing = { ko = "❌ 철거할 블록이 없어요 — 내가 지은 블록을 클릭해 주세요.", en = "❌ No block to remove — click a block you built." },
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

-- ── 1-3. 왼쪽 위: 보유 코인 + 💎 보석 (1차) ──
local cashPanel = Instance.new("Frame")
cashPanel.Name = "CashPanel"
cashPanel.Position = UDim2.new(0, 18, 0, 16)
cashPanel.Size = UDim2.fromOffset(196, 116)
cashPanel.BackgroundColor3 = COLOR_PANEL
cashPanel.BackgroundTransparency = 0.08
cashPanel.BorderSizePixel = 0
cashPanel.Parent = gui
addCorner(cashPanel, UDim.new(0, 14))
addStroke(cashPanel, Color3.fromRGB(255, 255, 255), 1, 0.85)

local cashTitle = makeTextLabel(cashPanel, T("cashTitle"), 13, COLOR_MUTED)
cashTitle.Name = "CashTitle"
cashTitle.Position = UDim2.fromOffset(16, 8)
cashTitle.Size = UDim2.fromOffset(164, 18)
cashTitle.TextXAlignment = Enum.TextXAlignment.Left

local cashValue = makeTextLabel(cashPanel, "0", 28, COLOR_GOLD)
cashValue.Name = "CashValue"
cashValue.Position = UDim2.fromOffset(16, 26)
cashValue.Size = UDim2.fromOffset(164, 36)
cashValue.TextXAlignment = Enum.TextXAlignment.Left

local gemTitle = makeTextLabel(cashPanel, T("gemTitle"), 12, COLOR_MUTED)
gemTitle.Name = "GemTitle"
gemTitle.Position = UDim2.fromOffset(16, 68)
gemTitle.Size = UDim2.fromOffset(164, 16)
gemTitle.TextXAlignment = Enum.TextXAlignment.Left

local gemValue = makeTextLabel(cashPanel, "💎 0", 20, Color3.fromRGB(120, 235, 255))
gemValue.Name = "GemValue"
gemValue.Position = UDim2.fromOffset(16, 85)
gemValue.Size = UDim2.fromOffset(164, 26)
gemValue.TextXAlignment = Enum.TextXAlignment.Left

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
shopButton.Position = UDim2.new(0, 18, 0, 140)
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

-- ── 1-7b. [2차] 왼쪽 위(미션 카드 아래): 🏰 내 기지 버튼 ──
local baseButton = Instance.new("TextButton")
baseButton.Name = "BaseButton"
baseButton.Position = UDim2.new(0, 18, 0, 374)
baseButton.Size = UDim2.fromOffset(238, 42)
baseButton.BackgroundColor3 = Color3.fromRGB(20, 62, 78)
baseButton.BackgroundTransparency = 0.06
baseButton.BorderSizePixel = 0
baseButton.AutoButtonColor = true
baseButton.Font = Enum.Font.GothamBold
baseButton.TextSize = 16
baseButton.TextColor3 = Color3.fromRGB(150, 240, 255)
baseButton.Text = T("baseButton")
baseButton.Parent = gui
addCorner(baseButton, UDim.new(0, 14))
addStroke(baseButton, Color3.fromRGB(120, 235, 255), 1.5, 0.35)
baseUI.Button = baseButton

-- 🏰 [v8] 안전구역(광장)에서만 보이는 '🏰 내 기지로 이동' 버튼 (내 기지가 광장에서 멀리 떨어져 있어 추가!)
local baseTeleportButton = Instance.new("TextButton")
baseTeleportButton.Name = "BaseTeleportButton"
baseTeleportButton.Position = UDim2.new(0, 18, 0, 422)
baseTeleportButton.Size = UDim2.fromOffset(238, 42)
baseTeleportButton.BackgroundColor3 = Color3.fromRGB(78, 50, 16)
baseTeleportButton.BackgroundTransparency = 0.05
baseTeleportButton.BorderSizePixel = 0
baseTeleportButton.AutoButtonColor = true
baseTeleportButton.Font = Enum.Font.GothamBold
baseTeleportButton.TextSize = 16
baseTeleportButton.TextColor3 = Color3.fromRGB(255, 225, 140)
baseTeleportButton.Text = T("baseTeleportButton")
baseTeleportButton.Visible = false
baseTeleportButton.Parent = gui
addCorner(baseTeleportButton, UDim.new(0, 14))
addStroke(baseTeleportButton, Color3.fromRGB(255, 205, 70), 1.5, 0.3)
baseUI.TeleportButton = baseTeleportButton
baseUI.RefreshTeleportButton = function()
	local slot = tonumber(player:GetAttribute("BaseSlot") or 0) or 0
	local zone = player:GetAttribute("Zone") or "outside"
	local show = (slot > 0 and zone == "safe")
	if baseTeleportButton.Visible ~= show then
		baseTeleportButton.Visible = show
	end
end

-- ── 1-8. 왼쪽 위(상점 버튼 아래): 실시간 미션 카드 (3단계) ──
local missionCard = Instance.new("Frame")
missionCard.Name = "MissionCard"
missionCard.Position = UDim2.new(0, 18, 0, 194)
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
-- 🛒 2. 중앙 광장 상점 창 — [🪙 코인 상점] [💎 보석 상점] [VIP 패스] 3탭
--        + 🏛️ 중앙 거래소 창 (시세 · 안전거래 규칙 · 유저 경매 예고) — [1차]
-- ══════════════════════════════════════════════════════════════════════
-- 아래에서 정의될 함수들을 먼저 선언 (상점 행 버튼이 참조하므로)
local showToast
local isShopOpen = false
local isExchangeOpen = false
local isBaseOpen = false   -- 🏰 [2차] 기지 관리 창
local openTab = "upgrades"
local isSafeZone
local openShop
local closeShop
local toggleShop
local openExchange
local closeExchange
local refreshShopUI
local refreshExchangeUI

-- 🖐 [2차] 창이 열려 있으면 토스트가 상단 닫기 버튼(×)·탭과 겹치지 않게 화면 아래쪽에 띄움!
baseUI.refreshToast = function()
	local windowOpen = isShopOpen or isExchangeOpen or isBaseOpen
	if windowOpen then
		toastContainer.AnchorPoint = Vector2.new(0.5, 1)
		toastContainer.Position = UDim2.new(0.5, 0, 1, -18)
		toastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	else
		toastContainer.AnchorPoint = Vector2.new(0.5, 0)
		toastContainer.Position = UDim2.new(0.5, 0, 0, 76)
		toastLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	end
end

local LEVEL_ATTRIBUTES = { bag = "BagLevel", sword = "SwordLevel", speed = "SpeedLevel", health = "HealthLevel" }

-- [1차] 무기 희귀도 색
local SHOP_RARITY_COLORS = {
	common = Color3.fromRGB(185, 194, 210),
	uncommon = Color3.fromRGB(110, 230, 160),
	rare = Color3.fromRGB(110, 190, 255),
	epic = Color3.fromRGB(195, 130, 255),
	legendary = Color3.fromRGB(255, 200, 80),
}

-- 설정(Configuration) 에서 내 언어 문자열 뽑기 (예: Name → Name_ko / Name_en)
local function cfgText(config, key)
	local langSuffix = (LANG == "ko") and "_ko" or "_en"
	local value = config:GetAttribute(key .. langSuffix)
	if value == nil then
		value = config:GetAttribute(key .. "_ko")
	end
	return tostring(value or "")
end

local function formatCooldownText(seconds)
	local text = string.format("%.2f", tonumber(seconds) or 0)
	text = string.gsub(text, "0+$", "")
	text = string.gsub(text, "%.$", "")
	return text
end

local function formatTimeText(seconds)
	local total = math.max(0, math.floor(tonumber(seconds) or 0))
	return string.format("%d:%02d", math.floor(total / 60), total % 60)
end

local shopWindow = Instance.new("Frame")
shopWindow.Name = "ShopWindow"
shopWindow.AnchorPoint = Vector2.new(0.5, 0.5)
shopWindow.Position = UDim2.new(0.5, 0, 0.5, 0)
shopWindow.Size = UDim2.new(0.80, 0, 0.80, 0)
shopWindow.BackgroundColor3 = COLOR_PANEL
shopWindow.BackgroundTransparency = 0.03
shopWindow.BorderSizePixel = 0
shopWindow.Visible = false
shopWindow.Active = true
shopWindow.ZIndex = 20
shopWindow.Parent = gui
addCorner(shopWindow, UDim.new(0, 24))
addStroke(shopWindow, COLOR_GOLD, 2, 0.4)
local shopSizeConstraint = Instance.new("UISizeConstraint")
shopSizeConstraint.MaxSize = Vector2.new(960, 680)
shopSizeConstraint.Parent = shopWindow

-- 🛒 [v8] 상단 헤더 — 어두운 그라데이션 + 굵고 큰 제목 + 코인/보석 뱃지
local shopHeader = Instance.new("Frame")
shopHeader.Name = "ShopHeader"
shopHeader.Size = UDim2.new(1, 0, 0, 86)
shopHeader.BackgroundColor3 = Color3.fromRGB(26, 26, 44)
shopHeader.BorderSizePixel = 0
shopHeader.ZIndex = 21
shopHeader.Parent = shopWindow
addCorner(shopHeader, UDim.new(0, 24))
local shopHeaderGradient = Instance.new("UIGradient")
shopHeaderGradient.Name = "HeaderGradient"
shopHeaderGradient.Rotation = 90
shopHeaderGradient.Color = ColorSequence.new(Color3.fromRGB(72, 54, 18), Color3.fromRGB(10, 14, 26))
shopHeaderGradient.Parent = shopHeader

local shopTitle = makeTextLabel(shopWindow, T("shopTitle"), 26, COLOR_TEXT)
shopTitle.Name = "ShopTitle"
shopTitle.Position = UDim2.fromOffset(24, 10)
shopTitle.Size = UDim2.fromOffset(400, 36)
shopTitle.TextXAlignment = Enum.TextXAlignment.Left
shopTitle.ZIndex = 22

local shopCash = makeTextLabel(shopWindow, T("shopCash", "0", "0"), 17, COLOR_GOLD)
shopCash.Name = "ShopCash"
shopCash.AnchorPoint = Vector2.new(1, 0)
shopCash.Position = UDim2.new(1, -76, 0, 16)
shopCash.Size = UDim2.fromOffset(310, 30)
shopCash.TextXAlignment = Enum.TextXAlignment.Right
shopCash.ZIndex = 22

local shopCloseButton = Instance.new("TextButton")
shopCloseButton.Name = "ShopCloseButton"
shopCloseButton.AnchorPoint = Vector2.new(1, 0)
shopCloseButton.Position = UDim2.new(1, -14, 0, 12)
shopCloseButton.Size = UDim2.fromOffset(44, 44)
shopCloseButton.BackgroundColor3 = Color3.fromRGB(190, 48, 60)
shopCloseButton.BackgroundTransparency = 0
shopCloseButton.BorderSizePixel = 0
shopCloseButton.Font = Enum.Font.GothamBold
shopCloseButton.TextSize = 26
shopCloseButton.TextColor3 = COLOR_TEXT
shopCloseButton.Text = "×"   -- [2차] Gotham 폰트에 확실히 있는 × 기호 (✕ 는 글자 깨짐)
shopCloseButton.ZIndex = 25
shopCloseButton.Parent = shopWindow
addCorner(shopCloseButton, UDim.new(1, 0))
addStroke(shopCloseButton, Color3.fromRGB(255, 160, 170), 1.5, 0.4)

local tabUpgrades = Instance.new("TextButton")
tabUpgrades.Name = "TabUpgrades"
tabUpgrades.Position = UDim2.fromOffset(18, 64)
tabUpgrades.Size = UDim2.fromOffset(144, 42)
tabUpgrades.BorderSizePixel = 0
tabUpgrades.Font = Enum.Font.GothamBold
tabUpgrades.TextSize = 15
tabUpgrades.Text = T("tabUpgrades")
tabUpgrades.Parent = shopWindow
addCorner(tabUpgrades, UDim.new(0, 12))

local tabGems = Instance.new("TextButton")
tabGems.Name = "TabGems"
tabGems.Position = UDim2.fromOffset(170, 64)
tabGems.Size = UDim2.fromOffset(144, 42)
tabGems.BorderSizePixel = 0
tabGems.Font = Enum.Font.GothamBold
tabGems.TextSize = 15
tabGems.Text = T("tabGems")
tabGems.Parent = shopWindow
addCorner(tabGems, UDim.new(0, 12))

local tabPasses = Instance.new("TextButton")
tabPasses.Name = "TabPasses"
tabPasses.Position = UDim2.fromOffset(322, 64)
tabPasses.Size = UDim2.fromOffset(144, 42)
tabPasses.BorderSizePixel = 0
tabPasses.Font = Enum.Font.GothamBold
tabPasses.TextSize = 15
tabPasses.Text = T("tabPasses")
tabPasses.Parent = shopWindow
addCorner(tabPasses, UDim.new(0, 12))

local tabGacha = Instance.new("TextButton")
tabGacha.Name = "TabGacha"
tabGacha.Position = UDim2.fromOffset(474, 64)
tabGacha.Size = UDim2.fromOffset(130, 42)
tabGacha.BorderSizePixel = 0
tabGacha.Font = Enum.Font.GothamBold
tabGacha.TextSize = 15
tabGacha.Text = T("tabGacha")
tabGacha.Parent = shopWindow
addCorner(tabGacha, UDim.new(0, 12))

local shopInfo = makeTextLabel(shopWindow, T("shopInfoUpgrades"), 13.5, Color3.fromRGB(176, 188, 210), Enum.Font.Gotham)
shopInfo.Name = "ShopInfo"
shopInfo.Position = UDim2.fromOffset(24, 114)
shopInfo.Size = UDim2.new(1, -48, 0, 22)
shopInfo.TextXAlignment = Enum.TextXAlignment.Left
shopInfo.TextWrapped = true

local function makeRowsContainer(name, topOffset)
	-- ScrollingFrame: 휴대폰처럼 화면이 작아도 상점 목록을 스크롤할 수 있어요!
	local container = Instance.new("ScrollingFrame")
	container.Name = name
	container.Position = UDim2.fromOffset(16, topOffset or 144)
	container.Size = UDim2.new(1, -32, 1, -(topOffset or 144) - 14)
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.ScrollingEnabled = true
	container.ScrollBarThickness = 6
	container.CanvasSize = UDim2.new(0, 0, 0, 0)
	container.AutomaticCanvasSize = Enum.AutomaticSize.Y
	container.Parent = shopWindow

	-- 🛒 [v8] 크고 시원한 2열 카드형 그리드 (UIGridLayout) — 카드 높이 196
	local grid = Instance.new("UIGridLayout")
	grid.Name = "Grid"
	grid.CellSize = UDim2.new(0.5, -7, 0, 196)
	grid.CellPadding = UDim2.new(0, 12, 0, 12)
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.FillDirectionMaxCells = 2
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.VerticalAlignment = Enum.VerticalAlignment.Top
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.StartCorner = Enum.StartCorner.TopLeft
	grid.Parent = container

	-- 첫 행 잘림 방지 — 스크롤 영역 안쪽 여백
	local padding = Instance.new("UIPadding")
	padding.Name = "ScrollPadding"
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 26)
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 4)
	padding.Parent = container
	return container
end

local function addCardGradient(frame, topColor, bottomColor, rotation)
	local gradient = Instance.new("UIGradient")
	gradient.Name = "CardGradient"
	gradient.Rotation = rotation or 90
	gradient.Color = ColorSequence.new(topColor, bottomColor)
	gradient.Parent = frame
	return gradient
end

local function makeShopRow(container, name, order, iconText)
	-- 🛒 [v8] 고퀄 카드: 아이콘 뱃지 56×56 + 큰 이름(18px) + 설명(13.5px) + 시원한 구매 버튼(16px)
	local row = Instance.new("Frame")
	row.Name = name
	row.LayoutOrder = order
	row.Size = UDim2.fromOffset(286, 196)   -- UIGridLayout 이 CellSize(2열)로 자동 정렬
	row.BackgroundColor3 = Color3.fromRGB(30, 36, 56)
	row.BackgroundTransparency = 0
	row.BorderSizePixel = 0
	row.Parent = container
	addCorner(row, UDim.new(0, 18))
	addStroke(row, Color3.fromRGB(120, 150, 220), 1.4, 0.5)
	addCardGradient(row, Color3.fromRGB(44, 52, 82), Color3.fromRGB(20, 24, 40), 90)

	local badge = Instance.new("Frame")
	badge.Name = "IconBadge"
	badge.Position = UDim2.fromOffset(12, 12)
	badge.Size = UDim2.fromOffset(56, 56)
	badge.BackgroundColor3 = Color3.fromRGB(52, 62, 96)
	badge.BorderSizePixel = 0
	badge.Parent = row
	addCorner(badge, UDim.new(0, 16))
	addStroke(badge, Color3.fromRGB(140, 190, 255), 1.5, 0.4)

	local icon = makeTextLabel(badge, iconText, 30, COLOR_TEXT)
	icon.Name = "IconLabel"
	icon.Size = UDim2.fromScale(1, 1)
	icon.TextXAlignment = Enum.TextXAlignment.Center

	local nameLabel = makeTextLabel(row, "", 18, COLOR_TEXT)
	nameLabel.Name = "NameLabel"
	nameLabel.Position = UDim2.fromOffset(78, 14)
	nameLabel.Size = UDim2.new(1, -90, 0, 24)
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd

	local levelLabel = makeTextLabel(row, "", 13.5, COLOR_GOLD)
	levelLabel.Name = "LevelLabel"
	levelLabel.Position = UDim2.fromOffset(78, 41)
	levelLabel.Size = UDim2.new(1, -90, 0, 18)
	levelLabel.TextXAlignment = Enum.TextXAlignment.Left

	local effectLabel = makeTextLabel(row, "", 13.5, Color3.fromRGB(186, 196, 220), Enum.Font.Gotham)
	effectLabel.Name = "EffectLabel"
	effectLabel.Position = UDim2.fromOffset(14, 78)
	effectLabel.Size = UDim2.new(1, -28, 0, 56)
	effectLabel.TextXAlignment = Enum.TextXAlignment.Left
	effectLabel.TextYAlignment = Enum.TextYAlignment.Top
	effectLabel.TextWrapped = true

	local buyButton = Instance.new("TextButton")
	buyButton.Name = "BuyButton"
	buyButton.AnchorPoint = Vector2.new(0.5, 1)
	buyButton.Position = UDim2.new(0.5, 0, 1, -12)
	buyButton.Size = UDim2.new(1, -24, 0, 42)
	buyButton.BorderSizePixel = 0
	buyButton.Font = Enum.Font.GothamBold
	buyButton.TextSize = 16
	buyButton.TextColor3 = Color3.fromRGB(6, 16, 31)
	buyButton.Text = ""
	buyButton.Parent = row
	addCorner(buyButton, UDim.new(0, 12))

	return { Row = row, IconLabel = icon, IconBadge = badge, NameLabel = nameLabel, LevelLabel = levelLabel, EffectLabel = effectLabel, BuyButton = buyButton }
end

local upgradeRows = makeRowsContainer("UpgradeRows")
local gemRows = makeRowsContainer("GemRows")
local passRows = makeRowsContainer("PassRows")
gemRows.Visible = false
passRows.Visible = false

-- ── (A) 🪙 업그레이드 4종 (가방·검·이동속도·최대 체력) ──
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
			Config = config,   -- 🌐 [v11] 언어 전환 때 다시 읽기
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

-- ── (B) 🔫 무기 행 만들기 (코인 상점: 권총·돌격소총·수류탄 / 보석 상점: 전설 무기) ──
local weaponRefs = {}
local function buildWeaponRow(container, config, order, namePrefix)
	local key = tostring(config:GetAttribute("Key") or "")
	local rarity = tostring(config:GetAttribute("Rarity") or "common")
	local rarityLabel = tostring(config:GetAttribute("Rarity_" .. ((LANG == "ko") and "ko" or "en")) or rarity)
	local kind = tostring(config:GetAttribute("Kind") or "ranged")
	local row = makeShopRow(container, namePrefix .. key, order, tostring(config:GetAttribute("Icon") or "🔫"))
	local displayName = cfgText(config, "Name")
	row.NameLabel.Text = displayName
	row.LevelLabel.Text = rarityLabel .. " · " .. (kind == "thrown" and T("kindThrown") or T("kindRanged"))
	row.LevelLabel.TextColor3 = SHOP_RARITY_COLORS[rarity] or COLOR_GOLD
	local damage = tonumber(config:GetAttribute("Damage")) or 0
	local cooldown = tonumber(config:GetAttribute("Cooldown")) or 0
	local range = tonumber(config:GetAttribute("Range")) or 0
	local radius = tonumber(config:GetAttribute("Radius")) or 0
	if kind == "thrown" then
		row.EffectLabel.Text = T("weaponStatsThrown", damage, radius, formatCooldownText(cooldown))
	else
		row.EffectLabel.Text = T("weaponStats", damage, formatCooldownText(cooldown), range)
	end
	local refs = {
		Config = config,   -- 🌐 [v11] 언어 전환 때 다시 읽기
		Key = key,
		Row = row,
		BuyButton = row.BuyButton,
		LevelLabel = row.LevelLabel,
		EffectLabel = row.EffectLabel,
		DisplayName = displayName,
		Desc = cfgText(config, "Desc"),
		Rarity = rarity,
		Currency = tostring(config:GetAttribute("Currency") or "coin"),
		Price = tonumber(config:GetAttribute("Price")) or 0,
	}
	weaponRefs[key] = refs
	row.BuyButton.Activated:Connect(function()
		if not isShopOpen then return end
		if not isSafeZone() then
			showToast(T("shopSafeOnly"), "warn")
			return
		end
		ShopRemote:FireServer("weapon", key)
	end)
	return refs
end

-- ⚔️ 검(기본 근접 무기) 행 — 총기를 쓰다가 언제든 검으로 다시 장착!
local swordRow = makeShopRow(upgradeRows, "WeaponRow_sword", 9, "⚔️")
swordRow.NameLabel.Text = T("swordRowName")
swordRow.LevelLabel.TextColor3 = Color3.fromRGB(185, 194, 210)
swordRow.BuyButton.Activated:Connect(function()
	if not isShopOpen then return end
	if not isSafeZone() then
		showToast(T("shopSafeOnly"), "warn")
		return
	end
	ShopRemote:FireServer("weapon", "sword")
end)

local weaponOrder = splitList(ShopConfig:GetAttribute("WeaponOrder"))
for index, key in ipairs(weaponOrder) do
	local config = ShopConfig:FindFirstChild("weapon_" .. key)
	if config then
		buildWeaponRow(upgradeRows, config, 10 + index, "WeaponRow_")
	end
end

local gemWeaponOrder = splitList(ShopConfig:GetAttribute("GemWeaponOrder"))
for index, key in ipairs(gemWeaponOrder) do
	local config = ShopConfig:FindFirstChild("weapon_" .. key)
	if config then
		buildWeaponRow(gemRows, config, index, "GemWeaponRow_")
	end
end

-- ── (C) 🎨 희귀 스킨 (보석) ──
local skinRefs = {}
local skinOrder = splitList(ShopConfig:GetAttribute("SkinOrder"))
for index, key in ipairs(skinOrder) do
	local config = ShopConfig:FindFirstChild("skin_" .. key)
	if config then
		local price = tonumber(config:GetAttribute("Price")) or 0
		local row = makeShopRow(gemRows, "SkinRow_" .. key, 20 + index, tostring(config:GetAttribute("Icon") or "🎨"))
		local displayName = cfgText(config, "Name")
		row.NameLabel.Text = displayName
		row.LevelLabel.Text = T("skinTag") .. " · " .. price .. "💎"
		row.LevelLabel.TextColor3 = Color3.fromRGB(195, 130, 255)
		row.EffectLabel.Text = cfgText(config, "Desc")
		skinRefs[key] = {
			Config = config,   -- 🌐 [v11]
			Key = key, Row = row, BuyButton = row.BuyButton, LevelLabel = row.LevelLabel,
			DisplayName = displayName, Price = price,
		}
		row.BuyButton.Activated:Connect(function()
			if not isShopOpen then return end
			if not isSafeZone() then
				showToast(T("shopSafeOnly"), "warn")
				return
			end
			ShopRemote:FireServer("skin", key)
		end)
	end
end

-- ── (D) 💰 부스터 (보석 · 10분) ──
local boosterRefs = {}
local boosterOrder = splitList(ShopConfig:GetAttribute("BoosterOrder"))
for index, key in ipairs(boosterOrder) do
	local config = ShopConfig:FindFirstChild("booster_" .. key)
	if config then
		local price = tonumber(config:GetAttribute("Price")) or 0
		local row = makeShopRow(gemRows, "BoosterRow_" .. key, 30 + index, tostring(config:GetAttribute("Icon") or "💰"))
		local displayName = cfgText(config, "Name")
		row.NameLabel.Text = displayName
		row.EffectLabel.Text = cfgText(config, "Desc")
		boosterRefs[key] = {
			Config = config,   -- 🌐 [v11]
			Key = key, Row = row, BuyButton = row.BuyButton, LevelLabel = row.LevelLabel,
			DisplayName = displayName, Price = price,
			RemainAttribute = (key == "coin2x") and "CoinBoostRemain" or "SpeedBoostRemain",
		}
		row.BuyButton.Activated:Connect(function()
			if not isShopOpen then return end
			if not isSafeZone() then
				showToast(T("shopSafeOnly"), "warn")
				return
			end
			ShopRemote:FireServer("booster", key)
		end)
	end
end

-- ── (E) 💎 보석 충전 (Developer Product · 로벅스) ──
local productRefs = {}
local productOrder = splitList(ShopConfig:GetAttribute("GemProductOrder"))
for index, key in ipairs(productOrder) do
	local config = ShopConfig:FindFirstChild("product_" .. key)
	if config then
		local gems = tonumber(config:GetAttribute("Gems")) or 0
		local row = makeShopRow(gemRows, "ProductRow_" .. key, 40 + index, tostring(config:GetAttribute("Icon") or "💎"))
		local displayName = cfgText(config, "DisplayName")
		row.NameLabel.Text = displayName
		row.LevelLabel.Text = T("productTag")
		row.LevelLabel.TextColor3 = Color3.fromRGB(120, 235, 255)
		row.EffectLabel.Text = T("productDesc", gems)
		productRefs[key] = {
			Config = config,   -- 🌐 [v11]
			Key = key, Row = row, BuyButton = row.BuyButton, LevelLabel = row.LevelLabel,
			Gems = gems, ProductId = tonumber(config:GetAttribute("ProductId")) or 0,
		}
		row.BuyButton.Activated:Connect(function()
			if not isShopOpen then return end
			ShopRemote:FireServer("gemproduct", key)
		end)
	end
end

-- ── VIP 패스 행 4개 만들기 ──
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
			Config = config,   -- 🌐 [v11]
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
-- 🏛️ 2-2. 중앙 거래소 창 — 오늘의 시스템 시세 · 안전거래 규칙 · 유저 경매 예고 [1차]
-- ══════════════════════════════════════════════════════════════════════
local ExchangeConfig = ReplicatedStorage:FindFirstChild("DZ_ExchangeConfig")

do
local exchangeWindow = Instance.new("Frame")
exchangeWindow.Name = "ExchangeWindow"
exchangeWindow.AnchorPoint = Vector2.new(0.5, 0.5)
exchangeWindow.Position = UDim2.new(0.5, 0, 0.5, 0)
exchangeWindow.Size = UDim2.new(0.80, 0, 0.80, 0)
exchangeWindow.BackgroundColor3 = COLOR_PANEL
exchangeWindow.BackgroundTransparency = 0.02
exchangeWindow.BorderSizePixel = 0
exchangeWindow.Visible = false
exchangeWindow.Active = true
exchangeWindow.ZIndex = 20
exchangeWindow.Parent = gui
addCorner(exchangeWindow, UDim.new(0, 24))
addStroke(exchangeWindow, Color3.fromRGB(0, 225, 235), 2, 0.35)
local exchangeSizeConstraint = Instance.new("UISizeConstraint")
exchangeSizeConstraint.MaxSize = Vector2.new(960, 680)
exchangeSizeConstraint.Parent = exchangeWindow

-- 🏛️ [v8] 상단 헤더 — 어두운 그라데이션 + 굵고 큰 제목 + 코인/보석 뱃지 + 빨간 둥근 닫기 버튼
local exchangeHeader = Instance.new("Frame")
exchangeHeader.Name = "ExchangeHeader"
exchangeHeader.Size = UDim2.new(1, 0, 0, 86)
exchangeHeader.BackgroundColor3 = Color3.fromRGB(16, 40, 56)
exchangeHeader.BorderSizePixel = 0
exchangeHeader.ZIndex = 21
exchangeHeader.Parent = exchangeWindow
addCorner(exchangeHeader, UDim.new(0, 24))
local exchangeHeaderGradient = Instance.new("UIGradient")
exchangeHeaderGradient.Name = "HeaderGradient"
exchangeHeaderGradient.Rotation = 90
exchangeHeaderGradient.Color = ColorSequence.new(Color3.fromRGB(8, 58, 78), Color3.fromRGB(10, 14, 26))
exchangeHeaderGradient.Parent = exchangeHeader

local exchangeTitle = makeTextLabel(exchangeWindow, T("exchangeTitle"), 26, Color3.fromRGB(140, 240, 255))
exchangeTitle.Name = "ExchangeTitle"
exchangeTitle.Position = UDim2.fromOffset(24, 12)
exchangeTitle.Size = UDim2.fromOffset(430, 36)
exchangeTitle.TextXAlignment = Enum.TextXAlignment.Left
exchangeTitle.ZIndex = 22

local exchangeSub = makeTextLabel(exchangeWindow, T("exchangeSub"), 14, Color3.fromRGB(180, 202, 224), Enum.Font.Gotham)
exchangeSub.Name = "ExchangeSub"
exchangeSub.Position = UDim2.fromOffset(24, 50)
exchangeSub.Size = UDim2.new(1, -360, 0, 22)
exchangeSub.TextXAlignment = Enum.TextXAlignment.Left
exchangeSub.ZIndex = 22

local exchangeCash = makeTextLabel(exchangeWindow, T("shopCash", "0", "0"), 17, COLOR_GOLD)
exchangeCash.Name = "ExchangeCash"
exchangeCash.AnchorPoint = Vector2.new(1, 0)
exchangeCash.Position = UDim2.new(1, -78, 0, 28)
exchangeCash.Size = UDim2.fromOffset(290, 30)
exchangeCash.TextXAlignment = Enum.TextXAlignment.Right
exchangeCash.ZIndex = 22

local exchangeCloseButton = Instance.new("TextButton")
exchangeCloseButton.Name = "ExchangeCloseButton"
exchangeCloseButton.AnchorPoint = Vector2.new(1, 0)
exchangeCloseButton.Position = UDim2.new(1, -14, 0, 16)
exchangeCloseButton.Size = UDim2.fromOffset(44, 44)
exchangeCloseButton.BackgroundColor3 = Color3.fromRGB(190, 48, 60)
exchangeCloseButton.BorderSizePixel = 0
exchangeCloseButton.Font = Enum.Font.GothamBold
exchangeCloseButton.TextSize = 26
exchangeCloseButton.TextColor3 = COLOR_TEXT
exchangeCloseButton.Text = "×"
exchangeCloseButton.ZIndex = 25
exchangeCloseButton.Parent = exchangeWindow
addCorner(exchangeCloseButton, UDim.new(1, 0))
addStroke(exchangeCloseButton, Color3.fromRGB(255, 160, 170), 1.5, 0.4)

local exchangeScroll = Instance.new("ScrollingFrame")
exchangeScroll.Name = "ExchangeScroll"
exchangeScroll.Position = UDim2.fromOffset(18, 98)
exchangeScroll.Size = UDim2.new(1, -36, 1, -110)
exchangeScroll.BackgroundTransparency = 1
exchangeScroll.BorderSizePixel = 0
exchangeScroll.ScrollingEnabled = true
exchangeScroll.ScrollBarThickness = 6
exchangeScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
exchangeScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
exchangeScroll.Parent = exchangeWindow

local exchangeLayout = Instance.new("UIListLayout")
exchangeLayout.FillDirection = Enum.FillDirection.Vertical
exchangeLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
exchangeLayout.VerticalAlignment = Enum.VerticalAlignment.Top
exchangeLayout.Padding = UDim.new(0, 10)
exchangeLayout.SortOrder = Enum.SortOrder.LayoutOrder
exchangeLayout.Parent = exchangeScroll

local exchangeOrder = 0
local function addExchangeElement(instance)
	exchangeOrder = exchangeOrder + 1
	instance.LayoutOrder = exchangeOrder
	instance.Parent = exchangeScroll
	return instance
end

local function makeExchangeLabel(text, textSize, color, height, font)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, height)
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.GothamBold
	label.TextSize = textSize
	label.TextColor3 = color or COLOR_TEXT
	label.Text = text
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	return addExchangeElement(label)
end

local exchangePriceHeader = makeExchangeLabel(T("exchangePriceHeader"), 19, COLOR_GOLD, 28)
exchangePriceHeader.Name = "ExchangePriceHeader"

local function formatExchangePrice(amount, currency)
	local text = tostring(amount)
	local numeric = tonumber(amount)
	if numeric then
		text = formatNumber(numeric)
	end
	if currency == "coin" then
		return text .. " " .. T("coinUnit")
	elseif currency == "gem" then
		return text .. " 💎"
	end
	return text
end

-- 🏛️ [v8] 시세표도 상점처럼 2열 큰 카드 그리드(UIGridLayout)로!
local exchangePriceGrid = Instance.new("Frame")
exchangePriceGrid.Name = "ExchangePriceGrid"
exchangePriceGrid.BackgroundTransparency = 1
exchangePriceGrid.BorderSizePixel = 0
exchangePriceGrid.Size = UDim2.new(1, -8, 0, 10)
addExchangeElement(exchangePriceGrid)
local exchangeGrid = Instance.new("UIGridLayout")
exchangeGrid.Name = "ExchangeGrid"
exchangeGrid.CellSize = UDim2.new(0.5, -8, 0, 158)
exchangeGrid.CellPadding = UDim2.new(0, 12, 0, 12)
exchangeGrid.FillDirection = Enum.FillDirection.Horizontal
exchangeGrid.FillDirectionMaxCells = 2
exchangeGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
exchangeGrid.VerticalAlignment = Enum.VerticalAlignment.Top
exchangeGrid.SortOrder = Enum.SortOrder.LayoutOrder
exchangeGrid.StartCorner = Enum.StartCorner.TopLeft
exchangeGrid.Parent = exchangePriceGrid

local function exchangeRarityColor(currency, note)
	local text = tostring(note or "")
	local lower = string.lower(text)
	if text:find("전설", 1, true) ~= nil or lower:find("legendary", 1, true) ~= nil then return Color3.fromRGB(255, 205, 70) end
	if text:find("영웅", 1, true) ~= nil or lower:find("epic", 1, true) ~= nil then return Color3.fromRGB(190, 130, 255) end
	if text:find("희귀", 1, true) ~= nil or lower:find("rare", 1, true) ~= nil then return Color3.fromRGB(110, 190, 255) end
	if currency == "gem" then return Color3.fromRGB(120, 235, 255) end
	return Color3.fromRGB(110, 230, 160)
end

local exchangePriceCount = 0
local function buildExchangePriceRows()
	if not ExchangeConfig then return end
	-- 🌐 [v11] 언어 전환 때 다시 그리기 위해 기존 카드 정리
	for _, oldCard in ipairs(exchangePriceGrid:GetChildren()) do
		if oldCard:IsA("Frame") then oldCard:Destroy() end
	end
	exchangePriceCount = 0
	local rowsText = tostring(ExchangeConfig:GetAttribute("PriceRows") or "")
	for rawRow in string.gmatch(rowsText, "[^;]+") do
		local fields = {}
		for field in string.gmatch(rawRow .. "|", "([^|]*)%|") do
			table.insert(fields, field)
		end
		if #fields >= 5 then
			local icon = fields[1]
			local name = (LANG == "ko") and fields[2] or fields[3]
			local amount = fields[4]
			local currency = fields[5]
			local note = (LANG == "ko") and (fields[6] or "") or (fields[7] or fields[6] or "")
			exchangePriceCount = exchangePriceCount + 1
			local glyph = exchangeRarityColor(currency, note)

			local card = Instance.new("Frame")
			card.Name = "ExchangePriceRow_" .. exchangePriceCount
			card.LayoutOrder = exchangePriceCount
			card.Size = UDim2.fromOffset(320, 158)
			card.BackgroundColor3 = Color3.fromRGB(30, 36, 58)
			card.BorderSizePixel = 0
			card.Parent = exchangePriceGrid
			addCorner(card, UDim.new(0, 18))
			addStroke(card, glyph, 2, 0.25)
			local cardGradient = Instance.new("UIGradient")
			cardGradient.Name = "CardGradient"
			cardGradient.Rotation = 90
			cardGradient.Color = ColorSequence.new(Color3.fromRGB(44, 52, 84), Color3.fromRGB(16, 20, 34))
			cardGradient.Parent = card

			local badge = Instance.new("Frame")
			badge.Name = "IconBadge"
			badge.Position = UDim2.fromOffset(12, 12)
			badge.Size = UDim2.fromOffset(56, 56)
			badge.BackgroundColor3 = Color3.fromRGB(48, 56, 86)
			badge.BorderSizePixel = 0
			badge.Parent = card
			addCorner(badge, UDim.new(0, 16))
			addStroke(badge, glyph, 1.6, 0.35)

			local iconLabel = makeTextLabel(badge, icon, 30, COLOR_TEXT)
			iconLabel.Name = "PriceIcon"
			iconLabel.Size = UDim2.fromScale(1, 1)
			iconLabel.TextXAlignment = Enum.TextXAlignment.Center

			local nameLabel = makeTextLabel(card, name, 19, COLOR_TEXT)
			nameLabel.Name = "PriceName"
			nameLabel.Position = UDim2.fromOffset(78, 14)
			nameLabel.Size = UDim2.new(1, -90, 0, 24)
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.TextTruncate = Enum.TextTruncate.AtEnd

			local noteLabel = makeTextLabel(card, note, 13, Color3.fromRGB(176, 188, 210), Enum.Font.Gotham)
			noteLabel.Name = "PriceNote"
			noteLabel.Position = UDim2.fromOffset(78, 43)
			noteLabel.Size = UDim2.new(1, -90, 0, 18)
			noteLabel.TextXAlignment = Enum.TextXAlignment.Left
			noteLabel.TextTruncate = Enum.TextTruncate.AtEnd

			local valueLabel = makeTextLabel(card, formatExchangePrice(amount, currency), 18, Color3.fromRGB(18, 22, 32))
			valueLabel.Name = "PriceValue"
			valueLabel.Position = UDim2.fromOffset(12, 104)
			valueLabel.Size = UDim2.new(1, -24, 0, 40)
			valueLabel.BackgroundColor3 = glyph
			valueLabel.BackgroundTransparency = 0.05
			valueLabel.TextXAlignment = Enum.TextXAlignment.Center
			valueLabel.ZIndex = 2
			addCorner(valueLabel, UDim.new(0, 12))
		end
	end
	local rowCount = math.ceil(exchangePriceCount / 2)
	exchangePriceGrid.Size = UDim2.new(1, -8, 0, math.max(1, rowCount) * 170 + 4)
end
buildExchangePriceRows()

local exchangePriceNote = makeExchangeLabel(T("exchangePriceNote"), 14, Color3.fromRGB(170, 182, 204), 40, Enum.Font.Gotham)
exchangePriceNote.Name = "ExchangePriceNote"

local exchangeListingHeader = makeExchangeLabel(T("exchangeListingHeader"), 19, COLOR_GOLD, 28)
exchangeListingHeader.Name = "ExchangeListingHeader"

local exchangeListingBox = Instance.new("Frame")
exchangeListingBox.Name = "ExchangeListingBox"
exchangeListingBox.Size = UDim2.new(1, -8, 0, 178)
exchangeListingBox.BackgroundColor3 = Color3.fromRGB(28, 34, 56)
exchangeListingBox.BorderSizePixel = 0
addExchangeElement(exchangeListingBox)
addCorner(exchangeListingBox, UDim.new(0, 18))
addStroke(exchangeListingBox, Color3.fromRGB(255, 205, 70), 2, 0.4)
local listingGradient = Instance.new("UIGradient")
listingGradient.Name = "CardGradient"
listingGradient.Rotation = 90
listingGradient.Color = ColorSequence.new(Color3.fromRGB(46, 44, 72), Color3.fromRGB(18, 20, 34))
listingGradient.Parent = exchangeListingBox

local exchangeListingText = makeTextLabel(exchangeListingBox, T("exchangeListingText"), 15, Color3.fromRGB(222, 228, 244), Enum.Font.Gotham)
exchangeListingText.Name = "ExchangeListingText"
exchangeListingText.Position = UDim2.fromOffset(16, 12)
exchangeListingText.Size = UDim2.new(1, -32, 0, 104)
exchangeListingText.TextXAlignment = Enum.TextXAlignment.Left
exchangeListingText.TextYAlignment = Enum.TextYAlignment.Top
exchangeListingText.TextWrapped = true

local exchangeListingButton = Instance.new("TextButton")
exchangeListingButton.Name = "ExchangeListingButton"
exchangeListingButton.Position = UDim2.fromOffset(16, 122)
exchangeListingButton.Size = UDim2.new(1, -32, 0, 44)
exchangeListingButton.BackgroundColor3 = Color3.fromRGB(255, 205, 70)
exchangeListingButton.BorderSizePixel = 0
exchangeListingButton.Font = Enum.Font.GothamBold
exchangeListingButton.TextSize = 17
exchangeListingButton.TextColor3 = Color3.fromRGB(36, 24, 0)
exchangeListingButton.Text = T("exchangeListingBtn")
exchangeListingButton.Parent = exchangeListingBox
addCorner(exchangeListingButton, UDim.new(0, 12))

local exchangeRulesHeader = makeExchangeLabel(T("exchangeRulesHeader"), 19, COLOR_GOLD, 28)
exchangeRulesHeader.Name = "ExchangeRulesHeader"

local exchangeRulesText = makeExchangeLabel(T("exchangeRulesText"), 15, Color3.fromRGB(214, 222, 240), 140, Enum.Font.Gotham)
exchangeRulesText.Name = "ExchangeRulesText"

exchangeListingButton.Activated:Connect(function()
	showToast(T("exchangeListingToast"), "info")
end)
exchangeCloseButton.Activated:Connect(function()
	closeExchange()
end)
	baseUI.exchangeWindow = exchangeWindow
	baseUI.exchangeCash = exchangeCash
	baseUI.RebuildExchangePrices = buildExchangePriceRows   -- 🌐 [v11] 언어 전환 때 재빌드
end

-- ══════════════════════════════════════════════════════════════════════
-- 🎰 [v8] 행운 뽑기 — 스핀 휠(8칸 룰렛) UI + PRIZES 확률 패널 + 당첨 팝업
--   · 🪙 코인 룰렛 ↔ 💎 보석 룰렛 전환 · Spin 버튼 → 서버가 알려준 slotIndex 각도에 정확히 멈춤!
-- ══════════════════════════════════════════════════════════════════════
local gachaUI = {}
do
	local gachaRows = Instance.new("ScrollingFrame")
	gachaRows.Name = "GachaRows"
	gachaRows.Position = UDim2.fromOffset(16, 144)
	gachaRows.Size = UDim2.new(1, -32, 1, -158)
	gachaRows.BackgroundTransparency = 1
	gachaRows.BorderSizePixel = 0
	gachaRows.ScrollingEnabled = false
	gachaRows.ScrollBarThickness = 0
	gachaRows.CanvasSize = UDim2.new(0, 0, 0, 0)
	gachaRows.Visible = false
	gachaRows.Parent = shopWindow
	gachaUI.Rows = gachaRows

	local wheelArea = Instance.new("Frame")
	wheelArea.Name = "GachaWheelArea"
	wheelArea.Position = UDim2.fromOffset(0, 0)
	wheelArea.Size = UDim2.new(0.53, 0, 1, 0)
	wheelArea.BackgroundTransparency = 1
	wheelArea.Parent = gachaRows

	local wheelTitle = makeTextLabel(wheelArea, T("gachaWheelCoinTitle"), 22, COLOR_GOLD)
	wheelTitle.Name = "WheelTitle"
	wheelTitle.AnchorPoint = Vector2.new(0.5, 0)
	wheelTitle.Position = UDim2.new(0.5, 0, 0, 0)
	wheelTitle.Size = UDim2.fromOffset(360, 30)
	wheelTitle.TextXAlignment = Enum.TextXAlignment.Center
	gachaUI.WheelTitle = wheelTitle

	-- 🪙 코인 휠 ↔ 💎 보석 휠 전환 버튼
	local function makeWheelTab(name, text, offsetX)
		local button = Instance.new("TextButton")
		button.Name = name
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.Position = UDim2.new(0.5, offsetX, 0, 34)
		button.Size = UDim2.fromOffset(150, 36)
		button.BackgroundColor3 = Color3.fromRGB(40, 46, 70)
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamBold
		button.TextSize = 15
		button.TextColor3 = COLOR_TEXT
		button.Text = text
		button.Parent = wheelArea
		addCorner(button, UDim.new(0, 12))
		addStroke(button, Color3.fromRGB(255, 255, 255), 1.2, 0.6)
		return button
	end
	local wheelTabCoin = makeWheelTab("WheelTabCoin", T("gachaCoinWheel"), -82)
	local wheelTabGem = makeWheelTab("WheelTabGem", T("gachaGemWheel"), 82)

	-- 🎡 중앙 대형 원형 8칸 룰렛 휠 (UICorner CornerRadius = UDim.new(1, 0) → 완전한 원)
	local wheelFrame = Instance.new("Frame")
	wheelFrame.Name = "WheelFrame"
	wheelFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	wheelFrame.Position = UDim2.new(0.5, 0, 0, 274)
	wheelFrame.Size = UDim2.fromOffset(360, 360)
	wheelFrame.BackgroundColor3 = Color3.fromRGB(28, 34, 60)
	wheelFrame.BorderSizePixel = 0
	wheelFrame.Parent = wheelArea
	addCorner(wheelFrame, UDim.new(1, 0))
	addStroke(wheelFrame, Color3.fromRGB(255, 205, 70), 4, 0.15)
	local wheelGradient = Instance.new("UIGradient")
	wheelGradient.Name = "WheelGradient"
	wheelGradient.Rotation = 45
	wheelGradient.Color = ColorSequence.new(Color3.fromRGB(72, 62, 134), Color3.fromRGB(22, 26, 48))
	wheelGradient.Parent = wheelFrame
	gachaUI.WheelFrame = wheelFrame

	-- 8칸 보상 슬롯 (45도 간격 원형 배치 — 1번 칸 = 12시 방향)
	local wheelSlots = {}
	for index = 1, 8 do
		local slot = Instance.new("TextLabel")
		slot.Name = "WheelSlot_" .. index
		local angle = math.rad((index - 1) * 45)
		slot.AnchorPoint = Vector2.new(0.5, 0.5)
		slot.Position = UDim2.fromOffset(180 + math.sin(angle) * 136, 180 - math.cos(angle) * 136)
		slot.Size = UDim2.fromOffset(84, 64)
		slot.BackgroundColor3 = SHOP_RARITY_COLORS.common
		slot.BorderSizePixel = 0
		slot.Font = Enum.Font.GothamBold
		slot.TextScaled = true
		slot.TextWrapped = true
		slot.TextColor3 = Color3.fromRGB(18, 22, 34)
		slot.Text = ""
		slot.Parent = wheelFrame
		addCorner(slot, UDim.new(0, 14))
		addStroke(slot, Color3.fromRGB(255, 255, 255), 2, 0.2)
		wheelSlots[index] = slot
	end
	gachaUI.WheelSlots = wheelSlots

	local hub = Instance.new("Frame")
	hub.Name = "WheelHub"
	hub.AnchorPoint = Vector2.new(0.5, 0.5)
	hub.Position = UDim2.new(0.5, 0, 0.5, 0)
	hub.Size = UDim2.fromOffset(108, 108)
	hub.BackgroundColor3 = Color3.fromRGB(26, 22, 40)
	hub.BorderSizePixel = 0
	hub.ZIndex = 3
	hub.Parent = wheelFrame
	addCorner(hub, UDim.new(1, 0))
	addStroke(hub, Color3.fromRGB(255, 205, 70), 3, 0.15)
	local hubLabel = makeTextLabel(hub, "🎰", 46, COLOR_GOLD)
	hubLabel.Name = "WheelHubLabel"
	hubLabel.Size = UDim2.fromScale(1, 1)
	hubLabel.TextXAlignment = Enum.TextXAlignment.Center
	hubLabel.ZIndex = 4

	-- 휠 위 정중앙 포인터 핀 (▼)
	local pointer = makeTextLabel(wheelArea, "▼", 48, Color3.fromRGB(255, 230, 120))
	pointer.Name = "WheelPointer"
	pointer.AnchorPoint = Vector2.new(0.5, 1)
	pointer.Position = UDim2.new(0.5, 0, 0, 106)
	pointer.Size = UDim2.fromOffset(56, 50)
	pointer.TextXAlignment = Enum.TextXAlignment.Center
	pointer.TextStrokeTransparency = 0.15
	pointer.ZIndex = 6

	-- ② 오른쪽 PRIZES 패널 (8가지 보상 이름 · 아이콘 · 등급 색상 · 확률%)
	local prizePanel = Instance.new("Frame")
	prizePanel.Name = "GachaPrizePanel"
	prizePanel.Position = UDim2.new(0.545, 0, 0, 0)
	prizePanel.Size = UDim2.new(0.455, 0, 1, 0)
	prizePanel.BackgroundColor3 = Color3.fromRGB(22, 27, 46)
	prizePanel.BorderSizePixel = 0
	prizePanel.Parent = gachaRows
	addCorner(prizePanel, UDim.new(0, 18))
	addStroke(prizePanel, Color3.fromRGB(140, 170, 255), 1.5, 0.5)
	local prizeGradient = Instance.new("UIGradient")
	prizeGradient.Name = "CardGradient"
	prizeGradient.Rotation = 90
	prizeGradient.Color = ColorSequence.new(Color3.fromRGB(40, 48, 82), Color3.fromRGB(16, 20, 36))
	prizeGradient.Parent = prizePanel

	local prizeHeader = makeTextLabel(prizePanel, T("gachaPrizeHeader"), 18, COLOR_GOLD)
	prizeHeader.Name = "GachaPrizeHeader"
	prizeHeader.Position = UDim2.fromOffset(16, 8)
	prizeHeader.Size = UDim2.new(1, -32, 0, 26)
	prizeHeader.TextXAlignment = Enum.TextXAlignment.Left

	local prizeScroll = Instance.new("ScrollingFrame")
	prizeScroll.Name = "GachaPrizeScroll"
	prizeScroll.Position = UDim2.fromOffset(10, 40)
	prizeScroll.Size = UDim2.new(1, -20, 1, -40 - 70)
	prizeScroll.BackgroundTransparency = 1
	prizeScroll.BorderSizePixel = 0
	prizeScroll.ScrollingEnabled = true
	prizeScroll.ScrollBarThickness = 4
	prizeScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	prizeScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	prizeScroll.Parent = prizePanel

	local prizeLayout = Instance.new("UIListLayout")
	prizeLayout.Name = "PrizeList"
	prizeLayout.FillDirection = Enum.FillDirection.Vertical
	prizeLayout.Padding = UDim.new(0, 6)
	prizeLayout.SortOrder = Enum.SortOrder.LayoutOrder
	prizeLayout.Parent = prizeScroll

	local prizeRows = {}
	for index = 1, 8 do
		local row = Instance.new("Frame")
		row.Name = "PrizeRow_" .. index
		row.LayoutOrder = index
		row.Size = UDim2.new(1, -8, 0, 48)
		row.BackgroundColor3 = Color3.fromRGB(30, 36, 60)
		row.BackgroundTransparency = 0.1
		row.BorderSizePixel = 0
		row.Parent = prizeScroll
		addCorner(row, UDim.new(0, 12))
		local rowStroke = addStroke(row, COLOR_GOLD, 1.5, 0.45)

		local iconBadge = Instance.new("Frame")
		iconBadge.Name = "PrizeIconBadge"
		iconBadge.Position = UDim2.fromOffset(6, 6)
		iconBadge.Size = UDim2.fromOffset(36, 36)
		iconBadge.BackgroundColor3 = Color3.fromRGB(48, 56, 88)
		iconBadge.BorderSizePixel = 0
		iconBadge.Parent = row
		addCorner(iconBadge, UDim.new(0, 10))
		local iconLabel = makeTextLabel(iconBadge, "", 20, COLOR_TEXT)
		iconLabel.Name = "PrizeIcon"
		iconLabel.Size = UDim2.fromScale(1, 1)
		iconLabel.TextXAlignment = Enum.TextXAlignment.Center

		local nameLabel = makeTextLabel(row, "", 13.5, COLOR_TEXT)
		nameLabel.Name = "PrizeName"
		nameLabel.Position = UDim2.fromOffset(48, 4)
		nameLabel.Size = UDim2.new(1, -142, 0, 20)
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.TextTruncate = Enum.TextTruncate.AtEnd

		local rarityLabel = makeTextLabel(row, "", 12, COLOR_GOLD)
		rarityLabel.Name = "PrizeRarity"
		rarityLabel.Position = UDim2.fromOffset(48, 24)
		rarityLabel.Size = UDim2.new(1, -142, 0, 18)
		rarityLabel.TextXAlignment = Enum.TextXAlignment.Left

		local oddsLabel = makeTextLabel(row, "", 15, Color3.fromRGB(220, 230, 250))
		oddsLabel.Name = "PrizeOdds"
		oddsLabel.AnchorPoint = Vector2.new(1, 0.5)
		oddsLabel.Position = UDim2.new(1, -8, 0.5, 0)
		oddsLabel.Size = UDim2.fromOffset(84, 24)
		oddsLabel.TextXAlignment = Enum.TextXAlignment.Right

		prizeRows[index] = { Row = row, Stroke = rowStroke, Icon = iconLabel, Name = nameLabel, Rarity = rarityLabel, Odds = oddsLabel }
	end
	gachaUI.PrizeRows = prizeRows

	-- ③ 하단 대형 스핀 버튼 2개 (🪙 코인 뽑기 · 300 코인 / 💎 보석 뽑기 · 15💎)
	local function makeSpinButton(name, xScale, widthOffset, backgroundColor)
		local button = Instance.new("TextButton")
		button.Name = name
		button.Position = UDim2.new(xScale, 8, 1, -62)
		button.Size = UDim2.new(0.5, widthOffset, 0, 54)
		button.BackgroundColor3 = backgroundColor
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamBold
		button.TextSize = 17
		button.TextColor3 = Color3.fromRGB(10, 14, 24)
		button.Text = ""
		button.Parent = prizePanel
		addCorner(button, UDim.new(0, 14))
		return button
	end
	local spinCoinButton = makeSpinButton("SpinButtonCoin", 0, -12, Color3.fromRGB(255, 205, 70))
	local spinGemButton = makeSpinButton("SpinButtonGem", 0.5, -10, Color3.fromRGB(120, 235, 255))
	gachaUI.SpinCoin = spinCoinButton
	gachaUI.SpinGem = spinGemButton

	local gachaInfo = makeTextLabel(wheelArea, T("gachaInfo"), 13, Color3.fromRGB(170, 184, 210), Enum.Font.Gotham)
	gachaInfo.Name = "GachaInfo"
	gachaInfo.AnchorPoint = Vector2.new(0.5, 0)
	gachaInfo.Position = UDim2.new(0.5, 0, 1, -58)
	gachaInfo.Size = UDim2.new(1, -20, 0, 46)
	gachaInfo.TextXAlignment = Enum.TextXAlignment.Center
	gachaInfo.TextWrapped = true
	gachaInfo.TextYAlignment = Enum.TextYAlignment.Top

	-- ④ 🎉 당첨 팝업 (당첨 등급 색상 + 결과)
	local popup = Instance.new("Frame")
	popup.Name = "GachaPopup"
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.Position = UDim2.new(0.5, 0, 0.5, 0)
	popup.Size = UDim2.fromOffset(480, 380)
	popup.BackgroundColor3 = Color3.fromRGB(22, 26, 46)
	popup.BorderSizePixel = 0
	popup.Visible = false
	popup.Active = true
	popup.ZIndex = 40
	popup.Parent = gui
	addCorner(popup, UDim.new(0, 26))
	local popupStroke = addStroke(popup, COLOR_GOLD, 3, 0.1)
	popupStroke.ZIndex = 41
	local popupGradient = Instance.new("UIGradient")
	popupGradient.Name = "PopupGradient"
	popupGradient.Rotation = 90
	popupGradient.Color = ColorSequence.new(Color3.fromRGB(44, 40, 80), Color3.fromRGB(14, 16, 30))
	popupGradient.Parent = popup

	local popupTitle = makeTextLabel(popup, T("gachaPopupTitle"), 26, COLOR_GOLD)
	popupTitle.Name = "GachaPopupTitle"
	popupTitle.AnchorPoint = Vector2.new(0.5, 0)
	popupTitle.Position = UDim2.new(0.5, 0, 0, 18)
	popupTitle.Size = UDim2.fromOffset(420, 36)
	popupTitle.TextXAlignment = Enum.TextXAlignment.Center
	popupTitle.ZIndex = 42

	local popupRarity = makeTextLabel(popup, "", 22, COLOR_GOLD)
	popupRarity.Name = "GachaPopupRarity"
	popupRarity.AnchorPoint = Vector2.new(0.5, 0)
	popupRarity.Position = UDim2.new(0.5, 0, 0, 62)
	popupRarity.Size = UDim2.fromOffset(420, 30)
	popupRarity.TextXAlignment = Enum.TextXAlignment.Center
	popupRarity.ZIndex = 42

	local popupIcon = makeTextLabel(popup, "🎁", 84, COLOR_TEXT)
	popupIcon.Name = "GachaPopupIcon"
	popupIcon.AnchorPoint = Vector2.new(0.5, 0)
	popupIcon.Position = UDim2.new(0.5, 0, 0, 100)
	popupIcon.Size = UDim2.fromOffset(140, 110)
	popupIcon.TextXAlignment = Enum.TextXAlignment.Center
	popupIcon.ZIndex = 42

	local popupReward = makeTextLabel(popup, "", 20, COLOR_TEXT)
	popupReward.Name = "GachaPopupReward"
	popupReward.AnchorPoint = Vector2.new(0.5, 0)
	popupReward.Position = UDim2.new(0.5, 0, 0, 220)
	popupReward.Size = UDim2.fromOffset(440, 60)
	popupReward.TextXAlignment = Enum.TextXAlignment.Center
	popupReward.TextWrapped = true
	popupReward.ZIndex = 42

	local popupClose = Instance.new("TextButton")
	popupClose.Name = "GachaPopupClose"
	popupClose.Position = UDim2.new(0.5, -90, 1, -66)
	popupClose.Size = UDim2.fromOffset(180, 46)
	popupClose.BackgroundColor3 = COLOR_GOLD
	popupClose.BorderSizePixel = 0
	popupClose.Font = Enum.Font.GothamBold
	popupClose.TextSize = 18
	popupClose.TextColor3 = Color3.fromRGB(30, 20, 0)
	popupClose.Text = T("gachaPopupClose")
	popupClose.ZIndex = 42
	popupClose.Parent = popup
	addCorner(popupClose, UDim.new(0, 14))
	popupClose.Activated:Connect(function()
		popup.Visible = false
	end)
	gachaUI.Popup = popup
	gachaUI.PopupRarity = popupRarity
	gachaUI.PopupIcon = popupIcon
	gachaUI.PopupReward = popupReward
	gachaUI.PopupStroke = popupStroke

	-- ⑤ 확률표 데이터 파싱 (서버 DZ_ShopConfig.gacha_* 의 Odds 속성)
	local gachaConfigs = {}
	local function parseOdds(key)
		local config = ShopConfig:FindFirstChild("gacha_" .. key)
		local entries = {}
		if config then
			local oddsText = tostring(config:GetAttribute("Odds") or "")
			for rawRow in string.gmatch(oddsText, "[^;]+") do
				local fields = {}
				for field in string.gmatch(rawRow .. "|", "([^|]*)%|") do
					table.insert(fields, field)
				end
				if #fields >= 8 then
					table.insert(entries, {
						Slot = tonumber(fields[1]) or (#entries + 1),
						Rarity = fields[2],
						RarityKo = fields[3],
						RarityEn = fields[4],
						Weight = tonumber(fields[5]) or 0,
						Icon = fields[6],
						DescKo = fields[7],
						DescEn = fields[8],
					})
				end
			end
		end
		return config, entries
	end
	gachaConfigs.coin = { parseOdds("coin") }
	gachaConfigs.gem = { parseOdds("gem") }

	gachaUI.wheelKey = "coin"
	gachaUI.spinBase = 0

	local function rarityText(rarity)
		local key = "gachaRarity_" .. tostring(rarity or "common")
		return T(key)
	end

	local function paintWheelTabs()
		local function paint(button, active)
			if active then
				button.BackgroundColor3 = COLOR_GOLD
				button.TextColor3 = Color3.fromRGB(36, 24, 0)
			else
				button.BackgroundColor3 = Color3.fromRGB(40, 46, 70)
				button.TextColor3 = COLOR_MUTED
			end
		end
		paint(wheelTabCoin, gachaUI.wheelKey == "coin")
		paint(wheelTabGem, gachaUI.wheelKey == "gem")
	end

	gachaUI.BuildWheel = function(key)
		gachaUI.wheelKey = key
		local entries = gachaConfigs[key][2]
		wheelTitle.Text = (key == "coin") and T("gachaWheelCoinTitle") or T("gachaWheelGemTitle")
		for index = 1, 8 do
			local entry = entries[index]
			local slot = wheelSlots[index]
			if entry then
				local desc = (LANG == "ko") and entry.DescKo or entry.DescEn
				slot.Text = entry.Icon .. "\n" .. string.sub(desc, 1, 11)
				slot.BackgroundColor3 = SHOP_RARITY_COLORS[entry.Rarity] or SHOP_RARITY_COLORS.common
				slot.TextColor3 = Color3.fromRGB(16, 20, 30)
			else
				slot.Text = "?"
			end
			local row = prizeRows[index]
			if entry then
				local color = SHOP_RARITY_COLORS[entry.Rarity] or COLOR_GOLD
				row.Icon.Text = entry.Icon
				row.Name.Text = (LANG == "ko") and entry.DescKo or entry.DescEn
				row.Rarity.Text = rarityText(entry.Rarity)
				row.Rarity.TextColor3 = color
				row.Odds.Text = tostring(entry.Weight) .. "%"
				row.Stroke.Color = color
			end
		end
		paintWheelTabs()
		gachaUI.Refresh()
	end

	gachaUI.Refresh = function()
		local cash = tonumber(player:GetAttribute("Cash") or 0) or 0
		local gems = tonumber(player:GetAttribute("Gems") or 0) or 0
		local coinCost = 300
		local gemCost = 15
		local coinConfig = gachaConfigs.coin[1]
		local gemConfig = gachaConfigs.gem[1]
		if coinConfig then coinCost = tonumber(coinConfig:GetAttribute("Cost")) or coinCost end
		if gemConfig then gemCost = tonumber(gemConfig:GetAttribute("Cost")) or gemCost end
		if cash >= coinCost then
			spinCoinButton.Text = T("gachaSpin", formatNumber(coinCost) .. " " .. T("coinUnit"))
			spinCoinButton.BackgroundColor3 = Color3.fromRGB(255, 205, 70)
			spinCoinButton.TextColor3 = Color3.fromRGB(36, 24, 0)
		else
			spinCoinButton.Text = T("gachaSpinShort", formatNumber(coinCost) .. " " .. T("coinUnit"))
			spinCoinButton.BackgroundColor3 = Color3.fromRGB(96, 76, 42)
			spinCoinButton.TextColor3 = Color3.fromRGB(255, 226, 160)
		end
		if gems >= gemCost then
			spinGemButton.Text = T("gachaSpin", gemCost .. "💎")
			spinGemButton.BackgroundColor3 = Color3.fromRGB(120, 235, 255)
			spinGemButton.TextColor3 = Color3.fromRGB(4, 22, 28)
		else
			spinGemButton.Text = T("gachaSpinShort", gemCost .. "💎")
			spinGemButton.BackgroundColor3 = Color3.fromRGB(56, 66, 84)
			spinGemButton.TextColor3 = Color3.fromRGB(210, 225, 238)
		end
	end

	-- 🎰 스핀! — 서버에 뽑기 요청 → 서버가 당첨 슬롯(slotIndex)을 알려주면 정확한 각도에 멈춤
	gachaUI.Spin = function(key)
		if not isShopOpen then return end
		if not isSafeZone() then
			showToast(T("shopSafeOnly"), "warn")
			return
		end
		if gachaUI.spinning then return end
		gachaUI.spinning = true
		if gachaUI.wheelKey ~= key then
			gachaUI.BuildWheel(key)
		end
		showToast(T("gachaSpinning"), "info")
		ShopRemote:FireServer("gacha", key)
	end

	spinCoinButton.Activated:Connect(function()
		gachaUI.Spin("coin")
	end)
	spinGemButton.Activated:Connect(function()
		gachaUI.Spin("gem")
	end)
	wheelTabCoin.Activated:Connect(function()
		gachaUI.BuildWheel("coin")
	end)
	wheelTabGem.Activated:Connect(function()
		gachaUI.BuildWheel("gem")
	end)

	gachaUI.ShowResult = function(gachaKey, rarity, icon, rewardKo, rewardEn, slotIndex)
		gachaUI.spinning = false
		if (gachaKey == "coin" or gachaKey == "gem") and gachaUI.wheelKey ~= gachaKey then
			gachaUI.BuildWheel(gachaKey)
		end
		local idx = math.clamp(math.floor(tonumber(slotIndex) or 1), 1, 8)
		local desired = (360 - ((idx - 1) * 45) % 360) % 360
		local base = gachaUI.spinBase or 0
		local delta = (desired - (base % 360)) % 360
		local target = base + 360 * 4 + delta
		gachaUI.spinBase = target
		wheelFrame:SetAttribute("LastSlot", idx)
		wheelFrame:SetAttribute("LastTargetRotation", target)
		local spinTween = TweenService:Create(wheelFrame, TweenInfo.new(3.0, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Rotation = target })
		if spinTween then
			spinTween:Play()
		end
		local color = SHOP_RARITY_COLORS[rarity] or COLOR_GOLD
		popupRarity.Text = rarityText(rarity)
		popupRarity.TextColor3 = color
		popupStroke.Color = color
		popupIcon.Text = icon or "🎁"
		popupReward.Text = (LANG == "ko") and tostring(rewardKo or "") or tostring(rewardEn or rewardKo or "")
		popup.Visible = true
	end

	gachaUI.BuildWheel("coin")
	baseUI.showGachaResult = gachaUI.ShowResult
	baseUI.gacha = gachaUI
end

-- ══════════════════════════════════════════════════════════════════════
-- 🏰 2-3. [2차] 내 기지 관리 창 — 업그레이드(Lv1~3) · 금고 예치/출금/이자 · 방어 시설
--   · 기지 안 단말기(E) 또는 HUD 🏰 내 기지 버튼(G)으로 열기
--   · 서버 Attribute(BaseSlot·BaseLevel·VaultCoins·VaultYield·VaultCap·VaultHP·Def_*)를 읽어 표시
--   · ※ Luau local 변수 200개 제한을 피하도록 부품·창 핸들은 전부 baseUI 테이블 하나에 담아요!
-- ══════════════════════════════════════════════════════════════════════
do
	local baseWindow = Instance.new("Frame")
	baseWindow.Name = "BaseWindow"
	baseWindow.AnchorPoint = Vector2.new(0.5, 0.5)
	baseWindow.Position = UDim2.new(0.5, 0, 0.5, 0)
	baseWindow.Size = UDim2.new(0.80, 0, 0.80, 0)
	baseWindow.BackgroundColor3 = COLOR_PANEL
	baseWindow.BackgroundTransparency = 0.02
	baseWindow.BorderSizePixel = 0
	baseWindow.Visible = false
	baseWindow.Active = true
	baseWindow.ZIndex = 20
	baseWindow.Parent = gui
	addCorner(baseWindow, UDim.new(0, 24))
	addStroke(baseWindow, Color3.fromRGB(120, 235, 255), 2, 0.35)
	local baseSizeConstraint = Instance.new("UISizeConstraint")
	baseSizeConstraint.MaxSize = Vector2.new(960, 680)
	baseSizeConstraint.Parent = baseWindow
	baseUI.Window = baseWindow

	-- 🏰 [v8] 상단 헤더 — 어두운 그라데이션 + 큰 제목
	local baseHeader = Instance.new("Frame")
	baseHeader.Name = "BaseHeader"
	baseHeader.Size = UDim2.new(1, 0, 0, 86)
	baseHeader.BackgroundColor3 = Color3.fromRGB(18, 40, 56)
	baseHeader.BorderSizePixel = 0
	baseHeader.ZIndex = 21
	baseHeader.Parent = baseWindow
	addCorner(baseHeader, UDim.new(0, 24))
	local baseHeaderGradient = Instance.new("UIGradient")
	baseHeaderGradient.Name = "HeaderGradient"
	baseHeaderGradient.Rotation = 90
	baseHeaderGradient.Color = ColorSequence.new(Color3.fromRGB(10, 62, 82), Color3.fromRGB(10, 14, 26))
	baseHeaderGradient.Parent = baseHeader

	local baseTitle = makeTextLabel(baseWindow, T("baseTitle"), 26, Color3.fromRGB(150, 240, 255))
	baseTitle.Name = "BaseTitle"
	baseTitle.Position = UDim2.fromOffset(24, 10)
	baseTitle.Size = UDim2.fromOffset(420, 36)
	baseTitle.TextXAlignment = Enum.TextXAlignment.Left
	baseTitle.ZIndex = 22

	local baseCash = makeTextLabel(baseWindow, T("shopCash", "0", "0"), 17, COLOR_GOLD)
	baseCash.Name = "BaseCash"
	baseCash.AnchorPoint = Vector2.new(1, 0)
	baseCash.Position = UDim2.new(1, -76, 0, 50)
	baseCash.Size = UDim2.fromOffset(310, 28)
	baseCash.TextXAlignment = Enum.TextXAlignment.Right
	baseCash.ZIndex = 22
	baseUI.Cash = baseCash

	-- 상단 닫기 버튼 (× — Gotham 폰트에 확실히 있는 문자 · ZIndex 25 로 탭·토스트보다 위)
	local baseCloseButton = Instance.new("TextButton")
	baseCloseButton.Name = "BaseCloseButton"
	baseCloseButton.AnchorPoint = Vector2.new(1, 0)
	baseCloseButton.Position = UDim2.new(1, -14, 0, 12)
	baseCloseButton.Size = UDim2.fromOffset(44, 44)
	baseCloseButton.BackgroundColor3 = Color3.fromRGB(190, 48, 60)
	baseCloseButton.BackgroundTransparency = 0
	baseCloseButton.BorderSizePixel = 0
	baseCloseButton.Font = Enum.Font.GothamBold
	baseCloseButton.TextSize = 26
	baseCloseButton.TextColor3 = COLOR_TEXT
	baseCloseButton.Text = "×"
	baseCloseButton.ZIndex = 25
	baseCloseButton.Parent = baseWindow
	addCorner(baseCloseButton, UDim.new(1, 0))
	addStroke(baseCloseButton, Color3.fromRGB(255, 160, 170), 1.5, 0.4)

	local baseScroll = Instance.new("ScrollingFrame")
	baseScroll.Name = "BaseScroll"
	baseScroll.Position = UDim2.fromOffset(18, 98)
	baseScroll.Size = UDim2.new(1, -36, 1, -110)
	baseScroll.BackgroundTransparency = 1
	baseScroll.BorderSizePixel = 0
	baseScroll.ScrollingEnabled = true
	baseScroll.ScrollBarThickness = 4
	baseScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	baseScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	baseScroll.Parent = baseWindow

	local baseLayout = Instance.new("UIListLayout")
	baseLayout.Name = "BaseLayout"
	baseLayout.FillDirection = Enum.FillDirection.Vertical
	baseLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	baseLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	baseLayout.Padding = UDim.new(0, 10)
	baseLayout.SortOrder = Enum.SortOrder.LayoutOrder
	baseLayout.Parent = baseScroll

	local baseScrollPadding = Instance.new("UIPadding")
	baseScrollPadding.Name = "BaseScrollPadding"
	baseScrollPadding.PaddingTop = UDim.new(0, 4)
	baseScrollPadding.PaddingBottom = UDim.new(0, 18)
	baseScrollPadding.Parent = baseScroll

	local baseOrder = 0
	local function addBaseCard(name, height)
		baseOrder = baseOrder + 1
		local card = Instance.new("Frame")
		card.Name = name
		card.LayoutOrder = baseOrder
		card.Size = UDim2.new(1, 0, 0, height)
		card.BackgroundColor3 = Color3.fromRGB(24, 29, 46)
		card.BackgroundTransparency = 0.05
		card.BorderSizePixel = 0
		card.Parent = baseScroll
		addCorner(card, UDim.new(0, 14))
		addStroke(card, Color3.fromRGB(255, 255, 255), 1, 0.85)
		return card
	end

	-- ① 기지 정보 카드
	local baseInfoCard = addBaseCard("BaseInfoCard", 134)
	local baseInfoTitle = makeTextLabel(baseInfoCard, "", 20, COLOR_TEXT)
	baseInfoTitle.Name = "BaseInfoTitle"
	baseInfoTitle.Position = UDim2.fromOffset(16, 10)
	baseInfoTitle.Size = UDim2.new(1, -32, 0, 28)
	baseInfoTitle.TextXAlignment = Enum.TextXAlignment.Left
	local baseInfoVault = makeTextLabel(baseInfoCard, "", 15, COLOR_GOLD, Enum.Font.Gotham)
	baseInfoVault.Name = "BaseInfoVault"
	baseInfoVault.Position = UDim2.fromOffset(16, 42)
	baseInfoVault.Size = UDim2.new(1, -32, 0, 22)
	baseInfoVault.TextXAlignment = Enum.TextXAlignment.Left
	local baseInfoStats = makeTextLabel(baseInfoCard, "", 14.5, Color3.fromRGB(190, 200, 222), Enum.Font.Gotham)
	baseInfoStats.Name = "BaseInfoStats"
	baseInfoStats.Position = UDim2.fromOffset(16, 68)
	baseInfoStats.Size = UDim2.new(1, -32, 0, 56)
	baseInfoStats.TextXAlignment = Enum.TextXAlignment.Left
	baseInfoStats.TextYAlignment = Enum.TextYAlignment.Top
	baseInfoStats.TextWrapped = true
	baseUI.InfoTitle = baseInfoTitle
	baseUI.InfoVault = baseInfoVault
	baseUI.InfoStats = baseInfoStats

	-- ② 기지 업그레이드 카드
	local baseUpgradeCard = addBaseCard("BaseUpgradeCard", 196)
	local baseUpgradeHeader = makeTextLabel(baseUpgradeCard, T("baseUpgradeHeader"), 18, COLOR_GOLD)
	baseUpgradeHeader.Name = "BaseUpgradeHeader"
	baseUpgradeHeader.Position = UDim2.fromOffset(16, 10)
	baseUpgradeHeader.Size = UDim2.new(1, -32, 0, 26)
	baseUpgradeHeader.TextXAlignment = Enum.TextXAlignment.Left
	local baseUpgradeDesc = makeTextLabel(baseUpgradeCard, "", 15, Color3.fromRGB(215, 222, 240), Enum.Font.Gotham)
	baseUpgradeDesc.Name = "BaseUpgradeDesc"
	baseUpgradeDesc.Position = UDim2.fromOffset(16, 40)
	baseUpgradeDesc.Size = UDim2.new(1, -32, 0, 48)
	baseUpgradeDesc.TextXAlignment = Enum.TextXAlignment.Left
	baseUpgradeDesc.TextYAlignment = Enum.TextYAlignment.Top
	baseUpgradeDesc.TextWrapped = true
	baseUI.UpgradeDesc = baseUpgradeDesc

	local upgradeCoinButton = Instance.new("TextButton")
	upgradeCoinButton.Name = "UpgradeCoinButton"
	upgradeCoinButton.Position = UDim2.new(0, 14, 0, 126)
	upgradeCoinButton.Size = UDim2.new(0.5, -22, 0, 54)
	upgradeCoinButton.BorderSizePixel = 0
	upgradeCoinButton.Font = Enum.Font.GothamBold
	upgradeCoinButton.TextSize = 16
	upgradeCoinButton.TextColor3 = Color3.fromRGB(6, 16, 31)
	upgradeCoinButton.Text = ""
	upgradeCoinButton.Parent = baseUpgradeCard
	addCorner(upgradeCoinButton, UDim.new(0, 12))
	baseUI.UpgradeCoinButton = upgradeCoinButton

	local upgradeGemButton = Instance.new("TextButton")
	upgradeGemButton.Name = "UpgradeGemButton"
	upgradeGemButton.Position = UDim2.new(0.5, 8, 0, 126)
	upgradeGemButton.Size = UDim2.new(0.5, -22, 0, 54)
	upgradeGemButton.BorderSizePixel = 0
	upgradeGemButton.Font = Enum.Font.GothamBold
	upgradeGemButton.TextSize = 16
	upgradeGemButton.TextColor3 = Color3.fromRGB(4, 22, 28)
	upgradeGemButton.Text = ""
	upgradeGemButton.Parent = baseUpgradeCard
	addCorner(upgradeGemButton, UDim.new(0, 12))
	baseUI.UpgradeGemButton = upgradeGemButton

	-- ③ 금고 카드 (예치 · 출금)
	local vaultCard = addBaseCard("VaultCard", 182)
	local vaultHeader = makeTextLabel(vaultCard, T("vaultHeader"), 18, COLOR_GOLD)
	vaultHeader.Name = "VaultHeader"
	vaultHeader.Position = UDim2.fromOffset(16, 10)
	vaultHeader.Size = UDim2.new(1, -32, 0, 26)
	vaultHeader.TextXAlignment = Enum.TextXAlignment.Left
	local vaultInfoLabel = makeTextLabel(vaultCard, "", 15, Color3.fromRGB(215, 222, 240), Enum.Font.Gotham)
	vaultInfoLabel.Name = "VaultInfoLabel"
	vaultInfoLabel.Position = UDim2.fromOffset(16, 40)
	vaultInfoLabel.Size = UDim2.new(1, -32, 0, 24)
	vaultInfoLabel.TextXAlignment = Enum.TextXAlignment.Left
	baseUI.VaultInfoLabel = vaultInfoLabel

	local function makeVaultButton(name, text, xScale, xOffset, widthScale, widthOffset)
		local button = Instance.new("TextButton")
		button.Name = name
		button.Position = UDim2.new(xScale, xOffset, 0, 110)
		button.Size = UDim2.new(widthScale, widthOffset, 0, 54)
		button.BorderSizePixel = 0
		button.Font = Enum.Font.GothamBold
		button.TextSize = 16
		button.TextColor3 = COLOR_TEXT
		button.Text = text
		button.Parent = vaultCard
		addCorner(button, UDim.new(0, 12))
		return button
	end
	local deposit100Button = makeVaultButton("Deposit100Button", T("vaultDeposit100"), 0, 12, 0.333, -12)
	deposit100Button.BackgroundColor3 = Color3.fromRGB(70, 130, 90)
	local depositMaxButton = makeVaultButton("DepositMaxButton", T("vaultDepositMax"), 0.333, 2, 0.333, -12)
	depositMaxButton.BackgroundColor3 = Color3.fromRGB(50, 110, 140)
	local withdrawButton = makeVaultButton("WithdrawButton", T("vaultWithdraw"), 0.666, -8, 0.334, -12)
	withdrawButton.BackgroundColor3 = Color3.fromRGB(140, 110, 50)
	baseUI.Deposit100Button = deposit100Button
	baseUI.DepositMaxButton = depositMaxButton
	baseUI.WithdrawButton = withdrawButton

	-- ④ 방어 시설 카드들 (서버 DZ_BaseConfig 의 def_* 설정으로 생성)
	local defenseRefs = {}
	local defenseOrder = {}
	if baseUI.Config then
		defenseOrder = splitList(baseUI.Config:GetAttribute("DefenseOrder"))
	end
	local defenseHeader = makeTextLabel(baseScroll, T("defHeader"), 18, COLOR_GOLD)
	defenseHeader.Name = "DefenseHeader"
	defenseHeader.Size = UDim2.new(1, -8, 0, 26)
	defenseHeader.TextXAlignment = Enum.TextXAlignment.Left
	baseOrder = baseOrder + 1
	defenseHeader.LayoutOrder = baseOrder
	defenseHeader.Parent = baseScroll

	for index, key in ipairs(defenseOrder) do
		local config = baseUI.Config:FindFirstChild("def_" .. key)
		if config then
			local card = addBaseCard("DefenseCard_" .. key, 134)
			local icon = makeTextLabel(card, tostring(config:GetAttribute("Icon") or "🛡"), 32, COLOR_TEXT)
			icon.Name = "IconLabel"
			icon.Position = UDim2.fromOffset(12, 12)
			icon.Size = UDim2.fromOffset(44, 44)
			local nameLabel = makeTextLabel(card, cfgText(config, "Name"), 18, COLOR_TEXT)
			nameLabel.Name = "NameLabel"
			nameLabel.Position = UDim2.fromOffset(64, 12)
			nameLabel.Size = UDim2.new(1, -236, 0, 24)
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
			local levelLabel = makeTextLabel(card, "", 14, COLOR_GOLD)
			levelLabel.Name = "LevelLabel"
			levelLabel.Position = UDim2.fromOffset(64, 40)
			levelLabel.Size = UDim2.new(1, -236, 0, 18)
			levelLabel.TextXAlignment = Enum.TextXAlignment.Left
			local effectLabel = makeTextLabel(card, cfgText(config, "Desc"), 13.5, Color3.fromRGB(186, 196, 220), Enum.Font.Gotham)
			effectLabel.Name = "EffectLabel"
			effectLabel.Position = UDim2.fromOffset(12, 64)
			effectLabel.Size = UDim2.new(1, -196, 0, 60)
			effectLabel.TextXAlignment = Enum.TextXAlignment.Left
			effectLabel.TextYAlignment = Enum.TextYAlignment.Top
			effectLabel.TextWrapped = true
			local buyButton = Instance.new("TextButton")
			buyButton.Name = "BuyButton"
			buyButton.AnchorPoint = Vector2.new(1, 0.5)
			buyButton.Position = UDim2.new(1, -14, 0.5, 10)
			buyButton.Size = UDim2.fromOffset(170, 52)
			buyButton.BorderSizePixel = 0
			buyButton.Font = Enum.Font.GothamBold
			buyButton.TextSize = 15
			buyButton.TextColor3 = Color3.fromRGB(6, 16, 31)
			buyButton.Text = ""
			buyButton.Parent = card
			addCorner(buyButton, UDim.new(0, 12))
			defenseRefs[key] = {
				Config = config,   -- 🌐 [v11]
				Key = key,
				Card = card,
				NameLabel = nameLabel,
				LevelLabel = levelLabel,
				EffectLabel = effectLabel,
				BuyButton = buyButton,
				Max = tonumber(config:GetAttribute("Max")) or 1,
				Currency = tostring(config:GetAttribute("Currency") or "coin"),
				Prices = parseNumberList(config:GetAttribute("Prices")),
				DisplayName = cfgText(config, "Name"),
			}
			buyButton.Activated:Connect(function()
				if not isBaseOpen then return end
				baseUI.Remote:FireServer("defense", key)
			end)
		end
	end
	baseUI.DefenseRefs = defenseRefs

	-- 기지 관리 창 내용 갱신 (서버 Attribute 읽기)
	baseUI.Refresh = function()
		local cash = player:GetAttribute("Cash") or 0
		local gems = player:GetAttribute("Gems") or 0
		local slot = tonumber(player:GetAttribute("BaseSlot") or 0) or 0
		local level = math.clamp(tonumber(player:GetAttribute("BaseLevel") or 1) or 1, 1, 3)
		local vault = tonumber(player:GetAttribute("VaultCoins") or 0) or 0
		local yield = tonumber(player:GetAttribute("VaultYield") or 0) or 0
		local cap = tonumber(player:GetAttribute("VaultCap") or 1000) or 1000
		local vaultHP = tonumber(player:GetAttribute("VaultHP") or 0) or 0
		local vaultMaxHP = tonumber(player:GetAttribute("VaultMaxHP") or 0) or 0
		local raided = tonumber(player:GetAttribute("BaseRaided") or 0) or 0
		local shieldRemain = tonumber(player:GetAttribute("RaidShieldRemain") or 0) or 0

		baseUI.Cash.Text = T("shopCash", formatNumber(cash), formatNumber(gems))

		local lvConfig = baseUI.Config and baseUI.Config:FindFirstChild("level_" .. tostring(level))
		local lvName = lvConfig and cfgText(lvConfig, "Name") or ""
		local ratePercent = lvConfig and math.floor((tonumber(lvConfig:GetAttribute("InterestRate")) or 0) * 100 + 0.5) or 0
		baseUI.InfoTitle.Text = T("baseInfoLv", slot, level, lvName)
		baseUI.InfoVault.Text = T("baseInfoVault", formatNumber(vault), formatNumber(cap), formatNumber(yield))
		local statsText = T("baseInfoStats", vaultHP, vaultMaxHP, ratePercent, raided)
		if shieldRemain > 0 then
			statsText = statsText .. "\n" .. T("baseShieldActive", formatTimeText(shieldRemain))
		end
		baseUI.InfoStats.Text = statsText

		local nextLvConfig = baseUI.Config and baseUI.Config:FindFirstChild("level_" .. tostring(level + 1))
		if nextLvConfig then
			local nextName = cfgText(nextLvConfig, "Name")
			local nextCap = tonumber(nextLvConfig:GetAttribute("VaultCap")) or 0
			local nextHP = tonumber(nextLvConfig:GetAttribute("VaultMaxHP")) or 0
			local nextRate = math.floor((tonumber(nextLvConfig:GetAttribute("InterestRate")) or 0) * 100 + 0.5)
			local costCoin = tonumber(lvConfig and lvConfig:GetAttribute("UpgradeCoin")) or 0
			local costGem = tonumber(lvConfig and lvConfig:GetAttribute("UpgradeGem")) or 0
			baseUI.UpgradeDesc.Text = T("baseUpgradeNext", level + 1, nextName, formatNumber(nextCap), nextHP, nextRate)
			baseUI.UpgradeCoinButton.Active = true
			if cash >= costCoin then
				baseUI.UpgradeCoinButton.Text = T("baseUpgradeCoinBtn", formatNumber(costCoin))
				baseUI.UpgradeCoinButton.BackgroundColor3 = Color3.fromRGB(90, 180, 255)
				baseUI.UpgradeCoinButton.TextColor3 = Color3.fromRGB(6, 16, 31)
			else
				baseUI.UpgradeCoinButton.Text = T("baseUpgradeCoinShort", formatNumber(costCoin))
				baseUI.UpgradeCoinButton.BackgroundColor3 = Color3.fromRGB(82, 54, 64)
				baseUI.UpgradeCoinButton.TextColor3 = Color3.fromRGB(255, 200, 200)
			end
			if gems >= costGem then
				baseUI.UpgradeGemButton.Text = T("baseUpgradeGemBtn", costGem)
				baseUI.UpgradeGemButton.BackgroundColor3 = Color3.fromRGB(120, 235, 255)
				baseUI.UpgradeGemButton.TextColor3 = Color3.fromRGB(4, 22, 28)
			else
				baseUI.UpgradeGemButton.Text = T("baseUpgradeGemShort", costGem)
				baseUI.UpgradeGemButton.BackgroundColor3 = Color3.fromRGB(56, 66, 84)
				baseUI.UpgradeGemButton.TextColor3 = Color3.fromRGB(210, 225, 238)
			end
		else
			baseUI.UpgradeDesc.Text = T("baseUpgradeMax")
			baseUI.UpgradeCoinButton.Text = T("baseUpgradeMaxBtn")
			baseUI.UpgradeCoinButton.Active = false
			baseUI.UpgradeCoinButton.BackgroundColor3 = Color3.fromRGB(46, 92, 70)
			baseUI.UpgradeCoinButton.TextColor3 = Color3.fromRGB(170, 255, 210)
			baseUI.UpgradeGemButton.Text = T("baseUpgradeMaxBtn")
			baseUI.UpgradeGemButton.Active = false
			baseUI.UpgradeGemButton.BackgroundColor3 = Color3.fromRGB(46, 92, 70)
			baseUI.UpgradeGemButton.TextColor3 = Color3.fromRGB(170, 255, 210)
		end

		baseUI.VaultInfoLabel.Text = T("vaultInfo", formatNumber(vault), formatNumber(yield), formatNumber(cap))
		baseUI.Deposit100Button.Active = (cash >= 100 and vault < cap)
		baseUI.DepositMaxButton.Active = (cash > 0 and vault < cap)
		baseUI.WithdrawButton.Active = ((vault + yield) > 0)
		baseUI.Deposit100Button.BackgroundColor3 = baseUI.Deposit100Button.Active and Color3.fromRGB(70, 130, 90) or Color3.fromRGB(52, 58, 74)
		baseUI.DepositMaxButton.BackgroundColor3 = baseUI.DepositMaxButton.Active and Color3.fromRGB(50, 110, 140) or Color3.fromRGB(52, 58, 74)
		baseUI.WithdrawButton.BackgroundColor3 = baseUI.WithdrawButton.Active and Color3.fromRGB(140, 110, 50) or Color3.fromRGB(52, 58, 74)

		for key, refs in pairs(baseUI.DefenseRefs) do
			local count = tonumber(player:GetAttribute("Def_" .. key) or 0) or 0
			local price = refs.Prices[count + 1] or 0
			refs.LevelLabel.Text = T("defLevel", count, refs.Max)
			if count >= refs.Max then
				refs.BuyButton.Text = T("defMax")
				refs.BuyButton.Active = false
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(46, 92, 70)
				refs.BuyButton.TextColor3 = Color3.fromRGB(170, 255, 210)
			elseif refs.Currency == "gem" then
				refs.BuyButton.Active = true
				if gems >= price then
					refs.BuyButton.Text = T("defBuyGem", price)
					refs.BuyButton.BackgroundColor3 = Color3.fromRGB(120, 235, 255)
					refs.BuyButton.TextColor3 = Color3.fromRGB(4, 22, 28)
				else
					refs.BuyButton.Text = T("defBuyGemShort", price)
					refs.BuyButton.BackgroundColor3 = Color3.fromRGB(56, 66, 84)
					refs.BuyButton.TextColor3 = Color3.fromRGB(210, 225, 238)
				end
			else
				refs.BuyButton.Active = true
				if cash >= price then
					refs.BuyButton.Text = T("defBuyCoin", formatNumber(price))
					refs.BuyButton.BackgroundColor3 = Color3.fromRGB(90, 180, 255)
					refs.BuyButton.TextColor3 = Color3.fromRGB(6, 16, 31)
				else
					refs.BuyButton.Text = T("defBuyCoinShort", formatNumber(price))
					refs.BuyButton.BackgroundColor3 = Color3.fromRGB(82, 54, 64)
					refs.BuyButton.TextColor3 = Color3.fromRGB(255, 200, 200)
				end
			end
		end
	end

	-- 🏰 내 기지 관리 창 열기/닫기 (기지 안 단말기 E · HUD 🏰 내 기지 버튼 · G 키)
	baseUI.Open = function()
		local slot = tonumber(player:GetAttribute("BaseSlot") or 0) or 0
		local inSlot = tonumber(player:GetAttribute("BaseInSlot") or 0) or 0
		if slot <= 0 then
			showToast(T("baseNoSlot"), "warn")
			return
		end
		if inSlot ~= slot then
			if isSafeZone() and slot > 0 then
				showToast(T("baseMoveHint"), "info")
			else
				showToast(T("baseNotInBase"), "warn")
			end
			return
		end
		if isShopOpen then closeShop() end
		if isExchangeOpen then closeExchange() end
		isBaseOpen = true
		baseUI.Window.Visible = true
		baseUI.Refresh()
		baseUI.refreshToast()
	end

	baseUI.Close = function()
		isBaseOpen = false
		baseUI.Window.Visible = false
		baseUI.refreshToast()
	end

	baseCloseButton.Activated:Connect(function()
		baseUI.Close()
	end)
	upgradeCoinButton.Activated:Connect(function()
		if not isBaseOpen then return end
		baseUI.Remote:FireServer("upgradeCoin")
	end)
	upgradeGemButton.Activated:Connect(function()
		if not isBaseOpen then return end
		baseUI.Remote:FireServer("upgradeGem")
	end)
	deposit100Button.Activated:Connect(function()
		if not isBaseOpen then return end
		baseUI.Remote:FireServer("deposit", "100")
	end)
	depositMaxButton.Activated:Connect(function()
		if not isBaseOpen then return end
		baseUI.Remote:FireServer("deposit", "max")
	end)
	withdrawButton.Activated:Connect(function()
		if not isBaseOpen then return end
		baseUI.Remote:FireServer("withdraw")
	end)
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
	-- 🏰 [2차] 기지 안이면 구역 표시를 바꿔 줌 (내 기지 / 적 기지 침입)
	local inBase = tonumber(player:GetAttribute("BaseInSlot") or 0) or 0
	local mySlot = tonumber(player:GetAttribute("BaseSlot") or 0) or 0
	local inOwnBase = inBase > 0 and inBase == mySlot
	local inEnemyBase = inBase > 0 and inBase ~= mySlot

	local zoneText = T("zoneOutside")
	local zoneColor = COLOR_OUTSIDE
	if zone == "safe" then
		zoneText = T("zoneSafe")
		zoneColor = COLOR_SAFE
	elseif zone == "danger" then
		if inOwnBase then
			zoneText = T("zoneBaseOwn")
			zoneColor = Color3.fromRGB(120, 235, 255)
		elseif inEnemyBase then
			zoneText = T("zoneBaseRaid")
			zoneColor = COLOR_DANGER
		else
			zoneText = T("zoneDanger")
			zoneColor = COLOR_DANGER
		end
	end

	zoneLabel.Text = zoneText
	zoneDot.BackgroundColor3 = zoneColor
	zonePillStroke.Color = zoneColor
	if baseUI.RefreshTeleportButton then baseUI.RefreshTeleportButton() end

	if zone == "danger" then
		TweenService:Create(vignetteStroke, TweenInfo.new(0.3), { Transparency = 0.35 }):Play()
	else
		TweenService:Create(vignetteStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	end

	if showChangeBanner and lastZone and lastZone ~= zone then
		if zone == "danger" then
			if inOwnBase then
				showBanner(T("bannerBaseOwn"), Color3.fromRGB(120, 235, 255))
			elseif inEnemyBase then
				showBanner(T("bannerBaseRaid"), COLOR_DANGER)
			else
				showBanner(T("bannerDanger"), COLOR_DANGER)
			end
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
	if gemValue then
		gemValue.Text = "💎 " .. formatNumber(player:GetAttribute("Gems") or 0)
	end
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

-- 상점 UI 갱신 (2·3단계 + [1차] 무기·스킨·부스터·보석 충전)

local function refreshUpgradesUI()
	local cash = player:GetAttribute("Cash") or 0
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

-- 🔫 [1차] 무기 행 갱신 — 미보유: 구매 버튼 / 보유: 장착 / 장착 중: ✅
local function refreshWeaponsUI()
	local cash = player:GetAttribute("Cash") or 0
	local gems = player:GetAttribute("Gems") or 0
	local equipped = tostring(player:GetAttribute("EquippedWeapon") or "sword")
	if swordRow then
		local swordLevel = player:GetAttribute("SwordLevel") or 1
		swordRow.LevelLabel.Text = T("levelFmt", swordLevel, 4) .. " · " .. T("kindMelee")
		swordRow.EffectLabel.Text = T("weaponStats", player:GetAttribute("AttackDamage") or 22, formatCooldownText(player:GetAttribute("AttackCooldown") or 0.6), player:GetAttribute("AttackRange") or 9)
		if equipped == "sword" then
			swordRow.BuyButton.Text = T("equippedBtn")
			swordRow.BuyButton.Active = false
			swordRow.BuyButton.BackgroundColor3 = Color3.fromRGB(46, 92, 70)
			swordRow.BuyButton.TextColor3 = Color3.fromRGB(170, 255, 210)
		else
			swordRow.BuyButton.Text = T("equipBtn")
			swordRow.BuyButton.Active = true
			swordRow.BuyButton.BackgroundColor3 = Color3.fromRGB(90, 180, 255)
			swordRow.BuyButton.TextColor3 = Color3.fromRGB(6, 16, 31)
		end
	end
	for key, refs in pairs(weaponRefs) do
		local owned = player:GetAttribute("Own_" .. key) == true
		if owned then
			if equipped == key then
				refs.BuyButton.Text = T("equippedBtn")
				refs.BuyButton.Active = false
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(46, 92, 70)
				refs.BuyButton.TextColor3 = Color3.fromRGB(170, 255, 210)
			else
				refs.BuyButton.Text = T("equipBtn")
				refs.BuyButton.Active = true
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(90, 180, 255)
				refs.BuyButton.TextColor3 = Color3.fromRGB(6, 16, 31)
			end
		elseif refs.Currency == "gem" then
			refs.BuyButton.Active = true
			if gems >= refs.Price then
				refs.BuyButton.Text = T("buyGemPrice", refs.Price)
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(120, 235, 255)
				refs.BuyButton.TextColor3 = Color3.fromRGB(4, 22, 28)
			else
				refs.BuyButton.Text = T("notEnoughGemBtn", refs.Price)
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(56, 66, 84)
				refs.BuyButton.TextColor3 = Color3.fromRGB(210, 225, 238)
			end
		else
			refs.BuyButton.Active = true
			if cash >= refs.Price then
				refs.BuyButton.Text = T("buyCoinPrice", formatNumber(refs.Price))
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(90, 180, 255)
				refs.BuyButton.TextColor3 = Color3.fromRGB(6, 16, 31)
			else
				refs.BuyButton.Text = T("notEnoughBtn", formatNumber(refs.Price))
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(82, 54, 64)
				refs.BuyButton.TextColor3 = Color3.fromRGB(255, 200, 200)
			end
		end
	end
end

-- 🎨 [1차] 스킨 행 갱신
local function refreshSkinsUI()
	local gems = player:GetAttribute("Gems") or 0
	local activeSkin = tostring(player:GetAttribute("ActiveSkin") or "")
	for key, refs in pairs(skinRefs) do
		local owned = player:GetAttribute("Skin_" .. key) == true
		if activeSkin == key then
			refs.BuyButton.Text = T("skinActiveBtn")
			refs.BuyButton.Active = false
			refs.BuyButton.BackgroundColor3 = Color3.fromRGB(46, 92, 70)
			refs.BuyButton.TextColor3 = Color3.fromRGB(170, 255, 210)
		elseif owned then
			refs.BuyButton.Text = T("skinApplyBtn")
			refs.BuyButton.Active = true
			refs.BuyButton.BackgroundColor3 = Color3.fromRGB(160, 110, 255)
			refs.BuyButton.TextColor3 = Color3.fromRGB(14, 6, 30)
		elseif gems >= refs.Price then
			refs.BuyButton.Text = T("buyGemPrice", refs.Price)
			refs.BuyButton.Active = true
			refs.BuyButton.BackgroundColor3 = Color3.fromRGB(120, 235, 255)
			refs.BuyButton.TextColor3 = Color3.fromRGB(4, 22, 28)
		else
			refs.BuyButton.Text = T("notEnoughGemBtn", refs.Price)
			refs.BuyButton.Active = true
			refs.BuyButton.BackgroundColor3 = Color3.fromRGB(56, 66, 84)
			refs.BuyButton.TextColor3 = Color3.fromRGB(210, 225, 238)
		end
	end
end

-- 💰 [1차] 부스터 행 갱신 (남은 시간 표시)
local function refreshBoostersUI()
	local gems = player:GetAttribute("Gems") or 0
	for key, refs in pairs(boosterRefs) do
		local remain = tonumber(player:GetAttribute(refs.RemainAttribute) or 0) or 0
		if remain > 0 then
			refs.LevelLabel.Text = T("boosterRemain", formatTimeText(remain))
			refs.LevelLabel.TextColor3 = COLOR_GOOD
		else
			refs.LevelLabel.Text = T("boosterTag") .. " · " .. refs.Price .. "💎"
			refs.LevelLabel.TextColor3 = COLOR_GOLD
		end
		refs.BuyButton.Active = true
		if remain > 0 then
			refs.BuyButton.Text = T("boosterActiveBtn", refs.Price)
			if gems >= refs.Price then
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(255, 205, 70)
				refs.BuyButton.TextColor3 = Color3.fromRGB(40, 24, 0)
			else
				refs.BuyButton.BackgroundColor3 = Color3.fromRGB(96, 76, 42)
				refs.BuyButton.TextColor3 = Color3.fromRGB(255, 226, 160)
			end
		elseif gems >= refs.Price then
			refs.BuyButton.Text = T("buyGemPrice", refs.Price)
			refs.BuyButton.BackgroundColor3 = Color3.fromRGB(120, 235, 255)
			refs.BuyButton.TextColor3 = Color3.fromRGB(4, 22, 28)
		else
			refs.BuyButton.Text = T("notEnoughGemBtn", refs.Price)
			refs.BuyButton.BackgroundColor3 = Color3.fromRGB(56, 66, 84)
			refs.BuyButton.TextColor3 = Color3.fromRGB(210, 225, 238)
		end
	end
end

-- 💎 [1차] 보석 충전 상품 행 갱신
local function refreshProductsUI()
	for key, refs in pairs(productRefs) do
		refs.BuyButton.Active = true
		if refs.ProductId <= 0 then
			refs.BuyButton.Text = T("productIdBtn")
			refs.BuyButton.BackgroundColor3 = Color3.fromRGB(96, 76, 42)
			refs.BuyButton.TextColor3 = Color3.fromRGB(255, 226, 160)
		else
			refs.BuyButton.Text = T("productBtn", refs.Gems)
			refs.BuyButton.BackgroundColor3 = Color3.fromRGB(255, 205, 70)
			refs.BuyButton.TextColor3 = Color3.fromRGB(40, 24, 0)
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

function refreshShopUI()
	local cash = player:GetAttribute("Cash") or 0
	local gems = player:GetAttribute("Gems") or 0
	shopCash.Text = T("shopCash", formatNumber(cash), formatNumber(gems))
	refreshUpgradesUI()
	refreshWeaponsUI()
	refreshSkinsUI()
	refreshBoostersUI()
	refreshProductsUI()
	refreshPassesUI()
	if baseUI.gacha then baseUI.gacha.Refresh() end
end

local function setShopTab(tabName)
	upgradeRows.Visible = (tabName == "upgrades")
	gemRows.Visible = (tabName == "gems")
	passRows.Visible = (tabName == "passes")
	if baseUI.gacha then baseUI.gacha.Rows.Visible = (tabName == "gacha") end
	if tabName == "passes" then
		shopInfo.Text = T("shopInfoPasses")
	elseif tabName == "gems" then
		shopInfo.Text = T("shopInfoGems")
	elseif tabName == "gacha" then
		shopInfo.Text = T("shopInfoGacha")
	else
		shopInfo.Text = T("shopInfoUpgrades")
	end
	local function paintTab(button, active)
		if active then
			button.BackgroundColor3 = COLOR_GOLD
			button.TextColor3 = Color3.fromRGB(40, 24, 0)
		else
			button.BackgroundColor3 = Color3.fromRGB(38, 44, 66)
			button.TextColor3 = COLOR_MUTED
		end
	end
	paintTab(tabUpgrades, tabName == "upgrades")
	paintTab(tabGems, tabName == "gems")
	paintTab(tabPasses, tabName == "passes")
	paintTab(tabGacha, tabName == "gacha")
	refreshShopUI()
end

function isSafeZone()
	return (player:GetAttribute("Zone") or "outside") == "safe"
end

function openShop(tab)
	if not isSafeZone() then
		showToast(T("shopSafeOnly"), "warn")
		return
	end
	if tab == "upgrades" or tab == "gems" or tab == "passes" or tab == "gacha" then
		openTab = tab
	end
	if isExchangeOpen then
		closeExchange()
	end
	if isBaseOpen then
		baseUI.Close()
	end
	isShopOpen = true
	shopWindow.Visible = true
	setShopTab(openTab)
	baseUI.refreshToast()
end

function closeShop()
	isShopOpen = false
	shopWindow.Visible = false
	baseUI.refreshToast()
end

function toggleShop()
	if isShopOpen then
		closeShop()
	else
		openShop(openTab)
	end
end

function refreshExchangeUI()
	if baseUI.exchangeWindow then
		baseUI.exchangeWindow.Visible = isExchangeOpen
	end
end

function openExchange()
	if not isSafeZone() then
		showToast(T("shopSafeOnly"), "warn")
		return
	end
	if isShopOpen then
		closeShop()
	end
	if isBaseOpen then
		baseUI.Close()
	end
	isExchangeOpen = true
	baseUI.exchangeWindow.Visible = true
	if baseUI.exchangeCash then
		baseUI.exchangeCash.Text = T("shopCash", formatNumber(player:GetAttribute("Cash") or 0), formatNumber(player:GetAttribute("Gems") or 0))
	end
	baseUI.refreshToast()
end

function closeExchange()
	isExchangeOpen = false
	baseUI.exchangeWindow.Visible = false
	baseUI.refreshToast()
end

setShopTab("upgrades")
shopButton.Activated:Connect(toggleShop)
shopCloseButton.Activated:Connect(closeShop)
baseUI.Button.Activated:Connect(function()
	if isBaseOpen then
		baseUI.Close()
	else
		baseUI.Open()
	end
end)
tabUpgrades.Activated:Connect(function()
	setShopTab("upgrades")
end)
tabGems.Activated:Connect(function()
	setShopTab("gems")
end)
tabPasses.Activated:Connect(function()
	setShopTab("passes")
end)
tabGacha.Activated:Connect(function()
	setShopTab("gacha")
end)
baseTeleportButton.Activated:Connect(function()
	if not isSafeZone() then
		showToast(T("baseTeleportSafeOnly"), "warn")
		return
	end
	if tonumber(player:GetAttribute("BaseSlot") or 0) <= 0 then
		showToast(T("baseNoSlot"), "warn")
		return
	end
	baseUI.Remote:FireServer("goBase")
end)

-- ══════════════════════════════════════════════════════════════════════
-- ⚔️🔫 5. 공격 / 사격 / 수류탄 / 대시   ([1차 수정] 대시 키 = Q 또는 LeftShift)
-- ══════════════════════════════════════════════════════════════════════
local lastAttackRequest = -999
local lastDash = -999
local lastShotRequest = -999
local lastThrowRequest = -999

-- 카메라가 보는 방향 (조준 방향) — 카메라가 없으면 캐릭터가 보는 방향
local function getAimVector()
	local camera = workspace.CurrentCamera
	if camera then
		local ok, look = pcall(function()
			return camera.CFrame.LookVector
		end)
		if ok and look ~= nil and look.Magnitude > 0.01 then
			return look
		end
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		return root.CFrame.LookVector
	end
	return Vector3.new(0, 0, -1)
end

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

-- ⚔️ 검 공격 요청 (위험구역 + 검이 장착됐을 때만)
local function requestAttack()
	if (player:GetAttribute("Zone") or "outside") ~= "danger" then return end
	if (player:GetAttribute("EquippedWeaponKind") or "melee") ~= "melee" then return end
	local cooldown = player:GetAttribute("AttackCooldown") or 0.6
	local now = os.clock()
	if now - lastAttackRequest < cooldown then return end
	lastAttackRequest = now
	AttackRemote:FireServer()
	playSlashEffect()
end

-- 🔫 총기 사격 요청 (서버가 레이캐스트로 판정 · 총알 궤적은 Fx 로 모두에게 보임)
local function requestShoot()
	if (player:GetAttribute("Zone") or "outside") ~= "danger" then return end
	if (player:GetAttribute("EquippedWeaponKind") or "melee") ~= "ranged" then return end
	local cooldown = player:GetAttribute("EquippedWeaponCooldown") or 0.45
	local now = os.clock()
	if now - lastShotRequest < cooldown then return end
	lastShotRequest = now
	WeaponRemote:FireServer("shoot", getAimVector())
end

-- 💣 수류탄 투척 요청 (서버가 포물선 계산 → 1.8초 뒤 폭발)
local function requestThrow()
	if (player:GetAttribute("Zone") or "outside") ~= "danger" then return end
	if (player:GetAttribute("EquippedWeaponKind") or "melee") ~= "thrown" then return end
	local cooldown = player:GetAttribute("EquippedWeaponCooldown") or 3.5
	local now = os.clock()
	if now - lastThrowRequest < cooldown then return end
	lastThrowRequest = now
	WeaponRemote:FireServer("throw", getAimVector())
end

-- F 키 / 공격 버튼 / 툴 클릭 → 지금 장착한 무기에 맞는 동작!
local function performPrimaryAction()
	if buildUI.Mode then return end   -- 🔨 [v11] 건축 모드 클릭은 설치/철거에만!
	local kind = player:GetAttribute("EquippedWeaponKind") or "melee"
	if kind == "ranged" then
		requestShoot()
	elseif kind == "thrown" then
		requestThrow()
	else
		requestAttack()
	end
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

-- 키보드 : Q / LeftShift = 대시, F = 공격·사격·투척, B = 상점, E = 상호작용(프롬프트), Escape = 창 닫기
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.LeftShift then
		tryDash()
	elseif input.KeyCode == Enum.KeyCode.F then
		performPrimaryAction()
	elseif input.KeyCode == Enum.KeyCode.B then
		toggleShop()
	elseif input.KeyCode == Enum.KeyCode.G then
		if isBaseOpen then baseUI.Close() else baseUI.Open() end
	elseif input.KeyCode == Enum.KeyCode.Escape then
		if isShopOpen then closeShop() end
		if isExchangeOpen then closeExchange() end
		if isBaseOpen then baseUI.Close() end
	end
end)

-- 화면 버튼 : 대시 / 공격
dashBtn.Activated:Connect(tryDash)
attackBtn.Activated:Connect(performPrimaryAction)

-- 툴(검·총기·수류탄)을 들고 클릭하면 Tool.Activated 가 울림 → 장착 무기에 맞는 동작!
local boundTools = {}

local function hookTool(child)
	if child:IsA("Tool") and not boundTools[child] then
		if child:GetAttribute("DZ_Weapon") ~= nil or child:GetAttribute("DZ_WeaponKind") ~= nil or child:GetAttribute("DZ_Sword") == true or SWORD_NAMES[child.Name] == true then
			boundTools[child] = true
			child.Activated:Connect(performPrimaryAction)
		end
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

-- 버튼 위에 남은 대시·공격 쿨다운 표시 (매 프레임 갱신)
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

	local kind = player:GetAttribute("EquippedWeaponKind") or "melee"
	local attackCooldown = player:GetAttribute("AttackCooldown") or 0.6
	local lastRequest = lastAttackRequest
	if kind == "ranged" then
		attackCooldown = player:GetAttribute("EquippedWeaponCooldown") or 0.45
		lastRequest = lastShotRequest
	elseif kind == "thrown" then
		attackCooldown = player:GetAttribute("EquippedWeaponCooldown") or 3.5
		lastRequest = lastThrowRequest
	end
	local attackRemaining = lastRequest + attackCooldown - now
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
	if not isSafeZone() then
		if isShopOpen then
			closeShop()
			showToast(T("shopSafeOnly"), "warn")
		end
		if isExchangeOpen then
			closeExchange()
		end
	end
end)

-- 🔫💥 [1차] 서버가 보내는 이펙트: 총알 궤적(tracer) / 수류탄 폭발(explosion)
local function makeBeamPart(fromPos, toPos, thickness, color, lifetime)
	local delta = toPos - fromPos
	local length = delta.Magnitude
	if length < 0.5 then return nil end
	local mid = fromPos + delta * 0.5
	local horizontal = Vector3.new(delta.X, 0, delta.Z).Magnitude
	local yaw = math.atan2(-delta.X, -delta.Z)
	local pitch = math.atan2(delta.Y, math.max(horizontal, 0.001))
	local beam = Instance.new("Part")
	beam.Name = "DZ_Tracer"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanTouch = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Transparency = 0.15
	beam.Size = Vector3.new(thickness, thickness, length)
	beam.CFrame = CFrame.new(mid) * CFrame.Angles(pitch, yaw, 0)
	beam.Parent = workspace
	local tween = TweenService:Create(beam, TweenInfo.new(lifetime or 0.14), { Transparency = 1 })
	tween:Play()
	task.delay((lifetime or 0.14) + 0.05, function()
		if beam.Parent then beam:Destroy() end
	end)
	return beam
end

FxRemote.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "tracer" then
		if a ~= nil and b ~= nil then
			makeBeamPart(a, b, 0.12, c or Color3.fromRGB(255, 235, 150), 0.14)
		end
	elseif kind == "shock" then
		-- 🏰 [2차] 레이저 함정 · 감전 이펙트 (작은 전기 구체)
		local point = a
		if point ~= nil then
			local spark = Instance.new("Part")
			spark.Name = "DZ_Shock"
			spark.Shape = Enum.PartType.Ball
			spark.Anchored = true
			spark.CanCollide = false
			spark.CanTouch = false
			spark.CanQuery = false
			spark.CastShadow = false
			spark.Material = Enum.Material.Neon
			spark.Color = c or Color3.fromRGB(255, 110, 110)
			spark.Transparency = 0.1
			spark.Size = Vector3.new(1.4, 1.4, 1.4)
			spark.CFrame = CFrame.new(point)
			spark.Parent = workspace
			local shockLight = Instance.new("PointLight")
			shockLight.Color = spark.Color
			shockLight.Brightness = 1.6
			shockLight.Range = 12
			shockLight.Parent = spark
			local shockTween = TweenService:Create(spark, TweenInfo.new(0.28), { Size = Vector3.new(5, 5, 5), Transparency = 1 })
			shockTween:Play()
			task.delay(0.4, function()
				if spark.Parent then spark:Destroy() end
			end)
		end
	elseif kind == "explosion" then
		local center = a
		local radius = tonumber(b) or 12
		local color = c or Color3.fromRGB(255, 150, 60)
		if center ~= nil then
			local blast = Instance.new("Part")
			blast.Name = "DZ_Explosion"
			blast.Shape = Enum.PartType.Ball
			blast.Anchored = true
			blast.CanCollide = false
			blast.CanTouch = false
			blast.CanQuery = false
			blast.CastShadow = false
			blast.Material = Enum.Material.Neon
			blast.Color = color
			blast.Transparency = 0.2
			blast.Size = Vector3.new(2, 2, 2)
			blast.CFrame = CFrame.new(center)
			blast.Parent = workspace
			local light = Instance.new("PointLight")
			light.Name = "ExplosionGlow"
			light.Color = color
			light.Brightness = 2.0
			light.Range = radius + 8
			light.Parent = blast
			local tween = TweenService:Create(blast, TweenInfo.new(0.35), { Size = Vector3.new(radius * 2, radius * 2, radius * 2), Transparency = 1 })
			tween:Play()
			task.delay(0.6, function()
				if blast.Parent then blast:Destroy() end
			end)
		end
	elseif kind == "warp" then
		-- 🌀 [v8] 붉은 포털 · 기지 이동 워프 이펙트 (출발지 · 도착지에 빛나는 구체 + 섬광)
		local color = c or Color3.fromRGB(255, 70, 80)
		for _, point in ipairs({ a, b }) do
			if point ~= nil then
				local orb = Instance.new("Part")
				orb.Name = "DZ_WarpEffect"
				orb.Shape = Enum.PartType.Ball
				orb.Anchored = true
				orb.CanCollide = false
				orb.CanTouch = false
				orb.CanQuery = false
				orb.CastShadow = false
				orb.Material = Enum.Material.Neon
				orb.Color = color
				orb.Transparency = 0.15
				orb.Size = Vector3.new(2, 2, 2)
				orb.CFrame = CFrame.new(point)
				orb.Parent = workspace
				local orbLight = Instance.new("PointLight")
				orbLight.Color = color
				orbLight.Brightness = 2.0
				orbLight.Range = 22
				orbLight.Parent = orb
				local warpTween = TweenService:Create(orb, TweenInfo.new(0.45), { Size = Vector3.new(12, 12, 12), Transparency = 1 })
				warpTween:Play()
				task.delay(0.6, function()
					if orb.Parent then orb:Destroy() end
				end)
			end
		end
	end
end)

-- 🖐 [1차 수정] ProximityPrompt(E 키/터치)로 서버가 보내는 '상점·거래소 열기' 신호
UiRemote.OnClientEvent:Connect(function(action, payload)
	if action == "openShop" then
		if payload == "gems" then
			openShop("gems")
		elseif payload == "gacha" then
			openShop("gacha")
		else
			openShop("upgrades")
		end
	elseif action == "openExchange" then
		openExchange()
	elseif action == "openBase" then
		baseUI.Open()   -- 🏰 [2차] 기지 단말기(E) → 기지 관리 창
	elseif action == "gacha" then
		-- 🎰 [v8] 뽑기 결과: gachaKey|rarity|icon|rewardKo|rewardEn|slotIndex
		local parts = {}
		for piece in string.gmatch(tostring(payload or "") .. "|", "([^|]*)|") do
			table.insert(parts, piece)
		end
		if baseUI.showGachaResult then
			baseUI.showGachaResult(parts[1], parts[2], parts[3], parts[4], parts[5], tonumber(parts[6]) or 0)
		end
	end
end)
player:GetAttributeChangedSignal("BaseInSlot"):Connect(function()
	updateZoneUI(false)
end)
player:GetAttributeChangedSignal("BaseSlot"):Connect(function()
	updateZoneUI(false)
end)
player:GetAttributeChangedSignal("BagCount"):Connect(updateBagUI)
player:GetAttributeChangedSignal("BagMax"):Connect(updateBagUI)
player:GetAttributeChangedSignal("BagValue"):Connect(updateBagUI)
player:GetAttributeChangedSignal("Cash"):Connect(function()
	updateCashUI()
	if isShopOpen then refreshShopUI() end
	if isBaseOpen then baseUI.Refresh() end
end)
for _, attributeName in ipairs({
	"BagLevel", "SwordLevel", "SpeedLevel", "HealthLevel",
	"Pass_bag2x", "Pass_cash2x", "Pass_protect", "Pass_superDash",
	"EquippedWeapon", "ActiveSkin", "CoinBoostRemain", "SpeedBoostRemain",
}) do
	player:GetAttributeChangedSignal(attributeName):Connect(function()
		if isShopOpen then refreshShopUI() end
	end)
end
player:GetAttributeChangedSignal("Gems"):Connect(function()
	updateCashUI()
	if isShopOpen then refreshShopUI() end
	if isBaseOpen then baseUI.Refresh() end
end)
-- 🏰 [2차] 기지 Attribute 가 바뀌면 기지 관리 창을 즉시 갱신
for _, attributeName in ipairs({
	"BaseSlot", "BaseLevel", "VaultCoins", "VaultYield", "VaultCap", "VaultHP", "VaultMaxHP",
	"Def_turret", "Def_laser", "Def_guard", "Def_shield", "BaseRaided", "RaidShieldRemain",
}) do
	player:GetAttributeChangedSignal(attributeName):Connect(function()
		if isBaseOpen then baseUI.Refresh() end
	end)
end
for _, weaponKey in ipairs(weaponOrder) do
	player:GetAttributeChangedSignal("Own_" .. weaponKey):Connect(function()
		if isShopOpen then refreshShopUI() end
	end)
end
for _, skinKey in ipairs(skinOrder) do
	player:GetAttributeChangedSignal("Skin_" .. skinKey):Connect(function()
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
local WORLD_OFFSETS = { gate = 0, shop = 0, gemshop = 0, exchboard = 0, exchange = 0, exchangedesk = 1.8, freechest = 2.4, heal = 3.0, supplyzone = 3.4, supplydrop = 4.0, boss = 5.6, loot = 1.6, baseslot = 0, basevault = 3.6, baseterminal = 1.7, maintrade = 0, portal = 0, gacha = 0, basesky = 0 }
-- 3D 글자 크기는 픽셀(Offset)이 아니라 '스터드(Scale)' 단위! 멀리서는 자연스럽게 작아지고 가까이 가야 읽힘
local WORLD_SIZES = {
	gate = { 4.4, 1.4 },
	shop = { 3.4, 0.9 },
	gemshop = { 3.4, 0.9 },
	exchange = { 5.6, 1.6 },
	exchangedesk = { 3.2, 0.8 },
	freechest = { 3.6, 1.5 },
	heal = { 3.0, 0.75 },
	supplyzone = { 3.0, 0.75 },
	supplydrop = { 3.8, 1.5 },
	boss = { 4.0, 1.4 },
	loot = { 1.9, 0.55 },
	baseslot = { 6.0, 1.5 },
	basevault = { 4.8, 1.4 },
	baseterminal = { 2.8, 0.7 },
	maintrade = { 12.0, 3.2 },
	portal = { 9.0, 2.4 },
	gacha = { 7.0, 1.8 },
	basesky = { 34.0, 8.5 },
}
-- 이 거리(스터드)를 벗어나면 3D 글자를 아예 표시하지 않아 멀리서 글자가 겹쳐 보이지 않음
local WORLD_MAX_DISTANCE = { gate = 32, shop = 24, gemshop = 24, exchange = 34, exchangedesk = 20, freechest = 24, heal = 20, supplyzone = 24, supplydrop = 32, boss = 35, loot = 18, baseslot = 34, basevault = 26, baseterminal = 18, maintrade = 35, portal = 34, gacha = 28, basesky = 450 }
-- 아주 가까이 붙어도 글자가 너무 커지지 않게 최대 폰트 크기(px) 제한
local WORLD_TEXT_MAX_SIZE = { gate = 26, shop = 22, gemshop = 22, exchange = 26, exchangedesk = 20, freechest = 22, heal = 22, supplyzone = 22, supplydrop = 24, boss = 24, loot = 18, baseslot = 24, basevault = 20, baseterminal = 18, maintrade = 26, portal = 26, gacha = 22, basesky = 64 }
local TITLE_SIZE_STUDS = { 2.8, 0.95 }
local TITLE_MAX_DISTANCE = 24
local TITLE_TEXT_MAX_SIZE = 20
local WORLD_COLORS  = {
	gate = Color3.fromRGB(255, 220, 120),
	shop = Color3.fromRGB(255, 225, 120),
	gemshop = Color3.fromRGB(120, 235, 255),
	exchange = Color3.fromRGB(120, 235, 255),
	exchangedesk = Color3.fromRGB(255, 225, 120),
	freechest = Color3.fromRGB(255, 220, 130),
	heal = Color3.fromRGB(150, 255, 190),
	supplyzone = Color3.fromRGB(255, 220, 130),
	supplydrop = Color3.fromRGB(255, 240, 160),
	boss = Color3.fromRGB(255, 150, 150),
	loot = Color3.fromRGB(255, 255, 255),
	baseslot = Color3.fromRGB(150, 240, 255),
	basevault = Color3.fromRGB(255, 225, 150),
	baseterminal = Color3.fromRGB(150, 240, 255),
	maintrade = Color3.fromRGB(120, 235, 255),
	portal = Color3.fromRGB(255, 120, 120),
	gacha = Color3.fromRGB(255, 205, 90),
	basesky = Color3.fromRGB(255, 225, 130),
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
	if kind == "basesky" then
		billboard.Enabled = false   -- 🏠 빈 슬롯은 하늘 닉네임 숨김 (주인이 배정되면 표시)
	end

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
	elseif kind == "gemshop" then
		return T("world_gemshop")
	elseif kind == "exchange" then
		return T("world_exchange") .. "\n" .. T("world_exchangeSub")
	elseif kind == "exchangedesk" then
		return T("world_exchangedesk")
	elseif kind == "freechest" then
		local remain = tonumber(player:GetAttribute("FreeChestRemain") or 0) or 0
		if remain <= 0 then
			return T("world_freechest") .. "\n" .. T("world_freechestReady")
		end
		return T("world_freechest") .. "\n" .. T("world_freechestWait", formatTimeText(remain))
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
	elseif kind == "baseslot" then
		-- 🏰 [2차] 기지 슬롯 안내판 : 빈 슬롯이면 자동 배정 안내, 주인이 있으면 이름 + 레벨
		local index = tonumber(part:GetAttribute("BaseIndex")) or 0
		local ownerName = tostring(part:GetAttribute("OwnerName") or "")
		if ownerName ~= "" then
			return T("world_baseSlot", index) .. "\n" .. T("world_baseSlotOwner", ownerName, tonumber(part:GetAttribute("OwnerLevel")) or 1)
		end
		return T("world_baseSlot", index) .. "\n" .. T("world_baseSlotEmpty")
	elseif kind == "basevault" then
		-- 🏦 [2차] 금고 이름표 : 주인 · 보관액 · 보호막 · 손상 여부
		local ownerName = tostring(part:GetAttribute("OwnerName") or "")
		if ownerName == "" then
			return T("world_baseVaultEmpty")
		end
		local lines = { T("world_baseVaultOwner", ownerName), T("world_baseVaultLine", formatNumber(part:GetAttribute("Stored") or 0), formatNumber(part:GetAttribute("Yield") or 0)) }
		if part:GetAttribute("Shielded") == true then
			table.insert(lines, T("world_baseVaultShield"))
		end
		if part:GetAttribute("Broken") == true then
			table.insert(lines, T("world_baseVaultBroken"))
		end
		return table.concat(lines, "\n")
	elseif kind == "baseterminal" then
		return T("world_baseTerminal")
	elseif kind == "maintrade" then
		return T("world_maintrade")
	elseif kind == "portal" then
		return T("world_portal") .. "\n" .. T("world_portalSub")
	elseif kind == "gacha" then
		return T("world_gacha") .. "\n" .. T("world_gachaSub")
	elseif kind == "basesky" then
		-- 🏠 [v8] 기지 하늘 위 닉네임 표지판 — 주인이 있으면 '🏠 닉네임 기지', 빈 슬롯은 nil(숨김)
		local ownerName = tostring(part:GetAttribute("OwnerName") or "")
		if ownerName == "" then
			return nil
		end
		return T("world_baseSky", ownerName)
	end
	return nil
end

-- 랭킹판 SurfaceGui 에 내 언어로 글자 채우기
--   · 부자 순위(cash)  : RankingRows "순위|이름|코인|칭호"
--   · 수배 순위(bounty): BountyRows  "순위|이름|현상금|수배★|처치"
local function buildRankingText(board)
	local boardKind = tostring(board:GetAttribute("BoardKind") or "cash")
	if boardKind == "bounty" then
		local lines = { T("world_bountyHeader") }
		local rows = tostring(board:GetAttribute("BountyRows") or "")
		local rowCount = 0
		for row in string.gmatch(rows, "[^;]+") do
			local rank, name, bounty, wantedLevel, kills = string.match(row, "([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)")
			if rank then
				rowCount = rowCount + 1
				table.insert(lines, T("world_bountyRow", tonumber(rank) or rowCount, name, formatNumber(tonumber(bounty) or 0), tonumber(wantedLevel) or 0, tonumber(kills) or 0))
			end
		end
		if rowCount == 0 then
			table.insert(lines, T("world_bountyEmpty"))
		end
		return table.concat(lines, "\n")
	end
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
		label.TextSize = 24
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

-- 🏛️ [1차] 거래소 안쪽 시세판 SurfaceGui 에 오늘의 시세를 내 언어로 채우기
local function buildExchangeBoardText()
	local lines = { T("world_exchboardHeader") }
	local config = ReplicatedStorage:FindFirstChild("DZ_ExchangeConfig")
	if config then
		local rowsText = tostring(config:GetAttribute("PriceRows") or "")
		local count = 0
		for rawRow in string.gmatch(rowsText, "[^;]+") do
			local fields = {}
			for field in string.gmatch(rawRow .. "|", "([^|]*)|") do
				table.insert(fields, field)
			end
			if #fields >= 5 then
				local name = (LANG == "ko") and fields[2] or fields[3]
				local amount = fields[4]
				local currency = fields[5]
				local text = tostring(amount)
				local numeric = tonumber(amount)
				if numeric then
					text = formatNumber(numeric)
				end
				if currency == "coin" then
					text = text .. " " .. T("coinUnit")
				elseif currency == "gem" then
					text = text .. "💎"
				end
				table.insert(lines, fields[1] .. " " .. name .. " — " .. text)
				count = count + 1
				if count >= 10 then
					break
				end
			end
		end
	end
	table.insert(lines, T("world_exchboardNote"))
	return table.concat(lines, "\n")
end

local exchangeBoardLabels = {}

local function updateExchangeBoard(board)
	local surface = board:FindFirstChild("ExchangeBoardSurface")
	if not surface then
		surface = Instance.new("SurfaceGui")
		surface.Name = "ExchangeBoardSurface"
		surface.Face = Enum.NormalId.Back
		surface.CanvasSize = Vector2.new(900, 400)
		surface.Parent = board
	end
	local label = exchangeBoardLabels[surface]
	if not label or not label.Parent then
		label = Instance.new("TextLabel")
		label.Name = "ExchangeBoardText"
		label.Size = UDim2.fromScale(0.94, 0.92)
		label.Position = UDim2.fromScale(0.03, 0.04)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.GothamBold
		label.TextSize = 21
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.TextColor3 = Color3.fromRGB(225, 244, 255)
		label.Text = ""
		label.Parent = surface
		exchangeBoardLabels[surface] = label
	end
	local text = buildExchangeBoardText()
	if label.Text ~= text then
		label.Text = text
	end
end

-- 🌐 [v11] 홀로그램 SurfaceGui 100% 한/영 번역 — 서버가 붙인 DZ_HoloText_en / DZ_HoloText_ko 속성을 읽어
--        내 언어(LANG)에 맞게 HoloLine_i 글자를 다시 그려요! (거래소·상점·뽑기·모니터 전부 포함)
local function updateHoloSurface(part)
	local en = part:GetAttribute("DZ_HoloText_en")
	local ko = part:GetAttribute("DZ_HoloText_ko")
	if en == nil and ko == nil then return end
	local text = (LANG == "ko") and (ko or en) or (en or ko)
	local lines = {}
	for line in string.gmatch(tostring(text or ""), "[^\n]+") do
		table.insert(lines, line)
	end
	for _, child in ipairs(part:GetChildren()) do
		if child:IsA("SurfaceGui") then
			for index, line in ipairs(lines) do
				local label = child:FindFirstChild("HoloLine_" .. index)
				if label and label:IsA("TextLabel") and label.Text ~= line then
					label.Text = line
				end
			end
		end
	end
end

-- 🖐 [1차 수정] ProximityPrompt(E 키/터치) 문구를 내 언어로
local function localizeProximityPrompts(map)
	forEachDescendant(map, function(child)
		if child:IsA("ProximityPrompt") and child:GetAttribute("DZ_PromptKind") ~= nil then
			local suffix = (LANG == "ko") and "_ko" or "_en"
			local actionText = tostring(child:GetAttribute("Action" .. suffix) or "")
			local objectText = tostring(child:GetAttribute("Object" .. suffix) or "")
			if actionText ~= "" and child.ActionText ~= actionText then
				child.ActionText = actionText
			end
			if objectText ~= "" and child.ObjectText ~= objectText then
				child.ObjectText = objectText
			end
		end
	end)
end

local function scanWorldText()
	local map = workspace:FindFirstChild("GeneratedMap")
	if map then
		forEachDescendant(map, function(child)
			if child:IsA("BasePart") then
				if child:GetAttribute("DZ_HoloText") == "holo" then
					updateHoloSurface(child)   -- 🌐 [v11] 홀로그램 글씨를 내 언어로!
				end
				local kind = child:GetAttribute("DZ_WorldText")
				if kind == "ranking" then
					updateRankingBoard(child)
				elseif kind == "exchboard" then
					updateExchangeBoard(child)
				elseif kind ~= nil then
					local entry = ensureBillboardLabel(child, kind)
					local text = getWorldSignText(child)
					if kind == "basesky" then
						-- 🏠 빈 슬롯은 하늘 닉네임 숨김 · 주인이 있으면 그 주인 닉네임만!
						local show = (text ~= nil and text ~= "")
						if entry.gui.Enabled ~= show then
							entry.gui.Enabled = show
						end
					end
					if text and entry.label.Text ~= text then
						entry.label.Text = text
					end
				end
			end
		end)
		localizeProximityPrompts(map)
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

-- 캐릭터 머리 위 칭호 + 🚨 수배 별·현상금 (모든 플레이어에게 — 보는 사람의 언어로 표시!)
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
				label.Size = UDim2.fromScale(0.96, 0.5)
				label.Position = UDim2.fromScale(0.02, 0)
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

				local wantedLabel = Instance.new("TextLabel")
				wantedLabel.Name = "DZ_WantedLabel"
				wantedLabel.Size = UDim2.fromScale(0.96, 0.46)
				wantedLabel.Position = UDim2.fromScale(0.02, 0.5)
				wantedLabel.BackgroundTransparency = 1
				wantedLabel.Font = Enum.Font.GothamBold
				wantedLabel.TextScaled = true
				wantedLabel.TextColor3 = Color3.fromRGB(255, 110, 110)
				wantedLabel.TextStrokeTransparency = 0.2
				wantedLabel.Text = ""
				local wantedSizeLimit = Instance.new("UITextSizeConstraint")
				wantedSizeLimit.Name = "TextSizeLimit"
				wantedSizeLimit.MaxTextSize = 18
				wantedSizeLimit.MinTextSize = 4
				wantedSizeLimit.Parent = wantedLabel
				wantedLabel.Parent = guiLabel

				entry = { gui = guiLabel, label = label, wantedLabel = wantedLabel }
				titleGuis[holder] = entry
			end
			local titleText = T("rank" .. tostring(math.clamp(tier, 1, 4)))
			if entry.label.Text ~= titleText then
				entry.label.Text = titleText
			end
			local wantedLevel = math.clamp(tonumber(otherPlayer:GetAttribute("WantedLevel") or 0) or 0, 0, 5)
			local wantedText = ""
			if wantedLevel > 0 then
				wantedText = T("wantedLabel", wantedLevel, formatNumber(otherPlayer:GetAttribute("Bounty") or 0))
			end
			if entry.wantedLabel.Text ~= wantedText then
				entry.wantedLabel.Text = wantedText
			end
		end
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🔨 [v11] 플레이어 직접 건축 모드 — H 키 / HUD 🔨 건축 버튼
--   · 내 기지(64×64) 안에서 커서가 가리키는 4스터드 그리드 칸에 고스트 미리보기
--     (초록 = 설치 가능 / 빨강 = 내 기지 밖·겹침·코인 부족·금지 구역)
--   · 클릭(모바일 터치)으로 설치 · R 키 90° 회전 · ❌ 철거 모드(50% 환급)
--   · 서버(DZ_Build)가 내 기지 범위·코인·최대 개수·겹침을 다시 검증한 뒤 실제로 지어요!
-- ══════════════════════════════════════════════════════════════════════
do
	buildUI.Mode = false
	buildUI.Selected = "wall"
	buildUI.Rot = 0
	buildUI.LastPlaceAt = -999
	buildUI.Items = {}
	buildUI.Ghost = nil

	local buildBtn = Instance.new("TextButton")
	buildBtn.Name = "BuildButton"
	buildBtn.Position = UDim2.new(0, 18, 0, 470)
	buildBtn.Size = UDim2.fromOffset(238, 42)
	buildBtn.BackgroundColor3 = Color3.fromRGB(24, 70, 56)
	buildBtn.BackgroundTransparency = 0.06
	buildBtn.BorderSizePixel = 0
	buildBtn.AutoButtonColor = true
	buildBtn.Font = Enum.Font.GothamBold
	buildBtn.TextSize = 16
	buildBtn.TextColor3 = Color3.fromRGB(170, 255, 215)
	buildBtn.Text = T("buildButton")
	buildBtn.Parent = gui
	addCorner(buildBtn, UDim.new(0, 14))
	addStroke(buildBtn, Color3.fromRGB(90, 235, 170), 1.5, 0.35)
	buildUI.Button = buildBtn

	local palette = Instance.new("Frame")
	palette.Name = "BuildPalette"
	palette.AnchorPoint = Vector2.new(0.5, 1)
	palette.Position = UDim2.new(0.5, 0, 1, -14)
	palette.Size = UDim2.fromOffset(830, 124)
	palette.BackgroundColor3 = COLOR_PANEL
	palette.BackgroundTransparency = 0.05
	palette.BorderSizePixel = 0
	palette.Visible = false
	palette.ZIndex = 12
	palette.Parent = gui
	addCorner(palette, UDim.new(0, 18))
	addStroke(palette, Color3.fromRGB(90, 235, 170), 2, 0.35)
	buildUI.Palette = palette

	local paletteTitle = makeTextLabel(palette, T("buildPaletteTitle"), 14, Color3.fromRGB(170, 255, 215))
	paletteTitle.Name = "BuildPaletteTitle"
	paletteTitle.Position = UDim2.fromOffset(16, 8)
	paletteTitle.Size = UDim2.new(1, -32, 0, 20)
	paletteTitle.TextXAlignment = Enum.TextXAlignment.Left
	buildUI.PaletteTitle = paletteTitle

	local order = splitList((baseUI.Config and baseUI.Config:GetAttribute("BuildOrder")) or "wall,window,ramp,floor,turret,laser")
	buildUI.Order = order

	local function addPaletteButton(index, key, text, color, borderColor)
		local button = Instance.new("TextButton")
		button.Name = "BuildItem_" .. key
		button.Position = UDim2.fromOffset(14 + (index - 1) * 104, 32)
		button.Size = UDim2.fromOffset(98, 82)
		button.BackgroundColor3 = color
		button.BorderSizePixel = 0
		button.AutoButtonColor = true
		button.Font = Enum.Font.GothamBold
		button.TextSize = 12
		button.TextColor3 = (key == "remove") and Color3.fromRGB(255, 195, 195) or COLOR_TEXT
		button.Text = text
		button.TextWrapped = true
		button.Parent = palette
		addCorner(button, UDim.new(0, 12))
		local stroke = addStroke(button, borderColor, 1.4, 0.5)
		button.Activated:Connect(function()
			buildUI.Select(key)
		end)
		return button, stroke
	end

	local function itemText(key)
		if key == "remove" then
			return T("buildRemove") .. "\n" .. T("buildRemoveDesc")
		end
		local refs = buildUI.Items[key]
		local config = refs and refs.Config
		local icon = tostring((config and config:GetAttribute("Icon")) or "🧱")
		local name = config and cfgText(config, "Name") or key
		return icon .. " " .. name .. "\n" .. formatNumber((refs and refs.Cost) or 0) .. " 🪙"
	end

	for index, key in ipairs(order) do
		local config = baseUI.Config and baseUI.Config:FindFirstChild("build_" .. key)
		if config then
			local button, stroke = addPaletteButton(index, key, "", Color3.fromRGB(30, 38, 58), Color3.fromRGB(120, 150, 220))
			buildUI.Items[key] = {
				Button = button, Stroke = stroke, Key = key, Config = config,
				Cost = tonumber(config:GetAttribute("Cost")) or 0,
				Kind = tostring(config:GetAttribute("Kind") or "block"),
			}
		end
	end
	local removeButton, removeStroke = addPaletteButton(#order + 1, "remove", "", Color3.fromRGB(64, 30, 36), Color3.fromRGB(255, 120, 130))
	buildUI.Items.remove = { Button = removeButton, Stroke = removeStroke, Key = "remove", Cost = 0, Kind = "remove" }

	buildUI.RefreshPalette = function()
		for key, refs in pairs(buildUI.Items) do
			refs.Button.Text = itemText(key)
		end
		buildUI.PaletteTitle.Text = T("buildPaletteTitle")
		buildUI.Button.Text = T("buildButton")
	end

	buildUI.PaintSelection = function()
		for key, refs in pairs(buildUI.Items) do
			if key == buildUI.Selected then
				refs.Button.BackgroundColor3 = (key == "remove") and Color3.fromRGB(130, 46, 56) or Color3.fromRGB(36, 110, 86)
				refs.Stroke.Color = Color3.fromRGB(120, 255, 190)
				refs.Stroke.Transparency = 0.15
			else
				refs.Button.BackgroundColor3 = (key == "remove") and Color3.fromRGB(64, 30, 36) or Color3.fromRGB(30, 38, 58)
				refs.Stroke.Color = (key == "remove") and Color3.fromRGB(255, 120, 130) or Color3.fromRGB(120, 150, 220)
				refs.Stroke.Transparency = 0.5
			end
		end
	end
	buildUI.RefreshPalette()
	buildUI.PaintSelection()

	buildUI.GetSlotInfo = function()
		local slotIndex = tonumber(player:GetAttribute("BaseSlot") or 0) or 0
		if slotIndex <= 0 or not baseUI.Config then return nil end
		local positionsText = tostring(baseUI.Config:GetAttribute("SlotPositions") or "")
		local posList = {}
		for pair in string.gmatch(positionsText, "[^,]+") do
			local sx, sz = string.match(pair, "([%-%d%.]+):([%-%d%.]+)")
			if sx then table.insert(posList, { tonumber(sx), tonumber(sz) }) end
		end
		local pos = posList[slotIndex]
		if not pos then return nil end
		local map = workspace:FindFirstChild("GeneratedMap")
		local playerBases = map and map:FindFirstChild("PlayerBases")
		local slotFolder = playerBases and playerBases:FindFirstChild("Slot" .. slotIndex)
		local baseFolder = slotFolder and slotFolder:FindFirstChild("Base_" .. slotIndex)
		local blocksFolder = baseFolder and baseFolder:FindFirstChild("CustomBlocks")
		return {
			Index = slotIndex,
			X = pos[1], Z = pos[2],
			Half = tonumber(baseUI.Config:GetAttribute("HalfSize")) or 32,
			TopY = tonumber(baseUI.Config:GetAttribute("FloorTopY")) or 1.0,
			LevelHeight = tonumber(baseUI.Config:GetAttribute("BuildLevelHeight")) or 10,
			DoorHalf = tonumber(baseUI.Config:GetAttribute("DoorHalfWidth")) or 6,
			DirX = (pos[1] < 0) and 1 or -1,
			CustomFolder = blocksFolder,
		}
	end

	local function footprint(blockType, rot)
		local quarter = (math.floor((tonumber(rot) or 0) / 90) % 2) == 0
		if blockType == "wall" or blockType == "window" then
			return quarter and 4 or 1, quarter and 1 or 4
		elseif blockType == "ramp" then
			return quarter and 4 or 5, quarter and 5 or 4
		elseif blockType == "floor" then
			return 4, 4
		elseif blockType == "laser" then
			return quarter and 4 or 1, quarter and 1 or 4
		end
		return 1.5, 1.5
	end

	local function isBlockedZone(info, gx, gz)
		local half = info.Half
		local vaultX = -info.DirX * (half - 6)
		if math.abs(gx - vaultX) <= 6.6 and math.abs(gz) <= 6.6 then return true end
		local termX = info.DirX * (half - 8)
		if math.abs(gx - termX) <= 2.6 and math.abs(gz + 12) <= 2.6 then return true end
		if math.abs(gz) <= info.DoorHalf + 1.5 and (gx * info.DirX) >= half - 5.0 then return true end
		local towerOff = half - 5.5
		for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			if math.abs(gx - corner[1] * towerOff) <= 4.8 and math.abs(gz - corner[2] * towerOff) <= 4.8 then return true end
		end
		return false
	end

	local function getBlocks(info)
		local out = {}
		local folder = info.CustomFolder
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				if child:GetAttribute("DZ_BuildType") ~= nil then
					table.insert(out, {
						Id = child:GetAttribute("BlockId"), Type = child:GetAttribute("DZ_BuildType"),
						GX = child:GetAttribute("GX"), GZ = child:GetAttribute("GZ"),
						Level = child:GetAttribute("Level"), Rot = child:GetAttribute("Rot"),
					})
				end
			end
		end
		return out
	end

	local function getCursorRay()
		local camera = workspace.CurrentCamera
		if not camera then return nil end
		local okMouse, mousePos = pcall(function() return UserInputService:GetMouseLocation() end)
		if okMouse and mousePos and camera.ViewportPointToRay then
			local okRay, ray = pcall(function() return camera:ViewportPointToRay(mousePos.X, mousePos.Y) end)
			if okRay and ray and ray.Origin and ray.Direction then return ray.Origin, ray.Direction end
		end
		local cf = camera.CFrame
		if cf then
			return cf.Position, cf.LookVector
		end
		return nil
	end

	buildUI.ReasonText = function(res)
		local reason = res.Reason
		if reason == "buildMaxBlocks" then
			return T(reason, tonumber(baseUI.Config and baseUI.Config:GetAttribute("BuildMaxBlocks")) or 40)
		elseif reason == "buildMaxTurrets" then
			return T(reason, tonumber(baseUI.Config and baseUI.Config:GetAttribute("BuildMaxTurrets")) or 3)
		elseif reason == "buildMaxLasers" then
			return T(reason, tonumber(baseUI.Config and baseUI.Config:GetAttribute("BuildMaxLasers")) or 3)
		elseif reason == "buildNoCoins" then
			return T("buildNoCoinsSimple")
		end
		return T(reason)
	end

	buildUI.ComputeTarget = function()
		local info = buildUI.GetSlotInfo()
		if not info then return nil end
		local origin, direction = getCursorRay()
		if not origin or not direction then return nil end
		local hitPos, hitLevel = nil, 0
		local okRay, hit = pcall(function()
			local params = nil
			if RaycastParams then
				params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { buildUI.Ghost, player.Character }
			end
			return workspace:Raycast(origin, direction * 220, params)
		end)
		if okRay and hit and hit.Position then
			hitPos = hit.Position
			hitLevel = (hitPos.Y > info.TopY + 4) and 1 or 0
		end
		if not hitPos then
			if direction.Y > -0.02 then return nil end
			local t = (info.TopY - origin.Y) / direction.Y
			if t <= 0 or t > 220 then return nil end
			hitPos = origin + direction * t
			hitLevel = 0
		end
		local grid = 4
		local gx = math.floor((hitPos.X - info.X) / grid + 0.5) * grid
		local gz = math.floor((hitPos.Z - info.Z) / grid + 0.5) * grid
		local level = hitLevel
		local rot = buildUI.Rot
		local selected = buildUI.Selected
		local res = { Info = info, GX = gx, GZ = gz, X = info.X + gx, Z = info.Z + gz, Level = level, Rot = rot, Selected = selected, OK = true }
		local blocks = getBlocks(info)
		if selected == "remove" then
			res.Size = Vector3.new(6, 4, 6)
			res.Y = info.TopY + level * info.LevelHeight + 2
			local found = nil
			for _, b in ipairs(blocks) do
				if b.Level == level and b.GX == gx and b.GZ == gz then found = b break end
			end
			if not found then
				for _, b in ipairs(blocks) do
					if b.Level == level and math.abs(b.GX - gx) <= 2 and math.abs(b.GZ - gz) <= 2 then found = b break end
				end
			end
			res.TargetBlock = found
			res.OK = found ~= nil
			res.Reason = (not found) and "buildNothing" or nil
			return res
		end
		local w, d = footprint(selected, rot)
		if selected == "ramp" then
			res.Size = Vector3.new(8, 1, 14)
			res.Y = info.TopY + level * info.LevelHeight + 5
		elseif selected == "floor" then
			res.Size = Vector3.new(8, 1, 8)
			res.Y = info.TopY + level * info.LevelHeight - 0.5
		elseif selected == "wall" or selected == "window" then
			res.Size = Vector3.new(8, 10, 2)
			res.Y = info.TopY + level * info.LevelHeight + 5
		elseif selected == "turret" then
			res.Size = Vector3.new(2.8, 3.8, 2.8)
			res.Y = info.TopY + level * info.LevelHeight + 1.9
		elseif selected == "laser" then
			local axisX = (rot % 180) == 0
			res.Size = axisX and Vector3.new(8, 0.4, 1.6) or Vector3.new(1.6, 0.4, 8)
			res.Y = info.TopY + level * info.LevelHeight + 1.4
		end
		if math.abs(gx) + w > info.Half - 1 or math.abs(gz) + d > info.Half - 1 then
			res.OK, res.Reason = false, "buildOutOfBounds"
		elseif isBlockedZone(info, gx, gz) then
			res.OK, res.Reason = false, "buildBlockedZone"
		elseif selected == "floor" and level < 1 then
			res.OK, res.Reason = false, "buildFloorLevel"
		else
			local blocksCount = tonumber(player:GetAttribute("CustomBlockCount") or 0) or 0
			local turretCount = tonumber(player:GetAttribute("CustomTurretCount") or 0) or 0
			local laserCount = tonumber(player:GetAttribute("CustomLaserCount") or 0) or 0
			local maxBlocks = tonumber(baseUI.Config and baseUI.Config:GetAttribute("BuildMaxBlocks")) or 40
			local maxTurrets = tonumber(baseUI.Config and baseUI.Config:GetAttribute("BuildMaxTurrets")) or 3
			local maxLasers = tonumber(baseUI.Config and baseUI.Config:GetAttribute("BuildMaxLasers")) or 3
			if selected == "turret" and turretCount >= maxTurrets then
				res.OK, res.Reason = false, "buildMaxTurrets"
			elseif selected == "laser" and laserCount >= maxLasers then
				res.OK, res.Reason = false, "buildMaxLasers"
			elseif selected ~= "turret" and selected ~= "laser" and blocksCount >= maxBlocks then
				res.OK, res.Reason = false, "buildMaxBlocks"
			else
				local overlap = false
				for _, b in ipairs(blocks) do
					if b.Level == level then
						local ew, ed = footprint(b.Type, b.Rot or 0)
						if math.abs(b.GX - gx) < (ew + w) - 0.2 and math.abs(b.GZ - gz) < (ed + d) - 0.2 then
							overlap = true
							break
						end
					end
				end
				if overlap then
					res.OK, res.Reason = false, "buildOverlap"
				else
					local refs = buildUI.Items[selected]
					local cost = (refs and refs.Cost) or 0
					if (tonumber(player:GetAttribute("Cash") or 0) or 0) < cost then
						res.OK, res.Reason = false, "buildNoCoins"
					end
				end
			end
		end
		return res
	end

	buildUI.ClearGhost = function()
		if buildUI.Ghost and buildUI.Ghost.Parent then
			buildUI.Ghost:Destroy()
		end
		buildUI.Ghost = nil
	end

	buildUI.UpdateGhost = function()
		if not buildUI.Mode then return end
		local res = buildUI.ComputeTarget()
		buildUI.LastInfo = res
		if not buildUI.Ghost or not buildUI.Ghost.Parent then
			local ghost = Instance.new("Part")
			ghost.Name = "DZ_BuildGhost"
			ghost.Anchored = true
			ghost.CanCollide = false
			ghost.CanQuery = false
			ghost.CanTouch = false
			ghost.CastShadow = false
			ghost.Material = Enum.Material.SmoothPlastic
			ghost.Transparency = 0.5
			ghost.Color = Color3.fromRGB(80, 230, 140)
			ghost.Size = Vector3.new(8, 10, 2)
			ghost.Parent = workspace
			buildUI.Ghost = ghost
		end
		local ghost = buildUI.Ghost
		if not res then
			ghost.Transparency = 1
			return
		end
		ghost.Transparency = 0.5
		ghost.Size = res.Size
		local cf = CFrame.new(res.X, res.Y, res.Z) * CFrame.Angles(0, math.rad(res.Rot or 0), 0)
		if res.Selected == "ramp" then
			cf = cf * CFrame.Angles(-math.rad(45), 0, 0)
		end
		ghost.CFrame = cf
		if res.OK then
			ghost.Color = (res.Selected == "remove") and Color3.fromRGB(255, 190, 80) or Color3.fromRGB(80, 230, 140)
		else
			ghost.Color = Color3.fromRGB(240, 80, 80)
		end
	end

	buildUI.Select = function(key)
		if not buildUI.Items[key] then return end
		buildUI.Selected = key
		buildUI.PaintSelection()
	end

	buildUI.Rotate = function()
		if not buildUI.Mode then return end
		buildUI.Rot = (buildUI.Rot + 90) % 360
		showToast(T("buildRotated", buildUI.Rot), "info")
	end

	buildUI.SetMode = function(on)
		on = on and true or false
		if buildUI.Mode == on then return end
		if on then
			local slotIndex = tonumber(player:GetAttribute("BaseSlot") or 0) or 0
			local inSlot = tonumber(player:GetAttribute("BaseInSlot") or 0) or 0
			if slotIndex <= 0 or inSlot ~= slotIndex then
				showToast(T("buildLocked"), "warn")
				return
			end
			if isShopOpen then closeShop() end
			if isBaseOpen then baseUI.Close() end
			buildUI.Mode = true
			buildUI.Palette.Visible = true
			buildUI.RefreshPalette()
			buildUI.PaintSelection()
			buildUI.UpdateGhost()
			showToast(T("buildModeOn"), "info")
		else
			buildUI.Mode = false
			buildUI.Palette.Visible = false
			buildUI.ClearGhost()
		end
		buildUI.Button.BackgroundColor3 = buildUI.Mode and Color3.fromRGB(36, 110, 86) or Color3.fromRGB(24, 70, 56)
	end

	buildUI.Toggle = function()
		buildUI.SetMode(not buildUI.Mode)
	end

	buildUI.Place = function()
		if not buildUI.Mode then return end
		local now = os.clock()
		if now - buildUI.LastPlaceAt < 0.12 then return end
		local res = buildUI.ComputeTarget()
		buildUI.LastInfo = res
		if not res then return end
		buildUI.LastPlaceAt = now
		if not res.OK then
			showToast(buildUI.ReasonText(res), "warn")
			return
		end
		if not BuildRemote then
			showToast(T("buildLocked"), "warn")
			return
		end
		if res.Selected == "remove" then
			local target = res.TargetBlock
			BuildRemote:FireServer("remove", target.Type, res.Info.X + target.GX, res.Info.Z + target.GZ, target.Level, 0)
		else
			BuildRemote:FireServer("place", res.Selected, res.X, res.Z, res.Level, res.Rot)
		end
	end

	buildBtn.Activated:Connect(function()
		buildUI.Toggle()
	end)

	-- ⌨️ H = 건축 모드 토글 · R = 90° 회전 · Escape = 닫기 · 마우스 왼쪽 클릭/터치 = 설치·철거
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == Enum.KeyCode.H then
			buildUI.Toggle()
		elseif input.KeyCode == Enum.KeyCode.R then
			if buildUI.Mode then buildUI.Rotate() end
		elseif input.KeyCode == Enum.KeyCode.Escape then
			if buildUI.Mode then buildUI.SetMode(false) end
		elseif buildUI.Mode and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			buildUI.Place()
		end
	end)

	RunService.RenderStepped:Connect(function()
		if buildUI.Mode then
			local okGhost, ghostErr = pcall(buildUI.UpdateGhost)
			if not okGhost then warn("[위험구역] 건축 고스트 갱신 오류:", ghostErr) end
		end
	end)
end

-- ══════════════════════════════════════════════════════════════════════
-- 🌐 [v11] 수동 한/영 전환 버튼 + 즉시 재번역 (3D 글자·홀로그램·프롬프트·HUD·상점 UI)
-- ══════════════════════════════════════════════════════════════════════
do
	local langButton = Instance.new("TextButton")
	langButton.Name = "LangButton"
	langButton.AnchorPoint = Vector2.new(1, 0)
	langButton.Position = UDim2.new(1, -18, 0, 196)
	langButton.Size = UDim2.fromOffset(136, 34)
	langButton.BackgroundColor3 = Color3.fromRGB(30, 46, 74)
	langButton.BackgroundTransparency = 0.08
	langButton.BorderSizePixel = 0
	langButton.AutoButtonColor = true
	langButton.Font = Enum.Font.GothamBold
	langButton.TextSize = 14
	langButton.TextColor3 = Color3.fromRGB(190, 225, 255)
	langButton.Text = T("langButton")
	langButton.Parent = gui
	addCorner(langButton, UDim.new(0, 12))
	addStroke(langButton, Color3.fromRGB(120, 190, 255), 1.5, 0.4)
	buildUI.LangButton = langButton

	local function escapePattern(text)
		return (string.gsub(text, "([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
	end

	local function splitFormatTemplate(template)
		local literals, specs, buf = {}, {}, {}
		local i, n = 1, #template
		while i <= n do
			local c = string.sub(template, i, i)
			if c == "%" then
				local spec = string.match(template, "^%%[%-%d%.]*[%a%%]", i)
				if spec then
					if spec == "%%" then
						table.insert(buf, "%")
					else
						table.insert(literals, table.concat(buf))
						buf = {}
						table.insert(specs, spec)
					end
					i = i + #spec
				else
					table.insert(buf, c)
					i = i + 1
				end
			else
				table.insert(buf, c)
				i = i + 1
			end
		end
		table.insert(literals, table.concat(buf))
		return literals, specs
	end

	local function formatWithSpecs(template, captures)
		local literals, specs = splitFormatTemplate(template)
		local out = { literals[1] }
		for idx, spec in ipairs(specs) do
			local value = captures[idx]
			if value == nil then return nil end
			if spec == "%s" then
				table.insert(out, tostring(value))
			else
				local num = tonumber(value)
				if not num then return nil end
				local ok, formatted = pcall(string.format, spec, num)
				if not ok then return nil end
				table.insert(out, formatted)
			end
			table.insert(out, literals[idx + 1] or "")
		end
		return table.concat(out)
	end

	local function translateText(text)
		if text == nil or text == "" then return nil end
		local exact, formatted = nil, {}
		for _, entry in pairs(TEXT) do
			local oldText = entry[LANG]
			local newText = entry[LANG == "ko" and "en" or "ko"]
			if oldText and newText and oldText ~= newText then
				if oldText == text then
					exact = newText
					break
				end
				if string.find(oldText, "%%") then
					table.insert(formatted, { oldText, newText })
				end
			end
		end
		if exact then return exact end
		for _, pair in ipairs(formatted) do
			local literals, specs = splitFormatTemplate(pair[1])
			local pattern = "^" .. escapePattern(literals[1])
			for idx = 2, #literals do
				pattern = pattern .. (specs[idx - 1] == "%s" and "(.+)" or "([%-%d%.,]+)") .. escapePattern(literals[idx])
			end
			pattern = pattern .. "$"
			local captures = { string.match(text, pattern) }
			if #specs > 0 and #captures == #specs then
				local converted = formatWithSpecs(pair[2], captures)
				if converted then return converted end
			end
		end
		return nil
	end

	local function refreshConfigLabels()
		for key, refs in pairs(upgradeRefs) do
			local config = refs.Config
			if config then
				local displayName = cfgText(config, "DisplayName")
				refs.DisplayName = displayName ~= "" and displayName or key
				refs.Row.NameLabel.Text = refs.DisplayName
				refs.EffectLabels = parseTextList(LANG == "ko" and config:GetAttribute("EffectLabels_ko") or config:GetAttribute("EffectLabels_en"))
			end
		end
		for key, refs in pairs(weaponRefs) do
			local config = refs.Config
			if config then
				refs.DisplayName = cfgText(config, "Name")
				refs.Desc = cfgText(config, "Desc")
				refs.Row.NameLabel.Text = refs.DisplayName
				local rarityLabel = tostring(config:GetAttribute("Rarity_" .. LANG) or refs.Rarity)
				local kind = tostring(config:GetAttribute("Kind") or "ranged")
				refs.Row.LevelLabel.Text = rarityLabel .. " · " .. (kind == "thrown" and T("kindThrown") or T("kindRanged"))
				local damage = tonumber(config:GetAttribute("Damage")) or 0
				local cooldown = tonumber(config:GetAttribute("Cooldown")) or 0
				if kind == "thrown" then
					refs.Row.EffectLabel.Text = T("weaponStatsThrown", damage, tonumber(config:GetAttribute("Radius")) or 0, formatCooldownText(cooldown))
				else
					refs.Row.EffectLabel.Text = T("weaponStats", damage, formatCooldownText(cooldown), tonumber(config:GetAttribute("Range")) or 0)
				end
			end
		end
		for key, refs in pairs(skinRefs) do
			local config = refs.Config
			if config then
				refs.DisplayName = cfgText(config, "Name")
				refs.Row.NameLabel.Text = refs.DisplayName
				refs.Row.LevelLabel.Text = T("skinTag") .. " · " .. refs.Price .. "💎"
				refs.Row.EffectLabel.Text = cfgText(config, "Desc")
			end
		end
		for key, refs in pairs(boosterRefs) do
			local config = refs.Config
			if config then
				refs.DisplayName = cfgText(config, "Name")
				refs.Row.NameLabel.Text = refs.DisplayName
				refs.Row.EffectLabel.Text = cfgText(config, "Desc")
			end
		end
		for key, refs in pairs(productRefs) do
			local config = refs.Config
			if config then
				refs.Row.NameLabel.Text = cfgText(config, "DisplayName")
				refs.Row.LevelLabel.Text = T("productTag")
				refs.Row.EffectLabel.Text = T("productDesc", refs.Gems)
			end
		end
		for key, refs in pairs(passRefs) do
			local config = refs.Config
			if config then
				refs.Row.NameLabel.Text = cfgText(config, "DisplayName")
				refs.Desc = cfgText(config, "Desc")
			end
		end
		if baseUI.Config and baseUI.DefenseRefs then
			for key, refs in pairs(baseUI.DefenseRefs) do
				local config = refs.Config
				if config then
					refs.DisplayName = cfgText(config, "Name")
					if refs.NameLabel then refs.NameLabel.Text = refs.DisplayName end
					refs.EffectLabel.Text = cfgText(config, "Desc")
				end
			end
		end
		if baseUI.RebuildExchangePrices then baseUI.RebuildExchangePrices() end
		if baseUI.gacha and baseUI.gacha.BuildWheel then baseUI.gacha.BuildWheel(baseUI.gacha.wheelKey or "coin") end
		if buildUI.RefreshPalette then buildUI.RefreshPalette() end
	end

	local function migrateGuiTexts()
		for _, d in ipairs(gui:GetDescendants()) do
			if (d.ClassName == "TextLabel" or d.ClassName == "TextButton") and type(d.Text) == "string" and d.Text ~= "" then
				local translated = translateText(d.Text)
				if translated and translated ~= d.Text then
					d.Text = translated
				end
			end
		end
	end

	baseUI.ApplyLanguage = function(newLang)
		if newLang ~= "ko" and newLang ~= "en" then return end
		if newLang == LANG then return end
		-- TEXT 표를 old→new 로 뒤집어 쓰기 위해, 아직 LANG 을 바꾸기 전에 옛 글자를 치환
		migrateGuiTexts()
		LANG = newLang
		if LangRemote then LangRemote:FireServer(LANG) end
		refreshConfigLabels()
		updateZoneUI(false)
		updateBagUI()
		updateCashUI()
		updateMissionsUI()
		setShopTab(openTab)
		if baseUI.Refresh then baseUI.Refresh() end
		scanWorldText()
		scanRankTitles()
		langButton.Text = T("langButton")
		showToast(T("langSwitched"), "info")
	end

	langButton.Activated:Connect(function()
		baseUI.ApplyLanguage(LANG == "ko" and "en" or "ko")
	end)

	-- 서버가 DataStore 에서 저장된 수동 언어 설정(PrefLang)을 불러오면 자동 적용
	player:GetAttributeChangedSignal("PrefLang"):Connect(function()
		local pref = player:GetAttribute("PrefLang")
		if pref == "ko" or pref == "en" then
			baseUI.ApplyLanguage(pref)
		end
	end)
end

-- ※ [1차 수정] 가까이 가면 상점이 자동으로 열리던 기능은 없앴어요!
--    이제 상점·거래소·무료 보급 상자는 ProximityPrompt(E 키/터치)로 직접 열고, 상점은 B 키(🛒 상점 버튼)로도 열 수 있어요.

-- 3D 글자·시세판·랭킹판·전리품 이름표·머리 위 칭호 주기적으로 갱신 (0.4초마다)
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
baseUI.Refresh()
scanWorldText()
scanRankTitles()
showToast(T("welcomeToast"), "info")
