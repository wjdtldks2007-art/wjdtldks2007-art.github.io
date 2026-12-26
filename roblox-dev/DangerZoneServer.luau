-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  위험구역 파밍 & 약탈전 — ① 서버 스크립트 (2차 개인 기지·금고·방어) ║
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
--   · 🏛️ [1차] 중앙 메인 거래소 광장 — 중앙 거래소(랜드마크)·코인/무기 상점·보석 상점·랭킹판 2종·무료 보급 상자·위험구역 게이트
--   · 💎 [1차] 보석(Gem) 화폐 — 보스·보급 상자·미션·무료 상자·현상금에서 획득, 로벅스 충전(GEM_PRODUCT_IDS)
--   · 🔫 [1차] 무기 상점 — 권총·돌격소총·수류탄 (+ 보석 전용 전설 무기) · 서버 레이캐스트 판정 · 총알 궤적·폭발 이펙트
--   · 🚨 [1차] 수배(Wanted)·현상금(Bounty) — 범죄를 저지를수록 ★1~★5 상승, 수배자 처치 시 현상금 코인+보석 획득
--   · 🏰 [2차] 개인 약탈 기지 — 빈 슬롯 12곳([v11] 2열×3행 × 양쪽) 자동 배정, 바닥·외벽·출입문·금고·관리 단말기 자동 건축 (퇴장 시 반납)
--   · 🔨 [v11] 플레이어 직접 건축 — 내 기지 안에서 H 키(🔨 건축) → 팔레트에서 벽·창문·경사로·바닥·포탑·레이저를 골라 마우스/터치로 직접 배치·R 회전·❌ 철거(50% 환급) · DataStore 저장
--   · 🌐 [v11] 100% 한/영 — 홀로그램(SurfaceGui)까지 한국어/영어 · HUD 🌐 한/영 버튼(수동 전환) · 설정 저장
--   · 🏰✨ [v8] 기지 6배 확대(64×64) · 광장에서 멀리(x ±190) · 하늘 비컨+닉네임 표지판 · 내 기지로 이동 버튼 · 나무 제거
--   · 🌀 [v8] 붉은 소용돌이 포털(안전구역 반대편 → 위험구역 입구 워프) · 🎰 행운 뽑기(코인/보석 룰렛)
--   · ✨ [v8] 중앙 대형 메인 거래소 · 고퀄 홀로그램 거래소 · 고퀄 SF 상점 부스 · 메탈 타일 광장 바닥
--   · 🏦 [2차] 금고 — 코인 예치/출금 + 60초마다 이자(레벨별 1~3%), 남에게 털리면 25%+ 보석 + 수배 ★+1 · 현상금↑
--   · 🔫⚡🤖🛡️ [2차] 기지 방어 — 자동 포탑 ×2 · 레이저 함정 ×2 · 경비 로봇 ×1 · 강화 금고 방어막(출입문 강화)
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

-- [1차] 함수·설정(DZ)과 플레이어 상태(S)를 테이블 하나에 모음 — Luau 의 'local 변수 200개' 제한을 피하려고!
local DZ = {}
local S = {}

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
	{ Key = "gem",   Name = "수정",      Name_en = "Crystal",     Value = 50,  Weight = 30, Color = Color3.fromRGB(80, 210, 255),  Shape = Enum.PartType.Ball,     Size = Vector3.new(1.6, 1.6, 1.6) },  -- ※ 이름만 '수정' — 💎 보석(Gem) 화폐와 다른 코인용 전리품!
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
-- 💎 [1차] 보석(Gem) 충전 — 로벅스 Developer Product 숫자 ID
--   create.roblox.com → Monetization → Developer Products 에서 상품을 만들고
--   그 숫자 ID 를 아래 3곳에 넣으면 로벅스로 보석을 충전할 수 있어요.
--   0 으로 두면 결제 대신 "ID 를 넣으면 열려요" 안내만 떠요.
-- ══════════════════════════════════════════════════════════════════════
local GEM_PRODUCT_IDS = {
	gem100 = 0,   -- 💎 보석 100개 충전
	gem300 = 0,   -- 💎 보석 300개 충전
	gem800 = 0,   -- 💎 보석 800개 충전
}
DZ.GemProductOrder = { "gem100", "gem300", "gem800" }
DZ.GemProducts = {
	gem100 = { Icon = "💎", Amount = 100, DisplayName_ko = "보석 100개", DisplayName_en = "100 Gems" },
	gem300 = { Icon = "💎", Amount = 300, DisplayName_ko = "보석 300개", DisplayName_en = "300 Gems" },
	gem800 = { Icon = "💎", Amount = 800, DisplayName_ko = "보석 800개", DisplayName_en = "800 Gems" },
}

-- ══════════════════════════════════════════════════════════════════════
-- 🔫 [1차] 무기 상점 — 근접(검) 외에 권총·돌격소총·수류탄 + 보석 전용 전설 무기
--   Kind = "ranged"(총기 · 서버 레이캐스트) | "thrown"(수류탄 · 포물선 후 폭발)
-- ══════════════════════════════════════════════════════════════════════
DZ.RarityInfo = {
	common    = { ko = "일반", en = "Common" },
	uncommon  = { ko = "고급", en = "Uncommon" },
	rare      = { ko = "희귀", en = "Rare" },
	epic      = { ko = "영웅", en = "Epic" },
	legendary = { ko = "전설", en = "Legendary" },
}

DZ.Weapons = {
	pistol = {
		Icon = "🔫", Kind = "ranged", Rarity = "uncommon", Currency = "coin", Price = 400,
		Damage = 16, Cooldown = 0.45, Range = 60,
		Name_ko = "권총", Name_en = "Pistol",
		Desc_ko = "가볍고 빠른 기본 총기 · 중거리", Desc_en = "Light, quick starter sidearm · mid range",
		Color = Color3.fromRGB(205, 215, 235), TracerColor = Color3.fromRGB(255, 235, 150),
	},
	rifle = {
		Icon = "🔫", Kind = "ranged", Rarity = "epic", Currency = "coin", Price = 1400,
		Damage = 11, Cooldown = 0.16, Range = 80,
		Name_ko = "돌격소총", Name_en = "Assault Rifle",
		Desc_ko = "연사형 장총 · 아주 긴 사거리", Desc_en = "Rapid-fire long gun · very long range",
		Color = Color3.fromRGB(120, 140, 170), TracerColor = Color3.fromRGB(120, 220, 255),
	},
	grenade = {
		Icon = "💣", Kind = "thrown", Rarity = "rare", Currency = "coin", Price = 700,
		Damage = 70, Cooldown = 3.5, Range = 45, Radius = 14, Fuse = 1.8, ThrowSpeed = 28, ThrowLift = 22,
		Name_ko = "수류탄", Name_en = "Grenade",
		Desc_ko = "던지면 1.8초 뒤 폭발 · 반경 14 안의 모두에게 70뎀", Desc_en = "Explodes after 1.8s · 70 dmg to everyone within 14",
		Color = Color3.fromRGB(120, 200, 110), TracerColor = Color3.fromRGB(255, 150, 60),
	},
	stormPistol = {
		Icon = "🌩️", Kind = "ranged", Rarity = "legendary", Currency = "gem", Price = 40,
		Damage = 28, Cooldown = 0.35, Range = 70,
		Name_ko = "폭풍 권총", Name_en = "Storm Pistol",
		Desc_ko = "💎 전설 무기 · 강력한 한 방", Desc_en = "💎 Legendary weapon · heavy hit",
		Color = Color3.fromRGB(150, 200, 255), TracerColor = Color3.fromRGB(170, 220, 255),
	},
	laserRifle = {
		Icon = "⚡", Kind = "ranged", Rarity = "legendary", Currency = "gem", Price = 90,
		Damage = 20, Cooldown = 0.12, Range = 95,
		Name_ko = "레이저 소총", Name_en = "Laser Rifle",
		Desc_ko = "💎 전설 무기 · 초고속 연사 · 최장 사거리", Desc_en = "💎 Legendary weapon · ultra rapid fire · longest range",
		Color = Color3.fromRGB(255, 140, 240), TracerColor = Color3.fromRGB(255, 120, 240),
	},
	thunderGrenade = {
		Icon = "🌩️", Kind = "thrown", Rarity = "legendary", Currency = "gem", Price = 60,
		Damage = 110, Cooldown = 3.5, Range = 45, Radius = 18, Fuse = 1.6, ThrowSpeed = 28, ThrowLift = 24,
		Name_ko = "천둥 수류탄", Name_en = "Thunder Grenade",
		Desc_ko = "💎 전설 무기 · 반경 18 안의 모두에게 110뎀", Desc_en = "💎 Legendary weapon · 110 dmg to everyone within 18",
		Color = Color3.fromRGB(190, 160, 255), TracerColor = Color3.fromRGB(200, 170, 255),
	},
}
DZ.WeaponOrder = { "pistol", "rifle", "grenade", "stormPistol", "laserRifle", "thunderGrenade" }
DZ.ShopWeaponOrder = { "pistol", "rifle", "grenade" }              -- 🪙 코인 상점에 진열
DZ.GemWeaponOrder = { "stormPistol", "laserRifle", "thunderGrenade" } -- 💎 보석 상점에 진열
DZ.DefaultWeapon = "sword"

DZ.GrenadeGravity = 60   -- 수류탄 낙하 가속도(스터드/초²)
DZ.ShotHitRadius = 2.2  -- 총알 판정 반경 (플레이어)
DZ.BossHitRadius = 3.4  -- 총알 판정 반경 (보스)

-- 💎 보석 상점 — 희귀 스킨 (무기 색·발광 변경)
DZ.SkinOrder = { "aurora", "shadow" }
DZ.Skins = {
	aurora = {
		Icon = "🌌", Price = 25, Currency = "gem",
		Name_ko = "오로라 스킨", Name_en = "Aurora Skin",
		Desc_ko = "무기에 청록빛 오로라 발광이 흐르는 희귀 스킨", Desc_en = "Rare skin that gives your weapon an aurora glow",
		Color = Color3.fromRGB(130, 245, 255), Glow = 2.4, GlowRange = 14,
	},
	shadow = {
		Icon = "🖤", Price = 25, Currency = "gem",
		Name_ko = "그림자 스킨", Name_en = "Shadow Skin",
		Desc_ko = "검게 물든 무기 · 보랏빛 검기", Desc_en = "Darkened weapon with a violet glow",
		Color = Color3.fromRGB(110, 60, 200), Glow = 2.0, GlowRange = 12,
	},
}

-- 💎 보석 상점 — 부스터 (10분)
DZ.BoosterOrder = { "coin2x", "speedBoost" }
DZ.Boosters = {
	coin2x = {
		Icon = "💰", Price = 15, Currency = "gem", Duration = 600,
		Name_ko = "코인 2배 부스트 (10분)", Name_en = "2x Coin Boost (10 min)",
		Desc_ko = "10분 동안 안전구역 정산 코인이 2배!", Desc_en = "Double your settled coins for 10 minutes!",
	},
	speedBoost = {
		Icon = "👟", Price = 10, Currency = "gem", Duration = 600,
		Name_ko = "신속 부스트 (10분)", Name_en = "Speed Boost (10 min)",
		Desc_ko = "10분 동안 이동속도 +4!", Desc_en = "+4 walk speed for 10 minutes!",
	},
}

-- ══════════════════════════════════════════════════════════════════════
-- 🚨 [1차] 수배(Wanted) · 현상금(Bounty) 설정
-- ══════════════════════════════════════════════════════════════════════
DZ.Wanted = {
	MaxLevel = 5,          -- ★1 ~ ★5
	BountyPerKill = 100,   -- 플레이어 처치 시 기본 현상금
	BountyLootRate = 0.25, -- 쓰러뜨린 플레이어가 들고 있던 미정산 전리품 가치의 25% 추가
	BountyBoss = 50,       -- 순찰 보스 처치 시 현상금
	GemDivisor = 250,      -- 현상금 ÷ 250 = 보석 보상 (최소 1개)
	DecayTime = 30,        -- 마지막 범죄 후 이 시간(초) 동안 조용하면 ★ -1
	AttackMemory = 6,      -- 마지막 타격 후 이 초 안에 쓰러지면 그 공격자의 킬로 인정
	BossGemReward = 3,     -- 순찰 보스 처치 시 보석 보상
}

-- ══════════════════════════════════════════════════════════════════════
-- 🎁 [1차] 광장 무료 보급 상자 설정 (3분마다 무료 보상!)
-- ══════════════════════════════════════════════════════════════════════
DZ.FreeChest = {
	Cooldown = 180,   -- 한 번 받고 다음 보상까지(초) = 3분
	Radius = 6,       -- 이 거리(스터드) 안에서 E 프롬프트로 수령 가능 (자동 수령 아님 · 여유 +4)
	CoinMin = 150,
	CoinMax = 400,
	GemMin = 1,
	GemMax = 3,
}


-- ══════════════════════════════════════════════════════════════════════
-- 🏰 [2차] 개인 약탈 기지 · 금고 · 방어 시스템 설정
--   · 광장(안전구역)·위험구역 양옆 바깥에 개인 기지 슬롯 12개 ([v11] 양옆 3개씩 추가)
--     (접속하면 빈 슬롯 자동 배정 · 퇴장하면 철거하고 슬롯 반납)
--   · 기지 관리 단말기(E) → 기지 업그레이드(Lv1~3) · 금고 예치/출금/이자
--   · 방어 시설 : 자동 포탑 ×2 · 레이저 함정 ×2 · 경비 로봇 ×1 · 강화 금고 방어막 ×1
--   · 남의 기지에 침입해 금고 앞에서 E 홀드(2.5초) → 금고 털기 (수배 ★+1 · 현상금↑ · 45초 보호막)
-- ══════════════════════════════════════════════════════════════════════
DZ.BaseConfig = {
	SlotCount = 12,              -- [v11] 개인 기지 슬롯 개수 (2열×3행 × 양옆 = 총 12곳!)
	HalfSize = 32,               -- 기지 바닥 반폭 (64 × 64 스터드 = 면적 4,096 = 기존 26×26 대비 6.06배!)
	WallHeight = 13,             -- 64×64 스케일 외벽 높이 (기존 7)
	WallThick = 2.0,             -- 외벽 두께 (기존 1.2)
	FloorTopY = 1.0,             -- 기지 바닥 윗면 높이 (SafeZone·DangerZone 바닥과 같은 높이)
	DoorHalfWidth = 6,           -- 출입문 반폭 (문 폭 12스터드)
	DoorHeight = 10,             -- 출입문 높이 (기존 6)
	RaidApron = 4,               -- 기지 담장 바깥 이 거리까지 '기지 침입 구역' (문 앞에서 공격 가능)
	OwnerDoorOpenRange = 10,     -- 주인이 문 앞 이 거리 안에 오면 출입문 자동 열림
	TerminalPromptRange = 16,    -- 주인이 단말기 이 거리 안에 있으면 E 프롬프트 켜짐
	VaultRadius = 10,            -- 금고 앞 이 거리 안에서 홀드 시작
	RaidHoldTime = 2.5,          -- 금고 털기 E 홀드 시간(초)
	RaidStealRate = 0.25,        -- 금고 예치금 중 가져가는 비율 (25%)
	RaidYieldRate = 0.5,         -- 금고 이자 중 가져가는 비율 (50%)
	RaidMinCoins = 30,           -- 금고가 비어 있어도 보장되는 최소 코인
	RaidGemBase = 1,             -- 기본 보석 보상
	RaidGemPerCoin = 250,        -- 턴 코인 ÷ 250 = 보석 추가
	RaidGemMax = 6,
	RaidCooldown = 45,           -- 한 번 턴 뒤 보호막(재약탈 금지) 시간(초)
	RaidBounty = 120,            -- 금고를 털면 오르는 현상금 기본값
	ShieldStealReduce = 0.05,    -- 강화 금고 방어막이 있으면 약탈 비율 -5%p
	InterestInterval = 60,       -- 금고에 이자가 붙는 주기(초)
	VaultRegenPerSec = 8,        -- 침입자가 없을 때 금고 체력 자연 회복(초당)
	VaultBreakStealBonus = 0.10, -- 금고 체력이 0이 된 상태에서 털면 약탈 비율 +10%p
	TurretRespawnTime = 25,      -- 자동 포탑이 부서진 뒤 자동 복구까지(초)
	DoorRebuildTime = 15,        -- 출입문이 부서진 뒤 자동 복구까지(초)
	GuardRespawnTime = 20,       -- 경비 로봇이 부서진 뒤 재출격까지(초)
	LaserRecharge = 1.2,         -- 레이저 함정 재충전(초)
	BeaconHeight = 40,           -- [v8] 하늘로 솟는 청록/금색 비컨 빛 기둥 높이
	SkySignHeight = 44,          -- [v8] 기지 하늘 위 닉네임 표지판 높이 (바닥에서 36~45스터드 상공)
	TeleportCooldown = 2,        -- [v8] 내 기지로 이동 버튼 재사용 대기(초)
}

-- [v8] 기지 슬롯 6곳 + [v11] 양옆으로 3개씩 더 = 총 12곳!
--   안쪽 열 x = ±190 (Slot 1~6 · 기존 위치 그대로) · 바깥 열 x = ±275 (Slot 7~12 · 양옆에 3개씩 추가)
--   z = -10 / 90 / 190 (행 간격 100스터드) · 열 간격 85스터드 (64×64 기지 사이 21스터드 통로)
DZ.BaseSlotPositions = {
	{ x = -190, z = -10 },
	{ x = -190, z = 90 },
	{ x = -190, z = 190 },
	{ x = 190,  z = -10 },
	{ x = 190,  z = 90 },
	{ x = 190,  z = 190 },
	{ x = -275, z = -10 },
	{ x = -275, z = 90 },
	{ x = -275, z = 190 },
	{ x = 275,  z = -10 },
	{ x = 275,  z = 90 },
	{ x = 275,  z = 190 },
}

-- 기지 레벨 1~3 (금고 체력 · 보유 한도 · 이자율 · 출입문 체력 · 업그레이드 가격)
DZ.BaseLevels = {
	[1] = {
		Name_ko = "나무·철 기지", Name_en = "Wood & Iron Base",
		VaultMaxHP = 200, VaultCap = 1000, InterestRate = 0.01, StealBonus = 0.0, DoorMaxHP = 90,
		UpgradeCoin = 1500, UpgradeGem = 30,
		WallColor = Color3.fromRGB(48, 54, 64), WallMaterial = Enum.Material.SmoothPlastic,
		Accent = Color3.fromRGB(36, 176, 164), VaultColor = Color3.fromRGB(64, 72, 84),
	},
	[2] = {
		Name_ko = "강화 콘크리트 기지", Name_en = "Reinforced Concrete Base",
		VaultMaxHP = 450, VaultCap = 2500, InterestRate = 0.02, StealBonus = 0.05, DoorMaxHP = 200,
		UpgradeCoin = 4000, UpgradeGem = 80,
		WallColor = Color3.fromRGB(52, 58, 70), WallMaterial = Enum.Material.SmoothPlastic,
		Accent = Color3.fromRGB(36, 176, 164), VaultColor = Color3.fromRGB(78, 86, 98),
	},
	[3] = {
		Name_ko = "사이버 요새", Name_en = "Cyber Fortress",
		VaultMaxHP = 800, VaultCap = 6000, InterestRate = 0.03, StealBonus = 0.10, DoorMaxHP = 360,
		UpgradeCoin = 10000, UpgradeGem = 180,
		WallColor = Color3.fromRGB(42, 48, 58), WallMaterial = Enum.Material.SmoothPlastic,
		Accent = Color3.fromRGB(64, 200, 184), VaultColor = Color3.fromRGB(58, 66, 78),
	},
}
DZ.BaseMaxLevel = 3

DZ.BaseDefenseOrder = { "turret", "laser", "guard", "shield" }
DZ.BaseDefenses = {
	turret = {
		Icon = "🔫", Max = 2, Currency = "coin", Prices = { 600, 1200 },
		Name_ko = "자동 포탑", Name_en = "Auto Turret",
		Desc_ko = "기지 안 침입자를 자동 사격 (레이저 궤적 · 9뎀 · 0.7초 간격 · 사거리 48)",
		Desc_en = "Auto-fires at intruders inside the base (laser tracer · 9 dmg · 0.7s · range 48)",
		HP = 90, Range = 48, Damage = 9, Cooldown = 0.7,
	},
	laser = {
		Icon = "⚡", Max = 2, Currency = "coin", Prices = { 450, 800 },
		Name_ko = "레이저 함정", Name_en = "Laser Trap",
		Desc_ko = "입구 레이저 빔 → 침입자 감전 14뎀 + 2초 둔화 (주인은 통과)",
		Desc_en = "Entrance laser beam → shocks intruders for 14 dmg + 2s slow (owner immune)",
		Damage = 14, SlowFactor = 0.5, SlowTime = 2.0, BeamRange = 3.0,
	},
	guard = {
		Icon = "🤖", Max = 1, Currency = "gem", Prices = { 15 },
		Name_ko = "경비 로봇", Name_en = "Base Guard",
		Desc_ko = "기지 안을 순찰하다 침입자를 추격·공격 (8뎀 · 체력 120)",
		Desc_en = "Patrols the base and chases intruders (8 dmg · 120 HP)",
		HP = 120, Damage = 8, Cooldown = 1.0, Range = 7.0, MoveSpeed = 10, AggroRange = 30,
	},
	shield = {
		Icon = "🛡️", Max = 1, Currency = "gem", Prices = { 18 },
		Name_ko = "강화 금고 방어막", Name_en = "Reinforced Vault Shield",
		Desc_ko = "출입문 체력 2.5배 + 금고 둘레 에너지 보호막 + 약탈 비율 -5%p",
		Desc_en = "Door HP ×2.5 + energy shield around the vault + steal rate -5%p",
		DoorMult = 2.5,
	},
}

-- ══════════════════════════════════════════════════════════════════════
-- 🔨 [v11] 플레이어 직접 건축(마우스/터치 그리드 배치) — 블록·포탑·레이저 정의
--   · 내 기지(64×64) 안에서 H 키(또는 HUD 🔨 건축 버튼) → 팔레트에서 고르고
--     원하는 위치에 클릭해 직접 배치 · R 회전 · ❌ 철거(50% 환급)
--   · 4스터드 그리드 스냅 · 서버 검증(내 기지 범위 · 코인 · 최대 개수 · 겹침 · 금고실/문 금지 구역)
--   · DataStore save_<UserId>.CustomBlocks 에 저장 → 다시 들어와도 그대로 복원!
-- ══════════════════════════════════════════════════════════════════════
DZ.BuildOrder = { "wall", "window", "ramp", "floor", "turret", "laser" }
DZ.BuildGrid = 4             -- 4스터드 그리드 스냅
DZ.BuildLevelHeight = 10     -- 2층 바닥 높이 (지상 topY + 10)
DZ.BuildMaxBlocks = 40       -- 일반 블록(벽·창문·경사로·바닥) 최대 40개
DZ.BuildMaxTurrets = 3       -- 직접 배치 자동 포탑 최대 3대
DZ.BuildMaxLasers = 3        -- 직접 배치 레이저 함정 최대 3개
DZ.BuildRefundRate = 0.5     -- 철거 시 50% 코인 환급
DZ.BuildDefs = {
	wall = {
		Key = "wall", Icon = "🧱", Cost = 100, Kind = "block",
		Name_ko = "방어 벽", Name_en = "Defense Wall",
		Desc_ko = "8×10×2 강철 벽 (체력 150)", Desc_en = "8×10×2 steel wall (150 HP)",
	},
	window = {
		Key = "window", Icon = "🪟", Cost = 140, Kind = "block",
		Name_ko = "강화 창문벽", Name_en = "Reinforced Window Wall",
		Desc_ko = "8×10×2 창문 벽 — 반투명 유리창 포함", Desc_en = "8×10×2 window wall — translucent glass pane",
	},
	ramp = {
		Key = "ramp", Icon = "🪜", Cost = 120, Kind = "block",
		Name_ko = "경사로 / 계단", Name_en = "Ramp / Stairs",
		Desc_ko = "8×14 경사로 — 2층 바닥으로 올라가기", Desc_en = "8×14 ramp — walk up to the 2nd floor",
	},
	floor = {
		Key = "floor", Icon = "🟩", Cost = 80, Kind = "block",
		Name_ko = "바닥 / 옥상 타일", Name_en = "Floor / Roof Tile",
		Desc_ko = "8×1×8 타일 — 2층 바닥·옥상 짓기", Desc_en = "8×1×8 tile — build a 2nd floor or roof",
	},
	turret = {
		Key = "turret", Icon = "🔫", Cost = 600, Kind = "turret",
		Name_ko = "자동 포탑 (직접 배치)", Name_en = "Custom Auto Turret",
		Desc_ko = "600 코인 · 최대 3대 · 원하는 자리에 직접 배치 (사거리 48 · 9뎀)", Desc_en = "600 coins · max 3 · place anywhere (range 48 · 9 dmg)",
	},
	laser = {
		Key = "laser", Icon = "⚡", Cost = 450, Kind = "laser",
		Name_ko = "레이저 함정 (직접 배치)", Name_en = "Custom Laser Trap",
		Desc_ko = "450 코인 · 최대 3개 · 원하는 자리에 직접 배치 (14뎀 + 2초 둔화)", Desc_en = "450 coins · max 3 · place anywhere (14 dmg + 2s slow)",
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
	{ Key = "loot",   BaseTarget = 5,   BaseReward = 150, RewardStep = 50,  GemReward = 1 },  -- 전리품 5개 줍기
	{ Key = "settle", BaseTarget = 300, BaseReward = 250, RewardStep = 100, GemReward = 1 },  -- 안전구역에 300 코인 정산
	{ Key = "event",  BaseTarget = 1,   BaseReward = 500, RewardStep = 150, GemReward = 2 },  -- 보급 상자 열기 / 보스 처치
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
	settleDoubleBoost = { ko = "정산 완료! 전리품 %d개 → +%s 코인 (💰 코인 2배 부스트 적용!)", en = "Settled! %d items → +%s coins (💰 2x Coin Boost applied!)" },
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
	missionComplete   = { ko = "🎯 미션 완료! %s → +%s 코인 · +%d💎", en = "🎯 Mission complete! %s → +%s coins · +%d💎" },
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
	-- 💎🔫🚨 [1차] 보석 · 무기 · 무료 상자 · 수배/현상금
	freeChestClaimed  = { ko = "🎁 무료 보급 상자! +%s 코인 · +%d💎 (3분 뒤에 또 받을 수 있어요)", en = "🎁 Free supply chest! +%s coins · +%d💎 (ready again in 3 min)" },
	missionGems       = { ko = "💎 미션 보석 +%d (현재 %s💎)", en = "💎 Mission gems +%d (now %s💎)" },
	bossGems          = { ko = "💎 보스 처치 보너스 +%d (현재 %s💎)", en = "💎 Boss kill bonus +%d gems (now %s💎)" },
	supplyGems        = { ko = "💎 보급 상자 보너스 +%d (현재 %s💎)", en = "💎 Supply drop bonus +%d gems (now %s💎)" },
	weaponBought      = { ko = "🔫 %s 구매 완료! 바로 장착했어요. (위험구역에서 사용!)", en = "🔫 %s purchased! Equipped — use it in the Danger Zone!" },
	weaponNotEnough   = { ko = "코인이 부족해요! %s → %s 코인 필요 (보유 %s)", en = "Not enough coins! %s → %s coins needed (you have %s)" },
	gemNotEnough      = { ko = "💎 보석이 부족해요! %s → %d💎 필요 (보유 %d💎)", en = "Not enough gems! %s → %d💎 needed (you have %d💎)" },
	weaponEquipped    = { ko = "🔫 %s 장착!", en = "🔫 Equipped %s!" },
	weaponEquipSame   = { ko = "이미 장착 중인 무기예요!", en = "That weapon is already equipped!" },
	weaponSafeOnly    = { ko = "안전구역에서만 무기를 사고 장착할 수 있어요!", en = "Buy and equip weapons in the Safe Zone only!" },
	skinBought        = { ko = "🎨 %s 구매 & 적용 완료! (-%d💎)", en = "🎨 %s purchased & applied! (-%d💎)" },
	skinApplied       = { ko = "🎨 %s 적용!", en = "🎨 %s applied!" },
	boostBought       = { ko = "%s 사용 시작! (-%d💎)", en = "%s activated! (-%d💎)" },
	gemProductMissing = { ko = "보석 충전 상품 ID를 넣으면 로벅스 결제가 열려요! (서버 스크립트 맨 위 GEM_PRODUCT_IDS)", en = "Gem top-up product ID not set yet — Robux purchase opens once you add the ID! (GEM_PRODUCT_IDS at the top of the server script)" },
	gemProductBought  = { ko = "💎 보석 %d개 충전 완료! (현재 %s💎)", en = "💎 %d gems added! (now %s💎)" },
	gemProductPromptFail = { ko = "결제 창을 열지 못했어요. 잠시 후 다시 시도해 주세요.", en = "Couldn't open the purchase prompt. Please try again." },
	wantedUp          = { ko = "🚨 수배 ★%d · 현상금 %s 코인!", en = "🚨 WANTED ★%d · Bounty %s coins!" },
	wantedBroadcast   = { ko = "🚨 %s 님이 수배 ★%d 이(가) 되었어요! 위험구역에서 잡으면 현상금을 받아요!", en = "🚨 %s is now WANTED ★%d! Hunt them in the Danger Zone for the bounty!" },
	wantedDown        = { ko = "🕊 수배 ★%d (조용히 지내니 열기가 식고 있어요)", en = "🕊 Wanted ★%d (your heat is cooling down)" },
	wantedCleared     = { ko = "🕊 수배가 풀렸어요! 현상금도 사라졌어요.", en = "🕊 Your wanted status is cleared — and the bounty is gone." },
	bountyClaimed     = { ko = "🚨 현상금 사냥 성공! %s 처치 → +%s 코인 · +%d💎", en = "🚨 Bounty claimed! Defeated %s → +%s coins · +%d💎" },
	bountyClaimedAll  = { ko = "🚨 %s 님이 수배자 %s 님을 잡고 현상금 %s 코인을 받았어요!", en = "🚨 %s caught wanted %s and claimed %s coins!" },
	bountyFled        = { ko = "🕊 %s 님의 수배가 풀렸어요 (현상금 소멸)", en = "🕊 %s's wanted status cleared (bounty gone)" },
	freeChestCooldown = { ko = "🎁 무료 보급 상자는 아직 준비 중이에요 — %s 뒤에 다시 받을 수 있어요!", en = "🎁 The free supply chest is recharging — ready again in %s!" },
	freeChestTooFar   = { ko = "🎁 무료 보급 상자 가까이에서 상호작용(E)해 주세요!", en = "🎁 Get closer to the free supply chest and interact (E)!" },
	-- 🏰 [2차] 개인 약탈 기지 · 금고 · 방어
	baseAssigned      = { ko = "🏰 개인 기지 #%d 이(가) 배정됐어요! 기지 안 단말기에서 E 를 눌러 업그레이드·금고를 관리하세요.", en = "🏰 Personal Base #%d assigned! Press E at the terminal inside your base to upgrade and manage your vault." },
	baseFull          = { ko = "🏰 지금은 빈 기지 슬롯이 없어요 — 다른 플레이어가 나가면 자동으로 배정돼요.", en = "🏰 No free base slot right now — you'll get one automatically when a player leaves." },
	baseTerminalDeny  = { ko = "🏰 내 기지 안의 단말기에서만 관리할 수 있어요!", en = "🏰 Manage your base at the terminal inside your own base!" },
	zoneBaseOwn       = { ko = "🏰 내 기지에 들어왔어요. (단말기 E → 기지 관리 · 침입자는 포탑·레이저가 막아요)", en = "🏰 Entered your base. (Terminal E → Manage Base · turrets & lasers stop intruders)" },
	zoneBaseRaid      = { ko = "⚠ %s 님의 기지에 침입했어요! 포탑·레이저를 피해 금고 앞에서 E 홀드(2.5초)!", en = "⚠ Invading %s's base! Dodge turrets & lasers, then hold E (2.5s) at the vault!" },
	baseIntruderWarn  = { ko = "🚨 기지 경고! %s 님이 내 기지에 침입했어요!", en = "🚨 Base alarm! %s broke into your base!" },
	baseDoorWarn      = { ko = "🚨 출입문이 침입자에게 부서졌어요! (%d초 뒤 자동 복구)", en = "🚨 An intruder smashed your entrance door! (auto-repairs in %ds)" },
	baseTurretDead    = { ko = "🔫 자동 포탑이 부서졌어요! (%d초 뒤 자동 복구)", en = "🔫 Your auto turret was destroyed! (rebuilds in %ds)" },
	baseGuardDead     = { ko = "🤖 경비 로봇이 부서졌어요! (%d초 뒤 재출격)", en = "🤖 Your base guard was destroyed! (respawns in %ds)" },
	baseDoorRepaired  = { ko = "🔒 기지 출입문이 다시 잠겼어요.", en = "🔒 Your base door is locked again." },
	baseTurretBack    = { ko = "🔫 자동 포탑이 다시 가동돼요!", en = "🔫 Your auto turret is back online!" },
	baseGuardBack     = { ko = "🤖 경비 로봇이 다시 나섰어요!", en = "🤖 Your base guard is back on patrol!" },
	baseVaultBroken   = { ko = "🏦 기지 금고가 손상됐어요! 이 상태에서 털리면 약탈 비율이 +10%p 올라가요!", en = "🏦 Your vault was damaged! Steal rate rises +10%p while it's broken!" },
	baseUpgraded      = { ko = "🏰 기지 업그레이드! Lv%d %s (금고 한도 %s · 금고 체력 %d · 이자 %d%%)", en = "🏰 Base upgraded! Lv%d %s (vault cap %s · vault HP %d · interest %d%%)" },
	baseMaxLevel      = { ko = "🏰 기지는 이미 최고 레벨(사이버 요새)이에요!", en = "🏰 Your base is already at max level (Cyber Fortress)!" },
	baseUpgradeCoins  = { ko = "코인이 부족해요! 기지 업그레이드 → %s 코인 필요 (보유 %s)", en = "Not enough coins! Base upgrade needs %s coins (you have %s)" },
	baseUpgradeGems   = { ko = "💎 보석이 부족해요! 기지 업그레이드 → %d💎 필요 (보유 %d💎)", en = "Not enough gems! Base upgrade needs %d💎 (you have %d💎)" },
	baseDefenseMax    = { ko = "%s 은(는) 이미 최대(%d)까지 설치했어요!", en = "%s is already at max (%d)!" },
	baseDefenseCoins  = { ko = "코인이 부족해요! %s → %s 코인 필요 (보유 %s)", en = "Not enough coins! %s → %s coins needed (you have %s)" },
	baseDefenseGems   = { ko = "💎 보석이 부족해요! %s → %d💎 필요 (보유 %d💎)", en = "Not enough gems! %s → %d💎 needed (you have %d💎)" },
	baseDefenseBought = { ko = "🏰 %s 설치 완료! (%s)", en = "🏰 %s installed! (%s)" },
	vaultDeposit      = { ko = "🏦 금고에 %s 코인 예치! (금고 %s / %s)", en = "🏦 Deposited %s coins into the vault! (vault %s / %s)" },
	vaultDepositFull  = { ko = "🏦 금고가 가득 찼어요! (한도 %s 코인 — 기지를 업그레이드하면 늘어나요)", en = "🏦 The vault is full! (cap %s coins — upgrade your base to raise it)" },
	vaultDepositNoCash= { ko = "🪙 예치할 코인이 없어요!", en = "🪙 You have no coins to deposit!" },
	vaultWithdraw     = { ko = "🏦 금고에서 %s 코인 출금! (예치금 %s + 이자 %s)", en = "🏦 Withdrew %s coins! (deposit %s + interest %s)" },
	vaultEmpty        = { ko = "🏦 금고가 비어 있어요!", en = "🏦 The vault is empty!" },
	vaultInterest     = { ko = "🏦 금고 이자 +%s 코인 (금고 %s 코인)", en = "🏦 Vault interest +%s coins (vault %s)" },
	raidVaultOwner    = { ko = "🏦 내 금고는 기지 관리 단말기(E)에서 관리해요.", en = "🏦 Manage your own vault at the base terminal (E)." },
	raidVaultTooFar   = { ko = "🏦 금고 가까이에서 E 를 2.5초 동안 눌러 주세요!", en = "🏦 Stay next to the vault and hold E for 2.5 seconds!" },
	raidVaultHold     = { ko = "🏦 금고를 부수는 중... E 를 2.5초 동안 누르고 있어야 해요!", en = "🏦 Cracking the vault... hold E for 2.5 seconds!" },
	raidVaultShield   = { ko = "🛡️ 이 기지는 보호막이 켜져 있어요 — %s 뒤에 다시 노릴 수 있어요!", en = "🛡️ This base is shielded — try again in %s!" },
	raidVaultEmptySlot= { ko = "🏰 빈 기지 슬롯이에요 — 털 금고가 없어요.", en = "🏰 This base slot is empty — nothing to raid." },
	raidSuccess       = { ko = "🏦 금고 털기 성공! %s 님의 금고에서 %s 코인 털음 → +%s 코인 · +%d💎 (보호막 %d초)", en = "🏦 Vault raid success! %s's vault → stole %s coins → +%s coins · +%d💎 (shield %ds)" },
	raidVictim        = { ko = "🚨 기지 경고! %s 님이 내 기지 금고에서 %s 코인을 털어갔어요! (보호막 %d초)", en = "🚨 Base alarm! %s stole %s coins from your vault! (shield %ds)" },
	raidBroadcast     = { ko = "🚨 %s 님이 %s 님의 기지를 털었어요! 금고에서 %s 코인을 가져갔어요!", en = "🚨 %s raided %s's base and stole %s coins!" },
	raidBonusCoins    = { ko = "🏦 금고가 비어 있었지만 최소 보상 +%s 코인 · +%d💎 (보호막 %d초)", en = "🏦 The vault was empty, but you still got the minimum +%s coins · +%d💎 (shield %ds)" },
	baseLocked        = { ko = "🏰 내 기지 안에서만 관리할 수 있어요!", en = "🏰 You can only manage your base inside your own base!" },
	-- 🌀 [v8] 붉은 포털 · 기지 이동 · 뽑기
	portalDangerEnter = { ko = "🌀 위험구역 포털! 위험구역 입구로 워프했어요 — PvP ON!", en = "🌀 Danger Portal! Warped to the Danger Zone entrance — PvP ON!" },
	baseTeleported     = { ko = "🏰 내 기지로 이동! (단말기 E → 기지 관리)", en = "🏰 Teleported to your base! (Terminal E → Manage Base)" },
	baseTeleportSafeOnly = { ko = "🏰 내 기지로 이동은 안전구역(광장)에서만 할 수 있어요!", en = "🏰 You can only teleport to your base from the Safe Zone!" },
	baseTeleportCooldown = { ko = "🏰 기지 이동 버튼이 아직 충전 중이에요 — 잠시만 기다려 주세요!", en = "🏰 Base teleport is recharging — try again in a moment!" },
	baseTeleportNoSlot = { ko = "🏰 아직 배정된 기지가 없어 이동할 수 없어요!", en = "🏰 You don't have a base assigned yet!" },
	gachaNotEnoughCoin = { ko = "🪙 코인이 부족해요! 뽑기 → %s 코인 필요 (보유 %s)", en = "Not enough coins! Gacha → %s coins needed (you have %s)" },
	gachaNotEnoughGem  = { ko = "💎 보석이 부족해요! 뽑기 → %d💎 필요 (보유 %d💎)", en = "Not enough gems! Gacha → %d💎 needed (you have %d💎)" },
	gachaResult        = { ko = "🎰 %s! [%s] %s", en = "🎰 %s! [%s] %s" },
	-- 🔨 [v11] 플레이어 직접 건축(마우스/터치 배치 · 회전 · 철거)
	buildLocked        = { ko = "🔨 내 기지 안에서만 건축할 수 있어요!", en = "🔨 You can only build inside your own base!" },
	buildPlaced        = { ko = "🔨 %s 설치 완료! (-%s 코인 · %d/%d)", en = "🔨 %s placed! (-%s coins · %d/%d)" },
	buildRemoved       = { ko = "❌ 철거 완료! +%s 코인 환급 (50%%)", en = "❌ Removed! +%s coins refunded (50%%)" },
	buildNothing       = { ko = "❌ 철거할 블록이 없어요 — 내가 지은 블록을 클릭해 주세요.", en = "❌ No block to remove — click a block you built." },
	buildNoCoins       = { ko = "🪙 코인이 부족해요! %s → %s 코인 필요 (보유 %s)", en = "Not enough coins! %s → %s coins needed (you have %s)" },
	buildMaxBlocks     = { ko = "🧱 일반 블록은 최대 %d개까지 지을 수 있어요!", en = "🧱 You can place up to %d blocks!" },
	buildMaxTurrets    = { ko = "🔫 직접 배치 포탑은 최대 %d대까지예요!", en = "🔫 You can place up to %d custom turrets!" },
	buildMaxLasers     = { ko = "⚡ 직접 배치 레이저는 최대 %d개까지예요!", en = "⚡ You can place up to %d custom lasers!" },
	buildOutOfBounds   = { ko = "🚧 내 기지 밖에는 지을 수 없어요!", en = "🚧 You can't build outside your base!" },
	buildOverlap       = { ko = "🚧 다른 블록과 겹쳐요! 빈 칸을 골라 주세요.", en = "🚧 That spot overlaps another block! Pick an empty cell." },
	buildBlockedZone   = { ko = "🚧 금고실 · 문 · 단말기 · 감시탑 자리에는 지을 수 없어요!", en = "🚧 Can't build on the vault room, door, terminal or watchtower!" },
	buildFloorLevel    = { ko = "🟩 바닥 타일은 2층(위쪽 레벨)에만 설치할 수 있어요 — 경사로·벽 위를 클릭해 주세요!", en = "🟩 Floor tiles can only be placed on the 2nd level — click on top of a ramp or wall!" },
	buildSaved         = { ko = "💾 내가 지은 블록 %d개를 불러왔어요!", en = "💾 Restored %d of your custom blocks!" },
}


-- ══════════════════════════════════════════════════════════════════════
-- 🌐 언어 판정 도우미 — ko 로 시작하면 한국어, 그 외는 English
-- ══════════════════════════════════════════════════════════════════════
local function getLocale(player)
	-- 🌐 [v11] 수동 한/영 전환(DZ_Lang) · 저장된 언어 설정이 있으면 LocaleId 보다 우선!
	if player and S.LangPref and S.LangPref[player] then
		return S.LangPref[player]
	end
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
local WeaponRemote = getOrCreateRemote("DZ_Weapon")   -- [1차] 클라이언트 → 서버 (총 발사 / 수류탄 투척 요청)
local FxRemote     = getOrCreateRemote("DZ_Fx")       -- [1차] 서버 → 전체 (총알 궤적 / 수류탄 폭발 이펙트)
local UiRemote     = getOrCreateRemote("DZ_Ui")       -- [1차 수정] 서버 → 클라이언트 (E 키/터치 프롬프트로 상점·거래소 열기)
local BaseRemote   = getOrCreateRemote("DZ_Base")     -- [2차] 클라이언트 → 서버 (기지 업그레이드 · 금고 예치/출금 · 방어 시설 구매)
local BuildRemote  = getOrCreateRemote("DZ_Build")    -- 🔨 [v11] 클라이언트 → 서버 (직접 건축: place / remove)
local LangRemote   = getOrCreateRemote("DZ_Lang")     -- 🌐 [v11] 클라이언트 → 서버 (수동 한/영 전환 "ko"/"en")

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
S.Gems = {}             -- [player] = 💎 보석 숫자 (1차)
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
local RankingBoard = nil    -- 안전기지 3D 랭킹판 (부자 순위) Part
S.BountyBoard = nil     -- [1차] 3D 수배·현상금 랭킹판 Part
S.ExchangeBoard = nil   -- [1차] 중앙 거래소 시세판 (SurfaceGui) Part
local HealPad = nil         -- 안전기지 힐링 패드 Part
local SupplyPlatform = nil  -- 위험구역 중앙 보급 플랫폼 Part
S.ShopBoothPart = nil   -- 🪙 코인·무기 상점 카운터 Part
S.GemShopBoothPart = nil -- 💎 보석 상점 카운터 Part
S.ExchangeDeskPart = nil -- 🏛️ 중앙 거래소 카운터 Part (E 키/터치 ProximityPrompt → 거래소 창)
S.GachaBoothPart = nil  -- 🎰 행운 뽑기 부스 Part
S.FreeChestPart = nil   -- 🎁 광장 무료 보급 상자 Part

-- [1차] 무기 · 보석 상점 · 수배/현상금 상태
S.OwnedWeapons = {}     -- [player] = { pistol = true, ... }
S.EquippedWeapon = {}   -- [player] = "sword" | "pistol" | ...
S.OwnedSkins = {}       -- [player] = { aurora = true, ... }
S.ActiveSkin = {}       -- [player] = "aurora" | nil
S.CoinBoostUntil = {}   -- [player] = os.clock() 까지 코인 2배 부스트
S.SpeedBoostUntil = {}  -- [player] = os.clock() 까지 이동속도 +4 부스트
S.Heat = {}             -- [player] = 수배 열기 (0 ~ WANTED_MAX_LEVEL)
S.Bounty = {}           -- [player] = 현상금 (코인)
S.Kills = {}            -- [player] = 플레이어 처치 수
S.BountyKills = {}      -- [player] = 수배자(현상금) 처치 수
S.LastCrime = {}        -- [player] = 마지막 범죄 시각 (수배 자연 감소용)
S.LastAttacker = {}     -- [player] = { Player = attacker, At = os.clock() }  마지막으로 나를 친 사람
S.LastShot = {}         -- [player] = 마지막 총 발사 시각
S.LastThrow = {}        -- [player] = 마지막 수류탄 투척 시각
S.FreeChestNextAt = {}  -- [player] = 다음 무료 보상 수령 가능 시각
S.ActiveGrenades = {}   -- [1차] 날아가는 수류탄 목록

-- 🏰 [2차] 개인 약탈 기지 · 금고 · 방어 상태
S.BaseSlot = {}         -- [player] = 배정된 기지 슬롯 번호 (1~12 · 0 = 없음)
S.BaseLevel = {}        -- [player] = 기지 레벨 (1~3)
S.Vault = {}            -- [player] = 금고에 예치한 코인
S.VaultYield = {}       -- [player] = 금고에 쌓인 이자 (출금 대기)
S.BaseDefenses = {}     -- [player] = { turret = 0~2, laser = 0~2, guard = 0~1, shield = 0~1 }
S.BaseRaidCooldown = {} -- [player] = 금고 보호막이 풀리는 시각 (os.clock)
S.BaseRaided = {}       -- [player] = 내 기지를 털린 횟수
S.BasesRaidedBy = {}    -- [player] = 내가 털어 성공한 기지 수
S.VaultHoldStart = {}   -- [player] = 금고 앞에서 E 홀드를 시작한 시각 (서버 검증용)
S.IntruderInBase = {}   -- [player] = 지금 침입 중인 기지 슬롯 번호
S.LaserSlowUntil = {}   -- [player] = 레이저 둔화가 풀리는 시각
S.VaultInterestAt = {}  -- [player] = 다음 금고 이자가 붙는 시각
S.BaseTeleportAt = {}   -- [v8] [player] = 내 기지로 이동 버튼을 마지막으로 쓴 시각
S.PortalCooldown = {}   -- [v8] [player] = 붉은 포털로 워프한 뒤 쿨다운이 끝나는 시각 (1.5초)
S.GachaCount = {}       -- [v8] [player] = 뽑기 횟수 기록
S.CustomBlocks = {}     -- 🔨 [v11] [player] = { { Id, Type, GX, GZ, Level, Rot, Cost }, ... } 내가 직접 지은 블록 목록
S.LangPref = {}         -- 🌐 [v11] [player] = "ko" | "en" 수동 언어 전환(없으면 LocaleId 자동)
DZ.BaseSlots = {}      -- [slotIndex] = { Index, X, Z, TopY, DirX, Owner, Folder, Door, Vault, TurretModels, ... }

local function setupLeaderstats(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local cashValue = Instance.new("IntValue")
	cashValue.Name = "Cash"
	cashValue.Value = 0
	cashValue.Parent = leaderstats

	local gemValue = Instance.new("IntValue")
	gemValue.Name = "Gems"
	gemValue.Value = 0
	gemValue.Parent = leaderstats

	local rankValue = Instance.new("StringValue")
	rankValue.Name = "Rank"
	rankValue.Value = ""
	rankValue.Parent = leaderstats

	local wantedValue = Instance.new("StringValue")
	wantedValue.Name = "Wanted"
	wantedValue.Value = ""
	wantedValue.Parent = leaderstats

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

-- 💎 보석을 HUD용 Attribute + leaderstats(Gems) 에 동시에 반영 (1차)
local function pushGems(player)
	local amount = S.Gems[player] or 0
	player:SetAttribute("Gems", amount)
	local leaderstats = player:FindFirstChild("leaderstats")
	local gemValue = leaderstats and leaderstats:FindFirstChild("Gems")
	if gemValue then
		gemValue.Value = amount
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
	local speed = UPGRADES.speed.Effects[level]
	if (S.SpeedBoostUntil[player] or 0) > os.clock() then
		speed = speed + 4   -- 👟 신속 부스트 (보석 상점 · 10분)
	end
	return speed
end

-- 🚨 [1차] 수배 단계 (0 = 청정, 1~5 = ★) — Heat 가 곧 별 개수
function DZ.getWantedLevel(player)
	return math.clamp(math.floor(S.Heat[player] or 0), 0, DZ.Wanted.MaxLevel)
end

-- 수배 상태를 HUD·머리 위 칭호·랭킹판이 읽는 Attribute 로 올림
function DZ.pushWanted(player)
	local level = DZ.getWantedLevel(player)
	player:SetAttribute("WantedLevel", level)
	player:SetAttribute("Bounty", S.Bounty[player] or 0)
	player:SetAttribute("Kills", S.Kills[player] or 0)
	player:SetAttribute("BountyKills", S.BountyKills[player] or 0)
	local leaderstats = player:FindFirstChild("leaderstats")
	local wantedValue = leaderstats and leaderstats:FindFirstChild("Wanted")
	if wantedValue then
		wantedValue.Value = level > 0 and string.rep("★", level) or ""
	end
end

-- 💎 보석 지급 (+ Attribute / leaderstats 갱신만; 안내 메시지는 부르는 쪽에서)
function DZ.addGems(player, amount)
	if amount <= 0 then return end
	S.Gems[player] = (S.Gems[player] or 0) + amount
	pushGems(player)
end

-- 💎 보석 차감 (부족하면 false)
function DZ.spendGems(player, amount)
	if (S.Gems[player] or 0) < amount then return false end
	S.Gems[player] = (S.Gems[player] or 0) - amount
	pushGems(player)
	return true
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

-- 보유 코인 + 업그레이드 레벨 + 누적 정산을 한 번에 저장 (2·3단계 + 1차: 보석·무기·스킨·부스트·수배)
-- 💾 [v11] DataStore 저장용 데이터 조립 (보유 코인 + 업그레이드 + 보석·무기·스킨·부스트·수배 + 기지 + 직접 지은 블록 CustomBlocks)
DZ.buildPlayerSaveData = function(player)
	local levels = UpgradeLevels[player] or defaultUpgradeLevels()
	local owned = S.OwnedWeapons[player] or {}
	local weapons = {}
	for _, key in ipairs(DZ.WeaponOrder) do
		weapons[key] = owned[key] == true
	end
	local skins = S.OwnedSkins[player] or {}
	local customBlocks = {}
	for _, entry in ipairs(S.CustomBlocks[player] or {}) do
		table.insert(customBlocks, {
			Type = entry.Type,
			GX = entry.GX,
			GZ = entry.GZ,
			Level = entry.Level,
			Rot = entry.Rot,
		})
	end
	return {
		Cash = Cash[player] or 0,
		TotalEarned = TotalEarned[player] or 0,
		Upgrades = {
			bag = levels.bag or 1,
			sword = levels.sword or 1,
			speed = levels.speed or 1,
			health = levels.health or 1,
		},
		Gems = S.Gems[player] or 0,
		Weapons = weapons,
		Equipped = S.EquippedWeapon[player] or DZ.DefaultWeapon,
		Skins = { aurora = skins.aurora == true, shadow = skins.shadow == true },
		ActiveSkin = S.ActiveSkin[player],
		CoinBoostRemain = math.max(0, math.floor((S.CoinBoostUntil[player] or 0) - os.clock())),
		SpeedBoostRemain = math.max(0, math.floor((S.SpeedBoostUntil[player] or 0) - os.clock())),
		Heat = S.Heat[player] or 0,
		Bounty = S.Bounty[player] or 0,
		Kills = S.Kills[player] or 0,
		BountyKills = S.BountyKills[player] or 0,
		Language = S.LangPref[player],   -- 🌐 [v11] 수동 한/영 설정 저장
		-- 🏰 [2차] 기지 레벨 · 금고 · 방어 시설 저장
		Base = {
			Level = S.BaseLevel[player] or 1,
			Vault = S.Vault[player] or 0,
			Yield = S.VaultYield[player] or 0,
			Defense = {
				turret = (S.BaseDefenses[player] and S.BaseDefenses[player].turret) or 0,
				laser = (S.BaseDefenses[player] and S.BaseDefenses[player].laser) or 0,
				guard = (S.BaseDefenses[player] and S.BaseDefenses[player].guard) or 0,
				shield = (S.BaseDefenses[player] and S.BaseDefenses[player].shield) or 0,
			},
			Raided = S.BaseRaided[player] or 0,
			RaidedBy = S.BasesRaidedBy[player] or 0,
		},
		-- 🔨 [v11] 플레이어가 직접 지은 블록 — save_<UserId>.CustomBlocks 에 저장/복원!
		CustomBlocks = customBlocks,
	}
end

-- 💾 [v11] DataStore 저장 디바운스 — 6초 안의 중복 저장 요청은 큐에 묶어 한 번만 SetAsync!
--   ("DataStore request queue fills" 경고 방지 · 퇴장/서버 종료(force)는 즉시 저장)
DZ.SAVE_COOLDOWN = 6
DZ.SaveGate = { LastAt = {}, Pending = {}, Timer = {}, WriteCount = 0 }

DZ.writePlayerDataNow = function(player)
	if not saveStore or not DataLoaded[player] or not DataOk[player] then
		return false
	end
	local data = DZ.buildPlayerSaveData(player)
	DZ.SaveGate.WriteCount = DZ.SaveGate.WriteCount + 1
	local ok, err = pcall(function()
		saveStore:SetAsync("save_" .. tostring(player.UserId), data)
	end)
	if not ok then
		warn("[위험구역] 저장 실패:", err)
		return false
	end
	return true
end

-- 보유 코인 + 업그레이드 레벨 + 누적 정산을 한 번에 저장 (2·3단계 + 1차 + [v11] 디바운스)
local function savePlayerData(player, force)
	if not saveStore or not DataLoaded[player] or not DataOk[player] or not player then
		return
	end
	local gate = DZ.SaveGate
	local cooldown = DZ.SAVE_COOLDOWN
	local now = os.clock()
	local lastAt = gate.LastAt[player] or -999
	if force or (now - lastAt) >= cooldown then
		gate.Pending[player] = nil
		gate.LastAt[player] = now
		DZ.writePlayerDataNow(player)
		return
	end
	-- 쿨다운 중: 여러 번 불려도 타이머는 하나만 — 쿨다운이 끝나는 순간 '마지막 상태'를 한 번만 저장!
	gate.Pending[player] = true
	if not gate.Timer[player] then
		local delay = math.max(0.05, cooldown - (now - lastAt))
		gate.Timer[player] = true
		task.delay(delay, function()
			gate.Timer[player] = nil
			if gate.Pending[player] then
				gate.Pending[player] = nil
				if player.Parent then
					gate.LastAt[player] = os.clock()
					DZ.writePlayerDataNow(player)
				end
			end
		end)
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
	local multiplier = 1
	if playerOwnsPass(player, "cash2x") then
		multiplier = multiplier * 2
	end
	if (S.CoinBoostUntil[player] or 0) > os.clock() then
		multiplier = multiplier * 2   -- 💰 코인 2배 부스트 (보석 상점 · 10분)
	end
	return multiplier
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

-- 🔫 [1차] 지금 장착한 무기 키 (검 또는 보유 무기)
function DZ.getEquippedWeaponKey(player)
	local key = S.EquippedWeapon[player] or DZ.DefaultWeapon
	if key == "sword" or DZ.Weapons[key] then
		return key
	end
	return DZ.DefaultWeapon
end

-- 🔫 [1차] 장착 무기·보유 무기·스킨·부스터 상태를 HUD/상점 UI 가 읽는 Attribute 로 올림
function DZ.pushWeaponAttributes(player)
	local key = DZ.getEquippedWeaponKey(player)
	player:SetAttribute("EquippedWeapon", key)
	if key == "sword" then
		local stats = getSwordStats(player)
		player:SetAttribute("EquippedWeaponKind", "melee")
		player:SetAttribute("EquippedWeaponDamage", stats.Damage)
		player:SetAttribute("EquippedWeaponCooldown", stats.Cooldown)
		player:SetAttribute("EquippedWeaponRange", stats.Range)
	else
		local def = DZ.Weapons[key]
		player:SetAttribute("EquippedWeaponKind", def.Kind)
		player:SetAttribute("EquippedWeaponDamage", def.Damage)
		player:SetAttribute("EquippedWeaponCooldown", def.Cooldown)
		player:SetAttribute("EquippedWeaponRange", def.Range)
	end
	local owned = S.OwnedWeapons[player] or {}
	for _, weaponKey in ipairs(DZ.WeaponOrder) do
		player:SetAttribute("Own_" .. weaponKey, owned[weaponKey] == true)
	end
	local skins = S.OwnedSkins[player] or {}
	for _, skinKey in ipairs(DZ.SkinOrder) do
		player:SetAttribute("Skin_" .. skinKey, skins[skinKey] == true)
	end
	player:SetAttribute("ActiveSkin", S.ActiveSkin[player] or "")
	player:SetAttribute("CoinBoostRemain", math.max(0, math.ceil((S.CoinBoostUntil[player] or 0) - os.clock())))
	player:SetAttribute("SpeedBoostRemain", math.max(0, math.ceil((S.SpeedBoostUntil[player] or 0) - os.clock())))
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
		-- [1차 수정] 광장 크기를 가로·세로 2배(넓이 4배 = 120x120)로 자동 확장 (앞쪽 게이트 경계선은 유지하고 뒤/양옆으로 확장)
		if safeZone.Size.X < 120 or safeZone.Size.Z < 120 then
			local oldZ = safeZone.Size.Z
			local newX = math.max(safeZone.Size.X, 120)
			local newZ = math.max(safeZone.Size.Z, 120)
			safeZone.Size = Vector3.new(newX, safeZone.Size.Y, newZ)
			if newZ > oldZ then
				safeZone.Position = Vector3.new(safeZone.Position.X, safeZone.Position.Y, safeZone.Position.Z - (newZ - oldZ) * 0.5)
			end
		end
		-- [1차 수정] 초록 잔디 → 검은 금속 타일 (광장 느낌 + 청록 네온 라인과 어울리게)
		safeZone.Material = Enum.Material.DiamondPlate
		safeZone.Color = Color3.fromRGB(28, 32, 38)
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
			-- 두 파트가 겹치면 X/Z 위치는 유지하고 SafeZone 을 DangerZone 보다 살짝(0.2스터드) 위로 올림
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

-- [1차 수정] 빛 번짐(블룸·포인트라이트)을 대폭 낮춰 눈부심 없이 구조물이 또렷하게 보이게!
local LIGHT_DIMMER = 0.40

local function addPointLight(parent, color, brightness, range)
	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Color = color
	light.Brightness = (brightness or 2) * LIGHT_DIMMER
	light.Range = range or 20
	light.Parent = parent
	return light
end

-- 조명·분위기 (☀️ [v9] 상쾌한 밝은 아침 + 번지는 형광 없음!)
local function applyLightingAtmosphere()
	local ok, Lighting = pcall(function()
		return game:GetService("Lighting")
	end)
	if not ok or not Lighting then return end
	pcall(function()
		-- ☀️ [v9] 밝고 쾌청한 아침 햇살 — 어두컴컴한 저녁에서 화사한 낮으로!
		Lighting.Ambient = Color3.fromRGB(110, 118, 134)
		Lighting.OutdoorAmbient = Color3.fromRGB(135, 145, 165)
		Lighting.Brightness = 2.0
		Lighting.ClockTime = 10.5
		Lighting.GlobalShadows = true
		-- 먼 산맥이 은은하게 안개에 어우러지도록 안개 시작·끝 거리 조절
		Lighting.FogStart = 70
		Lighting.FogEnd = 900
		Lighting.EnvironmentDiffuseScale = 0.55
		Lighting.EnvironmentSpecularScale = 0.35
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
		Density = 0.18, Offset = 0.12, Color = Color3.fromRGB(185, 210, 240),
		Decay = Color3.fromRGB(120, 150, 190), Glare = 0.02, Haze = 0.8,
	})
	-- ☀️ [v9] 블룸 완전히 끔 — 밝은 낮 화면에서 형광·네온이 하얗게 뭉개지지 않게!
	ensureEffect("BloomEffect", "DZ_Bloom", { Enabled = false, Intensity = 0, Size = 12, Threshold = 2.5 })
	ensureEffect("ColorCorrectionEffect", "DZ_ColorCorrection", {
		Saturation = 0.08, Contrast = 0.04, Brightness = 0.02, TintColor = Color3.fromRGB(255, 252, 246),
	})
end

-- ══════════════════════════════════════════════════════════════════════
-- 🖐 [1차 수정] ProximityPrompt — 상점·거래소·무료 상자는 가까이 가서 E 키(모바일 터치)로 직접 열기!
--   ※ 걸어가기만 해도 자동으로 창이 뜨는 기능은 없어졌어요.
-- ══════════════════════════════════════════════════════════════════════
function DZ.addPrompt(part, kind, payload, actionKo, actionEn, objectKo, objectEn, maxDistance, holdDuration)
	if not part then return nil end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DZ_Prompt"
	prompt.ActionText = actionKo
	prompt.ObjectText = objectKo
	prompt:SetAttribute("DZ_PromptKind", kind)
	prompt:SetAttribute("DZ_PromptPayload", payload or "")
	prompt:SetAttribute("Action_ko", actionKo)
	prompt:SetAttribute("Action_en", actionEn or actionKo)
	prompt:SetAttribute("Object_ko", objectKo)
	prompt:SetAttribute("Object_en", objectEn or objectKo)
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = holdDuration or 0
	prompt.MaxActivationDistance = maxDistance or 8
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Default
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		if not player or not player.Parent then return end
		if kind == "openShop" then
			if ZoneStates[player] ~= "safe" then return end
			UiRemote:FireClient(player, "openShop", payload)
		elseif kind == "openExchange" then
			if ZoneStates[player] ~= "safe" then return end
			UiRemote:FireClient(player, "openExchange")
		elseif kind == "freeChest" then
			DZ.tryClaimFreeChest(player)
		elseif kind == "baseTerminal" then
			DZ.onBaseTerminalTriggered(player, payload)
		elseif kind == "raidVault" then
			DZ.onVaultPromptTriggered(player, payload)
		end
	end)
	return prompt
end

-- ── 🏛️ [1차] 안전구역 = 중앙 메인 거래소 광장 ──
--    6대 시설: ① 중앙 거래소(랜드마크) ② 🪙 코인·무기 상점 ③ 💎 보석 상점
--              ④ 🏆 랭킹판 2종(부자 순위 · 수배/현상금 순위) ⑤ 🎁 무료 보급 상자 ⑥ ⚔️ 위험구역 입구 네온 게이트
--    + 힐링 패드 · 가로등 · 벤치 · 나무 · 스폰 링 · 장식 상자
-- ══════════════════════════════════════════════════════════════════════
-- ✨ [v8] 고퀄 SF 광장 빌더 도우미 — 네온 링 · 기울인 파츠 · 홀로그램 SurfaceGui
-- ══════════════════════════════════════════════════════════════════════
local function v8Tilt(part, rx, ry, rz)
	if part then
		part.CFrame = part.CFrame * CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0))
	end
	return part
end

local function v8NeonRing(parent, namePrefix, centerX, centerZ, y, radius, count, width, color)
	local segLen = math.max(0.6, (2 * math.pi * radius / count) * 0.78)
	for index = 1, count do
		local angle = (index - 1) / count * math.pi * 2
		local px = centerX + math.cos(angle) * radius
		local pz = centerZ + math.sin(angle) * radius
		newMapPart(parent, namePrefix .. "_" .. index, Vector3.new(segLen, 0.14, width), CFrame.new(px, y, pz), color, Enum.Material.SmoothPlastic, {
			rotation = math.deg(angle) + 90, canCollide = false, canQuery = false, canTouch = false, castShadow = false,
		})
	end
end

local function v8HoloSurface(part, name, lines, accent, canvasW, canvasH, linesKo)
	-- 🌐 [v11] 100% 한/영 번역: lines = English(기본), linesKo = 한국어(없으면 lines 그대로).
	--   SurfaceGui 는 월드에 딱 하나뿐이라 서버가 못 바꾸므로, 파트에 DZ_HoloText = "holo" +
	--   DZ_HoloText_en / DZ_HoloText_ko 속성을 붙이고 → 클라이언트가 자기 언어(LANG, 수동 전환 포함)로
	--   각 TextLabel(HoloLine_i)을 다시 그려요! (한국어 계정이면 100% 한국어!)
	local koLines = linesKo or lines
	part:SetAttribute("DZ_HoloText", "holo")
	part:SetAttribute("DZ_HoloText_en", table.concat(lines, "\n"))
	part:SetAttribute("DZ_HoloText_ko", table.concat(koLines, "\n"))
	local surface = Instance.new("SurfaceGui")
	surface.Name = name
	surface.Face = Enum.NormalId.Back
	surface.CanvasSize = Vector2.new(canvasW or 600, canvasH or 400)
	surface.Parent = part
	local lineCount = #lines
	for index, line in ipairs(lines) do
		local label = Instance.new("TextLabel")
		label.Name = "HoloLine_" .. index
		label.BackgroundTransparency = 1
		label.Position = UDim2.new(0.05, 0, 0.05 + (index - 1) * (0.9 / math.max(lineCount, 1)), 0)
		label.Size = UDim2.new(0.9, 0, 0.9 / math.max(lineCount, 1), 0)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = accent
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = line
		label.Parent = surface
	end
	return surface
end

-- ── 🪙💎 [v11] 고퀄 SF 상점 부스 — 다층 쇼윈도 부스! (2단 단상 + 유리 진열 케이스 + 측면 유리 쇼윈도 + 경사 캐노피 + 홀로그램 간판 + 듀얼 모니터) ──
function DZ.buildShopBoothPlaza(base, prefix, x, z, topY, palette, worldText)
	local folder = Instance.new("Folder")
	folder.Name = prefix .. "BoothFolder"
	folder.Parent = base
	local steel = Color3.fromRGB(48, 54, 64)
	local darkSteel = Color3.fromRGB(34, 40, 48)
	local lightSteel = Color3.fromRGB(76, 86, 102)
	local trim = palette.Trim
	local holo = Color3.fromRGB(120, 225, 255)
	local glass = Color3.fromRGB(160, 222, 238)
	local opts = { canCollide = false, canQuery = false, canTouch = false, castShadow = false }

	-- ① 2단 계단 단상
	newMapPart(folder, prefix .. "DaisLower", Vector3.new(14.4, 0.5, 10.6), CFrame.new(x, topY + 0.25, z + 1.6), darkSteel, Enum.Material.Metal)
	newMapPart(folder, prefix .. "DaisLowerTrimF", Vector3.new(14.4, 0.12, 0.4), CFrame.new(x, topY + 0.52, z + 6.7), trim, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, prefix .. "DaisLowerTrimL", Vector3.new(0.4, 0.12, 10.6), CFrame.new(x - 7.0, topY + 0.52, z + 1.6), trim, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, prefix .. "DaisLowerTrimR", Vector3.new(0.4, 0.12, 10.6), CFrame.new(x + 7.0, topY + 0.52, z + 1.6), trim, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, prefix .. "DaisUpper", Vector3.new(11.6, 0.5, 7.8), CFrame.new(x, topY + 0.75, z + 1.0), steel, Enum.Material.DiamondPlate)
	newMapPart(folder, prefix .. "DaisUpperTrimF", Vector3.new(11.6, 0.12, 0.34), CFrame.new(x, topY + 1.02, z + 4.75), trim, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, prefix .. "DaisUpperTrimB", Vector3.new(11.6, 0.12, 0.34), CFrame.new(x, topY + 1.02, z - 2.75), trim, Enum.Material.SmoothPlastic, opts)
	local floorY = topY + 1.0

	-- ② 카운터 + 🆕 카운터 위 유리 진열 케이스 (다층 쇼윈도!)
	local booth = newMapPart(folder, prefix .. "Booth", Vector3.new(11.6, 1.5, 2.2), CFrame.new(x, floorY + 0.75, z + 3.5), palette.Body, Enum.Material.SmoothPlastic)
	newMapPart(folder, prefix .. "CounterTop", Vector3.new(12.2, 0.24, 2.6), CFrame.new(x, floorY + 1.58, z + 3.5), steel, Enum.Material.Metal)
	newMapPart(folder, prefix .. "CounterTrim", Vector3.new(12.2, 0.15, 2.66), CFrame.new(x, floorY + 1.4, z + 3.5), trim, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, prefix .. "CounterFrontGlow", Vector3.new(9.6, 0.36, 0.1), CFrame.new(x, floorY + 0.62, z + 4.62), trim, Enum.Material.SmoothPlastic, opts).Transparency = 0.25
	newMapPart(folder, prefix .. "CounterGlass", Vector3.new(9.8, 1.3, 1.5), CFrame.new(x, floorY + 2.35, z + 3.5), glass, Enum.Material.Glass, { transparency = 0.58, canCollide = false, canQuery = false, canTouch = false, castShadow = false })
	newMapPart(folder, prefix .. "CounterGlassTop", Vector3.new(10.2, 0.18, 1.8), CFrame.new(x, floorY + 3.02, z + 3.5), lightSteel, Enum.Material.Metal)
	for _, side in ipairs({ -1, 1 }) do
		newMapPart(folder, prefix .. "CounterGlassPost" .. ((side < 0) and "L" or "R"), Vector3.new(0.22, 1.42, 1.64), CFrame.new(x + side * 5.02, floorY + 2.35, z + 3.5), lightSteel, Enum.Material.Metal)
	end
	for index = 1, 4 do
		local ix = x - 3.6 + (index - 1) * 2.4
		newMapPart(folder, prefix .. "CaseItem_" .. index, Vector3.new(0.95, 0.78, 0.72), CFrame.new(ix, floorY + 2.16, z + 3.5), (index % 2 == 1) and Color3.fromRGB(190, 200, 220) or trim, Enum.Material.SmoothPlastic, { castShadow = false })
		newMapPart(folder, prefix .. "CaseItemBase_" .. index, Vector3.new(1.15, 0.14, 0.9), CFrame.new(ix, floorY + 1.77, z + 3.5), darkSteel, Enum.Material.Metal, opts)
	end

	-- ③ 메탈 아치 기둥 + 경사진 SF 캐노피 지붕
	newMapPart(folder, prefix .. "PostL", Vector3.new(0.7, 7.6, 0.7), CFrame.new(x - 5.6, floorY + 3.8, z - 1.6), steel, Enum.Material.Metal)
	newMapPart(folder, prefix .. "PostR", Vector3.new(0.7, 7.6, 0.7), CFrame.new(x + 5.6, floorY + 3.8, z - 1.6), steel, Enum.Material.Metal)
	newMapPart(folder, prefix .. "PostNeonL", Vector3.new(0.22, 7.0, 0.22), CFrame.new(x - 5.6, floorY + 3.8, z - 1.15), trim, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, prefix .. "PostNeonR", Vector3.new(0.22, 7.0, 0.22), CFrame.new(x + 5.6, floorY + 3.8, z - 1.15), trim, Enum.Material.SmoothPlastic, opts)
	local roof = newMapPart(folder, prefix .. "Roof", Vector3.new(14.6, 0.55, 8.8), CFrame.new(x, floorY + 8.0, z + 1.2), palette.Roof, Enum.Material.Metal)
	v8Tilt(roof, -10, 0, 0)
	local roofTrim = newMapPart(folder, prefix .. "RoofTrim", Vector3.new(14.8, 0.16, 0.5), CFrame.new(x, floorY + 7.35, z + 5.5), trim, Enum.Material.SmoothPlastic, opts)
	v8Tilt(roofTrim, -10, 0, 0)
	for index = -1, 1 do
		local slat = newMapPart(folder, prefix .. "RoofSlat_" .. (index + 2), Vector3.new(0.4, 0.3, 8.2), CFrame.new(x + index * 4.4, floorY + 8.35, z + 1.2), darkSteel, Enum.Material.Metal, { canCollide = false, castShadow = false })
		v8Tilt(slat, -10, 0, 0)
	end

	-- ④ 홀로그램 간판 (반투명 홀로그램 패널 + 3D 글자 간판 파트 + 한/영 홀로그램 SurfaceGui)
	local holoPanel = newMapPart(folder, prefix .. "SignHolo", Vector3.new(11.8, 3.6, 0.22), CFrame.new(x, floorY + 9.6, z + 0.9), holo, Enum.Material.ForceField, opts)
	holoPanel.Transparency = 0.45
	local sign = newMapPart(folder, prefix .. "Sign", Vector3.new(10.6, 2.6, 0.4), CFrame.new(x, floorY + 9.6, z + 0.55), palette.SignBg, Enum.Material.SmoothPlastic, opts)
	sign:SetAttribute("DZ_WorldText", worldText)
	addPointLight(sign, trim, 2.2, 24)
	local signFrame = newMapPart(folder, prefix .. "SignFrame", Vector3.new(11.9, 3.0, 0.26), CFrame.new(x, floorY + 9.6, z + 0.3), trim, Enum.Material.SmoothPlastic, opts)
	signFrame.Transparency = 0.35
	local signKoTitle = (worldText == "gemshop") and "◈ 보석 상점 ◈" or "◈ 코인 · 무기 상점 ◈"
	v8HoloSurface(holoPanel, prefix .. "SignHoloSurface", { "◈ " .. string.upper(prefix) .. " TERMINAL ◈", "▁▃▅▇▅▃▁  OPEN 24H  ▁▃▅▇▅▃▁" }, Color3.fromRGB(210, 250, 255), 600, 200, { signKoTitle, "▁▃▅▇▅▃▁  연중무휴 24시간  ▁▃▅▇▅▃▁" })

	-- ⑤ 카운터 위 듀얼 홀로그램 모니터 (메탈 프레임 + 기울어진 반투명 스크린)
	for index, offsetX in ipairs({ -2.9, 2.9 }) do
		newMapPart(folder, prefix .. "MonitorStand" .. index, Vector3.new(0.24, 1.4, 0.24), CFrame.new(x + offsetX, floorY + 2.3, z + 3.3), steel, Enum.Material.Metal, { canCollide = false, castShadow = false })
		local monitor = newMapPart(folder, prefix .. "Monitor" .. index, Vector3.new(3.2, 1.7, 0.14), CFrame.new(x + offsetX, floorY + 3.35, z + 3.25), holo, Enum.Material.SmoothPlastic, opts)
		monitor.Transparency = 0.35
		v8Tilt(monitor, -18, 0, 0)
		local monitorFrame = newMapPart(folder, prefix .. "MonitorFrame" .. index, Vector3.new(3.44, 1.94, 0.1), CFrame.new(x + offsetX, floorY + 3.35, z + 3.16), lightSteel, Enum.Material.Metal, opts)
		v8Tilt(monitorFrame, -18, 0, 0)
		v8HoloSurface(monitor, prefix .. "MonitorSurface" .. index, { "▇▅▃▅▇  ▃▅▇", "◆  ◆  ◆" }, Color3.fromRGB(230, 250, 255), 400, 220, { "◆  오늘의 특가  ◆", "◆  ◆  ◆" })
	end

	-- ⑥ 측면 유리 쇼윈도 (메탈 프레임 + 유리 + 선반 + 진열 아이템)
	for index, side in ipairs({ -1, 1 }) do
		local label = (side < 0) and "L" or "R"
		local sideX = x + side * 7.0
		newMapPart(folder, prefix .. "RackFrame" .. label, Vector3.new(1.2, 5.6, 1.6), CFrame.new(sideX, floorY + 2.8, z + 0.2), darkSteel, Enum.Material.Metal)
		newMapPart(folder, prefix .. "RackGlass" .. label, Vector3.new(0.18, 4.6, 1.34), CFrame.new(sideX - side * 0.62, floorY + 2.92, z + 0.2), glass, Enum.Material.Glass, { transparency = 0.56, canCollide = false, canQuery = false, castShadow = false })
		newMapPart(folder, prefix .. "RackGlow" .. label, Vector3.new(0.24, 4.6, 1.2), CFrame.new(sideX - side * 0.5, floorY + 2.9, z + 0.2), trim, Enum.Material.SmoothPlastic, opts)
		for shelfIndex = 1, 2 do
			newMapPart(folder, prefix .. "RackShelf" .. label .. "_" .. shelfIndex, Vector3.new(0.7, 0.12, 1.3), CFrame.new(sideX - side * 0.64, floorY + 1.7 + shelfIndex * 1.4, z + 0.2), lightSteel, Enum.Material.Metal, opts)
		end
		newMapPart(folder, prefix .. "RackItemA" .. label, Vector3.new(0.3, 1.4, 0.5), CFrame.new(sideX - side * 0.62, floorY + 3.9, z + 0.2), Color3.fromRGB(190, 200, 220), Enum.Material.Metal, { canCollide = false, castShadow = false })
		v8Tilt(newMapPart(folder, prefix .. "RackItemB" .. label, Vector3.new(0.3, 1.2, 0.4), CFrame.new(sideX - side * 0.62, floorY + 2.5, z + 0.2), Color3.fromRGB(120, 200, 230), Enum.Material.Metal, { canCollide = false, castShadow = false }), 0, 0, side * 24)
		newMapPart(folder, prefix .. "RackItemC" .. label, Vector3.new(0.34, 0.34, 0.34), CFrame.new(sideX - side * 0.62, floorY + 5.0, z + 0.2), trim, Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })
		newMapPart(folder, prefix .. "RackLamp" .. label, Vector3.new(0.5, 0.5, 0.5), CFrame.new(sideX, floorY + 5.75, z + 0.2), trim, Enum.Material.SmoothPlastic, opts)
	end

	-- ⑦ 상인 NPC (파트 조합 로봇 상인 — 이름 유지: prefix.."NPC_*")
	newMapPart(folder, prefix .. "NPC_Body", Vector3.new(2.2, 3.0, 1.2), CFrame.new(x, floorY + 2.6, z + 0.6), palette.NpcBody, Enum.Material.SmoothPlastic)
	newMapPart(folder, prefix .. "NPC_Shoulder", Vector3.new(3.4, 0.6, 1.5), CFrame.new(x, floorY + 4.0, z + 0.6), steel, Enum.Material.Metal)
	local chestGlow = newMapPart(folder, prefix .. "NPC_ChestGlow", Vector3.new(0.9, 0.9, 0.16), CFrame.new(x, floorY + 2.8, z + 1.24), trim, Enum.Material.SmoothPlastic, opts)
	addPointLight(chestGlow, trim, 1.0, 10)
	newMapPart(folder, prefix .. "NPC_Head", Vector3.new(1.5, 1.5, 1.5), CFrame.new(x, floorY + 5.1, z + 0.6), Color3.fromRGB(255, 215, 160), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball })
	local hat = newMapPart(folder, prefix .. "NPC_Hat", Vector3.new(1.9, 0.42, 1.9), CFrame.new(x, floorY + 6.0, z + 0.6), trim, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	addPointLight(hat, trim, 1.2, 12)

	-- ⑧ 앞쪽 유도등 바닥 패널 4개
	for index = 1, 4 do
		local gx = x - 4.2 + (index - 1) * 2.8
		newMapPart(folder, prefix .. "GuideLight_" .. index, Vector3.new(1.0, 0.08, 1.0), CFrame.new(gx, floorY + 0.05, z + 5.6), trim, Enum.Material.SmoothPlastic, opts).Transparency = 0.2
	end

	return booth, sign
end

function DZ.buildRankBoardPlaza(base, name, x, topY, z, width, height, kind)
	local accent = Color3.fromRGB(255, 205, 70)
	local glow = Color3.fromRGB(120, 200, 255)
	if kind == "bounty" then
		accent = Color3.fromRGB(255, 105, 105)
		glow = Color3.fromRGB(255, 130, 130)
	end
	local board = newMapPart(base, name, Vector3.new(width, height, 0.8), CFrame.new(x, topY + 4.5, z), Color3.fromRGB(16, 20, 34), Enum.Material.SmoothPlastic)
	board:SetAttribute("DZ_WorldText", "ranking")
	board:SetAttribute("BoardKind", kind)
	board:SetAttribute("RankingRows", "")
	local surface = Instance.new("SurfaceGui")
	surface.Name = "RankingSurface"
	surface.Face = Enum.NormalId.Back
	surface.CanvasSize = Vector2.new(900, 400)
	surface.Parent = board
	newMapPart(base, name .. "Frame", Vector3.new(width + 1.2, height + 1.2, 0.5), CFrame.new(x, topY + 4.5, z - 0.4), accent, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	addPointLight(board, glow, 1.8, 24)
	newMapPart(base, name .. "Top", Vector3.new(width + 1.2, 0.8, 1.0), CFrame.new(x, topY + 4.5 + height * 0.5 + 0.55, z), accent, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	-- 받침대 2개
	newMapPart(base, name .. "StandL", Vector3.new(1.0, 3.4, 1.0), CFrame.new(x - width * 0.34, topY + 1.9, z - 0.1), Color3.fromRGB(40, 46, 62), Enum.Material.Metal)
	newMapPart(base, name .. "StandR", Vector3.new(1.0, 3.4, 1.0), CFrame.new(x + width * 0.34, topY + 1.9, z - 0.1), Color3.fromRGB(40, 46, 62), Enum.Material.Metal)
	return board
end

-- ── 🏛️ [v8] 홀로그램 거래소 (ExchangeHall) — 4단 원형 네온 단상 + 3분할 홀로그램 스크린 + 붉은 배너 + 듀얼 모니터 카운터 ──
function DZ.buildExchangeHall(base, hallX, topY, hallZ)
	local cx = hallX
	local hallCz = hallZ
	local hall = Instance.new("Folder")
	hall.Name = "ExchangeHall"
	hall.Parent = base

	local steel = Color3.fromRGB(48, 54, 64)
	local deepMetal = Color3.fromRGB(32, 38, 46)
	local navy = Color3.fromRGB(42, 48, 58)
	local cyan = Color3.fromRGB(36, 176, 164)
	local violet = Color3.fromRGB(92, 128, 136)
	local gold = Color3.fromRGB(214, 182, 98)
	local crimson = Color3.fromRGB(150, 26, 36)
	local opts = { canCollide = false, canQuery = false, canTouch = false, castShadow = false }

	-- ① 4단 원형 네온 계단 단상 (지름 30 → 25 → 20 → 14)
	newMapPart(hall, "ExchangeFloor", Vector3.new(30, 0.2, 30), CFrame.new(cx, topY + 0.1, hallCz), deepMetal, Enum.Material.Metal)
	local tierDiameters = { 30, 25, 20, 14 }
	for tier, diameter in ipairs(tierDiameters) do
		local tierY = topY + (tier - 1) * 0.5
		newMapPart(hall, "ExchangeDais_" .. tier, Vector3.new(0.5, diameter, diameter), CFrame.new(cx, tierY + 0.25, hallCz), (tier % 2 == 1) and deepMetal or steel, Enum.Material.Metal, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
		v8NeonRing(hall, "ExchangeDaisRim_" .. tier, cx, hallCz, tierY + 0.53, diameter * 0.5 - 0.35, 18, 0.42, (tier % 2 == 1) and cyan or violet)
	end
	local daisTopY = topY + 2.0
	newMapPart(hall, "ExchangeStep", Vector3.new(10, 0.25, 2.6), CFrame.new(cx, topY + 0.125, hallCz + 16.6), Color3.fromRGB(34, 40, 54), Enum.Material.DiamondPlate)
	newMapPart(hall, "ExchangeStepTrim", Vector3.new(10.4, 0.12, 0.4), CFrame.new(cx, topY + 0.28, hallCz + 17.9), cyan, Enum.Material.SmoothPlastic, opts)

	-- ② 어두운 메탈 아치 프레임
	newMapPart(hall, "ExchangeColumnLeft", Vector3.new(1.8, 18, 1.8), CFrame.new(cx - 12, topY + 9, hallCz - 7.5), steel, Enum.Material.Metal)
	newMapPart(hall, "ExchangeColumnRight", Vector3.new(1.8, 18, 1.8), CFrame.new(cx + 12, topY + 9, hallCz - 7.5), steel, Enum.Material.Metal)
	newMapPart(hall, "ExchangeNeonFront_1", Vector3.new(0.45, 17, 0.45), CFrame.new(cx - 12, topY + 9, hallCz - 6.55), cyan, Enum.Material.SmoothPlastic, opts)
	newMapPart(hall, "ExchangeNeonFront_2", Vector3.new(0.45, 17, 0.45), CFrame.new(cx + 12, topY + 9, hallCz - 6.55), cyan, Enum.Material.SmoothPlastic, opts)
	local arch = newMapPart(hall, "ExchangeArch", Vector3.new(25.8, 1.5, 1.8), CFrame.new(cx, topY + 18.6, hallCz - 7.5), steel, Enum.Material.Metal)
	newMapPart(hall, "ExchangeArchNeon", Vector3.new(24.8, 0.3, 0.5), CFrame.new(cx, topY + 17.8, hallCz - 6.55), cyan, Enum.Material.SmoothPlastic, opts)
	addPointLight(arch, cyan, 2.2, 30)
	v8Tilt(newMapPart(hall, "ExchangeBraceL", Vector3.new(1.2, 7.2, 1.4), CFrame.new(cx - 7.8, topY + 20.2, hallCz - 7.5), steel, Enum.Material.Metal), 0, 0, -38)
	v8Tilt(newMapPart(hall, "ExchangeBraceR", Vector3.new(1.2, 7.2, 1.4), CFrame.new(cx + 7.8, topY + 20.2, hallCz - 7.5), steel, Enum.Material.Metal), 0, 0, 38)

	-- ③ 어두운 보라/네이비 내부 뒷벽 + 수평 네온 라인 + 서브 다이아 패널
	newMapPart(hall, "ExchangeWallBack", Vector3.new(24, 16, 0.8), CFrame.new(cx, topY + 8, hallCz - 8.6), navy, Enum.Material.SmoothPlastic)
	newMapPart(hall, "ExchangeWallLeft", Vector3.new(0.8, 14, 9), CFrame.new(cx - 12.2, topY + 7, hallCz - 4.2), Color3.fromRGB(20, 24, 36), Enum.Material.Metal)
	newMapPart(hall, "ExchangeWallRight", Vector3.new(0.8, 14, 9), CFrame.new(cx + 12.2, topY + 7, hallCz - 4.2), Color3.fromRGB(20, 24, 36), Enum.Material.Metal)
	for index = 1, 3 do
		newMapPart(hall, "ExchangeBackLine_" .. index, Vector3.new(20, 0.16, 0.12), CFrame.new(cx, topY + 3.6 + index * 2.2, hallCz - 8.16), (index % 2 == 1) and violet or cyan, Enum.Material.SmoothPlastic, opts).Transparency = 0.25
	end
	v8Tilt(newMapPart(hall, "ExchangeSubPanelLeft", Vector3.new(2.8, 2.8, 0.16), CFrame.new(cx - 5.6, topY + 10.6, hallCz - 8.1), cyan, Enum.Material.SmoothPlastic, opts), 0, 0, 45).Transparency = 0.5
	v8Tilt(newMapPart(hall, "ExchangeSubPanelRight", Vector3.new(2.8, 2.8, 0.16), CFrame.new(cx + 5.6, topY + 10.6, hallCz - 8.1), violet, Enum.Material.SmoothPlastic, opts), 0, 0, 45).Transparency = 0.5

	-- ④ 거대 3분할 홀로그램 패널 (가운데 대형 + 좌우 각도 틀어진 사이드)
	local holoMain = newMapPart(hall, "ExchangeHoloMain", Vector3.new(12.6, 7.2, 0.25), CFrame.new(cx, topY + 13.8, hallCz - 6.6), Color3.fromRGB(0, 200, 220), Enum.Material.SmoothPlastic, opts)
	holoMain.Transparency = 0.42
	v8HoloSurface(holoMain, "ExchangeHoloMainSurface", { "◈ EXCHANGE ◈", "▲ LIVE MARKET  ▇▇▇▅▆▇▄", "◆ 12.4%   ▇▇▅▃▂   +2,450", "◈ TRADE NODE 01 ◈" }, Color3.fromRGB(210, 252, 255), 600, 400, { "◈ 중앙 거래소 ◈", "▲ 실시간 시세  ▇▇▇▅▆▇▄", "◆ 12.4%   ▇▇▅▃▂   +2,450", "◈ 거래 노드 01 ◈" })
	v8Tilt(newMapPart(hall, "ExchangeHoloDiamond", Vector3.new(5.4, 5.4, 0.16), CFrame.new(cx, topY + 13.8, hallCz - 6.85), violet, Enum.Material.SmoothPlastic, opts), 0, 0, 45).Transparency = 0.55
	local holoLeft = newMapPart(hall, "ExchangeHoloLeft", Vector3.new(7.6, 5.0, 0.25), CFrame.new(cx - 11.4, topY + 13.4, hallCz - 5.2), Color3.fromRGB(60, 150, 235), Enum.Material.SmoothPlastic, opts)
	holoLeft.Transparency = 0.45
	v8Tilt(holoLeft, 0, 24, 0)
	v8HoloSurface(holoLeft, "ExchangeHoloLeftSurface", { "◆ BUY", "▁▃▅▇▅▃", "◆ SELL", "▇▅▃▁▃▅" }, Color3.fromRGB(190, 236, 255), 320, 300, { "◆ 구매", "▁▃▅▇▅▃", "◆ 판매", "▇▅▃▁▃▅" })
	local holoRight = newMapPart(hall, "ExchangeHoloRight", Vector3.new(7.6, 5.0, 0.25), CFrame.new(cx + 11.4, topY + 13.4, hallCz - 5.2), Color3.fromRGB(60, 150, 235), Enum.Material.SmoothPlastic, opts)
	holoRight.Transparency = 0.45
	v8Tilt(holoRight, 0, -24, 0)
	v8HoloSurface(holoRight, "ExchangeHoloRightSurface", { "◆ GEMS", "▁▃▅▇▇▇", "◆ COINS", "▇▇▇▅▃▁" }, Color3.fromRGB(190, 236, 255), 320, 300, { "◆ 보석", "▁▃▅▇▇▇", "◆ 코인", "▇▇▇▅▃▁" })

	-- ⑤ 양옆 붉은 배너 커튼 + 금색 트림
	for side, label in ipairs({ "Left", "Right" }) do
		local bx = cx + ((side == 1) and -14.2 or 14.2)
		newMapPart(hall, "ExchangeBanner" .. label, Vector3.new(2.4, 10, 0.3), CFrame.new(bx, topY + 10.4, hallCz - 6.9), crimson, Enum.Material.SmoothPlastic)
		newMapPart(hall, "ExchangeBannerTrim" .. label .. "Top", Vector3.new(2.6, 0.4, 0.34), CFrame.new(bx, topY + 15.4, hallCz - 6.9), gold, Enum.Material.SmoothPlastic, opts)
		newMapPart(hall, "ExchangeBannerTrim" .. label .. "Bottom", Vector3.new(2.6, 0.4, 0.34), CFrame.new(bx, topY + 5.4, hallCz - 6.9), gold, Enum.Material.SmoothPlastic, opts)
		v8Tilt(newMapPart(hall, "ExchangeBannerEmblem" .. label, Vector3.new(1.1, 1.1, 0.14), CFrame.new(bx, topY + 10.4, hallCz - 6.72), gold, Enum.Material.SmoothPlastic, opts), 0, 0, 45).Transparency = 0.2
	end

	-- ⑥ 듀얼 모니터 카운터 — 금고(ExchangeDesk) + 상인 + 모니터 4대
	local desk = newMapPart(hall, "ExchangeDesk", Vector3.new(8.8, 1.3, 1.9), CFrame.new(cx, daisTopY + 0.65, hallCz + 3.4), Color3.fromRGB(30, 38, 54), Enum.Material.Metal)
	desk:SetAttribute("DZ_WorldText", "exchangedesk")
	S.ExchangeDeskPart = desk
	DZ.addPrompt(S.ExchangeDeskPart, "openExchange", "", "거래소 열기", "Open Exchange", "🏛️ 중앙 거래소", "🏛️ Exchange Hall", 10)
	newMapPart(hall, "ExchangeDeskTop", Vector3.new(9.2, 0.22, 2.2), CFrame.new(cx, daisTopY + 1.38, hallCz + 3.4), steel, Enum.Material.Metal)
	newMapPart(hall, "ExchangeDeskTrim", Vector3.new(9.2, 0.15, 2.26), CFrame.new(cx, daisTopY + 1.24, hallCz + 3.4), cyan, Enum.Material.SmoothPlastic, opts)
	for index, offsetX in ipairs({ -2.2, 2.2 }) do
		local monitor = newMapPart(hall, "ExchangeMonitor" .. index, Vector3.new(2.6, 1.5, 0.14), CFrame.new(cx + offsetX, daisTopY + 2.6, hallCz + 3.15), Color3.fromRGB(120, 225, 255), Enum.Material.SmoothPlastic, opts)
		monitor.Transparency = 0.35
		v8Tilt(monitor, -16, 0, 0)
		newMapPart(hall, "ExchangeMonitorStand" .. index, Vector3.new(0.2, 0.9, 0.2), CFrame.new(cx + offsetX, daisTopY + 1.85, hallCz + 3.25), steel, Enum.Material.Metal, { canCollide = false, castShadow = false })
	end
	for index, side in ipairs({ -1, 1 }) do
		local sideMonitor = newMapPart(hall, "ExchangeMonitorSide" .. index, Vector3.new(2.4, 1.5, 0.14), CFrame.new(cx + side * 5.9, daisTopY + 2.9, hallCz + 2.9), Color3.fromRGB(120, 225, 255), Enum.Material.SmoothPlastic, opts)
		sideMonitor.Transparency = 0.4
		v8Tilt(sideMonitor, -14, side * 18, 0)
	end
	newMapPart(hall, "ExchangeNPC_Body", Vector3.new(2.0, 3.0, 1.2), CFrame.new(cx, daisTopY + 1.5, hallCz + 0.9), Color3.fromRGB(54, 68, 96), Enum.Material.Metal)
	newMapPart(hall, "ExchangeNPC_Head", Vector3.new(1.4, 1.4, 1.4), CFrame.new(cx, daisTopY + 3.6, hallCz + 0.9), Color3.fromRGB(255, 215, 160), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball })
	local npcHat = newMapPart(hall, "ExchangeNPC_Hat", Vector3.new(1.8, 0.42, 1.8), CFrame.new(cx, daisTopY + 4.45, hallCz + 0.9), cyan, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	addPointLight(npcHat, cyan, 1.2, 12)

	-- ⑦ 오늘의 시세판 (ExchangeBoard — 클라이언트가 실시간 시세를 채움)
	local board = newMapPart(hall, "ExchangeBoard", Vector3.new(12.5, 5.2, 0.4), CFrame.new(cx, topY + 7.2, hallCz - 8.1), Color3.fromRGB(14, 18, 30), Enum.Material.SmoothPlastic, opts)
	board:SetAttribute("DZ_WorldText", "exchboard")
	S.ExchangeBoard = board
	local surface = Instance.new("SurfaceGui")
	surface.Name = "ExchangeBoardSurface"
	surface.Face = Enum.NormalId.Back
	surface.CanvasSize = Vector2.new(900, 400)
	surface.Parent = board
	newMapPart(hall, "ExchangeBoardFrame", Vector3.new(13.2, 5.8, 0.3), CFrame.new(cx, topY + 7.2, hallCz - 8.3), cyan, Enum.Material.SmoothPlastic, opts).Transparency = 0.3
	addPointLight(board, Color3.fromRGB(255, 232, 170), 1.5, 20)

	-- ⑧ 큰 간판 🏛️ 중앙 거래소 (3D 글자는 클라이언트가 자기 언어로 채움)
	local sign = newMapPart(hall, "ExchangeSign", Vector3.new(14, 2.6, 0.5), CFrame.new(cx, topY + 22.8, hallCz - 4.5), Color3.fromRGB(10, 14, 22), Enum.Material.Metal, opts)
	sign:SetAttribute("DZ_WorldText", "exchange")
	addPointLight(sign, cyan, 1.8, 26)
end

-- ── 🏛️✨ [v8] 대형 메인 거래소 건물 (MainTradePlaza) — 유저 간 거래의 중심! 광장에서 가장 크고 압도적인 랜드마크 ──
function DZ.buildMainTradePlaza(base, cx, topY, cz)
	local mainZ = cz - 29
	local plaza = Instance.new("Folder")
	plaza.Name = "MainTradePlaza"
	plaza.Parent = base

	local steel = Color3.fromRGB(48, 54, 64)
	local deepMetal = Color3.fromRGB(32, 38, 46)
	local navy = Color3.fromRGB(42, 48, 58)
	local cyan = Color3.fromRGB(36, 176, 164)
	local violet = Color3.fromRGB(92, 128, 136)
	local gold = Color3.fromRGB(214, 182, 98)
	local crimson = Color3.fromRGB(150, 26, 36)
	local opts = { canCollide = false, canQuery = false, canTouch = false, castShadow = false }

	-- ① 4단 초대형 원형 네온 계단 단상 (지름 38 → 32 → 26 → 20)
	newMapPart(plaza, "MainTradeFloorPlate", Vector3.new(40, 0.2, 40), CFrame.new(cx, topY + 0.1, mainZ), deepMetal, Enum.Material.Metal)
	local tierDiameters = { 38, 32, 26, 20 }
	for tier, diameter in ipairs(tierDiameters) do
		local tierY = topY + (tier - 1) * 0.55
		newMapPart(plaza, "MainTradeDais_" .. tier, Vector3.new(0.55, diameter, diameter), CFrame.new(cx, tierY + 0.275, mainZ), (tier % 2 == 1) and deepMetal or steel, Enum.Material.Metal, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
		v8NeonRing(plaza, "MainTradeDaisRim_" .. tier, cx, mainZ, tierY + 0.58, diameter * 0.5 - 0.4, 22, 0.5, (tier % 2 == 1) and cyan or violet)
	end
	local daisTopY = topY + 2.2
	newMapPart(plaza, "MainTradeStep", Vector3.new(18, 0.3, 3.0), CFrame.new(cx, topY + 0.15, mainZ + 20.4), Color3.fromRGB(34, 40, 56), Enum.Material.DiamondPlate)
	newMapPart(plaza, "MainTradeStepTrim", Vector3.new(18.4, 0.12, 0.4), CFrame.new(cx, topY + 0.33, mainZ + 21.95), cyan, Enum.Material.SmoothPlastic, opts)

	-- ② 거대 메탈 아치 프레임 (높이 24)
	newMapPart(plaza, "MainTradeColumnLeft", Vector3.new(2.2, 24, 2.2), CFrame.new(cx - 13.5, topY + 12, mainZ - 8.5), steel, Enum.Material.Metal)
	newMapPart(plaza, "MainTradeColumnRight", Vector3.new(2.2, 24, 2.2), CFrame.new(cx + 13.5, topY + 12, mainZ - 8.5), steel, Enum.Material.Metal)
	newMapPart(plaza, "MainTradeNeonLeft", Vector3.new(0.55, 23, 0.55), CFrame.new(cx - 13.5, topY + 12, mainZ - 7.4), cyan, Enum.Material.SmoothPlastic, opts)
	newMapPart(plaza, "MainTradeNeonRight", Vector3.new(0.55, 23, 0.55), CFrame.new(cx + 13.5, topY + 12, mainZ - 7.4), cyan, Enum.Material.SmoothPlastic, opts)
	local topBeam = newMapPart(plaza, "MainTradeArch", Vector3.new(29.4, 1.8, 2.2), CFrame.new(cx, topY + 24.9, mainZ - 8.5), steel, Enum.Material.Metal)
	newMapPart(plaza, "MainTradeArchNeon", Vector3.new(28.2, 0.34, 0.6), CFrame.new(cx, topY + 23.95, mainZ - 7.4), cyan, Enum.Material.SmoothPlastic, opts)
	addPointLight(topBeam, cyan, 2.4, 34)
	v8Tilt(newMapPart(plaza, "MainTradeBraceL", Vector3.new(1.5, 8.6, 1.6), CFrame.new(cx - 8.8, topY + 26.8, mainZ - 8.5), steel, Enum.Material.Metal), 0, 0, -38)
	v8Tilt(newMapPart(plaza, "MainTradeBraceR", Vector3.new(1.5, 8.6, 1.6), CFrame.new(cx + 8.8, topY + 26.8, mainZ - 8.5), steel, Enum.Material.Metal), 0, 0, 38)

	-- ③ 내부 뒷벽 (어두운 보라/네이비) + 수평 네온 라인 + 서브 다이아 패널
	newMapPart(plaza, "MainTradeWallBack", Vector3.new(28, 20, 0.9), CFrame.new(cx, topY + 10, mainZ - 9.6), navy, Enum.Material.SmoothPlastic)
	newMapPart(plaza, "MainTradeWallLeft", Vector3.new(0.9, 16, 10), CFrame.new(cx - 14.6, topY + 8, mainZ - 4.8), Color3.fromRGB(20, 24, 38), Enum.Material.Metal)
	newMapPart(plaza, "MainTradeWallRight", Vector3.new(0.9, 16, 10), CFrame.new(cx + 14.6, topY + 8, mainZ - 4.8), Color3.fromRGB(20, 24, 38), Enum.Material.Metal)
	for index = 1, 4 do
		newMapPart(plaza, "MainTradeBackLine_" .. index, Vector3.new(24, 0.2, 0.14), CFrame.new(cx, topY + 3.2 + index * 2.6, mainZ - 9.1), (index % 2 == 1) and violet or cyan, Enum.Material.SmoothPlastic, opts).Transparency = 0.22
	end
	v8Tilt(newMapPart(plaza, "MainTradeSubPanelLeft", Vector3.new(3.4, 3.4, 0.18), CFrame.new(cx - 7.2, topY + 12.4, mainZ - 9.0), cyan, Enum.Material.SmoothPlastic, opts), 0, 0, 45).Transparency = 0.5
	v8Tilt(newMapPart(plaza, "MainTradeSubPanelRight", Vector3.new(3.4, 3.4, 0.18), CFrame.new(cx + 7.2, topY + 12.4, mainZ - 9.0), violet, Enum.Material.SmoothPlastic, opts), 0, 0, 45).Transparency = 0.5

	-- ④ 거대 3분할 홀로그램 스크린 (가운데 대형 + 좌우 각도 틀어진 초대형 패널)
	local holoMain = newMapPart(plaza, "MainTradeHoloMain", Vector3.new(16, 9, 0.3), CFrame.new(cx, topY + 18.4, mainZ - 7.4), Color3.fromRGB(0, 200, 220), Enum.Material.SmoothPlastic, opts)
	holoMain.Transparency = 0.42
	v8HoloSurface(holoMain, "MainTradeHoloMainSurface", { "◈ GRAND TRADE HALL ◈", "▲ LIVE MARKET  ▇▇▇▅▆▇▄▇▆", "◆ 12.4%   ▇▇▅▃▂   +2,450", "◆ 8.1%    ▇▅▃▅▇   +980", "◈ PLAYER TRADING NODE 01 ◈" }, Color3.fromRGB(215, 252, 255), 700, 400, { "◈ 중앙 대형 거래소 ◈", "▲ 실시간 시세  ▇▇▇▅▆▇▄▇▆", "◆ 12.4%   ▇▇▅▃▂   +2,450", "◆ 8.1%    ▇▅▃▅▇   +980", "◈ 플레이어 거래 노드 01 ◈" })
	v8Tilt(newMapPart(plaza, "MainTradeHoloDiamond", Vector3.new(7.0, 7.0, 0.18), CFrame.new(cx, topY + 18.4, mainZ - 7.65), violet, Enum.Material.SmoothPlastic, opts), 0, 0, 45).Transparency = 0.55
	local holoLeft = newMapPart(plaza, "MainTradeHoloLeft", Vector3.new(9.6, 6.4, 0.3), CFrame.new(cx - 14.6, topY + 17.0, mainZ - 6.0), Color3.fromRGB(60, 150, 235), Enum.Material.SmoothPlastic, opts)
	holoLeft.Transparency = 0.45
	v8Tilt(holoLeft, 0, 28, 0)
	v8HoloSurface(holoLeft, "MainTradeHoloLeftSurface", { "◆ BUY ORDERS", "▁▃▅▇▅▃▁", "◆ 0.00%", "▇▅▃▁▃▅▇" }, Color3.fromRGB(190, 236, 255), 420, 300, { "◆ 구매 주문", "▁▃▅▇▅▃▁", "◆ 0.00%", "▇▅▃▁▃▅▇" })
	local holoRight = newMapPart(plaza, "MainTradeHoloRight", Vector3.new(9.6, 6.4, 0.3), CFrame.new(cx + 14.6, topY + 17.0, mainZ - 6.0), Color3.fromRGB(60, 150, 235), Enum.Material.SmoothPlastic, opts)
	holoRight.Transparency = 0.45
	v8Tilt(holoRight, 0, -28, 0)
	v8HoloSurface(holoRight, "MainTradeHoloRightSurface", { "◆ SELL ORDERS", "▁▃▅▇▇▇▇", "◆ 24H VOLUME", "▇▇▇▅▃▁▁" }, Color3.fromRGB(190, 236, 255), 420, 300, { "◆ 판매 주문", "▁▃▅▇▇▇▇", "◆ 24시간 거래량", "▇▇▇▅▃▁▁" })

	-- ⑤ 양옆 붉은 배너 커튼 + 금색 트림
	for side, label in ipairs({ "Left", "Right" }) do
		local bx = cx + ((side == 1) and -17.6 or 17.6)
		newMapPart(plaza, "MainTradeBanner" .. label, Vector3.new(3.0, 13, 0.32), CFrame.new(bx, topY + 13.4, mainZ - 7.9), crimson, Enum.Material.SmoothPlastic)
		newMapPart(plaza, "MainTradeBannerTrim" .. label .. "Top", Vector3.new(3.2, 0.45, 0.36), CFrame.new(bx, topY + 19.9, mainZ - 7.9), gold, Enum.Material.SmoothPlastic, opts)
		newMapPart(plaza, "MainTradeBannerTrim" .. label .. "Bottom", Vector3.new(3.2, 0.45, 0.36), CFrame.new(bx, topY + 6.9, mainZ - 7.9), gold, Enum.Material.SmoothPlastic, opts)
		v8Tilt(newMapPart(plaza, "MainTradeBannerEmblem" .. label, Vector3.new(1.4, 1.4, 0.16), CFrame.new(bx, topY + 13.4, mainZ - 7.68), gold, Enum.Material.SmoothPlastic, opts), 0, 0, 45).Transparency = 0.15
	end

	-- ⑥ 거래 카운터 3곳 (가운데 메인 + 좌우 사이드) — 모두 E 로 거래소 UI 열기!
	local centerDesk = newMapPart(plaza, "MainTradeDeskCenter", Vector3.new(10, 1.4, 2.0), CFrame.new(cx, daisTopY + 0.7, mainZ + 4.4), Color3.fromRGB(30, 38, 56), Enum.Material.Metal)
	centerDesk:SetAttribute("DZ_WorldText", "exchangedesk")
	newMapPart(plaza, "MainTradeDeskCenterTop", Vector3.new(10.4, 0.24, 2.3), CFrame.new(cx, daisTopY + 1.48, mainZ + 4.4), steel, Enum.Material.Metal)
	newMapPart(plaza, "MainTradeDeskCenterTrim", Vector3.new(10.4, 0.16, 2.36), CFrame.new(cx, daisTopY + 1.34, mainZ + 4.4), cyan, Enum.Material.SmoothPlastic, opts)
	DZ.addPrompt(centerDesk, "openExchange", "", "거래소 열기", "Open Exchange", "🏛️ 중앙 메인 거래소", "🏛️ Grand Trade Hall", 11)
	local sideDeskY = topY + 1.65 + 0.65
	for index, side in ipairs({ -1, 1 }) do
		local label = (side < 0) and "Left" or "Right"
		local sideDesk = newMapPart(plaza, "MainTradeDesk" .. label, Vector3.new(5.6, 1.3, 1.8), CFrame.new(cx + side * 8.4, sideDeskY, mainZ + 2.6), Color3.fromRGB(30, 38, 56), Enum.Material.Metal)
		sideDesk:SetAttribute("DZ_WorldText", "exchangedesk")
		v8Tilt(newMapPart(plaza, "MainTradeDeskTrim" .. label, Vector3.new(5.8, 0.16, 2.0), CFrame.new(cx + side * 8.4, sideDeskY + 0.68, mainZ + 2.6), (side < 0) and cyan or violet, Enum.Material.SmoothPlastic, opts), 0, 0, 0)
		DZ.addPrompt(sideDesk, "openExchange", "", "거래소 열기", "Open Exchange", "🏛️ 중앙 메인 거래소", "🏛️ Grand Trade Hall", 9)
		-- 사이드 거래원 NPC
		newMapPart(plaza, "MainTradeClerk" .. label .. "Body", Vector3.new(1.8, 2.6, 1.1), CFrame.new(cx + side * 8.4, sideDeskY + 1.9, mainZ + 1.2), Color3.fromRGB(54, 68, 96), Enum.Material.Metal)
		newMapPart(plaza, "MainTradeClerk" .. label .. "Head", Vector3.new(1.3, 1.3, 1.3), CFrame.new(cx + side * 8.4, sideDeskY + 3.7, mainZ + 1.2), Color3.fromRGB(255, 215, 160), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball })
		-- 사이드 카운터 모니터
		local sideMonitor = newMapPart(plaza, "MainTradeMonitorSide" .. ((side < 0) and "L" or "R"), Vector3.new(3.2, 1.7, 0.16), CFrame.new(cx + side * 8.4, sideDeskY + 2.0, mainZ + 2.5), Color3.fromRGB(120, 225, 255), Enum.Material.SmoothPlastic, opts)
		sideMonitor.Transparency = 0.38
		v8Tilt(sideMonitor, -16, side * 20, 0)
	end

	-- ⑦ 메인 카운터 모니터 2대 + 상인 + 공중 대형 모니터 2대
	for index, offsetX in ipairs({ -2.7, 2.7 }) do
		newMapPart(plaza, "MainTradeMonitorStand" .. index, Vector3.new(0.22, 1.0, 0.22), CFrame.new(cx + offsetX, daisTopY + 2.0, mainZ + 4.2), steel, Enum.Material.Metal, { canCollide = false, castShadow = false })
		local monitor = newMapPart(plaza, "MainTradeMonitor" .. index, Vector3.new(3.4, 1.8, 0.16), CFrame.new(cx + offsetX, daisTopY + 2.9, mainZ + 4.1), Color3.fromRGB(120, 225, 255), Enum.Material.SmoothPlastic, opts)
		monitor.Transparency = 0.35
		v8Tilt(monitor, -17, 0, 0)
		v8HoloSurface(monitor, "MainTradeMonitorSurface" .. index, { "▇▅▃▅▇  ▃▅▇", "◆  ◆  ◆" }, Color3.fromRGB(230, 250, 255), 420, 220, { "◆  실시간 주문  ◆", "◆  ◆  ◆" })
	end
	for index, side in ipairs({ -1, 1 }) do
		local air = newMapPart(plaza, "MainTradeAirMonitor" .. index, Vector3.new(4.4, 2.6, 0.18), CFrame.new(cx + side * 11.2, topY + 6.4, mainZ - 6.2), Color3.fromRGB(120, 225, 255), Enum.Material.SmoothPlastic, opts)
		air.Transparency = 0.42
		v8Tilt(air, 0, side * -22, 0)
		v8HoloSurface(air, "MainTradeAirMonitorSurface" .. index, { "◆ LIVE TRADE", "▁▃▅▇▅▃▁", "▲ +12.4%" }, Color3.fromRGB(220, 250, 255), 420, 260, { "◆ 실시간 거래", "▁▃▅▇▅▃▁", "▲ +12.4%" })
	end
	newMapPart(plaza, "MainTradeNPC_Body", Vector3.new(2.2, 3.2, 1.3), CFrame.new(cx, daisTopY + 1.6, mainZ + 1.7), Color3.fromRGB(54, 68, 96), Enum.Material.Metal)
	newMapPart(plaza, "MainTradeNPC_Head", Vector3.new(1.5, 1.5, 1.5), CFrame.new(cx, daisTopY + 3.8, mainZ + 1.7), Color3.fromRGB(255, 215, 160), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball })
	local npcHat = newMapPart(plaza, "MainTradeNPC_Hat", Vector3.new(1.9, 0.45, 1.9), CFrame.new(cx, daisTopY + 4.7, mainZ + 1.7), gold, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	addPointLight(npcHat, gold, 1.4, 14)

	-- ⑧ 큰 간판 (DZ_WorldText = maintrade) + 서울 코너 파일런 4개
	local sign = newMapPart(plaza, "MainTradeSign", Vector3.new(18, 3.2, 0.6), CFrame.new(cx, topY + 30.2, mainZ - 3.5), Color3.fromRGB(10, 12, 22), Enum.Material.Metal, opts)
	sign:SetAttribute("DZ_WorldText", "maintrade")
	addPointLight(sign, cyan, 2.0, 30)
	newMapPart(plaza, "MainTradeSignFrame", Vector3.new(19, 3.9, 0.34), CFrame.new(cx, topY + 30.2, mainZ - 3.95), cyan, Enum.Material.SmoothPlastic, opts).Transparency = 0.25
	for index, corner in ipairs({ { -1, 1 }, { 1, 1 }, { -1, -1 }, { 1, -1 } }) do
		local px = cx + corner[1] * 16.6
		local pz = mainZ + corner[2] * 15.2
		newMapPart(plaza, "MainTradePylon_" .. index, Vector3.new(1.4, 6.2, 1.4), CFrame.new(px, topY + 3.1, pz), steel, Enum.Material.Metal)
		local cap = newMapPart(plaza, "MainTradePylonGlow_" .. index, Vector3.new(1.7, 0.5, 1.7), CFrame.new(px, topY + 6.5, pz), (index % 2 == 1) and cyan or violet, Enum.Material.SmoothPlastic, opts)
		addPointLight(cap, cyan, 1.4, 16)
	end
end

-- ── 🌀 [v8] 붉은 소용돌이 포털 (RedPortal) — 안전구역 반대편(-Z 뒤쪽) · 닿으면 위험구역 입구로 워프! ──
function DZ.buildRedPortal(base, cx, topY, portalZ)
	local folder = Instance.new("Folder")
	folder.Name = "RedPortal"
	folder.Parent = base
	local pz = portalZ
	local steel = Color3.fromRGB(36, 28, 38)
	local deepMetal = Color3.fromRGB(20, 15, 22)
	local red = Color3.fromRGB(255, 55, 65)
	local gold = Color3.fromRGB(255, 150, 90)
	local opts = { canCollide = false, canQuery = false, canTouch = false, castShadow = false }

	-- ① 단상 + 어두운 메탈 아치 프레임
	newMapPart(folder, "RedPortalBase", Vector3.new(19, 0.5, 4.4), CFrame.new(cx, topY + 0.25, pz), deepMetal, Enum.Material.Metal)
	newMapPart(folder, "RedPortalBaseTrim", Vector3.new(19.4, 0.14, 0.5), CFrame.new(cx, topY + 0.53, pz + 2.0), red, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, "RedPortalPostL", Vector3.new(2.2, 16, 2.2), CFrame.new(cx - 7.6, topY + 8, pz), steel, Enum.Material.Metal)
	newMapPart(folder, "RedPortalPostR", Vector3.new(2.2, 16, 2.2), CFrame.new(cx + 7.6, topY + 8, pz), steel, Enum.Material.Metal)
	newMapPart(folder, "RedPortalArch", Vector3.new(17.4, 2.2, 2.4), CFrame.new(cx, topY + 16.4, pz), steel, Enum.Material.Metal)
	newMapPart(folder, "RedPortalArchTop", Vector3.new(10, 1.2, 2.0), CFrame.new(cx, topY + 18.0, pz), deepMetal, Enum.Material.Metal)
	v8Tilt(newMapPart(folder, "RedPortalFinL", Vector3.new(1.2, 4.6, 1.4), CFrame.new(cx - 5.4, topY + 19.6, pz), steel, Enum.Material.Metal), 0, 0, -32)
	v8Tilt(newMapPart(folder, "RedPortalFinR", Vector3.new(1.2, 4.6, 1.4), CFrame.new(cx + 5.4, topY + 19.6, pz), steel, Enum.Material.Metal), 0, 0, 32)
	newMapPart(folder, "RedPortalNeonL", Vector3.new(0.45, 15.2, 0.45), CFrame.new(cx - 6.45, topY + 8, pz + 1.12), red, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, "RedPortalNeonR", Vector3.new(0.45, 15.2, 0.45), CFrame.new(cx + 6.45, topY + 8, pz + 1.12), red, Enum.Material.SmoothPlastic, opts)
	local archNeon = newMapPart(folder, "RedPortalNeonTop", Vector3.new(13.4, 0.45, 0.45), CFrame.new(cx, topY + 15.3, pz + 1.12), red, Enum.Material.SmoothPlastic, opts)
	addPointLight(archNeon, red, 2.4, 30)

	-- ② 반투명 붉은 소용돌이 포털 막 (Touched 로 진입!)
	local membrane = newMapPart(folder, "RedPortalMembrane", Vector3.new(11.6, 13.0, 0.5), CFrame.new(cx, topY + 7.2, pz), Color3.fromRGB(255, 46, 60), Enum.Material.ForceField)
	membrane.Transparency = 0.35
	membrane.CanCollide = false
	membrane.CanQuery = false
	membrane.CastShadow = false
	addPointLight(membrane, red, 3.0, 34)
	local swirl1 = newMapPart(folder, "RedPortalSwirl_1", Vector3.new(9.2, 10.4, 0.22), CFrame.new(cx, topY + 7.2, pz + 0.3), Color3.fromRGB(255, 96, 84), Enum.Material.Neon, opts)
	swirl1.Transparency = 0.5
	v8Tilt(swirl1, 0, 0, 18)
	local swirl2 = newMapPart(folder, "RedPortalSwirl_2", Vector3.new(6.4, 7.2, 0.22), CFrame.new(cx, topY + 7.2, pz + 0.42), Color3.fromRGB(255, 160, 120), Enum.Material.Neon, opts)
	swirl2.Transparency = 0.62
	v8Tilt(swirl2, 0, 0, -22)
	local core = newMapPart(folder, "RedPortalCore", Vector3.new(3.0, 3.0, 0.24), CFrame.new(cx, topY + 7.2, pz + 0.52), Color3.fromRGB(255, 230, 200), Enum.Material.Neon, opts)
	core.Transparency = 0.25
	v8Tilt(core, 0, 0, 45)

	-- ③ 3D 안내판 🌀 위험구역 포털
	local sign = newMapPart(folder, "RedPortalSign", Vector3.new(15, 2.8, 0.5), CFrame.new(cx, topY + 21.6, pz), Color3.fromRGB(28, 10, 14), Enum.Material.SmoothPlastic, opts)
	sign:SetAttribute("DZ_WorldText", "portal")
	addPointLight(sign, red, 1.8, 26)
	newMapPart(folder, "RedPortalSignFrame", Vector3.new(15.8, 3.5, 0.3), CFrame.new(cx, topY + 21.6, pz - 0.4), red, Enum.Material.SmoothPlastic, opts).Transparency = 0.3

	-- ④ 좌우 파일런
	for index, side in ipairs({ -1, 1 }) do
		local label = (side < 0) and "L" or "R"
		local px = cx + side * 10.6
		newMapPart(folder, "RedPortalPylon" .. label, Vector3.new(1.2, 5.2, 1.2), CFrame.new(px, topY + 2.6, pz + 0.4), steel, Enum.Material.Metal)
		local cap = newMapPart(folder, "RedPortalPylonGlow" .. label, Vector3.new(1.5, 0.5, 1.5), CFrame.new(px, topY + 5.4, pz + 0.4), red, Enum.Material.SmoothPlastic, opts)
		addPointLight(cap, red, 1.6, 16)
	end

	DZ.RedPortalPart = membrane
	membrane.Touched:Connect(function(hit)
		DZ.onRedPortalTouched(hit)
	end)
	return membrane
end

-- 🌀 붉은 포털에 플레이어가 닿으면 → 위험구역 입구로 안전하게 워프 (1.5초 쿨다운)
function DZ.onRedPortalTouched(hit)
	if not hit or not hit.Parent then return end
	local player = nil
	for _, p in ipairs(Players:GetPlayers()) do
		local character = p.Character
		if character and (character == hit.Parent or hit.Parent == character) then
			player = p
			break
		end
	end
	if not player then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end
	local now = os.clock()
	if now < (S.PortalCooldown[player] or 0) then return end
	local safeZone = getZonePart("SafeZone")
	if safeZone and not isInsideZone(safeZone, root.Position) then return end
	local dangerZone = getZonePart("DangerZone")
	if not dangerZone then return end
	S.PortalCooldown[player] = now + 1.5
	local fromPos = root.Position
	local topY = dangerZone.Position.Y + dangerZone.Size.Y * 0.5
	local target = Vector3.new(dangerZone.Position.X, topY + 4, dangerZone.Position.Z - dangerZone.Size.Z * 0.5 + 8)
	root.CFrame = CFrame.new(target)
	FxRemote:FireAllClients("warp", fromPos, target, Color3.fromRGB(255, 70, 80))
	notify(player, T(player, "portalDangerEnter"), "warn")
end

-- ── 🎰✨ [v11] 행운 뽑기 부스 (GachaBooth) — 대형 아케이드 8색 스핀 휠 조형물 + 유리 쇼케이스 + 토출구 + 메탈 프레임 ──
--   · 장난감 같은 주황/파랑 네모+공 조형물 → 없앴어요! (노란 조명 블락·Neon 0개, 전부 SmoothPlastic/Metal/Glass)
--   · 8색 분할 원형 휠 패널(45° 간격) + 허브·십자 스포크·포인터 + 유리 진열 쇼케이스 + 캡슐 토출구
function DZ.buildGachaBooth(base, x, topY, z)
	local folder = Instance.new("Folder")
	folder.Name = "GachaBooth"
	folder.Parent = base
	local steel = Color3.fromRGB(48, 54, 64)
	local steelLight = Color3.fromRGB(78, 88, 104)
	local darkSteel = Color3.fromRGB(30, 36, 46)
	local mint = Color3.fromRGB(36, 176, 164)
	local gold = Color3.fromRGB(236, 196, 90)
	local cyan = Color3.fromRGB(64, 196, 190)
	local glass = Color3.fromRGB(160, 222, 238)
	local opts = { canCollide = false, canQuery = false, canTouch = false, castShadow = false }

	-- ① 단상 + 메탈 아치 프레임
	newMapPart(folder, "GachaDais", Vector3.new(14.4, 0.5, 10.0), CFrame.new(x, topY + 0.25, z + 0.4), darkSteel, Enum.Material.Metal)
	newMapPart(folder, "GachaDaisTrim", Vector3.new(14.4, 0.12, 0.4), CFrame.new(x, topY + 0.52, z + 5.2), mint, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, "GachaDaisTrim2", Vector3.new(14.4, 0.12, 0.4), CFrame.new(x, topY + 0.52, z - 4.4), mint, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, "GachaDaisTrimL", Vector3.new(0.4, 0.12, 10.0), CFrame.new(x - 7.0, topY + 0.52, z + 0.4), mint, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, "GachaDaisTrimR", Vector3.new(0.4, 0.12, 10.0), CFrame.new(x + 7.0, topY + 0.52, z + 0.4), mint, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, "GachaPostL", Vector3.new(0.8, 11.2, 0.8), CFrame.new(x - 6.4, topY + 5.6, z - 2.6), steel, Enum.Material.Metal)
	newMapPart(folder, "GachaPostR", Vector3.new(0.8, 11.2, 0.8), CFrame.new(x + 6.4, topY + 5.6, z - 2.6), steel, Enum.Material.Metal)
	newMapPart(folder, "GachaPostCapL", Vector3.new(1.1, 0.45, 1.1), CFrame.new(x - 6.4, topY + 11.4, z - 2.6), mint, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, "GachaPostCapR", Vector3.new(1.1, 0.45, 1.1), CFrame.new(x + 6.4, topY + 11.4, z - 2.6), mint, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, "GachaTopBeam", Vector3.new(13.6, 0.8, 0.9), CFrame.new(x, topY + 11.6, z - 2.6), steel, Enum.Material.Metal)
	newMapPart(folder, "GachaRoofTrim", Vector3.new(12.8, 0.22, 0.45), CFrame.new(x, topY + 11.1, z - 2.15), mint, Enum.Material.SmoothPlastic, opts)
	-- 내부 뒷벽 패널 (휠 뒤 어두운 배경)
	newMapPart(folder, "GachaBackPanel", Vector3.new(12.4, 9.4, 0.35), CFrame.new(x, topY + 5.7, z - 3.05), darkSteel, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })

	-- ② 🎡 대형 8색 분할 원형 스핀 휠 (전면 +Z 를 향하는 세로 원판)
	local wheelY = topY + 6.2
	local wheelZ = z - 2.3
	local wheelColors = {
		Color3.fromRGB(255, 205, 70), Color3.fromRGB(224, 72, 84), Color3.fromRGB(60, 200, 180), Color3.fromRGB(70, 150, 240),
		Color3.fromRGB(150, 110, 240), Color3.fromRGB(250, 150, 60), Color3.fromRGB(140, 220, 90), Color3.fromRGB(240, 110, 180),
	}
	newMapPart(folder, "GachaWheelRim", Vector3.new(0.26, 9.0, 9.0), CFrame.new(x, wheelY, wheelZ - 0.12), steelLight, Enum.Material.Metal, { shape = Enum.PartType.Cylinder, rotation = 90 })
	newMapPart(folder, "GachaWheelBack", Vector3.new(0.5, 8.5, 8.5), CFrame.new(x, wheelY, wheelZ), darkSteel, Enum.Material.Metal, { shape = Enum.PartType.Cylinder, rotation = 90 })
	for index = 1, 8 do
		local midAngle = math.rad((index - 1) * 45 + 22.5)
		local px = x + math.cos(midAngle) * 2.55
		local py = wheelY + math.sin(midAngle) * 2.55
		newMapPart(folder, "GachaWheelSegment_" .. index, Vector3.new(4.55, 2.05, 0.2), CFrame.new(px, py, wheelZ + 0.3), wheelColors[index], Enum.Material.SmoothPlastic, { tiltZ = math.deg(midAngle) + 90 })
	end
	-- 십자 스포크 + 허브 + 포인터
	newMapPart(folder, "GachaWheelSpokeV", Vector3.new(0.22, 8.0, 0.16), CFrame.new(x, wheelY, wheelZ + 0.44), steelLight, Enum.Material.Metal)
	newMapPart(folder, "GachaWheelSpokeH", Vector3.new(8.0, 0.22, 0.16), CFrame.new(x, wheelY, wheelZ + 0.44), steelLight, Enum.Material.Metal)
	newMapPart(folder, "GachaWheelHub", Vector3.new(0.7, 2.3, 2.3), CFrame.new(x, wheelY, wheelZ + 0.42), gold, Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder, rotation = 90 })
	newMapPart(folder, "GachaWheelHubCap", Vector3.new(0.35, 1.1, 1.1), CFrame.new(x, wheelY, wheelZ + 0.72), steel, Enum.Material.Metal, { shape = Enum.PartType.Cylinder, rotation = 90 })
	newMapPart(folder, "GachaWheelPointer", Vector3.new(1.5, 1.5, 0.4), CFrame.new(x, wheelY + 4.95, wheelZ + 0.58), gold, Enum.Material.SmoothPlastic, { tiltZ = 45 })
	-- 휠 바깥 장식 볼트 8개 (금속 링 위)
	for index = 1, 8 do
		local a = math.rad((index - 1) * 45)
		newMapPart(folder, "GachaWheelBolt_" .. index, Vector3.new(0.5, 0.5, 0.5), CFrame.new(x + math.cos(a) * 4.15, wheelY + math.sin(a) * 4.15, wheelZ + 0.22), steelLight, Enum.Material.Metal, { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })
	end

	-- ③ 🪟 유리 진열 쇼케이스 (왼쪽) — 메탈 프레임 + 유리 + 선반 + 캡슐
	local showX = x - 4.4
	local showZ = z + 1.9
	newMapPart(folder, "GachaShowcaseBase", Vector3.new(3.6, 0.8, 2.4), CFrame.new(showX, topY + 0.9, showZ), steel, Enum.Material.Metal)
	for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		newMapPart(folder, "GachaShowcaseFrame_" .. tostring(corner[1]) .. tostring(corner[2]), Vector3.new(0.26, 3.6, 0.26), CFrame.new(showX + corner[1] * 1.62, topY + 3.1, showZ + corner[2] * 1.05), steelLight, Enum.Material.Metal)
	end
	newMapPart(folder, "GachaShowcaseTopFrame", Vector3.new(3.6, 0.24, 2.4), CFrame.new(showX, topY + 4.95, showZ), steel, Enum.Material.Metal)
	newMapPart(folder, "GachaShowcaseGlass", Vector3.new(3.2, 3.3, 2.06), CFrame.new(showX, topY + 3.1, showZ), glass, Enum.Material.Glass, { transparency = 0.58, canCollide = false, canQuery = false, canTouch = false, castShadow = false })
	newMapPart(folder, "GachaShowcaseShelf", Vector3.new(3.1, 0.14, 1.95), CFrame.new(showX, topY + 3.05, showZ), steelLight, Enum.Material.Metal, opts)
	local capsuleColors = { gold, cyan, Color3.fromRGB(240, 110, 180), Color3.fromRGB(140, 220, 90), Color3.fromRGB(255, 150, 80), Color3.fromRGB(150, 110, 240) }
	for index = 1, 6 do
		local row = (index <= 3) and 0 or 1
		local cx2 = showX - 0.9 + ((index - 1) % 3) * 0.9
		local cy2 = (row == 0) and (topY + 2.0) or (topY + 3.65)
		newMapPart(folder, "GachaCapsule_" .. index, Vector3.new(0.62, 0.62, 0.62), CFrame.new(cx2, cy2, showZ + 0.1), capsuleColors[index], Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })
	end
	-- 토출구 (앞쪽 아래 · 경사 트레이)
	newMapPart(folder, "GachaChute", Vector3.new(2.4, 0.18, 1.5), CFrame.new(showX, topY + 1.35, showZ + 1.65), steelLight, Enum.Material.Metal, { tiltZ = 0 })
	newMapPart(folder, "GachaChuteMouth", Vector3.new(1.5, 0.72, 0.24), CFrame.new(showX, topY + 1.05, showZ + 1.24), darkSteel, Enum.Material.SmoothPlastic)
	newMapPart(folder, "GachaChuteTrim", Vector3.new(1.7, 0.1, 0.3), CFrame.new(showX, topY + 1.44, showZ + 1.24), mint, Enum.Material.SmoothPlastic, opts)

	-- ④ 🪙 골드 캡슐 머신 · 💎 보석 캡슐 머신 (정교한 메탈 아케이드 머신 — 유리 돔 + 캡슐 + 손잡이 + 토출구)
	local function buildCapsuleMachine(prefix, mx, mz, bodyColor, domeColor, accentColor, capsuleColor)
		newMapPart(folder, prefix .. "Base", Vector3.new(2.7, 1.0, 2.1), CFrame.new(mx, topY + 1.0, mz), steel, Enum.Material.Metal)
		newMapPart(folder, prefix .. "Machine", Vector3.new(2.3, 3.5, 1.8), CFrame.new(mx, topY + 3.25, mz), bodyColor, Enum.Material.Metal)
		newMapPart(folder, prefix .. "MachineTrim", Vector3.new(2.4, 0.22, 1.9), CFrame.new(mx, topY + 4.95, mz), accentColor, Enum.Material.SmoothPlastic, opts)
		newMapPart(folder, prefix .. "Dome", Vector3.new(2.0, 2.0, 2.0), CFrame.new(mx, topY + 5.95, mz), domeColor, Enum.Material.Glass, { shape = Enum.PartType.Ball, transparency = 0.5, canCollide = false, castShadow = false })
		for ci = 1, 3 do
			local ca = math.rad(ci * 120 + 20)
			newMapPart(folder, prefix .. "Capsule_" .. ci, Vector3.new(0.5, 0.5, 0.5), CFrame.new(mx + math.cos(ca) * 0.42, topY + 5.72 + (ci % 2) * 0.16, mz + math.sin(ca) * 0.42), capsuleColor, Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })
		end
		newMapPart(folder, prefix .. "Window", Vector3.new(1.7, 1.15, 0.14), CFrame.new(mx, topY + 3.75, mz + 0.94), glass, Enum.Material.Glass, { transparency = 0.5, canCollide = false, castShadow = false })
		newMapPart(folder, prefix .. "Label", Vector3.new(1.8, 0.5, 0.12), CFrame.new(mx, topY + 4.62, mz + 0.94), accentColor, Enum.Material.SmoothPlastic, opts)
		newMapPart(folder, prefix .. "Knob", Vector3.new(0.22, 0.85, 0.85), CFrame.new(mx, topY + 2.9, mz + 1.0), gold, Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder })
		newMapPart(folder, prefix .. "KnobArm", Vector3.new(0.18, 0.22, 0.95), CFrame.new(mx, topY + 2.9, mz + 1.02), gold, Enum.Material.SmoothPlastic, opts)
		newMapPart(folder, prefix .. "Slot", Vector3.new(1.1, 0.42, 0.28), CFrame.new(mx, topY + 2.05, mz + 0.95), darkSteel, Enum.Material.SmoothPlastic)
		newMapPart(folder, prefix .. "SlotTrim", Vector3.new(1.3, 0.1, 0.32), CFrame.new(mx, topY + 2.3, mz + 0.95), accentColor, Enum.Material.SmoothPlastic, opts)
		newMapPart(folder, prefix .. "CoinSlot", Vector3.new(0.36, 0.12, 0.1), CFrame.new(mx + 0.62, topY + 3.1, mz + 0.95), darkSteel, Enum.Material.SmoothPlastic, opts)
		newMapPart(folder, prefix .. "FootTrim", Vector3.new(2.6, 0.16, 2.0), CFrame.new(mx, topY + 0.62, mz), steelLight, Enum.Material.Metal, opts)
	end
	buildCapsuleMachine("GachaGold", x - 0.6, z + 2.5, Color3.fromRGB(84, 66, 30), gold, gold, Color3.fromRGB(255, 232, 150))
	buildCapsuleMachine("GachaGem", x + 3.4, z + 2.5, Color3.fromRGB(26, 68, 92), cyan, cyan, Color3.fromRGB(150, 240, 255))

	-- ⑤ 간판 (DZ_WorldText = gacha) + 상호작용 카운터 (E → 뽑기 탭)
	local sign = newMapPart(folder, "GachaSign", Vector3.new(11.6, 2.6, 0.4), CFrame.new(x, topY + 13.6, z + 0.4), Color3.fromRGB(24, 28, 42), Enum.Material.SmoothPlastic, opts)
	sign:SetAttribute("DZ_WorldText", "gacha")
	addPointLight(sign, gold, 2.0, 24)
	newMapPart(folder, "GachaSignFrame", Vector3.new(12.4, 3.2, 0.3), CFrame.new(x, topY + 13.6, z + 0.15), mint, Enum.Material.SmoothPlastic, opts).Transparency = 0.3
	local booth = newMapPart(folder, "GachaBoothFront", Vector3.new(9.0, 1.3, 1.4), CFrame.new(x, topY + 1.15, z + 4.55), steel, Enum.Material.Metal)
	newMapPart(folder, "GachaBoothFrontTrim", Vector3.new(9.2, 0.16, 1.6), CFrame.new(x, topY + 1.86, z + 4.55), mint, Enum.Material.SmoothPlastic, opts)
	newMapPart(folder, "GachaBoothFrontPanel", Vector3.new(6.4, 0.5, 0.12), CFrame.new(x, topY + 1.32, z + 5.28), darkSteel, Enum.Material.SmoothPlastic, opts)
	DZ.addPrompt(booth, "openShop", "gacha", "뽑기 열기", "Open Gacha", "🎰 행운 뽑기", "🎰 Lucky Gacha", 8)
	return booth
end

-- ══════════════════════════════════════════════════════════════════════
-- 🛠 [v9] 도구 상자(Toolbox) 고퀄 건물 연동 — Workspace.CustomBuildings 폴더
--   · 서버 시작 시 Workspace 에 CustomBuildings 폴더가 없으면 빈 폴더를 자동 생성!
--   · 사용자가 도구 상자에서 꺼낸 고퀄 건물을 CustomBuildings 안에 넣고 이름에
--     Exchange / Shop / GemShop / Gacha 를 포함시키면 →
--     그 건물(PrimaryPart 또는 BasePart)에 E 키 ProximityPrompt 를 자동으로 달아
--     거래소·상점·뽑기 기능이 그대로 작동! 자동 블록 건물은 중복으로 짓지 않아요.
--   · CustomBuildings 가 비어 있으면 기존 자동 건물이 그대로 나옴.
-- ══════════════════════════════════════════════════════════════════════
DZ.CustomBuildingKinds = {
	{ Key = "gemshop", Keywords = { "gemshop", "gem shop", "gem_shop", "gem", "보석" } },
	{ Key = "gacha", Keywords = { "gacha", "뽑기", "capsule" } },
	{ Key = "exchange", Keywords = { "exchange", "거래소" } },
	{ Key = "shop", Keywords = { "shop", "store", "market", "상점" } },
}
DZ.CustomWatcherFolder = nil

function DZ.ensureCustomBuildingsFolder()
	local folder = Workspace:FindFirstChild("CustomBuildings")
	if folder then
		return folder
	end
	folder = Instance.new("Folder")
	folder.Name = "CustomBuildings"
	folder.Parent = Workspace
	return folder
end

function DZ.customKindFromName(nameText)
	local lower = string.lower(tostring(nameText or ""))
	for _, def in ipairs(DZ.CustomBuildingKinds) do
		for _, keyword in ipairs(def.Keywords) do
			if string.find(lower, keyword, 1, true) then
				return def.Key
			end
		end
	end
	return nil
end

function DZ.detectCustomBuildingKind(building)
	if not building then return nil end
	local direct = DZ.customKindFromName(building.Name)
	if direct then return direct end
	local ok, descendants = pcall(function()
		return building:GetDescendants()
	end)
	if ok and type(descendants) == "table" then
		for _, item in ipairs(descendants) do
			local kind = DZ.customKindFromName(item.Name)
			if kind then return kind end
		end
	end
	return nil
end

function DZ.pickCustomPromptPart(building)
	if not building then return nil end
	if building:IsA("BasePart") then return building end
	local primary = building.PrimaryPart
	if primary and primary:IsA("BasePart") then return primary end
	local ok, descendants = pcall(function()
		return building:GetDescendants()
	end)
	if not ok or type(descendants) ~= "table" then return nil end
	local best, bestVolume, first = nil, -1, nil
	for _, item in ipairs(descendants) do
		if item:IsA("BasePart") then
			if not first then first = item end
			local size = item.Size or Vector3.new(1, 1, 1)
			local volume = math.abs(size.X * size.Y * size.Z)
			if volume > bestVolume then
				best, bestVolume = item, volume
			end
		end
	end
	return best or first
end

-- 커스텀 건물에 맞는 E 프롬프트를 달아줌 (이미 달려 있으면 중복으로 달지 않음)
function DZ.bindCustomBuilding(building, kind)
	if not building or not building.Parent then return nil end
	kind = kind or DZ.detectCustomBuildingKind(building)
	if not kind then return nil end
	local part = DZ.pickCustomPromptPart(building)
	if not part then return nil end
	local existing = part:FindFirstChild("DZ_Prompt")
	if existing then return existing end
	building:SetAttribute("DZ_CustomKind", kind)
	part:SetAttribute("DZ_CustomKind", kind)
	local prompt = nil
	if kind == "exchange" then
		prompt = DZ.addPrompt(part, "openExchange", "", "거래소 열기", "Open Exchange", "🏛️ 중앙 거래소", "🏛️ Exchange Hall", 14)
		S.ExchangeDeskPart = part
	elseif kind == "shop" then
		prompt = DZ.addPrompt(part, "openShop", "upgrades", "상점 열기", "Open Shop", "🪙 코인 · 무기 상점", "🪙 Coin & Weapon Shop", 12)
		S.ShopBoothPart = part
	elseif kind == "gemshop" then
		prompt = DZ.addPrompt(part, "openShop", "gems", "상점 열기", "Open Shop", "💎 보석 상점", "💎 Gem Shop", 12)
		S.GemShopBoothPart = part
	elseif kind == "gacha" then
		prompt = DZ.addPrompt(part, "openShop", "gacha", "뽑기 열기", "Open Gacha", "🎰 행운 뽑기", "🎰 Lucky Gacha", 12)
		S.GachaBoothPart = part
	end
	if prompt then
		prompt:SetAttribute("DZ_CustomBuilding", true)
	end
	return prompt
end

-- Workspace.CustomBuildings 안의 모든 커스텀 건물을 스캔해서 kind → { Building, Part } 맵으로 반환
function DZ.bindCustomBuildings(folder)
	folder = folder or DZ.ensureCustomBuildingsFolder()
	local bound = {}
	if not folder then return bound end
	for _, child in ipairs(folder:GetChildren()) do
		local okKind, kind = pcall(DZ.detectCustomBuildingKind, child)
		if okKind and kind then
			local promptPart = nil
			pcall(function()
				local prompt = DZ.bindCustomBuilding(child, kind)
				if prompt and prompt.Parent then promptPart = prompt.Parent end
			end)
			-- 프롬프트를 실제로 달 수 있었던 건물만 '커스텀 건물 있음'으로 인정 (빈 모델이면 자동 건물 유지)
			if promptPart and not bound[kind] then
				bound[kind] = { Building = child, Part = promptPart }
			end
		end
	end
	-- 플레이 중에 CustomBuildings 에 건물을 새로 넣어도 자동으로 프롬프트가 달리게!
	if DZ.CustomWatcherFolder ~= folder then
		DZ.CustomWatcherFolder = folder
		folder.ChildAdded:Connect(function(child)
			task.spawn(function()
				task.wait(0.4)
				if child and child.Parent == folder then
					local ok, kind = pcall(DZ.detectCustomBuildingKind, child)
					if ok and kind then
						pcall(DZ.bindCustomBuilding, child, kind)
					end
				end
			end)
		end)
	end
	return bound
end

local function buildSafeBase(mapFolder, safeZone, customKinds)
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
	local wallColor = Color3.fromRGB(48, 54, 64)
	local trimColor = Color3.fromRGB(36, 176, 164)
	local gateHalf = 6.5   -- 출입구 반폭

	-- 1) 펜스(울타리) — 뒤/좌/우 벽 + 앞쪽은 가운데 출입구(gateHalf*2)를 비워 둠
	newMapPart(base, "Fence_Back", Vector3.new(safeZone.Size.X + wallT, wallH, wallT), CFrame.new(cx, wallY, cz - halfZ), wallColor, Enum.Material.SmoothPlastic)
	newMapPart(base, "Fence_Left", Vector3.new(wallT, wallH, safeZone.Size.Z), CFrame.new(cx - halfX, wallY, cz), wallColor, Enum.Material.SmoothPlastic)
	newMapPart(base, "Fence_Right", Vector3.new(wallT, wallH, safeZone.Size.Z), CFrame.new(cx + halfX, wallY, cz), wallColor, Enum.Material.SmoothPlastic)
	local frontSegment = (safeZone.Size.X - gateHalf * 2) / 2
	local frontOffset = gateHalf + frontSegment / 2
	newMapPart(base, "Fence_FrontLeft", Vector3.new(frontSegment, wallH, wallT), CFrame.new(cx - frontOffset, wallY, cz + halfZ), wallColor, Enum.Material.SmoothPlastic)
	newMapPart(base, "Fence_FrontRight", Vector3.new(frontSegment, wallH, wallT), CFrame.new(cx + frontOffset, wallY, cz + halfZ), wallColor, Enum.Material.SmoothPlastic)

	-- 펜스 위 초록 네온 테두리 (분위기)
	local trimY = topY + wallH + 0.15
	newMapPart(base, "Trim_Back", Vector3.new(safeZone.Size.X + wallT, 0.32, wallT + 0.15), CFrame.new(cx, trimY, cz - halfZ), trimColor, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	newMapPart(base, "Trim_Left", Vector3.new(wallT + 0.15, 0.32, safeZone.Size.Z), CFrame.new(cx - halfX, trimY, cz), trimColor, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	newMapPart(base, "Trim_Right", Vector3.new(wallT + 0.15, 0.32, safeZone.Size.Z), CFrame.new(cx + halfX, trimY, cz), trimColor, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	newMapPart(base, "Trim_FrontLeft", Vector3.new(frontSegment, 0.32, wallT + 0.15), CFrame.new(cx - frontOffset, trimY, cz + halfZ), trimColor, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	newMapPart(base, "Trim_FrontRight", Vector3.new(frontSegment, 0.32, wallT + 0.15), CFrame.new(cx + frontOffset, trimY, cz + halfZ), trimColor, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })

	-- 2) ⚔️ 위험구역 입구 네온 아치 게이트 (PvP · 약탈 · 보물 창고 지역으로!)
	local gateZ = cz + halfZ
	local gateColor = Color3.fromRGB(36, 176, 164)
	local gatePostColor = Color3.fromRGB(48, 54, 64)
	newMapPart(base, "GatePostL", Vector3.new(1.4, 11, 1.4), CFrame.new(cx - gateHalf, topY + 5.5, gateZ), gatePostColor, Enum.Material.Metal, { castShadow = false })
	newMapPart(base, "GatePostR", Vector3.new(1.4, 11, 1.4), CFrame.new(cx + gateHalf, topY + 5.5, gateZ), gatePostColor, Enum.Material.Metal, { castShadow = false })
	local gateArch = newMapPart(base, "GateArch", Vector3.new(gateHalf * 2 + 1.4, 1.3, 1.6), CFrame.new(cx, topY + 11.5, gateZ), gateColor, Enum.Material.SmoothPlastic, { castShadow = false })
	addPointLight(gateArch, gateColor, 2.6, 28)
	local gateSign = newMapPart(base, "GateSign", Vector3.new(11, 2.0, 0.4), CFrame.new(cx, topY + 14.3, gateZ), Color3.fromRGB(20, 26, 42), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	gateSign:SetAttribute("DZ_WorldText", "gate")

	-- 게이트 → 위험구역 사이 '구역 밖' 바닥에 안내 화살표
	local arrowColor = Color3.fromRGB(255, 190, 70)
	for index = 1, 3 do
		local arrowZ = gateZ + 2.4 + (index - 1) * 4.2
		newMapPart(base, "PathArrow_" .. index, Vector3.new(4.0, 0.2, 1.6), CFrame.new(cx, 0.15, arrowZ), arrowColor, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	end

	-- 2-2) ✨ [v8] 광장 바닥 고퀄 업그레이드 — 어두운 메탈 타일 보도블록 패드 + 중앙 2단 원형 단상 + 길목 유도등
	local tileA = Color3.fromRGB(40, 46, 56)
	local tileB = Color3.fromRGB(50, 56, 68)
	local tileFloorOpts = { canCollide = false, canQuery = false, canTouch = false, castShadow = false }
	local tileIndex = 0
	for ix = -4, 4 do
		for iz = -4, 4 do
			local tx = cx + ix * 13
			local tz = cz + iz * 13
			if math.abs(tx - cx) <= halfX - 4 and math.abs(tz - cz) <= halfZ - 4 then
				tileIndex = tileIndex + 1
				newMapPart(base, "PlazaTile_" .. tileIndex, Vector3.new(12.2, 0.06, 12.2), CFrame.new(tx, topY + 0.03, tz), ((ix + iz) % 2 == 0) and tileA or tileB, Enum.Material.DiamondPlate, tileFloorOpts)
			end
		end
	end
	-- 중앙 스폰 2단 원형 단상 (메탈 + 청록 림)
	newMapPart(base, "SpawnDaisLower", Vector3.new(0.4, 16, 16), CFrame.new(cx, topY + 0.2, cz), Color3.fromRGB(48, 54, 64), Enum.Material.Metal, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
	newMapPart(base, "SpawnDaisUpper", Vector3.new(0.4, 11.5, 11.5), CFrame.new(cx, topY + 0.6, cz), Color3.fromRGB(56, 62, 74), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
	v8NeonRing(base, "SpawnDaisRimLower", cx, cz, topY + 0.43, 8.0, 20, 0.5, Color3.fromRGB(36, 176, 164))
	v8NeonRing(base, "SpawnDaisRimUpper", cx, cz, topY + 0.83, 5.75, 16, 0.42, Color3.fromRGB(70, 225, 240))
	local spawnDaisTop = topY + 0.8

	-- 주요 길목 유도등 바닥 패널 (게이트 → 무료 상자 → 스폰 → 좌우 시설)
	local guideColor = Color3.fromRGB(36, 176, 164)
	local guideOpts = { canCollide = false, canQuery = false, canTouch = false, castShadow = false }
	local guideSpots = {
		{ cx, cz + 47 }, { cx, cz + 39 }, { cx, cz + 31 }, { cx, cz + 23 },
		{ cx - 13, cz - 6 }, { cx - 25, cz - 14 }, { cx + 13, cz - 6 }, { cx + 25, cz - 14 },
	}
	for index, spot in ipairs(guideSpots) do
		local panel = newMapPart(base, "GuidePanel_" .. index, Vector3.new(2.4, 0.08, 1.5), CFrame.new(spot[1], topY + 0.09, spot[2]), guideColor, Enum.Material.SmoothPlastic, guideOpts)
		panel.Transparency = 0.15
		if index % 2 == 1 then
			addPointLight(panel, guideColor, 0.8, 10)
		end
	end

	-- 🛠 [v9] 도구 상자(Toolbox) 커스텀 건물이 있으면 그 종류의 자동 블록 건물은 중복으로 짓지 않아요!
	local customExchange = customKinds and customKinds.exchange
	local customShop = customKinds and customKinds.shop
	local customGemShop = customKinds and customKinds.gemshop
	local customGacha = customKinds and customKinds.gacha

	-- 🛠 [v12.1] 커스텀 건물이 SafeZone 광장 바깥(또는 DangerZone)에 놓여 있으면 안전구역 기본 자리로 자동 정렬!
	local function snapCustomIfOutside(entry, targetX, targetZ)
		if not entry or not entry.Building or not entry.Part then return end
		local building = entry.Building
		local pos = entry.Part.Position
		local insideSafe = math.abs(pos.X - cx) <= (halfX - 8) and math.abs(pos.Z - cz) <= (halfZ - 8) and math.abs(pos.Y - topY) <= 25
		if insideSafe then return end
		-- 모델 내 모든 BasePart 고정(Anchored) + 바운딩 박스 바닥을 topY 에 딱 맞춰 이동
		pcall(function()
			if building:IsA("Model") then
				for _, d in ipairs(building:GetDescendants()) do
					if d:IsA("BasePart") then d.Anchored = true end
				end
				local cf, sz = building:GetBoundingBox()
				local pivot = building:GetPivot()
				local bottomOffset = pivot.Position.Y - (cf.Position.Y - sz.Y * 0.5)
				local delta = Vector3.new(targetX, topY + bottomOffset, targetZ) - pivot.Position
				building:PivotTo(pivot + delta)
			elseif building:IsA("BasePart") then
				building.Anchored = true
				building.CFrame = CFrame.new(targetX, topY + building.Size.Y * 0.5, targetZ)
			end
		end)
	end
	snapCustomIfOutside(customExchange, cx - 41, cz - 26)
	snapCustomIfOutside(customShop, cx + 38, cz - 18)
	snapCustomIfOutside(customGemShop, cx + 38, cz - 42)
	snapCustomIfOutside(customGacha, cx + 38, cz + 8)

	-- 3) 🏛️✨ [v8] 대형 메인 거래소 건물 + 4) 홀로그램 거래소 — (커스텀 Exchange 건물이 있으면 생략)
	if not customExchange then
		DZ.buildMainTradePlaza(base, cx, topY, cz)
		DZ.buildExchangeHall(base, cx - 41, topY, cz - 26)
	end

	-- 5) 🪙 코인·무기 상점 (오른쪽 앞) / 💎 보석 상점 (오른쪽 뒤) — 차콜 + 민트 고퀄 부스
	if not customShop then
		local shopX, shopZ = cx + 38, cz - 18
		S.ShopBoothPart = DZ.buildShopBoothPlaza(base, "Shop", shopX, shopZ, topY, {
			Body = Color3.fromRGB(48, 54, 64), Trim = Color3.fromRGB(36, 176, 164), Roof = Color3.fromRGB(38, 44, 54),
			Post = Color3.fromRGB(92, 100, 114), SignBg = Color3.fromRGB(24, 30, 40), NpcBody = Color3.fromRGB(36, 176, 164),
		}, "shop")
		-- [1차 수정] 가까이 가서 E 키(터치)를 눌러야 상점이 열려요 (자동으로 열리지 않음!)
		DZ.addPrompt(S.ShopBoothPart, "openShop", "upgrades", "상점 열기", "Open Shop", "🪙 코인 · 무기 상점", "🪙 Coin & Weapon Shop", 8)
	end

	if not customGemShop then
		local gemShopX, gemShopZ = cx + 38, cz - 42
		S.GemShopBoothPart = DZ.buildShopBoothPlaza(base, "GemShop", gemShopX, gemShopZ, topY, {
			Body = Color3.fromRGB(48, 54, 64), Trim = Color3.fromRGB(64, 196, 186), Roof = Color3.fromRGB(34, 42, 52),
			Post = Color3.fromRGB(100, 140, 140), SignBg = Color3.fromRGB(16, 26, 34), NpcBody = Color3.fromRGB(64, 190, 200),
		}, "gemshop")
		DZ.addPrompt(S.GemShopBoothPart, "openShop", "gems", "상점 열기", "Open Shop", "💎 보석 상점", "💎 Gem Shop", 8)
	end

	-- 6) 🎰 행운 뽑기 부스 (Gold 캡슐 머신 + Gem 캡슐 머신 — E 로 뽑기 탭 열기) — (커스텀 Gacha 가 있으면 생략)
	if not customGacha then
		S.GachaBoothPart = DZ.buildGachaBooth(base, cx + 38, topY, cz + 8)
	end

	-- 7) 🏆 랭킹판 2종 — 뒤쪽 펜스 벽 좌우 (왼쪽: 부자 순위 · 오른쪽: 수배/현상금 순위)
	local boardZ = cz - halfZ + 1.6
	RankingBoard = DZ.buildRankBoardPlaza(base, "RankingBoard", cx - 44, topY, boardZ, 15, 7.6, "cash")
	S.BountyBoard = DZ.buildRankBoardPlaza(base, "BountyBoard", cx + 44, topY, boardZ, 15, 7.6, "bounty")

	-- 8) 💚 힐링 패드 (올라서 있으면 체력이 서서히 회복!)
	local healX = cx - 36
	local healZ = cz + 12
	HealPad = newMapPart(base, "HealPad", Vector3.new(5, 0.2, 5), CFrame.new(healX, topY + 0.1, healZ), Color3.fromRGB(80, 255, 160), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	HealPad:SetAttribute("DZ_WorldText", "heal")
	addPointLight(HealPad, Color3.fromRGB(80, 255, 160), 2.0, 16)
	newMapPart(base, "HealPadRim", Vector3.new(5.8, 0.12, 5.8), CFrame.new(healX, topY + 0.05, healZ), Color3.fromRGB(20, 90, 55), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })

	-- 9) 🎁 무료 보급 상자 (3분 쿨다운 · 가까이 가서 E 키/터치(ProximityPrompt)로 직접 받기! 자동 수령 아님)
	local chestX, chestZ = cx, cz + 13
	newMapPart(base, "FreeChestPedestal", Vector3.new(4.4, 0.5, 4.4), CFrame.new(chestX, topY + 0.25, chestZ), Color3.fromRGB(60, 54, 96), Enum.Material.Slate)
	newMapPart(base, "FreeChestPedestalTrim", Vector3.new(4.9, 0.14, 4.9), CFrame.new(chestX, topY + 0.5, chestZ), Color3.fromRGB(255, 205, 70), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	local chest = newMapPart(base, "FreeChest", Vector3.new(2.6, 2.0, 2.0), CFrame.new(chestX, topY + 1.55, chestZ), Color3.fromRGB(255, 190, 60), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	chest:SetAttribute("DZ_WorldText", "freechest")
	S.FreeChestPart = chest
	newMapPart(base, "FreeChestLid", Vector3.new(2.8, 0.5, 2.2), CFrame.new(chestX, topY + 2.75, chestZ), Color3.fromRGB(120, 60, 20), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "FreeChestBand", Vector3.new(0.5, 2.1, 2.1), CFrame.new(chestX, topY + 1.55, chestZ), Color3.fromRGB(255, 240, 150), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	addPointLight(chest, Color3.fromRGB(255, 205, 80), 2.6, 20)
	DZ.addPrompt(S.FreeChestPart, "freeChest", "", "무료 보상 받기", "Claim Free Reward", "🎁 무료 보급 상자", "🎁 Free Supply Chest", 8)

	-- 10) 가로등 4개 (포인트라이트) — 시설과 겹치지 않는 네 모서리
	local lampPositions = {
		{ x = cx - 30, z = cz + 24 },
		{ x = cx + 30, z = cz + 24 },
		{ x = cx - 30, z = cz - 4 },
		{ x = cx + 30, z = cz - 4 },
	}
	for index, lamp in ipairs(lampPositions) do
		newMapPart(base, "LampPole_" .. index, Vector3.new(0.45, 8, 0.45), CFrame.new(lamp.x, topY + 4, lamp.z), Color3.fromRGB(30, 36, 52), Enum.Material.Metal)
		local head = newMapPart(base, "LampHead_" .. index, Vector3.new(1.5, 0.55, 1.5), CFrame.new(lamp.x, topY + 8.2, lamp.z), Color3.fromRGB(255, 236, 180), Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
		addPointLight(head, Color3.fromRGB(255, 232, 170), 2.4, 24)
	end

	-- 11) 벤치 2개 (게이트로 가는 길 양옆)
	local benchSeatColor = Color3.fromRGB(120, 86, 58)
	newMapPart(base, "Bench1_Seat", Vector3.new(1.8, 0.4, 5.2), CFrame.new(cx - 9, topY + 1.2, cz + 22), benchSeatColor, Enum.Material.WoodPlanks)
	newMapPart(base, "Bench1_Back", Vector3.new(0.4, 1.5, 5.2), CFrame.new(cx - 9.6, topY + 1.9, cz + 22), benchSeatColor, Enum.Material.WoodPlanks)
	newMapPart(base, "Bench2_Seat", Vector3.new(1.8, 0.4, 5.2), CFrame.new(cx + 9, topY + 1.2, cz + 22), benchSeatColor, Enum.Material.WoodPlanks)
	newMapPart(base, "Bench2_Back", Vector3.new(0.4, 1.5, 5.2), CFrame.new(cx + 9.6, topY + 1.9, cz + 22), benchSeatColor, Enum.Material.WoodPlanks)

	-- 12) 스폰 자리 네온 링 장식 (중앙 2단 단상 위 = 스폰 위치)
	local ringColor = Color3.fromRGB(36, 176, 164)
	local ringY = spawnDaisTop + 0.07
	newMapPart(base, "SpawnRing_N", Vector3.new(7.6, 0.12, 0.5), CFrame.new(cx, ringY, cz + 3.6), ringColor, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "SpawnRing_S", Vector3.new(7.6, 0.12, 0.5), CFrame.new(cx, ringY, cz - 3.6), ringColor, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "SpawnRing_W", Vector3.new(0.5, 0.12, 7.6), CFrame.new(cx - 3.6, ringY, cz), ringColor, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "SpawnRing_E", Vector3.new(0.5, 0.12, 7.6), CFrame.new(cx + 3.6, ringY, cz), ringColor, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })

	-- 13) 장식 상자 더미 (보석 상점 옆)
	local crateColor = Color3.fromRGB(150, 108, 66)
	newMapPart(base, "DecorCrate_1", Vector3.new(2.4, 2.4, 2.4), CFrame.new(cx + 25, topY + 1.2, cz + 2), crateColor, Enum.Material.WoodPlanks)
	newMapPart(base, "DecorCrate_2", Vector3.new(1.8, 1.8, 1.8), CFrame.new(cx + 25, topY + 3.3, cz + 2), crateColor, Enum.Material.WoodPlanks)

	-- 14) 🌀 [v8] 붉은 소용돌이 포털 — 안전구역 반대편(-Z 뒤쪽, 메인 거래소 뒤편) · 닿으면 위험구역 입구로 워프!
	DZ.buildRedPortal(base, cx, topY, cz - halfZ + 8)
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
			local beacon = newMapPart(beaconsFolder, "Beacon_" .. index, Vector3.new(1.2, 12, 1.2), CFrame.new(bx, topY + 6, bz), item.color, Enum.Material.SmoothPlastic, { castShadow = false })
			addPointLight(beacon, item.color, 2.2, 22)
			local cap = newMapPart(beaconsFolder, "BeaconCap_" .. index, Vector3.new(1.8, 0.6, 1.8), CFrame.new(bx, topY + 12.3, bz), item.color, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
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
		local cap = newMapPart(obstacles, "BoundaryStakeCap_" .. index, Vector3.new(0.65, 0.4, 0.65), CFrame.new(x, topY + 2.7, z), stakeCapColor, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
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
	newMapPart(structures, "SupplyPlatformEdge_N", Vector3.new(12.3, 0.14, 0.5), CFrame.new(centerX, topY + SUPPLY_PLATFORM_HEIGHT + 0.05, centerZ - 5.85), goldEdge, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	newMapPart(structures, "SupplyPlatformEdge_S", Vector3.new(12.3, 0.14, 0.5), CFrame.new(centerX, topY + SUPPLY_PLATFORM_HEIGHT + 0.05, centerZ + 5.85), goldEdge, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	newMapPart(structures, "SupplyPlatformEdge_W", Vector3.new(0.5, 0.14, 12.3), CFrame.new(centerX - 5.85, topY + SUPPLY_PLATFORM_HEIGHT + 0.05, centerZ), goldEdge, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	newMapPart(structures, "SupplyPlatformEdge_E", Vector3.new(0.5, 0.14, 12.3), CFrame.new(centerX + 5.85, topY + SUPPLY_PLATFORM_HEIGHT + 0.05, centerZ), goldEdge, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	for index, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local cornerPost = newMapPart(structures, "SupplyPost_" .. index, Vector3.new(0.4, 1.3, 0.4), CFrame.new(centerX + corner[1] * 5.6, topY + SUPPLY_PLATFORM_HEIGHT + 0.65, centerZ + corner[2] * 5.6), goldEdge, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
		addPointLight(cornerPost, goldEdge, 1.4, 14)
	end
end

-- ── 스폰 위치 보정: 모든 SpawnLocation 을 SafeZone 한가운데(광장 내부)로 옮김 ──
local function ensureSafeSpawnLocation(safeZone)
	if not safeZone then return end
	local topY = safeZone.Position.Y + safeZone.Size.Y * 0.5
	local spawnPosition = Vector3.new(safeZone.Position.X, topY + 1.5, safeZone.Position.Z)
	local foundAny = false
	for _, child in ipairs(Workspace:GetChildren()) do
		if child:IsA("SpawnLocation") then
			foundAny = true
			-- [v9] 구역 밖·가장자리 어디에 있든 항상 광장 정중앙으로 고정!
			child.Anchored = true
			child.CanCollide = true
			child.Position = spawnPosition
			pcall(function()
				child.Neutral = true
				child.Enabled = true
			end)
		end
	end
	if not foundAny then
		-- SpawnLocation 이 아예 없으면 광장 중앙에 하나 만들어 줌
		local spawnPart = Instance.new("SpawnLocation")
		spawnPart.Name = "SpawnLocation"
		spawnPart.Anchored = true
		spawnPart.Size = Vector3.new(6, 1, 6)
		spawnPart.Position = spawnPosition
		spawnPart.Parent = Workspace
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
	-- 🏰 [v11] 개인 기지 슬롯(12곳)까지 외곽 성벽·산맥이 절대 겹치지 않도록 반지름을 넓힘
	--   (성벽 조각 반길이·감시탑까지 감안해 여유 48스터드)
	for _, basePos in ipairs(DZ.BaseSlotPositions) do
		local bdx = basePos.x - centerX
		local bdz = basePos.z - centerZ
		local baseReach = math.sqrt(bdx * bdx + bdz * bdz) + DZ.BaseConfig.HalfSize * 2.0 + 48
		if baseReach > innerRadius then
			innerRadius = baseReach
		end
	end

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
		local beacon = newMapPart(wallFolder, "WatchTowerLight_" .. index, Vector3.new(1.6, 1.6, 1.6), CFrame.new(tx, baseY + 18.2, tz), towerLightColor, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
		addPointLight(beacon, towerLightColor, 1.6, 36)
	end

	-- 4) [v8] 소나무 숲 제거 — 사용자 요청: 나무를 모두 빼고 시야가 탁 트이게! (성벽 · 감시탑 · 산맥만 유지)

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
		S.BountyBoard = nil
		S.ExchangeBoard = nil
		HealPad = nil
		SupplyPlatform = nil
		S.ShopBoothPart = nil
		S.GemShopBoothPart = nil
		S.ExchangeDeskPart = nil
		S.GachaBoothPart = nil
		S.FreeChestPart = nil
		DZ.resetPlayerBases()   -- 🏰 [2차] 기존 기지 슬롯 참조 정리
		if not safeZone and not dangerZone then
			warn("[위험구역] SafeZone / DangerZone 파트가 없어 자동 맵 건축을 건너뜁니다.")
			return
		end
		-- 🛠 [v9] 도구 상자 고퀄 건물(CustomBuildings) 확인 — 있으면 자동 블록 건물은 건너뛰고 그 건물에 E 프롬프트!
		local customFolder = DZ.ensureCustomBuildingsFolder()
		local customKinds = DZ.bindCustomBuildings(customFolder)
		local mapFolder = Instance.new("Folder")
		mapFolder.Name = "GeneratedMap"
		mapFolder.Parent = Workspace
		GeneratedMap = mapFolder
		if safeZone then
			buildSafeBase(mapFolder, safeZone, customKinds)
		end
		if dangerZone then
			buildDangerStructures(mapFolder, dangerZone, safeZone)
		end
		if safeZone or dangerZone then
			DZ.buildPlayerBases(mapFolder)   -- 🏰 [2차] 개인 기지 슬롯 6곳 발판 + 안내판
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
-- ⚔️🔫 8. 무기 — 위험구역에 들어가면 '장착 무기' 지급, 나가면 회수
--    · 검 4단계(약탈용 검 → 강철 검 → 사이버 블레이드 → 황금 대검)
--    · [1차] 권총 · 돌격소총 · 수류탄 + 💎 보석 전용 전설 무기 (폭풍 권총 · 레이저 소총 · 천둥 수류탄)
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

-- 검 + 총기 + 수류탄 툴을 모두 "무기 툴" 로 취급
local function isWeaponTool(instance)
	if isSwordTool(instance) then
		return true
	end
	if instance and instance:IsA("Tool") and instance:GetAttribute("DZ_Weapon") ~= nil then
		return true
	end
	return false
end

-- 🔧 [1차 수정] 무기 조립 도우미 — 여러 파트를 WeldConstraint 로 Handle 에 결합
--   (조명(Neon)막대가 아니라 손잡이+코등이+금속 칼날 모양의 진짜 무기!)
function DZ.addToolPart(tool, handle, name, size, offset, color, material, opts)
	opts = opts or {}
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material or Enum.Material.Metal
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	if opts.shape then part.Shape = opts.shape end
	part.CFrame = handle.CFrame * offset
	if opts.rotZ then part.CFrame = part.CFrame * CFrame.Angles(0, 0, math.rad(opts.rotZ)) end
	part.Parent = tool
	local weld = Instance.new("WeldConstraint")
	weld.Name = "Weld_" .. name
	weld.Part0 = handle
	weld.Part1 = part
	weld.Parent = part
	return part
end

function DZ.buildSword(player, stats)
	local tool = Instance.new("Tool")
	tool.Name = stats.Name
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.ToolTip = (getLocale(player) == "ko")
		and ("위험구역 전용 · 클릭(또는 F)으로 공격 · " .. stats.Damage .. "뎀")
		or ("Danger Zone only · Click (or F) to attack · " .. stats.Damage .. " dmg")
	tool:SetAttribute("DZ_Sword", true)
	tool:SetAttribute("DZ_Weapon", "sword")
	tool:SetAttribute("DZ_WeaponKind", "melee")

	local skin = DZ.Skins[S.ActiveSkin[player] or ""]
	local level = stats.Level

	-- 등급별 금속 칼날 색 (Neon 아님! 전부 Metal 재질)
	local bladeColor = Color3.fromRGB(196, 202, 214)   -- Lv1 철검
	local accentColor = Color3.fromRGB(170, 160, 130)  -- 코등이·폼멜
	if level == 2 then
		bladeColor = Color3.fromRGB(214, 226, 240)
		accentColor = Color3.fromRGB(190, 200, 215)
	elseif level == 3 then
		bladeColor = Color3.fromRGB(150, 222, 242)
		accentColor = Color3.fromRGB(110, 190, 225)
	elseif level == 4 then
		bladeColor = Color3.fromRGB(255, 206, 92)
		accentColor = Color3.fromRGB(255, 190, 60)
	end
	if skin then
		bladeColor = skin.Color
	end

	-- 손잡이 (어두운 가죽 느낌)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.36, 1.15, 0.36)
	handle.Color = Color3.fromRGB(82, 56, 38)
	handle.Material = Enum.Material.SmoothPlastic
	handle.TopSurface = Enum.SurfaceType.Smooth
	handle.BottomSurface = Enum.SurfaceType.Smooth
	handle.Anchored = false
	handle.CanCollide = false
	handle.CanTouch = false
	handle.Massless = true
	handle.Parent = tool

	-- ① 손잡이 끝 장식(폼멜) · ② 가로 코등이 · ③ 금속 칼날 · ④ 뾰족한 칼끝
	DZ.addToolPart(tool, handle, "Pommel", Vector3.new(0.5, 0.26, 0.5), CFrame.new(0, -0.68, 0), accentColor, Enum.Material.Metal)
	DZ.addToolPart(tool, handle, "Crossguard", Vector3.new(1.5 + (level - 1) * 0.12, 0.22, 0.42), CFrame.new(0, 0.62, 0), accentColor, Enum.Material.Metal)
	local bladeLength = 2.9 + (level - 1) * 0.35
	local bladeWidth = 0.72 + (level - 1) * 0.08
	local blade = DZ.addToolPart(tool, handle, "Blade", Vector3.new(bladeWidth, bladeLength, 0.16), CFrame.new(0, 0.72 + bladeLength * 0.5, 0), bladeColor, Enum.Material.Metal)
	DZ.addToolPart(tool, handle, "BladeTip", Vector3.new(bladeWidth, bladeWidth, 0.16), CFrame.new(0, 0.72 + bladeLength + bladeWidth * 0.42, 0), bladeColor, Enum.Material.Metal, { rotZ = 45 })

	-- 사이버 블레이드(Lv3) / 황금 대검(Lv4) / 스킨: 칼날 '테두리' 에만 얇은 포인트 (본체는 Metal, 조명 아님!)
	if level >= 3 or skin then
		local edgeColor = skin and skin.Color or accentColor
		DZ.addToolPart(tool, handle, "BladeEdge", Vector3.new(0.07, bladeLength * 0.96, 0.185), CFrame.new(bladeWidth * 0.5 - 0.02, 0.72 + bladeLength * 0.5, 0), edgeColor, Enum.Material.SmoothPlastic)
		DZ.addToolPart(tool, handle, "BladeEdge2", Vector3.new(0.07, bladeLength * 0.96, 0.185), CFrame.new(-(bladeWidth * 0.5 - 0.02), 0.72 + bladeLength * 0.5, 0), edgeColor, Enum.Material.SmoothPlastic)
		local glow = Instance.new("PointLight")
		glow.Name = "BladeGlow"
		glow.Color = edgeColor
		glow.Brightness = (level >= 4) and 0.85 or 0.5   -- 은은하게만 (조명처럼 번지지 않게)
		glow.Range = (level >= 4) and 7 or 5
		glow.Parent = blade
	end

	tool.Grip = CFrame.new(0, -0.35, 0)
	return tool
end

-- 🔫 [1차 수정] 총기 / 수류탄 툴 — Metal · SmoothPlastic 다중 파트 + WeldConstraint
local function buildWeaponTool(player, key, def)
	local lang = getLocale(player)
	local tool = Instance.new("Tool")
	tool.Name = (lang == "ko") and def.Name_ko or def.Name_en
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	if def.Kind == "thrown" then
		tool.ToolTip = (lang == "ko")
			and ("위험구역 전용 · 클릭(또는 F)으로 던지기 · 폭발 " .. def.Damage .. "뎀")
			or ("Danger Zone only · Click (or F) to throw · " .. def.Damage .. " dmg blast")
	else
		tool.ToolTip = (lang == "ko")
			and ("위험구역 전용 · 클릭(또는 F)으로 사격 · " .. def.Damage .. "뎀")
			or ("Danger Zone only · Click (or F) to shoot · " .. def.Damage .. " dmg")
	end
	tool:SetAttribute("DZ_Weapon", key)
	tool:SetAttribute("DZ_WeaponKind", def.Kind)

	local skin = DZ.Skins[S.ActiveSkin[player] or ""]
	local bodyColor = def.Color
	if skin then bodyColor = skin.Color end
	local darkMetal = Color3.fromRGB(42, 46, 56)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.TopSurface = Enum.SurfaceType.Smooth
	handle.BottomSurface = Enum.SurfaceType.Smooth
	handle.Anchored = false
	handle.CanCollide = false
	handle.CanTouch = false
	handle.Massless = true
	handle.Parent = tool

	if def.Kind == "thrown" then
		-- 💣 수류탄: 둥근 본체 + 위쪽 신관 캡 + 안전핀 고리
		handle.Shape = Enum.PartType.Ball
		handle.Size = Vector3.new(1.15, 1.15, 1.15)
		handle.Color = bodyColor
		handle.Material = Enum.Material.Metal
		DZ.addToolPart(tool, handle, "Cap", Vector3.new(0.36, 0.3, 0.36), CFrame.new(0, 0.62, 0), darkMetal, Enum.Material.Metal)
		DZ.addToolPart(tool, handle, "Lever", Vector3.new(0.12, 0.55, 0.2), CFrame.new(0.24, 0.52, 0), Color3.fromRGB(150, 156, 170), Enum.Material.Metal)
		if def.Rarity == "legendary" or skin then
			DZ.addToolPart(tool, handle, "Band", Vector3.new(1.17, 0.12, 1.17), CFrame.new(0, 0, 0), def.TracerColor or def.Color, Enum.Material.SmoothPlastic)
		end
		tool.Grip = CFrame.new(0, 0, 0)
		return tool
	end

	-- 🔫 총기: 손잡이(그립) + 몸통(슬라이드) + 총열 + 탄창 (+ 소총은 개머리판)
	local isRifle = (key == "rifle" or key == "laserRifle")
	local isLegendary = (def.Rarity == "legendary") or skin ~= nil
	handle.Size = Vector3.new(0.36, 0.85, 0.5)
	handle.Color = Color3.fromRGB(52, 40, 36)    -- 어두운 그립
	handle.Material = Enum.Material.SmoothPlastic

	if isRifle then
		DZ.addToolPart(tool, handle, "Body", Vector3.new(0.42, 0.6, 1.9), CFrame.new(0, 0.55, -0.35), bodyColor, Enum.Material.Metal)
		DZ.addToolPart(tool, handle, "Barrel", Vector3.new(0.16, 0.16, 1.6), CFrame.new(0, 0.58, -1.95), darkMetal, Enum.Material.Metal)
		DZ.addToolPart(tool, handle, "Stock", Vector3.new(0.32, 0.5, 0.95), CFrame.new(0, 0.5, 0.95), darkMetal, Enum.Material.SmoothPlastic)
		DZ.addToolPart(tool, handle, "Magazine", Vector3.new(0.28, 0.62, 0.32), CFrame.new(0, -0.08, -0.25), darkMetal, Enum.Material.Metal)
		DZ.addToolPart(tool, handle, "Sight", Vector3.new(0.12, 0.16, 0.6), CFrame.new(0, 0.92, -0.5), darkMetal, Enum.Material.Metal)
	else
		DZ.addToolPart(tool, handle, "Slide", Vector3.new(0.42, 0.5, 1.45), CFrame.new(0, 0.52, -0.25), bodyColor, Enum.Material.Metal)
		DZ.addToolPart(tool, handle, "Barrel", Vector3.new(0.16, 0.16, 0.7), CFrame.new(0, 0.54, -1.2), darkMetal, Enum.Material.Metal)
		DZ.addToolPart(tool, handle, "Magazine", Vector3.new(0.27, 0.5, 0.32), CFrame.new(0, -0.06, -0.12), darkMetal, Enum.Material.Metal)
	end
	if isLegendary then
		-- 전설 무기/스킨: 몸통 옆면에 얇은 포인트 라인만 살짝
		DZ.addToolPart(tool, handle, "AccentLine", Vector3.new(0.44, 0.07, isRifle and 1.5 or 1.1), CFrame.new(0, 0.8, isRifle and -0.4 or -0.3), def.TracerColor or def.Color, Enum.Material.SmoothPlastic)
	end
	tool.Grip = CFrame.new(0, -0.1, 0.2)
	return tool
end

local function removeWeaponToolsFrom(container)
	if not container then return end
	for _, child in ipairs(container:GetChildren()) do
		if isWeaponTool(child) then
			child:Destroy()
		end
	end
end

local function removeWeaponTools(player)
	removeWeaponToolsFrom(player.Character)
	removeWeaponToolsFrom(player:FindFirstChild("Backpack"))
end

-- 지금 장착한 무기(검 or 총기 or 수류탄) 툴을 백팩에 넣고 바로 손에 쥐어 줌
local function giveEquippedWeapon(player)
	local character = player.Character
	local backpack = player:FindFirstChild("Backpack")
	if not character or not backpack then return end
	removeWeaponTools(player)
	local key = DZ.getEquippedWeaponKey(player)
	local def = DZ.Weapons[key]
	local tool
	if key == "sword" or not def then
		tool = DZ.buildSword(player, getSwordStats(player))
	else
		tool = buildWeaponTool(player, key, def)
	end
	tool.Parent = backpack
	-- 바로 손에 들려 주기 → 들어가자마자 클릭 한 번이면 공격/사격!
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
		if ZoneStates[player] == "danger" and DZ.getEquippedWeaponKey(player) == "sword" then
			removeWeaponTools(player)
			giveEquippedWeapon(player)
		end
	end
	DZ.pushWeaponAttributes(player)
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
		removeWeaponTools(player)
		giveEquippedWeapon(player)
	end
	DZ.pushWeaponAttributes(player)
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

-- 🚨 [1차] 수배 · 현상금 랭킹판 (현상금 TOP 8 — 이름|현상금|수배★|처치 수)
local function refreshBountyBoard()
	if not S.BountyBoard or not S.BountyBoard.Parent then return end
	local entries = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local level = DZ.getWantedLevel(player)
		if level > 0 or (S.BountyKills[player] or 0) > 0 then
			table.insert(entries, {
				Name = player.DisplayName,
				Bounty = S.Bounty[player] or 0,
				Level = level,
				Kills = (S.BountyKills[player] or 0) + (S.Kills[player] or 0),
			})
		end
	end
	table.sort(entries, function(a, b)
		if a.Bounty == b.Bounty then
			if a.Kills == b.Kills then
				return a.Name < b.Name
			end
			return a.Kills > b.Kills
		end
		return a.Bounty > b.Bounty
	end)
	local rows = {}
	local limit = math.min(#entries, RANKING_TOP)
	for index = 1, limit do
		local entry = entries[index]
		table.insert(rows, tostring(index) .. "|" .. entry.Name .. "|" .. tostring(entry.Bounty) .. "|" .. tostring(entry.Level) .. "|" .. tostring(entry.Kills))
	end
	S.BountyBoard:SetAttribute("BountyRows", table.concat(rows, ";"))
end

-- ══════════════════════════════════════════════════════════════════════
-- 🚨 [1차] 수배(Wanted) · 현상금(Bounty) 시스템
--   · 위험구역에서 다른 플레이어를 쓰러뜨리면 수배 ★+1 · 현상금 상승
--   · 순찰 보스를 처치해도 ★+1 · 현상금 +WANTED_BOUNTY_BOSS
--   · 수배자를 쓰러뜨린 플레이어는 그 현상금을 코인 + 보석으로 획득! (현상금 사냥)
--   · 조용히 지내면 WANTED_DECAY_TIME 초마다 ★-1, 0이 되면 현상금도 사라짐
-- ══════════════════════════════════════════════════════════════════════
-- 현상금을 걸고 수배 상태로 만드는 공통 함수
function DZ.addWanted(player, heatDelta, bountyDelta)
	if not player or not player.Parent then return end
	local oldLevel = DZ.getWantedLevel(player)
	S.Heat[player] = math.clamp((S.Heat[player] or 0) + (heatDelta or 1), 0, DZ.Wanted.MaxLevel)
	S.Bounty[player] = (S.Bounty[player] or 0) + (bountyDelta or 0)
	S.LastCrime[player] = os.clock()
	local newLevel = DZ.getWantedLevel(player)
	DZ.pushWanted(player)
	notify(player, T(player, "wantedUp", newLevel, formatNumber(S.Bounty[player] or 0)), "warn")
	if newLevel > oldLevel then
		notifyAll("wantedBroadcast", "event", player.DisplayName, newLevel)
	end
	refreshBountyBoard()
end

-- 수배자를 잡은 경우: 현상금을 코인 + 보석으로 지급하고 그 수배를 풀어 줌
function DZ.claimBounty(hunter, criminal)
	local coins = S.Bounty[criminal] or 0
	local gems = math.max(1, math.floor(coins / DZ.Wanted.GemDivisor))
	Cash[hunter] = (Cash[hunter] or 0) + coins
	S.Gems[hunter] = (S.Gems[hunter] or 0) + gems
	S.BountyKills[hunter] = (S.BountyKills[hunter] or 0) + 1
	S.Bounty[criminal] = 0
	S.Heat[criminal] = 0
	S.LastCrime[criminal] = nil
	pushCash(hunter)
	pushGems(hunter)
	DZ.pushWanted(hunter)
	DZ.pushWanted(criminal)
	savePlayerData(hunter)
	savePlayerData(criminal)
	notify(hunter, T(hunter, "bountyClaimed", criminal.DisplayName, formatNumber(coins), gems), "good")
	notifyAll("bountyClaimedAll", "event", hunter.DisplayName, criminal.DisplayName, formatNumber(coins))
	refreshRankingBoard()
	refreshBountyBoard()
end

-- 위험구역 PvP 킬 처리 (쓰러진 순간 호출됨)
function DZ.handlePvPKill(attacker, victim, victimBagValue)
	if not attacker or not victim or attacker == victim then return end
	S.Kills[attacker] = (S.Kills[attacker] or 0) + 1
	local victimLevel = DZ.getWantedLevel(victim)
	local victimBounty = S.Bounty[victim] or 0
	if victimLevel >= 1 and victimBounty > 0 then
		DZ.claimBounty(attacker, victim)   -- 수배자 처치 = 현상금 사냥 (법집행이라 수배가 붙지 않음)
	else
		local bonus = math.floor(math.max(0, victimBagValue or 0) * DZ.Wanted.BountyLootRate)
		DZ.addWanted(attacker, 1, DZ.Wanted.BountyPerKill + bonus)
	end
	DZ.pushWanted(attacker)
	savePlayerData(attacker)
	refreshBountyBoard()
end

-- 타격 기록(누가 때렸는지) + 데미지 적용 — 킬 귀속(수배/현상금)에 사용
function DZ.applyPlayerDamage(attacker, victim, amount, weaponKey)
	local character = victim and victim.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end
	if attacker and attacker ~= victim then
		S.LastAttacker[victim] = { Player = attacker, At = os.clock(), Weapon = weaponKey }
	end
	pcall(function()
		humanoid:TakeDamage(amount)
	end)
end

-- 수배 자연 감소 (1초마다 호출) — 조용히 지내면 30초마다 ★-1
function DZ.updateWantedDecay()
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local heat = S.Heat[player] or 0
		if heat > 0 and now - (S.LastCrime[player] or 0) >= DZ.Wanted.DecayTime then
			local oldLevel = DZ.getWantedLevel(player)
			S.Heat[player] = math.max(0, heat - 1)
			S.LastCrime[player] = now
			local newLevel = DZ.getWantedLevel(player)
			if newLevel == 0 then
				S.Bounty[player] = 0
			end
			DZ.pushWanted(player)
			savePlayerData(player)   -- [1차] 수배·현상금 변화 즉시 저장
			if newLevel < oldLevel then
				if newLevel == 0 then
					notify(player, T(player, "wantedCleared"), "info")
					notifyAll("bountyFled", "info", player.DisplayName)
				else
					notify(player, T(player, "wantedDown", newLevel), "info")
				end
				refreshBountyBoard()
			end
		end
	end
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
		local gemReward = def.GemReward or 0
		slot.Tier = slot.Tier + 1
		Cash[player] = (Cash[player] or 0) + reward
		if gemReward > 0 then
			S.Gems[player] = (S.Gems[player] or 0) + gemReward
		end
		completedCount = completedCount + 1
		notify(player, T(player, "missionComplete", getMissionTitle(player, def), formatNumber(reward), gemReward), "good")
	end
	if completedCount > 0 then
		pushCash(player)
		pushGems(player)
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
		local boostActive = (S.CoinBoostUntil[player] or 0) > os.clock()
		local passActive = playerOwnsPass(player, "cash2x")
		if boostActive and not passActive then
			notify(player, T(player, "settleDoubleBoost", itemCount, formatNumber(gained)), "good")
		else
			notify(player, T(player, "settleDouble", itemCount, formatNumber(gained)), "good")
		end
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
	part.Material = Enum.Material.SmoothPlastic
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
	light.Brightness = 0.9   -- [1차 수정] 빛 번짐 완화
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
	bossPart("EyeL", Vector3.new(0.5, 0.5, 0.5), Vector3.new(-0.6, 3.4, 1.15), glowColor, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	bossPart("EyeR", Vector3.new(0.5, 0.5, 0.5), Vector3.new(0.6, 3.4, 1.15), glowColor, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	local core = bossPart("Core", Vector3.new(1.5, 1.5, 0.8), Vector3.new(0, 0.2, 1.7), glowColor, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	bossPart("ArmL", Vector3.new(1.4, 3.6, 1.4), Vector3.new(-3.1, 0.2, 0), bodyColor, Enum.Material.Metal)
	bossPart("ArmR", Vector3.new(1.4, 3.6, 1.4), Vector3.new(3.1, 0.2, 0), bodyColor, Enum.Material.Metal)
	bossPart("LegL", Vector3.new(1.5, 2.4, 1.5), Vector3.new(-1.2, -3.2, 0), bodyColor, Enum.Material.Metal)
	bossPart("LegR", Vector3.new(1.5, 2.4, 1.5), Vector3.new(1.2, -3.2, 0), bodyColor, Enum.Material.Metal)
	local shoulderL = bossPart("ShoulderL", Vector3.new(1.9, 1.0, 1.9), Vector3.new(-3.1, 1.8, 0), glowColor, Enum.Material.SmoothPlastic)
	local shoulderR = bossPart("ShoulderR", Vector3.new(1.9, 1.0, 1.9), Vector3.new(3.1, 1.8, 0), glowColor, Enum.Material.SmoothPlastic)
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
		-- 💎 [1차] 보스 처치 보상: 보석 + 수배 열기/현상금
		DZ.addGems(killer, DZ.Wanted.BossGemReward)
		notify(killer, T(killer, "bossGems", DZ.Wanted.BossGemReward, formatNumber(S.Gems[killer] or 0)), "good")
		DZ.addWanted(killer, 1, DZ.Wanted.BountyBoss)
		savePlayerData(killer)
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
function DZ.updateZones()
	local safeZone = getZonePart("SafeZone")
	local dangerZone = getZonePart("DangerZone")
	local healPos = HealPad and HealPad.Position

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if humanoid and root and humanoid.Health > 0 then
			local newZone = "outside"
			local inBaseIndex = 0
			if isInsideZone(safeZone, root.Position) then
				newZone = "safe"
			elseif isInsideZone(dangerZone, root.Position) then
				newZone = "danger"
			else
				-- 🏰 [2차] 개인 기지(담장 포함 침입로) 안은 PvP 구역 — 주인·침입자 모두 무기 사용 가능
				local baseSlot = DZ.getBaseSlotAtPosition(root.Position, DZ.BaseConfig.RaidApron)
				if baseSlot then
					inBaseIndex = baseSlot.Index
					newZone = "danger"
				end
			end

			-- 🏰 [2차] 기지 진입/이탈 처리 (BaseInSlot Attribute · 주인/침입 안내)
			local prevBase = tonumber(player:GetAttribute("BaseInSlot")) or 0
			if prevBase ~= inBaseIndex then
				player:SetAttribute("BaseInSlot", inBaseIndex)
				if inBaseIndex > 0 then
					local baseSlot = DZ.getBaseSlotByIndex(inBaseIndex)
					local baseOwner = baseSlot and baseSlot.Owner
					if baseOwner == player then
						notify(player, T(player, "zoneBaseOwn"), "info")
					elseif baseOwner then
						notify(player, T(player, "zoneBaseRaid", baseOwner.DisplayName), "warn")
					end
				end
			end

			local oldZone = ZoneStates[player]
			if newZone ~= oldZone then
				ZoneStates[player] = newZone
				player:SetAttribute("Zone", newZone)

				if newZone == "danger" then
					giveEquippedWeapon(player)   -- 장착한 무기(검·총기·수류탄) 지급
					if inBaseIndex == 0 then
						notify(player, T(player, "zoneDangerEnter"), "warn")
					end
				else
					removeWeaponTools(player)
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
	-- [1차] 근접 공격은 '검'을 장착했을 때만 (총기 장착 중에는 총을 쏴야 해요)
	if DZ.getEquippedWeaponKey(player) ~= "sword" then return end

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
						DZ.applyPlayerDamage(player, other, stats.Damage, "sword")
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

	-- 🏰 [2차] 남의 기지에 침입 중이면 출입문 · 금고 · 포탑 · 경비 로봇도 공격할 수 있어요!
	local baseHitName = nil
	local raidSlot = DZ.getEnemyBaseAtPos(root.Position, player)
	if raidSlot then
		local bestTarget, bestBaseDist = nil, math.huge
		for _, target in ipairs(DZ.collectBaseTargets(raidSlot)) do
			local tOffset = target.Pos - origin
			local tFlat = Vector3.new(tOffset.X, 0, tOffset.Z)
			local tDist = tFlat.Magnitude
			if tDist <= stats.Range + (target.Radius or 0) and math.abs(tOffset.Y) <= 8 then
				local inFront = true
				if tDist > 0.05 then
					inFront = tFlat.Unit:Dot(lookFlat) > -0.25
				end
				if inFront and tDist < bestBaseDist then
					bestBaseDist = tDist
					bestTarget = target
				end
			end
		end
		if bestTarget then
			DZ.applyBaseTargetDamage(raidSlot, bestTarget, stats.Damage)
			baseHitName = DZ.baseTargetName(player, bestTarget)
		end
	end

	if not hitName then
		if baseHitName then
			hitName = baseHitName
		elseif bossHit then
			hitName = T(player, "bossName")
		end
	end
	SwingRemote:FireClient(player, hitName, stats.Damage)

	if hitCount > 0 then
		-- [나중에 확장] 킬 보상, 처치 수 기록 등을 붙이고 싶으면 여기에!
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🔫 15-2. [1차] 총기 사격 · 수류탄 투척 — 서버가 거리·방향·쿨다운·구역을 직접 검사!
-- ══════════════════════════════════════════════════════════════════════
function DZ.toUnitVector(value)
	if value == nil then return nil end
	local ok, x, y, z = pcall(function()
		return value.X, value.Y, value.Z
	end)
	if not ok or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return nil
	end
	local vector = Vector3.new(x, y, z)
	if vector.Magnitude < 0.001 then
		return nil
	end
	return vector.Unit
end

-- 점과 '원점에서 direction 방향으로 뻗은 선' 사이의 거리 + 선 위 진행 거리
function DZ.distanceToRay(origin, direction, point)
	local offset = point - origin
	local along = offset:Dot(direction)
	local clamped = math.max(along, 0)
	local closest = origin + direction * clamped
	return (point - closest).Magnitude, along
end

-- 총알이 장애물(컨테이너·상자·기둥·바위)에 막히는지 — 2스터드 간격으로 샘플링
function DZ.getWallDistanceAlongRay(origin, direction, maxRange)
	local distance = 3
	while distance <= maxRange do
		if isPointInObstacle(origin + direction * distance, 0.4) then
			return distance
		end
		distance = distance + 2
	end
	return maxRange
end

-- ray 상에서 가장 먼저 맞는 대상 찾기 (다른 플레이어 또는 순찰 보스)
function DZ.findShotTarget(shooter, origin, direction, maxRange)
	local limit = math.min(maxRange, DZ.getWallDistanceAlongRay(origin, direction, maxRange))
	local best = nil

	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= shooter and ZoneStates[other] == "danger" then
			local otherCharacter = other.Character
			local otherHumanoid = otherCharacter and otherCharacter:FindFirstChildOfClass("Humanoid")
			local otherRoot = otherCharacter and otherCharacter:FindFirstChild("HumanoidRootPart")
			if otherHumanoid and otherRoot and otherHumanoid.Health > 0 then
				local gap, along = DZ.distanceToRay(origin, direction, otherRoot.Position)
				if along >= 0.5 and along <= limit and gap <= DZ.ShotHitRadius then
					if not best or along < best.Distance then
						best = { Kind = "player", Player = other, Distance = along, Point = otherRoot.Position }
					end
				end
			end
		end
	end

	if BossAlive and BossBody and BossBody.Parent then
		local bossTarget = BossPos + Vector3.new(0, 0.2, 0)
		local gap, along = DZ.distanceToRay(origin, direction, bossTarget)
		if along >= 0.5 and along <= limit and gap <= DZ.BossHitRadius then
			if not best or along < best.Distance then
				best = { Kind = "boss", Distance = along, Point = bossTarget }
			end
		end
	end

	-- 🏰 [2차] 남의 기지에 침입 중이면 출입문 · 금고 · 포탑 · 경비 로봇도 총알이 맞아요!
	local shooterCharacter = shooter and shooter.Character
	local shooterRoot = shooterCharacter and shooterCharacter:FindFirstChild("HumanoidRootPart")
	local raidSlot = shooterRoot and DZ.getEnemyBaseAtPos(shooterRoot.Position, shooter) or nil
	if raidSlot then
		for _, target in ipairs(DZ.collectBaseTargets(raidSlot)) do
			local gap, along = DZ.distanceToRay(origin, direction, target.Pos)
			if along >= 0.5 and along <= limit and gap <= (target.Radius or 2.0) then
				if not best or along < best.Distance then
					best = { Kind = "base", BaseSlot = raidSlot, BaseTarget = target, Distance = along, Point = target.Pos }
				end
			end
		end
	end

	return best, limit
end

-- 🔫 총 발사 요청
function DZ.onShootRequest(player, aimVector)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end
	if ZoneStates[player] ~= "danger" then return end

	local key = DZ.getEquippedWeaponKey(player)
	local def = DZ.Weapons[key]
	if not def or def.Kind ~= "ranged" then return end

	local now = os.clock()
	if now - (S.LastShot[player] or 0) < def.Cooldown then return end
	S.LastShot[player] = now

	local direction = DZ.toUnitVector(aimVector) or DZ.toUnitVector(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
	local origin = root.Position + Vector3.new(0, 0.4, 0)
	local target, limit = DZ.findShotTarget(player, origin, direction, def.Range)
	local endPoint = origin + direction * (target and target.Distance or limit)

	local hitName = nil
	if target then
		if target.Kind == "player" then
			DZ.applyPlayerDamage(player, target.Player, def.Damage, key)
			hitName = target.Player.DisplayName
		elseif target.Kind == "boss" then
			damageBoss(player, def.Damage)
			hitName = T(player, "bossName")
		elseif target.Kind == "base" then
			-- 🏰 [2차] 남의 기지 목표물(출입문·금고·포탑·경비 로봇) 명중
			DZ.applyBaseTargetDamage(target.BaseSlot, target.BaseTarget, def.Damage)
			hitName = DZ.baseTargetName(player, target.BaseTarget)
		end
	end

	SwingRemote:FireClient(player, hitName, def.Damage)
	FxRemote:FireAllClients("tracer", origin, endPoint, def.TracerColor or def.Color)
end

-- 💣 수류탄 폭발 처리 (반경 안의 모든 상대 + 보스에게 데미지)
function DZ.explodeGrenade(entry)
	local def = entry.Def
	local center = entry.LandPos
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= entry.Owner and ZoneStates[other] == "danger" then
			local otherCharacter = other.Character
			local otherHumanoid = otherCharacter and otherCharacter:FindFirstChildOfClass("Humanoid")
			local otherRoot = otherCharacter and otherCharacter:FindFirstChild("HumanoidRootPart")
			if otherHumanoid and otherRoot and otherHumanoid.Health > 0 then
				local offset = otherRoot.Position - center
				local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
				if flat <= def.Radius and math.abs(offset.Y) <= 8 then
					DZ.applyPlayerDamage(entry.Owner, other, def.Damage, entry.Key)
				end
			end
		end
	end

	if BossAlive and BossBody and BossBody.Parent then
		local offset = BossPos - center
		local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
		if flat <= def.Radius + 2 then
			damageBoss(entry.Owner, def.Damage)
		end
	end

	-- 🏰 [2차] 남의 기지 침입 중 수류탄 → 반경 안의 기지 목표물도 피해
	local nadeChar = entry.Owner and entry.Owner.Character
	local nadeRoot = nadeChar and nadeChar:FindFirstChild("HumanoidRootPart")
	local nadeSlot = nadeRoot and DZ.getEnemyBaseAtPos(nadeRoot.Position, entry.Owner) or nil
	if nadeSlot then
		for _, target in ipairs(DZ.collectBaseTargets(nadeSlot)) do
			local off = target.Pos - center
			local flatD = Vector3.new(off.X, 0, off.Z).Magnitude
			if flatD <= def.Radius + (target.Radius or 0) then
				DZ.applyBaseTargetDamage(nadeSlot, target, def.Damage)
			end
		end
	end

	FxRemote:FireAllClients("explosion", center, def.Radius, def.TracerColor or def.Color)
	if entry.Part and entry.Part.Parent then
		entry.Part:Destroy()
	end
end

-- 💣 수류탄 투척 요청 — 서버가 포물선을 계산해 '떨어지는 자리'에 Fuse 초 뒤 폭발!
function DZ.onThrowRequest(player, aimVector)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end
	if ZoneStates[player] ~= "danger" then return end

	local key = DZ.getEquippedWeaponKey(player)
	local def = DZ.Weapons[key]
	if not def or def.Kind ~= "thrown" then return end

	local now = os.clock()
	if now - (S.LastThrow[player] or 0) < def.Cooldown then return end
	S.LastThrow[player] = now

	local look = DZ.toUnitVector(aimVector) or DZ.toUnitVector(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end

	local dangerZone = getZonePart("DangerZone")
	local groundY = 1.5
	if dangerZone then
		groundY = dangerZone.Position.Y + dangerZone.Size.Y * 0.5 + 0.6
	end

	local startPos = root.Position + flatLook * 1.6 + Vector3.new(0, 1.2, 0)
	local velocity = flatLook * def.ThrowSpeed + Vector3.new(0, def.ThrowLift, 0)

	-- 포물선 낙하 지점 계산 (0.05초 간격 시뮬레이션)
	local pos = startPos
	local vel = velocity
	local elapsed = 0
	local landed = false
	while elapsed < 4 do
		local step = 0.05
		local nextPos = pos + vel * step
		vel = vel + Vector3.new(0, -DZ.GrenadeGravity * step, 0)
		elapsed = elapsed + step
		if nextPos.Y <= groundY or isPointInObstacle(nextPos, 0.3) then
			pos = Vector3.new(nextPos.X, groundY, nextPos.Z)
			landed = true
			break
		end
		pos = nextPos
	end
	if not landed then
		pos = Vector3.new(pos.X, groundY, pos.Z)
	end

	local part = Instance.new("Part")
	part.Name = "DZ_Grenade"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(1.1, 1.1, 1.1)
	part.Color = def.TracerColor or def.Color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.CFrame = CFrame.new(startPos)
	part.Parent = Workspace
	local light = Instance.new("PointLight")
	light.Color = def.TracerColor or def.Color
	light.Brightness = 1.3   -- [1차 수정] 빛 번짐 완화
	light.Range = 10
	light.Parent = part

	table.insert(S.ActiveGrenades, {
		Owner = player,
		Key = key,
		Def = def,
		Part = part,
		StartPos = startPos,
		StartVel = velocity,
		StartTime = now,
		FlightTime = elapsed,
		LandPos = pos,
		ExplodeAt = now + def.Fuse,
	})
end

-- 수류탄 비행·폭발 처리 (0.1초마다 호출)
function DZ.updateGrenades(dt)
	local now = os.clock()
	for index = #S.ActiveGrenades, 1, -1 do
		local entry = S.ActiveGrenades[index]
		local part = entry.Part
		if not part or not part.Parent then
			table.remove(S.ActiveGrenades, index)
		elseif now >= entry.ExplodeAt then
			table.remove(S.ActiveGrenades, index)
			DZ.explodeGrenade(entry)
		else
			local t = math.min(now - entry.StartTime, entry.FlightTime)
			local pos = entry.StartPos + entry.StartVel * t + Vector3.new(0, -0.5 * DZ.GrenadeGravity * t * t, 0)
			if t >= entry.FlightTime then
				pos = entry.LandPos
			end
			part.CFrame = CFrame.new(pos) * CFrame.Angles(t * 6, t * 4, 0)
		end
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🎁 15-3. [1차 수정] 광장 무료 보급 상자 — 3분 쿨다운 · ProximityPrompt(E/터치)로 직접 수령! (자동 수령 없음)
-- ══════════════════════════════════════════════════════════════════════
function DZ.claimFreeChest(player)
	local coins = math.random(DZ.FreeChest.CoinMin, DZ.FreeChest.CoinMax)
	local gems = math.random(DZ.FreeChest.GemMin, DZ.FreeChest.GemMax)
	Cash[player] = (Cash[player] or 0) + coins
	S.FreeChestNextAt[player] = os.clock() + DZ.FreeChest.Cooldown
	pushCash(player)
	DZ.addGems(player, gems)
	savePlayerData(player)
	refreshRankingBoard()
	notify(player, T(player, "freeChestClaimed", formatNumber(coins), gems), "good")
end

function DZ.updateFreeChest()
	-- [1차 수정] 걸어오기만 하면 자동으로 받아지던 기능 제거 — 쿨다운(남은 시간) 표시만 갱신!
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local nextAt = S.FreeChestNextAt[player] or 0
		local remain = math.max(0, math.ceil(nextAt - now))
		if player:GetAttribute("FreeChestRemain") ~= remain then
			player:SetAttribute("FreeChestRemain", remain)
		end
	end
end

-- 🎁 [1차 수정] 무료 보급 상자 받기 — 상자에 붙은 ProximityPrompt(E 키/터치)로만 받을 수 있어요!
function DZ.tryClaimFreeChest(player)
	if not player or not player.Parent then return end
	if ZoneStates[player] ~= "safe" then return end
	local chestPos = S.FreeChestPart and S.FreeChestPart.Position
	if not chestPos then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end
	local offset = root.Position - chestPos
	local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
	if flat > DZ.FreeChest.Radius + 4 then
		notify(player, T(player, "freeChestTooFar"), "warn")
		return
	end
	local now = os.clock()
	local waitTime = (S.FreeChestNextAt[player] or 0) - now
	if waitTime > 0 then
		local seconds = math.ceil(waitTime)
		local timeText = string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
		notify(player, T(player, "freeChestCooldown", timeText), "info")
		return
	end
	DZ.claimFreeChest(player)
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
	part.Material = Enum.Material.SmoothPlastic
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
	light.Brightness = 2.1   -- [1차 수정] 빛 번짐 완화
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

	-- [1차] 보급 상자의 보석은 '가방 속 수정'이 아니라 진짜 💎 보석(Gem) 화페로 바로 지급!
	local totalCoins = SUPPLY_DROP_COINS
	Cash[player] = (Cash[player] or 0) + totalCoins
	DZ.addGems(player, SUPPLY_DROP_GEMS)
	pushCash(player)
	pushBag(player)
	savePlayerData(player)

	notifyAll("supplyOpenedAll", "event", player.DisplayName, formatNumber(SUPPLY_DROP_COINS))
	notify(player, T(player, "supplyOpenedGems", formatNumber(totalCoins), SUPPLY_DROP_GEMS), "good")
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
function DZ.publishShopConfig()
	local old = ReplicatedStorage:FindFirstChild("DZ_ShopConfig")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "DZ_ShopConfig"
	folder.Parent = ReplicatedStorage
	folder:SetAttribute("Order", table.concat(UPGRADE_ORDER, ","))
	folder:SetAttribute("PassOrder", table.concat(GAMEPASS_ORDER, ","))
	-- [1차] 무기 · 스킨 · 부스터 · 보석 충전 목록
	folder:SetAttribute("WeaponOrder", table.concat(DZ.ShopWeaponOrder, ","))
	folder:SetAttribute("GemWeaponOrder", table.concat(DZ.GemWeaponOrder, ","))
	folder:SetAttribute("SkinOrder", table.concat(DZ.SkinOrder, ","))
	folder:SetAttribute("BoosterOrder", table.concat(DZ.BoosterOrder, ","))
	folder:SetAttribute("GemProductOrder", table.concat(DZ.GemProductOrder, ","))
	-- 🎰 [v8] 행운 뽑기 설정
	folder:SetAttribute("GachaOrder", table.concat(DZ.GachaOrder, ","))
	for _, gachaKey in ipairs(DZ.GachaOrder) do
		local gdef = DZ.Gacha[gachaKey]
		local config = Instance.new("Configuration")
		config.Name = "gacha_" .. gachaKey
		config:SetAttribute("Key", gachaKey)
		config:SetAttribute("Icon", gdef.Icon)
		config:SetAttribute("Name_ko", gdef.Name_ko)
		config:SetAttribute("Name_en", gdef.Name_en)
		config:SetAttribute("Currency", gdef.Currency)
		config:SetAttribute("Cost", gdef.Cost)
		local oddsRows = {}
		for slotIndex, entry in ipairs(gdef.Pools) do
			local rarityInfo = DZ.RarityInfo[entry.Rarity] or { ko = entry.Rarity, en = entry.Rarity }
			table.insert(oddsRows, table.concat({ tostring(slotIndex), entry.Rarity, rarityInfo.ko, rarityInfo.en, tostring(entry.Weight), entry.Icon, entry.Desc_ko, entry.Desc_en }, "|"))
		end
		config:SetAttribute("Odds", table.concat(oddsRows, ";"))
		config.Parent = folder
	end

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

	-- 🔫 [1차] 무기 설정 (코인 상점 + 보석 상점)
	for _, key in ipairs(DZ.WeaponOrder) do
		local def = DZ.Weapons[key]
		local config = Instance.new("Configuration")
		config.Name = "weapon_" .. key
		config:SetAttribute("Key", key)
		config:SetAttribute("Icon", def.Icon)
		config:SetAttribute("Kind", def.Kind)
		config:SetAttribute("Rarity", def.Rarity)
		local rarityInfo = DZ.RarityInfo[def.Rarity] or { ko = def.Rarity, en = def.Rarity }
		config:SetAttribute("Rarity_ko", rarityInfo.ko)
		config:SetAttribute("Rarity_en", rarityInfo.en)
		config:SetAttribute("Currency", def.Currency)
		config:SetAttribute("Price", def.Price)
		config:SetAttribute("Damage", def.Damage)
		config:SetAttribute("Cooldown", def.Cooldown)
		config:SetAttribute("Range", def.Range)
		config:SetAttribute("Radius", def.Radius or 0)
		config:SetAttribute("Name_ko", def.Name_ko)
		config:SetAttribute("Name_en", def.Name_en)
		config:SetAttribute("Desc_ko", def.Desc_ko)
		config:SetAttribute("Desc_en", def.Desc_en)
		config.Parent = folder
	end

	-- 🎨 [1차] 희귀 스킨 설정
	for _, key in ipairs(DZ.SkinOrder) do
		local skin = DZ.Skins[key]
		local config = Instance.new("Configuration")
		config.Name = "skin_" .. key
		config:SetAttribute("Key", key)
		config:SetAttribute("Icon", skin.Icon)
		config:SetAttribute("Price", skin.Price)
		config:SetAttribute("Currency", skin.Currency)
		config:SetAttribute("Name_ko", skin.Name_ko)
		config:SetAttribute("Name_en", skin.Name_en)
		config:SetAttribute("Desc_ko", skin.Desc_ko)
		config:SetAttribute("Desc_en", skin.Desc_en)
		config.Parent = folder
	end

	-- 💰 [1차] 부스터 설정
	for _, key in ipairs(DZ.BoosterOrder) do
		local booster = DZ.Boosters[key]
		local config = Instance.new("Configuration")
		config.Name = "booster_" .. key
		config:SetAttribute("Key", key)
		config:SetAttribute("Icon", booster.Icon)
		config:SetAttribute("Price", booster.Price)
		config:SetAttribute("Currency", booster.Currency)
		config:SetAttribute("Duration", booster.Duration)
		config:SetAttribute("Name_ko", booster.Name_ko)
		config:SetAttribute("Name_en", booster.Name_en)
		config:SetAttribute("Desc_ko", booster.Desc_ko)
		config:SetAttribute("Desc_en", booster.Desc_en)
		config.Parent = folder
	end

	-- 💎 [1차] 보석 충전 상품 (Developer Product · 로벅스)
	for _, key in ipairs(DZ.GemProductOrder) do
		local info = DZ.GemProducts[key]
		local config = Instance.new("Configuration")
		config.Name = "product_" .. key
		config:SetAttribute("Key", key)
		config:SetAttribute("Icon", info.Icon)
		config:SetAttribute("Gems", info.Amount)
		config:SetAttribute("DisplayName_ko", info.DisplayName_ko)
		config:SetAttribute("DisplayName_en", info.DisplayName_en)
		config:SetAttribute("ProductId", GEM_PRODUCT_IDS[key] or 0)
		config.Parent = folder
	end
end

-- 🏛️ [1차] 중앙 거래소 — 오늘의 시스템 시세표를 클라이언트로 보냄
--   행 형식: 아이콘|이름_ko|이름_en|금액|화폐(coin|gem|)|비고_ko|비고_en
function DZ.publishExchangeConfig()
	local old = ReplicatedStorage:FindFirstChild("DZ_ExchangeConfig")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "DZ_ExchangeConfig"
	folder.Parent = ReplicatedStorage

	local rows = {}
	local function pushRow(icon, nameKo, nameEn, amount, currency, noteKo, noteEn)
		table.insert(rows, table.concat({ icon, nameKo, nameEn, tostring(amount), currency, noteKo, noteEn }, "|"))
	end
	for _, key in ipairs(DZ.WeaponOrder) do
		local def = DZ.Weapons[key]
		local rarity = DZ.RarityInfo[def.Rarity] or { ko = "", en = "" }
		pushRow(def.Icon, def.Name_ko, def.Name_en, def.Price, def.Currency,
			rarity.ko .. (def.Currency == "coin" and " · 코인 상점" or " · 보석 상점"),
			rarity.en .. (def.Currency == "coin" and " · Coin Shop" or " · Gem Shop"))
	end
	pushRow(DZ.Skins.aurora.Icon, DZ.Skins.aurora.Name_ko, DZ.Skins.aurora.Name_en, DZ.Skins.aurora.Price, "gem", "희귀 스킨", "Rare skin")
	pushRow(DZ.Skins.shadow.Icon, DZ.Skins.shadow.Name_ko, DZ.Skins.shadow.Name_en, DZ.Skins.shadow.Price, "gem", "희귀 스킨", "Rare skin")
	pushRow(DZ.Boosters.coin2x.Icon, DZ.Boosters.coin2x.Name_ko, DZ.Boosters.coin2x.Name_en, DZ.Boosters.coin2x.Price, "gem", "부스터 · 10분", "Booster · 10 min")
	pushRow(DZ.Boosters.speedBoost.Icon, DZ.Boosters.speedBoost.Name_ko, DZ.Boosters.speedBoost.Name_en, DZ.Boosters.speedBoost.Price, "gem", "부스터 · 10분", "Booster · 10 min")
	pushRow("💎", "보석 1개", "1 Gem", DZ.Wanted.GemDivisor, "coin", "현상금 환산 기준", "Bounty conversion value")
	pushRow("🎁", "무료 보급 상자", "Free supply chest", DZ.FreeChest.CoinMin .. "~" .. DZ.FreeChest.CoinMax, "coin", "3분마다 · 보석 " .. DZ.FreeChest.GemMin .. "~" .. DZ.FreeChest.GemMax .. "개", "Every 3 min · " .. DZ.FreeChest.GemMin .. "~" .. DZ.FreeChest.GemMax .. " gems")
	folder:SetAttribute("PriceRows", table.concat(rows, ";"))
end

local function onShopRequest(player, action, key)
	if type(key) ~= "string" then return end

	-- 🎰 [v8] 행운 뽑기 (서버가 확률을 검증 · 결과는 UiRemote("gacha") 로 슬롯 번호까지 전송)
	if action == "gacha" then
		DZ.rollGacha(player, key)
		return
	end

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

	-- 💎 [1차] 보석 충전 (Developer Product · 로벅스)
	if action == "gemproduct" then
		local info = DZ.GemProducts[key]
		if not info then return end
		local productId = GEM_PRODUCT_IDS[key] or 0
		if productId <= 0 then
			notify(player, T(player, "gemProductMissing"), "warn")
			return
		end
		if not MarketplaceService then
			notify(player, T(player, "gemProductPromptFail"), "warn")
			return
		end
		local ok, err = pcall(function()
			MarketplaceService:PromptProductPurchase(player, productId)
		end)
		if not ok then
			warn("[위험구역] 보석 충전 결제 창 열기 실패:", err)
			notify(player, T(player, "gemProductPromptFail"), "warn")
		end
		return
	end

	-- 🔫 [1차] 무기 구매 / 장착 (코인 또는 보석)
	if action == "weapon" then
		if key == "sword" then
			-- ⚔️ 기본 근접 무기(검)로 다시 장착 (항상 보유 중)
			if ZoneStates[player] ~= "safe" then
				notify(player, T(player, "weaponSafeOnly"), "warn")
				return
			end
			if DZ.getEquippedWeaponKey(player) == "sword" then
				notify(player, T(player, "weaponEquipSame"), "info")
				return
			end
			S.EquippedWeapon[player] = "sword"
			DZ.pushWeaponAttributes(player)
			savePlayerData(player)
			notify(player, T(player, "weaponEquipped", getSwordStats(player).Name), "good")
			return
		end
		local def = DZ.Weapons[key]
		if not def then return end
		local owned = S.OwnedWeapons[player]
		if not owned then return end
		if ZoneStates[player] ~= "safe" then
			notify(player, T(player, "weaponSafeOnly"), "warn")
			return
		end
		local lang = getLocale(player)
		local displayName = (lang == "ko") and def.Name_ko or def.Name_en
		if owned[key] then
			if DZ.getEquippedWeaponKey(player) == key then
				notify(player, T(player, "weaponEquipSame"), "info")
				return
			end
			S.EquippedWeapon[player] = key
			DZ.pushWeaponAttributes(player)
			savePlayerData(player)
			notify(player, T(player, "weaponEquipped", displayName), "good")
			return
		end
		if def.Currency == "gem" then
			if (S.Gems[player] or 0) < def.Price then
				notify(player, T(player, "gemNotEnough", displayName, def.Price, S.Gems[player] or 0), "bad")
				return
			end
			DZ.spendGems(player, def.Price)
		else
			if (Cash[player] or 0) < def.Price then
				notify(player, T(player, "weaponNotEnough", displayName, formatNumber(def.Price), formatNumber(Cash[player] or 0)), "bad")
				return
			end
			Cash[player] = (Cash[player] or 0) - def.Price
			pushCash(player)
		end
		owned[key] = true
		S.EquippedWeapon[player] = key
		DZ.pushWeaponAttributes(player)
		savePlayerData(player)
		refreshRankingBoard()
		notify(player, T(player, "weaponBought", displayName), "good")
		return
	end

	-- 🎨 [1차] 희귀 스킨 구매 / 적용 (보석)
	if action == "skin" then
		local skin = DZ.Skins[key]
		if not skin then return end
		local owned = S.OwnedSkins[player]
		if not owned then return end
		if ZoneStates[player] ~= "safe" then
			notify(player, T(player, "weaponSafeOnly"), "warn")
			return
		end
		local lang = getLocale(player)
		local displayName = (lang == "ko") and skin.Name_ko or skin.Name_en
		if owned[key] then
			S.ActiveSkin[player] = key
			DZ.pushWeaponAttributes(player)
			if ZoneStates[player] == "danger" then
				giveEquippedWeapon(player)
			end
			savePlayerData(player)
			notify(player, T(player, "skinApplied", displayName), "good")
			return
		end
		if (S.Gems[player] or 0) < skin.Price then
			notify(player, T(player, "gemNotEnough", displayName, skin.Price, S.Gems[player] or 0), "bad")
			return
		end
		DZ.spendGems(player, skin.Price)
		owned[key] = true
		S.ActiveSkin[player] = key
		DZ.pushWeaponAttributes(player)
		savePlayerData(player)
		notify(player, T(player, "skinBought", displayName, skin.Price), "good")
		return
	end

	-- 💰 [1차] 부스터 구매 (보석 · 10분)
	if action == "booster" then
		local booster = DZ.Boosters[key]
		if not booster then return end
		if ZoneStates[player] ~= "safe" then
			notify(player, T(player, "weaponSafeOnly"), "warn")
			return
		end
		local lang = getLocale(player)
		local displayName = (lang == "ko") and booster.Name_ko or booster.Name_en
		if (S.Gems[player] or 0) < booster.Price then
			notify(player, T(player, "gemNotEnough", displayName, booster.Price, S.Gems[player] or 0), "bad")
			return
		end
		DZ.spendGems(player, booster.Price)
		local now = os.clock()
		if key == "coin2x" then
			S.CoinBoostUntil[player] = math.max(now, S.CoinBoostUntil[player] or 0) + booster.Duration
		else
			S.SpeedBoostUntil[player] = math.max(now, S.SpeedBoostUntil[player] or 0) + booster.Duration
			applyUpgradeToCharacter(player, "speed")
		end
		DZ.pushWeaponAttributes(player)
		savePlayerData(player)
		notify(player, T(player, "boostBought", displayName, booster.Price), "good")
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
-- 🎰 [v8] 행운 뽑기(가챠) — 코인 룰렛(8칸) · 보석 룰렛(8칸)
--   · 서버가 확률표(Weight 합 100)를 검증해서 당첨 슬롯(1~8)을 정하고 보상 지급
--   · 이미 보유한 무기/스킨이 당첨되면 중복 보상(코인)으로 깔끔히 환급!
-- ══════════════════════════════════════════════════════════════════════
DZ.GachaOrder = { "coin", "gem" }
DZ.Gacha = {
	coin = {
		Key = "coin", Icon = "🪙", Name_ko = "코인 뽑기", Name_en = "Coin Gacha",
		Currency = "coin", Cost = 300,
		Pools = {
			{ Rarity = "common",    Weight = 30, Kind = "coins", Icon = "🪙", Amount = 450,
				Desc_ko = "+450 코인", Desc_en = "+450 coins" },
			{ Rarity = "common",    Weight = 20, Kind = "coins", Icon = "🪙", Amount = 200,
				Desc_ko = "+200 코인", Desc_en = "+200 coins" },
			{ Rarity = "uncommon",  Weight = 25, Kind = "gems", Icon = "💎", Amount = 5,
				Desc_ko = "💎 +5 보석", Desc_en = "💎 +5 gems" },
			{ Rarity = "rare",      Weight = 8,  Kind = "weaponOrCoins", Icon = "🔫", Weapons = { "pistol", "grenade" }, FallbackCoins = 1000,
				Desc_ko = "권총·수류탄 (보유 시 +1,000 코인)", Desc_en = "Pistol/Grenade (or +1,000 coins)" },
			{ Rarity = "rare",      Weight = 7,  Kind = "coins", Icon = "🪙", Amount = 1000,
				Desc_ko = "+1,000 코인", Desc_en = "+1,000 coins" },
			{ Rarity = "epic",      Weight = 5,  Kind = "weaponOrCoins", Icon = "🔫", Weapons = { "rifle" }, FallbackCoins = 2000,
				Desc_ko = "돌격소총 (보유 시 +2,000 코인)", Desc_en = "Assault Rifle (or +2,000 coins)" },
			{ Rarity = "epic",      Weight = 3,  Kind = "coins", Icon = "🪙", Amount = 2000,
				Desc_ko = "+2,000 코인", Desc_en = "+2,000 coins" },
			{ Rarity = "legendary", Weight = 2,  Kind = "legendaryCoin", Icon = "🌟", Gems = 25, CoinBoost = 600,
				Desc_ko = "💎 +25 + 코인 2배 부스터(10분)", Desc_en = "💎 +25 + 2x Coin Boost (10 min)" },
		},
	},
	gem = {
		Key = "gem", Icon = "💎", Name_ko = "보석 뽑기", Name_en = "Gem Gacha",
		Currency = "gem", Cost = 15,
		Pools = {
			{ Rarity = "uncommon",  Weight = 20, Kind = "coinsAndSpeed", Icon = "⚡", Coins = 1200, SpeedBoost = 300,
				Desc_ko = "+1,200 코인 + 이속 부스터(5분)", Desc_en = "+1,200 coins + Speed Boost (5 min)" },
			{ Rarity = "uncommon",  Weight = 10, Kind = "coinsAndSpeed", Icon = "⚡", Coins = 700, SpeedBoost = 180,
				Desc_ko = "+700 코인 + 이속 부스터(3분)", Desc_en = "+700 coins + Speed Boost (3 min)" },
			{ Rarity = "uncommon",  Weight = 10, Kind = "coins", Icon = "🪙", Amount = 900,
				Desc_ko = "+900 코인", Desc_en = "+900 coins" },
			{ Rarity = "rare",      Weight = 15, Kind = "coins", Icon = "🪙", Amount = 2500,
				Desc_ko = "+2,500 코인", Desc_en = "+2,500 coins" },
			{ Rarity = "rare",      Weight = 15, Kind = "coinsOrSkin", Icon = "🎨", Coins = 2500, Skins = { "aurora", "shadow" },
				Desc_ko = "스킨(미보유) 또는 +2,500 코인", Desc_en = "Skin (unowned) or +2,500 coins" },
			{ Rarity = "epic",      Weight = 12, Kind = "coinBoostAndGems", Icon = "💎", CoinBoost = 600, Gems = 10,
				Desc_ko = "코인 2배 부스터(10분) + 💎 +10", Desc_en = "2x Coin Boost (10 min) + 💎 +10" },
			{ Rarity = "epic",      Weight = 8,  Kind = "coinBoostAndGems", Icon = "💎", CoinBoost = 300, Gems = 5,
				Desc_ko = "코인 2배 부스터(5분) + 💎 +5", Desc_en = "2x Coin Boost (5 min) + 💎 +5" },
			{ Rarity = "legendary", Weight = 10, Kind = "legendaryWeapon", Icon = "🌩️", Weapons = { "stormPistol", "laserRifle", "thunderGrenade" }, FallbackCoins = 6000,
				Desc_ko = "전설 무기 1종 해금·장착 (전부 보유 시 +6,000 코인)", Desc_en = "Legendary weapon unlocked (or +6,000 coins)" },
		},
	},
}

-- roll(0~1) → 당첨 풀 엔트리 + 슬롯 번호(1~8)
function DZ.pickGachaEntry(gachaKey, roll)
	local def = DZ.Gacha[gachaKey]
	if not def or not def.Pools then return nil, 0 end
	local total = 0
	for _, entry in ipairs(def.Pools) do
		total = total + (tonumber(entry.Weight) or 0)
	end
	if total <= 0 then return def.Pools[1], 1 end
	local r = math.clamp(tonumber(roll) or 0, 0, 0.999999) * total
	local acc = 0
	for slotIndex, entry in ipairs(def.Pools) do
		acc = acc + (tonumber(entry.Weight) or 0)
		if r < acc then
			return entry, slotIndex
		end
	end
	return def.Pools[#def.Pools], #def.Pools
end

-- 뽑기 실행 (fixedRoll 을 주면 테스트에서 운을 고정할 수 있음)
function DZ.rollGacha(player, gachaKey, fixedRoll)
	if not player or not player.Parent then return nil end
	local def = DZ.Gacha[gachaKey]
	if not def then return nil end
	if ZoneStates[player] ~= "safe" then
		notify(player, T(player, "shopSafeOnly"), "warn")
		return nil
	end
	if def.Currency == "coin" then
		if (Cash[player] or 0) < def.Cost then
			notify(player, T(player, "gachaNotEnoughCoin", formatNumber(def.Cost), formatNumber(Cash[player] or 0)), "bad")
			return nil
		end
		Cash[player] = (Cash[player] or 0) - def.Cost
		pushCash(player)
	else
		if (S.Gems[player] or 0) < def.Cost then
			notify(player, T(player, "gachaNotEnoughGem", def.Cost, S.Gems[player] or 0), "bad")
			return nil
		end
		DZ.spendGems(player, def.Cost)
	end

	local roll = fixedRoll
	if roll == nil then roll = math.random() end
	local entry, slotIndex = DZ.pickGachaEntry(gachaKey, roll)
	if not entry then return nil end

	local lang = getLocale(player)
	local ko = (lang == "ko")
	local rarityInfo = DZ.RarityInfo[entry.Rarity] or { ko = entry.Rarity, en = entry.Rarity }
	local now = os.clock()
	local kind = entry.Kind
	local icon = entry.Icon or "🎁"
	local rewardKo = ""
	local rewardEn = ""

	if kind == "coins" then
		local amount = math.max(0, math.floor(tonumber(entry.Amount) or 0))
		Cash[player] = (Cash[player] or 0) + amount
		pushCash(player)
		rewardKo = string.format("+%s 코인", formatNumber(amount))
		rewardEn = string.format("+%s coins", formatNumber(amount))
	elseif kind == "gems" then
		local amount = math.max(0, math.floor(tonumber(entry.Amount) or 0))
		DZ.addGems(player, amount)
		rewardKo = string.format("💎 +%d 보석", amount)
		rewardEn = string.format("💎 +%d gems", amount)
	elseif kind == "weaponOrCoins" or kind == "legendaryWeapon" then
		local owned = S.OwnedWeapons[player]
		local grantedKey = nil
		if owned then
			for _, weaponKey in ipairs(entry.Weapons or {}) do
				if not owned[weaponKey] and DZ.Weapons[weaponKey] then
					grantedKey = weaponKey
					break
				end
			end
		end
		if grantedKey then
			owned[grantedKey] = true
			S.EquippedWeapon[player] = grantedKey
			DZ.pushWeaponAttributes(player)
			local weaponDef = DZ.Weapons[grantedKey]
			icon = weaponDef.Icon or icon
			if ko then
				rewardKo = weaponDef.Name_ko .. " 해금 · 바로 장착!"
				rewardEn = weaponDef.Name_en .. " unlocked & equipped!"
			else
				rewardKo = weaponDef.Name_ko .. " 해금 · 바로 장착!"
				rewardEn = weaponDef.Name_en .. " unlocked & equipped!"
			end
		else
			local fallback = math.max(0, math.floor(tonumber(entry.FallbackCoins) or 0))
			Cash[player] = (Cash[player] or 0) + fallback
			pushCash(player)
			icon = "🪙"
			rewardKo = string.format("+%s 코인 (중복 보상 환급)", formatNumber(fallback))
			rewardEn = string.format("+%s coins (duplicate refund)", formatNumber(fallback))
		end
	elseif kind == "legendaryCoin" then
		local gems = math.max(0, math.floor(tonumber(entry.Gems) or 0))
		local boost = math.max(0, math.floor(tonumber(entry.CoinBoost) or 0))
		DZ.addGems(player, gems)
		S.CoinBoostUntil[player] = math.max(now, S.CoinBoostUntil[player] or 0) + boost
		DZ.pushWeaponAttributes(player)
		rewardKo = string.format("💎 +%d 보석 + 코인 2배 부스터(%d분)!", gems, math.floor(boost / 60))
		rewardEn = string.format("💎 +%d gems + 2x Coin Boost (%d min)!", gems, math.floor(boost / 60))
	elseif kind == "coinsAndSpeed" then
		local coins = math.max(0, math.floor(tonumber(entry.Coins) or 0))
		local boost = math.max(0, math.floor(tonumber(entry.SpeedBoost) or 0))
		Cash[player] = (Cash[player] or 0) + coins
		pushCash(player)
		S.SpeedBoostUntil[player] = math.max(now, S.SpeedBoostUntil[player] or 0) + boost
		applyUpgradeToCharacter(player, "speed")
		DZ.pushWeaponAttributes(player)
		rewardKo = string.format("+%s 코인 + 이속 부스터(%d분)!", formatNumber(coins), math.floor(boost / 60))
		rewardEn = string.format("+%s coins + Speed Boost (%d min)!", formatNumber(coins), math.floor(boost / 60))
	elseif kind == "coinsOrSkin" then
		local ownedSkins = S.OwnedSkins[player]
		local skinKey = nil
		if ownedSkins then
			for _, candidate in ipairs(entry.Skins or {}) do
				if not ownedSkins[candidate] and DZ.Skins[candidate] then
					skinKey = candidate
					break
				end
			end
		end
		if skinKey then
			ownedSkins[skinKey] = true
			S.ActiveSkin[player] = skinKey
			DZ.pushWeaponAttributes(player)
			local skin = DZ.Skins[skinKey]
			icon = skin.Icon or icon
			rewardKo = skin.Name_ko .. " 스킨 해금 · 적용!"
			rewardEn = skin.Name_en .. " skin unlocked & applied!"
		else
			local coins = math.max(0, math.floor(tonumber(entry.Coins) or 0))
			Cash[player] = (Cash[player] or 0) + coins
			pushCash(player)
			icon = "🪙"
			rewardKo = string.format("+%s 코인 (중복 스킨 환급)", formatNumber(coins))
			rewardEn = string.format("+%s coins (duplicate skin refund)", formatNumber(coins))
		end
	elseif kind == "coinBoostAndGems" then
		local gems = math.max(0, math.floor(tonumber(entry.Gems) or 0))
		local boost = math.max(0, math.floor(tonumber(entry.CoinBoost) or 0))
		S.CoinBoostUntil[player] = math.max(now, S.CoinBoostUntil[player] or 0) + boost
		DZ.addGems(player, gems)
		DZ.pushWeaponAttributes(player)
		rewardKo = string.format("코인 2배 부스터(%d분) + 💎 +%d!", math.floor(boost / 60), gems)
		rewardEn = string.format("2x Coin Boost (%d min) + 💎 +%d!", math.floor(boost / 60), gems)
	end

	S.GachaCount[player] = (S.GachaCount[player] or 0) + 1
	savePlayerData(player)
	refreshRankingBoard()

	local resultText = ko and rewardKo or rewardEn
	local payload = table.concat({ gachaKey, entry.Rarity, icon, rewardKo, rewardEn, tostring(slotIndex) }, "|")
	UiRemote:FireClient(player, "gacha", payload)
	notify(player, T(player, "gachaResult", def["Name_" .. lang] or def.Name_ko, rarityInfo[lang] or rarityInfo.ko, resultText), "good")
	return {
		Key = gachaKey,
		SlotIndex = slotIndex,
		Rarity = entry.Rarity,
		Icon = icon,
		RewardKo = rewardKo,
		RewardEn = rewardEn,
	}
end

-- ══════════════════════════════════════════════════════════════════════
-- 🏰 18-2. [2차] 개인 약탈 기지 · 금고 · 방어 시스템
--   · 기지 슬롯 6곳 — 위험구역 양옆 바깥 (Slot 1~3 왼쪽 / Slot 4~6 오른쪽)
--   · 접속하면 빈 슬롯 자동 배정 → 바닥 · 외벽 · 출입문 · 금고 · 관리 단말기 자동 건축
--   · 기지 단말기(E) → 기지 관리 창 : 업그레이드(Lv1~3) · 금고 예치/출금/이자
--   · 방어 시설 : 자동 포탑 ×2 · 레이저 함정 ×2 · 경비 로봇 ×1 · 강화 금고 방어막 ×1
--   · 다른 사람 기지에 침입 → 출입문을 부수고 금고 앞에서 E 홀드(2.5초) → 금고 털기!
--     (수배 ★+1 · 현상금 ↑ · 45초 보호막 · 주인에게 침입/도난 경고 토스트)
-- ══════════════════════════════════════════════════════════════════════
function DZ.baseLevelConfig(level)
	local clamped = math.clamp(math.floor(tonumber(level) or 1), 1, DZ.BaseMaxLevel)
	return DZ.BaseLevels[clamped] or DZ.BaseLevels[1], clamped
end

function DZ.defaultBaseDefenses()
	return { turret = 0, laser = 0, guard = 0, shield = 0 }
end

function DZ.formatClock(seconds)
	local total = math.max(0, math.floor(tonumber(seconds) or 0))
	return string.format("%d:%02d", math.floor(total / 60), total % 60)
end

-- 기지 사각형(XZ) 안에 있는지 (margin 만큼 바깥 여유 포함)
function DZ.isInsideBase(slot, position, margin)
	if not slot or not position then return false end
	local reach = DZ.BaseConfig.HalfSize + (tonumber(margin) or 0.6)
	local dx = position.X - slot.X
	local dz = position.Z - slot.Z
	return math.abs(dx) <= reach and math.abs(dz) <= reach
		and position.Y >= slot.TopY - 6 and position.Y <= slot.TopY + 18
end

function DZ.getBaseSlotByIndex(index)
	local num = tonumber(index) or 0
	if num <= 0 then return nil end
	return DZ.BaseSlots[num]
end

-- 이 좌표가 '주인이 있는 기지' 안(또는 여유 반경 안)인지 → 그 슬롯 반환
function DZ.getBaseSlotAtPosition(position, margin)
	if not position then return nil end
	local reach = tonumber(margin) or 0.6
	for index = 1, #DZ.BaseSlots do
		local slot = DZ.BaseSlots[index]
		if slot and slot.Owner and DZ.isInsideBase(slot, position, reach) then
			return slot
		end
	end
	return nil
end

-- 침입자(player)가 들어가 있는 '남의 기지' 슬롯 반환 (여유 반경 = 기지 앞 침입로 포함)
function DZ.getEnemyBaseAtPos(position, player, margin)
	local slot = DZ.getBaseSlotAtPosition(position, margin or DZ.BaseConfig.RaidApron)
	if slot and slot.Owner and slot.Owner ~= player then
		return slot
	end
	return nil
end

-- ── [맵 건축] 기지 슬롯 6곳의 고정 발판 + 안내판 (서버 시작 시 buildGeneratedMap 이 호출) ──
-- ── [맵 건축] 기지 슬롯 6곳의 고정 발판 + 안내판 + 하늘 위 닉네임 표지판 (서버 시작 시 buildGeneratedMap 이 호출) ──
function DZ.buildPlayerBases(mapFolder)
	local basesFolder = Instance.new("Folder")
	basesFolder.Name = "PlayerBases"
	basesFolder.Parent = mapFolder
	local cfg = DZ.BaseConfig
	local half = cfg.HalfSize
	local trimOpts = { canCollide = false, canQuery = false, canTouch = false, castShadow = false }
	for index = 1, cfg.SlotCount do
		local pos = DZ.BaseSlotPositions[index]
		local slot = {
			Index = index,
			X = pos.x, Z = pos.z,
			TopY = cfg.FloorTopY,
			DirX = (pos.x < 0) and 1 or -1,   -- 입구가 광장(안쪽)을 향하는 방향
			Owner = nil,
			SlotFolder = nil, BaseFolder = nil, Sign = nil, SkySign = nil, Pad = nil,
			Door = nil, DoorHP = 0, DoorMaxHP = 0, DoorBrokenUntil = 0, DoorWarned = false,
			Vault = nil, VaultCore = nil, VaultPrompt = nil, VaultHP = 0, VaultMaxHP = 0, VaultBroken = false,
			VaultShieldRing = nil,
			Terminal = nil, TerminalPrompt = nil,
			TurretModels = {}, LaserModels = {}, GuardModel = nil, Guard = nil,
			CustomBlocks = {}, CustomTurrets = {}, CustomLasers = {},   -- 🔨 [v11] 직접 지은 블록/포탑/레이저
		}
		DZ.BaseSlots[index] = slot
		local slotFolder = Instance.new("Folder")
		slotFolder.Name = "Slot" .. tostring(index)
		slotFolder.Parent = basesFolder
		slot.SlotFolder = slotFolder

		local padColor = Color3.fromRGB(48, 54, 64)
		slot.Pad = newMapPart(slotFolder, "BasePad", Vector3.new(half * 2, 0.5, half * 2), CFrame.new(slot.X, 0.25, slot.Z), padColor, Enum.Material.SmoothPlastic)
		-- 발판 테두리 네온 라인 (빈 슬롯 = 은은한 청록)
		local trimColor = Color3.fromRGB(36, 176, 164)
		newMapPart(slotFolder, "PadTrimBack", Vector3.new(half * 2, 0.12, 0.6), CFrame.new(slot.X, 0.54, slot.Z - (half - 0.4)), trimColor, Enum.Material.SmoothPlastic, trimOpts)
		newMapPart(slotFolder, "PadTrimFront", Vector3.new(half * 2, 0.12, 0.6), CFrame.new(slot.X, 0.54, slot.Z + (half - 0.4)), trimColor, Enum.Material.SmoothPlastic, trimOpts)
		newMapPart(slotFolder, "PadTrimLeft", Vector3.new(0.6, 0.12, half * 2), CFrame.new(slot.X - (half - 0.4), 0.54, slot.Z), trimColor, Enum.Material.SmoothPlastic, trimOpts)
		newMapPart(slotFolder, "PadTrimRight", Vector3.new(0.6, 0.12, half * 2), CFrame.new(slot.X + (half - 0.4), 0.54, slot.Z), trimColor, Enum.Material.SmoothPlastic, trimOpts)
		-- 64×64 터 모서리 파일런 4개 (멀리서도 기지 터가 한눈에 보이게)
		for cornerIndex, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
			local px, pz = slot.X + corner[1] * (half - 2.0), slot.Z + corner[2] * (half - 2.0)
			newMapPart(slotFolder, "PadPylon_" .. cornerIndex, Vector3.new(1.6, 3.6, 1.6), CFrame.new(px, 2.3, pz), Color3.fromRGB(40, 46, 56), Enum.Material.Metal)
			local cap = newMapPart(slotFolder, "PadPylonGlow_" .. cornerIndex, Vector3.new(1.9, 0.5, 1.9), CFrame.new(px, 4.3, pz), Color3.fromRGB(36, 176, 164), Enum.Material.SmoothPlastic, trimOpts)
			addPointLight(cap, Color3.fromRGB(36, 176, 164), 1.2, 16)
		end

		-- 슬롯 안내판 (빈 슬롯 / 주인 이름은 클라이언트가 자기 언어로 3D 글자로 표시)
		local sign = newMapPart(slotFolder, "BaseSign", Vector3.new(14, 3.4, 0.6), CFrame.new(slot.X, cfg.FloorTopY + 16.6, slot.Z), Color3.fromRGB(24, 30, 40), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
		sign:SetAttribute("DZ_WorldText", "baseslot")
		sign:SetAttribute("BaseIndex", index)
		sign:SetAttribute("OwnerName", "")
		sign:SetAttribute("OwnerLevel", 0)
		addPointLight(sign, Color3.fromRGB(0, 170, 190), 1.0, 24)
		slot.Sign = sign

		-- 🏠 하늘 위 닉네임 표지판 (바닥에서 44스터드 상공 · 주인이 배정되면 그 주인 닉네임이 뜨고 빈 슬롯은 숨겨짐)
		local skySign = newMapPart(slotFolder, "BaseSkySign", Vector3.new(0.4, 0.4, 0.4), CFrame.new(slot.X, cfg.FloorTopY + cfg.SkySignHeight, slot.Z), Color3.fromRGB(255, 220, 120), Enum.Material.SmoothPlastic, trimOpts)
		skySign.Transparency = 1
		skySign:SetAttribute("DZ_WorldText", "basesky")
		skySign:SetAttribute("BaseIndex", index)
		skySign:SetAttribute("OwnerName", "")
		skySign:SetAttribute("OwnerLevel", 0)
		slot.SkySign = skySign
	end
end

-- 맵을 다시 세울 때 기존 기지 슬롯 참조 정리
function DZ.resetPlayerBases()
	for index = 1, #DZ.BaseSlots do
		local slot = DZ.BaseSlots[index]
		if slot then
			if slot.BaseFolder then slot.BaseFolder:Destroy() end
			if slot.SlotFolder then slot.SlotFolder:Destroy() end
		end
	end
	DZ.BaseSlots = {}
end

function DZ.setGuardPosition(slot, pos)
	if not slot or not slot.GuardModel then return end
	for _, entry in ipairs(slot.GuardModel.Parts) do
		if entry.Part and entry.Part.Parent then
			entry.Part.CFrame = CFrame.new(pos + entry.Offset)
		end
	end
end

function DZ.setGuardVisible(slot, visible)
	if not slot or not slot.GuardModel then return end
	for _, entry in ipairs(slot.GuardModel.Parts) do
		if entry.Part and entry.Part.Parent then
			entry.Part.Transparency = visible and 0 or 1
			entry.Part.CanQuery = visible
		end
	end
end

function DZ.setTurretAliveVisual(turret, alive)
	if not turret then return end
	if turret.HeadPart and turret.HeadPart.Parent then turret.HeadPart.Transparency = alive and 0 or 1 end
	if turret.BarrelPart and turret.BarrelPart.Parent then turret.BarrelPart.Transparency = alive and 0 or 1 end
	if turret.EyePart and turret.EyePart.Parent then turret.EyePart.Transparency = alive and 0 or 1 end
	if turret.BasePart and turret.BasePart.Parent then
		turret.BasePart.Color = alive and Color3.fromRGB(48, 56, 74) or Color3.fromRGB(30, 30, 34)
		turret.BasePart.CanQuery = alive
	end
end

function DZ.getGuardPatrolPoints(slot)
	local topY = slot.TopY
	local dirX = slot.DirX
	return {
		Vector3.new(slot.X + dirX * 12, topY, slot.Z),
		Vector3.new(slot.X - dirX * 6, topY, slot.Z + 12),
		Vector3.new(slot.X - dirX * 6, topY, slot.Z - 12),
	}
end

-- 현금/보석으로 산 방어 시설 부품을 실제 기지 안에 다시 세움 (64×64 스케일)
function DZ.rebuildBaseDefenses(slot)
	local owner = slot and slot.Owner
	if not owner or not slot.Folder then return end
	local def = S.BaseDefenses[owner] or DZ.defaultBaseDefenses()
	local cfg = DZ.BaseConfig
	local x, z, topY, dirX, half = slot.X, slot.Z, slot.TopY, slot.DirX, cfg.HalfSize

	-- 기존 방어 부품 정리
	if slot.Folder then
		for _, child in ipairs(slot.Folder:GetChildren()) do
			local name = tostring(child.Name)
			if string.sub(name, 1, 6) == "Turret" or string.sub(name, 1, 5) == "Laser" or string.sub(name, 1, 5) == "Guard" or name == "VaultShield" then
				child:Destroy()
			end
		end
	end
	slot.TurretModels = {}
	slot.LaserModels = {}
	slot.GuardModel = nil
	slot.Guard = nil
	slot.VaultShieldRing = nil

	-- ① 자동 포탑 (최대 2대 — 금고 앞 양쪽 모서리 · 64×64 기지에 맞게 커진 스케일)
	local turretDef = DZ.BaseDefenses.turret
	local turretSpots = {
		{ dx = -(half - 12), dz = -(half - 12) },
		{ dx = -(half - 12), dz =  (half - 12) },
	}
	local turretCount = math.clamp(math.floor(tonumber(def.turret) or 0), 0, turretDef.Max)
	for i = 1, turretCount do
		local spot = turretSpots[i]
		if spot then
			local tx, tz = x + dirX * spot.dx, z + spot.dz
			local basePartLocal = newMapPart(slot.Folder, "Turret" .. tostring(i) .. "_Base", Vector3.new(2.6, 2.2, 2.6), CFrame.new(tx, topY + 1.1, tz), Color3.fromRGB(48, 56, 74), Enum.Material.Metal)
			local head = newMapPart(slot.Folder, "Turret" .. tostring(i) .. "_Head", Vector3.new(2.8, 1.8, 2.8), CFrame.new(tx, topY + 3.2, tz), Color3.fromRGB(70, 80, 104), Enum.Material.Metal)
			local barrel = newMapPart(slot.Folder, "Turret" .. tostring(i) .. "_Barrel", Vector3.new(1.4, 0.6, 0.6), CFrame.new(tx + dirX * 1.6, topY + 3.2, tz), Color3.fromRGB(255, 110, 110), Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
			local eye = newMapPart(slot.Folder, "Turret" .. tostring(i) .. "_Eye", Vector3.new(0.7, 0.7, 0.7), CFrame.new(tx + dirX * 1.2, topY + 3.5, tz), Color3.fromRGB(255, 90, 90), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })
			addPointLight(eye, Color3.fromRGB(255, 90, 90), 1.0, 14)
			slot.TurretModels[i] = {
				Index = i,
				Pos = Vector3.new(tx, topY + 3.2, tz),
				BasePart = basePartLocal, HeadPart = head, BarrelPart = barrel, EyePart = eye,
				Alive = true, HP = turretDef.HP, MaxHP = turretDef.HP,
				LastShot = 0, DeadUntil = 0,
			}
		end
	end

	-- 2 레이저 함정 (최대 2개 — 입구 안쪽 24스터드 · 기지 중앙 8스터드)
	local laserDef = DZ.BaseDefenses.laser
	local laserSpots = { half - 8, 8 }
	local laserCount = math.clamp(math.floor(tonumber(def.laser) or 0), 0, laserDef.Max)
	for i = 1, laserCount do
		local inward = laserSpots[i]
		if inward then
			local lx = x + dirX * inward
			local beam = newMapPart(slot.Folder, "Laser" .. tostring(i) .. "_Beam", Vector3.new(0.32, 0.32, half * 2 - 3), CFrame.new(lx, topY + 1.6, z), Color3.fromRGB(255, 50, 50), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, canTouch = false, castShadow = false })
			beam.Transparency = 0.25
			newMapPart(slot.Folder, "Laser" .. tostring(i) .. "_EmitterA", Vector3.new(0.9, 3.4, 0.9), CFrame.new(lx, topY + 1.6, z - (half - 1.6)), Color3.fromRGB(60, 66, 84), Enum.Material.Metal, { canCollide = false })
			newMapPart(slot.Folder, "Laser" .. tostring(i) .. "_EmitterB", Vector3.new(0.9, 3.4, 0.9), CFrame.new(lx, topY + 1.6, z + (half - 1.6)), Color3.fromRGB(60, 66, 84), Enum.Material.Metal, { canCollide = false })
			slot.LaserModels[i] = { Index = i, Beam = beam, BeamX = lx, BeamY = topY + 1.6, BeamHalf = half - 1.6, LastZap = 0 }
		end
	end

	-- ③ 경비 로봇 (최대 1대 — 기지 중앙에서 순찰)
	local guardDef = DZ.BaseDefenses.guard
	if math.floor(tonumber(def.guard) or 0) >= 1 then
		local spawnPos = Vector3.new(x, topY, z)
		local body = newMapPart(slot.Folder, "Guard_Body", Vector3.new(2.2, 2.8, 1.6), CFrame.new(spawnPos.X, topY + 1.5, spawnPos.Z), Color3.fromRGB(88, 112, 150), Enum.Material.Metal)
		local head = newMapPart(slot.Folder, "Guard_Head", Vector3.new(1.5, 1.5, 1.5), CFrame.new(spawnPos.X, topY + 3.6, spawnPos.Z), Color3.fromRGB(120, 140, 176), Enum.Material.Metal, { shape = Enum.PartType.Ball })
		local eye = newMapPart(slot.Folder, "Guard_Eye", Vector3.new(0.6, 0.6, 0.6), CFrame.new(spawnPos.X + dirX * 0.8, topY + 3.75, spawnPos.Z), Color3.fromRGB(90, 220, 255), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })
		addPointLight(eye, Color3.fromRGB(90, 220, 255), 1.0, 14)
		slot.GuardModel = {
			Parts = {
				{ Part = body, Offset = Vector3.new(0, 1.5, 0) },
				{ Part = head, Offset = Vector3.new(0, 3.6, 0) },
				{ Part = eye, Offset = Vector3.new(dirX * 0.8, 3.75, 0) },
			},
		}
		slot.Guard = { Pos = spawnPos, SpawnPos = spawnPos, HP = guardDef.HP, MaxHP = guardDef.HP, Alive = true, LastAttack = 0, RespawnAt = 0, PatrolIndex = 1 }
		DZ.setGuardPosition(slot, spawnPos)
	end

	-- ④ 강화 금고 방어막 (금고 둘레 에너지 보호막)
	if math.floor(tonumber(def.shield) or 0) >= 1 then
		local ring = newMapPart(slot.Folder, "VaultShield", Vector3.new(9.0, 8.0, 9.6), CFrame.new(x - dirX * (half - 6), topY + 3.2, z), Color3.fromRGB(80, 200, 255), Enum.Material.ForceField, { canCollide = false, canQuery = false, canTouch = false, castShadow = false })
		ring.Transparency = 0.65
		slot.VaultShieldRing = ring
	end
end

function DZ.updateBaseSign(slot)
	if not slot or not slot.Sign then return end
	local owner = slot.Owner
	if owner then
		slot.Sign:SetAttribute("OwnerName", owner.DisplayName)
		slot.Sign:SetAttribute("OwnerLevel", S.BaseLevel[owner] or 1)
	else
		slot.Sign:SetAttribute("OwnerName", "")
		slot.Sign:SetAttribute("OwnerLevel", 0)
	end
	if slot.SkySign then
		if owner then
			slot.SkySign:SetAttribute("OwnerName", owner.DisplayName)
			slot.SkySign:SetAttribute("OwnerLevel", S.BaseLevel[owner] or 1)
		else
			slot.SkySign:SetAttribute("OwnerName", "")
			slot.SkySign:SetAttribute("OwnerLevel", 0)
		end
	end
end

-- 금고 겉모습·3D 안내가 읽는 속성 갱신 (보관액 · 이자 · 보호막 · 손상 여부)
function DZ.updateVaultVisuals(slot)
	local owner = slot and slot.Owner
	local vault = slot and slot.Vault
	if not owner or not vault then return end
	local now = os.clock()
	local shielded = (S.BaseRaidCooldown[owner] or 0) > now
	vault:SetAttribute("OwnerName", owner.DisplayName)
	vault:SetAttribute("OwnerLevel", math.clamp(math.floor(tonumber(S.BaseLevel[owner]) or 1), 1, DZ.BaseMaxLevel))
	vault:SetAttribute("Stored", math.max(0, math.floor(S.Vault[owner] or 0)))
	vault:SetAttribute("Yield", math.max(0, math.floor(S.VaultYield[owner] or 0)))
	vault:SetAttribute("Shielded", shielded)
	vault:SetAttribute("Broken", slot.VaultBroken == true)
	if slot.VaultCore and slot.VaultCore.Parent then
		local lv = DZ.BaseLevels[math.clamp(math.floor(tonumber(S.BaseLevel[owner]) or 1), 1, DZ.BaseMaxLevel)]
		if shielded then
			slot.VaultCore.Color = Color3.fromRGB(80, 200, 255)
		elseif slot.VaultBroken then
			slot.VaultCore.Color = Color3.fromRGB(255, 70, 70)
		else
			slot.VaultCore.Color = lv.Accent
		end
	end
end

function DZ.clearDynamicBase(slot)
	if slot.BaseFolder then slot.BaseFolder:Destroy() end
	slot.BaseFolder = nil
	slot.Folder = nil
	slot.Door = nil
	slot.DoorHP = 0
	slot.DoorMaxHP = 0
	slot.DoorBrokenUntil = 0
	slot.DoorWarned = false
	slot.Vault = nil
	slot.VaultCore = nil
	slot.VaultPrompt = nil
	slot.VaultHP = 0
	slot.VaultMaxHP = 0
	slot.VaultBroken = false
	slot.VaultShieldRing = nil
	slot.Terminal = nil
	slot.TerminalPrompt = nil
	slot.TurretModels = {}
	slot.LaserModels = {}
	slot.GuardModel = nil
	slot.Guard = nil
	slot.CustomBlocks = {}
	slot.CustomTurrets = {}
	slot.CustomLasers = {}
	DZ.updateBaseSign(slot)
end

-- ══════════════════════════════════════════════════════════════════════
-- 🔨 [v11] 플레이어 직접 건축 — 그리드 스냅 · 충돌/금지 구역 검증 · 모델 생성 · 저장/복원
-- ══════════════════════════════════════════════════════════════════════
-- 회전(yaw)된 로컬 (dx, dz) 오프셋 → 월드 XZ 오프셋
DZ.buildRotOffset = function(dx, dz, rot)
	local r = math.rad(rot or 0)
	local c, s = math.cos(r), math.sin(r)
	return dx * c + dz * s, -dx * s + dz * c
end

-- 블록 종류·회전별 XZ 반폭 (8×10×2 벽 → 4×1 / 1×4 · 8×8 타일 → 4×4 · 경사로 8×10 → 4×5 · 포탑 1.5 · 레이저 4×1)
function DZ.getBuildFootprint(blockType, rot)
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

-- 이 자리에 지으면 안 되는 곳 (금고실 12×12 · 관리 단말기 · 출입문 통로 · 모서리 감시탑 4개)
function DZ.isBuildBlockedZone(slot, worldX, worldZ)
	if not slot then return true end
	local cfg = DZ.BaseConfig
	local half = cfg.HalfSize
	local dx = worldX - slot.X
	local dz = worldZ - slot.Z
	local vaultX = -slot.DirX * (half - 6)
	if math.abs(dx - vaultX) <= 6.6 and math.abs(dz) <= 6.6 then return true end
	local termX = slot.DirX * (half - 8)
	if math.abs(dx - termX) <= 2.6 and math.abs(dz + 12) <= 2.6 then return true end
	if math.abs(dz) <= cfg.DoorHalfWidth + 1.5 and (dx * slot.DirX) >= half - 5.0 then return true end
	local towerOff = half - 5.5
	for _, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		if math.abs(dx - corner[1] * towerOff) <= 4.8 and math.abs(dz - corner[2] * towerOff) <= 4.8 then
			return true
		end
	end
	return false
end

DZ.buildOverlaps = function(list, blockType, rot, gx, gz, level, ignoreId)
	local w, d = DZ.getBuildFootprint(blockType, rot)
	for _, e in ipairs(list or {}) do
		if e.Level == level and e.Id ~= ignoreId then
			local ew, ed = DZ.getBuildFootprint(e.Type, e.Rot or 0)
			if math.abs(e.GX - gx) < (ew + w) - 0.2 and math.abs(e.GZ - gz) < (ed + d) - 0.2 then
				return true
			end
		end
	end
	return false
end

-- 직접 지은 블록 개수 (일반 블록, 포탑, 레이저)
function DZ.countCustomBlocks(player)
	local blocks, turrets, lasers = 0, 0, 0
	for _, e in ipairs((player and S.CustomBlocks[player]) or {}) do
		if e.Type == "turret" then
			turrets = turrets + 1
		elseif e.Type == "laser" then
			lasers = lasers + 1
		else
			blocks = blocks + 1
		end
	end
	return blocks, turrets, lasers
end

-- HUD·테스트가 읽는 Attribute (CustomBlockCount / CustomTurretCount / CustomLaserCount)
function DZ.pushCustomBuildAttributes(player)
	if not player or not player.Parent then return end
	local blocks, turrets, lasers = DZ.countCustomBlocks(player)
	player:SetAttribute("CustomBlockCount", blocks)
	player:SetAttribute("CustomTurretCount", turrets)
	player:SetAttribute("CustomLaserCount", lasers)
end

-- DataStore 에서 불러온 CustomBlocks 정리 (잘못된 값 버리기 · 4스터드 스냅 · 최대 개수 제한)
function DZ.sanitizeCustomBlocks(entries)
	local out = {}
	if type(entries) ~= "table" then return out end
	local grid = DZ.BuildGrid or 4
	local half = DZ.BaseConfig.HalfSize
	local blocks, turrets, lasers = 0, 0, 0
	for _, raw in ipairs(entries) do
		if type(raw) == "table" then
			local t = tostring(raw.Type or "")
			local def = DZ.BuildDefs[t]
			local gx = tonumber(raw.GX)
			local gz = tonumber(raw.GZ)
			if def and gx and gz then
				local sx = math.floor(gx / grid + 0.5) * grid
				local sz = math.floor(gz / grid + 0.5) * grid
				local lvl = math.clamp(math.floor(tonumber(raw.Level) or 0), 0, 1)
				local angle = math.floor(((tonumber(raw.Rot) or 0) % 360) / 90) * 90
				if angle < 0 then angle = angle + 360 end
				local w, d = DZ.getBuildFootprint(t, angle)
				local okBound = math.abs(sx) + w <= half - 1 and math.abs(sz) + d <= half - 1
				local okLevel = not (t == "floor" and lvl < 1)
				local okCount = true
				if t == "turret" then
					okCount = turrets < DZ.BuildMaxTurrets
				elseif t == "laser" then
					okCount = lasers < DZ.BuildMaxLasers
				else
					okCount = blocks < DZ.BuildMaxBlocks
				end
				if okBound and okLevel and okCount and not DZ.buildOverlaps(out, t, angle, sx, sz, lvl, nil) then
					table.insert(out, { Id = #out + 1, Type = t, GX = sx, GZ = sz, Level = lvl, Rot = angle, Cost = def.Cost })
					if t == "turret" then
						turrets = turrets + 1
					elseif t == "laser" then
						lasers = lasers + 1
					else
						blocks = blocks + 1
					end
				end
			end
		end
	end
	return out
end

-- 블록 하나의 실제 파트 모델을 기지의 CustomBlocks 폴더에 생성
function DZ.spawnCustomBlockModel(slot, entry)
	if not slot or not slot.Folder or not entry then return nil end
	local def = DZ.BuildDefs[entry.Type]
	if not def then return nil end
	local folder = slot.Folder:FindFirstChild("CustomBlocks")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "CustomBlocks"
		folder.Parent = slot.Folder
	end
	local old = folder:FindFirstChild("Block_" .. tostring(entry.Id))
	if old then old:Destroy() end
	local model = Instance.new("Model")
	model.Name = "Block_" .. tostring(entry.Id)
	model:SetAttribute("DZ_BuildType", entry.Type)
	model:SetAttribute("BlockId", entry.Id)
	model:SetAttribute("GX", entry.GX)
	model:SetAttribute("GZ", entry.GZ)
	model:SetAttribute("Level", entry.Level)
	model:SetAttribute("Rot", entry.Rot)
	model:SetAttribute("Cost", entry.Cost or def.Cost)
	model:SetAttribute("Display_ko", def.Name_ko)
	model:SetAttribute("Display_en", def.Name_en)
	model.Parent = folder

	local wx = slot.X + entry.GX
	local wz = slot.Z + entry.GZ
	local baseY = slot.TopY + (entry.Level or 0) * DZ.BuildLevelHeight
	local rot = entry.Rot or 0
	local yaw = math.rad(rot)
	local steel = Color3.fromRGB(48, 54, 64)
	local steelLight = Color3.fromRGB(72, 82, 98)
	local mint = Color3.fromRGB(36, 176, 164)
	local glass = Color3.fromRGB(135, 215, 235)
	local dark = Color3.fromRGB(34, 40, 50)
	local opts = { canCollide = false, canQuery = false, canTouch = false, castShadow = false }
	local main = nil

	if entry.Type == "wall" then
		main = newMapPart(model, "Block_Main", Vector3.new(8, 10, 2), CFrame.new(wx, baseY + 5, wz), steel, Enum.Material.Metal, { rotation = rot })
		newMapPart(model, "Block_TopTrim", Vector3.new(8.2, 0.45, 2.2), CFrame.new(wx, baseY + 10.2, wz), mint, Enum.Material.SmoothPlastic, { rotation = rot })
		newMapPart(model, "Block_BaseTrim", Vector3.new(8.2, 0.4, 2.4), CFrame.new(wx, baseY + 0.2, wz), steelLight, Enum.Material.Metal, { rotation = rot })
		for _, side in ipairs({ -1, 1 }) do
			local ox, oz = DZ.buildRotOffset(side * 3.7, 0, rot)
			newMapPart(model, "Block_Rib_" .. ((side < 0) and "L" or "R"), Vector3.new(0.5, 9.0, 2.25), CFrame.new(wx + ox, baseY + 5.1, wz + oz), steelLight, Enum.Material.Metal, { rotation = rot })
		end
	elseif entry.Type == "window" then
		main = newMapPart(model, "Block_Main", Vector3.new(8, 3.6, 2), CFrame.new(wx, baseY + 1.8, wz), steel, Enum.Material.Metal, { rotation = rot })
		newMapPart(model, "Block_Sill", Vector3.new(8.2, 0.3, 2.3), CFrame.new(wx, baseY + 3.65, wz), steelLight, Enum.Material.Metal, { rotation = rot })
		newMapPart(model, "Block_Glass", Vector3.new(7.3, 5.8, 0.5), CFrame.new(wx, baseY + 6.3, wz), glass, Enum.Material.Glass, { rotation = rot, transparency = 0.45 })
		newMapPart(model, "Block_MidBar", Vector3.new(7.4, 0.3, 0.7), CFrame.new(wx, baseY + 6.3, wz), steel, Enum.Material.Metal, { rotation = rot })
		newMapPart(model, "Block_TopTrim", Vector3.new(8, 0.6, 2.2), CFrame.new(wx, baseY + 9.7, wz), mint, Enum.Material.SmoothPlastic, { rotation = rot })
		for _, side in ipairs({ -1, 1 }) do
			local ox, oz = DZ.buildRotOffset(side * 3.75, 0, rot)
			newMapPart(model, "Block_Post_" .. ((side < 0) and "L" or "R"), Vector3.new(0.5, 6.0, 2.2), CFrame.new(wx + ox, baseY + 6.9, wz + oz), steelLight, Enum.Material.Metal, { rotation = rot })
		end
	elseif entry.Type == "ramp" then
		local rampCF = CFrame.new(wx, baseY + 5, wz) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(-math.rad(45), 0, 0)
		main = newMapPart(model, "Block_Main", Vector3.new(8, 1, 14), rampCF, steelLight, Enum.Material.Metal)
		for _, side in ipairs({ -1, 1 }) do
			newMapPart(model, "Block_Rail_" .. ((side < 0) and "L" or "R"), Vector3.new(0.4, 0.7, 14), rampCF * CFrame.new(side * 3.8, 0.6, 0), mint, Enum.Material.SmoothPlastic)
		end
		local hx, hz = DZ.buildRotOffset(0, 6.0, rot)
		newMapPart(model, "Block_Support", Vector3.new(0.9, 9.4, 0.9), CFrame.new(wx + hx, baseY + 4.7, wz + hz), steel, Enum.Material.Metal, { rotation = rot })
	elseif entry.Type == "floor" then
		main = newMapPart(model, "Block_Main", Vector3.new(8, 1, 8), CFrame.new(wx, baseY - 0.5, wz), steelLight, Enum.Material.Metal, { rotation = rot })
		newMapPart(model, "Block_Seam", Vector3.new(7.8, 0.08, 0.3), CFrame.new(wx, baseY + 0.04, wz), dark, Enum.Material.Metal, { rotation = rot })
		for _, side in ipairs({ -1, 1 }) do
			local ox, oz = DZ.buildRotOffset(0, side * 3.85, rot)
			newMapPart(model, "Block_TrimZ_" .. ((side < 0) and "A" or "B"), Vector3.new(8.2, 0.16, 0.45), CFrame.new(wx + ox, baseY + 0.02, wz + oz), mint, Enum.Material.SmoothPlastic, { rotation = rot, canCollide = false, castShadow = false })
			local ox2, oz2 = DZ.buildRotOffset(side * 3.85, 0, rot)
			newMapPart(model, "Block_TrimX_" .. ((side < 0) and "A" or "B"), Vector3.new(0.45, 0.16, 8.2), CFrame.new(wx + ox2, baseY + 0.02, wz + oz2), mint, Enum.Material.SmoothPlastic, { rotation = rot, canCollide = false, castShadow = false })
		end
	elseif entry.Type == "turret" then
		main = newMapPart(model, "Block_Main", Vector3.new(2.8, 0.9, 2.8), CFrame.new(wx, baseY + 0.45, wz), steel, Enum.Material.Metal, { rotation = rot })
		newMapPart(model, "Turret_Pedestal", Vector3.new(1.8, 1.4, 1.4), CFrame.new(wx, baseY + 1.1, wz), steelLight, Enum.Material.Metal, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
		newMapPart(model, "Turret_Head", Vector3.new(2.4, 1.5, 2.4), CFrame.new(wx, baseY + 3.0, wz), steelLight, Enum.Material.Metal, { rotation = rot })
		local bx, bz = DZ.buildRotOffset(0, 1.5, rot)
		newMapPart(model, "Turret_Barrel", Vector3.new(0.5, 0.5, 1.8), CFrame.new(wx + bx, baseY + 3.0, wz + bz), Color3.fromRGB(255, 120, 110), Enum.Material.SmoothPlastic, { rotation = rot })
		local ex, ez = DZ.buildRotOffset(0, 1.15, rot)
		local eye = newMapPart(model, "Turret_Eye", Vector3.new(0.6, 0.6, 0.6), CFrame.new(wx + ex, baseY + 3.35, wz + ez), Color3.fromRGB(255, 90, 90), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })
		addPointLight(eye, Color3.fromRGB(255, 90, 90), 1.1, 10)
	elseif entry.Type == "laser" then
		local axisX = ((rot % 180) == 0)
		main = newMapPart(model, "Block_Main", axisX and Vector3.new(8, 0.22, 0.22) or Vector3.new(0.22, 0.22, 8), CFrame.new(wx, baseY + 1.4, wz), Color3.fromRGB(255, 70, 70), Enum.Material.SmoothPlastic, { rotation = rot, transparency = 0.35, canCollide = false, canQuery = false, canTouch = false, castShadow = false })
		for _, side in ipairs({ -1, 1 }) do
			local ox, oz = DZ.buildRotOffset(side * 3.9, 0, rot)
			newMapPart(model, "Laser_Emitter_" .. ((side < 0) and "L" or "R"), Vector3.new(1.1, 2.4, 1.1), CFrame.new(wx + ox, baseY + 1.2, wz + oz), steel, Enum.Material.Metal, { rotation = rot })
			newMapPart(model, "Laser_Cap_" .. ((side < 0) and "L" or "R"), Vector3.new(1.25, 0.35, 1.25), CFrame.new(wx + ox, baseY + 2.5, wz + oz), mint, Enum.Material.SmoothPlastic, { rotation = rot, canCollide = false, castShadow = false })
		end
	end
	if main then
		model.PrimaryPart = main
	end
	return model
end

-- 지은 블록 목록으로 직접 배치 포탑·레이저 판정 목록 갱신 (updateBases 가 읽음)
function DZ.refreshCustomDefenseLists(slot, player)
	if not slot or not player then return end
	slot.CustomTurrets = {}
	slot.CustomLasers = {}
	for _, e in ipairs(S.CustomBlocks[player] or {}) do
		local wx = slot.X + e.GX
		local wz = slot.Z + e.GZ
		local baseY = slot.TopY + (e.Level or 0) * DZ.BuildLevelHeight
		if e.Type == "turret" then
			table.insert(slot.CustomTurrets, { Id = e.Id, Pos = Vector3.new(wx, baseY + 3.4, wz), LastShot = 0 })
		elseif e.Type == "laser" then
			table.insert(slot.CustomLasers, { Id = e.Id, Pos = Vector3.new(wx, baseY + 1.4, wz), HalfSpan = 4, AxisX = ((e.Rot or 0) % 180 == 0), LastZap = 0 })
		end
	end
end

-- 기지 건축 직후 — 저장해 둔 CustomBlocks 를 그대로 복원 (처음 배정 · 업그레이드 · 불러오기 뒤)
function DZ.restoreCustomBlocks(slot, player)
	if not slot or not player then return end
	slot.CustomBlocks = {}
	slot.CustomTurrets = {}
	slot.CustomLasers = {}
	if slot.Folder then
		local oldFolder = slot.Folder:FindFirstChild("CustomBlocks")
		if oldFolder then oldFolder:Destroy() end
	end
	local list = S.CustomBlocks[player]
	if not list or #list == 0 then
		DZ.pushCustomBuildAttributes(player)
		return
	end
	local half = DZ.BaseConfig.HalfSize
	local kept = {}
	for _, e in ipairs(list) do
		local def = DZ.BuildDefs[e.Type]
		local w, d = DZ.getBuildFootprint(e.Type, e.Rot or 0)
		local valid = def ~= nil
			and math.abs(e.GX) + w <= half - 1
			and math.abs(e.GZ) + d <= half - 1
			and not (e.Type == "floor" and (e.Level or 0) < 1)
			and not DZ.isBuildBlockedZone(slot, slot.X + e.GX, slot.Z + e.GZ)
		if valid then
			e.Id = #kept + 1
			table.insert(kept, e)
			DZ.spawnCustomBlockModel(slot, e)
		end
	end
	S.CustomBlocks[player] = kept
	slot.CustomBlocks = kept
	DZ.refreshCustomDefenseLists(slot, player)
	DZ.pushCustomBuildAttributes(player)
end

-- 🔨 [v11] 직접 건축 요청 — action = "place" | "remove"
--   blockType: wall/window/ramp/floor/turret/laser · x,z: 마우스가 가리킨 월드 좌표
--   level: 0 = 지상(층) / 1 = 2층 · rot: 0/90/180/270
function DZ.onBuildRequest(player, action, blockType, x, z, level, rot)
	if not player or not player.Parent then return false end
	if type(action) ~= "string" then return false end
	local px, pz = tonumber(x), tonumber(z)
	if not px or not pz or px ~= px or pz ~= pz then return false end
	local slot = DZ.requireOwnBase(player)
	if not slot or not slot.Folder then
		notify(player, T(player, "buildLocked"), "warn")
		return false
	end
	local list = S.CustomBlocks[player]
	if not list then
		list = {}
		S.CustomBlocks[player] = list
	end
	local grid = DZ.BuildGrid
	local gx = math.floor((px - slot.X) / grid + 0.5) * grid
	local gz = math.floor((pz - slot.Z) / grid + 0.5) * grid
	local lvl = math.clamp(math.floor(tonumber(level) or 0), 0, 1)
	local angle = math.floor(((tonumber(rot) or 0) % 360) / 90) * 90
	if angle < 0 then angle = angle + 360 end
	local lang = getLocale(player)

	if action == "remove" then
		local target = nil
		for _, e in ipairs(list) do
			if e.Level == lvl and e.GX == gx and e.GZ == gz then target = e break end
		end
		if not target then
			for _, e in ipairs(list) do
				if e.Level == lvl and math.abs(e.GX - gx) <= 2 and math.abs(e.GZ - gz) <= 2 then target = e break end
			end
		end
		if not target then
			notify(player, T(player, "buildNothing"), "info")
			return false
		end
		local def = DZ.BuildDefs[target.Type]
		local refund = math.floor((tonumber(target.Cost) or (def and def.Cost) or 0) * DZ.BuildRefundRate)
		local folder = slot.Folder:FindFirstChild("CustomBlocks")
		if folder then
			local model = folder:FindFirstChild("Block_" .. tostring(target.Id))
			if model then model:Destroy() end
		end
		for i = #list, 1, -1 do
			if list[i] == target then table.remove(list, i) break end
		end
		Cash[player] = (Cash[player] or 0) + refund
		pushCash(player)
		DZ.refreshCustomDefenseLists(slot, player)
		DZ.pushCustomBuildAttributes(player)
		notify(player, T(player, "buildRemoved", formatNumber(refund)), "good")
		savePlayerData(player)
		return true
	end

	if action ~= "place" then return false end
	local def = DZ.BuildDefs[blockType]
	if not def then return false end
	local displayName = (lang == "ko") and def.Name_ko or def.Name_en
	local w, d = DZ.getBuildFootprint(blockType, angle)
	local half = DZ.BaseConfig.HalfSize
	-- ① 내 기지 범위
	if math.abs(gx) + w > half - 1 or math.abs(gz) + d > half - 1 then
		notify(player, T(player, "buildOutOfBounds"), "warn")
		return false
	end
	-- ② 금고실 · 단말기 · 출입문 · 감시탑 자리
	if DZ.isBuildBlockedZone(slot, slot.X + gx, slot.Z + gz) then
		notify(player, T(player, "buildBlockedZone"), "warn")
		return false
	end
	-- ③ 바닥 타일은 2층(level 1)만
	if blockType == "floor" and lvl < 1 then
		notify(player, T(player, "buildFloorLevel"), "warn")
		return false
	end
	-- ④ 최대 개수 (일반 블록 40 · 포탑 3 · 레이저 3)
	local blockCount, turretCount, laserCount = DZ.countCustomBlocks(player)
	if blockType == "turret" then
		if turretCount >= DZ.BuildMaxTurrets then
			notify(player, T(player, "buildMaxTurrets", DZ.BuildMaxTurrets), "warn")
			return false
		end
	elseif blockType == "laser" then
		if laserCount >= DZ.BuildMaxLasers then
			notify(player, T(player, "buildMaxLasers", DZ.BuildMaxLasers), "warn")
			return false
		end
	elseif blockCount >= DZ.BuildMaxBlocks then
		notify(player, T(player, "buildMaxBlocks", DZ.BuildMaxBlocks), "warn")
		return false
	end
	-- ⑤ 다른 블록과 겹침
	if DZ.buildOverlaps(list, blockType, angle, gx, gz, lvl, nil) then
		notify(player, T(player, "buildOverlap"), "warn")
		return false
	end
	-- ⑥ 코인 검증 · 차감
	local cost = def.Cost
	if (Cash[player] or 0) < cost then
		notify(player, T(player, "buildNoCoins", displayName, formatNumber(cost), formatNumber(Cash[player] or 0)), "bad")
		return false
	end
	Cash[player] = (Cash[player] or 0) - cost
	pushCash(player)
	-- ⑦ 실제 블록 생성 + 저장
	local nextId = 1
	for _, e in ipairs(list) do
		if (e.Id or 0) >= nextId then nextId = e.Id + 1 end
	end
	local entry = { Id = nextId, Type = blockType, GX = gx, GZ = gz, Level = lvl, Rot = angle, Cost = cost }
	table.insert(list, entry)
	DZ.spawnCustomBlockModel(slot, entry)
	DZ.refreshCustomDefenseLists(slot, player)
	DZ.pushCustomBuildAttributes(player)
	local total, maxShown
	if blockType == "turret" then
		total, maxShown = turretCount + 1, DZ.BuildMaxTurrets
	elseif blockType == "laser" then
		total, maxShown = laserCount + 1, DZ.BuildMaxLasers
	else
		total, maxShown = blockCount + 1, DZ.BuildMaxBlocks
	end
	notify(player, T(player, "buildPlaced", displayName, formatNumber(cost), total, maxShown), "good")
	savePlayerData(player)
	return true
end

-- 🌐 [v11] 수동 한/영 전환 — 서버 메시지도 즉시 전환하고 DataStore 에 저장 (다음에 들어와도 유지)
function DZ.onLanguageRequest(player, lang)
	if not player or not player.Parent then return end
	if lang ~= "ko" and lang ~= "en" then return end
	S.LangPref[player] = lang
	player:SetAttribute("PrefLang", lang)
	savePlayerData(player)
end

-- 슬롯 위에 64×64 기지 건물을 세움 (처음 배정·업그레이드·불러오기 뒤에 호출)
function DZ.buildBaseOnSlot(slot, player)
	if not slot or not player or not slot.SlotFolder then return end
	DZ.clearDynamicBase(slot)
	local cfg = DZ.BaseConfig
	local lv, level = DZ.baseLevelConfig(S.BaseLevel[player])
	local def = S.BaseDefenses[player] or DZ.defaultBaseDefenses()
	local folder = Instance.new("Folder")
	folder.Name = "Base_" .. tostring(slot.Index)
	folder.Parent = slot.SlotFolder
	slot.BaseFolder = folder
	slot.Folder = folder

	local x, z, topY, dirX, half = slot.X, slot.Z, slot.TopY, slot.DirX, cfg.HalfSize
	local wallH = cfg.WallHeight
	local wallT = cfg.WallThick
	local wallY = topY + wallH * 0.5
	local neonOpts = { canCollide = false, canQuery = false, castShadow = false }

	-- ① 바닥 + 네온 테두리 + 중앙 십자 네온 라인
	newMapPart(folder, "BaseFloor", Vector3.new(half * 2, 0.5, half * 2), CFrame.new(x, topY - 0.25, z), Color3.fromRGB(48, 54, 64), Enum.Material.SmoothPlastic)
	local line = lv.Accent
	local lineY = topY + 0.04
	newMapPart(folder, "FloorTrimBack", Vector3.new(half * 2 - 1.6, 0.08, 0.4), CFrame.new(x, lineY, z - (half - 1.2)), line, Enum.Material.SmoothPlastic, neonOpts)
	newMapPart(folder, "FloorTrimNorth", Vector3.new(0.4, 0.08, half * 2 - 1.6), CFrame.new(x - (half - 1.2), lineY, z), line, Enum.Material.SmoothPlastic, neonOpts)
	newMapPart(folder, "FloorTrimSouth", Vector3.new(0.4, 0.08, half * 2 - 1.6), CFrame.new(x + (half - 1.2), lineY, z), line, Enum.Material.SmoothPlastic, neonOpts)
	newMapPart(folder, "FloorTrimFrontA", Vector3.new(0.4, 0.08, half - cfg.DoorHalfWidth - 1.6), CFrame.new(x + dirX * (half - 1.2), lineY, z - (cfg.DoorHalfWidth + (half - cfg.DoorHalfWidth - 1.6) * 0.5)), line, Enum.Material.SmoothPlastic, neonOpts)
	newMapPart(folder, "FloorTrimFrontB", Vector3.new(0.4, 0.08, half - cfg.DoorHalfWidth - 1.6), CFrame.new(x + dirX * (half - 1.2), lineY, z + (cfg.DoorHalfWidth + (half - cfg.DoorHalfWidth - 1.6) * 0.5)), line, Enum.Material.SmoothPlastic, neonOpts)
	newMapPart(folder, "FloorCrossLineZ", Vector3.new(0.3, 0.07, half * 2 - 6), CFrame.new(x, lineY, z), line, Enum.Material.SmoothPlastic, neonOpts).Transparency = 0.35
	newMapPart(folder, "FloorCrossLineX", Vector3.new(half * 2 - 6, 0.07, 0.3), CFrame.new(x, lineY, z), line, Enum.Material.SmoothPlastic, neonOpts).Transparency = 0.35

	-- 🔨 [v11] 정교한 디테일 ①: 깔끔한 보행로 타일 (정문 → 단말기·마당) + 마당 소형 헬리패드(H) 마킹
	local walkTileColor = Color3.fromRGB(58, 64, 76)
	local walkTrimColor = Color3.fromRGB(44, 50, 62)
	for i = 0, 7 do
		local wx = x + dirX * (half - 4.0 - i * 4.2)
		newMapPart(folder, "WalkTile_" .. (i + 1), Vector3.new(3.4, 0.08, 5.6), CFrame.new(wx, topY + 0.05, z), walkTileColor, Enum.Material.DiamondPlate, { canCollide = false, canQuery = false, canTouch = false, castShadow = false })
		newMapPart(folder, "WalkEdge_" .. (i + 1), Vector3.new(3.4, 0.09, 0.3), CFrame.new(wx, topY + 0.055, z - 2.85), walkTrimColor, Enum.Material.Metal, { canCollide = false, canQuery = false, canTouch = false, castShadow = false })
	end
	-- 헬리패드 (마당 앞쪽 · 지름 10스터드 원형 링 + H 마킹)
	local padCX = x - dirX * 2
	local padCZ = z + 15
	local padMark = Color3.fromRGB(232, 222, 150)
	for index = 1, 16 do
		local a = (index - 1) / 16 * math.pi * 2
		local rx = padCX + math.cos(a) * 5.0
		local rz = padCZ + math.sin(a) * 5.0
		newMapPart(folder, "HelipadRing_" .. index, Vector3.new(2.0, 0.07, 0.36), CFrame.new(rx, topY + 0.055, rz), padMark, Enum.Material.SmoothPlastic, { rotation = math.deg(a) + 90, canCollide = false, canQuery = false, canTouch = false, castShadow = false })
	end
	newMapPart(folder, "HelipadH_Left", Vector3.new(0.55, 0.07, 3.2), CFrame.new(padCX - 0.9, topY + 0.06, padCZ), padMark, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, canTouch = false, castShadow = false })
	newMapPart(folder, "HelipadH_Right", Vector3.new(0.55, 0.07, 3.2), CFrame.new(padCX + 0.9, topY + 0.06, padCZ), padMark, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, canTouch = false, castShadow = false })
	newMapPart(folder, "HelipadH_Bar", Vector3.new(1.4, 0.07, 0.55), CFrame.new(padCX, topY + 0.06, padCZ), padMark, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, canTouch = false, castShadow = false })

	-- ② 외벽 3면 + 입구 쪽 벽 2조각 (가운데는 문 폭 12스터드 비움)
	newMapPart(folder, "WallBack", Vector3.new(wallT, wallH, half * 2), CFrame.new(x - dirX * (half - wallT * 0.5), wallY, z), lv.WallColor, lv.WallMaterial)
	newMapPart(folder, "WallNorth", Vector3.new(half * 2, wallH, wallT), CFrame.new(x, wallY, z - (half - wallT * 0.5)), lv.WallColor, lv.WallMaterial)
	newMapPart(folder, "WallSouth", Vector3.new(half * 2, wallH, wallT), CFrame.new(x, wallY, z + (half - wallT * 0.5)), lv.WallColor, lv.WallMaterial)
	local doorHalf = cfg.DoorHalfWidth
	local segLen = half - doorHalf
	local segCenter = doorHalf + segLen * 0.5
	newMapPart(folder, "WallFrontA", Vector3.new(wallT, wallH, segLen), CFrame.new(x + dirX * (half - wallT * 0.5), wallY, z - segCenter), lv.WallColor, lv.WallMaterial)
	newMapPart(folder, "WallFrontB", Vector3.new(wallT, wallH, segLen), CFrame.new(x + dirX * (half - wallT * 0.5), wallY, z + segCenter), lv.WallColor, lv.WallMaterial)
	-- 외벽 기둥 4개 + 문 위 상인방
	for cornerIndex, corner in ipairs({ { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }) do
		newMapPart(folder, "WallPillar_" .. cornerIndex, Vector3.new(wallT + 0.7, wallH + 1.2, wallT + 0.7), CFrame.new(x + dirX * corner[1] * (half - wallT * 0.5), topY + wallH * 0.5 + 0.3, z + corner[2] * (half - wallT * 0.5)), lv.WallColor, Enum.Material.Metal)
	end
	newMapPart(folder, "DoorLintel", Vector3.new(wallT + 0.3, 1.6, doorHalf * 2 + 0.8), CFrame.new(x + dirX * (half - wallT * 0.5), topY + cfg.DoorHeight + 0.9, z), lv.WallColor, Enum.Material.Metal)

	-- ④-2) 🏰✨ [v9] 네 모서리 감시탑(망루) 4개 — Cylinder 탑 + 상단 난간/지붕 (타이쿤 요새 스타일!)
	local towerBodyColor = Color3.fromRGB(48, 54, 64)
	local towerDeckColor = Color3.fromRGB(58, 64, 76)
	local towerRoofColor = Color3.fromRGB(38, 44, 54)
	local towerMint = Color3.fromRGB(36, 176, 164)
	local towerOffset = half - 5.5
	for cornerIndex, corner in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
		local tx = x + corner[1] * towerOffset
		local tz = z + corner[2] * towerOffset
		local label = tostring(cornerIndex)
		-- Cylinder 탑 몸통 (로블록스 Cylinder 축은 X → tiltZ 90 으로 세움)
		newMapPart(folder, "WatchTowerBody_" .. label, Vector3.new(15, 7.2, 7.2), CFrame.new(tx, topY + 7.5, tz), towerBodyColor, Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
		newMapPart(folder, "WatchTowerBase_" .. label, Vector3.new(8.8, 1.4, 8.8), CFrame.new(tx, topY + 0.7, tz), towerDeckColor, Enum.Material.SmoothPlastic)
		newMapPart(folder, "WatchTowerBand_" .. label, Vector3.new(1.1, 7.6, 7.6), CFrame.new(tx, topY + 10.2, tz), towerMint, Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
		newMapPart(folder, "WatchTowerDeck_" .. label, Vector3.new(1.0, 9.4, 9.4), CFrame.new(tx, topY + 15.6, tz), towerDeckColor, Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
		-- 상단 난간 (기둥 4개 + 가로대 4개)
		newMapPart(folder, "WatchTowerRailPostA_" .. label, Vector3.new(0.45, 2.2, 0.45), CFrame.new(tx - 4.0, topY + 17.1, tz - 4.0), towerMint, Enum.Material.SmoothPlastic)
		newMapPart(folder, "WatchTowerRailPostB_" .. label, Vector3.new(0.45, 2.2, 0.45), CFrame.new(tx + 4.0, topY + 17.1, tz - 4.0), towerMint, Enum.Material.SmoothPlastic)
		newMapPart(folder, "WatchTowerRailPostC_" .. label, Vector3.new(0.45, 2.2, 0.45), CFrame.new(tx - 4.0, topY + 17.1, tz + 4.0), towerMint, Enum.Material.SmoothPlastic)
		newMapPart(folder, "WatchTowerRailPostD_" .. label, Vector3.new(0.45, 2.2, 0.45), CFrame.new(tx + 4.0, topY + 17.1, tz + 4.0), towerMint, Enum.Material.SmoothPlastic)
		newMapPart(folder, "WatchTowerRailN_" .. label, Vector3.new(8.4, 0.35, 0.35), CFrame.new(tx, topY + 18.15, tz - 4.0), towerMint, Enum.Material.SmoothPlastic)
		newMapPart(folder, "WatchTowerRailS_" .. label, Vector3.new(8.4, 0.35, 0.35), CFrame.new(tx, topY + 18.15, tz + 4.0), towerMint, Enum.Material.SmoothPlastic)
		newMapPart(folder, "WatchTowerRailW_" .. label, Vector3.new(0.35, 0.35, 8.4), CFrame.new(tx - 4.0, topY + 18.15, tz), towerMint, Enum.Material.SmoothPlastic)
		newMapPart(folder, "WatchTowerRailE_" .. label, Vector3.new(0.35, 0.35, 8.4), CFrame.new(tx + 4.0, topY + 18.15, tz), towerMint, Enum.Material.SmoothPlastic)
		-- 지붕 + 꼭대기 장식
		newMapPart(folder, "WatchTowerRoof_" .. label, Vector3.new(1.0, 10.4, 10.4), CFrame.new(tx, topY + 18.9, tz), towerRoofColor, Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
		newMapPart(folder, "WatchTowerRoofCap_" .. label, Vector3.new(0.8, 5.2, 5.2), CFrame.new(tx, topY + 19.7, tz), towerDeckColor, Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
		newMapPart(folder, "WatchTowerMast_" .. label, Vector3.new(0.3, 2.6, 0.3), CFrame.new(tx, topY + 20.9, tz), towerMint, Enum.Material.SmoothPlastic)
	end

	-- ④-3) 🏰 [v9] 두꺼운 정문 아치 게이트 — 묵직한 차콜 기둥 + 민트 트림!
	local gateX = x + dirX * (half - wallT * 0.5)
	local gateZOffset = doorHalf + 1.5
	local gatePillarColor = Color3.fromRGB(48, 54, 64)
	local gateAccent = Color3.fromRGB(36, 176, 164)
	newMapPart(folder, "GatePillarL", Vector3.new(3.2, 15.5, 3.0), CFrame.new(gateX, topY + 7.75, z - gateZOffset), gatePillarColor, Enum.Material.SmoothPlastic)
	newMapPart(folder, "GatePillarR", Vector3.new(3.2, 15.5, 3.0), CFrame.new(gateX, topY + 7.75, z + gateZOffset), gatePillarColor, Enum.Material.SmoothPlastic)
	newMapPart(folder, "GatePillarTrimL", Vector3.new(3.5, 0.8, 3.3), CFrame.new(gateX, topY + 13.6, z - gateZOffset), gateAccent, Enum.Material.SmoothPlastic)
	newMapPart(folder, "GatePillarTrimR", Vector3.new(3.5, 0.8, 3.3), CFrame.new(gateX, topY + 13.6, z + gateZOffset), gateAccent, Enum.Material.SmoothPlastic)
	newMapPart(folder, "GateArchTop", Vector3.new(3.6, 2.8, doorHalf * 2 + 7.0), CFrame.new(gateX, topY + 14.8, z), gatePillarColor, Enum.Material.SmoothPlastic)
	newMapPart(folder, "GateArchTrim", Vector3.new(3.9, 0.7, doorHalf * 2 + 3.6), CFrame.new(gateX, topY + 16.05, z), gateAccent, Enum.Material.SmoothPlastic)
	newMapPart(folder, "GateArchKeystone", Vector3.new(4.1, 1.6, 2.2), CFrame.new(gateX, topY + 14.8, z), gateAccent, Enum.Material.SmoothPlastic)

	-- 🔨 [v11] 정교한 디테일 ②: 외벽 수직 보강 기둥(버트레스) + 상단 흉벽(요철 메를론) + 벽 상단 캡
	local buttressColor = Color3.fromRGB(56, 62, 74)
	local merlonColor = Color3.fromRGB(54, 60, 72)
	local capColor = Color3.fromRGB(60, 66, 80)
	for index = -2, 2 do
		if index ~= 0 then
			newMapPart(folder, "ButtressBack_" .. (index + 3), Vector3.new(1.5, wallH + 1.0, 1.5), CFrame.new(x - dirX * (half + 0.35), topY + (wallH + 1.0) * 0.5, z + index * 9.0), buttressColor, Enum.Material.Metal)
		end
		newMapPart(folder, "ButtressNorth_" .. (index + 3), Vector3.new(1.5, wallH + 1.0, 1.5), CFrame.new(x + dirX * index * 9.0, topY + (wallH + 1.0) * 0.5, z - (half + 0.35)), buttressColor, Enum.Material.Metal)
		newMapPart(folder, "ButtressSouth_" .. (index + 3), Vector3.new(1.5, wallH + 1.0, 1.5), CFrame.new(x + dirX * index * 9.0, topY + (wallH + 1.0) * 0.5, z + (half + 0.35)), buttressColor, Enum.Material.Metal)
	end
	-- 벽 상단 캡 (네 모서리 사이를 잇는 얇은 메탈 캡)
	newMapPart(folder, "WallCapBack", Vector3.new(wallT + 0.5, 0.35, half * 2 - 1.2), CFrame.new(x - dirX * (half - wallT * 0.5), topY + wallH + 0.34, z), capColor, Enum.Material.Metal, neonOpts)
	newMapPart(folder, "WallCapNorth", Vector3.new(half * 2 - 1.2, 0.35, wallT + 0.5), CFrame.new(x, topY + wallH + 0.34, z - (half - wallT * 0.5)), capColor, Enum.Material.Metal, neonOpts)
	newMapPart(folder, "WallCapSouth", Vector3.new(half * 2 - 1.2, 0.35, wallT + 0.5), CFrame.new(x, topY + wallH + 0.34, z + (half - wallT * 0.5)), capColor, Enum.Material.Metal, neonOpts)
	-- 흉벽 요철 (메를론) — 뒤·좌·우 벽 + 문 양옆 앞벽
	local merlonY = topY + wallH + 1.15
	for index = 1, 8 do
		local off = -24.5 + (index - 1) * 7.0
		newMapPart(folder, "MerlonBack_" .. index, Vector3.new(3.2, 1.3, wallT + 0.5), CFrame.new(x - dirX * (half - wallT * 0.5), merlonY, z + off), merlonColor, Enum.Material.Metal)
		newMapPart(folder, "MerlonNorth_" .. index, Vector3.new(wallT + 0.5, 1.3, 3.2), CFrame.new(x + off, merlonY, z - (half - wallT * 0.5)), merlonColor, Enum.Material.Metal)
		newMapPart(folder, "MerlonSouth_" .. index, Vector3.new(wallT + 0.5, 1.3, 3.2), CFrame.new(x + off, merlonY, z + (half - wallT * 0.5)), merlonColor, Enum.Material.Metal)
	end
	for index = 1, 2 do
		local segZ = doorHalf + 2.6 + (index - 1) * 5.4
		newMapPart(folder, "MerlonFrontA_" .. index, Vector3.new(wallT + 0.5, 1.3, 3.0), CFrame.new(x + dirX * (half - wallT * 0.5), merlonY, z - segZ), merlonColor, Enum.Material.Metal)
		newMapPart(folder, "MerlonFrontB_" .. index, Vector3.new(wallT + 0.5, 1.3, 3.0), CFrame.new(x + dirX * (half - wallT * 0.5), merlonY, z + segZ), merlonColor, Enum.Material.Metal)
	end

	-- ③ 벽 위 네온 테두리 (레벨 색)
	local trimY = topY + wallH + 0.14
	local trimOpts = { canCollide = false, canQuery = false, castShadow = false }
	newMapPart(folder, "WallTrimBack", Vector3.new(wallT + 0.2, 0.3, half * 2), CFrame.new(x - dirX * (half - wallT * 0.5), trimY, z), lv.Accent, Enum.Material.SmoothPlastic, trimOpts)
	newMapPart(folder, "WallTrimNorth", Vector3.new(half * 2, 0.3, wallT + 0.2), CFrame.new(x, trimY, z - (half - wallT * 0.5)), lv.Accent, Enum.Material.SmoothPlastic, trimOpts)
	newMapPart(folder, "WallTrimSouth", Vector3.new(half * 2, 0.3, wallT + 0.2), CFrame.new(x, trimY, z + (half - wallT * 0.5)), lv.Accent, Enum.Material.SmoothPlastic, trimOpts)
	newMapPart(folder, "WallTrimFrontA", Vector3.new(wallT + 0.2, 0.3, segLen), CFrame.new(x + dirX * (half - wallT * 0.5), trimY, z - segCenter), lv.Accent, Enum.Material.SmoothPlastic, trimOpts)
	newMapPart(folder, "WallTrimFrontB", Vector3.new(wallT + 0.2, 0.3, segLen), CFrame.new(x + dirX * (half - wallT * 0.5), trimY, z + segCenter), lv.Accent, Enum.Material.SmoothPlastic, trimOpts)

	-- ④ 출입문 (주인은 가까이 가면 자동으로 열림 · 침입자는 공격해서 부숴야함)
	local doorMax = math.floor(lv.DoorMaxHP * (((tonumber(def.shield) or 0) >= 1) and DZ.BaseDefenses.shield.DoorMult or 1))
	local door = newMapPart(folder, "ShieldDoor", Vector3.new(1.2, cfg.DoorHeight, doorHalf * 2), CFrame.new(x + dirX * (half - 0.7), topY + cfg.DoorHeight * 0.5, z), lv.Accent, Enum.Material.ForceField)
	door:SetAttribute("BaseIndex", slot.Index)
	door:SetAttribute("DoorHP", doorMax)
	door:SetAttribute("DoorMaxHP", doorMax)
	slot.Door = door
	slot.DoorMaxHP = doorMax
	slot.DoorHP = doorMax
	slot.DoorBrokenUntil = 0
	slot.DoorWarned = false

	-- ⑤ 금고실 + 금고 (뒤쪽 가운데 · 6×6 대형 금고) + E 홀드(2.5초) 약탈 프롬프트
	local vaultX = x - dirX * (half - 6)
	newMapPart(folder, "VaultRoomFloor", Vector3.new(12, 0.3, 12), CFrame.new(vaultX, topY + 0.15, z), Color3.fromRGB(44, 50, 60), Enum.Material.SmoothPlastic)
	newMapPart(folder, "VaultRoomRoof", Vector3.new(12.4, 0.5, 12.4), CFrame.new(vaultX, topY + 10.2, z), Color3.fromRGB(28, 34, 48), Enum.Material.Metal)
	for pillarIndex, corner in ipairs({ { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }) do
		local pillar = newMapPart(folder, "VaultRoomPillar_" .. pillarIndex, Vector3.new(1.0, 10.0, 1.0), CFrame.new(vaultX + dirX * corner[1] * 5.6, topY + 5.0, z + corner[2] * 5.6), Color3.fromRGB(56, 62, 74), Enum.Material.Metal)
		if pillarIndex == 1 or pillarIndex == 3 then
			addPointLight(newMapPart(folder, "VaultRoomLamp_" .. pillarIndex, Vector3.new(0.5, 0.5, 0.5), CFrame.new(vaultX + dirX * corner[1] * 5.6, topY + 9.6, z + corner[2] * 5.6), lv.Accent, Enum.Material.SmoothPlastic, neonOpts), lv.Accent, 1.2, 14)
		end
	end
	local vault = newMapPart(folder, "Vault", Vector3.new(6, 6, 6), CFrame.new(vaultX, topY + 3.2, z), lv.VaultColor, Enum.Material.Metal)
	vault:SetAttribute("DZ_WorldText", "basevault")
	vault:SetAttribute("BaseIndex", slot.Index)
	slot.Vault = vault
	slot.VaultMaxHP = lv.VaultMaxHP
	slot.VaultHP = lv.VaultMaxHP
	slot.VaultBroken = false
	-- 🔨 [v11] 은행·요새 대형 강철 금고 정교화 — 경사진 테두리 몰딩 + 코너 리벳 기둥 4개 + 원형 잠금 휠(십자 스포크) + 경첩 2개 + 전자 키패드 + 옆면 환기 슬릿 (과한 PointLight 제거)
	local vaultFrontX = vaultX + dirX * 3.0
	local vaultSteel = Color3.fromRGB(86, 96, 112)
	local vaultDark = Color3.fromRGB(26, 32, 42)
	local vaultArmor = Color3.fromRGB(66, 74, 88)
	newMapPart(folder, "VaultPlinth", Vector3.new(7.2, 0.5, 7.2), CFrame.new(vaultX, topY + 0.25, z), Color3.fromRGB(30, 36, 46), Enum.Material.Metal)
	-- 앞면 테두리 몰딩 4면
	newMapPart(folder, "VaultFrameTop", Vector3.new(0.42, 0.55, 6.3), CFrame.new(vaultFrontX + dirX * 0.16, topY + 5.92, z), vaultSteel, Enum.Material.Metal)
	newMapPart(folder, "VaultFrameBottom", Vector3.new(0.42, 0.55, 6.3), CFrame.new(vaultFrontX + dirX * 0.16, topY + 0.48, z), vaultSteel, Enum.Material.Metal)
	newMapPart(folder, "VaultFrameL", Vector3.new(0.42, 6.0, 0.55), CFrame.new(vaultFrontX + dirX * 0.16, topY + 3.2, z - 2.88), vaultSteel, Enum.Material.Metal)
	newMapPart(folder, "VaultFrameR", Vector3.new(0.42, 6.0, 0.55), CFrame.new(vaultFrontX + dirX * 0.16, topY + 3.2, z + 2.88), vaultSteel, Enum.Material.Metal)
	-- 코너 리벳 기둥 4개 (앞쪽 모서리 2 + 뒤쪽 모서리 2)
	local rivetSpots = {
		{ x = vaultFrontX + dirX * 0.1, z = z - 2.78 },
		{ x = vaultFrontX + dirX * 0.1, z = z + 2.78 },
		{ x = vaultX - dirX * 2.9, z = z - 2.78 },
		{ x = vaultX - dirX * 2.9, z = z + 2.78 },
	}
	for ri, spot in ipairs(rivetSpots) do
		newMapPart(folder, "VaultRivet_" .. ri, Vector3.new(0.52, 6.2, 0.52), CFrame.new(spot.x, topY + 3.2, spot.z), vaultArmor, Enum.Material.Metal)
		newMapPart(folder, "VaultRivetCapTop_" .. ri, Vector3.new(0.62, 0.28, 0.62), CFrame.new(spot.x, topY + 6.3, spot.z), vaultSteel, Enum.Material.Metal, neonOpts)
		newMapPart(folder, "VaultRivetCapBottom_" .. ri, Vector3.new(0.62, 0.28, 0.62), CFrame.new(spot.x, topY + 0.3, spot.z), vaultSteel, Enum.Material.Metal, neonOpts)
	end
	-- 원형 잠금 휠 핸들 (Cylinder 링 + 허브 + 십자 스포크)
	local wheelCX = vaultFrontX + dirX * 0.42
	newMapPart(folder, "VaultWheelRing", Vector3.new(0.3, 2.6, 2.6), CFrame.new(wheelCX, topY + 3.5, z), vaultSteel, Enum.Material.Metal, { shape = Enum.PartType.Cylinder })
	newMapPart(folder, "VaultWheelSpokeV", Vector3.new(0.24, 2.3, 0.36), CFrame.new(wheelCX + dirX * 0.08, topY + 3.5, z), vaultArmor, Enum.Material.Metal)
	newMapPart(folder, "VaultWheelSpokeH", Vector3.new(0.24, 0.36, 2.3), CFrame.new(wheelCX + dirX * 0.08, topY + 3.5, z), vaultArmor, Enum.Material.Metal)
	newMapPart(folder, "VaultWheelHub", Vector3.new(0.5, 0.9, 0.9), CFrame.new(wheelCX + dirX * 0.16, topY + 3.5, z), Color3.fromRGB(214, 182, 98), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder })
	-- 경첩 2개 (왼쪽 모서리)
	newMapPart(folder, "VaultHinge_1", Vector3.new(0.55, 1.4, 0.5), CFrame.new(vaultFrontX + dirX * 0.12, topY + 1.5, z - 2.55), vaultSteel, Enum.Material.Metal)
	newMapPart(folder, "VaultHinge_2", Vector3.new(0.55, 1.4, 0.5), CFrame.new(vaultFrontX + dirX * 0.12, topY + 4.9, z - 2.55), vaultSteel, Enum.Material.Metal)
	-- 전자 키패드 패널 (오른쪽) + 작은 표시등
	newMapPart(folder, "VaultKeypad", Vector3.new(0.24, 1.3, 1.0), CFrame.new(vaultFrontX + dirX * 0.2, topY + 4.35, z + 1.85), vaultDark, Enum.Material.SmoothPlastic)
	newMapPart(folder, "VaultKeypadScreen", Vector3.new(0.1, 0.3, 0.74), CFrame.new(vaultFrontX + dirX * 0.34, topY + 4.68, z + 1.85), lv.Accent, Enum.Material.SmoothPlastic, neonOpts)
	for kr = 1, 3 do
		for kc = 1, 3 do
			newMapPart(folder, "VaultKey_" .. kr .. "_" .. kc, Vector3.new(0.08, 0.14, 0.16), CFrame.new(vaultFrontX + dirX * 0.34, topY + 4.35 - (kr - 1) * 0.22, z + 1.85 - 0.27 + (kc - 1) * 0.27), vaultSteel, Enum.Material.Metal, neonOpts)
		end
	end
	-- 옆면 환기구 슬릿 4개 (+Z 옆면)
	for vi = 1, 4 do
		newMapPart(folder, "VaultVent_" .. vi, Vector3.new(2.9, 0.24, 0.16), CFrame.new(vaultX + dirX * 0.25, topY + 1.83 + (vi - 1) * 0.55, z + 3.03), vaultDark, Enum.Material.SmoothPlastic, neonOpts)
	end
	-- 도어 틈새 라인 (VaultCore — 약탈로 손상되면 색이 바뀌는 표시등)
	local core = newMapPart(folder, "VaultCore", Vector3.new(0.32, 4.4, 0.3), CFrame.new(vaultFrontX + dirX * 0.22, topY + 3.5, z - 2.38), lv.Accent, Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	slot.VaultCore = core
	addPointLight(core, lv.Accent, 0.9, 12)
	slot.VaultPrompt = DZ.addPrompt(vault, "raidVault", tostring(slot.Index), "금고 털기", "Raid Vault", "🏦 금고", "🏦 Vault", cfg.VaultRadius + 2, cfg.RaidHoldTime)
	if slot.VaultPrompt then
		slot.VaultPrompt.Enabled = false
	end

	-- ⑥ 기지 관리 단말기 (입구 안쪽 옆 — E 키/터치로 기지 관리 창)
	local termX = x + dirX * (half - 8)
	local termZ = z - 12
	local terminal = newMapPart(folder, "BaseTerminal", Vector3.new(2.8, 3.0, 2.0), CFrame.new(termX, topY + 1.5, termZ), Color3.fromRGB(48, 54, 64), Enum.Material.Metal)
	-- 🔨 [v11] 정교한 다중 모니터 단말기 — 단상 받침 + 메탈 상판 + 화면 프레임 + 경사 키보드 + 보조 모니터 + 안테나
	local termSteel = Color3.fromRGB(76, 86, 102)
	newMapPart(folder, "BaseTerminalPlinth", Vector3.new(3.3, 0.3, 2.4), CFrame.new(termX, topY + 0.15, termZ), Color3.fromRGB(30, 36, 46), Enum.Material.Metal)
	newMapPart(folder, "BaseTerminalTop", Vector3.new(3.05, 0.24, 2.2), CFrame.new(termX, topY + 3.06, termZ), termSteel, Enum.Material.Metal)
	newMapPart(folder, "BaseTerminalScreenFrame", Vector3.new(0.18, 1.64, 1.76), CFrame.new(termX + dirX * 1.38, topY + 2.02, termZ), termSteel, Enum.Material.Metal)
	local screen = newMapPart(folder, "BaseTerminalScreen", Vector3.new(0.28, 1.4, 1.5), CFrame.new(termX + dirX * 1.52, topY + 2.02, termZ), Color3.fromRGB(36, 176, 164), Enum.Material.SmoothPlastic, { canCollide = false, castShadow = false })
	screen:SetAttribute("DZ_WorldText", "baseterminal")
	addPointLight(screen, Color3.fromRGB(36, 176, 164), 1.0, 12)
	newMapPart(folder, "BaseTerminalKeyboard", Vector3.new(1.0, 0.14, 1.75), CFrame.new(termX + dirX * 1.62, topY + 1.22, termZ), Color3.fromRGB(30, 36, 46), Enum.Material.SmoothPlastic)
	for krow = 1, 2 do
		newMapPart(folder, "BaseTerminalKey_" .. krow, Vector3.new(0.62, 0.06, 0.14), CFrame.new(termX + dirX * (1.5 + krow * 0.14), topY + 1.3, termZ - 0.35 + (krow - 1) * 0.34), Color3.fromRGB(70, 150, 150), Enum.Material.SmoothPlastic, neonOpts)
		newMapPart(folder, "BaseTerminalKeyB_" .. krow, Vector3.new(0.62, 0.06, 0.14), CFrame.new(termX + dirX * (1.5 + krow * 0.14), topY + 1.3, termZ + 0.05 + (krow - 1) * 0.34), Color3.fromRGB(70, 150, 150), Enum.Material.SmoothPlastic, neonOpts)
	end
	newMapPart(folder, "BaseTerminalLed", Vector3.new(0.06, 0.12, 1.3), CFrame.new(termX + dirX * 1.02, topY + 0.62, termZ), Color3.fromRGB(36, 176, 164), Enum.Material.SmoothPlastic, neonOpts)
	-- 보조 모니터 (기둥 위 작은 화면) + 안테나
	newMapPart(folder, "BaseTerminalPole", Vector3.new(0.2, 1.5, 0.2), CFrame.new(termX - dirX * 0.55, topY + 3.9, termZ + 0.62), termSteel, Enum.Material.Metal)
	newMapPart(folder, "BaseTerminalMonitor2", Vector3.new(1.5, 0.95, 0.14), CFrame.new(termX - dirX * 0.55, topY + 4.9, termZ + 0.62), Color3.fromRGB(40, 62, 70), Enum.Material.SmoothPlastic, { rotation = 20 })
	newMapPart(folder, "BaseTerminalMonitor2Screen", Vector3.new(1.28, 0.74, 0.06), CFrame.new(termX - dirX * 0.55 + dirX * 0.07, topY + 4.9, termZ + 0.62 + dirX * 0.03), Color3.fromRGB(90, 210, 200), Enum.Material.SmoothPlastic, { rotation = 20, canCollide = false, castShadow = false })
	newMapPart(folder, "BaseTerminalAntenna", Vector3.new(0.1, 1.7, 0.1), CFrame.new(termX - dirX * 0.95, topY + 3.9, termZ - 0.8), termSteel, Enum.Material.Metal, neonOpts)
	newMapPart(folder, "BaseTerminalAntennaTip", Vector3.new(0.26, 0.26, 0.26), CFrame.new(termX - dirX * 0.95, topY + 4.82, termZ - 0.8), Color3.fromRGB(36, 176, 164), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })
	slot.Terminal = terminal
	slot.TerminalPrompt = DZ.addPrompt(terminal, "baseTerminal", tostring(slot.Index), "기지 관리", "Manage Base", "🏰 내 기지 단말기", "🏰 My Base Terminal", cfg.TerminalPromptRange)

	-- ⑦ 하늘로 솟는 청록/금색 비컨 빛 기둥 (내 기지 표시 — 64×64 기지 위로 40스터드)
	local beaconH = cfg.BeaconHeight
	local beaconX = x - dirX * 2
	-- 🔨 [v11] 굵은 형광 막대 → 가늘고 세련된 안테나 송신탑! (기단 + 가는 마스트 + 신호 링 3개 + 소형 접시 + 금색 상단 표식)
	local beacon = newMapPart(folder, "BaseBeacon", Vector3.new(0.42, beaconH, 0.42), CFrame.new(beaconX, topY + beaconH * 0.5, z), Color3.fromRGB(36, 176, 164), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, canTouch = false, castShadow = false })
	beacon.Transparency = 0.25
	newMapPart(folder, "BaseBeaconBase", Vector3.new(2.2, 1.2, 2.2), CFrame.new(beaconX, topY + 0.6, z), Color3.fromRGB(40, 46, 58), Enum.Material.Metal)
	newMapPart(folder, "BaseBeaconBase2", Vector3.new(1.3, 1.0, 1.3), CFrame.new(beaconX, topY + 1.7, z), Color3.fromRGB(72, 82, 98), Enum.Material.Metal)
	newMapPart(folder, "BaseBeaconBaseTrim", Vector3.new(2.4, 0.18, 2.4), CFrame.new(beaconX, topY + 1.22, z), Color3.fromRGB(36, 176, 164), Enum.Material.SmoothPlastic, neonOpts)
	for ri = 1, 3 do
		local ringY = topY + 12 + (ri - 1) * 9
		newMapPart(folder, "BaseBeaconRing_" .. ri, Vector3.new(0.14, 1.5 - ri * 0.25, 1.5 - ri * 0.25), CFrame.new(beaconX, ringY, z), Color3.fromRGB(120, 220, 210), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Cylinder, tiltZ = 90, canCollide = false, castShadow = false })
	end
	newMapPart(folder, "BaseBeaconTransceiver", Vector3.new(0.9, 0.5, 0.5), CFrame.new(beaconX + 0.35, topY + 33.5, z), Color3.fromRGB(72, 82, 98), Enum.Material.Metal, neonOpts)
	newMapPart(folder, "BaseBeaconDish", Vector3.new(0.24, 2.2, 2.2), CFrame.new(beaconX + 0.15, topY + 36.2, z), Color3.fromRGB(88, 98, 114), Enum.Material.Metal, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
	local beaconCore = newMapPart(folder, "BaseBeaconCore", Vector3.new(0.9, 0.9, 0.9), CFrame.new(beaconX, topY + beaconH + 0.15, z), Color3.fromRGB(255, 205, 90), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })
	beaconCore.Transparency = 0.1
	addPointLight(beaconCore, Color3.fromRGB(255, 205, 90), 1.6, 26)

	-- ⑧ 방어 시설 + 안내판/금고 속성
	DZ.rebuildBaseDefenses(slot)
	DZ.updateBaseSign(slot)
	DZ.updateVaultVisuals(slot)
	-- 🔨 [v11] 저장해 둔 내가 지은 블록(CustomBlocks) 복원 + 개수 Attribute
	DZ.restoreCustomBlocks(slot, player)
end

-- 기지 상태를 HUD·기지 관리 창이 읽는 Attribute 로 올림
function DZ.pushBaseAttributes(player)
	if not player or not player.Parent then return end
	local slotIndex = S.BaseSlot[player] or 0
	local slot = slotIndex > 0 and DZ.BaseSlots[slotIndex] or nil
	local lv, level = DZ.baseLevelConfig(S.BaseLevel[player])
	local def = S.BaseDefenses[player] or DZ.defaultBaseDefenses()
	player:SetAttribute("BaseSlot", slotIndex)
	player:SetAttribute("BaseLevel", level)
	player:SetAttribute("VaultCoins", math.max(0, math.floor(S.Vault[player] or 0)))
	player:SetAttribute("VaultYield", math.max(0, math.floor(S.VaultYield[player] or 0)))
	player:SetAttribute("VaultCap", lv.VaultCap)
	player:SetAttribute("VaultMaxHP", lv.VaultMaxHP)
	player:SetAttribute("VaultHP", math.floor((slot and slot.VaultHP) or lv.VaultMaxHP))
	player:SetAttribute("Def_turret", math.floor(tonumber(def.turret) or 0))
	player:SetAttribute("Def_laser", math.floor(tonumber(def.laser) or 0))
	player:SetAttribute("Def_guard", math.floor(tonumber(def.guard) or 0))
	player:SetAttribute("Def_shield", math.floor(tonumber(def.shield) or 0))
	player:SetAttribute("BaseRaided", math.max(0, math.floor(S.BaseRaided[player] or 0)))
	player:SetAttribute("BaseRaidsDone", math.max(0, math.floor(S.BasesRaidedBy[player] or 0)))
	DZ.pushCustomBuildAttributes(player)   -- 🔨 [v11] CustomBlockCount / CustomTurretCount / CustomLaserCount
end

-- 빈 기지 슬롯을 찾아 배정 + 기지 건축
function DZ.assignBaseSlot(player)
	if not player or not player.Parent then return 0 end
	if #DZ.BaseSlots == 0 then
		S.BaseSlot[player] = 0
		DZ.pushBaseAttributes(player)
		return 0
	end
	for index = 1, DZ.BaseConfig.SlotCount do
		local slot = DZ.BaseSlots[index]
		if slot and slot.Owner == nil then
			slot.Owner = player
			S.BaseSlot[player] = index
			if not S.BaseDefenses[player] then S.BaseDefenses[player] = DZ.defaultBaseDefenses() end
			DZ.buildBaseOnSlot(slot, player)
			DZ.pushBaseAttributes(player)
			notify(player, T(player, "baseAssigned", index), "good")
			return index
		end
	end
	S.BaseSlot[player] = 0
	DZ.pushBaseAttributes(player)
	notify(player, T(player, "baseFull"), "warn")
	return 0
end

-- 퇴장 시 기지 철거 · 슬롯 반납
function DZ.releaseBaseSlot(player)
	local index = S.BaseSlot[player] or 0
	if index > 0 then
		local slot = DZ.BaseSlots[index]
		if slot and slot.Owner == player then
			DZ.clearDynamicBase(slot)
			slot.Owner = nil
			DZ.updateBaseSign(slot)
		end
	end
	S.BaseSlot[player] = nil
	S.VaultHoldStart[player] = nil
	S.IntruderInBase[player] = nil
	S.LaserSlowUntil[player] = nil
end

-- ── 방어 시설 피격 처리 (침입자의 검·총·수류탄) ──
function DZ.damageBaseDoor(slot, amount)
	if not slot or not slot.Door or not slot.Door.Parent then return false end
	local now = os.clock()
	if slot.DoorHP <= 0 or slot.DoorBrokenUntil > now then return false end
	slot.DoorHP = math.max(0, slot.DoorHP - math.max(1, math.floor(amount)))
	slot.Door:SetAttribute("DoorHP", slot.DoorHP)
	if slot.DoorHP <= 0 then
		slot.DoorBrokenUntil = now + DZ.BaseConfig.DoorRebuildTime
		slot.DoorWarned = true
		slot.Door.CanCollide = false
		slot.Door.Transparency = 0.85
		if slot.Owner then
			notify(slot.Owner, T(slot.Owner, "baseDoorWarn", DZ.BaseConfig.DoorRebuildTime), "bad")
		end
	end
	return true
end

function DZ.damageBaseTurret(slot, index, amount)
	local turret = slot and slot.TurretModels and slot.TurretModels[index]
	if not turret or not turret.Alive then return false end
	turret.HP = math.max(0, turret.HP - math.max(1, math.floor(amount)))
	if turret.HP <= 0 then
		turret.Alive = false
		turret.DeadUntil = os.clock() + DZ.BaseConfig.TurretRespawnTime
		DZ.setTurretAliveVisual(turret, false)
		if slot.Owner then
			notify(slot.Owner, T(slot.Owner, "baseTurretDead", DZ.BaseConfig.TurretRespawnTime), "bad")
		end
	end
	return true
end

function DZ.damageBaseGuard(slot, amount)
	local guard = slot and slot.Guard
	if not guard or not guard.Alive then return false end
	guard.HP = math.max(0, guard.HP - math.max(1, math.floor(amount)))
	if guard.HP <= 0 then
		guard.Alive = false
		guard.RespawnAt = os.clock() + DZ.BaseConfig.GuardRespawnTime
		DZ.setGuardVisible(slot, false)
		if slot.Owner then
			notify(slot.Owner, T(slot.Owner, "baseGuardDead", DZ.BaseConfig.GuardRespawnTime), "bad")
		end
	end
	return true
end

function DZ.damageBaseVault(slot, amount)
	if not slot or not slot.Vault then return false end
	if slot.VaultBroken then return false end
	slot.VaultHP = math.max(0, slot.VaultHP - math.max(1, math.floor(amount)))
	if slot.VaultHP <= 0 then
		slot.VaultBroken = true
		if slot.Owner then
			notify(slot.Owner, T(slot.Owner, "baseVaultBroken"), "bad")
		end
	end
	return true
end

-- 침입자가 노릴 수 있는 기지 목표물 목록 (출입문 · 금고 · 포탑 · 경비 로봇)
function DZ.collectBaseTargets(slot)
	local targets = {}
	if not slot then return targets end
	local now = os.clock()
	if slot.Door and slot.Door.Parent and slot.DoorHP > 0 and slot.DoorBrokenUntil <= now then
		table.insert(targets, { Kind = "door", Pos = slot.Door.Position, Radius = 4.6 })
	end
	if slot.Vault and slot.Vault.Parent and not slot.VaultBroken then
		table.insert(targets, { Kind = "vault", Pos = slot.Vault.Position, Radius = 5.4 })
	end
	for i, turret in ipairs(slot.TurretModels or {}) do
		if turret.Alive then
			table.insert(targets, { Kind = "turret", Index = i, Pos = turret.Pos, Radius = 2.8 })
		end
	end
	if slot.Guard and slot.Guard.Alive then
		table.insert(targets, { Kind = "guard", Pos = slot.Guard.Pos + Vector3.new(0, 2.8, 0), Radius = 2.8 })
	end
	return targets
end

function DZ.applyBaseTargetDamage(slot, target, amount)
	if not target then return false end
	if target.Kind == "door" then
		return DZ.damageBaseDoor(slot, amount)
	elseif target.Kind == "vault" then
		return DZ.damageBaseVault(slot, amount)
	elseif target.Kind == "turret" then
		return DZ.damageBaseTurret(slot, target.Index, amount)
	elseif target.Kind == "guard" then
		return DZ.damageBaseGuard(slot, amount)
	end
	return false
end

function DZ.baseTargetName(player, target)
	local ko = getLocale(player) == "ko"
	if not target then return "?" end
	if target.Kind == "door" then
		return ko and "출입문" or "Shield Door"
	elseif target.Kind == "vault" then
		return ko and "금고" or "Vault"
	elseif target.Kind == "turret" then
		return ko and "자동 포탑" or "Auto Turret"
	elseif target.Kind == "guard" then
		return ko and "경비 로봇" or "Base Guard"
	end
	return "?"
end

-- ── 단말기(E) → 기지 관리 창 열기 ──
function DZ.onBaseTerminalTriggered(player, payload)
	if not player or not player.Parent then return end
	local index = tonumber(payload) or 0
	local ownIndex = S.BaseSlot[player] or 0
	local slot = DZ.BaseSlots[index]
	if not slot or ownIndex ~= index or not slot.Owner or slot.Owner ~= player then
		notify(player, T(player, "baseTerminalDeny"), "warn")
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end
	if not DZ.isInsideBase(slot, root.Position, 0.6) then
		notify(player, T(player, "baseTerminalDeny"), "warn")
		return
	end
	if slot.Terminal and slot.Terminal.Parent then
		local offset = root.Position - slot.Terminal.Position
		if Vector3.new(offset.X, 0, offset.Z).Magnitude > DZ.BaseConfig.TerminalPromptRange + 4 then
			notify(player, T(player, "baseTerminalDeny"), "warn")
			return
		end
	end
	UiRemote:FireClient(player, "openBase")
end

-- ── 금고 E 홀드 프롬프트가 끝났을 때 (Triggered) ──
function DZ.onVaultPromptTriggered(player, payload)
	if not player or not player.Parent then return end
	local index = tonumber(payload) or 0
	local slot = DZ.BaseSlots[index]
	if not slot then return end
	if not slot.Owner then
		notify(player, T(player, "raidVaultEmptySlot"), "info")
		return
	end
	if slot.Owner == player then
		notify(player, T(player, "raidVaultOwner"), "info")
		return
	end
	DZ.performBaseRaid(player, slot, true)
end

-- ── 금고 털기 실행 (서버 검증: 기지 안 · 금고 근처 · 2.5초 홀드 · 보호막) ──
function DZ.performBaseRaid(raider, slot, verifyHold)
	if not raider or not raider.Parent then return false end
	local owner = slot and slot.Owner
	if not owner then return false end
	if owner == raider then
		notify(raider, T(raider, "raidVaultOwner"), "info")
		return false
	end
	local character = raider.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return false end
	local now = os.clock()
	if not DZ.isInsideBase(slot, root.Position, 1.5) then
		notify(raider, T(raider, "raidVaultTooFar"), "warn")
		return false
	end
	local vaultPos = (slot.Vault and slot.Vault.Position) or Vector3.new(slot.X, slot.TopY, slot.Z)
	local offset = root.Position - vaultPos
	local flat = Vector3.new(offset.X, 0, offset.Z).Magnitude
	if flat > DZ.BaseConfig.VaultRadius + 3 then
		notify(raider, T(raider, "raidVaultTooFar"), "warn")
		return false
	end
	if verifyHold then
		local holdStart = S.VaultHoldStart[raider]
		if not holdStart or (now - holdStart) < (DZ.BaseConfig.RaidHoldTime - 0.3) then
			notify(raider, T(raider, "raidVaultHold"), "warn")
			return false
		end
	end
	local shieldUntil = S.BaseRaidCooldown[owner] or 0
	if shieldUntil > now then
		local remain = math.ceil(shieldUntil - now)
		notify(raider, T(raider, "raidVaultShield", DZ.formatClock(remain)), "warn")
		return false
	end

	local cfg = DZ.BaseConfig
	local lv, level = DZ.baseLevelConfig(S.BaseLevel[owner])
	local def = S.BaseDefenses[owner] or DZ.defaultBaseDefenses()
	local vault = math.max(0, math.floor(S.Vault[owner] or 0))
	local yield = math.max(0, math.floor(S.VaultYield[owner] or 0))
	local rate = cfg.RaidStealRate + (lv.StealBonus or 0)
	if (tonumber(def.shield) or 0) >= 1 then
		rate = rate - cfg.ShieldStealReduce
	end
	if slot.VaultBroken then
		rate = rate + cfg.VaultBreakStealBonus
	end
	rate = math.clamp(rate, 0.05, 0.6)
	local stolen = math.floor(vault * rate)
	local stolenYield = math.floor(yield * cfg.RaidYieldRate)
	S.Vault[owner] = vault - stolen
	S.VaultYield[owner] = yield - stolenYield
	local rawReward = stolen + stolenYield
	local rewardCoins = math.max(cfg.RaidMinCoins, rawReward)
	local rewardGems = math.clamp(cfg.RaidGemBase + math.floor(stolen / cfg.RaidGemPerCoin), cfg.RaidGemBase, cfg.RaidGemMax)
	Cash[raider] = (Cash[raider] or 0) + rewardCoins
	pushCash(raider)
	DZ.addGems(raider, rewardGems)
	S.BasesRaidedBy[raider] = (S.BasesRaidedBy[raider] or 0) + 1
	S.BaseRaided[owner] = (S.BaseRaided[owner] or 0) + 1
	S.BaseRaidCooldown[owner] = now + cfg.RaidCooldown
	slot.VaultHP = math.max(0, slot.VaultHP - math.max(10, math.floor(stolen * 0.25)))
	slot.VaultBroken = slot.VaultHP <= 0
	S.VaultHoldStart[raider] = nil
	-- 🚨 금고를 턴 대가: 수배 ★+1 · 현상금 증가
	DZ.addWanted(raider, 1, cfg.RaidBounty + math.floor(stolen * 0.5))
	if rawReward >= cfg.RaidMinCoins then
		notify(raider, T(raider, "raidSuccess", owner.DisplayName, formatNumber(stolen), formatNumber(rewardCoins), rewardGems, cfg.RaidCooldown), "good")
	else
		notify(raider, T(raider, "raidBonusCoins", formatNumber(rewardCoins), rewardGems, cfg.RaidCooldown), "good")
	end
	notify(owner, T(owner, "raidVictim", raider.DisplayName, formatNumber(stolen), cfg.RaidCooldown), "bad")
	notifyAll("raidBroadcast", "event", raider.DisplayName, owner.DisplayName, formatNumber(stolen))
	DZ.pushBaseAttributes(owner)
	DZ.pushBaseAttributes(raider)
	DZ.updateVaultVisuals(slot)
	savePlayerData(owner)
	savePlayerData(raider)
	refreshRankingBoard()
	refreshBountyBoard()
	return true
end

-- 기지 관리 요청은 '내 기지 안'에서만 허용
function DZ.requireOwnBase(player)
	local index = S.BaseSlot[player] or 0
	local slot = index > 0 and DZ.BaseSlots[index] or nil
	if not slot or slot.Owner ~= player then return nil end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return nil end
	if not DZ.isInsideBase(slot, root.Position, 1.5) then return nil end
	return slot
end

-- 🏰 [v8] 내 기지로 이동 — 안전구역(광장)에 있을 때만 순간이동! (전투·위험구역·수배 도주 악용 방지)
function DZ.teleportToOwnBase(player)
	if not player or not player.Parent then return false end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return false end
	local safeZone = getZonePart("SafeZone")
	if ZoneStates[player] ~= "safe" or (safeZone and not isInsideZone(safeZone, root.Position)) then
		notify(player, T(player, "baseTeleportSafeOnly"), "warn")
		return false
	end
	local index = S.BaseSlot[player] or 0
	local slot = index > 0 and DZ.BaseSlots[index] or nil
	if not slot or slot.Owner ~= player then
		notify(player, T(player, "baseTeleportNoSlot"), "warn")
		return false
	end
	local now = os.clock()
	if now - (S.BaseTeleportAt[player] or -999) < DZ.BaseConfig.TeleportCooldown then
		notify(player, T(player, "baseTeleportCooldown"), "info")
		return false
	end
	S.BaseTeleportAt[player] = now
	local cfg = DZ.BaseConfig
	local fromPos = root.Position
	local dest = Vector3.new(slot.X + slot.DirX * (cfg.HalfSize - 8), slot.TopY + 4, slot.Z)
	root.CFrame = CFrame.new(dest)
	FxRemote:FireAllClients("warp", fromPos, dest, Color3.fromRGB(120, 235, 255))
	notify(player, T(player, "baseTeleported"), "good")
	return true
end

-- 클라이언트 → 서버 : 기지 업그레이드 · 금고 예치/출금 · 방어 시설 구매 · 내 기지로 이동
function DZ.onBaseRequest(player, action, key)
	if not player or not player.Parent then return end
	if type(action) ~= "string" then return end
	if action == "goBase" then
		DZ.teleportToOwnBase(player)
		return
	end
	local slot = DZ.requireOwnBase(player)
	if not slot then
		notify(player, T(player, "baseLocked"), "warn")
		return
	end
	local lang = getLocale(player)

	if action == "upgradeCoin" or action == "upgradeGem" then
		local _, level = DZ.baseLevelConfig(S.BaseLevel[player])
		if level >= DZ.BaseMaxLevel then
			notify(player, T(player, "baseMaxLevel"), "warn")
			return
		end
		local lv = DZ.BaseLevels[level]
		if action == "upgradeCoin" then
			if (Cash[player] or 0) < lv.UpgradeCoin then
				notify(player, T(player, "baseUpgradeCoins", formatNumber(lv.UpgradeCoin), formatNumber(Cash[player] or 0)), "bad")
				return
			end
			Cash[player] = (Cash[player] or 0) - lv.UpgradeCoin
			pushCash(player)
		else
			if (S.Gems[player] or 0) < lv.UpgradeGem then
				notify(player, T(player, "baseUpgradeGems", lv.UpgradeGem, S.Gems[player] or 0), "bad")
				return
			end
			DZ.spendGems(player, lv.UpgradeGem)
		end
		S.BaseLevel[player] = level + 1
		local newLv = DZ.BaseLevels[level + 1]
		DZ.buildBaseOnSlot(slot, player)
		local displayName = (lang == "ko") and newLv.Name_ko or newLv.Name_en
		notify(player, T(player, "baseUpgraded", level + 1, displayName, formatNumber(newLv.VaultCap), newLv.VaultMaxHP, math.floor(newLv.InterestRate * 100 + 0.5)), "good")
		DZ.pushBaseAttributes(player)
		savePlayerData(player)
		refreshRankingBoard()
		return
	end

	if action == "deposit" then
		local lv = DZ.baseLevelConfig(S.BaseLevel[player])
		local cap = lv.VaultCap
		local vault = math.max(0, math.floor(S.Vault[player] or 0))
		local space = math.max(0, cap - vault)
		local cash = math.max(0, math.floor(Cash[player] or 0))
		if space <= 0 then
			notify(player, T(player, "vaultDepositFull", formatNumber(cap)), "warn")
			return
		end
		local want = 0
		if key == "max" then
			want = math.min(cash, space)
		else
			want = math.min(math.max(0, math.floor(tonumber(key) or 0)), space, cash)
		end
		if cash <= 0 or want <= 0 then
			notify(player, T(player, "vaultDepositNoCash"), "info")
			return
		end
		Cash[player] = cash - want
		S.Vault[player] = vault + want
		local now = os.clock()
		if (S.VaultInterestAt[player] or 0) <= now then
			S.VaultInterestAt[player] = now + DZ.BaseConfig.InterestInterval
		end
		pushCash(player)
		DZ.pushBaseAttributes(player)
		DZ.updateVaultVisuals(slot)
		savePlayerData(player)
		refreshRankingBoard()
		notify(player, T(player, "vaultDeposit", formatNumber(want), formatNumber(vault + want), formatNumber(cap)), "good")
		return
	end

	if action == "withdraw" then
		local vault = math.max(0, math.floor(S.Vault[player] or 0))
		local yield = math.max(0, math.floor(S.VaultYield[player] or 0))
		local total = vault + yield
		if total <= 0 then
			notify(player, T(player, "vaultEmpty"), "info")
			return
		end
		S.Vault[player] = 0
		S.VaultYield[player] = 0
		S.VaultInterestAt[player] = 0
		Cash[player] = (Cash[player] or 0) + total
		pushCash(player)
		DZ.pushBaseAttributes(player)
		DZ.updateVaultVisuals(slot)
		savePlayerData(player)
		refreshRankingBoard()
		notify(player, T(player, "vaultWithdraw", formatNumber(total), formatNumber(vault), formatNumber(yield)), "good")
		return
	end

	if action == "defense" then
		local defKey = key
		local def = (type(defKey) == "string") and DZ.BaseDefenses[defKey] or nil
		if not def then return end
		local owned = S.BaseDefenses[player]
		if not owned then
			owned = DZ.defaultBaseDefenses()
			S.BaseDefenses[player] = owned
		end
		local count = math.clamp(math.floor(tonumber(owned[defKey]) or 0), 0, def.Max)
		local displayName = (lang == "ko") and def.Name_ko or def.Name_en
		if count >= def.Max then
			notify(player, T(player, "baseDefenseMax", displayName, def.Max), "warn")
			return
		end
		local price = def.Prices[count + 1] or def.Prices[1] or 0
		if def.Currency == "gem" then
			if (S.Gems[player] or 0) < price then
				notify(player, T(player, "baseDefenseGems", displayName, price, S.Gems[player] or 0), "bad")
				return
			end
			DZ.spendGems(player, price)
		else
			if (Cash[player] or 0) < price then
				notify(player, T(player, "baseDefenseCoins", displayName, formatNumber(price), formatNumber(Cash[player] or 0)), "bad")
				return
			end
			Cash[player] = (Cash[player] or 0) - price
			pushCash(player)
		end
		owned[defKey] = count + 1
		if defKey == "shield" then
			local lv = DZ.baseLevelConfig(S.BaseLevel[player])
			slot.DoorMaxHP = math.floor(lv.DoorMaxHP * def.DoorMult)
			slot.DoorHP = slot.DoorMaxHP
			if slot.Door and slot.Door.Parent then
				slot.Door:SetAttribute("DoorHP", slot.DoorHP)
				slot.Door:SetAttribute("DoorMaxHP", slot.DoorMaxHP)
			end
		end
		DZ.rebuildBaseDefenses(slot)
		DZ.pushBaseAttributes(player)
		DZ.updateBaseSign(slot)
		DZ.updateVaultVisuals(slot)
		savePlayerData(player)
		refreshRankingBoard()
		local priceLabel = (def.Currency == "gem") and (tostring(price) .. "💎") or (formatNumber(price) .. " 코인")
		notify(player, T(player, "baseDefenseBought", displayName, priceLabel), "good")
		return
	end
end

-- ── 기지 상시 처리 (0.1초마다) : 출입문 · 단말기/금고 프롬프트 · 포탑 · 레이저 · 경비 로봇 · 금고 이자 ──
function DZ.updateBases(dt)
	dt = dt or 0.1
	local now = os.clock()
	local cfg = DZ.BaseConfig

	-- ① 레이저 둔화가 끝난 플레이어 이동속도 복구
	for _, player in ipairs(Players:GetPlayers()) do
		local untilAt = S.LaserSlowUntil[player]
		if untilAt and now >= untilAt then
			S.LaserSlowUntil[player] = nil
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				humanoid.WalkSpeed = getWalkSpeed(player)
			end
		end
	end

	for index = 1, #DZ.BaseSlots do
		local slot = DZ.BaseSlots[index]
		local owner = slot and slot.Owner
		if slot and owner and owner.Parent and slot.Folder and slot.Folder.Parent then
			-- ② 침입자 목록 (기지 안에 살아 있는 '다른 플레이어')
			local intruders = {}
			local intruderSet = {}
			for _, player in ipairs(Players:GetPlayers()) do
				if player ~= owner then
					local character = player.Character
					local humanoid = character and character:FindFirstChildOfClass("Humanoid")
					local root = character and character:FindFirstChild("HumanoidRootPart")
					if humanoid and root and humanoid.Health > 0 and DZ.isInsideBase(slot, root.Position, 0.6) then
						table.insert(intruders, { Player = player, Root = root, Humanoid = humanoid })
						intruderSet[player] = true
					end
				end
			end

			-- ③ 침입 시작 알림 (기지 주인에게 토스트) · 기지 밖으로 나간 침입자 정리
			for _, intruder in ipairs(intruders) do
				local p = intruder.Player
				if (S.IntruderInBase[p] or 0) ~= index then
					S.IntruderInBase[p] = index
					notify(owner, T(owner, "baseIntruderWarn", p.DisplayName), "bad")
				end
			end
			for p, slotIndex in pairs(S.IntruderInBase) do
				if slotIndex == index and not intruderSet[p] then
					S.IntruderInBase[p] = nil
					S.VaultHoldStart[p] = nil
				end
			end

			-- ④ 출입문 — 주인이 가까이 오면 자동 열림 · 침입자는 막힘 · 부서지면 일정 시간 뒤 자동 복구
			local door = slot.Door
			if door and door.Parent then
				if slot.DoorBrokenUntil > 0 and now >= slot.DoorBrokenUntil then
					slot.DoorBrokenUntil = 0
					slot.DoorHP = slot.DoorMaxHP
					door:SetAttribute("DoorHP", slot.DoorHP)
					if slot.DoorWarned then
						slot.DoorWarned = false
						notify(owner, T(owner, "baseDoorRepaired"), "info")
					end
				end
				if slot.DoorBrokenUntil > now then
					door.CanCollide = false
					door.Transparency = 0.85
				else
					local ownerRoot = owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
					local ownerNear = false
					if ownerRoot then
						local off = ownerRoot.Position - door.Position
						ownerNear = Vector3.new(off.X, 0, off.Z).Magnitude <= cfg.OwnerDoorOpenRange
					end
					if ownerNear then
						door.CanCollide = false
						door.Transparency = 0.45
					else
						door.CanCollide = true
						door.Transparency = 0.0
					end
				end
			end

			-- ⑤ 단말기 프롬프트는 주인이 기지 안에서 단말기 가까이 있을 때만 켜짐
			if slot.TerminalPrompt and slot.Terminal then
				local ownerCharacter = owner.Character
				local ownerRoot = ownerCharacter and ownerCharacter:FindFirstChild("HumanoidRootPart")
				local ownerHuman = ownerCharacter and ownerCharacter:FindFirstChildOfClass("Humanoid")
				local canUse = false
				if ownerRoot and ownerHuman and ownerHuman.Health > 0 and DZ.isInsideBase(slot, ownerRoot.Position, 0.6) then
					local off = ownerRoot.Position - slot.Terminal.Position
					canUse = Vector3.new(off.X, 0, off.Z).Magnitude <= cfg.TerminalPromptRange
				end
				if slot.TerminalPrompt.Enabled ~= canUse then
					slot.TerminalPrompt.Enabled = canUse
				end
			end

			-- ⑥ 금고 : 보호막 · 약탈 프롬프트 · 홀드 시작 기록 · 체력 자연 회복
			local shielded = (S.BaseRaidCooldown[owner] or 0) > now
			if slot.VaultPrompt then
				local enabled = (#intruders > 0) and not shielded
				if slot.VaultPrompt.Enabled ~= enabled then
					slot.VaultPrompt.Enabled = enabled
				end
			end
			if slot.Vault then
				for _, intruder in ipairs(intruders) do
					local p = intruder.Player
					local off = intruder.Root.Position - slot.Vault.Position
					local flat = Vector3.new(off.X, 0, off.Z).Magnitude
					if flat <= cfg.VaultRadius + 4 then
						if not S.VaultHoldStart[p] then
							S.VaultHoldStart[p] = now
						end
					else
						S.VaultHoldStart[p] = nil
					end
				end
			end
			if #intruders == 0 and not slot.VaultBroken and slot.VaultHP < slot.VaultMaxHP then
				slot.VaultHP = math.min(slot.VaultMaxHP, slot.VaultHP + cfg.VaultRegenPerSec * dt)
			end

			-- ⑦ 자동 포탑 — 사거리 안 침입자에게 레이저 궤적 + 데미지
			local turretDef = DZ.BaseDefenses.turret
			for _, turret in ipairs(slot.TurretModels or {}) do
				if not turret.Alive then
					if turret.DeadUntil > 0 and now >= turret.DeadUntil then
						turret.DeadUntil = 0
						turret.Alive = true
						turret.HP = turret.MaxHP
						DZ.setTurretAliveVisual(turret, true)
						notify(owner, T(owner, "baseTurretBack"), "good")
					end
				else
					local best, bestDist = nil, turretDef.Range
					for _, intruder in ipairs(intruders) do
						local off = intruder.Root.Position - turret.Pos
						local dist = Vector3.new(off.X, 0, off.Z).Magnitude
						if dist <= bestDist then
							bestDist = dist
							best = intruder
						end
					end
					if best and now - (turret.LastShot or 0) >= turretDef.Cooldown then
						turret.LastShot = now
						FxRemote:FireAllClients("tracer", turret.Pos, best.Root.Position, Color3.fromRGB(255, 90, 90))
						DZ.applyPlayerDamage(nil, best.Player, turretDef.Damage, "turret")
					end
				end
			end

			-- ⑧ 레이저 함정 — 빔을 지나가는 침입자는 감전 데미지 + 둔화 (주인은 무시)
			local laserDef = DZ.BaseDefenses.laser
			for _, laser in ipairs(slot.LaserModels or {}) do
				if now - (laser.LastZap or 0) >= cfg.LaserRecharge then
					local hit = nil
					for _, intruder in ipairs(intruders) do
						local pos = intruder.Root.Position
						local dx = math.abs(pos.X - laser.BeamX)
						local dz = math.abs(pos.Z - slot.Z)
						if dx <= laserDef.BeamRange and dz <= laser.BeamHalf + 1.5 and math.abs(pos.Y - laser.BeamY) <= 5 then
							hit = intruder
							break
						end
					end
					if hit then
						laser.LastZap = now
						DZ.applyPlayerDamage(nil, hit.Player, laserDef.Damage, "laser")
						if hit.Humanoid.Health > 0 then
							hit.Humanoid.WalkSpeed = getWalkSpeed(hit.Player) * laserDef.SlowFactor
							S.LaserSlowUntil[hit.Player] = now + laserDef.SlowTime
						end
						FxRemote:FireAllClients("shock", hit.Root.Position, Color3.fromRGB(255, 90, 90))
					end
				end
			end

			-- ⑦-2) 🔨 [v11] 직접 배치 자동 포탑 — 원하는 자리에서 침입자 자동 사격 (레이저 궤적 · 9뎀 · 0.7초)
			for _, cturret in ipairs(slot.CustomTurrets or {}) do
				local best, bestDist = nil, turretDef.Range
				for _, intruder in ipairs(intruders) do
					local off = intruder.Root.Position - cturret.Pos
					local dist = Vector3.new(off.X, 0, off.Z).Magnitude
					if dist <= bestDist then
						bestDist = dist
						best = intruder
					end
				end
				if best and now - (cturret.LastShot or 0) >= turretDef.Cooldown then
					cturret.LastShot = now
					FxRemote:FireAllClients("tracer", cturret.Pos, best.Root.Position, Color3.fromRGB(255, 120, 90))
					DZ.applyPlayerDamage(nil, best.Player, turretDef.Damage, "turret")
				end
			end

			-- ⑧-2) 🔨 [v11] 직접 배치 레이저 함정 — 8스터드 빔을 지나가는 침입자 감전(14뎀 + 2초 둔화 · 주인 무시)
			for _, claser in ipairs(slot.CustomLasers or {}) do
				if now - (claser.LastZap or 0) >= cfg.LaserRecharge then
					local hit = nil
					for _, intruder in ipairs(intruders) do
						local pos = intruder.Root.Position
						local dx, dz = pos.X - claser.Pos.X, pos.Z - claser.Pos.Z
						local along, across
						if claser.AxisX then
							along = math.abs(dx)
							across = math.abs(dz)
						else
							along = math.abs(dz)
							across = math.abs(dx)
						end
						if along <= claser.HalfSpan + 0.6 and across <= laserDef.BeamRange and math.abs(pos.Y - claser.Pos.Y) <= 5 then
							hit = intruder
							break
						end
					end
					if hit then
						claser.LastZap = now
						DZ.applyPlayerDamage(nil, hit.Player, laserDef.Damage, "laser")
						if hit.Humanoid.Health > 0 then
							hit.Humanoid.WalkSpeed = getWalkSpeed(hit.Player) * laserDef.SlowFactor
							S.LaserSlowUntil[hit.Player] = now + laserDef.SlowTime
						end
						FxRemote:FireAllClients("shock", hit.Root.Position, Color3.fromRGB(255, 120, 90))
					end
				end
			end

			-- ⑨ 경비 로봇 — 기지 안 순찰 · 침입자 추격 · 공격
			local guard = slot.Guard
			local guardDef = DZ.BaseDefenses.guard
			if guard and slot.GuardModel then
				if not guard.Alive then
					if guard.RespawnAt > 0 and now >= guard.RespawnAt then
						guard.RespawnAt = 0
						guard.Alive = true
						guard.HP = guard.MaxHP
						guard.Pos = guard.SpawnPos
						DZ.setGuardVisible(slot, true)
						DZ.setGuardPosition(slot, guard.Pos)
						notify(owner, T(owner, "baseGuardBack"), "good")
					end
				else
					local target, targetDist = nil, guardDef.AggroRange
					for _, intruder in ipairs(intruders) do
						local off = intruder.Root.Position - guard.Pos
						local dist = Vector3.new(off.X, 0, off.Z).Magnitude
						if dist <= targetDist then
							targetDist = dist
							target = intruder
						end
					end
					local moved = false
					if target then
						local off = target.Root.Position - guard.Pos
						local flat = Vector3.new(off.X, 0, off.Z)
						local dist = flat.Magnitude
						if dist > guardDef.Range * 0.85 then
							local dir = (dist > 0.05) and flat.Unit or Vector3.new(0, 0, 1)
							local step = math.min(guardDef.MoveSpeed * dt, dist - guardDef.Range * 0.75)
							local nextPos = guard.Pos + dir * step
							local half = cfg.HalfSize - 1.5
							nextPos = Vector3.new(math.clamp(nextPos.X, slot.X - half, slot.X + half), slot.TopY, math.clamp(nextPos.Z, slot.Z - half, slot.Z + half))
							guard.Pos = nextPos
							moved = true
						end
						if dist <= guardDef.Range and now - (guard.LastAttack or 0) >= guardDef.Cooldown then
							guard.LastAttack = now
							DZ.applyPlayerDamage(nil, target.Player, guardDef.Damage, "guard")
						end
					end
					if not moved and not target then
						local points = DZ.getGuardPatrolPoints(slot)
						local point = points[guard.PatrolIndex or 1] or points[1]
						local off = point - guard.Pos
						local flat = Vector3.new(off.X, 0, off.Z)
						local dist = flat.Magnitude
						if dist < 1.2 then
							guard.PatrolIndex = ((guard.PatrolIndex or 1) % #points) + 1
						else
							local dir = flat.Unit
							local step = math.min(guardDef.MoveSpeed * 0.55 * dt, dist)
							guard.Pos = guard.Pos + dir * step
						end
					end
					DZ.setGuardPosition(slot, guard.Pos)
				end
			end

			-- ⑩ 금고 이자 (InterestInterval 초마다 — 예치금 × 레벨 이자율)
			local vaultCoins = math.max(0, math.floor(S.Vault[owner] or 0))
			if vaultCoins > 0 then
				local nextAt = S.VaultInterestAt[owner] or 0
				if nextAt <= 0 then
					S.VaultInterestAt[owner] = now + cfg.InterestInterval
				elseif now >= nextAt then
					local lv = DZ.BaseLevels[math.clamp(math.floor(tonumber(S.BaseLevel[owner]) or 1), 1, DZ.BaseMaxLevel)]
					local yieldNow = math.max(0, math.floor(S.VaultYield[owner] or 0))
					local capYield = math.max(100, math.floor(vaultCoins * 0.5))
					local totalGain = 0
					local steps = 0
					while now >= nextAt and steps < 20 do
						local gain = math.floor(vaultCoins * lv.InterestRate)
						if gain > 0 and yieldNow < capYield then
							local add = math.min(gain, capYield - yieldNow)
							yieldNow = yieldNow + add
							totalGain = totalGain + add
						end
						nextAt = nextAt + cfg.InterestInterval
						steps = steps + 1
					end
					S.VaultYield[owner] = yieldNow
					S.VaultInterestAt[owner] = nextAt
					DZ.pushBaseAttributes(owner)
					DZ.updateVaultVisuals(slot)
					if totalGain > 0 then
						notify(owner, T(owner, "vaultInterest", formatNumber(totalGain), formatNumber(vaultCoins)), "info")
						savePlayerData(owner)
					end
				end
			else
				S.VaultInterestAt[owner] = 0
			end

			-- ⑪ 보호막 · 금고 체력 Attribute + 금고 3D 표시 갱신
			local remain = math.max(0, math.ceil((S.BaseRaidCooldown[owner] or 0) - now))
			if owner:GetAttribute("RaidShieldRemain") ~= remain then
				owner:SetAttribute("RaidShieldRemain", remain)
			end
			local vaultHPAttr = math.floor(slot.VaultHP)
			if owner:GetAttribute("VaultHP") ~= vaultHPAttr then
				owner:SetAttribute("VaultHP", vaultHPAttr)
			end
			local brokenAttr = slot.VaultBroken == true
			if owner:GetAttribute("VaultBroken") ~= brokenAttr then
				owner:SetAttribute("VaultBroken", brokenAttr)
			end
			DZ.updateVaultVisuals(slot)
		end
	end
end

-- 기지 설정(방어 시설 · 레벨)을 클라이언트가 읽는 Folder 로 배포
function DZ.publishBaseConfig()
	local old = ReplicatedStorage:FindFirstChild("DZ_BaseConfig")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "DZ_BaseConfig"
	folder.Parent = ReplicatedStorage
	folder:SetAttribute("DefenseOrder", table.concat(DZ.BaseDefenseOrder, ","))
	folder:SetAttribute("MaxLevel", DZ.BaseMaxLevel)
	folder:SetAttribute("SlotCount", DZ.BaseConfig.SlotCount)
	-- 🔨 [v11] 직접 건축용 기지 기하 정보 (클라이언트 고스트 미리보기·그리드 스냅용)
	folder:SetAttribute("HalfSize", DZ.BaseConfig.HalfSize)
	folder:SetAttribute("FloorTopY", DZ.BaseConfig.FloorTopY)
	folder:SetAttribute("DoorHalfWidth", DZ.BaseConfig.DoorHalfWidth)
	folder:SetAttribute("BuildLevelHeight", DZ.BuildLevelHeight)
	local slotPosParts = {}
	for _, pos in ipairs(DZ.BaseSlotPositions) do
		table.insert(slotPosParts, tostring(pos.x) .. ":" .. tostring(pos.z))
	end
	folder:SetAttribute("SlotPositions", table.concat(slotPosParts, ","))
	-- 🔨 [v11] 직접 건축 설정 (클라이언트 하단 건축 팔레트가 읽음)
	folder:SetAttribute("BuildOrder", table.concat(DZ.BuildOrder, ","))
	folder:SetAttribute("BuildGrid", DZ.BuildGrid)
	folder:SetAttribute("BuildMaxBlocks", DZ.BuildMaxBlocks)
	folder:SetAttribute("BuildMaxTurrets", DZ.BuildMaxTurrets)
	folder:SetAttribute("BuildMaxLasers", DZ.BuildMaxLasers)
	folder:SetAttribute("BuildRefund", DZ.BuildRefundRate)
	for _, key in ipairs(DZ.BuildOrder) do
		local bdef = DZ.BuildDefs[key]
		local bconfig = Instance.new("Configuration")
		bconfig.Name = "build_" .. key
		bconfig:SetAttribute("Key", key)
		bconfig:SetAttribute("Icon", bdef.Icon)
		bconfig:SetAttribute("Cost", bdef.Cost)
		bconfig:SetAttribute("Kind", bdef.Kind)
		local bmax = bdef.Max or 0
		if bdef.Kind == "block" then bmax = DZ.BuildMaxBlocks
		elseif bdef.Kind == "turret" then bmax = DZ.BuildMaxTurrets
		elseif bdef.Kind == "laser" then bmax = DZ.BuildMaxLasers end
		bconfig:SetAttribute("Max", bmax)
		bconfig:SetAttribute("Name_ko", bdef.Name_ko)
		bconfig:SetAttribute("Name_en", bdef.Name_en)
		bconfig:SetAttribute("Desc_ko", bdef.Desc_ko)
		bconfig:SetAttribute("Desc_en", bdef.Desc_en)
		bconfig.Parent = folder
	end
	for _, key in ipairs(DZ.BaseDefenseOrder) do
		local def = DZ.BaseDefenses[key]
		local config = Instance.new("Configuration")
		config.Name = "def_" .. key
		config:SetAttribute("Key", key)
		config:SetAttribute("Icon", def.Icon)
		config:SetAttribute("Max", def.Max)
		config:SetAttribute("Currency", def.Currency)
		config:SetAttribute("Prices", table.concat({ tostring(def.Prices[1] or 0), tostring(def.Prices[2] or def.Prices[1] or 0) }, ","))
		config:SetAttribute("Name_ko", def.Name_ko)
		config:SetAttribute("Name_en", def.Name_en)
		config:SetAttribute("Desc_ko", def.Desc_ko)
		config:SetAttribute("Desc_en", def.Desc_en)
		config.Parent = folder
	end
	for level = 1, DZ.BaseMaxLevel do
		local lv = DZ.BaseLevels[level]
		local config = Instance.new("Configuration")
		config.Name = "level_" .. tostring(level)
		config:SetAttribute("Level", level)
		config:SetAttribute("Name_ko", lv.Name_ko)
		config:SetAttribute("Name_en", lv.Name_en)
		config:SetAttribute("VaultMaxHP", lv.VaultMaxHP)
		config:SetAttribute("VaultCap", lv.VaultCap)
		config:SetAttribute("InterestRate", lv.InterestRate)
		config:SetAttribute("DoorMaxHP", lv.DoorMaxHP)
		config:SetAttribute("UpgradeCoin", lv.UpgradeCoin)
		config:SetAttribute("UpgradeGem", lv.UpgradeGem)
		config.Parent = folder
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 👤 19. 플레이어 입장 / 캐릭터 생성 / 퇴장
-- ══════════════════════════════════════════════════════════════════════
function DZ.onCharacterSpawned(player, character)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if humanoid then
		-- 업그레이드 체력·이동속도 적용 (2단계)
		local maxHealth = getMaxHealth(player)
		humanoid.MaxHealth = maxHealth
		humanoid.Health = maxHealth
		humanoid.WalkSpeed = getWalkSpeed(player)

		humanoid.Died:Connect(function()
			-- 🚨 [1차] 누가 나를 쓰러뜨렸는지 확인 (수배/현상금 귀속)
			local attacker = nil
			local info = S.LastAttacker[player]
			if info and info.Player and info.Player ~= player and (os.clock() - (info.At or 0)) <= DZ.Wanted.AttackMemory then
				attacker = info.Player
			end
			local victimBagValue = getBagTotalValue(getBag(player))
			dropBagOnDeath(player, character)
			ZoneStates[player] = nil
			player:SetAttribute("Zone", "outside")
			player:SetAttribute("BaseInSlot", 0)
			S.VaultHoldStart[player] = nil
			S.IntruderInBase[player] = nil
			S.LaserSlowUntil[player] = nil
			S.LastAttacker[player] = nil
			if attacker and attacker.Parent and ZoneStates[attacker] == "danger" then
				DZ.handlePvPKill(attacker, player, victimBagValue)
			end
		end)
	end

	-- 매번 SafeZone 한가운데 위로 리스폰 (기본 SpawnLocation 이 어디에 있든 OK)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root then
		local function snapToSafeZone()
			local safeZone = getZonePart("SafeZone")
			if safeZone and character.Parent then
				-- ☀️ [v9] 캐릭터가 반드시 SafeZone 내부 정중앙 (cx, topY + 3.5, cz) 에 서도록!
				local topY = safeZone.Position.Y + safeZone.Size.Y * 0.5
				local spawnPos = Vector3.new(safeZone.Position.X, topY + 3.5, safeZone.Position.Z)
				character:PivotTo(CFrame.new(spawnPos))
				local liveRoot = character:FindFirstChild("HumanoidRootPart")
				if liveRoot then
					liveRoot.CFrame = CFrame.new(spawnPos)
				end
			end
		end
		-- SpawnLocation 이 멀리 있어도 구역 밖에 떨어지지 않게 즉시 한 번, 물리 적용 뒤 한 번 더 이동
		snapToSafeZone()
		task.wait(0.15)
		snapToSafeZone()
		task.wait(0.2)
		snapToSafeZone()
	end
end

function DZ.onPlayerAdded(player)
	Bags[player] = {}
	Cash[player] = 0
	S.Gems[player] = 0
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
	S.CustomBlocks[player] = {}   -- 🔨 [v11] 직접 지은 블록 목록
	S.LangPref[player] = nil      -- 🌐 [v11] 수동 언어 설정 (DataStore 에서 불러오기)
	player:SetAttribute("PrefLang", "")
	player:SetAttribute("CustomBlockCount", 0)
	player:SetAttribute("CustomTurretCount", 0)
	player:SetAttribute("CustomLaserCount", 0)
	-- [1차] 무기 · 스킨 · 부스터 · 수배/현상금 기본값
	S.OwnedWeapons[player] = {}
	S.EquippedWeapon[player] = DZ.DefaultWeapon
	S.OwnedSkins[player] = {}
	S.ActiveSkin[player] = nil
	S.CoinBoostUntil[player] = 0
	S.SpeedBoostUntil[player] = 0
	S.Heat[player] = 0
	S.Bounty[player] = 0
	S.Kills[player] = 0
	S.BountyKills[player] = 0
	S.LastCrime[player] = nil
	S.LastAttacker[player] = nil
	S.LastShot[player] = 0
	S.LastThrow[player] = 0
	S.FreeChestNextAt[player] = 0
	-- 🏰 [2차] 개인 기지 기본값
	S.BaseSlot[player] = 0
	S.BaseLevel[player] = 1
	S.Vault[player] = 0
	S.VaultYield[player] = 0
	S.BaseDefenses[player] = DZ.defaultBaseDefenses()
	S.BaseRaidCooldown[player] = 0
	S.BaseRaided[player] = 0
	S.BasesRaidedBy[player] = 0
	S.VaultHoldStart[player] = nil
	S.IntruderInBase[player] = nil
	S.LaserSlowUntil[player] = nil
	S.VaultInterestAt[player] = 0

	setupLeaderstats(player)

	-- HUD 가 바로 읽을 수 있게 기본값 세팅
	player:SetAttribute("Zone", "outside")
	player:SetAttribute("BagCount", 0)
	player:SetAttribute("BagValue", 0)
	player:SetAttribute("Cash", 0)
	player:SetAttribute("Gems", 0)
	player:SetAttribute("DashCooldown", getDashCooldown(player))
	player:SetAttribute("FreeChestRemain", 0)
	player:SetAttribute("BaseInSlot", 0)
	player:SetAttribute("RaidShieldRemain", 0)
	player:SetAttribute("VaultBroken", false)
	pushBag(player)
	pushUpgradeAttributes(player)
	DZ.pushWeaponAttributes(player)
	DZ.pushWanted(player)
	pushMissions(player)
	pushRank(player)
	for _, key in ipairs(GAMEPASS_ORDER) do
		player:SetAttribute("Pass_" .. key, false)
	end

	-- 🏰 [2차] 빈 기지 슬롯 자동 배정 (맵이 아직 안 세워졌으면 서버 시작 직후에 다시 배정)
	DZ.pushBaseAttributes(player)
	if #DZ.BaseSlots > 0 then
		DZ.assignBaseSlot(player)
	end

	player.CharacterAdded:Connect(function(character)
		DZ.onCharacterSpawned(player, character)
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
			-- 💎🔫🚨 [1차] 보석 · 무기 · 스킨 · 부스터 · 수배/현상금 불러오기
			if type(result) == "table" then
				S.Gems[player] = math.max(0, math.floor(tonumber(result.Gems) or 0))
				if type(result.Weapons) == "table" then
					for _, weaponKey in ipairs(DZ.WeaponOrder) do
						S.OwnedWeapons[player][weaponKey] = result.Weapons[weaponKey] == true
					end
				end
				local savedEquipped = result.Equipped
				if savedEquipped == "sword" or (type(savedEquipped) == "string" and DZ.Weapons[savedEquipped] and S.OwnedWeapons[player][savedEquipped]) then
					S.EquippedWeapon[player] = savedEquipped
				end
				if type(result.Skins) == "table" then
					for _, skinKey in ipairs(DZ.SkinOrder) do
						S.OwnedSkins[player][skinKey] = result.Skins[skinKey] == true
					end
				end
				if type(result.ActiveSkin) == "string" and DZ.Skins[result.ActiveSkin] and S.OwnedSkins[player][result.ActiveSkin] then
					S.ActiveSkin[player] = result.ActiveSkin
				end
				S.CoinBoostUntil[player] = os.clock() + math.max(0, tonumber(result.CoinBoostRemain) or 0)
				S.SpeedBoostUntil[player] = os.clock() + math.max(0, tonumber(result.SpeedBoostRemain) or 0)
				S.Heat[player] = math.clamp(math.floor(tonumber(result.Heat) or 0), 0, DZ.Wanted.MaxLevel)
				S.Bounty[player] = math.max(0, math.floor(tonumber(result.Bounty) or 0))
				S.Kills[player] = math.max(0, math.floor(tonumber(result.Kills) or 0))
				S.BountyKills[player] = math.max(0, math.floor(tonumber(result.BountyKills) or 0))
				if S.Heat[player] <= 0 then
					S.Bounty[player] = 0
				end
				-- 🏰 [2차] 기지 레벨 · 금고 · 방어 시설 불러오기
				if type(result.Base) == "table" then
					local savedBaseLevel = math.clamp(math.floor(tonumber(result.Base.Level) or 1), 1, DZ.BaseMaxLevel)
					S.BaseLevel[player] = savedBaseLevel
					local baseCap = DZ.BaseLevels[savedBaseLevel].VaultCap
					S.Vault[player] = math.clamp(math.floor(tonumber(result.Base.Vault) or 0), 0, baseCap)
					S.VaultYield[player] = math.max(0, math.floor(tonumber(result.Base.Yield) or 0))
					if type(result.Base.Defense) == "table" then
						if not S.BaseDefenses[player] then S.BaseDefenses[player] = DZ.defaultBaseDefenses() end
						for _, defKey in ipairs(DZ.BaseDefenseOrder) do
							local defInfo = DZ.BaseDefenses[defKey]
							S.BaseDefenses[player][defKey] = math.clamp(math.floor(tonumber(result.Base.Defense[defKey]) or 0), 0, defInfo.Max)
						end
					end
					S.BaseRaided[player] = math.max(0, math.floor(tonumber(result.Base.Raided) or 0))
					S.BasesRaidedBy[player] = math.max(0, math.floor(tonumber(result.Base.RaidedBy) or 0))
				end
				-- 🌐 [v11] 저장된 수동 언어 설정 불러오기
				if result.Language == "ko" or result.Language == "en" then
					S.LangPref[player] = result.Language
					player:SetAttribute("PrefLang", result.Language)
				end
				-- 🔨 [v11] 직접 지은 블록(CustomBlocks) 불러오기 — 다음 buildBaseOnSlot 에서 그대로 복원!
				if type(result.CustomBlocks) == "table" and DZ.sanitizeCustomBlocks then
					S.CustomBlocks[player] = DZ.sanitizeCustomBlocks(result.CustomBlocks)
				end
			end
			-- 🏰 [2차] 불러온 기지 설정을 배정된 슬롯에 다시 건축
			local loadedBaseIndex = S.BaseSlot[player] or 0
			local loadedBaseSlot = loadedBaseIndex > 0 and DZ.BaseSlots[loadedBaseIndex] or nil
			if loadedBaseSlot and loadedBaseSlot.Owner == player then
				DZ.buildBaseOnSlot(loadedBaseSlot, player)
			end
			DZ.pushBaseAttributes(player)
			pushCash(player)
			pushGems(player)
			pushBag(player)
			pushUpgradeAttributes(player)
			DZ.pushWeaponAttributes(player)
			DZ.pushWanted(player)
			pushRank(player)
			player:SetAttribute("DashCooldown", getDashCooldown(player))
			applyAllUpgradesToCharacter(player)
			refreshRankingBoard()
			refreshBountyBoard()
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

function DZ.onPlayerRemoving(player)
	savePlayerData(player, true)   -- 💾 [v11] 퇴장할 때는 쿨다운 무시하고 즉시 저장!
	DZ.SaveGate.LastAt[player] = nil
	DZ.SaveGate.Pending[player] = nil
	DZ.SaveGate.Timer[player] = nil
	DZ.releaseBaseSlot(player)   -- 🏰 [2차] 기지 철거 · 슬롯 반납
	Bags[player] = nil
	Cash[player] = nil
	S.Gems[player] = nil
	UpgradeLevels[player] = nil
	TotalEarned[player] = nil
	Missions[player] = nil
	GamepassOwned[player] = nil
	DataLoaded[player] = nil
	DataOk[player] = nil
	ZoneStates[player] = nil
	LastAttack[player] = nil
	LastBagFullWarn[player] = nil
	S.OwnedWeapons[player] = nil
	S.EquippedWeapon[player] = nil
	S.OwnedSkins[player] = nil
	S.ActiveSkin[player] = nil
	S.CoinBoostUntil[player] = nil
	S.SpeedBoostUntil[player] = nil
	S.Heat[player] = nil
	S.Bounty[player] = nil
	S.Kills[player] = nil
	S.BountyKills[player] = nil
	S.LastCrime[player] = nil
	S.LastAttacker[player] = nil
	S.LastShot[player] = nil
	S.LastThrow[player] = nil
	S.FreeChestNextAt[player] = nil
	S.BaseLevel[player] = nil
	S.Vault[player] = nil
	S.VaultYield[player] = nil
	S.BaseDefenses[player] = nil
	S.BaseRaidCooldown[player] = nil
	S.BaseRaided[player] = nil
	S.BasesRaidedBy[player] = nil
	S.VaultInterestAt[player] = nil
	S.BaseTeleportAt[player] = nil
	S.PortalCooldown[player] = nil
	S.GachaCount[player] = nil
	S.CustomBlocks[player] = nil
	S.LangPref[player] = nil
	refreshRankingBoard()
	refreshBountyBoard()
end

Players.PlayerAdded:Connect(DZ.onPlayerAdded)
Players.PlayerRemoving:Connect(DZ.onPlayerRemoving)
Players.RespawnTime = RESPAWN_TIME

-- 이미 들어와 있는 플레이어가 있으면 처리
for _, player in ipairs(Players:GetPlayers()) do
	DZ.onPlayerAdded(player)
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

-- 🏰 [2차] 기지 관리 요청 연결 (업그레이드 · 금고 예치/출금 · 방어 시설 구매)
BaseRemote.OnServerEvent:Connect(function(player, action, key)
	local ok, err = pcall(DZ.onBaseRequest, player, action, key)
	if not ok then
		warn("[위험구역] 기지 관리 처리 중 오류:", err)
	end
end)

-- 🔨 [v11] 직접 건축 요청 연결 (배치 · 철거 · R 회전 값 포함)
BuildRemote.OnServerEvent:Connect(function(player, action, blockType, x, z, level, rot)
	local ok, err = pcall(DZ.onBuildRequest, player, action, blockType, x, z, level, rot)
	if not ok then
		warn("[위험구역] 직접 건축 처리 중 오류:", err)
	end
end)

-- 🌐 [v11] 수동 한/영 전환 요청 연결 ("ko" / "en" → 서버 메시지·프롬프트도 즉시 전환 · DataStore 저장)
LangRemote.OnServerEvent:Connect(function(player, lang)
	local ok, err = pcall(DZ.onLanguageRequest, player, lang)
	if not ok then
		warn("[위험구역] 언어 전환 처리 중 오류:", err)
	end
end)

-- 🔫 [1차] 무기(발사 / 수류탄 투척) 요청 연결
WeaponRemote.OnServerEvent:Connect(function(player, action, aimVector)
	local ok, err = pcall(function()
		if action == "shoot" then
			DZ.onShootRequest(player, aimVector)
		elseif action == "throw" then
			DZ.onThrowRequest(player, aimVector)
		end
	end)
	if not ok then
		warn("[위험구역] 무기 처리 중 오류:", err)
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

-- 💎 [1차] 보석 충전(Developer Product) 결제 완료 처리 — ProcessReceipt
function DZ.processGemPurchase(receiptInfo)
	local ok, result = pcall(function()
		local player = nil
		if type(Players.GetPlayerByUserId) == "function" then
			player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
		elseif MarketplaceService and type(MarketplaceService.GetPlayerByUserId) == "function" then
			player = MarketplaceService:GetPlayerByUserId(receiptInfo.PlayerId)
		end
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local productId = tonumber(receiptInfo.ProductId)
		local boughtKey = nil
		for _, key in ipairs(DZ.GemProductOrder) do
			if productId ~= nil and productId > 0 and (GEM_PRODUCT_IDS[key] or 0) == productId then
				boughtKey = key
				break
			end
		end
		if not boughtKey then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local info = DZ.GemProducts[boughtKey]
		DZ.addGems(player, info.Amount)
		savePlayerData(player)
		notify(player, T(player, "gemProductBought", info.Amount, formatNumber(S.Gems[player] or 0)), "good")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end)
	if ok then
		return result
	end
	warn("[위험구역] 보석 충전 처리 오류:", result)
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

if MarketplaceService then
	local okReceipt = pcall(function()
		MarketplaceService.ProcessReceipt = DZ.processGemPurchase
	end)
	if not okReceipt then
		warn("[위험구역] ProcessReceipt 연결 실패 (Studio 오프라인 테스트에서는 정상일 수 있어요)")
	end
end

-- 서버가 꺼질 때도 저장
game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		savePlayerData(player, true)   -- 💾 [v11] 서버 종료 시 즉시 저장
	end
end)

-- ══════════════════════════════════════════════════════════════════════
-- ▶ 20. 월드 준비 (맵 자동 건축 · 조명 · 설정 배포 · 보스 첫 등장)
-- ══════════════════════════════════════════════════════════════════════
applyLightingAtmosphere()
DZ.ensureCustomBuildingsFolder()   -- 🛠 [v9] 도구 상자 건물 폴더 (없으면 빈 폴더 자동 생성)
prepareZones()
buildGeneratedMap()
DZ.publishShopConfig()
DZ.publishExchangeConfig()
DZ.publishBaseConfig()
refreshRankingBoard()
refreshBountyBoard()
spawnBoss()

-- 🏰 [2차] 맵이 세워진 뒤 — 아직 기지가 없는 플레이어에게 빈 기지 슬롯 배정
for _, player in ipairs(Players:GetPlayers()) do
	if (S.BaseSlot[player] or 0) == 0 then
		DZ.assignBaseSlot(player)
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- ▶ 21. 계속 돌아가는 반복 작업들
-- ══════════════════════════════════════════════════════════════════════
-- ① 구역 판정 (0.12초마다)
task.spawn(function()
	while true do
		local ok, err = pcall(DZ.updateZones)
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

-- ⑩ [1차] 수류탄 비행·폭발 (0.1초마다)
task.spawn(function()
	while true do
		local ok, err = pcall(function()
			DZ.updateGrenades(0.1)
		end)
		if not ok then warn("[위험구역] 수류탄 처리 중 오류:", err) end
		task.wait(0.1)
	end
end)

-- ⑪ [1차 수정] 광장 무료 보급 상자 (0.2초마다 쿨다운 남은 시간 표시만 — 수령은 E 프롬프트로!)
task.spawn(function()
	while true do
		local ok, err = pcall(DZ.updateFreeChest)
		if not ok then warn("[위험구역] 무료 보급 상자 처리 중 오류:", err) end
		task.wait(0.2)
	end
end)

-- ⑫ [1차] 수배 자연 감소 + 부스터 남은 시간 갱신 (1초마다)
task.spawn(function()
	while true do
		local ok, err = pcall(DZ.updateWantedDecay)
		if not ok then warn("[위험구역] 수배 감소 처리 중 오류:", err) end
		for _, player in ipairs(Players:GetPlayers()) do
			local coinRemain = math.max(0, math.ceil((S.CoinBoostUntil[player] or 0) - os.clock()))
			local speedRemain = math.max(0, math.ceil((S.SpeedBoostUntil[player] or 0) - os.clock()))
			if player:GetAttribute("CoinBoostRemain") ~= coinRemain then
				player:SetAttribute("CoinBoostRemain", coinRemain)
			end
			if player:GetAttribute("SpeedBoostRemain") ~= speedRemain then
				player:SetAttribute("SpeedBoostRemain", speedRemain)
				if speedRemain == 0 then
					local character = player.Character
					local humanoid = character and character:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health > 0 then
						humanoid.WalkSpeed = getWalkSpeed(player)
					end
				end
			end
		end
		task.wait(1)
	end
end)

-- ⑬ [2차] 개인 기지 (출입문 · 자동 포탑 · 레이저 함정 · 경비 로봇 · 금고 이자 · 보호막) — 0.1초마다
task.spawn(function()
	while true do
		local ok, err = pcall(function()
			DZ.updateBases(0.1)
		end)
		if not ok then warn("[위험구역] 기지 처리 중 오류:", err) end
		task.wait(0.1)
	end
end)

print("[위험구역] 서버 스크립트(2차 개인 기지·금고·포탑·레이저·경비 로봇) 시작 완료! Workspace 에 SafeZone / DangerZone 파트가 있는지 확인하세요.")
