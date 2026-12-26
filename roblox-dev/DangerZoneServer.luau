-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  위험구역 파밍 & 약탈전 — ① 서버 스크립트 (1차 광장·무기·보석·수배)  ║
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
local WeaponRemote = getOrCreateRemote("DZ_Weapon")   -- [1차] 클라이언트 → 서버 (총 발사 / 수류탄 투척 요청)
local FxRemote     = getOrCreateRemote("DZ_Fx")       -- [1차] 서버 → 전체 (총알 궤적 / 수류탄 폭발 이펙트)
local UiRemote     = getOrCreateRemote("DZ_Ui")       -- [1차 수정] 서버 → 클라이언트 (E 키/터치 프롬프트로 상점·거래소 열기)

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
S.GemShopBoothPart = nil -- 💎 보석 상점 카운터 Part
S.ExchangeDeskPart = nil -- 🏛️ 중앙 거래소 카운터 Part (E 키/터치 ProximityPrompt → 거래소 창)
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
local function savePlayerData(player)
	if not saveStore or not DataLoaded[player] or not DataOk[player] then
		return
	end
	local levels = UpgradeLevels[player] or defaultUpgradeLevels()
	local owned = S.OwnedWeapons[player] or {}
	local weapons = {}
	for _, key in ipairs(DZ.WeaponOrder) do
		weapons[key] = owned[key] == true
	end
	local skins = S.OwnedSkins[player] or {}
	local data = {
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

-- 조명·분위기 (Atmosphere + Bloom + 색감 보정)
local function applyLightingAtmosphere()
	local ok, Lighting = pcall(function()
		return game:GetService("Lighting")
	end)
	if not ok or not Lighting then return end
	pcall(function()
		Lighting.Ambient = Color3.fromRGB(62, 66, 84)
		Lighting.OutdoorAmbient = Color3.fromRGB(76, 82, 104)
		Lighting.Brightness = 1.35   -- [1차 수정] 눈부심 없이 차분하고 고급스럽게
		Lighting.ClockTime = 18.6
		Lighting.GlobalShadows = true
		-- 먼 산맥이 은은하게 안개에 어우러지도록 안개 시작·끝 거리 조절
		Lighting.FogStart = 70
		Lighting.FogEnd = 520
		Lighting.EnvironmentDiffuseScale = 0.25
		Lighting.EnvironmentSpecularScale = 0.4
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
		Density = 0.25, Offset = 0.2, Color = Color3.fromRGB(130, 142, 170),
		Decay = Color3.fromRGB(58, 68, 98), Glare = 0.04, Haze = 1.2,
	})
	-- [1차 수정] 블룸을 거의 꺼두듯 낮춤 — 네온이 하얗게 눈부시게 번지지 않게
	ensureEffect("BloomEffect", "DZ_Bloom", { Intensity = 0.06, Size = 12, Threshold = 2.0 })
	ensureEffect("ColorCorrectionEffect", "DZ_ColorCorrection", {
		Saturation = 0.1, Contrast = 0.05, Brightness = 0.0, TintColor = Color3.fromRGB(255, 250, 244),
	})
end

-- ══════════════════════════════════════════════════════════════════════
-- 🖐 [1차 수정] ProximityPrompt — 상점·거래소·무료 상자는 가까이 가서 E 키(모바일 터치)로 직접 열기!
--   ※ 걸어가기만 해도 자동으로 창이 뜨는 기능은 없어졌어요.
-- ══════════════════════════════════════════════════════════════════════
function DZ.addPrompt(part, kind, payload, actionKo, actionEn, objectKo, objectEn, maxDistance)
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
	prompt.HoldDuration = 0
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
		end
	end)
	return prompt
end

-- ── 🏛️ [1차] 안전구역 = 중앙 메인 거래소 광장 ──
--    6대 시설: ① 중앙 거래소(랜드마크) ② 🪙 코인·무기 상점 ③ 💎 보석 상점
--              ④ 🏆 랭킹판 2종(부자 순위 · 수배/현상금 순위) ⑤ 🎁 무료 보급 상자 ⑥ ⚔️ 위험구역 입구 네온 게이트
--    + 힐링 패드 · 가로등 · 벤치 · 나무 · 스폰 링 · 장식 상자
function DZ.buildShopBoothPlaza(base, prefix, x, z, topY, palette, worldText)
	local booth = newMapPart(base, prefix .. "Booth", Vector3.new(8, 3.4, 2.4), CFrame.new(x, topY + 1.7, z + 3.5), palette.Body, Enum.Material.SmoothPlastic)
	newMapPart(base, prefix .. "CounterTrim", Vector3.new(8.3, 0.3, 2.7), CFrame.new(x, topY + 3.55, z + 3.5), palette.Trim, Enum.Material.Neon, { canCollide = false, castShadow = false })
	newMapPart(base, prefix .. "Roof", Vector3.new(9.8, 0.5, 6.6), CFrame.new(x, topY + 6.9, z + 2.3), palette.Roof, Enum.Material.SmoothPlastic)
	newMapPart(base, prefix .. "PostL", Vector3.new(0.45, 6.9, 0.45), CFrame.new(x - 4.4, topY + 3.45, z + 4.9), palette.Post, Enum.Material.Metal)
	newMapPart(base, prefix .. "PostR", Vector3.new(0.45, 6.9, 0.45), CFrame.new(x + 4.4, topY + 3.45, z + 4.9), palette.Post, Enum.Material.Metal)
	local sign = newMapPart(base, prefix .. "Sign", Vector3.new(8.6, 1.8, 0.4), CFrame.new(x, topY + 8.3, z + 2.3), palette.SignBg, Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	sign:SetAttribute("DZ_WorldText", worldText)
	addPointLight(sign, palette.Trim, 2.2, 22)
	-- 상인 NPC (파트 조합 로봇 상인)
	newMapPart(base, prefix .. "NPC_Body", Vector3.new(2.4, 3.4, 1.4), CFrame.new(x, topY + 2.7, z), palette.NpcBody, Enum.Material.SmoothPlastic)
	newMapPart(base, prefix .. "NPC_Head", Vector3.new(1.6, 1.6, 1.6), CFrame.new(x, topY + 5.2, z), Color3.fromRGB(255, 215, 160), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball })
	local hat = newMapPart(base, prefix .. "NPC_Hat", Vector3.new(2.0, 0.5, 2.0), CFrame.new(x, topY + 6.2, z), palette.Trim, Enum.Material.Neon, { castShadow = false })
	addPointLight(hat, palette.Trim, 1.2, 12)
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
	newMapPart(base, name .. "Frame", Vector3.new(width + 1.2, height + 1.2, 0.5), CFrame.new(x, topY + 4.5, z - 0.4), accent, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	addPointLight(board, glow, 1.8, 24)
	newMapPart(base, name .. "Top", Vector3.new(width + 1.2, 0.8, 1.0), CFrame.new(x, topY + 4.5 + height * 0.5 + 0.55, z), accent, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	return board
end

function DZ.buildExchangeHall(base, cx, topY, cz)
	local hallCz = cz - 14            -- 거래소 중심 (스폰 광장 바로 뒤)
	local hallW, hallD = 26, 14
	local frontZ = hallCz + hallD * 0.5   -- 광장 쪽 앞면
	local backZ = hallCz - hallD * 0.5    -- 뒤쪽 안쪽 벽
	local columnH = 12
	local steel = Color3.fromRGB(52, 60, 78)        -- 어두운 금속 프레임
	local cyan = Color3.fromRGB(0, 175, 190)        -- 은은하고 눈 안 부신 청록 네온
	local deepMetal = Color3.fromRGB(24, 28, 38)
	local hall = Instance.new("Folder")
	hall.Name = "ExchangeHall"
	hall.Parent = base

	-- 바닥 · 계단 · 테두리
	newMapPart(hall, "ExchangeFloor", Vector3.new(hallW, 0.4, hallD), CFrame.new(cx, topY + 0.2, hallCz), Color3.fromRGB(26, 30, 38), Enum.Material.DiamondPlate)
	newMapPart(hall, "ExchangeStep", Vector3.new(14, 0.25, 2.4), CFrame.new(cx, topY + 0.125, frontZ + 1.4), Color3.fromRGB(36, 42, 54), Enum.Material.DiamondPlate)
	newMapPart(hall, "ExchangeFloorTrim", Vector3.new(hallW + 0.4, 0.16, 0.6), CFrame.new(cx, topY + 0.42, frontZ + 0.05), cyan, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(hall, "ExchangeFloorTrimCenter", Vector3.new(0.5, 0.16, hallD), CFrame.new(cx, topY + 0.42, hallCz), cyan, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })

	-- 기둥 (앞 4 · 뒤 4) + 네온 기둥
	local columnXs = { -10.5, -5.5, 5.5, 10.5 }
	for index, offsetX in ipairs(columnXs) do
		newMapPart(hall, "ExchangeColumnFront_" .. index, Vector3.new(1.5, columnH, 1.5), CFrame.new(cx + offsetX, topY + columnH * 0.5, frontZ - 0.7), steel, Enum.Material.Metal)
		newMapPart(hall, "ExchangeColumnBack_" .. index, Vector3.new(1.5, columnH, 1.5), CFrame.new(cx + offsetX, topY + columnH * 0.5, backZ + 0.7), steel, Enum.Material.Metal)
		local neon = newMapPart(hall, "ExchangeNeonFront_" .. index, Vector3.new(0.42, columnH - 0.6, 0.42), CFrame.new(cx + offsetX, topY + columnH * 0.5, frontZ + 0.15), cyan, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
		if index == 2 or index == 3 then
			addPointLight(neon, cyan, 1.8, 18)
		end
	end
	-- 옆 벽
	newMapPart(hall, "ExchangeWallLeft", Vector3.new(0.8, columnH, hallD), CFrame.new(cx - hallW * 0.5 + 0.4, topY + columnH * 0.5, hallCz), deepMetal, Enum.Material.Metal)
	newMapPart(hall, "ExchangeWallRight", Vector3.new(0.8, columnH, hallD), CFrame.new(cx + hallW * 0.5 - 0.4, topY + columnH * 0.5, hallCz), deepMetal, Enum.Material.Metal)

	-- 지붕 2단 + 앞 아치(금빛 네온) + 꼭대기 보주
	newMapPart(hall, "ExchangeRoof", Vector3.new(hallW + 2, 1.2, hallD + 2), CFrame.new(cx, topY + columnH + 0.6, hallCz), Color3.fromRGB(22, 26, 36), Enum.Material.Metal, { castShadow = false })
	newMapPart(hall, "ExchangeRoofTop", Vector3.new(hallW - 6, 1.0, hallD - 2), CFrame.new(cx, topY + columnH + 1.7, hallCz), Color3.fromRGB(30, 36, 50), Enum.Material.Metal, { castShadow = false })
	local arch = newMapPart(hall, "ExchangeArch", Vector3.new(hallW + 1.6, 1.0, 0.9), CFrame.new(cx, topY + columnH - 0.1, frontZ - 0.1), cyan, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	addPointLight(arch, cyan, 2.4, 30)
	local orb = newMapPart(hall, "ExchangeOrb", Vector3.new(2.6, 2.6, 2.6), CFrame.new(cx, topY + columnH + 3.4, hallCz), cyan, Enum.Material.Neon, { shape = Enum.PartType.Ball, canCollide = false, castShadow = false })
	addPointLight(orb, cyan, 2.6, 34)

	-- 큰 간판 🏛️ 중앙 거래소 (3D 글자는 클라이언트가 자기 언어로 채움)
	local sign = newMapPart(hall, "ExchangeSign", Vector3.new(15, 2.8, 0.5), CFrame.new(cx, topY + columnH + 1.9, frontZ - 0.1), Color3.fromRGB(10, 14, 22), Enum.Material.Metal, { canCollide = false, canQuery = false, castShadow = false })
	sign:SetAttribute("DZ_WorldText", "exchange")
	addPointLight(sign, cyan, 1.6, 26)

	-- 거래소 카운터 (ExchangeDesk = E 키/터치 ProximityPrompt 로 거래소 창을 여는 곳!)
	local desk = newMapPart(hall, "ExchangeDesk", Vector3.new(8, 1.1, 1.6), CFrame.new(cx, topY + 0.95, frontZ - 1.4), Color3.fromRGB(30, 38, 54), Enum.Material.Metal)
	desk:SetAttribute("DZ_WorldText", "exchangedesk")
	S.ExchangeDeskPart = desk
	DZ.addPrompt(S.ExchangeDeskPart, "openExchange", "", "거래소 열기", "Open Exchange", "🏛️ 중앙 거래소", "🏛️ Exchange Hall", 9)
	newMapPart(hall, "ExchangeDeskTrim", Vector3.new(8.3, 0.22, 1.9), CFrame.new(cx, topY + 1.56, frontZ - 1.4), cyan, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	-- 거래소 상인 NPC (카운터 뒤)
	newMapPart(hall, "ExchangeNPC_Body", Vector3.new(2.2, 3.2, 1.2), CFrame.new(cx, topY + 2.1, frontZ - 2.7), Color3.fromRGB(54, 68, 96), Enum.Material.Metal)
	newMapPart(hall, "ExchangeNPC_Head", Vector3.new(1.5, 1.5, 1.5), CFrame.new(cx, topY + 4.4, frontZ - 2.7), Color3.fromRGB(255, 215, 160), Enum.Material.SmoothPlastic, { shape = Enum.PartType.Ball })
	local npcHat = newMapPart(hall, "ExchangeNPC_Hat", Vector3.new(1.9, 0.45, 1.9), CFrame.new(cx, topY + 5.3, frontZ - 2.7), cyan, Enum.Material.Neon, { castShadow = false })
	addPointLight(npcHat, cyan, 1.2, 12)

	-- 거래소 안쪽 벽면 시세판 (SurfaceGui — 클라이언트가 오늘의 시세를 채움)
	local board = newMapPart(hall, "ExchangeBoard", Vector3.new(13, 5.6, 0.4), CFrame.new(cx, topY + 7.0, backZ + 0.45), Color3.fromRGB(14, 18, 30), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	board:SetAttribute("DZ_WorldText", "exchboard")
	S.ExchangeBoard = board
	local surface = Instance.new("SurfaceGui")
	surface.Name = "ExchangeBoardSurface"
	surface.Face = Enum.NormalId.Back
	surface.CanvasSize = Vector2.new(900, 400)
	surface.Parent = board
	newMapPart(hall, "ExchangeBoardFrame", Vector3.new(13.6, 6.2, 0.3), CFrame.new(cx, topY + 7.0, backZ + 0.2), cyan, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	addPointLight(board, Color3.fromRGB(255, 232, 170), 1.5, 20)
end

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

	-- 2) ⚔️ 위험구역 입구 네온 아치 게이트 (PvP · 약탈 · 보물 창고 지역으로!)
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

	-- 3) 🏛️ 중앙 거래소 (Exchange Hall) — 광장 뒤 중앙의 가장 크고 화려한 랜드마크
	DZ.buildExchangeHall(base, cx, topY, cz)

	-- 4) 🪙 코인·무기 상점 (왼쪽) / 💎 보석 상점 (오른쪽)
	local shopX, shopZ = cx - 19, cz - 8
	S.ShopBoothPart = DZ.buildShopBoothPlaza(base, "Shop", shopX, shopZ, topY, {
		Body = Color3.fromRGB(70, 60, 140), Trim = Color3.fromRGB(255, 205, 70), Roof = Color3.fromRGB(45, 38, 95),
		Post = Color3.fromRGB(210, 180, 90), SignBg = Color3.fromRGB(25, 22, 55), NpcBody = Color3.fromRGB(120, 90, 230),
	}, "shop")

	local gemShopX, gemShopZ = cx + 19, cz - 8
	S.GemShopBoothPart = DZ.buildShopBoothPlaza(base, "GemShop", gemShopX, gemShopZ, topY, {
		Body = Color3.fromRGB(24, 92, 124), Trim = Color3.fromRGB(120, 235, 255), Roof = Color3.fromRGB(16, 58, 86),
		Post = Color3.fromRGB(150, 210, 230), SignBg = Color3.fromRGB(10, 30, 46), NpcBody = Color3.fromRGB(60, 190, 220),
	}, "gemshop")

	-- [1차 수정] 가까이 가서 E 키(터치)를 눌러야 상점이 열려요 (자동으로 열리지 않음!)
	DZ.addPrompt(S.ShopBoothPart, "openShop", "upgrades", "상점 열기", "Open Shop", "🪙 코인 · 무기 상점", "🪙 Coin & Weapon Shop", 8)
	DZ.addPrompt(S.GemShopBoothPart, "openShop", "gems", "상점 열기", "Open Shop", "💎 보석 상점", "💎 Gem Shop", 8)

	-- 5) 🏆 랭킹판 2종 — 뒤쪽 펜스 벽 좌우 (왼쪽: 부자 순위 · 오른쪽: 수배/현상금 순위)
	local boardZ = cz - halfZ + 1.6
	RankingBoard = DZ.buildRankBoardPlaza(base, "RankingBoard", cx - 21, topY, boardZ, 15, 7.6, "cash")
	S.BountyBoard = DZ.buildRankBoardPlaza(base, "BountyBoard", cx + 21, topY, boardZ, 15, 7.6, "bounty")

	-- 6) 💚 힐링 패드 (올라서 있으면 체력이 서서히 회복!)
	local healX = cx - 24
	local healZ = cz + 6
	HealPad = newMapPart(base, "HealPad", Vector3.new(5, 0.2, 5), CFrame.new(healX, topY + 0.1, healZ), Color3.fromRGB(80, 255, 160), Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	HealPad:SetAttribute("DZ_WorldText", "heal")
	addPointLight(HealPad, Color3.fromRGB(80, 255, 160), 2.0, 16)
	newMapPart(base, "HealPadRim", Vector3.new(5.8, 0.12, 5.8), CFrame.new(healX, topY + 0.05, healZ), Color3.fromRGB(20, 90, 55), Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })

	-- 7) 🎁 무료 보급 상자 (3분 쿨다운 · 가까이 가서 E 키/터치(ProximityPrompt)로 직접 받기! 자동 수령 아님)
	local chestX, chestZ = cx, cz + 13
	newMapPart(base, "FreeChestPedestal", Vector3.new(4.4, 0.5, 4.4), CFrame.new(chestX, topY + 0.25, chestZ), Color3.fromRGB(60, 54, 96), Enum.Material.Slate)
	newMapPart(base, "FreeChestPedestalTrim", Vector3.new(4.9, 0.14, 4.9), CFrame.new(chestX, topY + 0.5, chestZ), Color3.fromRGB(255, 205, 70), Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	local chest = newMapPart(base, "FreeChest", Vector3.new(2.6, 2.0, 2.0), CFrame.new(chestX, topY + 1.55, chestZ), Color3.fromRGB(255, 190, 60), Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	chest:SetAttribute("DZ_WorldText", "freechest")
	S.FreeChestPart = chest
	newMapPart(base, "FreeChestLid", Vector3.new(2.8, 0.5, 2.2), CFrame.new(chestX, topY + 2.75, chestZ), Color3.fromRGB(120, 60, 20), Enum.Material.SmoothPlastic, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "FreeChestBand", Vector3.new(0.5, 2.1, 2.1), CFrame.new(chestX, topY + 1.55, chestZ), Color3.fromRGB(255, 240, 150), Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	addPointLight(chest, Color3.fromRGB(255, 205, 80), 2.6, 20)
	DZ.addPrompt(S.FreeChestPart, "freeChest", "", "무료 보상 받기", "Claim Free Reward", "🎁 무료 보급 상자", "🎁 Free Supply Chest", 8)

	-- 8) 가로등 4개 (포인트라이트)
	local lampPositions = {
		{ x = cx - 26, z = cz + 20 },
		{ x = cx + 26, z = cz + 20 },
		{ x = cx - 26, z = cz - 20 },
		{ x = cx + 26, z = cz - 20 },
	}
	for index, lamp in ipairs(lampPositions) do
		newMapPart(base, "LampPole_" .. index, Vector3.new(0.45, 8, 0.45), CFrame.new(lamp.x, topY + 4, lamp.z), Color3.fromRGB(30, 36, 52), Enum.Material.Metal)
		local head = newMapPart(base, "LampHead_" .. index, Vector3.new(1.5, 0.55, 1.5), CFrame.new(lamp.x, topY + 8.2, lamp.z), Color3.fromRGB(255, 236, 180), Enum.Material.Neon, { canCollide = false, castShadow = false })
		addPointLight(head, Color3.fromRGB(255, 232, 170), 2.4, 24)
	end

	-- 9) 벤치 2개 (게이트로 가는 길 양옆)
	local benchSeatColor = Color3.fromRGB(120, 86, 58)
	newMapPart(base, "Bench1_Seat", Vector3.new(1.8, 0.4, 5.2), CFrame.new(cx - 9, topY + 1.2, cz + 22), benchSeatColor, Enum.Material.WoodPlanks)
	newMapPart(base, "Bench1_Back", Vector3.new(0.4, 1.5, 5.2), CFrame.new(cx - 9.6, topY + 1.9, cz + 22), benchSeatColor, Enum.Material.WoodPlanks)
	newMapPart(base, "Bench2_Seat", Vector3.new(1.8, 0.4, 5.2), CFrame.new(cx + 9, topY + 1.2, cz + 22), benchSeatColor, Enum.Material.WoodPlanks)
	newMapPart(base, "Bench2_Back", Vector3.new(0.4, 1.5, 5.2), CFrame.new(cx + 9.6, topY + 1.9, cz + 22), benchSeatColor, Enum.Material.WoodPlanks)

	-- 10) 나무 2그루 (앞쪽 모서리)
	local treePositions = {
		{ x = cx - 25, z = cz + 26 },
		{ x = cx + 25, z = cz + 26 },
	}
	for index, tree in ipairs(treePositions) do
		newMapPart(base, "TreeTrunk_" .. index, Vector3.new(5, 1.1, 1.1), CFrame.new(tree.x, topY + 2.5, tree.z), Color3.fromRGB(110, 76, 48), Enum.Material.Wood, { shape = Enum.PartType.Cylinder, tiltZ = 90 })
		newMapPart(base, "TreeLeaves_" .. index, Vector3.new(4.4, 4.4, 4.4), CFrame.new(tree.x, topY + 6.4, tree.z), Color3.fromRGB(58, 150, 84), Enum.Material.Grass, { shape = Enum.PartType.Ball })
	end

	-- 10-2) [1차 수정] 광장 바닥 청록 네온 라인 — 차분한 청록(눈 안 부시게) + 넓은 광장 타일 그리드
	local lineColor = Color3.fromRGB(0, 170, 185)
	local lineY = topY + 0.05
	local lineOpts = { canCollide = false, canQuery = false, canTouch = false, castShadow = false }
	local inset = 1.6
	local innerHalfX = halfX - inset
	local innerHalfZ = halfZ - inset
	-- ① 바닥 외곽 테두리 (앞쪽 게이트 자리는 살짝 비움)
	newMapPart(base, "PlazaLine_BorderBack", Vector3.new(innerHalfX * 2, 0.08, 0.6), CFrame.new(cx, lineY, cz - innerHalfZ), lineColor, Enum.Material.Neon, lineOpts)
	newMapPart(base, "PlazaLine_BorderLeft", Vector3.new(0.6, 0.08, innerHalfZ * 2), CFrame.new(cx - innerHalfX, lineY, cz), lineColor, Enum.Material.Neon, lineOpts)
	newMapPart(base, "PlazaLine_BorderRight", Vector3.new(0.6, 0.08, innerHalfZ * 2), CFrame.new(cx + innerHalfX, lineY, cz), lineColor, Enum.Material.Neon, lineOpts)
	local frontLineLength = innerHalfX - gateHalf - 1
	newMapPart(base, "PlazaLine_BorderFrontL", Vector3.new(frontLineLength, 0.08, 0.6), CFrame.new(cx - (gateHalf + 1 + frontLineLength * 0.5), lineY, cz + innerHalfZ), lineColor, Enum.Material.Neon, lineOpts)
	newMapPart(base, "PlazaLine_BorderFrontR", Vector3.new(frontLineLength, 0.08, 0.6), CFrame.new(cx + (gateHalf + 1 + frontLineLength * 0.5), lineY, cz + innerHalfZ), lineColor, Enum.Material.Neon, lineOpts)
	-- ② 중앙으로 모이는 십자 라인 (두꺼운 주 라인)
	newMapPart(base, "PlazaLine_CrossX", Vector3.new(innerHalfX * 2, 0.08, 0.5), CFrame.new(cx, lineY, cz), lineColor, Enum.Material.Neon, lineOpts)
	newMapPart(base, "PlazaLine_CrossZ_Hall", Vector3.new(0.5, 0.08, innerHalfZ - 16), CFrame.new(cx, lineY, cz - 16 - (innerHalfZ - 16) * 0.5), lineColor, Enum.Material.Neon, lineOpts)
	newMapPart(base, "PlazaLine_CrossZ_Front", Vector3.new(0.5, 0.08, innerHalfZ - 4), CFrame.new(cx, lineY, cz + 4 + (innerHalfZ - 4) * 0.5), lineColor, Enum.Material.Neon, lineOpts)
	-- ③ 중앙에서 네 모서리로 뻗는 대각선 (X자)
	local diagOffsets = { { sx = 1, sz = 1 }, { sx = 1, sz = -1 }, { sx = -1, sz = 1 }, { sx = -1, sz = -1 } }
	for index, diag in ipairs(diagOffsets) do
		local reach = math.min(innerHalfX, innerHalfZ) - 6
		local offsetX = diag.sx * reach * 0.5
		local offsetZ = diag.sz * reach * 0.5
		local rotation = -diag.sx * diag.sz * 45
		newMapPart(base, "PlazaLine_Diag_" .. index, Vector3.new(reach * 1.4142, 0.08, 0.28), CFrame.new(cx + offsetX, lineY, cz + offsetZ), lineColor, Enum.Material.Neon, { rotation = rotation, canCollide = false, canQuery = false, canTouch = false, castShadow = false })
	end
	-- ④ 타일 그리드 라인 (15스터드 간격, 가는 선)
	local gridColor = Color3.fromRGB(0, 125, 140)
	local maxSteps = math.max(2, math.floor((innerHalfX - 8) / 15))
	for step = 1, maxSteps do
		local dist = step * 15
		if dist < innerHalfX - 2 then
			newMapPart(base, "PlazaLine_GridX_" .. step, Vector3.new(0.24, 0.07, innerHalfZ * 2), CFrame.new(cx - dist, topY + 0.045, cz), gridColor, Enum.Material.Neon, lineOpts)
			newMapPart(base, "PlazaLine_GridX2_" .. step, Vector3.new(0.24, 0.07, innerHalfZ * 2), CFrame.new(cx + dist, topY + 0.045, cz), gridColor, Enum.Material.Neon, lineOpts)
		end
		if dist < innerHalfZ - 2 then
			newMapPart(base, "PlazaLine_GridZ_" .. step, Vector3.new(innerHalfX * 2, 0.07, 0.24), CFrame.new(cx, topY + 0.045, cz - dist), gridColor, Enum.Material.Neon, lineOpts)
			newMapPart(base, "PlazaLine_GridZ2_" .. step, Vector3.new(innerHalfX * 2, 0.07, 0.24), CFrame.new(cx, topY + 0.045, cz + dist), gridColor, Enum.Material.Neon, lineOpts)
		end
	end

	-- 11) 스폰 자리 네온 링 장식 (광장 한가운데 = 스폰 위치)
	local ringColor = Color3.fromRGB(65, 175, 200)
	newMapPart(base, "SpawnRing_N", Vector3.new(7.6, 0.12, 0.5), CFrame.new(cx, topY + 0.07, cz + 3.6), ringColor, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "SpawnRing_S", Vector3.new(7.6, 0.12, 0.5), CFrame.new(cx, topY + 0.07, cz - 3.6), ringColor, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "SpawnRing_W", Vector3.new(0.5, 0.12, 7.6), CFrame.new(cx - 3.6, topY + 0.07, cz), ringColor, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })
	newMapPart(base, "SpawnRing_E", Vector3.new(0.5, 0.12, 7.6), CFrame.new(cx + 3.6, topY + 0.07, cz), ringColor, Enum.Material.Neon, { canCollide = false, canQuery = false, castShadow = false })

	-- 12) 장식 상자 더미 (보석 상점 옆)
	local crateColor = Color3.fromRGB(150, 108, 66)
	newMapPart(base, "DecorCrate_1", Vector3.new(2.4, 2.4, 2.4), CFrame.new(cx + 25, topY + 1.2, cz + 2), crateColor, Enum.Material.WoodPlanks)
	newMapPart(base, "DecorCrate_2", Vector3.new(1.8, 1.8, 1.8), CFrame.new(cx + 25, topY + 3.3, cz + 2), crateColor, Enum.Material.WoodPlanks)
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
		S.BountyBoard = nil
		S.ExchangeBoard = nil
		HealPad = nil
		SupplyPlatform = nil
		S.ShopBoothPart = nil
		S.GemShopBoothPart = nil
		S.ExchangeDeskPart = nil
		S.FreeChestPart = nil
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
		DZ.addToolPart(tool, handle, "BladeEdge", Vector3.new(0.07, bladeLength * 0.96, 0.185), CFrame.new(bladeWidth * 0.5 - 0.02, 0.72 + bladeLength * 0.5, 0), edgeColor, Enum.Material.Neon)
		DZ.addToolPart(tool, handle, "BladeEdge2", Vector3.new(0.07, bladeLength * 0.96, 0.185), CFrame.new(-(bladeWidth * 0.5 - 0.02), 0.72 + bladeLength * 0.5, 0), edgeColor, Enum.Material.Neon)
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
			DZ.addToolPart(tool, handle, "Band", Vector3.new(1.17, 0.12, 1.17), CFrame.new(0, 0, 0), def.TracerColor or def.Color, Enum.Material.Neon)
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
		DZ.addToolPart(tool, handle, "AccentLine", Vector3.new(0.44, 0.07, isRifle and 1.5 or 1.1), CFrame.new(0, 0.8, isRifle and -0.4 or -0.3), def.TracerColor or def.Color, Enum.Material.Neon)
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
					giveEquippedWeapon(player)   -- 장착한 무기(검·총기·수류탄) 지급
					notify(player, T(player, "zoneDangerEnter"), "warn")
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

	if not hitName and bossHit then
		hitName = T(player, "bossName")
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
	part.Material = Enum.Material.Neon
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
local function publishShopConfig()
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

	setupLeaderstats(player)

	-- HUD 가 바로 읽을 수 있게 기본값 세팅
	player:SetAttribute("Zone", "outside")
	player:SetAttribute("BagCount", 0)
	player:SetAttribute("BagValue", 0)
	player:SetAttribute("Cash", 0)
	player:SetAttribute("Gems", 0)
	player:SetAttribute("DashCooldown", getDashCooldown(player))
	player:SetAttribute("FreeChestRemain", 0)
	pushBag(player)
	pushUpgradeAttributes(player)
	DZ.pushWeaponAttributes(player)
	DZ.pushWanted(player)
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
			end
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

local function onPlayerRemoving(player)
	savePlayerData(player)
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
	refreshRankingBoard()
	refreshBountyBoard()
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
DZ.publishExchangeConfig()
refreshRankingBoard()
refreshBountyBoard()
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

print("[위험구역] 서버 스크립트(1차 광장·무기·보석·수배) 시작 완료! Workspace 에 SafeZone / DangerZone 파트가 있는지 확인하세요.")
