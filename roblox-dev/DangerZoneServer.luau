-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  위험구역 파밍 & 약탈전 — ① 서버 스크립트 (2단계 + 3단계 + 고퀄 맵)   ║
-- ║  붙여넣는 곳 : Explorer → ServerScriptService → Script 하나            ║
-- ║  (종류는 꼭 'Script' ! LocalScript 가 아니에요)                        ║
-- ╚══════════════════════════════════════════════════════════════════════╝
--
--  [이 스크립트가 하는 일]
--   · 구역 판정 — SafeZone 이 DangerZone 보다 항상 우선! (겹쳐 있어도 안전구역은 안전)
--   · 자동 맵 건축(MapBuilder) — 서버 시작 시 Workspace.GeneratedMap 을 코드가 직접 세움
--       안전기지: 펜스·네온 아치 게이트·상점 부스/상인 NPC·3D 실시간 랭킹판·가로등·벤치·
--                 나무·힐링 패드·출입구 안내 화살표
--       위험구역: 컨테이너·폐허 기둥·바위·나무 상자 더미·네온 비컨·경계 말뚝·중앙 보급 플랫폼
--       외곽 배경: 맵 둘레 110~230스터드에 산맥·소나무 숲·성벽/감시탑 + Baseplate 색 정리
--       조명: 재질 변경 + Lighting 분위기(Atmosphere·Bloom·색감 보정·안개)
--       스폰: SafeZone 밖 SpawnLocation 자동 이동 + 캐릭터 즉시 SafeZone 중앙 리스폰
--   · 전리품(코인·보석·황금 유물) 자동 스폰 → 가까이 가면 가방에 자동으로 담김
--   · 위험구역에서만 PvP — 레벨별 검(약탈용 검 → 강철 검 → 사이버 블레이드 → 황금 대검)
--   · 상점 & 업그레이드 4종 (가방·검·이동속도·최대 체력) — 안전구역에서만, 서버 검증
--   · 게임패스(VIP 패스) 4종 — MarketplaceService 연동 (GAMEPASS_IDS 에 숫자 ID만 넣으면 됨!)
--   · 대박 보급 상자 — 45초마다 위험구역 중앙 근처에 낙하, 옆에서 2초 기다리면 개방
--   · 순찰 보스 — 위험구역을 돌아다니며 가까운 플레이어를 공격, 처치 시 전리품 폭발 드랍, 30초 후 리스폰
--   · 실시간 미션 3종 (전리품 줍기 · 안전구역 정산 · 보급 상자/보스) — 완료하면 자동 보상
--   · 누적 정산 코인에 따라 칭호 승급 (초보 약탈자 → 숙련 사냥꾼 → 강철 전사 → 위험구역 제왕)
--   · DataStore 저장 (보유 코인 + 업그레이드 레벨 + 누적 정산) — Studio 에서 저장이 꺼져 있어도 OK
--   · 한국어 / English 자동 지원 — player.LocaleId 가 ko 로 시작하면 한국어, 아니면 English
--
--  [Workspace 에 필요한 것] — 이름은 대소문자·철자까지 똑같이, Workspace 바로 아래에!
--   • SafeZone   (Part)   : 안전구역 바닥 (초록)
--   • DangerZone (Part)   : 위험구역 바닥 (빨강)
--   • LootSpawns (Folder) : (선택) 전리품이 생길 자리 표시용 Part 들을 넣는 폴더
--                           (폴더가 없거나 비어 있으면 위험구역 안에 자동으로 랜덤 스폰돼요)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Workspace = workspace

local MarketplaceService = nil
local okMarket, marketOrErr = pcall(function()
	return game:GetService("MarketplaceService")
end)
if okMarket then
	MarketplaceService = marketOrErr
end

-- ══════════════════════════════════════════════════════════════════════
-- ⚙️ 1. 설정값 — 여기 숫자만 바꾸면 게임 밸런스가 바뀝니다
-- ══════════════════════════════════════════════════════════════════════
local MAX_BAG_SLOTS         = 10    -- 기본 가방 칸 수 (Lv1) (HUD 에 "3 / 10" 으로 표시)
local PICKUP_RADIUS         = 6     -- 이 거리(스터드) 안으로 오면 자동으로 줍기
local LOOT_SPAWN_INTERVAL   = 3     -- 몇 초마다 전리품을 새로 뽑을지
local LOOT_PER_SPAWN_TICK   = 2     -- 한 번 뽑을 때 몇 개나 생길지
local MAX_LOOT_ON_FIELD     = 24    -- 바닥에 동시에 존재할 수 있는 전리품 최대 개수
local DROPPED_LOOT_LIFETIME = 120   -- 죽어서 떨어진 전리품이 사라지기까지 걸리는 시간(초)

local ATTACK_RANGE          = 9     -- 검 Lv1 공격 사거리(스터드)
local ATTACK_DAMAGE         = 22    -- 검 Lv1 1방 데미지 (체력 100 → 5방에 쓰러짐)
local ATTACK_COOLDOWN       = 0.6   -- 검 Lv1 공격 쿨다운(초)
local DASH_COOLDOWN         = 2.5   -- 대시 쿨다운(초) — 클라이언트가 이 값을 읽어요

local RESPAWN_TIME          = 3     -- 죽은 뒤 다시 살아나기까지(초)

-- 전리품 종류 (Value = 정산되는 코인, Weight = 나올 확률 가중치, Shape·Size = 생김새)
local LOOT_TYPES = {
	{ Key = "coin",  Name = "코인",      Name_en = "Coin",        Value = 10,  Weight = 60, Color = Color3.fromRGB(255, 200, 40),  Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 2.0, 2.0) },
	{ Key = "gem",   Name = "보석",      Name_en = "Gem",         Value = 50,  Weight = 30, Color = Color3.fromRGB(80, 210, 255),  Shape = Enum.PartType.Ball,     Size = Vector3.new(1.6, 1.6, 1.6) },
	{ Key = "relic", Name = "황금 유물", Name_en = "Golden Relic", Value = 200, Weight = 10, Color = Color3.fromRGB(255, 90, 200),  Shape = Enum.PartType.Block,    Size = Vector3.new(1.8, 1.8, 1.8) },
}
local LOOT_TYPE_BY_KEY = {}
local TOTAL_WEIGHT = 0
for _, lootType in ipairs(LOOT_TYPES) do
	LOOT_TYPE_BY_KEY[lootType.Key] = lootType
	TOTAL_WEIGHT = TOTAL_WEIGHT + lootType.Weight
end

local SWORD_NAME = "약탈용 검"   -- Lv1 검 이름 (UPGRADES.sword.Names_ko[1] 과 같은 이름)

-- ══════════════════════════════════════════════════════════════════════
-- 🛒 [2단계] 상점 · 업그레이드 설정 — 여기 숫자만 바꾸면 가격·효과가 바뀝니다
-- ══════════════════════════════════════════════════════════════════════
local UPGRADE_ORDER = { "bag", "sword", "speed", "health" }

local UPGRADES = {
	bag = {
		Icon = "🎒",
		DisplayName_ko = "가방 크기 확장",
		DisplayName_en = "Bag Capacity",
		Desc_ko = "전리품을 더 많이 담을 수 있는 가방이 돼요",
		Desc_en = "Carry more loot before you have to run home",
		MaxLevel = 5,
		Effects = { MAX_BAG_SLOTS, 15, 22, 32, 45 },
		EffectLabels_ko = { "10칸", "15칸", "22칸", "32칸", "45칸" },
		EffectLabels_en = { "10 slots", "15 slots", "22 slots", "32 slots", "45 slots" },
		Prices = { 150, 400, 900, 1800 },
	},
	sword = {
		Icon = "⚔️",
		DisplayName_ko = "검 업그레이드",
		DisplayName_en = "Sword Upgrade",
		Desc_ko = "강철 검 → 사이버 블레이드 → 황금 대검 순서로 강해져요",
		Desc_en = "Steel Sword → Cyber Blade → Golden Greatsword",
		MaxLevel = 4,
		Effects = { ATTACK_DAMAGE, 28, 35, 45 },
		EffectLabels_ko = { "22뎀", "28뎀 · 사거리↑", "35뎀 · 쿨다운↓", "45뎀 · 황금 이펙트" },
		EffectLabels_en = { "22 dmg", "28 dmg · +Range", "35 dmg · -Cooldown", "45 dmg · Golden FX" },
		Names_ko = { SWORD_NAME, "강철 검", "사이버 블레이드", "황금 대검" },
		Names_en = { "Loot Sword", "Steel Sword", "Cyber Blade", "Golden Greatsword" },
		Ranges = { ATTACK_RANGE, 11, 11, 12 },
		Cooldowns = { ATTACK_COOLDOWN, ATTACK_COOLDOWN, 0.42, 0.42 },
		Colors = {
			Color3.fromRGB(255, 235, 160),
			Color3.fromRGB(205, 225, 245),
			Color3.fromRGB(120, 240, 255),
			Color3.fromRGB(255, 210, 60),
		},
		Thicknesses = { 0.35, 0.45, 0.42, 0.72 },
		Prices = { 300, 800, 2000 },
	},
	speed = {
		Icon = "👟",
		DisplayName_ko = "이동속도 강화",
		DisplayName_en = "Move Speed",
		Desc_ko = "더 빠르게 달려서 도망치거나 추격할 수 있어요",
		Desc_en = "Run faster to escape or chase down rivals",
		MaxLevel = 5,
		Effects = { 16, 18, 20, 22, 24 },
		EffectLabels_ko = { "16", "18", "20", "22", "24" },
		EffectLabels_en = { "16", "18", "20", "22", "24" },
		Prices = { 200, 500, 1100, 2200 },
	},
	health = {
		Icon = "❤️",
		DisplayName_ko = "최대 체력 강화",
		DisplayName_en = "Max Health",
		Desc_ko = "체력이 올라가서 더 오래 버틸 수 있어요",
		Desc_en = "More health so you can survive longer fights",
		MaxLevel = 5,
		Effects = { 100, 120, 145, 175, 210 },
		EffectLabels_ko = { "100", "120", "145", "175", "210" },
		EffectLabels_en = { "100", "120", "145", "175", "210" },
		Prices = { 200, 500, 1100, 2200 },
	},
}

local LEVEL_ATTRIBUTES = { bag = "BagLevel", sword = "SwordLevel", speed = "SpeedLevel", health = "HealthLevel" }

-- ══════════════════════════════════════════════════════════════════════
-- 💎 [3단계] 게임패스(VIP 패스) 설정 — 로블록스 크리에이터 대시보드에서 만든
--   게임패스의 '숫자 ID'를 아래 4곳에 넣으면 로벅스 결제가 바로 열려요!
--   0 으로 두면 결제 대신 "게임패스 ID를 넣으면 로벅스 결제가 열려요" 안내만 떠요.
-- ══════════════════════════════════════════════════════════════════════
local GAMEPASS_IDS = {
	bag2x     = 0,   -- ① 가방 2배 패스  (가방 칸 수 × 2, 업그레이드 칸에도 2배!)
	cash2x    = 0,   -- ② 코인 2배 패스  (안전구역 정산 코인 × 2!)
	protect   = 0,   -- ③ 전리품 보호권 패스 (쓰러져도 가장 비싼 전리품 1개 보호!)
	superDash = 0,   -- ④ 슈퍼 대시 패스  (대시 쿨다운 절반: 2.5초 → 1.25초!)
}
local GAMEPASS_ORDER = { "bag2x", "cash2x", "protect", "superDash" }
local GAMEPASS_INFO = {
	bag2x = {
		Icon = "🎒",
		DisplayName_ko = "가방 2배 패스",
		DisplayName_en = "2x Bag Pass",
		Desc_ko = "가방 칸 수가 2배로 늘어나요! (가방 업그레이드 칸에도 2배 적용)",
		Desc_en = "Doubles your bag capacity (stacks with Bag upgrades!)",
	},
	cash2x = {
		Icon = "💰",
		DisplayName_ko = "코인 2배 패스",
		DisplayName_en = "2x Coins Pass",
		Desc_ko = "안전구역 정산 때 받는 코인이 2배!",
		Desc_en = "Double coins whenever you settle in the Safe Zone!",
	},
	protect = {
		Icon = "🛡️",
		DisplayName_ko = "전리품 보호권 패스",
		DisplayName_en = "Loot Shield Pass",
		Desc_ko = "쓰러져도 가장 비싼 전리품 1개는 안 떨어져요!",
		Desc_en = "Keep your most valuable item when you go down!",
	},
	superDash = {
		Icon = "⚡",
		DisplayName_ko = "슈퍼 대시 패스",
		DisplayName_en = "Super Dash Pass",
		Desc_ko = "대시 쿨다운이 절반(1.25초)으로 줄어요!",
		Desc_en = "Halves your dash cooldown (1.25s)!",
	},
}

-- ══════════════════════════════════════════════════════════════════════
-- 📦 [2단계] 대박 보급 상자 설정
-- ══════════════════════════════════════════════════════════════════════
local SUPPLY_DROP_INTERVAL    = 45    -- 몇 초마다 대박 보급 상자가 떨어질지
local SUPPLY_DROP_WARN_TIME   = 5     -- 떨어지기 몇 초 전에 미리 알릴지
local SUPPLY_DROP_OPEN_TIME   = 2     -- 상자 옆에서 몇 초 기다리면 열리는지
local SUPPLY_DROP_RADIUS      = 7     -- 이 거리(스터드) 안에 있으면 열기 시작
local SUPPLY_DROP_LIFETIME    = 30    -- 떨어진 상자가 사라지기까지(초)
local SUPPLY_DROP_FALL_SPEED  = 60    -- 떨어지는 속도(스터드/초)
local SUPPLY_DROP_FALL_HEIGHT = 36    -- 하늘 몇 스터드 위에서 떨어뜨릴지
local SUPPLY_DROP_COINS       = 500   -- 열면 바로 받는 코인
local SUPPLY_DROP_GEMS        = 2     -- 열면 가방에 담기는 보석 개수 (가방이 꽉 차면 보석당 50코인으로 대체)
local SUPPLY_PLATFORM_HEIGHT  = 0.3   -- 위험구역 중앙 보급 플랫폼 높이

-- ══════════════════════════════════════════════════════════════════════
-- 🤖 [3단계] 위험구역 순찰 보스 설정
-- ══════════════════════════════════════════════════════════════════════
local BOSS_MAX_HEALTH   = 180   -- 보스 체력 (Lv1 검 22뎀 → 9방, 황금 대검 45뎀 → 4방)
local BOSS_DAMAGE       = 12    -- 보스가 플레이어를 칠 때 데미지
local BOSS_ATTACK_RANGE = 5.5   -- 보스 공격 사거리(스터드)
local BOSS_ATTACK_COOLDOWN = 1.2 -- 보스 공격 쿨다운(초)
local BOSS_AGGRO_RANGE  = 26    -- 이 거리 안의 플레이어를 쫓아옴
local BOSS_MOVE_SPEED   = 8     -- 보스 이동 속도(스터드/초)
local BOSS_RESPAWN_TIME = 30    -- 처치 후 다시 나타나기까지(초)
local BOSS_LOOT_LIFETIME = 60   -- 보스가 떨어뜨린 전리품이 사라지기까지(초)
local BOSS_LOOT_DROPS = { "relic", "relic", "relic", "relic", "gem", "gem", "gem", "coin" }

-- ══════════════════════════════════════════════════════════════════════
-- 🎯 [3단계] 실시간 미션 3종 (반복·단계형 — 완료할수록 보상이 커져요!)
-- ══════════════════════════════════════════════════════════════════════
local MISSION_DEFS = {
	{ Key = "loot",   BaseTarget = 5,   BaseReward = 150, RewardStep = 50 },   -- 전리품 5개 줍기
	{ Key = "settle", BaseTarget = 300, BaseReward = 250, RewardStep = 100 },  -- 안전구역에 300 코인 정산
	{ Key = "event",  BaseTarget = 1,   BaseReward = 500, RewardStep = 150 },  -- 보급 상자 열기 / 보스 처치
}

-- ══════════════════════════════════════════════════════════════════════
-- 🏅 [3단계] 누적 정산 코인 칭호 (랭크)
-- ══════════════════════════════════════════════════════════════════════
local RANK_THRESHOLDS = { 0, 1000, 5000, 15000 }   -- 1:초보 약탈자 2:숙련 사냥꾼 3:강철 전사 4:위험구역 제왕
local RANKING_TOP = 8                              -- 3D 랭킹판에 보여 줄 순위 인원 수 (TOP 8)

-- ══════════════════════════════════════════════════════════════════════
-- 🌐 서버 메시지 다국어 테이블 (ko / en) — player.LocaleId 가 ko 면 한국어!
-- ══════════════════════════════════════════════════════════════════════
local LocaleText = {
	zoneDangerEnter   = { ko = "위험구역 진입! 이제 다른 플레이어를 공격할 수 있어요.", en = "Danger Zone entered! PvP is now ON." },
	settleDone        = { ko = "정산 완료! 전리품 %d개 → +%s 코인", en = "Settled! %d items → +%s coins" },
	settleDouble      = { ko = "정산 완료! 전리품 %d개 → +%s 코인 (💰 코인 2배 패스 적용!)", en = "Settled! %d items → +%s coins (💰 2x Coins Pass applied!)" },
	bagFull           = { ko = "가방이 가득 찼어요! 안전구역으로 돌아가 정산하세요.", en = "Bag is full! Return to the Safe Zone to settle." },
	deathDrop         = { ko = "쓰러졌어요! 가방의 전리품 %d개(%s 코인)를 바닥에 떨어뜨렸어요.", en = "You went down! Dropped %d items (%s coins) from your bag." },
	deathProtected    = { ko = "🛡️ 전리품 보호권 패스로 가장 비싼 전리품 1개는 지켰어요!", en = "🛡️ Loot Shield Pass protected your most valuable item!" },
	savedCashLoaded   = { ko = "지난번 보유 코인 %s 코인을 불러왔어요.", en = "Loaded your saved %s coins." },
	dataStoreOff      = { ko = "저장 기능(DataStore)이 꺼져 있어 이번 판 기록은 저장되지 않아요. (가이드 7단계 참고)", en = "DataStore is off, so progress won't be saved this session. (See guide step 7)" },
	missingZoneParts  = { ko = "Workspace 에 %s 파트가 없어요! 가이드 2~3단계를 확인해 주세요.", en = "Workspace is missing %s! Check guide steps 2–3." },
	shopSafeOnly      = { ko = "안전구역에서만 구매할 수 있어요!", en = "You can only buy in the Safe Zone!" },
	shopMaxLevel      = { ko = "%s 은(는) 이미 최대 레벨이에요!", en = "%s is already at max level!" },
	shopNotEnough     = { ko = "코인이 부족해요! %s Lv%d → %s 코인 필요", en = "Not enough coins! %s Lv%d → %s coins needed" },
	shopBought        = { ko = "✅ %s Lv%d 달성! (-%s 코인)", en = "✅ %s Lv%d unlocked! (-%s coins)" },
	passIdMissing     = { ko = "게임패스 ID를 넣으면 로벅스 결제가 열려요! (서버 스크립트 맨 위 GAMEPASS_IDS)", en = "Game Pass ID not set yet — Robux purchase opens once you add the ID! (GAMEPASS_IDS at the top of the server script)" },
	passAlreadyOwned  = { ko = "이미 보유 중인 패스예요!", en = "You already own this pass!" },
	passPurchased     = { ko = "🎉 %s 구매 완료! 혜택이 바로 적용돼요.", en = "🎉 %s purchased! Your perk is active now." },
	passPromptFail    = { ko = "결제 창을 열지 못했어요. 잠시 후 다시 시도해 주세요.", en = "Couldn't open the purchase prompt. Please try again." },
	supplyWarn        = { ko = "📦 %d초 뒤 위험구역 중앙에 대박 보급 상자가 떨어져요!", en = "📦 A mega supply drop lands at the Danger Zone center in %d seconds!" },
	supplyLanded      = { ko = "📦 보급 상자가 내려왔어요! 위험구역 중앙으로 달려가세요!", en = "📦 Supply drop landed! Rush to the Danger Zone center!" },
	supplyExpired     = { ko = "📦 보급 상자가 사라졌어요. 다음 보급을 기다려 주세요!", en = "📦 The supply drop expired. Wait for the next one!" },
	supplyOpenedAll   = { ko = "📦 %s 님이 보급 상자를 열었어요! (+%s 코인)", en = "📦 %s opened the supply drop! (+%s coins)" },
	supplyOpenedGems  = { ko = "📦 보급 상자 개방! +%s 코인 · 보석 %d개", en = "📦 Supply drop opened! +%s coins · %d gems" },
	supplyOpenedFull  = { ko = "📦 보급 상자 개방! +%s 코인 (가방이 가득 차서 보석은 코인으로!)", en = "📦 Supply drop opened! +%s coins (bag was full, gems converted to coins!)" },
	missionComplete   = { ko = "🎯 미션 완료! %s → +%s 코인", en = "🎯 Mission complete! %s → +%s coins" },
	mission_loot      = { ko = "전리품 %d개 모으기", en = "Collect %d loot items" },
	mission_settle    = { ko = "안전구역에 %s 코인 정산하기", en = "Settle %s coins in the Safe Zone" },
	mission_event     = { ko = "보급 상자 열기 · 보스 처치", en = "Open a supply drop or defeat the boss" },
	rankUp            = { ko = "🏅 칭호 승급! %s", en = "🏅 Rank up! %s" },
	rank1             = { ko = "초보 약탈자", en = "Rookie" },
	rank2             = { ko = "숙련 사냥꾼", en = "Hunter" },
	rank3             = { ko = "강철 전사", en = "Knight" },
	rank4             = { ko = "위험구역 제왕", en = "Overlord" },
	bossName          = { ko = "위험구역 순찰 보스", en = "Danger Zone Patrol Boss" },
	bossSpawn         = { ko = "🤖 위험구역 순찰 보스가 다시 나타났어요!", en = "🤖 The Danger Zone patrol boss is back!" },
	bossKilled        = { ko = "🤖 %s 님이 순찰 보스를 처치했어요! 전리품이 바닥에 쏟아졌어요!", en = "🤖 %s defeated the patrol boss! Loot is scattered on the ground!" },
	bossKilledMe      = { ko = "🤖 보스 처치! 주변에 떨어진 전리품을 주워 가세요!", en = "🤖 Boss defeated! Grab the loot scattered around you!" },
}

-- ══════════════════════════════════════════════════════════════════════
-- 🌐 언어 판정 도우미 — ko 로 시작하면 한국어, 그 외는 English
-- ══════════════════════════════════════════════════════════════════════
local function getLocale(player)
	local raw = ""
	if player then
		local ok, value = pcall(function()
			return player.LocaleId
		end)
		if ok and value ~= nil then
			raw = tostring(value)
		end
	end
	if raw == "" then
		return "ko"
	end
	if string.sub(string.lower(raw), 1, 2) == "ko" then
		return "ko"
	end
	return "en"
end

local function T(player, key, ...)
	local entry = LocaleText[key]
	local lang = getLocale(player)
	local value = key
	if entry then
		value = entry[lang] or entry.en or entry.ko or key
	end
	if select("#", ...) > 0 then
		local ok, formatted = pcall(string.format, value, ...)
		if ok then
			return formatted
		end
	end
	return value
end

-- ══════════════════════════════════════════════════════════════════════
-- 📡 2. RemoteEvent 4개를 코드로 자동 생성 (직접 만들 필요 없음!)
--   DZ_Attack : 클라이언트 → 서버 (공격 요청)
--   DZ_Notify : 서버 → 클라이언트 (화면에 잠깐 뜨는 메시지)
--   DZ_Swing  : 서버 → 클라이언트 (공격이 맞았는지 알려 줌)
--   DZ_Shop   : 클라이언트 → 서버 (상점 업그레이드 / 게임패스 구매 요청)
-- ══════════════════════════════════════════════════════════════════════
local function getOrCreateRemote(remoteName)
	local remote = ReplicatedStorage:FindFirstChild(remoteName)
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = remoteName
		remote.Parent = ReplicatedStorage
	end
	return remote
end

local AttackRemote = getOrCreateRemote("DZ_Attack")
local NotifyRemote = getOrCreateRemote("DZ_Notify")
local SwingRemote  = getOrCreateRemote("DZ_Swing")
local ShopRemote   = getOrCreateRemote("DZ_Shop")

-- ══════════════════════════════════════════════════════════════════════
-- 🧰 3. 작은 도우미 함수들
-- ══════════════════════════════════════════════════════════════════════
-- 12345 → "12,345" 로 보기 좋게
local function formatNumber(amount)
	local text = tostring(math.floor(tonumber(amount) or 0))
	local grouped = string.gsub(string.reverse(text), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(grouped), "^,", ""))
end

-- 플레이어 화면에 메시지 띄우기 (kind = "info" | "good" | "warn" | "bad" | "event")
local function notify(player, message, kind)
	NotifyRemote:FireClient(player, message, kind or "info")
end

-- 모든 플레이어에게 각자의 언어로 같은 안내 띄우기
local function notifyAll(key, kind, ...)
	for _, player in ipairs(Players:GetPlayers()) do
		notify(player, T(player, key, ...), kind)
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 💾 4. DataStore (보유 코인 + 업그레이드 레벨 + 누적 정산 저장)
--    Studio 에서 저장 기능이 꺼져 있어도 게임은 정상 동작!
-- ══════════════════════════════════════════════════════════════════════
local okStore, saveStoreOrErr = pcall(function()
	return DataStoreService:GetDataStore("DangerZoneCash_v1")
end)
local saveStore = okStore and saveStoreOrErr or nil
if not okStore then
	warn("[위험구역] 아직 게시(Publish) 전이라 저장 기능(DataStore) 없이 테스트 모드로 실행해요:", saveStoreOrErr)
end

local Bags = {}             -- [player] = { { Key = "coin", Value = 10 }, ... } 가방 속 미정산 전리품
local Cash = {}             -- [player] = 보유 코인 숫자
local UpgradeLevels = {}    -- [player] = { bag = 1, sword = 1, speed = 1, health = 1 }  (2단계)
local TotalEarned = {}      -- [player] = 지금까지 안전구역에서 정산한 누적 코인 (칭호용)
local Missions = {}         -- [player] = { loot = { Progress, Tier }, ... } (3단계)
local GamepassOwned = {}    -- [player] = { bag2x = false, cash2x = false, protect = false, superDash = false }
local DataLoaded = {}       -- [player] = DataStore 불러오기를 시도했는지
local DataOk = {}           -- [player] = DataStore 를 쓸 수 있는지 (불러오기 성공 여부)
local ZoneStates = {}       -- [player] = "safe" | "danger" | "outside"
local LastAttack = {}       -- [player] = 마지막 공격 시각 (서버 쿨다운용)
local LastBagFullWarn = {}  -- [player] = 마지막 "가방 가득" 안내 시각
local ActiveLoot = {}       -- [Part] = { Type = lootType, BasePos = Vector3, Spin = number, ExpiresAt = number? }
local ObstacleParts = {}    -- [Part] = true (전리품이 겹치지 않게 피해야 할 위험구역 장애물 목록)
local GeneratedMap = nil    -- Workspace.GeneratedMap
local RankingBoard = nil    -- 안전기지 3D 랭킹판 Part
local HealPad = nil         -- 안전기지 힐링 패드 Part
local SupplyPlatform = nil  -- 위험구역 중앙 보급 플랫폼 Part
local ShopBoothPart = nil   -- 안전기지 상점 카운터 Part (클라이언트가 가까이 가면 상점을 열어요)

local function setupLeaderstats(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local cashValue = Instance.new("IntValue")
	cashValue.Name = "Cash"
	cashValue.Value = 0
	cashValue.Parent = leaderstats

	local rankValue = Instance.new("StringValue")
	rankValue.Name = "Rank"
	rankValue.Value = ""
	rankValue.Parent = leaderstats

	leaderstats.Parent = player
end

-- 보유 코인을 HUD용 Attribute + leaderstats(Cash) 에 동시에 반영
local function pushCash(player)
	local amount = Cash[player] or 0
	player:SetAttribute("Cash", amount)
	local leaderstats = player:FindFirstChild("leaderstats")
	local cashValue = leaderstats and leaderstats:FindFirstChild("Cash")
	if cashValue then
		cashValue.Value = amount
	end
end

local function defaultUpgradeLevels()
	return { bag = 1, sword = 1, speed = 1, health = 1 }
end

local function getUpgradeLevel(player, key)
	local levels = UpgradeLevels[player]
	return levels and levels[key] or 1
end

local function sanitizeUpgradeLevel(key, value)
	local def = UPGRADES[key]
	if not def then return 1 end
	return math.clamp(math.floor(tonumber(value) or 1), 1, def.MaxLevel)
end

-- 현재 검 스탯 (레벨별로 이름·데미지·사거리·쿨다운·색·굵기) — 이름은 플레이어 언어로!
local function getSwordStats(player)
	local level = math.clamp(getUpgradeLevel(player, "sword"), 1, UPGRADES.sword.MaxLevel)
	local lang = getLocale(player)
	local names = (lang == "ko") and UPGRADES.sword.Names_ko or UPGRADES.sword.Names_en
	return {
		Level = level,
		Name = names[level],
		Damage = UPGRADES.sword.Effects[level],
		Range = UPGRADES.sword.Ranges[level],
		Cooldown = UPGRADES.sword.Cooldowns[level],
		Color = UPGRADES.sword.Colors[level],
		Thickness = UPGRADES.sword.Thicknesses[level],
	}
end

local function getMaxHealth(player)
	local level = math.clamp(getUpgradeLevel(player, "health"), 1, UPGRADES.health.MaxLevel)
	return UPGRADES.health.Effects[level]
end

local function getWalkSpeed(player)
	local level = math.clamp(getUpgradeLevel(player, "speed"), 1, UPGRADES.speed.MaxLevel)
	return UPGRADES.speed.Effects[level]
end

local function getRankTier(totalEarned)
	local tier = 1
	for index, threshold in ipairs(RANK_THRESHOLDS) do
		if (totalEarned or 0) >= threshold then
			tier = index
		end
	end
	return tier
end

local function getLocalizedUpgradeName(player, key)
	local def = UPGRADES[key]
	if not def then return tostring(key) end
	local lang = getLocale(player)
	return def["DisplayName_" .. lang] or def.DisplayName_ko or def.DisplayName_en or key
end

-- 보유 코인 + 업그레이드 레벨 + 누적 정산을 한 번에 저장 (2·3단계)
local function savePlayerData(player)
	if not saveStore or not DataLoaded[player] or not DataOk[player] then
		return
	end
	local levels = UpgradeLevels[player] or defaultUpgradeLevels()
	local data = {
		Cash = Cash[player] or 0,
		TotalEarned = TotalEarned[player] or 0,
		Upgrades = {
			bag = levels.bag or 1,
			sword = levels.sword or 1,
			speed = levels.speed or 1,
			health = levels.health or 1,
		},
	}
	local ok, err = pcall(function()
		saveStore:SetAsync("save_" .. tostring(player.UserId), data)
	end)
	if not ok then
		warn("[위험구역] 저장 실패:", err)
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 💎 4-2. 게임패스 보유 여부 확인 (MarketplaceService)
-- ══════════════════════════════════════════════════════════════════════
local function playerOwnsPass(player, key)
	local owned = GamepassOwned[player]
	return owned ~= nil and owned[key] == true
end

local function refreshGamepassOwnership(player)
	if not GamepassOwned[player] then
		GamepassOwned[player] = { bag2x = false, cash2x = false, protect = false, superDash = false }
	end
	local owned = GamepassOwned[player]
	for _, key in ipairs(GAMEPASS_ORDER) do
		local passId = GAMEPASS_IDS[key] or 0
		local isOwned = false
		if passId > 0 and MarketplaceService then
			local ok, result = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
			end)
			if ok and result then
				isOwned = true
			end
		end
		owned[key] = isOwned
		player:SetAttribute("Pass_" .. key, isOwned)
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🛒 5. [게임패스 붙이는 곳] — 4가지 혜택이 실제로 연결돼 있어요!
--    (GAMEPASS_IDS 맨 위 4개 숫자만 바꾸면 됩니다)
-- ══════════════════════════════════════════════════════════════════════
-- ★★★ [게임패스 붙이는 곳 ①] 가방 2배 게임패스 ★★★
local function getBagCapacity(player)
	local level = math.clamp(getUpgradeLevel(player, "bag"), 1, UPGRADES.bag.MaxLevel)
	local capacity = UPGRADES.bag.Effects[level] or MAX_BAG_SLOTS
	if playerOwnsPass(player, "bag2x") then
		capacity = capacity * 2
	end
	return capacity
end

-- ★★★ [게임패스 붙이는 곳 ②] 코인 2배 게임패스 ★★★
local function getCashMultiplier(player)
	if playerOwnsPass(player, "cash2x") then
		return 2
	end
	return 1
end

-- ★★★ [게임패스 붙이는 곳 ③] 사망 시 아이템 보호권 ★★★
--   쓰러졌을 때 '가장 비싼 아이템 N개'는 안 떨어뜨리고 가방에 남겨 줍니다.
local function getProtectedItemCount(player)
	if playerOwnsPass(player, "protect") then
		return 1
	end
	return 0
end

-- ★★★ [게임패스 붙이는 곳 ④] 대시 쿨다운 단축 / 이속 부스트 ★★★
--   클라이언트 스크립트가 player:GetAttribute("DashCooldown") 값을 그대로 씁니다.
local function getDashCooldown(player)
	if playerOwnsPass(player, "superDash") then
		return DASH_COOLDOWN * 0.5
	end
	return DASH_COOLDOWN
end

-- ══════════════════════════════════════════════════════════════════════
-- 🎒 6. 가방(Bag) 도우미
-- ══════════════════════════════════════════════════════════════════════
local function getBag(player)
	local bag = Bags[player]
	if not bag then
		bag = {}
		Bags[player] = bag
	end
	return bag
end

local function getBagTotalValue(bag)
	local total = 0
	for _, item in ipairs(bag) do
		total = total + (item.Value or 0)
	end
	return total
end

-- 가방 상태를 HUD 가 읽는 Attribute 로 올림 (BagCount / BagMax / BagValue)
local function pushBag(player)
	local bag = getBag(player)
	local capacity = getBagCapacity(player)
	player:SetAttribute("BagCount", #bag)
	player:SetAttribute("BagMax", capacity)
	player:SetAttribute("BagValue", getBagTotalValue(bag))
end

-- 업그레이드 레벨·스탯을 HUD/상점 UI 가 읽는 Attribute 로 올림 (2단계)
local function pushUpgradeAttributes(player)
	local levels = UpgradeLevels[player] or defaultUpgradeLevels()
	local swordStats = getSwordStats(player)
	player:SetAttribute("BagLevel", levels.bag or 1)
	player:SetAttribute("SwordLevel", levels.sword or 1)
	player:SetAttribute("SpeedLevel", levels.speed or 1)
	player:SetAttribute("HealthLevel", levels.health or 1)
	player:SetAttribute("AttackDamage", swordStats.Damage)
	player:SetAttribute("AttackRange", swordStats.Range)
	player:SetAttribute("AttackCooldown", swordStats.Cooldown)
	player:SetAttribute("WalkSpeed", getWalkSpeed(player))
	player:SetAttribute("MaxHealth", getMaxHealth(player))
end

-- 게임패스 혜택을 즉시 캐릭터/Attribute 에 반영 (3단계)
local function applyGamepassesToPlayer(player)
	pushBag(player)
	pushUpgradeAttributes(player)
	player:SetAttribute("DashCooldown", getDashCooldown(player))
end

-- ══════════════════════════════════════════════════════════════════════
-- 🟩🟥 7. 구역 판정 — SafeZone / DangerZone 파트의 위치·크기를 그대로 사용
--    ※ SafeZone 이 항상 DangerZone 보다 우선! (두 파트가 겹쳐 있어도 안전)
-- ══════════════════════════════════════════════════════════════════════
-- Workspace 바로 아래에서 이름이 정확히 zoneName 인 BasePart 를 찾음
local function getZonePart(zoneName)
	local part = Workspace:FindFirstChild(zoneName)
	if part and part:IsA("BasePart") then
		part.Anchored = true   -- 플레이를 눌러도 파트가 떨어지지 않게 자동 고정
		return part
	end
	return nil
end

-- 발밑(파트) 기준으로 위아래 여유를 넉넉히 줘서 점프해도 같은 구역으로 인정
local function isInsideZone(zonePart, position)
	if not zonePart or not zonePart.Parent then
		return false
	end
	local localPoint = zonePart.CFrame:PointToObjectSpace(position)
	local halfSize = zonePart.Size * 0.5
	return math.abs(localPoint.X) <= halfSize.X
		and math.abs(localPoint.Z) <= halfSize.Z
		and localPoint.Y >= -halfSize.Y - 4
		and localPoint.Y <= halfSize.Y + 14
end

-- XZ 평면에서 점과 구역 사각형 사이의 거리 (구역 안이면 0)
local function distanceToZoneXZ(zonePart, position)
	local localPoint = zonePart.CFrame:PointToObjectSpace(position)
	local halfSize = zonePart.Size * 0.5
	local dx = math.max(math.abs(localPoint.X) - halfSize.X, 0)
	local dz = math.max(math.abs(localPoint.Z) - halfSize.Z, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- ── 안전구역 / 위험구역 바닥 재질·높이 보정 (Z-파이팅 방지) ──
local function prepareZones()
	local safeZone = getZonePart("SafeZone")
	local dangerZone = getZonePart("DangerZone")
	if safeZone then
		safeZone.Material = Enum.Material.Grass
		safeZone.Color = Color3.fromRGB(92, 158, 110)
	end
	if dangerZone then
		dangerZone.Material = Enum.Material.CrackedLava
		dangerZone.Color = Color3.fromRGB(96, 44, 44)
	end
	if safeZone and dangerZone then
		local dx = math.abs(safeZone.Position.X - dangerZone.Position.X)
		local dz = math.abs(safeZone.Position.Z - dangerZone.Position.Z)
		local overlapX = dx < (safeZone.Size.X + dangerZone.Size.X) * 0.5
		local overlapZ = dz < (safeZone.Size.Z + dangerZone.Size.Z) * 0.5
		if overlapX and overlapZ then
			-- 두 파트가 겹치면 SafeZone 을 DangerZone 보다 살짝(0.2스터드) 위로 올림
			local targetY = dangerZone.Position.Y + 0.2
			if safeZone.Position.Y < targetY then
				safeZone.Position = Vector3.new(safeZone.Position.X, targetY, safeZone.Position.Z)
			end
		end
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🏗 7-2. 자동 맵 건축 (MapBuilder) — Workspace.GeneratedMap 을 통째로 자동 생성
-- ══════════════════════════════════════════════════════════════════════
local function newMapPart(parent, name, size, cframe, color, material, opts)
	opts = opts or {}
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if opts.rotation then
		part.CFrame = cframe * CFrame.Angles(0, math.rad(opts.rotation), 0)
	end
	if opts.tiltZ then
		part.CFrame = part.CFrame * CFrame.Angles(0, 0, math.rad(opts.tiltZ))
	end
	if opts.transparency then part.Transparency = opts.transparency end
	if opts.canCollide == false then part.CanCollide = false end
	if opts.canQuery == false then part.CanQuery = false end
	if opts.canTouch == false then part.CanTouch = false end
	if opts.castShadow == false then part.CastShadow = false end
	if opts.shape then part.Shape = opts.shape end
	part.Parent = parent
	return part
end

local function addPointLight(parent, color, brightness, range)
	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Color = color
	light.Brightness = brightness or 2
	light.Range = range or 20
	light.Parent = parent
	return light
end

-- 조명·분위기 (Atmosphere + Bloom + 색감 보정)
local function applyLightingAtmosphere()
	local ok, Lighting = pcall(function()
		return game:GetService("Lighting")
	end)
	if not ok or not Lighting then return end
	pcall(function()
		Lighting.Ambient = Color3.fromRGB(75, 78, 98)
		Lighting.OutdoorAmbient = Color3.fromRGB(96, 100, 126)
		Lighting.Brightness = 2.4
		Lighting.ClockTime = 18.6
		Lighting.GlobalShadows = true
		-- 먼 산맥이 은은하게 안개에 어우러지도록 안개 시작·끝 거리 조절
		Lighting.FogStart = 70
		Lighting.FogEnd = 520
		Lighting.EnvironmentDiffuseScale = 0.35
		Lighting.EnvironmentSpecularScale = 0.6
	end)
	local function ensureEffect(className, name, props)
		local existing = Lighting:FindFirstChild(name)
		if existing then existing:Destroy() end
		local effect = Instance.new(className)
		effect.Name = name
		for key, value in pairs(props) do
			pcall(function()
				effect[key] = value
			end)
		end
		effect.Parent = Lighting
	end
	ensureEffect("Atmosphere", "DZ_Atmosphere", {
		Density = 0.27, Offset = 0.22, Color = Color3.fromRGB(150, 162, 190),
		Decay = Color3.fromRGB(66, 76, 108), Glare = 0.12, Haze = 1.4,
	})
	ensureEffect("BloomEffect", "DZ_Bloom", { Intensity = 0.55, Size = 22, Threshold = 0.9 })
	ensureEffect("ColorCorrectionEffect", "DZ_ColorCorrection", {
		Saturation = 0.18, Contrast = 0.08, Brightness = 0.02, TintColor = Color3.fromRGB(255, 248, 240),
	})
end

-- ── 안전기지( SafeZone ) 꾸미기: 펜스 · 네온 게이트 · 상점 부스 · 랭킹판 · 가로등 · 벤치 · 나무 · 힐링 패드 ──
local function buildSafeBase(mapFolder, safeZone)
	local base = Instance.new("Folder")
	base.Name = "SafeBase"
	base.Parent = mapFolder

	local cx, cz = safeZone.Position.X, safeZone.Position.Z
	local topY = safeZone.Position.Y + safeZone.Size.Y * 0.5
	local halfX = safeZone.Size.X * 0.5
	local halfZ = safeZone.Size.Z * 0.5
	local wallH = 9
	local wallT = 1.2
	local wallY = topY + wallH * 0.5
	local wallColor = Color3.fromRGB(38, 46, 64)
	local trimColor = Color3.fromRGB(70, 225, 140)
	local gateHalf = 6.5   -- 출입구 반폭

	-- 1) 펜스(울타리) — 뒤/좌/우 벽 + 앞쪽은 가운데 출입구(gateHalf*2)를 비워 둠
	newMapPart(base, "Fence_Back", Vector3.new(safeZone.Size.X + wallT, wallH, wallT), CFrame.new(cx, wallY, cz - halfZ), wallColor, Enum.Material.DiamondPlate)
	newMapPart(base, "Fence_Left", Vector3.new(wallT, wallH, safeZone.Size.Z), CFrame.new(cx - halfX, wallY, cz), wallColor, Enum.Material.DiamondPlate)
	newMapPart(base, "Fence_Right", Vector3.new(wallT, wallH, safeZone.Size.Z), CFrame.new(cx + halfX, wallY, cz), wallColor, Enum.Material.DiamondPlate)
	local frontSegment = (safeZone.Size.X - gateHalf * 2) / 2
	local frontOffset = gateHalf + frontSegment / 2
	newMapPart(base, "Fence_FrontLeft", Vector3.new(frontSegment, wallH, wallT), CFrame.new(cx - frontOffset, wallY, cz + halfZ), wallColor, Enum.Material.DiamondPlate)
	newMapPart(base, "Fence_FrontRight", Vector3.new(frontSegment, wallH, wallT), CFrame.new(cx + frontOffset, wallY, cz + halfZ), wallColor, Enum.Material.DiamondPlate)

	-- 펜스 위 초록 네온 테두리 (분위기)
	local trimY = topY + wallH + 0.15
	newMapPart(base, "Trim_Back", Vector3.new(safeZone.Size.X + wallT, 0.32, wallT + 0.15), CFrame.new(cx, trimY, cz - halfZ), trimColor, Enum.Material.Neon, { canCollide = false, castShadow = false })
	newMapPart(base, "Trim_Left", Vector3.new(wallT + 0.15, 0.32, safeZone.Size.Z), CFrame.new(cx - halfX, trimY, cz), trimColor, Enum.Material.Neon, { canCollide = false, castShadow = false })
	newMapPart(base, "Trim_Right", Vector3.new(wallT + 0.15, 0.32, safeZone.Size.Z), CFrame.new(cx + halfX, trimY, cz), trimColor, Enum.Material.Neon, { canCollide = false, castShadow = false })
	newMapPart(base, "Trim_FrontLeft", Vector3.new(frontSegment, 0.32, wallT + 0.15), CFrame.new(cx - frontOffset, trimY, cz + halfZ), trimColor, Enum.Material.Neon, { canCollide = false, castShadow = false })
	newMapPart(base, "Trim_FrontRight", Vector3.new(frontSegment, 0.32, wallT + 0.15), CFrame.new(cx + frontOffset, trimY, cz + halfZ), trimColor, Enum.Material.Neon, { canCollide = false, castShadow = false })

	-- 2) 위험구역 방향 출입구: 네온 아치형 게이트 + "위험구역 입구" 표지판
	local gateZ = cz + halfZ
	local gateColor = Color3.fromRGB(80, 210, 255)
	newMapPart(base, "GatePostL", Vector3.new(1.4, 11, 1.4), CFrame.new(cx - gateHalf, topY + 5.5, gateZ), gateColor, Enum.Material.Neon, { castShadow = false })
	newMapPart(base, "GatePostR", Vector3.new(1.4, 11, 1.4), CFrame.new(cx + gateHalf, topY + 5.5, gateZ), gateColor, Enum.Material.Neon, { castShadow = false })
	local gateArch = newMapPart(base, "GateArch", Vector3.new(gateHalf * 2 + 1.4, 1.3, 1.6), CFrame.new(cx, topY + 11.5, gateZ), gateColor, Enum.Material.Neon, { castShadow = false })
	addPointLight(gateArch, gateColor, 2.6, 28)
	local gateSign = newMapPart(base, "GateSign", Vector3.new(11, 2.0, 0.4), CFrame.new(cx, topY + 14.3, gateZ), Color3.fromRGB(20, 26, 42), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	gateSign:SetAttribute("DZ_WorldText", "gate")

	-- 게이트 → 위험구역 사이 '구역 밖' 바닥에 안내 화살표
	local arrowColor = Color3.fromRGB(255, 190, 70)
	for index = 1, 3 do
		local arrowZ = gateZ + 2.4 + (index - 1) * 4.2
		newMapPart(base, "PathArrow_" .. index, Vector3.new(4.0, 0.2, 1.6), CFrame.new(cx, 0.15, arrowZ), arrowColor, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	end

	-- 3) 상점 부스 + 상인 NPC 조형물 (SafeZone 오른쪽 뒤편)
	local shopX = cx + halfX * 0.6
	local shopZ = cz - halfZ * 0.55
	local booth = newMapPart(base, "ShopBooth", Vector3.new(8, 3.4, 2.4), CFrame.new(shopX, topY + 1.7, shopZ + 3.5), Color3.fromRGB(70, 60, 140), Enum.Material.SmoothPlastic)
	ShopBoothPart = booth
	newMapPart(base, "ShopCounterTrim", Vector3.new(8.3, 0.3, 2.7), CFrame.new(shopX, topY + 3.55, shopZ + 3.5), Color3.fromRGB(255, 205, 70), Enum.Material.Neon, { canCollide = false, castShadow = false })
	newMapPart(base, "ShopRoof", Vector3.new(9.8, 0.5, 6.6), CFrame.new(shopX, topY + 6.9, shopZ + 2.3), Color3.fromRGB(45, 38, 95), Enum.Material.SmoothPlastic)
	newMapPart(base, "ShopPostL", Vector3.new(0.45, 6.9, 0.45), CFrame.new(shopX - 4.4, topY + 3.45, shopZ + 4.9), Color3.fromRGB(210, 180, 90), Enum.Material.Metal)
	newMapPart(base, "ShopPostR", Vector3.new(0.45, 6.9, 0.45), CFrame.new(shopX + 4.4, topY + 3.45, shopZ + 4.9), Color3.fromRGB(210, 180, 90), Enum.Material.Metal)
	local shopSign = newMapPart(base, "ShopSign", Vector3.new(8.6, 1.8, 0.4), CFrame.new(shopX, topY + 8.3, shopZ + 2.3), Color3.fromRGB(25, 22, 55), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	shopSign:SetAttribute("DZ_WorldText", "shop")
	addPointLight(shopSign, Color3.fromRGB(255, 205, 70), 2.2, 22)
	-- 상인 NPC (간단한 파트 조합 로봇 상인)
	newMapPart(base, "ShopNPC_Body", Vector3.new(2.4, 3.4, 1.4), CFrame.new(shopX, topY + 2.7, shopZ), Color3.fromRGB(120, 90, 230), Enum.Material.SmoothPlastic)
	newMapPart(base, "ShopNPC_Head", Vector3.new(1.6, 1.6, 1.6), CFrame.new(shopX, topY + 5.2, shopZ), Color3.fromRGB(255, 215, 160), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball })
	local npcHat = newMapPart(base, "ShopNPC_Hat", Vector3.new(2.0, 0.5, 2.0), CFrame.new(shopX, topY + 6.2, shopZ), Color3.fromRGB(255, 205, 70), Enum.Material.Neon, { castShadow = false })
	addPointLight(npcHat, Color3.fromRGB(255, 205, 70), 1.2, 12)

	-- 4) 3D 실시간 랭킹판 (뒤쪽 펜스 벽에 세움 — SurfaceGui 는 코드가 자동 생성)
	local boardX = cx - halfX * 0.42
	local boardZ = cz - halfZ + 1.6
	local board = newMapPart(base, "RankingBoard", Vector3.new(20, 8.6, 0.8), CFrame.new(boardX, topY + 4.9, boardZ), Color3.fromRGB(16, 20, 34), Enum.Material.SmoothPlastic)
	RankingBoard = board
	board:SetAttribute("DZ_WorldText", "ranking")
	board:SetAttribute("RankingRows", "")
	local surface = Instance.new("SurfaceGui")
	surface.Name = "RankingSurface"
	surface.Face = Enum.NormalId.Back
	surface.CanvasSize = Vector2.new(900, 400)
	surface.Parent = board
	local boardFrame = newMapPart(base, "RankingBoardFrame", Vector3.new(21.2, 9.8, 0.5), CFrame.new(boardX, topY + 4.9, boardZ - 0.4), Color3.fromRGB(255, 205, 70), Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	addPointLight(board, Color3.fromRGB(120, 200, 255), 1.8, 24)
	-- 랭킹판 위 간판 띠
	newMapPart(base, "RankingBoardTop", Vector3.new(21.2, 0.8, 1.0), CFrame.new(boardX, topY + 9.9, boardZ), Color3.fromRGB(255, 205, 70), Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })

	-- 5) 힐링 패드 (올라서 있으면 체력이 서서히 회복!)
	local healX = cx - halfX * 0.6
	local healZ = cz
	HealPad = newMapPart(base, "HealPad", Vector3.new(5, 0.2, 5), CFrame.new(healX, topY + 0.1, healZ), Color3.fromRGB(80, 255, 160), Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	HealPad:SetAttribute("DZ_WorldText", "heal")
	addPointLight(HealPad, Color3.fromRGB(80, 255, 160), 2.0, 16)
	newMapPart(base, "HealPadRim", Vector3.new(5.8, 0.12, 5.8), CFrame.new(healX, topY + 0.05, healZ), Color3.fromRGB(20, 90, 55), Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })

	-- 6) 가로등 4개 (포인트라이트)
	local lampPositions = {
		{ x = cx - halfX * 0.8, z = cz + halfZ * 0.7 },
		{ x = cx + halfX * 0.8, z = cz + halfZ * 0.7 },
		{ x = cx - halfX * 0.8, z = cz - halfZ * 0.8 },
		{ x = cx + halfX * 0.15, z = cz - halfZ * 0.78 },
	}
	for index, lamp in ipairs(lampPositions) do
		newMapPart(base, "LampPole_" .. index, Vector3.new(0.45, 8, 0.45), CFrame.new(lamp.x, topY + 4, lamp.z), Color3.fromRGB(30, 36, 52), Enum.Material.Metal)
		local head = newMapPart(base, "LampHead_" .. index, Vector3.new(1.5, 0.55, 1.5), CFrame.new(lamp.x, topY + 8.2, lamp.z), Color3.fromRGB(255, 236, 180), Enum.Material.Neon, { canCollide = false, castShadow = false })
		addPointLight(head, Color3.fromRGB(255, 232, 170), 2.4, 24)
	end

	-- 7) 벤치 2개
	local benchSeatColor = Color3.fromRGB(120, 86, 58)
	newMapPart(base, "Bench1_Seat", Vector3.new(1.8, 0.4, 5.2), CFrame.new(cx - halfX * 0.78, topY + 1.2, cz - halfZ * 0.27), benchSeatColor, Enum.Material.WoodPlanks)
	newMapPart(base, "Bench1_Back", Vector3.new(0.4, 1.5, 5.2), CFrame.new(cx - halfX * 0.82, topY + 1.9, cz - halfZ * 0.27), benchSeatColor, Enum.Material.WoodPlanks)
	newMapPart(base, "Bench2_Seat", Vector3.new(1.8, 0.4, 5.2), CFrame.new(cx + halfX * 0.78, topY + 1.2, cz + halfZ * 0.2), benchSeatColor, Enum.Material.WoodPlanks)
	newMapPart(base, "Bench2_Back", Vector3.new(0.4, 1.5, 5.2), CFrame.new(cx + halfX * 0.82, topY + 1.9, cz + halfZ * 0.2), benchSeatColor, Enum.Material.WoodPlanks)

	-- 8) 나무 2그루 (안전기지 분위기)
	local treePositions = {
		{ x = cx - halfX * 0.8, z = cz + halfZ * 0.85 },
		{ x = cx + halfX * 0.83, z = cz - halfZ * 0.82 },
	}
	for index, tree in ipairs(treePositions) do
		newMapPart(base, "TreeTrunk_" .. index, Vector3.new(5, 1.1, 1.1), CFrame.new(tree.x, topY + 2.5, tree.z), Color3.fromRGB(110, 76, 48), Enum.Material.Wood, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
		newMapPart(base, "TreeLeaves_" .. index, Vector3.new(4.4, 4.4, 4.4), CFrame.new(tree.x, topY + 6.4, tree.z), Color3.fromRGB(58, 150, 84), Enum.Material.Grass, { shape = Enum.PartType.Ball })
	end

	-- 9) 스폰 자리 네온 링 장식
	local ringColor = Color3.fromRGB(90, 220, 255)
	newMapPart(base, "SpawnRing_N", Vector3.new(7.6, 0.12, 0.5), CFrame.new(cx, topY + 0.07, cz + 3.6), ringColor, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "SpawnRing_S", Vector3.new(7.6, 0.12, 0.5), CFrame.new(cx, topY + 0.07, cz - 3.6), ringColor, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "SpawnRing_W", Vector3.new(0.5, 0.12, 7.6), CFrame.new(cx - 3.6, topY + 0.07, cz), ringColor, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "SpawnRing_E", Vector3.new(0.5, 0.12, 7.6), CFrame.new(cx + 3.6, topY + 0.07, cz), ringColor, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })

	-- 10) 상점 옆 장식 상자 더미
	local crateColor = Color3.fromRGB(150, 108, 66)
	newMapPart(base, "DecorCrate_1", Vector3.new(2.4, 2.4, 2.4), CFrame.new(cx + halfX * 0.28, topY + 1.2, cz - halfZ * 0.78), crateColor, Enum.Material.WoodPlanks)
	newMapPart(base, "DecorCrate_2", Vector3.new(1.8, 1.8, 1.8), CFrame.new(cx + halfX * 0.28, topY + 3.3, cz - halfZ * 0.78), crateColor, Enum.Material.WoodPlanks)
end

-- ── 위험구역 장애물 배치 목록 (전리품 마커·중앙 보급소·입구 길은 자동으로 비워 둠!) ──
local DANGER_CONTAINERS = {
	-- { x, z, w(로컬 X), d(로컬 Z), rot(0|90), color }
	{ x = -24, z = 54, w = 5,  d = 12, rot = 90, color = Color3.fromRGB(56, 82, 118) },
	{ x = 26,  z = 72, w = 12, d = 5,  rot = 0,  color = Color3.fromRGB(118, 70, 52) },
	{ x = -30, z = 40, w = 5,  d = 12, rot = 90, color = Color3.fromRGB(70, 96, 66) },
	{ x = 32,  z = 44, w = 5,  d = 10, rot = 90, color = Color3.fromRGB(96, 72, 118) },
	{ x = -18, z = 88, w = 12, d = 5,  rot = 0,  color = Color3.fromRGB(110, 84, 58) },
}
local DANGER_PILLARS = {
	{ x = 14,  z = 16, d = 3.2, h = 7 },
	{ x = -14, z = 16, d = 2.8, h = 5 },
	{ x = 34,  z = 88, d = 3.4, h = 9 },
	{ x = -36, z = 66, d = 3.2, h = 8 },
	{ x = 10,  z = 40, d = 3.2, h = 6 },
	{ x = -38, z = 90, d = 3.0, h = 6 },
	{ x = 38,  z = 62, d = 3.0, h = 8 },
	{ x = 0,   z = 70, d = 2.6, h = 5 },
}
local DANGER_ROCKS = {
	{ x = -16, z = 76, d = 4.0 },
	{ x = 14,  z = 86, d = 3.5 },
	{ x = 36,  z = 28, d = 3.2 },
	{ x = -38, z = 18, d = 3.0 },
	{ x = -20, z = 68, d = 3.0 },
	{ x = 27,  z = 55, d = 3.5 },
	{ x = -10, z = 60, d = 2.8 },
}
local DANGER_CRATES = {
	-- { x, z, s, yOff } — 같은 자리 yOff 가 큰 상자는 아래 상자 위에 쌓인 상자!
	{ x = 10,  z = 26,   s = 3.2, yOff = 1.6 },
	{ x = 10,  z = 26,   s = 2.2, yOff = 4.3 },
	{ x = 13,  z = 27.5, s = 2.6, yOff = 1.3 },
	{ x = -18, z = 30,   s = 3.2, yOff = 1.6 },
	{ x = -21, z = 32,   s = 2.4, yOff = 1.2 },
	{ x = -18, z = 30,   s = 2.2, yOff = 4.3 },
	{ x = 26,  z = 84,   s = 3.4, yOff = 1.7 },
	{ x = 29,  z = 86,   s = 2.4, yOff = 1.2 },
	{ x = 26,  z = 84,   s = 2.2, yOff = 4.5 },
	{ x = -16, z = 38,   s = 3.0, yOff = 1.5 },
	{ x = -19, z = 39,   s = 2.2, yOff = 1.1 },
	{ x = 37,  z = 36,   s = 2.4, yOff = 1.2 },
	{ x = 37,  z = 36,   s = 1.8, yOff = 3.3 },
	{ x = 30,  z = 64,   s = 2.8, yOff = 1.4 },
	{ x = -4,  z = 77,   s = 2.4, yOff = 1.2 },
	{ x = 20,  z = 20,   s = 2.2, yOff = 1.1 },
}
local DANGER_BEACONS = {
	{ x = -42, z = 14, color = Color3.fromRGB(80, 210, 255) },
	{ x = 42,  z = 14, color = Color3.fromRGB(255, 90, 90) },
	{ x = -42, z = 94, color = Color3.fromRGB(255, 90, 90) },
	{ x = 42,  z = 94, color = Color3.fromRGB(80, 210, 255) },
	{ x = -38, z = 50, color = Color3.fromRGB(255, 170, 70) },
	{ x = 40,  z = 52, color = Color3.fromRGB(255, 170, 70) },
	{ x = 8,   z = 66, color = Color3.fromRGB(170, 110, 255) },
	{ x = -8,  z = 24, color = Color3.fromRGB(170, 110, 255) },
}
local DEFAULT_LOOT_MARKER_POINTS = {
	{ -28, 26 }, { 26, 28 }, { -8, 48 }, { 20, 60 }, { -30, 78 }, { 0, 92 },
}

-- 전리품이 겹치면 안 되는 '예약 구역' 목록 (마커 주변 + 중앙 보급소 + 입구 길)
local function collectReservedPoints()
	local points = {}
	local folder = Workspace:FindFirstChild("LootSpawns")
	local foundMarkers = false
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("BasePart") then
				table.insert(points, { x = child.Position.X, z = child.Position.Z, radius = 7.5 })
				foundMarkers = true
			end
		end
	end
	if not foundMarkers then
		for _, point in ipairs(DEFAULT_LOOT_MARKER_POINTS) do
			table.insert(points, { x = point[1], z = point[2], radius = 7.5 })
		end
	end
	return points
end

local function buildDangerStructures(mapFolder, dangerZone, safeZone)
	local structures = Instance.new("Folder")
	structures.Name = "DangerStructures"
	structures.Parent = mapFolder
	local obstacles = Instance.new("Folder")
	obstacles.Name = "Obstacles"
	obstacles.Parent = structures
	local beaconsFolder = Instance.new("Folder")
	beaconsFolder.Name = "Beacons"
	beaconsFolder.Parent = structures

	local centerX, centerZ = dangerZone.Position.X, dangerZone.Position.Z
	-- 장애물 목록은 기본 배치(중앙 0,54) 기준 좌표 → DangerZone 이 다른 곳에 있어도 중앙 기준으로 자동 이동!
	local shiftX = centerX - 0
	local shiftZ = centerZ - 54
	local topY = dangerZone.Position.Y + dangerZone.Size.Y * 0.5
	local halfX = dangerZone.Size.X * 0.5
	local halfZ = dangerZone.Size.Z * 0.5
	local reserved = collectReservedPoints()
	table.insert(reserved, { x = centerX, z = centerZ, radius = 9.5 })   -- 중앙 보급소

	-- 장애물을 놓아도 되는 자리인지 검사: 위험구역 안 + 안전구역·마커·보급소·입구 길을 안 가리는지
	local function isBuildable(x, z, radius)
		if math.abs(x - centerX) + radius > halfX - 0.6 then return false end
		if math.abs(z - centerZ) + radius > halfZ - 0.6 then return false end
		if safeZone and distanceToZoneXZ(safeZone, Vector3.new(x, topY, z)) < radius + 2.5 then
			return false
		end
		for _, point in ipairs(reserved) do
			local dx = math.max(math.abs(x - point.x) - radius, 0)
			local dz = math.max(math.abs(z - point.z) - radius, 0)
			if math.sqrt(dx * dx + dz * dz) < point.radius then
				return false
			end
		end
		-- 입구에서 중앙 보급소로 이어지는 길(폭 10, x=centerX 주변 · z = 위쪽 가장자리 ~ 중앙-10)은 비워 둠
		if math.abs(x - centerX) - radius < 5.5 and (z - radius) < (centerZ - 10) and (z + radius) > (dangerZone.Position.Z - halfZ - 1) then
			return false
		end
		return true
	end

	local function registerObstacle(part)
		table.insert(ObstacleParts, part)
	end

	local function placeBox(name, x, z, w, d, h, rot, yOff, color, material, shape)
		local wx = (rot == 90) and d or w
		local wz = (rot == 90) and w or d
		local radius = math.max(wx, wz) * 0.5
		if not isBuildable(x, z, radius) then
			return nil
		end
		local part
		if shape == Enum.PartType.Cylinder then
			-- 로블록스 Cylinder 는 축이 X 방향이라, 세우려면 (높이, 지름, 지름) + Z축 90도 회전!
			part = newMapPart(obstacles, name, Vector3.new(h, w, w), CFrame.new(x, topY + yOff, z), color, material, { shape = shape, tiltZ = 90 })
		else
			part = newMapPart(obstacles, name, Vector3.new(w, h, d), CFrame.new(x, topY + yOff, z), color, material, { rotation = rot, shape = shape })
		end
		registerObstacle(part)
		return part
	end

	-- 1) 컨테이너 (큰 금속 상자)
	for index, item in ipairs(DANGER_CONTAINERS) do
		placeBox("Container_" .. index, item.x + shiftX, item.z + shiftZ, item.w, item.d, 7, item.rot, 3.5, item.color, Enum.Material.CorrodedMetal)
	end
	-- 2) 폐허 기둥 (원기둥)
	for index, item in ipairs(DANGER_PILLARS) do
		placeBox("RuinedPillar_" .. index, item.x + shiftX, item.z + shiftZ, item.d, item.d, item.h, 0, item.h * 0.5, Color3.fromRGB(112, 108, 120), Enum.Material.Slate, Enum.PartType.Cylinder)
	end
	-- 3) 바위 (공 모양 -> 땅에 살짝 박힘)
	for index, item in ipairs(DANGER_ROCKS) do
		placeBox("Rock_" .. index, item.x + shiftX, item.z + shiftZ, item.d, item.d, item.d, 0, item.d * 0.35, Color3.fromRGB(86, 86, 98), Enum.Material.Slate, Enum.PartType.Ball)
	end
	-- 4) 나무 상자 더미 (크기가 다르게 쌓아 올림)
	for index, item in ipairs(DANGER_CRATES) do
		local shade = 0.8 + ((index % 3) * 0.12)
		local color = Color3.fromRGB(math.floor(150 * shade), math.floor(108 * shade), math.floor(64 * shade))
		placeBox("Crate_" .. index, item.x + shiftX, item.z + shiftZ, item.s, item.s, item.s, 0, item.yOff, color, Enum.Material.WoodPlanks)
	end
	-- 5) 네온 비컨 (포인트라이트)
	for index, item in ipairs(DANGER_BEACONS) do
		local radius = 0.8
		local bx, bz = item.x + shiftX, item.z + shiftZ
		if isBuildable(bx, bz, radius) then
			local beacon = newMapPart(beaconsFolder, "Beacon_" .. index, Vector3.new(1.2, 12, 1.2), CFrame.new(bx, topY + 6, bz), item.color, Enum.Material.Neon, { castShadow = false })
			addPointLight(beacon, item.color, 2.2, 22)
			local cap = newMapPart(beaconsFolder, "BeaconCap_" .. index, Vector3.new(1.8, 0.6, 1.8), CFrame.new(bx, topY + 12.3, bz), item.color, Enum.Material.Neon, { canCollide = false, castShadow = false })
			table.insert(ObstacleParts, beacon)
		end
	end

	-- 6) 경계 말뚝 (위험구역 테두리를 따라 — 마커·입구 근처는 자동으로 건너뜀)
	local stakeColor = Color3.fromRGB(40, 44, 58)
	local stakeCapColor = Color3.fromRGB(255, 170, 60)
	local function placeStake(x, z, index)
		if math.abs(x - centerX) < 7 and z < dangerZone.Position.Z - halfZ + 5 then return end
		-- SafeZone 과 겹치는 자리(파트가 겹친 배치)에는 말뚝을 세우지 않음
		if safeZone and distanceToZoneXZ(safeZone, Vector3.new(x, topY, z)) < 1.5 then return end
		for _, point in ipairs(reserved) do
			if math.sqrt((x - point.x) ^ 2 + (z - point.z) ^ 2) < 8.5 then
				return
			end
		end
		local post = newMapPart(obstacles, "BoundaryStake_" .. index, Vector3.new(0.5, 2.5, 0.5), CFrame.new(x, topY + 1.25, z), stakeColor, Enum.Material.Metal)
		local cap = newMapPart(obstacles, "BoundaryStakeCap_" .. index, Vector3.new(0.65, 0.4, 0.65), CFrame.new(x, topY + 2.7, z), stakeCapColor, Enum.Material.Neon, { canCollide = false, castShadow = false })
		table.insert(ObstacleParts, post)
	end
	local stakeIndex = 0
	local edgeX = halfX - 1.6
	local edgeZ = halfZ - 1.6
	for step = -4, 4 do
		stakeIndex = stakeIndex + 1
		placeStake(centerX + step * 9.5, centerZ - edgeZ, stakeIndex)
		stakeIndex = stakeIndex + 1
		placeStake(centerX + step * 9.5, centerZ + edgeZ, stakeIndex)
	end
	for step = -4, 4 do
		stakeIndex = stakeIndex + 1
		placeStake(centerX - edgeX, centerZ + step * 9.2, stakeIndex)
		stakeIndex = stakeIndex + 1
		placeStake(centerX + edgeX, centerZ + step * 9.2, stakeIndex)
	end

	-- 7) 중앙 보급 플랫폼 (보급 상자가 떨어지는 자리)
	local platform = newMapPart(structures, "SupplyPlatform", Vector3.new(12, SUPPLY_PLATFORM_HEIGHT, 12), CFrame.new(centerX, topY + SUPPLY_PLATFORM_HEIGHT * 0.5, centerZ), Color3.fromRGB(42, 34, 22), Enum.Material.Metal)
	platform.CanCollide = true
	platform:SetAttribute("DZ_WorldText", "supplyzone")
	SupplyPlatform = platform
	local goldEdge = Color3.fromRGB(255, 205, 70)
	newMapPart(structures, "SupplyPlatformEdge_N", Vector3.new(12.3, 0.14, 0.5), CFrame.new(centerX, topY + SUPPLY_PLATFORM_HEIGHT + 0.05, centerZ - 5.85), goldEdge, Enum.Material.Neon, { canCollide = false, castShadow = false })
	newMapPart(structures, "SupplyPlatformEdge_S", Vector3.new(12.3, 0.14, 0.5), CFrame.new(centerX, topY + SUPPLY_PLATFORM_HEIGHT + 0.05, centerZ + 5.85), goldEdge, Enum.Material.Neon, { canCollide = false, castShadow = false })
	newMapPart(structures, "SupplyPlatformEdge_W", Vector3.new(0.5, 0.14, 12.3), CFrame.new(centerX - 5.85, topY + SUPPLY_PLATFORM_HEIGHT + 0.05, centerZ), goldEdge, Enum.Material.Neon, { canCollide = false, castShadow = false })
	newMapPart(structures, "SupplyPlatformEdge_E", Vector3.new(0.5, 0.14, 12.3), CFrame.new(centerX + 5.85, topY + SUPPLY_PLATFORM_HEIGHT + 0.05, centerZ), goldEdge, Enum.Material.Neon, { canCollide = false, castShadow = false })
	for index, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local cornerPost = newMapPart(structures, "SupplyPost_" .. index, Vector3.new(0.4, 1.3, 0.4), CFrame.new(centerX + corner[1] * 5.6, topY + SUPPLY_PLATFORM_HEIGHT + 0.65, centerZ + corner[2] * 5.6), goldEdge, Enum.Material.Neon, { canCollide = false, castShadow = false })
		addPointLight(cornerPost, goldEdge, 1.4, 14)
	end
end

-- ── 스폰 위치 보정: SafeZone 밖에 있는 SpawnLocation 은 SafeZone 한가운데로 옮김 ──
local function ensureSafeSpawnLocation(safeZone)
	if not safeZone then return end
	local spawnPosition = safeZone.Position + Vector3.new(0, math.max(1.5, safeZone.Size.Y * 0.5 + 1.0), 0)
	local halfSize = safeZone.Size * 0.5
	for _, child in ipairs(Workspace:GetChildren()) do
		if child:IsA("SpawnLocation") then
			local localPoint = safeZone.CFrame:PointToObjectSpace(child.Position)
			local inside = math.abs(localPoint.X) <= halfSize.X - 2 and math.abs(localPoint.Z) <= halfSize.Z - 2
			if not inside then
				child.Anchored = true
				child.Position = spawnPosition
			end
		end
	end
end

-- ── 맵 바깥 배경 환경: 외곽 산맥 · 소나무 숲 · 경계 성벽/감시탑 · 바닥 정리 ──
--   (맵 반경 110~230스터드 둘레를 여러 겹의 바위 산·숲·성벽으로 채워 휑한 벌판을 없앤다)
local function buildOuterScenery(mapFolder, safeZone, dangerZone)
	local scenery = Instance.new("Folder")
	scenery.Name = "OuterScenery"
	scenery.Parent = mapFolder

	-- 맵(안전기지 + 위험구역)을 모두 감싸는 중심·크기 계산
	local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
	local baseY = math.huge
	for _, zone in ipairs({ safeZone, dangerZone }) do
		if zone then
			local halfX = zone.Size.X * 0.5
			local halfZ = zone.Size.Z * 0.5
			minX = math.min(minX, zone.Position.X - halfX)
			maxX = math.max(maxX, zone.Position.X + halfX)
			minZ = math.min(minZ, zone.Position.Z - halfZ)
			maxZ = math.max(maxZ, zone.Position.Z + halfZ)
			baseY = math.min(baseY, zone.Position.Y - zone.Size.Y * 0.5)
		end
	end
	if minX == math.huge then
		minX, maxX, minZ, maxZ = -60, 60, -60, 60
	end
	if baseY == math.huge then baseY = 0 end
	local centerX = (minX + maxX) * 0.5
	local centerZ = (minZ + maxZ) * 0.5
	local halfX = (maxX - minX) * 0.5
	local halfZ = (maxZ - minZ) * 0.5
	-- 외곽 배경이 맵과 절대 겹치지 않도록 하는 최소 반지름 (최소 110스터드)
	local innerRadius = math.max(110, math.sqrt(halfX * halfX + halfZ * halfZ) + 18)

	-- 1) 밋밋한 회색 Baseplate → 어두운 잔디/흙 바닥으로 정리 (없으면 외곽 바닥 자동 생성)
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate.Material = Enum.Material.Grass
		baseplate.Color = Color3.fromRGB(54, 72, 52)
		baseplate.TopSurface = Enum.SurfaceType.Smooth
		if baseplate.Size.X < 600 or baseplate.Size.Z < 600 then
			baseplate.Anchored = true
			baseplate.Size = Vector3.new(math.max(baseplate.Size.X, 1200), baseplate.Size.Y, math.max(baseplate.Size.Z, 1200))
		end
	else
		local ground = newMapPart(scenery, "OuterGround", Vector3.new(1200, 2, 1200), CFrame.new(centerX, baseY - 1.04, centerZ), Color3.fromRGB(54, 72, 52), Enum.Material.Grass, { castShadow = false })
		ground.TopSurface = Enum.SurfaceType.Smooth
	end

	-- 2) 바닥 색 변화용 흙·이끼 패치 (맵 바깥 둘레에 넓게 깔아 단조로움 제거)
	local patchColors = {
		Color3.fromRGB(66, 58, 42),
		Color3.fromRGB(48, 66, 46),
		Color3.fromRGB(72, 78, 56),
	}
	for index = 1, 12 do
		local angle = (index - 1) / 12 * math.pi * 2 + 0.2
		local radius = innerRadius + 20 + ((index % 3) * 16)
		local px = centerX + math.cos(angle) * radius
		local pz = centerZ + math.sin(angle) * radius
		local patchSize = Vector3.new(34 + (index % 4) * 8, 0.08, 24 + (index % 3) * 7)
		newMapPart(scenery, "GroundPatch_" .. index, patchSize, CFrame.new(px, baseY + 0.02, pz), patchColors[(index % 3) + 1], Enum.Material.Grass, { canCollide = false, canQuery = false, castShadow = false, rotation = (index * 41) % 90 })
	end

	-- 3) 외곽 경계 성벽 + 감시탑 실루엣 (맵 둘레를 한 바퀴 감싸는 폐허 성벽)
	local wallFolder = Instance.new("Folder")
	wallFolder.Name = "OuterWalls"
	wallFolder.Parent = scenery
	local wallColor = Color3.fromRGB(58, 60, 74)
	local wallTrim = Color3.fromRGB(82, 86, 104)
	local wallRadius = innerRadius + 2
	local wallSegments = 20
	for index = 1, wallSegments do
		if index % 5 ~= 0 then   -- 5칸마다 성벽이 무너진 틈
			local angle = (index - 1) / wallSegments * math.pi * 2
			local wx = centerX + math.cos(angle) * wallRadius
			local wz = centerZ + math.sin(angle) * wallRadius
			local length = 2 * math.pi * wallRadius / wallSegments - 6
			local height = 7 + ((index * 3) % 4)
			newMapPart(wallFolder, "OuterWall_" .. index, Vector3.new(length, height, 2.4), CFrame.new(wx, baseY + height * 0.5, wz), wallColor, Enum.Material.Slate, { rotation = math.deg(angle) + 90, castShadow = false })
			if index % 2 == 0 then
				newMapPart(wallFolder, "OuterWallTop_" .. index, Vector3.new(length * 0.6, 0.7, 2.8), CFrame.new(wx, baseY + height + 0.3, wz), wallTrim, Enum.Material.Slate, { rotation = math.deg(angle) + 90, canCollide = false, castShadow = false })
			end
		end
	end
	-- 감시탑 4곳 (따뜻한 네온 불빛으로 실루엣이 은은하게 보이게)
	local towerAngles = { 0.6, 2.17, 3.74, 5.31 }
	for index, angle in ipairs(towerAngles) do
		local tx = centerX + math.cos(angle) * wallRadius
		local tz = centerZ + math.sin(angle) * wallRadius
		local towerYaw = math.deg(angle)
		newMapPart(wallFolder, "WatchTowerBase_" .. index, Vector3.new(7.5, 16, 7.5), CFrame.new(tx, baseY + 8, tz), wallColor, Enum.Material.Slate, { rotation = towerYaw, castShadow = false })
		newMapPart(wallFolder, "WatchTowerTop_" .. index, Vector3.new(9.5, 1.2, 9.5), CFrame.new(tx, baseY + 16.6, tz), wallTrim, Enum.Material.Slate, { rotation = towerYaw, castShadow = false })
		newMapPart(wallFolder, "WatchTowerRoof_" .. index, Vector3.new(6, 3.2, 6), CFrame.new(tx, baseY + 20.6, tz), Color3.fromRGB(44, 46, 60), Enum.Material.Slate, { rotation = towerYaw + 45, canCollide = false, castShadow = false })
		local towerLightColor = Color3.fromRGB(255, 178, 84)
		local beacon = newMapPart(wallFolder, "WatchTowerLight_" .. index, Vector3.new(1.6, 1.6, 1.6), CFrame.new(tx, baseY + 18.2, tz), towerLightColor, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
		addPointLight(beacon, towerLightColor, 1.6, 36)
	end

	-- 4) 소나무 숲 (성벽 바깥 둘레에 빽빽하게 — 멀리서 보면 짙은 숲 실루엣)
	local forestFolder = Instance.new("Folder")
	forestFolder.Name = "OuterForest"
	forestFolder.Parent = scenery
	local pineDark = Color3.fromRGB(30, 72, 52)
	local pineMid = Color3.fromRGB(38, 90, 62)
	local pineTop = Color3.fromRGB(52, 112, 76)
	local pineCount = 44
	for index = 1, pineCount do
		local angle = (index - 1) / pineCount * math.pi * 2 + ((index % 3) * 0.045)
		local radius = innerRadius + 14 + ((index * 13) % 22)
		local px = centerX + math.cos(angle) * radius
		local pz = centerZ + math.sin(angle) * radius
		local scale = 0.8 + ((index * 7) % 5) * 0.14
		local yaw = (index * 37) % 90
		newMapPart(forestFolder, "PineTrunk_" .. index, Vector3.new(5.2 * scale, 1.2 * scale, 1.2 * scale), CFrame.new(px, baseY + 2.2 * scale, pz), Color3.fromRGB(92, 62, 40), Enum.Material.Wood, { shape = Enum.PartType.Cylinder, tiltZ = 90, castShadow = false })
		newMapPart(forestFolder, "PineLeaves1_" .. index, Vector3.new(5.4 * scale, 3.6 * scale, 5.4 * scale), CFrame.new(px, baseY + 4.4 * scale, pz), pineDark, Enum.Material.Grass, { rotation = yaw, castShadow = false })
		newMapPart(forestFolder, "PineLeaves2_" .. index, Vector3.new(4.2 * scale, 3.2 * scale, 4.2 * scale), CFrame.new(px, baseY + 7.0 * scale, pz), pineMid, Enum.Material.Grass, { rotation = yaw + 22, castShadow = false })
		newMapPart(forestFolder, "PineLeaves3_" .. index, Vector3.new(2.6 * scale, 2.6 * scale, 2.6 * scale), CFrame.new(px, baseY + 9.4 * scale, pz), pineTop, Enum.Material.Grass, { rotation = yaw + 45, castShadow = false })
	end

	-- 5) 여러 겹의 톤이 다른 바위 산맥 (안쪽 낮은 언덕 → 바깥 높은 산)
	local mountainsFolder = Instance.new("Folder")
	mountainsFolder.Name = "OuterMountains"
	mountainsFolder.Parent = scenery
	local rockTones = {
		Color3.fromRGB(54, 60, 78),
		Color3.fromRGB(64, 70, 90),
		Color3.fromRGB(46, 52, 68),
		Color3.fromRGB(72, 78, 98),
	}
	local peakTone = Color3.fromRGB(128, 138, 162)
	local function addMountain(index, angle, radius, baseWidth, baseDepth, baseHeight, yaw, tone)
		local mx = centerX + math.cos(angle) * radius
		local mz = centerZ + math.sin(angle) * radius
		newMapPart(mountainsFolder, "MountainBase_" .. index, Vector3.new(baseWidth, baseHeight, baseDepth), CFrame.new(mx, baseY + baseHeight * 0.5, mz), tone, Enum.Material.Slate, { rotation = yaw, castShadow = false })
		local midH = baseHeight * 0.66
		newMapPart(mountainsFolder, "MountainMid_" .. index, Vector3.new(baseWidth * 0.66, midH, baseDepth * 0.7), CFrame.new(mx + math.sin(angle) * 2, baseY + baseHeight + midH * 0.5 - 2.5, mz - math.cos(angle) * 2), rockTones[(index % #rockTones) + 1], Enum.Material.Slate, { rotation = yaw + 14, castShadow = false })
		local capH = baseHeight * 0.34
		newMapPart(mountainsFolder, "MountainPeak_" .. index, Vector3.new(baseWidth * 0.34, capH, baseDepth * 0.38), CFrame.new(mx, baseY + baseHeight + midH - 4 + capH * 0.5, mz), peakTone, Enum.Material.Slate, { rotation = yaw - 10, castShadow = false })
	end
	local innerHills = 24
	for index = 1, innerHills do
		local angle = (index - 1) / innerHills * math.pi * 2 + 0.16
		local radius = innerRadius + 48 + ((index % 4) * 11)
		local w = 28 + ((index * 11) % 16)
		local d = 20 + ((index * 7) % 12)
		local h = 18 + ((index * 17) % 17)
		addMountain(index, angle, radius, w, d, h, math.deg(angle) + 90 + (index % 3) * 8, rockTones[(index % #rockTones) + 1])
	end
	local outerPeaks = 18
	for index = 1, outerPeaks do
		local angle = (index - 1) / outerPeaks * math.pi * 2 + 0.31
		local radius = innerRadius + 88 + ((index % 3) * 14)
		local w = 40 + ((index * 13) % 22)
		local d = 28 + ((index * 5) % 14)
		local h = 34 + ((index * 19) % 20)
		addMountain(100 + index, angle, radius, w, d, h, math.deg(angle) + 90 + (index % 3) * 10, rockTones[((index + 1) % #rockTones) + 1])
	end
end

local function buildGeneratedMap()
	local okBuild, err = pcall(function()
		local safeZone = getZonePart("SafeZone")
		local dangerZone = getZonePart("DangerZone")
		local old = Workspace:FindFirstChild("GeneratedMap")
		if old then old:Destroy() end
		ObstacleParts = {}
		GeneratedMap = nil
		RankingBoard = nil
		HealPad = nil
		SupplyPlatform = nil
		ShopBoothPart = nil
		if not safeZone and not dangerZone then
			warn("[위험구역] SafeZone / DangerZone 파트가 없어 자동 맵 건축을 건너뜁니다.")
			return
		end
		local mapFolder = Instance.new("Folder")
		mapFolder.Name = "GeneratedMap"
		mapFolder.Parent = Workspace
		GeneratedMap = mapFolder
		if safeZone then
			buildSafeBase(mapFolder, safeZone)
		end
		if dangerZone then
			buildDangerStructures(mapFolder, dangerZone, safeZone)
		end
		if safeZone or dangerZone then
			ensureSafeSpawnLocation(safeZone)
			buildOuterScenery(mapFolder, safeZone, dangerZone)
		end
	end)
	if not okBuild then
		warn("[위험구역] 자동 맵 건축 중 오류:", err)
	end
end

-- 점이 위험구역 장애물과 겹치는지 (마진 포함 AABB 검사) — 전리품 스폰·보급소 위치에 사용
local function isPointInObstacle(position, margin)
	margin = margin or 0
	for _, obstacle in ipairs(ObstacleParts) do
		if obstacle.Parent then
			local localPoint = obstacle.CFrame:PointToObjectSpace(position)
			local half = obstacle.Size * 0.5
			if math.abs(localPoint.X) <= half.X + margin
				and math.abs(localPoint.Z) <= half.Z + margin
				and localPoint.Y >= -half.Y - margin
				and localPoint.Y <= half.Y + margin then
				return true
			end
		end
	end
	return false
end

-- ══════════════════════════════════════════════════════════════════════
-- ⚔️ 8. 검 — 위험구역에 들어가면 지급, 나가면 회수 (레벨 4단계, 2단계)
-- ══════════════════════════════════════════════════════════════════════
local function isSwordTool(instance)
	if not instance or not instance:IsA("Tool") then
		return false
	end
	if instance:GetAttribute("DZ_Sword") == true then
		return true
	end
	for _, def in ipairs(UPGRADES.sword.Names_ko) do
		if instance.Name == def then return true end
	end
	for _, def in ipairs(UPGRADES.sword.Names_en) do
		if instance.Name == def then return true end
	end
	return false
end

local function buildSword(player, stats)
	local tool = Instance.new("Tool")
	tool.Name = stats.Name
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.ToolTip = (getLocale(player) == "ko")
		and ("위험구역 전용 · 클릭(또는 F)으로 공격 · " .. stats.Damage .. "뎀")
		or ("Danger Zone only · Click (or F) to attack · " .. stats.Damage .. " dmg")
	tool:SetAttribute("DZ_Sword", true)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(stats.Thickness, 3.4 + (stats.Level - 1) * 0.5, stats.Thickness)
	handle.Color = stats.Color
	if stats.Level == 2 then
		handle.Material = Enum.Material.Metal
	else
		handle.Material = Enum.Material.Neon
	end
	handle.TopSurface = Enum.SurfaceType.Smooth
	handle.BottomSurface = Enum.SurfaceType.Smooth
	handle.Anchored = false
	handle.CanCollide = false
	handle.CanTouch = false
	handle.Massless = true
	handle.Parent = tool

	if stats.Level >= 3 then
		-- 사이버 블레이드 / 황금 대검: 빛나는 포인트라이트
		local light = Instance.new("PointLight")
		light.Name = "BladeGlow"
		light.Color = stats.Color
		light.Brightness = (stats.Level >= 4) and 2.2 or 1.5
		light.Range = (stats.Level >= 4) and 14 or 10
		light.Parent = handle
	end

	tool.Grip = CFrame.new(0, -0.9, 0)   -- 손에 잡히는 위치 (모양은 나중에 바꿔도 돼요)
	return tool
end

local function removeSwordFrom(container)
	if not container then return end
	for _, child in ipairs(container:GetChildren()) do
		if isSwordTool(child) then
			child:Destroy()
		end
	end
end

local function removeSword(player)
	removeSwordFrom(player.Character)
	removeSwordFrom(player:FindFirstChild("Backpack"))
end

local function giveSword(player)
	local character = player.Character
	local backpack = player:FindFirstChild("Backpack")
	if not character or not backpack then return end
	local stats = getSwordStats(player)
	local existing = character:FindFirstChild(stats.Name) or backpack:FindFirstChild(stats.Name)
	if existing and isSwordTool(existing) then
		return
	end
	removeSword(player)   -- 다른 레벨의 검 정리
	local tool = buildSword(player, stats)
	tool.Parent = backpack
	-- 바로 손에 들려 주기 → 들어가자마자 클릭 한 번이면 공격!
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		pcall(function()
			humanoid:EquipTool(tool)
		end)
	end
end

-- 업그레이드 구매 직후 캐릭터에 바로 반영 (2단계)
local function applyUpgradeToCharacter(player, upgradeKey)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if upgradeKey == "speed" then
		if humanoid and humanoid.Health > 0 then
			humanoid.WalkSpeed = getWalkSpeed(player)
		end
	elseif upgradeKey == "health" then
		if humanoid and humanoid.Health > 0 then
			local newMax = getMaxHealth(player)
			local oldMax = humanoid.MaxHealth or 100
			local bonus = math.max(0, newMax - oldMax)
			humanoid.MaxHealth = newMax
			humanoid.Health = math.clamp(humanoid.Health + bonus, 1, newMax)
		end
	elseif upgradeKey == "sword" then
		if ZoneStates[player] == "danger" then
			removeSword(player)
			giveSword(player)
		end
	end
end

-- DataStore 불러오기 직후 등, 캐릭터 스탯을 한꺼번에 다시 적용
local function applyAllUpgradesToCharacter(player)
	local character = player.Character
	if not character then return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		local newMax = getMaxHealth(player)
		humanoid.MaxHealth = newMax
		if humanoid.Health < newMax then
			humanoid.Health = newMax
		end
		humanoid.WalkSpeed = getWalkSpeed(player)
	end
	if ZoneStates[player] == "danger" then
		removeSword(player)
		giveSword(player)
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🎯 9. 미션 · 칭호 · 랭킹판 도우미 (3단계)
-- ══════════════════════════════════════════════════════════════════════
local function getMissionDef(key)
	for _, def in ipairs(MISSION_DEFS) do
		if def.Key == key then return def end
	end
	return nil
end

local function getMissionTitle(player, def)
	if def.Key == "loot" then
		return T(player, "mission_loot", def.BaseTarget)
	elseif def.Key == "settle" then
		return T(player, "mission_settle", formatNumber(def.BaseTarget))
	end
	return T(player, "mission_event")
end

-- 미션 카드가 읽는 Attribute 3세트(미션별 Progress/Target/Reward/Tier) 올리기
local function pushMissions(player)
	local state = Missions[player]
	if not state then return end
	for index, def in ipairs(MISSION_DEFS) do
		local slot = state[def.Key]
		local reward = def.BaseReward + (slot.Tier - 1) * def.RewardStep
		player:SetAttribute("Mission" .. index .. "Progress", math.min(slot.Progress, def.BaseTarget))
		player:SetAttribute("Mission" .. index .. "Target", def.BaseTarget)
		player:SetAttribute("Mission" .. index .. "Reward", reward)
		player:SetAttribute("Mission" .. index .. "Tier", slot.Tier)
	end
end

local function pushRank(player)
	local tier = getRankTier(TotalEarned[player] or 0)
	player:SetAttribute("RankTier", tier)
	local rankName = T(player, "rank" .. tostring(tier))
	local leaderstats = player:FindFirstChild("leaderstats")
	local rankValue = leaderstats and leaderstats:FindFirstChild("Rank")
	if rankValue then
		rankValue.Value = rankName
	end
end

local function refreshRankingBoard()
	if not RankingBoard or not RankingBoard.Parent then return end
	local entries = {}
	for _, player in ipairs(Players:GetPlayers()) do
		table.insert(entries, {
			Name = player.DisplayName,
			Cash = Cash[player] or 0,
			Tier = getRankTier(TotalEarned[player] or 0),
		})
	end
	table.sort(entries, function(a, b)
		if a.Cash == b.Cash then
			return a.Name < b.Name
		end
		return a.Cash > b.Cash
	end)
	local rows = {}
	local limit = math.min(#entries, RANKING_TOP)
	for index = 1, limit do
		local entry = entries[index]
		table.insert(rows, tostring(index) .. "|" .. entry.Name .. "|" .. tostring(entry.Cash) .. "|" .. tostring(entry.Tier))
	end
	RankingBoard:SetAttribute("RankingRows", table.concat(rows, ";"))
end

-- 미션 진행도 올리기 — 목표를 넘기면 자동으로 보상 지급 + 다음 단계(Tier+1)로!
local function addMissionProgress(player, key, amount)
	local state = Missions[player]
	if not state or amount <= 0 then return end
	local def = getMissionDef(key)
	local slot = state[key]
	if not def or not slot then return end
	slot.Progress = slot.Progress + amount
	local completedCount = 0
	while slot.Progress >= def.BaseTarget do
		slot.Progress = slot.Progress - def.BaseTarget
		local reward = def.BaseReward + (slot.Tier - 1) * def.RewardStep
		slot.Tier = slot.Tier + 1
		Cash[player] = (Cash[player] or 0) + reward
		completedCount = completedCount + 1
		notify(player, T(player, "missionComplete", getMissionTitle(player, def), formatNumber(reward)), "good")
	end
	if completedCount > 0 then
		pushCash(player)
		savePlayerData(player)
		refreshRankingBoard()
	end
	pushMissions(player)
end

-- ══════════════════════════════════════════════════════════════════════
-- 💰 10. 정산 — 안전구역으로 살아서 돌아오면 가방 속 전리품을 코인으로!
-- ══════════════════════════════════════════════════════════════════════
local function settleBag(player)
	local bag = getBag(player)
	if #bag == 0 then return end

	local itemCount = #bag
	local rawValue = getBagTotalValue(bag)
	local multiplier = getCashMultiplier(player)
	local gained = math.floor(rawValue * multiplier)

	Bags[player] = {}
	Cash[player] = (Cash[player] or 0) + gained
	local oldTier = getRankTier(TotalEarned[player] or 0)
	TotalEarned[player] = (TotalEarned[player] or 0) + gained
	local newTier = getRankTier(TotalEarned[player] or 0)
	pushCash(player)
	pushBag(player)
	pushRank(player)
	savePlayerData(player)

	if multiplier > 1 then
		notify(player, T(player, "settleDouble", itemCount, formatNumber(gained)), "good")
	else
		notify(player, T(player, "settleDone", itemCount, formatNumber(gained)), "good")
	end
	if newTier > oldTier then
		notify(player, T(player, "rankUp", T(player, "rank" .. tostring(newTier))), "event")
	end
	addMissionProgress(player, "settle", gained)
	refreshRankingBoard()
end

-- ══════════════════════════════════════════════════════════════════════
-- 💎 11. 전리품(Loot) 만들기
-- ══════════════════════════════════════════════════════════════════════
local lootCounter = 0
local LootFolder = nil

local function getLootFolder()
	if LootFolder and LootFolder.Parent then
		return LootFolder
	end
	LootFolder = Workspace:FindFirstChild("LootItems")
	if not LootFolder then
		LootFolder = Instance.new("Folder")
		LootFolder.Name = "LootItems"
		LootFolder.Parent = Workspace
	end
	return LootFolder
end

-- expiresAt 을 nil 로 두면 저절로 사라지지 않음 (죽어서 떨어진 전리품만 시간 제한)
-- ※ 이름표 텍스트는 클라이언트가 자기 언어로 만들어요! (DZ_LootKey / DZ_LootValue 속성 사용)
local function spawnLootPart(lootType, spawnPosition, expiresAt)
	lootCounter = lootCounter + 1

	local part = Instance.new("Part")
	part.Name = "Loot_" .. lootType.Key .. "_" .. tostring(lootCounter)
	part.Shape = lootType.Shape
	part.Size = lootType.Size
	part.Color = lootType.Color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.CFrame = CFrame.new(spawnPosition)
	part:SetAttribute("DZ_WorldText", "loot")
	part:SetAttribute("DZ_LootKey", lootType.Key)
	part:SetAttribute("DZ_LootValue", lootType.Value)
	part.Parent = getLootFolder()

	local light = Instance.new("PointLight")
	light.Color = lootType.Color
	light.Brightness = 1.3
	light.Range = 8
	light.Parent = part

	ActiveLoot[part] = {
		Type = lootType,
		BasePos = spawnPosition,
		Spin = math.random() * math.pi * 2,
		ExpiresAt = expiresAt,
	}
	return part
end

-- 확률 가중치대로 전리품 종류 하나 뽑기
local function pickLootType()
	local roll = math.random() * TOTAL_WEIGHT
	local accumulated = 0
	for _, lootType in ipairs(LOOT_TYPES) do
		accumulated = accumulated + lootType.Weight
		if roll <= accumulated then
			return lootType
		end
	end
	return LOOT_TYPES[1]
end

-- LootSpawns 폴더 안의 마커 Part 목록 (마커는 알아서 고정하고 충돌을 끔)
local function getLootMarkers()
	local markers = {}
	local folder = Workspace:FindFirstChild("LootSpawns")
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("BasePart") then
				child.Anchored = true
				child.CanCollide = false
				table.insert(markers, child)
			end
		end
	end
	return markers
end

-- 위험구역 안 랜덤한 자리 (안전구역·장애물·중앙 보급소 근처는 피함)
local function randomPointInDangerZone(dangerZone)
	local safeZone = getZonePart("SafeZone")
	local halfSize = dangerZone.Size * 0.5
	local center = dangerZone.Position
	for _ = 1, 30 do
		local offset = Vector3.new(
			(math.random() - 0.5) * halfSize.X * 1.6,
			halfSize.Y + 1.8,
			(math.random() - 0.5) * halfSize.Z * 1.6
		)
		local position = (dangerZone.CFrame * CFrame.new(offset)).Position
		local nearCenter = math.abs(position.X - center.X) < 7 and math.abs(position.Z - center.Z) < 7
		if not nearCenter
			and not (safeZone and isInsideZone(safeZone, position))
			and not isPointInObstacle(position, 2.5) then
			return position
		end
	end
	-- 안전한 기본 자리 (장애물 없는 위험구역 안쪽)
	return (dangerZone.CFrame * CFrame.new(0, halfSize.Y + 1.8, -halfSize.Z * 0.35)).Position
end

local function countActiveLoot()
	local count = 0
	for part in pairs(ActiveLoot) do
		if part.Parent then
			count = count + 1
		else
			ActiveLoot[part] = nil
		end
	end
	return count
end

-- 전리품 하나 스폰: 마커가 있으면 비어 있는 마커 위에, 없으면 위험구역 안 랜덤한 곳에
local function trySpawnLoot()
	local dangerZone = getZonePart("DangerZone")
	if not dangerZone then return end
	if countActiveLoot() >= MAX_LOOT_ON_FIELD then return end
	local safeZone = getZonePart("SafeZone")

	local markers = getLootMarkers()
	local freeMarkers = {}
	for _, marker in ipairs(markers) do
		local markerPos = marker.Position + Vector3.new(0, 1.7, 0)
		local usable = isInsideZone(dangerZone, marker.Position)
			and not (safeZone and isInsideZone(safeZone, marker.Position))
			and not isPointInObstacle(markerPos, 1.5)
		if usable then
			local occupied = false
			for part, entry in pairs(ActiveLoot) do
				if part.Parent and (entry.BasePos - markerPos).Magnitude < 2.5 then
					occupied = true
					break
				end
			end
			if not occupied then
				table.insert(freeMarkers, marker)
			end
		end
	end

	if #freeMarkers > 0 then
		local chosen = freeMarkers[math.random(#freeMarkers)]
		spawnLootPart(pickLootType(), chosen.Position + Vector3.new(0, 1.7, 0), nil)
	elseif #markers == 0 then
		-- LootSpawns 마커가 아예 없으면 위험구역 안에 알아서 랜덤 스폰
		spawnLootPart(pickLootType(), randomPointInDangerZone(dangerZone), nil)
	end
end

-- 전리품이 둥실둥실 떠서 빙글빙글 돌게 (0.06초마다 호출)
local function updateLootAnimation()
	local now = os.clock()
	for part, entry in pairs(ActiveLoot) do
		if part.Parent then
			local angle = entry.Spin + now * 1.6
			local bob = math.sin(now * 2.2 + entry.Spin) * 0.22
			part.CFrame = CFrame.new(entry.BasePos.X, entry.BasePos.Y + bob, entry.BasePos.Z)
				* CFrame.Angles(0, angle, 0)
		else
			ActiveLoot[part] = nil
		end
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🤖 12. 위험구역 순찰 보스 (3단계) — 파트 조합 골렘 로봇
-- ══════════════════════════════════════════════════════════════════════
local BossModel = nil
local BossBody = nil
local BossAlive = false
local BossHealth = 0
local BossPos = Vector3.new(0, 4, 22)
local BossParts = {}        -- { { Part = part, Offset = Vector3 } }
local BossLastAttack = 0
local BossRespawnAt = 0
local BossPatrolIndex = 1
local BossPatrolPoints = nil

local function getBossPatrolPoints(dangerZone)
	if BossPatrolPoints then return BossPatrolPoints end
	local center = dangerZone.Position
	local topY = center.Y + dangerZone.Size.Y * 0.5
	BossPatrolPoints = {
		Vector3.new(center.X, topY + 3.3, center.Z - 32),
		Vector3.new(center.X - 16, topY + 3.3, center.Z + 8),
		Vector3.new(center.X, topY + 3.3, center.Z + 28),
		Vector3.new(center.X + 14, topY + 3.3, center.Z + 10),
	}
	return BossPatrolPoints
end

local function setBossPosition(newPos)
	local delta = newPos - BossPos
	BossPos = newPos
	for _, entry in ipairs(BossParts) do
		if entry.Part and entry.Part.Parent then
			entry.Part.CFrame = CFrame.new(BossPos + entry.Offset)
		end
	end
end

local function destroyBossModel()
	if BossModel then
		BossModel:Destroy()
	end
	BossModel = nil
	BossBody = nil
	BossParts = {}
end

local function spawnBoss()
	local dangerZone = getZonePart("DangerZone")
	if not dangerZone then return end
	destroyBossModel()
	local points = getBossPatrolPoints(dangerZone)
	BossPatrolIndex = 1
	BossPos = points[1]
	BossHealth = BOSS_MAX_HEALTH
	BossAlive = true
	BossLastAttack = 0

	local model = Instance.new("Model")
	model.Name = "DZ_Boss"
	local bodyColor = Color3.fromRGB(58, 62, 82)
	local glowColor = Color3.fromRGB(255, 70, 70)

	local function bossPart(name, size, offset, color, material, shape)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Color = color
		part.Material = material or Enum.Material.Metal
		if shape then part.Shape = shape end
		part.CFrame = CFrame.new(BossPos + offset)
		part.Parent = model
		table.insert(BossParts, { Part = part, Offset = offset })
		return part
	end

	local body = bossPart("Body", Vector3.new(4.6, 4.4, 3.2), Vector3.new(0, 0, 0), bodyColor, Enum.Material.Metal)
	bossPart("Head", Vector3.new(2.4, 2.4, 2.4), Vector3.new(0, 3.2, 0), bodyColor, Enum.Material.Metal, Enum.PartType.Ball)
	bossPart("EyeL", Vector3.new(0.5, 0.5, 0.5), Vector3.new(-0.6, 3.4, 1.15), glowColor, Enum.Material.Neon, Enum.PartType.Ball)
	bossPart("EyeR", Vector3.new(0.5, 0.5, 0.5), Vector3.new(0.6, 3.4, 1.15), glowColor, Enum.Material.Neon, Enum.PartType.Ball)
	local core = bossPart("Core", Vector3.new(1.5, 1.5, 0.8), Vector3.new(0, 0.2, 1.7), glowColor, Enum.Material.Neon, Enum.PartType.Ball)
	bossPart("ArmL", Vector3.new(1.4, 3.6, 1.4), Vector3.new(-3.1, 0.2, 0), bodyColor, Enum.Material.Metal)
	bossPart("ArmR", Vector3.new(1.4, 3.6, 1.4), Vector3.new(3.1, 0.2, 0), bodyColor, Enum.Material.Metal)
	bossPart("LegL", Vector3.new(1.5, 2.4, 1.5), Vector3.new(-1.2, -3.2, 0), bodyColor, Enum.Material.Metal)
	bossPart("LegR", Vector3.new(1.5, 2.4, 1.5), Vector3.new(1.2, -3.2, 0), bodyColor, Enum.Material.Metal)
	local shoulderL = bossPart("ShoulderL", Vector3.new(1.9, 1.0, 1.9), Vector3.new(-3.1, 1.8, 0), glowColor, Enum.Material.Neon)
	local shoulderR = bossPart("ShoulderR", Vector3.new(1.9, 1.0, 1.9), Vector3.new(3.1, 1.8, 0), glowColor, Enum.Material.Neon)
	addPointLight(core, glowColor, 2.4, 18)
	addPointLight(shoulderL, glowColor, 1.4, 12)
	addPointLight(shoulderR, glowColor, 1.4, 12)

	body:SetAttribute("DZ_WorldText", "boss")
	body:SetAttribute("BossHealth", BossHealth)
	body:SetAttribute("BossMaxHealth", BOSS_MAX_HEALTH)

	model.Parent = Workspace
	BossModel = model
	BossBody = body
end

local function killBoss(killer)
	BossAlive = false
	BossHealth = 0
	local dropOrigin = BossPos
	destroyBossModel()
	BossRespawnAt = os.clock() + BOSS_RESPAWN_TIME

	-- 전리품을 사방에 폭발적으로 드랍! (누구든 주울 수 있음)
	local expiresAt = os.clock() + BOSS_LOOT_LIFETIME
	local dropCount = #BOSS_LOOT_DROPS
	for index, lootKey in ipairs(BOSS_LOOT_DROPS) do
		local lootType = LOOT_TYPE_BY_KEY[lootKey] or LOOT_TYPES[1]
		local angle = (index / dropCount) * math.pi * 2 + math.random() * 0.5
		local distance = 3 + math.random() * 4.5
		local dropPos = dropOrigin + Vector3.new(math.cos(angle) * distance, 1.2, math.sin(angle) * distance)
		spawnLootPart(lootType, dropPos, expiresAt)
	end

	local killerName = killer and killer.DisplayName or "?"
	notifyAll("bossKilled", "event", killerName)
	if killer then
		notify(killer, T(killer, "bossKilledMe"), "good")
		addMissionProgress(killer, "event", 1)
	end
end

local function damageBoss(player, amount)
	if not BossAlive or not BossBody then return end
	BossHealth = math.max(0, BossHealth - amount)
	if BossBody and BossBody.Parent then
		BossBody:SetAttribute("BossHealth", BossHealth)
		BossBody:SetAttribute("BossMaxHealth", BOSS_MAX_HEALTH)
	end
	if BossHealth <= 0 then
		killBoss(player)
	end
end

local function updateBoss(dt)
	local now = os.clock()
	if not BossAlive then
		if BossRespawnAt > 0 and now >= BossRespawnAt then
			BossRespawnAt = 0
			spawnBoss()
			notifyAll("bossSpawn", "event")
		end
		return
	end
	local dangerZone = getZonePart("DangerZone")
	if not dangerZone then return end
	local halfX = dangerZone.Size.X * 0.5 - 3
	local halfZ = dangerZone.Size.Z * 0.5 - 3
	local center = dangerZone.Position

	-- ① 가장 가까운 '위험구역 안 살아 있는 플레이어' 찾기 (추격 대상)
	local target = nil
	local targetDistance = BOSS_AGGRO_RANGE
	for _, player in ipairs(Players:GetPlayers()) do
		if ZoneStates[player] == "danger" then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.Health > 0 then
				local offset = root.Position - BossPos
				local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
				if distance <= targetDistance then
					targetDistance = distance
					target = player
				end
			end
		end
	end

	local moved = false
	if target then
		-- ② 추격 + 공격
		local character = target.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid then
			local offset = root.Position - BossPos
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local distance = flat.Magnitude
			if distance > BOSS_ATTACK_RANGE * 0.85 then
				local direction = flat.Magnitude > 0.05 and flat.Unit or Vector3.new(0, 0, 1)
				local step = math.min(BOSS_MOVE_SPEED * dt, distance - BOSS_ATTACK_RANGE * 0.75)
				local nextX = math.clamp(BossPos.X + direction.X * step, center.X - halfX, center.X + halfX)
				local nextZ = math.clamp(BossPos.Z + direction.Z * step, center.Z - halfZ, center.Z + halfZ)
				setBossPosition(Vector3.new(nextX, BossPos.Y, nextZ))
				moved = true
			end
			if distance <= BOSS_ATTACK_RANGE and now - BossLastAttack >= BOSS_ATTACK_COOLDOWN then
				BossLastAttack = now
				pcall(function()
					humanoid:TakeDamage(BOSS_DAMAGE)
				end)
			end
		end
	end

	if not moved and not target then
		-- ③ 순찰 (정해진 4곳을 돌아다님)
		local points = getBossPatrolPoints(dangerZone)
		local point = points[BossPatrolIndex]
		local offset = Vector3.new(point.X - BossPos.X, 0, point.Z - BossPos.Z)
		local distance = offset.Magnitude
		if distance < 2 then
			BossPatrolIndex = (BossPatrolIndex % #points) + 1
		else
			local direction = offset.Unit
			local step = math.min(BOSS_MOVE_SPEED * 0.55 * dt, distance)
			setBossPosition(Vector3.new(BossPos.X + direction.X * step, BossPos.Y, BossPos.Z + direction.Z * step))
		end
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 💀 13. 쓰러졌을 때 — 가방 속 미정산 전리품을 바닥에 떨어뜨림
-- ══════════════════════════════════════════════════════════════════════
local function dropBagOnDeath(player, character)
	local bag = getBag(player)
	if #bag == 0 then return end

	-- 보호권(게임패스 ③)이 있으면 가장 비싼 것부터 protectCount 개는 남겨 줌
	local protectCount = math.clamp(getProtectedItemCount(player), 0, #bag)
	table.sort(bag, function(a, b)
		return (a.Value or 0) > (b.Value or 0)
	end)

	local kept = {}
	for index = 1, protectCount do
		table.insert(kept, bag[index])
	end
	local dropped = {}
	for index = protectCount + 1, #bag do
		table.insert(dropped, bag[index])
	end
	Bags[player] = kept

	local root = character and character:FindFirstChild("HumanoidRootPart")
	local basePos = Vector3.new(0, 10, 0)
	if root then
		basePos = root.Position
	else
		local safeZone = getZonePart("SafeZone")
		if safeZone then
			basePos = safeZone.Position + Vector3.new(0, 4, 0)
		end
	end

	local expiresAt = os.clock() + DROPPED_LOOT_LIFETIME
	local droppedValue = 0
	for _, item in ipairs(dropped) do
		local lootType = LOOT_TYPE_BY_KEY[item.Key] or LOOT_TYPES[1]
		local angle = math.random() * math.pi * 2
		local distance = 2 + math.random() * 3.5
		local dropPos = basePos + Vector3.new(math.cos(angle) * distance, 1.2, math.sin(angle) * distance)
		spawnLootPart(lootType, dropPos, expiresAt)
		droppedValue = droppedValue + item.Value
	end

	pushBag(player)
	if #dropped > 0 then
		notify(player, T(player, "deathDrop", #dropped, formatNumber(droppedValue)), "bad")
	end
	if protectCount > 0 then
		notify(player, T(player, "deathProtected"), "info")
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🔄 14. 구역 판정 + 전환 처리 (0.12초마다 호출)
--     ★ SafeZone 이 DangerZone 보다 항상 우선!
-- ══════════════════════════════════════════════════════════════════════
local function updateZones()
	local safeZone = getZonePart("SafeZone")
	local dangerZone = getZonePart("DangerZone")
	local healPos = HealPad and HealPad.Position

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if humanoid and root and humanoid.Health > 0 then
			local newZone = "outside"
			if isInsideZone(safeZone, root.Position) then
				newZone = "safe"
			elseif isInsideZone(dangerZone, root.Position) then
				newZone = "danger"
			end

			local oldZone = ZoneStates[player]
			if newZone ~= oldZone then
				ZoneStates[player] = newZone
				player:SetAttribute("Zone", newZone)

				if newZone == "danger" then
					giveSword(player)
					notify(player, T(player, "zoneDangerEnter"), "warn")
				else
					removeSword(player)
					if newZone == "safe" then
						settleBag(player)   -- 가방이 비어 있으면 아무 일도 안 함
					end
				end
			end

			-- 힐링 패드: 안전구역 힐링 패드 위에 서 있으면 체력이 서서히 회복
			if newZone == "safe" and healPos and humanoid.Health < (humanoid.MaxHealth or 100) then
				local offset = root.Position - healPos
				if math.abs(offset.X) <= 2.8 and math.abs(offset.Z) <= 2.8 then
					humanoid.Health = math.min(humanoid.MaxHealth or 100, humanoid.Health + 12 * 0.12)
				end
			end
		end
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🖱 15. 공격 요청 처리 — 서버가 거리·방향·쿨다운을 직접 검사 (치트 방지)
-- ══════════════════════════════════════════════════════════════════════
local function onAttackRequest(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end

	-- 위험구역 안에서만 PvP 가능!
	if ZoneStates[player] ~= "danger" then return end

	local stats = getSwordStats(player)
	local now = os.clock()
	if now - (LastAttack[player] or 0) < stats.Cooldown then return end
	LastAttack[player] = now

	local origin = root.Position
	local look = root.CFrame.LookVector
	local lookFlat = Vector3.new(look.X, 0, look.Z)
	if lookFlat.Magnitude < 0.01 then
		lookFlat = Vector3.new(0, 0, -1)
	else
		lookFlat = lookFlat.Unit
	end

	local hitName = nil
	local hitCount = 0

	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and ZoneStates[other] == "danger" then
			local otherCharacter = other.Character
			local otherHumanoid = otherCharacter and otherCharacter:FindFirstChildOfClass("Humanoid")
			local otherRoot = otherCharacter and otherCharacter:FindFirstChild("HumanoidRootPart")
			if otherHumanoid and otherRoot and otherHumanoid.Health > 0 then
				local offset = otherRoot.Position - origin
				local flatOffset = Vector3.new(offset.X, 0, offset.Z)
				local flatDistance = flatOffset.Magnitude
				if flatDistance <= stats.Range and math.abs(offset.Y) <= 6 then
					-- 앞쪽 반원(180도) 안에 있는 상대만 맞음
					local isInFront = true
					if flatDistance > 0.05 then
						isInFront = flatOffset.Unit:Dot(lookFlat) > 0
					end
					if isInFront then
						otherHumanoid:TakeDamage(stats.Damage)
						hitCount = hitCount + 1
						hitName = other.DisplayName
					end
				end
			end
		end
	end

	-- 🤖 순찰 보스 타격 판정 (보스 몸집을 감안해 사거리 +2.5)
	local bossHit = false
	if BossAlive and BossBody and BossBody.Parent then
		local bossOffset = BossPos - origin
		local bossFlat = Vector3.new(bossOffset.X, 0, bossOffset.Z)
		local bossDistance = bossFlat.Magnitude
		if bossDistance <= stats.Range + 2.5 and math.abs(bossOffset.Y) <= 6 then
			local inFront = true
			if bossDistance > 0.05 then
				inFront = bossFlat.Unit:Dot(lookFlat) > -0.2
			end
			if inFront then
				bossHit = true
				damageBoss(player, stats.Damage)
			end
		end
	end

	if not hitName and bossHit then
		hitName = T(player, "bossName")
	end
	SwingRemote:FireClient(player, hitName, stats.Damage)

	if hitCount > 0 then
		-- [나중에 확장] 킬 보상, 처치 수 기록 등을 붙이고 싶으면 여기에!
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🎒 16. 전리품 줍기 처리 (0.1초마다 호출)
-- ══════════════════════════════════════════════════════════════════════
local function processPickups()
	local now = os.clock()

	-- ① 사라진 것 / 시간이 다 된 떨어진 전리품 정리
	for part, entry in pairs(ActiveLoot) do
		if not part.Parent then
			ActiveLoot[part] = nil
		elseif entry.ExpiresAt and now >= entry.ExpiresAt then
			ActiveLoot[part] = nil
			part:Destroy()
		end
	end
	if next(ActiveLoot) == nil then return end

	-- ② 위험구역에 살아 있는 플레이어들의 위치와 가방을 미리 모아 둠
	local collectors = {}
	local collectorCount = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if ZoneStates[player] == "danger" then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and humanoid.Health > 0 and root then
				collectors[player] = {
					Position = root.Position,
					Bag = getBag(player),
					Capacity = getBagCapacity(player),
				}
				collectorCount = collectorCount + 1
			end
		end
	end
	if collectorCount == 0 then return end

	-- ③ 전리품마다 가장 가까운(가방에 자리 있는) 사람에게 담기
	for part, entry in pairs(ActiveLoot) do
		if part.Parent then
			local lootPosition = part.Position
			local nearestPlayer = nil
			local nearestDistance = PICKUP_RADIUS

			for player, info in pairs(collectors) do
				if #info.Bag < info.Capacity then
					local distance = (info.Position - lootPosition).Magnitude
					if distance <= nearestDistance then
						nearestDistance = distance
						nearestPlayer = player
					end
				end
			end

			if nearestPlayer then
				local info = collectors[nearestPlayer]
				table.insert(info.Bag, { Key = entry.Type.Key, Value = entry.Type.Value })
				ActiveLoot[part] = nil
				part:Destroy()
				pushBag(nearestPlayer)
				addMissionProgress(nearestPlayer, "loot", 1)
			else
				-- 가방이 꽉 찬 사람이 바로 옆에 있으면 2초에 한 번만 알려 줌
				for player, info in pairs(collectors) do
					if #info.Bag >= info.Capacity and (info.Position - lootPosition).Magnitude <= PICKUP_RADIUS then
						if now - (LastBagFullWarn[player] or 0) > 2 then
							LastBagFullWarn[player] = now
							notify(player, T(player, "bagFull"), "warn")
						end
						break
					end
				end
			end
		end
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 📦 17. 대박 보급 상자 (2단계) — 45초마다 위험구역 중앙에 떨어짐!
-- ══════════════════════════════════════════════════════════════════════
local SupplyDrop = nil
local SupplyDropInfo = nil

local function clearSupplyDrop()
	if SupplyDrop then
		SupplyDrop:Destroy()
	end
	SupplyDrop = nil
	SupplyDropInfo = nil
end

local function pickSupplyDropPosition(dangerZone)
	local center = dangerZone.Position
	local topY = center.Y + dangerZone.Size.Y * 0.5
	local restY = topY + SUPPLY_PLATFORM_HEIGHT + 1.7
	local safeZone = getZonePart("SafeZone")
	for _ = 1, 20 do
		local x = center.X + (math.random() - 0.5) * 9
		local z = center.Z + (math.random() - 0.5) * 9
		local position = Vector3.new(x, restY, z)
		if not (safeZone and isInsideZone(safeZone, position))
			and not isPointInObstacle(Vector3.new(x, topY + 2, z), 2.5) then
			return position
		end
	end
	return Vector3.new(center.X, restY, center.Z)
end

local function announceSupplyDrop()
	if not getZonePart("DangerZone") then return end
	notifyAll("supplyWarn", "event", SUPPLY_DROP_WARN_TIME)
end

local function spawnSupplyDrop()
	local dangerZone = getZonePart("DangerZone")
	if not dangerZone then return end
	clearSupplyDrop()

	local restPosition = pickSupplyDropPosition(dangerZone)
	local part = Instance.new("Part")
	part.Name = "DZ_SupplyDrop"
	part.Size = Vector3.new(3.4, 3.4, 3.4)
	part.Color = Color3.fromRGB(255, 205, 60)
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.CFrame = CFrame.new(restPosition.X, restPosition.Y + SUPPLY_DROP_FALL_HEIGHT, restPosition.Z)
	part:SetAttribute("DZ_WorldText", "supplydrop")
	part:SetAttribute("OpenProgress", 0)
	part.Parent = Workspace

	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Color = Color3.fromRGB(255, 205, 60)
	light.Brightness = 3
	light.Range = 26
	light.Parent = part

	SupplyDrop = part
	SupplyDropInfo = {
		RestPosition = restPosition,
		Landed = false,
		Progress = 0,
		Holder = nil,
		ExpiresAt = nil,
	}
end

local function openSupplyDrop(player)
	SupplyDropInfo = nil
	clearSupplyDrop()

	local bag = getBag(player)
	local capacity = getBagCapacity(player)
	local gemsAdded = 0
	local overflowCoins = 0
	for _ = 1, SUPPLY_DROP_GEMS do
		if #bag < capacity then
			table.insert(bag, { Key = "gem", Value = 50 })
			gemsAdded = gemsAdded + 1
		else
			overflowCoins = overflowCoins + 50
		end
	end
	local totalCoins = SUPPLY_DROP_COINS + overflowCoins
	Cash[player] = (Cash[player] or 0) + totalCoins
	pushCash(player)
	pushBag(player)
	savePlayerData(player)

	notifyAll("supplyOpenedAll", "event", player.DisplayName, formatNumber(SUPPLY_DROP_COINS))
	if gemsAdded > 0 then
		notify(player, T(player, "supplyOpenedGems", formatNumber(totalCoins), gemsAdded), "good")
	else
		notify(player, T(player, "supplyOpenedFull", formatNumber(totalCoins)), "good")
	end
	addMissionProgress(player, "event", 1)
	refreshRankingBoard()
end

-- 0.1초마다 호출: (1) 하늘에서 낙하 (2) 다가온 플레이어가 2초 기다리면 개방
local function updateSupplyDrop(dt)
	local info = SupplyDropInfo
	if not info then return end
	if not SupplyDrop or not SupplyDrop.Parent then
		clearSupplyDrop()
		return
	end
	local part = SupplyDrop
	local now = os.clock()

	if not info.Landed then
		local rest = info.RestPosition
		local currentY = part.Position.Y
		local newY = currentY - SUPPLY_DROP_FALL_SPEED * dt
		if newY <= rest.Y then
			newY = rest.Y
			info.Landed = true
			info.ExpiresAt = now + SUPPLY_DROP_LIFETIME
			part:SetAttribute("OpenProgress", 0)
			notifyAll("supplyLanded", "event")
		end
		part.CFrame = CFrame.new(rest.X, newY, rest.Z) * CFrame.Angles(0, now * 2.2, 0)
		return
	end

	if info.ExpiresAt and now >= info.ExpiresAt then
		notifyAll("supplyExpired", "info")
		clearSupplyDrop()
		return
	end

	-- 가장 가까운 위험구역 플레이어 찾기
	local nearest = nil
	local nearestDistance = SUPPLY_DROP_RADIUS
	for _, player in ipairs(Players:GetPlayers()) do
		if ZoneStates[player] == "danger" then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.Health > 0 then
				local offset = root.Position - part.Position
				local flatDistance = Vector3.new(offset.X, 0, offset.Z).Magnitude
				if flatDistance <= nearestDistance then
					nearestDistance = flatDistance
					nearest = player
				end
			end
		end
	end

	if nearest == nil then
		info.Holder = nil
		info.Progress = 0
		part:SetAttribute("OpenProgress", 0)
		return
	end
	if info.Holder ~= nearest then
		info.Holder = nearest
		info.Progress = 0
	end
	info.Progress = info.Progress + dt
	local ratio = math.clamp(info.Progress / SUPPLY_DROP_OPEN_TIME, 0, 1)
	part:SetAttribute("OpenProgress", ratio)
	if info.Progress >= SUPPLY_DROP_OPEN_TIME then
		openSupplyDrop(nearest)
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🛒 18. 상점 & 게임패스 처리 (서버가 모든 구매를 검증!)
-- ══════════════════════════════════════════════════════════════════════
local function publishShopConfig()
	local old = ReplicatedStorage:FindFirstChild("DZ_ShopConfig")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "DZ_ShopConfig"
	folder.Parent = ReplicatedStorage
	folder:SetAttribute("Order", table.concat(UPGRADE_ORDER, ","))
	folder:SetAttribute("PassOrder", table.concat(GAMEPASS_ORDER, ","))

	local function joinNumbers(list)
		local out = {}
		for index, value in ipairs(list) do
			out[index] = tostring(value)
		end
		return table.concat(out, ",")
	end

	for _, key in ipairs(UPGRADE_ORDER) do
		local def = UPGRADES[key]
		local config = Instance.new("Configuration")
		config.Name = key
		config:SetAttribute("Key", key)
		config:SetAttribute("Icon", def.Icon)
		config:SetAttribute("DisplayName_ko", def.DisplayName_ko)
		config:SetAttribute("DisplayName_en", def.DisplayName_en)
		config:SetAttribute("Desc_ko", def.Desc_ko)
		config:SetAttribute("Desc_en", def.Desc_en)
		config:SetAttribute("MaxLevel", def.MaxLevel)
		config:SetAttribute("Prices", joinNumbers(def.Prices))
		config:SetAttribute("Effects", joinNumbers(def.Effects))
		config:SetAttribute("EffectLabels_ko", table.concat(def.EffectLabels_ko, "|"))
		config:SetAttribute("EffectLabels_en", table.concat(def.EffectLabels_en, "|"))
		config.Parent = folder
	end

	for _, key in ipairs(GAMEPASS_ORDER) do
		local info = GAMEPASS_INFO[key]
		local config = Instance.new("Configuration")
		config.Name = "pass_" .. key
		config:SetAttribute("Key", key)
		config:SetAttribute("Icon", info.Icon)
		config:SetAttribute("DisplayName_ko", info.DisplayName_ko)
		config:SetAttribute("DisplayName_en", info.DisplayName_en)
		config:SetAttribute("Desc_ko", info.Desc_ko)
		config:SetAttribute("Desc_en", info.Desc_en)
		config:SetAttribute("GamepassId", GAMEPASS_IDS[key] or 0)
		config.Parent = folder
	end
end

local function onShopRequest(player, action, key)
	if type(key) ~= "string" then return end

	if action == "pass" then
		local info = GAMEPASS_INFO[key]
		if not info then return end
		local lang = getLocale(player)
		local passName = info["DisplayName_" .. lang] or info.DisplayName_ko or key
		local passId = GAMEPASS_IDS[key] or 0
		if passId <= 0 then
			notify(player, T(player, "passIdMissing"), "warn")
			return
		end
		if playerOwnsPass(player, key) then
			notify(player, T(player, "passAlreadyOwned"), "info")
			return
		end
		if not MarketplaceService then
			notify(player, T(player, "passPromptFail"), "warn")
			return
		end
		local ok, err = pcall(function()
			MarketplaceService:PromptGamePassPurchase(player, passId)
		end)
		if not ok then
			warn("[위험구역] 게임패스 결제 창 열기 실패:", err)
			notify(player, T(player, "passPromptFail"), "warn")
		end
		return
	end

	if action ~= "upgrade" then return end
	local def = UPGRADES[key]
	if not def then return end
	local levels = UpgradeLevels[player]
	if not levels then return end

	-- 안전구역에서만 구매 가능!
	if ZoneStates[player] ~= "safe" then
		notify(player, T(player, "shopSafeOnly"), "warn")
		return
	end

	local currentLevel = getUpgradeLevel(player, key)
	local displayName = getLocalizedUpgradeName(player, key)
	if currentLevel >= def.MaxLevel then
		notify(player, T(player, "shopMaxLevel", displayName), "warn")
		return
	end

	local price = def.Prices[currentLevel]
	if (Cash[player] or 0) < price then
		notify(player, T(player, "shopNotEnough", displayName, currentLevel + 1, formatNumber(price)), "bad")
		return
	end

	Cash[player] = (Cash[player] or 0) - price
	levels[key] = currentLevel + 1
	pushCash(player)
	pushUpgradeAttributes(player)
	pushBag(player)
	applyUpgradeToCharacter(player, key)
	savePlayerData(player)
	refreshRankingBoard()

	notify(player, T(player, "shopBought", displayName, currentLevel + 1, formatNumber(price)), "good")
end

-- ══════════════════════════════════════════════════════════════════════
-- 👤 19. 플레이어 입장 / 캐릭터 생성 / 퇴장
-- ══════════════════════════════════════════════════════════════════════
local function onCharacterSpawned(player, character)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if humanoid then
		-- 업그레이드 체력·이동속도 적용 (2단계)
		local maxHealth = getMaxHealth(player)
		humanoid.MaxHealth = maxHealth
		humanoid.Health = maxHealth
		humanoid.WalkSpeed = getWalkSpeed(player)

		humanoid.Died:Connect(function()
			dropBagOnDeath(player, character)
			ZoneStates[player] = nil
			player:SetAttribute("Zone", "outside")
		end)
	end

	-- 매번 SafeZone 한가운데 위로 리스폰 (기본 SpawnLocation 이 어디에 있든 OK)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root then
		local function snapToSafeZone()
			local safeZone = getZonePart("SafeZone")
			if safeZone and character.Parent then
				local spawnCFrame = safeZone.CFrame * CFrame.new(0, safeZone.Size.Y * 0.5 + 4, 0)
				character:PivotTo(CFrame.new(spawnCFrame.Position))
			end
		end
		-- SpawnLocation 이 멀리 있어도 구역 밖에 떨어지지 않게 즉시 한 번, 물리 적용 뒤 한 번 더 이동
		snapToSafeZone()
		task.wait(0.15)
		snapToSafeZone()
	end
end

local function onPlayerAdded(player)
	Bags[player] = {}
	Cash[player] = 0
	UpgradeLevels[player] = defaultUpgradeLevels()
	TotalEarned[player] = 0
	Missions[player] = {
		loot = { Progress = 0, Tier = 1 },
		settle = { Progress = 0, Tier = 1 },
		event = { Progress = 0, Tier = 1 },
	}
	GamepassOwned[player] = { bag2x = false, cash2x = false, protect = false, superDash = false }
	DataLoaded[player] = false
	DataOk[player] = false
	ZoneStates[player] = nil

	setupLeaderstats(player)

	-- HUD 가 바로 읽을 수 있게 기본값 세팅
	player:SetAttribute("Zone", "outside")
	player:SetAttribute("BagCount", 0)
	player:SetAttribute("BagValue", 0)
	player:SetAttribute("Cash", 0)
	player:SetAttribute("DashCooldown", getDashCooldown(player))
	pushBag(player)
	pushUpgradeAttributes(player)
	pushMissions(player)
	pushRank(player)
	for _, key in ipairs(GAMEPASS_ORDER) do
		player:SetAttribute("Pass_" .. key, false)
	end

	player.CharacterAdded:Connect(function(character)
		onCharacterSpawned(player, character)
	end)

	-- 게임패스 보유 여부 확인 (ID 가 0이면 아무것도 안 하고 기본값 유지)
	task.spawn(function()
		local ok, err = pcall(refreshGamepassOwnership, player)
		if not ok then
			warn("[위험구역] 게임패스 확인 실패:", err)
		end
		applyGamepassesToPlayer(player)
	end)

	-- DataStore 에서 보유 코인 + 업그레이드 + 누적 정산 불러오기 (실패해도 게임은 그대로 진행)
	task.spawn(function()
		local ok, result = pcall(function()
			if not saveStore then
				error("DataStore unavailable before publish")
			end
			local saved = saveStore:GetAsync("save_" .. tostring(player.UserId))
			if saved == nil then
				-- 1단계 예전 저장(숫자만: cash_<id>)이 있으면 이어받기
				local legacyCash = saveStore:GetAsync("cash_" .. tostring(player.UserId))
				if legacyCash ~= nil then
					return { Cash = legacyCash, Upgrades = nil, TotalEarned = nil }
				end
			end
			return saved
		end)
		DataLoaded[player] = true
		DataOk[player] = ok
		if ok then
			local loadedCash = 0
			local loadedTotal = 0
			local loadedLevels = defaultUpgradeLevels()
			if type(result) == "table" then
				loadedCash = tonumber(result.Cash) or 0
				loadedTotal = tonumber(result.TotalEarned) or 0
				if type(result.Upgrades) == "table" then
					for _, key in ipairs(UPGRADE_ORDER) do
						loadedLevels[key] = sanitizeUpgradeLevel(key, result.Upgrades[key])
					end
				end
			elseif type(result) == "number" then
				loadedCash = result
			end
			Cash[player] = loadedCash
			TotalEarned[player] = loadedTotal
			if not UpgradeLevels[player] then
				UpgradeLevels[player] = defaultUpgradeLevels()
			end
			for key, level in pairs(loadedLevels) do
				UpgradeLevels[player][key] = level
			end
			pushCash(player)
			pushBag(player)
			pushUpgradeAttributes(player)
			pushRank(player)
			player:SetAttribute("DashCooldown", getDashCooldown(player))
			applyAllUpgradesToCharacter(player)
			refreshRankingBoard()
		else
			warn("[위험구역] DataStore 를 불러오지 못했어요 (가이드 7단계: API 서비스 켜기):", result)
		end
	end)

	-- HUD 가 준비된 뒤에 안내 메시지를 띄우기 위해 3초 기다림
	task.delay(3, function()
		if not player.Parent then return end

		if DataLoaded[player] then
			if DataOk[player] then
				if (Cash[player] or 0) > 0 then
					notify(player, T(player, "savedCashLoaded", formatNumber(Cash[player])), "info")
				end
			else
				notify(player, T(player, "dataStoreOff"), "warn")
			end
		end

		local missing = {}
		if not getZonePart("SafeZone") then table.insert(missing, "SafeZone") end
		if not getZonePart("DangerZone") then table.insert(missing, "DangerZone") end
		if #missing > 0 then
			notify(player, T(player, "missingZoneParts", table.concat(missing, ", ")), "warn")
		end
	end)

	refreshRankingBoard()
end

local function onPlayerRemoving(player)
	savePlayerData(player)
	Bags[player] = nil
	Cash[player] = nil
	UpgradeLevels[player] = nil
	TotalEarned[player] = nil
	Missions[player] = nil
	GamepassOwned[player] = nil
	DataLoaded[player] = nil
	DataOk[player] = nil
	ZoneStates[player] = nil
	LastAttack[player] = nil
	LastBagFullWarn[player] = nil
	refreshRankingBoard()
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
Players.RespawnTime = RESPAWN_TIME

-- 이미 들어와 있는 플레이어가 있으면 처리
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

-- 공격 요청 연결
AttackRemote.OnServerEvent:Connect(function(player)
	local ok, err = pcall(onAttackRequest, player)
	if not ok then
		warn("[위험구역] 공격 처리 중 오류:", err)
	end
end)

-- 상점 / 게임패스 요청 연결
ShopRemote.OnServerEvent:Connect(function(player, action, key)
	local ok, err = pcall(onShopRequest, player, action, key)
	if not ok then
		warn("[위험구역] 상점 처리 중 오류:", err)
	end
end)

-- 게임패스 구매 완료 감지 (PromptGamePassPurchaseFinished)
if MarketplaceService then
	local okConnect = pcall(function()
		MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
			if not wasPurchased or not player or not player.Parent then return end
			task.spawn(function()
				pcall(refreshGamepassOwnership, player)
				applyGamepassesToPlayer(player)

				local boughtKey = nil
				for _, key in ipairs(GAMEPASS_ORDER) do
					if (GAMEPASS_IDS[key] or 0) == gamePassId then
						boughtKey = key
						break
					end
				end
				if boughtKey then
					local info = GAMEPASS_INFO[boughtKey]
					local lang = getLocale(player)
					local passName = info["DisplayName_" .. lang] or info.DisplayName_ko or boughtKey
					notify(player, T(player, "passPurchased", passName), "good")
				end
			end)
		end)
	end)
	if not okConnect then
		warn("[위험구역] PromptGamePassPurchaseFinished 연결 실패 (Studio 오프라인 테스트에서는 정상일 수 있어요)")
	end
end

-- 서버가 꺼질 때도 저장
game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		savePlayerData(player)
	end
end)

-- ══════════════════════════════════════════════════════════════════════
-- ▶ 20. 월드 준비 (맵 자동 건축 · 조명 · 설정 배포 · 보스 첫 등장)
-- ══════════════════════════════════════════════════════════════════════
applyLightingAtmosphere()
prepareZones()
buildGeneratedMap()
publishShopConfig()
refreshRankingBoard()
spawnBoss()

-- ══════════════════════════════════════════════════════════════════════
-- ▶ 21. 계속 돌아가는 반복 작업들
-- ══════════════════════════════════════════════════════════════════════
-- ① 구역 판정 (0.12초마다)
task.spawn(function()
	while true do
		local ok, err = pcall(updateZones)
		if not ok then warn("[위험구역] 구역 판정 중 오류:", err) end
		task.wait(0.12)
	end
end)

-- ② 전리품 줍기 (0.1초마다)
task.spawn(function()
	while true do
		local ok, err = pcall(processPickups)
		if not ok then warn("[위험구역] 줍기 처리 중 오류:", err) end
		task.wait(0.1)
	end
end)

-- ③ 전리품 새로 스폰 (LOOT_SPAWN_INTERVAL 초마다)
task.spawn(function()
	while true do
		local ok, err = pcall(function()
			for _ = 1, LOOT_PER_SPAWN_TICK do
				trySpawnLoot()
			end
		end)
		if not ok then warn("[위험구역] 전리품 스폰 중 오류:", err) end
		task.wait(LOOT_SPAWN_INTERVAL)
	end
end)

-- ④ 전리품 둥실둥실 회전 (0.06초마다)
task.spawn(function()
	while true do
		local ok, err = pcall(updateLootAnimation)
		if not ok then warn("[위험구역] 전리품 애니메이션 중 오류:", err) end
		task.wait(0.06)
	end
end)

-- ⑤ 보급 상자 낙하·개방 처리 (0.1초마다)
task.spawn(function()
	while true do
		local ok, err = pcall(function()
			updateSupplyDrop(0.1)
		end)
		if not ok then warn("[위험구역] 보급 상자 처리 중 오류:", err) end
		task.wait(0.1)
	end
end)

-- ⑥ 순찰 보스 이동·공격·리스폰 (0.1초마다)
task.spawn(function()
	while true do
		local ok, err = pcall(function()
			updateBoss(0.1)
		end)
		if not ok then warn("[위험구역] 순찰 보스 처리 중 오류:", err) end
		task.wait(0.1)
	end
end)

-- ⑦ 대박 보급 상자 스케줄 (45초마다: 5초 전 안내 → 낙하)
task.spawn(function()
	while true do
		task.wait(SUPPLY_DROP_INTERVAL - SUPPLY_DROP_WARN_TIME)
		local ok, err = pcall(announceSupplyDrop)
		if not ok then warn("[위험구역] 보급 상자 안내 중 오류:", err) end
		task.wait(SUPPLY_DROP_WARN_TIME)
		ok, err = pcall(spawnSupplyDrop)
		if not ok then warn("[위험구역] 보급 상자 생성 중 오류:", err) end
	end
end)

-- ⑧ 랭킹판 실시간 갱신 (2초마다)
task.spawn(function()
	while true do
		task.wait(2)
		local ok, err = pcall(refreshRankingBoard)
		if not ok then warn("[위험구역] 랭킹판 갱신 중 오류:", err) end
	end
end)

-- ⑨ 보유 코인 + 업그레이드 자동 저장 (60초마다)
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do
			savePlayerData(player)
		end
	end
end)

print("[위험구역] 서버 스크립트(2단계+3단계) 시작 완료! Workspace 에 SafeZone / DangerZone 파트가 있는지 확인하세요.")
