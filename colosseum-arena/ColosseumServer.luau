--[[
	⚔️ COLOSSEUM ARENA v3.3 — 콜로세움 검투사 아레나 (서버 스크립트)
	──────────────────────────────────────────────────────────────────────────
	설치: Roblox Studio → ServerScriptService 에 Script(스크립트) 1개 만들어서
	      이 코드를 통째로 붙여넣고, 이름을 "ColosseumServer" 로 하면 끝.

	■ 사용자가 직접 만든 콜로세움 맵 / 스카이박스 / SpawnLocation 은 절대 건드리지 않는다.
	  (이 스크립트는 전투 · 무기 · 패링 · 궁극기 · 결투 봇(DuelBot) · 킬/골드 저장 · HUD 신호만 담당)
	■ [v1 유지] 조작: 좌클릭 3연타 | 우클릭 강공(가드 브레이크) | F 막기/완벽 패링 | Q/Shift 대시 | X 궁극기
	■ [v1 유지] 궁극기: 황금 일섬 — 5연속 참격(9×5) + 마무리 폭발(10) = 총 55 데미지
	■ [v3.3 수정] 로비에 서 있던 연습 봇(GladiatorBot 2기) 제거 — 로비가 깔끔해진다.
	  · 🤖 1v1 봇 결투로 투기장 안에서 싸우는 결투 봇(DuelBot · GladiatorBot_Duel)은 그대로 유지.
	■ [v2 유지]
	   ① 1v1 / 2v2 / 3v3 경기 신청·자동 매칭·3초 카운트다운·팀 배정·투기장 텔레포트·전멸/시간초과 판정
	   ② 승리/패배 기록 + 연승 보상(점수·골드·3연승 서버 축하)
	   ③ 시즌 결투 랭킹 (시즌 = os.date 연월, 시즌 바뀌면 포인트 자동 리셋, TOP 10)
	      + OrderedDataStore 폴백 + 3D RankingBoard SurfaceGui 자동 렌더링 + DZ_ColosseumRanking 동기화
	   ④ 검투사 칭호 6단계 자동 해금/승급 + 머리 위 3D BillboardGui (이름·칭호·연승 배지, 한/영 실시간)
	■ [v3 추가]
	   ⑤ 로벅스 게임패스(MarketplaceService) — 👑 VIP 검투사 · 💰 골드 2배 · ⚔ 전용 황금검
	      * GAMEPASS_IDS 맨 위 표에 실제 패스 ID 숫자를 넣으면 바로 실제 로벅스 결제 창이 뜬다.
	      * 0 이면 스튜디오 테스트 모드: 💎 패스 상점에서 무료로 켜고/끌며 효과를 확인할 수 있다.
	   ⑥ 매칭 결투 중(전투 중)에는 시야를 가리는 3D 간판(랭킹 간판 SurfaceGui · 머리 위 칭호 BillboardGui ·
	      봇 이름표 · 포탈 프롬프트)을 서버에서 숨기고, 로비로 돌아오면 다시 보여준다.
	      (HUD 상단 간판 숨김 + 전투 최소 HUD 에 상대 체력·타이머를 주는 것은 클라이언트 담당)
	■ DataStore 는 전부 pcall 로 감싸 미게시(로컬) 스튜디오 플레이에서도 에러 0개
--]]

--==========================================================================
-- 1. 서비스 & 안전한 참조
--==========================================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local okServer = pcall(function()
	Players.RespawnTime = 3
end)

--==========================================================================
-- 1-B. 💎 로벅스 게임패스 ID 설정 (v3) — 여기 숫자만 바꾸면 끝!
--   · Roblox Creator Hub → 수익 창출(Monetization) → 게임 패스(Passes) → 새 패스 만들기
--     → 만들어진 패스의 "ID 숫자"를 아래 해당 칸에 붙여넣으면 즉시 실제 로벅스 결제가 됩니다.
--   · 0 = 스튜디오 테스트 모드: 💎 패스 상점에서 무료로 켜고/끌며 효과를 확인할 수 있어요.
--   · 주의: 게임이 게시(Publish)된 뒤에만 실제 결제가 동작합니다 (스튜디오 테스트에서는 ID 0 권장).
--==========================================================================
local GAMEPASS_IDS = {
	VIP = 2133725374, -- 👑 VIP 검투사 — [VIP] 황금 태그 · 황금 오라 · 매치 승리 보상 +20%
	DoubleGold = 2134012935, -- 💰 골드 2배 — 승리·연승·봇 처치 골드 2배
	GoldenSword = 2133627755, -- ⚔ 전용 황금검 — 황금 검 외형 · 황금 베기/패링 이펙트 · 공격력 +10%
}
-- PASS: v3 게임패스 공통 테이블 (상점 순서 · 패스별 효과 수치 · 플레이어별 보유/테스트 상태)
local PASS = {
	order = { "VIP", "DoubleGold", "GoldenSword" },
	config = {
		VIP = { ko = "VIP 검투사", en = "VIP Gladiator", winBonus = 0.20 },
		DoubleGold = { ko = "골드 2배", en = "Double Gold", goldMult = 2 },
		GoldenSword = { ko = "전용 황금검", en = "Golden Sword", damageMult = 1.10 },
	},
	players = {}, -- [player] = { VIP = bool, DoubleGold = bool, GoldenSword = bool }
	signageHidden = false, -- 매칭 결투 중 3D 간판 숨김 상태
}
-- MarketplaceService (게임패스 구매/보유 확인) — pcall 안전
pcall(function() PASS.mp = game:GetService("MarketplaceService") end)

--==========================================================================
-- 2. 설정값 (밸런스는 여기 숫자만 바꾸면 된다)
--==========================================================================
local CONFIG = {
	MAX_HP = 100,
	BASE_WALK_SPEED = 16,

	-- 일반 공격 (좌클릭 3연타)
	LIGHT_DAMAGE = { 14, 15, 18 },
	LIGHT_WINDUP = 0.10,      -- 선딜 (스윙 시작 → 타격 판정)
	LIGHT_RECOVER = 0.18,     -- 후딜
	LIGHT_COOLDOWN = 0.35,    -- 연타 간격
	COMBO_RESET = 1.10,       -- 이 시간 안에 다음 베기를 안 넣으면 콤보 초기화
	LIGHT_RANGE = 10.5,
	LIGHT_CONE_DOT = 0.40,    -- 전방 약 ±66° 부채꼴
	LIGHT_KNOCKBACK = 16,

	-- 강공격 (우클릭) — 느리지만 강하고, 방패 막기를 깨고 스턴!
	HEAVY_DAMAGE = 32,
	HEAVY_WINDUP = 0.45,      -- 차징/스윙 선딜
	HEAVY_RECOVER = 0.45,
	HEAVY_COOLDOWN = 1.10,
	HEAVY_RANGE = 11.5,
	HEAVY_CONE_DOT = 0.62,    -- 전방 약 ±52°
	HEAVY_KNOCKBACK = 85,
	HEAVY_GUARD_STUN = 1.0,   -- 가드 브레이크 스턴

	-- 방패 막기 / 완벽 패링 (F)
	BLOCK_REDUCTION = 0.75,   -- 막으면 일반 공격 데미지 75% 경감
	BLOCK_MOVE_SPEED = 8,     -- 방패 든 채로는 느리게 이동
	PARRY_WINDOW = 0.28,      -- F 누른 직후 0.28초 안에 공격을 받으면 완벽 패링
	PARRY_REFLECT = 0.80,     -- 공격력의 80% 반사
	PARRY_STUN = 1.30,        -- 상대 1.3초 기절

	-- 대시 (Q / LeftShift)
	DASH_SPEED = 78,
	DASH_DURATION = 0.22,
	DASH_INVINCIBLE = 0.25,   -- 0.25초 회피(무적) 프레임
	DASH_COOLDOWN = 2.0,

	-- 궁극기 (X) — 황금 일섬 / 검투사의 분노
	ULT_COST = 100,
	ULT_DAMAGE_FLURRY = 9,    -- 5회 × 9 = 45
	ULT_FLURRY_TIMES = { 0.14, 0.26, 0.38, 0.50, 0.62 },
	ULT_BURST_TIME = 0.80,    -- 마무리 폭발 시점
	ULT_DAMAGE_BURST = 10,    -- + 10 = 총 55
	ULT_RADIUS = 16,
	ULT_DURATION = 1.0,
	ULT_INVINCIBLE = 0.90,    -- 궁극기 시전 중 무적
	ULT_KNOCKBACK = 70,

	-- 궁극기 게이지 충전량
	ULT_GAIN_PER_DMG = 1.0,   -- 준 데미지 1당 1%
	ULT_GAIN_PARRY = 30,      -- 완벽 패링 성공
	ULT_GAIN_KILL = 25,       -- 처치
	ULT_GAIN_BLOCK = 5,       -- 방패로 막기
	ULT_GAIN_BLOCK_ATTACKER = 2,

	-- 처치 보상
	GOLD_MIN = 25,
	GOLD_MAX = 40,

	-- 봇 (GladiatorBot) — v3.3: 로비 연습 봇 제거(0기). 1v1 봇 결투의 결투 봇(DuelBot)만 사용.
	BOT_COUNT = 0,
	BOT_HP = 100,
	BOT_DAMAGE_LIGHT = 12,
	BOT_DAMAGE_HEAVY = 28,
	BOT_TELEGRAPH_LIGHT = 0.40, -- 빨강/주황 글로우 경고 시간 (약공)
	BOT_TELEGRAPH_HEAVY = 0.55, -- 강공 경고 (더 길고 더 진한 빨강)
	BOT_RECOVER = 0.50,
	BOT_COOLDOWN = 0.90,
	BOT_ATTACK_RANGE = 8.0,
	BOT_WALK_SPEED = 13,
	BOT_AGGRO_RANGE = 95,
	BOT_RESPAWN = 3.0,
	BOT_BLOCK_CHANCE = 0.30,      -- 공격이 끝난 뒤 가끔 방패를 올린다 (강공 가드 브레이크 연습)
	BOT_BLOCK_TIME = 1.5,
	BOT_BLOCK_INTERVAL_MIN = 5.0,

	HIT_MARGIN = 2.5,             -- 몸통 반지름 보정
	REGEN_DELAY = 5.0,
	REGEN_RATE = 7,
	STATE_INTERVAL = 0.1,

	-- ── v2: 매칭 (1v1 / 2v2 / 3v3) ──
	MATCH_COUNTDOWN = 3,          -- 인원 충족 → 3초 카운트다운
	MATCH_MAX_TIME = 120,         -- 경기 최대 120초
	MATCH_RETURN_DELAY = 3,       -- 결과 팝업 후 3초 뒤 로비 복귀

	-- ── v2: 승패 · 연승 보상 ──
	WIN_POINTS_BASE = 25,         -- 승리 시 시즌 포인트 = 25 + 연승 × 5
	WIN_POINTS_PER_STREAK = 5,
	WIN_GOLD_BASE = 50,           -- 승리 골드 = 50 + 연승 × 15
	WIN_GOLD_PER_STREAK = 15,
	LOSS_GOLD = 15,               -- 패배 위로 골드 +15
	STREAK_CELEBRATE = 3,         -- 3연승 이상이면 서버 전체 축하 토스트
	MAX_RANKING = 10,             -- 랭킹 TOP 10
	SEASON_CHECK_INTERVAL = 1.0,  -- 시즌(연월) 변경 확인 주기
}

local GOLD = Color3.fromRGB(212, 175, 55)
local BRONZE = Color3.fromRGB(176, 118, 52)
local STEEL = Color3.fromRGB(222, 228, 236)
local LEATHER = Color3.fromRGB(92, 58, 34)
local CRIMSON = Color3.fromRGB(139, 26, 26)
local SKIN = Color3.fromRGB(224, 182, 140)
local GLOW_GOLD = Color3.fromRGB(255, 215, 90)
local GLOW_ORANGE = Color3.fromRGB(255, 160, 40)
local GLOW_RED = Color3.fromRGB(255, 70, 40)

local SYSTEM_NAME = "ColosseumArenaSystem"
local BOT_PREFIX = "검투사 봇"

--==========================================================================
-- 2-B. v2: 경기 모드 · 시즌 · 검투사 칭호 정의
--==========================================================================
local MODE_ORDER = { "1v1", "2v2", "3v3" }
local MODE_TEAM_SIZE = { ["1v1"] = 1, ["2v2"] = 2, ["3v3"] = 3 }
local MAX_TEAM_SIZE = 3

-- 검투사 칭호 6단계: 승리(Wins) 또는 시즌 포인트(SeasonPoints) 중 하나를 넘기면 해금·승급
-- (시즌이 바뀌어 시즌 포인트가 0으로 초기화돼도 쌓아 둔 승리 수로 칭호는 유지된다)
local TITLES = {
	{ minWins = 0,   minPoints = 0,    ko = "초보 검투사",     en = "Novice Gladiator" },
	{ minWins = 3,   minPoints = 75,   ko = "투기장의 도전자", en = "Arena Challenger" },
	{ minWins = 10,  minPoints = 250,  ko = "피의 검투사",     en = "Blood Gladiator" },
	{ minWins = 25,  minPoints = 600,  ko = "백전노장",         en = "Iron Veteran" },
	{ minWins = 50,  minPoints = 1200, ko = "콜로세움의 패왕", en = "Colosseum Overlord" },
	{ minWins = 100, minPoints = 2500, ko = "전설의 챔피언",   en = "Legendary Champion" },
}

local function titleFor(wins, seasonPoints)
	local w = tonumber(wins) or 0
	local p = tonumber(seasonPoints) or 0
	local tier = 1
	for i, t in ipairs(TITLES) do
		if w >= t.minWins or p >= t.minPoints then
			tier = i
		end
	end
	return tier
end

-- 현재 시즌 = os.date("!*t") 연월 (예: "2026-12") — 시즌이 바뀌면 시즌 포인트 자동 리셋
local function currentSeasonId()
	local ok, d = pcall(function() return os.date("!*t") end)
	if ok and type(d) == "table" and d.year and d.month then
		return string.format("%04d-%02d", d.year, d.month)
	end
	return "S1"
end
local seasonId = currentSeasonId()

local function seasonName(langCode)
	if langCode == "en" then return "Season " .. seasonId end
	return "시즌 " .. seasonId
end

local function now()
	return os.clock()
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function flatUnit(v, fallback)
	local f = flat(v)
	if f.Magnitude > 0.001 then
		return f.Unit
	end
	return fallback or Vector3.new(0, 0, -1)
end

--==========================================================================
-- 3. RemoteEvent 만들기 (ReplicatedStorage.ColosseumRemotes)
--==========================================================================
local remotesFolder = ReplicatedStorage:FindFirstChild("ColosseumRemotes")
if remotesFolder then
	remotesFolder:Destroy()
end
remotesFolder = Instance.new("Folder")
remotesFolder.Name = "ColosseumRemotes"
remotesFolder.Parent = ReplicatedStorage

local function makeRemote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotesFolder
	return r
end
local ActionRemote = makeRemote("Action") -- 클라이언트 → 서버 (조작 입력 + v2 대기열/언어/랭킹 요청)
local StateRemote = makeRemote("State")   -- 서버 → 클라이언트 (내 HUD 상태 스냅샷)
local FxRemote = makeRemote("Fx")         -- 서버 → 클라이언트 (이펙트/팝업/카메라 쉐이크/매칭 알림)
local RankingRemote = makeRemote("DZ_ColosseumRanking") -- 서버 → 클라이언트 (시즌 결투 랭킹 TOP 10)

local function broadcast(payload)
	FxRemote:FireAllClients(payload)
end
local function sendTo(c, payload)
	if c and c.kind == "player" and c.player then
		FxRemote:FireClient(c.player, payload)
	end
end

--==========================================================================
-- 4. 우리 전용 폴더 & 경기장 바닥/스폰 위치 자동 감지 (사용자 맵은 절대 수정 X)
--==========================================================================
local systemFolder = workspace:FindFirstChild(SYSTEM_NAME)
if systemFolder then
	local old = {}
	for _, ch in ipairs(systemFolder:GetChildren()) do
		old[#old + 1] = ch
	end
	for _, ch in ipairs(old) do
		pcall(function() ch:Destroy() end)
	end
else
	systemFolder = Instance.new("Folder")
	systemFolder.Name = SYSTEM_NAME
	systemFolder.Parent = workspace
end

local botsFolder = Instance.new("Folder")
botsFolder.Name = "Bots"
botsFolder.Parent = systemFolder

local function isInsideSystem(inst)
	local p = inst
	while p do
		if p == systemFolder then return true end
		p = p.Parent
	end
	return false
end

local ARENA_KEYWORDS = { "colosseum", "coliseum", "arena", "amphithe", "콜로세움", "경기장", "원형", "검투", "글라디" }

local function isArenaName(name)
	local lower = string.lower(tostring(name))
	for _, kw in ipairs(ARENA_KEYWORDS) do
		if string.find(lower, kw, 1, true) then
			return true
		end
	end
	return false
end

local function rayFloor(x, z, startY)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { systemFolder }
	local origin = Vector3.new(x, startY, z)
	local res = workspace:Raycast(origin, Vector3.new(0, -800, 0), params)
	if res then
		return res.Position.Y
	end
	return nil
end

local function findArenaCenter()
	local bestCenter, bestScore = nil, 0
	local anyCenter, anyScore = nil, 0
	local ok, all = pcall(function() return workspace:GetDescendants() end)
	if not ok or not all then return nil end
	for _, d in ipairs(all) do
		if not isInsideSystem(d) and d:IsA("Model") then
			local ok2, c, s = pcall(function() return d:GetBoundingBox() end)
			if ok2 and c and s then
				local diag = math.max(s.X, s.Z)
				local isChar = d:FindFirstChild("Humanoid") ~= nil
				if not isChar and diag >= 8 and diag <= 1500 then
					if isArenaName(d.Name) then
						if diag > bestScore then
							bestScore = diag
							bestCenter = c.Position
						end
					elseif diag >= 24 and diag <= 800 and diag > anyScore then
						-- 이름이 뭐든('Model' 등) 큰 원형 경기장 모델일 수 있으니 차선책으로 기억
						anyScore = diag
						anyCenter = c.Position
					end
				end
			end
		elseif not isInsideSystem(d) and d:IsA("BasePart") and isArenaName(d.Name) then
			local diag = math.max(d.Size.X, d.Size.Z)
			if diag >= 8 and diag <= 1500 and diag > bestScore then
				bestScore = diag
				bestCenter = d.Position
			end
		end
	end
	if bestCenter then return bestCenter end
	return anyCenter
end

local arenaCenter = Vector3.new(0, 0, 0)
local arenaSpawnRootPos = Vector3.new(0, 3.5, 0)
local createdArenaSpawn = false
local botSpawns = {}

local function setupArena()
	-- 사용자가 직접 둔 SpawnLocation 이 있으면 그대로 존중
	local userSpawn = nil
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("SpawnLocation") and not isInsideSystem(d) then
			userSpawn = d
			break
		end
	end

	local center = findArenaCenter()
	local baseX, baseZ = 0, 0
	local topY = 400
	if center then
		baseX, baseZ = center.X, center.Z
		topY = center.Y + 300
	elseif userSpawn then
		baseX, baseZ = userSpawn.Position.X, userSpawn.Position.Z
		topY = userSpawn.Position.Y + 200
	end

	-- 바닥 높이 탐색: 중심 + 주변 링 샘플
	local centerY = rayFloor(baseX, baseZ, topY)
	local ys = {}
	local function probe(x, z)
		local y = rayFloor(x, z, topY)
		if y then ys[#ys + 1] = y end
	end
	probe(baseX, baseZ)
	for _, r in ipairs({ 5, 9 }) do
		for i = 0, 7 do
			local a = (i / 8) * math.pi * 2
			probe(baseX + math.cos(a) * r, baseZ + math.sin(a) * r)
		end
	end
	if #ys == 0 then
		centerY = rayFloor(baseX, baseZ, baseZ + 600) -- 최후의 수단 (아주 높은 곳에서)
		if centerY then ys[1] = centerY end
	end

	local floorY = 0
	if centerY then
		local near = {}
		for _, y in ipairs(ys) do
			if math.abs(y - centerY) <= 4 then near[#near + 1] = y end
		end
		table.sort(near)
		floorY = near[math.ceil(#near / 2)] or centerY
	elseif #ys > 0 then
		table.sort(ys)
		floorY = ys[math.ceil(#ys / 2)]
	end

	arenaCenter = Vector3.new(baseX, floorY, baseZ)

	if userSpawn then
		createdArenaSpawn = false
		arenaSpawnRootPos = userSpawn.Position + Vector3.new(0, 3.2, 0)
	else
		-- 사용자 맵에 SpawnLocation 이 없을 때만: 우리 폴더 안에 투명 스폰 위치를 하나 만든다.
		-- (사용자 파트·콜로세움 모델은 절대 건드리지 않음)
		local sp = Instance.new("SpawnLocation")
		sp.Name = "ArenaSpawn"
		sp.Size = Vector3.new(6, 0.5, 6)
		sp.CFrame = CFrame.new(baseX, floorY + 0.25, baseZ)
		sp.Anchored = true
		sp.CanCollide = false
		sp.CanTouch = false
		sp.CanQuery = false
		sp.Transparency = 1
		sp.Neutral = true
		sp.Duration = 0
		sp.Enabled = true
		sp.Parent = systemFolder
		createdArenaSpawn = true
		arenaSpawnRootPos = Vector3.new(baseX, floorY + 3.5, baseZ)
	end

	-- 연습 봇 스폰 지점 2곳 (스폰 지점에서 경기장 중앙 쪽으로 10스터드, 좌우 ±6)
	local base = Vector3.new(arenaSpawnRootPos.X, floorY, arenaSpawnRootPos.Z)
	local dirToCenter = flat(arenaCenter - base)
	if dirToCenter.Magnitude < 2 then
		dirToCenter = Vector3.new(0, 0, -1)
	else
		dirToCenter = dirToCenter.Unit
	end
	local perp = Vector3.new(-dirToCenter.Z, 0, dirToCenter.X)
	botSpawns = {}
	local sideSigns = { 1, -1 }
	for i = 1, CONFIG.BOT_COUNT do
		local sign = sideSigns[((i - 1) % 2) + 1]
		local cand = base + dirToCenter * 10 + perp * (6 * sign)
		local fy = rayFloor(cand.X, cand.Z, floorY + 40)
		local pos
		if fy and math.abs(fy - floorY) <= 6 then
			pos = Vector3.new(cand.X, fy + 3.05, cand.Z)
		else
			pos = Vector3.new(base.X + 5 * sign, floorY + 3.05, base.Z + 5)
		end
		local facePos = Vector3.new(base.X, pos.Y, base.Z)
		if flat(facePos - pos).Magnitude < 0.5 then
			facePos = pos + dirToCenter
		end
		botSpawns[i] = CFrame.lookAt(pos, facePos)
	end
end

local okArena, arenaErr = pcall(setupArena)
if not okArena then
	warn("[Colosseum] 경기장 위치 감지 실패, 기본값 사용: " .. tostring(arenaErr))
	arenaCenter = Vector3.new(0, 0, 0)
	arenaSpawnRootPos = Vector3.new(0, 3.5, 0)
	botSpawns = {
		CFrame.lookAt(Vector3.new(6, 3.05, 10), Vector3.new(0, 3.05, 0)),
		CFrame.lookAt(Vector3.new(-6, 3.05, 10), Vector3.new(0, 3.05, 0)),
	}
end

--==========================================================================
-- 4-B. v2: 투기장 자동 탐색(1개든 3개든) + 팀 스폰 계산 + 로비 포탈 + 랭킹 간판
--      (모두 읽기 전용 — 사용자 맵 파트의 위치·크기·고정은 건드리지 않는다)
--==========================================================================
local ARENA_V2_KEYWORDS = { "1v1", "2v2", "3v3", "arena", "colosseum", "coluseum", "coliseum", "amphithe", "콜로세움", "경기장", "원형", "검투", "글라디" }

local function isArenaNameV2(name)
	local lower = string.lower(tostring(name))
	for _, kw in ipairs(ARENA_V2_KEYWORDS) do
		if string.find(lower, kw, 1, true) then return true end
	end
	return false
end

local function hasHumanoidDescendant(inst)
	if inst:FindFirstChildOfClass("Humanoid") then return true end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("Humanoid") then return true end
	end
	return false
end

local function boundingOf(inst)
	if inst:IsA("Model") then
		local ok, cf, size = pcall(function() return inst:GetBoundingBox() end)
		if ok and cf and size then return cf, size end
		return nil, nil
	end
	if inst:IsA("BasePart") then
		return inst.CFrame, inst.Size
	end
	return nil, nil
end

local function medianFloor(cx, cz, topY, half)
	local ys = {}
	local pts = { { 0, 0 }, { half, 0 }, { -half, 0 }, { 0, half }, { 0, -half } }
	for _, pt in ipairs(pts) do
		local y = rayFloor(cx + pt[1], cz + pt[2], topY)
		if y then ys[#ys + 1] = y end
	end
	if #ys == 0 then return nil end
	table.sort(ys)
	return ys[math.ceil(#ys / 2)]
end

-- 투기장 바운딩 박스 바닥 위 팀 A / 팀 B 스폰 지점 계산 (겹침·벽 끼임 방지)
local function buildArenaSpawns(center, size, floorY)
	local alongX = size.X >= size.Z
	local longLen = alongX and size.X or size.Z
	local shortLen = alongX and size.Z or size.X
	local dir = alongX and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)
	local perp = alongX and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0)
	local dist = math.clamp(math.min(longLen * 0.26, shortLen * 0.30), 4, 16)
	if longLen < dist * 2.2 then dist = math.max(2, longLen * 0.3) end
	local spacing = math.clamp(shortLen * 0.16, 2.4, 4.5)
	local out = { A = {}, B = {} }
	local function makeSlot(x, z)
		local fy = rayFloor(x, z, floorY + 30)
		if not fy or math.abs(fy - floorY) > 8 then fy = floorY end
		local pos = Vector3.new(x, fy + 3.5, z)
		local look = Vector3.new(center.X, pos.Y, center.Z)
		if flat(look - pos).Magnitude < 0.5 then look = pos + dir end
		return CFrame.lookAt(pos, look)
	end
	for tIdx, key in ipairs({ "A", "B" }) do
		local sign = (key == "A") and -1 or 1
		for i = 1, MAX_TEAM_SIZE do
			local off = (i - (MAX_TEAM_SIZE + 1) / 2) * spacing
			local p = Vector3.new(center.X, floorY, center.Z) + dir * (dist * sign) + perp * off
			out[key][i] = makeSlot(p.X, p.Z)
		end
	end
	return out
end

local function discoverArenas()
	local list = {}
	local ok, all = pcall(function() return workspace:GetDescendants() end)
	if not ok or not all then return list end
	local function addCandidate(inst)
		if isInsideSystem(inst) then return end
		if inst:IsA("Model") then
			if not isArenaNameV2(inst.Name) then return end
			if hasHumanoidDescendant(inst) then return end
			local cf, size = boundingOf(inst)
			if not cf or not size then return end
			local diag = math.max(size.X, size.Z)
			if diag < 8 or diag > 1500 then return end
			list[#list + 1] = { name = inst.Name, pos = cf.Position, size = size }
		elseif inst:IsA("BasePart") then
			if not isArenaNameV2(inst.Name) then return end
			local diag = math.max(inst.Size.X, inst.Size.Z)
			if diag < 8 or diag > 1500 then return end
			-- 이미 후보 모델 안에 들어있는 파트는 모델 하나로 충분하다
			local p = inst.Parent
			while p and p ~= workspace do
				if p:IsA("Model") and isArenaNameV2(p.Name) then return end
				p = p.Parent
			end
			list[#list + 1] = { name = inst.Name, pos = inst.Position, size = inst.Size }
		end
	end
	for _, d in ipairs(all) do
		pcall(addCandidate, d)
	end
	-- 큰 투기장이 1번(메인) — 크기 내림차순, 같으면 이름 오름차순
	table.sort(list, function(a, b)
		local da = math.max(a.size.X, a.size.Z)
		local db = math.max(b.size.X, b.size.Z)
		if math.abs(da - db) > 0.01 then return da > db end
		return tostring(a.name) < tostring(b.name)
	end)
	-- 같은 자리의 중복 후보(바닥 파트 + 모델)는 하나만 남긴다
	local filtered = {}
	for _, c in ipairs(list) do
		local dup = false
		for _, f in ipairs(filtered) do
			if flat(c.pos - f.pos).Magnitude < 3 then dup = true break end
		end
		if not dup then filtered[#filtered + 1] = c end
	end
	local out = {}
	for _, c in ipairs(filtered) do
		local topY = c.pos.Y + c.size.Y / 2 + 60
		local half = math.min(c.size.X, c.size.Z) * 0.3
		local floorY = medianFloor(c.pos.X, c.pos.Z, topY, half)
		if not floorY then floorY = c.pos.Y - c.size.Y / 2 end
		local center = Vector3.new(c.pos.X, floorY, c.pos.Z)
		out[#out + 1] = {
			name = tostring(c.name),
			center = center,
			floorY = floorY,
			size = c.size,
			spawns = buildArenaSpawns(center, c.size, floorY),
		}
	end
	return out
end

local arenas = {}
do
	local ok, res = pcall(discoverArenas)
	if ok and type(res) == "table" then arenas = res end
	if #arenas == 0 then
		-- 못 찾으면 안전한 오프셋 좌표 폴백 (v1 이 찾은 경기장 중심 기준)
		local fallbackSize = Vector3.new(40, 10, 40)
		arenas = { {
			name = "Fallback",
			center = arenaCenter,
			floorY = arenaCenter.Y,
			size = fallbackSize,
			spawns = buildArenaSpawns(arenaCenter, fallbackSize, arenaCenter.Y),
		} }
	end
end

-- ── 로비 포탈 자동 감지: Workspace["Teleportation Portals"] 자식 3개 또는 Portal_1v1 / 1대1 / 1v1 이름 ──
local PORTAL_MODE_KEYS = {
	["1v1"] = { "1v1", "1대1", "1x1" },
	["2v2"] = { "2v2", "2대2", "2x2" },
	["3v3"] = { "3v3", "3대3", "3x3" },
}
local portalList = {}
local portalToggleQueue = nil -- v2 블록에서 연결

local function modeFromPortalName(name)
	local lower = string.lower(tostring(name))
	for _, mode in ipairs(MODE_ORDER) do
		for _, kw in ipairs(PORTAL_MODE_KEYS[mode]) do
			if string.find(lower, kw, 1, true) then return mode end
		end
	end
	return nil
end

local function portalPartOf(inst)
	if inst:IsA("BasePart") then return inst end
	if inst:IsA("Model") then
		if inst.PrimaryPart then return inst.PrimaryPart end
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("BasePart") then return d end
		end
	end
	return nil
end

local function portalPromptText(mode, langCode)
	if langCode == "en" then return "Join " .. tostring(mode) .. " Match" end
	return tostring(mode) .. " 경기 신청"
end

local function discoverPortals()
	local found = {}
	local usedInst, usedPart = {}, {}
	local function addPortal(inst, mode)
		if not inst or not mode then return end
		if usedInst[inst] then return end
		local part = portalPartOf(inst)
		if not part or usedPart[part] then return end
		usedInst[inst] = true
		usedPart[part] = true
		found[#found + 1] = { inst = inst, part = part, mode = mode }
	end
	-- ① Workspace["Teleportation Portals"] 안의 자식 3개를 이름/순서대로
	for _, n in ipairs({ "Teleportation Portals", "TeleportationPortals", "Teleportation_Portals", "텔레포트 포탈", "텔레포트 포털" }) do
		local tp = workspace:FindFirstChild(n)
		if tp then
			local idx = 0
			for _, ch in ipairs(tp:GetChildren()) do
				if ch:IsA("Model") or ch:IsA("BasePart") then
					idx = idx + 1
					local mode = modeFromPortalName(ch.Name)
					if not mode and idx <= #MODE_ORDER then mode = MODE_ORDER[idx] end
					addPortal(ch, mode)
				end
			end
			break
		end
	end
	-- ② 이름에 1v1/2v2/3v3(한글 포함) + portal/포탈 이 들어간 모델·파트
	local ok, all = pcall(function() return workspace:GetDescendants() end)
	if ok and all then
		for _, d in ipairs(all) do
			if not isInsideSystem(d) and not usedInst[d] and (d:IsA("Model") or d:IsA("BasePart")) then
				local lower = string.lower(tostring(d.Name))
				if string.find(lower, "portal", 1, true) or string.find(lower, "포탈", 1, true) or string.find(lower, "포털", 1, true) then
					local mode = modeFromPortalName(d.Name)
					if mode then addPortal(d, mode) end
				end
			end
		end
	end
	return found
end

local function setupPortals()
	local ok, found = pcall(discoverPortals)
	if not ok or type(found) ~= "table" then return end
	portalList = found
	for _, e in ipairs(portalList) do
		pcall(function()
			local old = e.part:FindFirstChild("ColosseumQueuePrompt")
			if old then old:Destroy() end
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "ColosseumQueuePrompt"
			prompt.ActionText = portalPromptText(e.mode, "ko")
			prompt.ObjectText = "콜로세움 아레나"
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 14
			prompt.RequiresLineOfSight = false
			prompt.Enabled = true
			prompt.Parent = e.part
			e.prompt = prompt
			prompt.Triggered:Connect(function(plr)
				if portalToggleQueue then
					local ok2, err = pcall(portalToggleQueue, plr, e.mode)
					if not ok2 then warn("[Colosseum] 포탈 처리 오류: " .. tostring(err)) end
				end
			end)
		end)
	end
end
pcall(setupPortals)

-- ── 3D RankingBoard 간판 찾기 (RankingBoard / RankBoard / Leaderboard 이름 포함 모델·파트) ──
local RANK_BOARD_KEYS = { "rankingboard", "rankboard", "leaderboard", "랭킹보드", "랭킹판", "순위판" }
local function findRankingBoard()
	local ok, all = pcall(function() return workspace:GetDescendants() end)
	if not ok or not all then return nil end
	local best, bestArea = nil, 0
	for _, d in ipairs(all) do
		if not isInsideSystem(d) and (d:IsA("BasePart") or d:IsA("Model")) then
			local lower = string.lower(tostring(d.Name))
			local match = false
			for _, kw in ipairs(RANK_BOARD_KEYS) do
				if string.find(lower, kw, 1, true) then match = true break end
			end
			if match then
				local part = nil
				if d:IsA("BasePart") then
					part = d
				else
					local bestP, bestPA = nil, 0
					for _, c in ipairs(d:GetDescendants()) do
						if c:IsA("BasePart") then
							local s = c.Size
							local a = math.max(s.X * s.Y, s.Z * s.Y, s.X * s.Z)
							if a > bestPA then bestPA = a; bestP = c end
						end
					end
					part = bestP
				end
				if part then
					local s = part.Size
					local area = math.max(s.X * s.Y, s.Z * s.Y)
					if area > bestArea then bestArea = area; best = part end
				end
			end
		end
	end
	return best
end
local rankingBoardPart = findRankingBoard()

local function boardFaceOf(part)
	local s = part.Size
	if s.X * s.Y >= s.Z * s.Y then
		return Enum.NormalId.Front
	end
	return Enum.NormalId.Left
end

--==========================================================================
-- 5. 무기(글라디우스 검 + 로마 방패) 부착 — R6 / R15 모두 호환
--==========================================================================
local function gearPart(name, size, cframe, color, material, parent, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	p.Material = material
	if transparency then p.Transparency = transparency end
	p.Parent = parent
	return p
end

local function weldTo(part, target)
	local w = Instance.new("WeldConstraint")
	w.Name = "GearWeld_" .. part.Name
	w.Part0 = target
	w.Part1 = part
	w.Parent = part
	return w
end

local function findLimb(character, rigType)
	local right, left
	if rigType == "R15" then
		right = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Lower Arm") or character:FindFirstChild("RightUpperArm")
		left = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Lower Arm") or character:FindFirstChild("LeftUpperArm")
	else
		right = character:FindFirstChild("Right Arm") or character:FindFirstChild("RightHand")
		left = character:FindFirstChild("Left Arm") or character:FindFirstChild("LeftHand")
	end
	return right, left
end

local function attachGear(character, humanoid, golden)
	if not character then return nil end
	local existing = character:FindFirstChild("GladiatorGear")
	if existing then existing:Destroy() end
	if not character:FindFirstChild("RightHand") and not character:FindFirstChild("Right Arm") then
		return nil
	end
	local rigType = "R6"
	if (humanoid and humanoid.RigType == Enum.HumanoidRigType.R15) or character:FindFirstChild("UpperTorso") or character:FindFirstChild("RightHand") then
		rigType = "R15"
	end
	local rightHand, leftHand = findLimb(character, rigType)
	if not rightHand or not leftHand then
		return nil
	end

	local gear = Instance.new("Model")
	gear.Name = "GladiatorGear"
	gear:SetAttribute("GoldenSword", golden == true)
	local handY = (rigType == "R15") and -0.05 or -0.75

	-- ── 글라디우스 검 (오른손) ── 검날 방향 = -Z
	--   v3: ⚔ 전용 황금검 패스 보유 시 검날·칼끝·가드 전체를 황금빛으로 (외형 전용)
	local isGolden = golden == true
	local bladeColor = isGolden and GLOW_GOLD or STEEL
	local bladeMaterial = isGolden and Enum.Material.Foil or Enum.Material.Metal
	local bladeTipColor = isGolden and Color3.fromRGB(255, 196, 60) or STEEL
	local gripColor = isGolden and Color3.fromRGB(120, 72, 24) or LEATHER
	local S = rightHand.CFrame * CFrame.new(0, handY, -0.12)
	local swordParts = {}
	local grip = gearPart("Grip", Vector3.new(0.17, 0.17, 0.8), S * CFrame.new(0, 0, 0.12), gripColor, Enum.Material.Leather, gear)
	local pommel = gearPart("Pommel", Vector3.new(0.3, 0.3, 0.24), S * CFrame.new(0, 0, 0.62), GOLD, Enum.Material.Foil, gear)
	local guard = gearPart("Guard", Vector3.new(0.74, 0.24, 0.16), S * CFrame.new(0, 0, -0.3), GOLD, Enum.Material.Foil, gear)
	local blade = gearPart("Blade", Vector3.new(0.2, 0.09, 2.3), S * CFrame.new(0, 0, -1.52), bladeColor, bladeMaterial, gear)
	local tip = gearPart("BladeTip", Vector3.new(0.14, 0.07, 0.42), S * CFrame.new(0, 0, -2.86), bladeTipColor, bladeMaterial, gear)
	local rune = gearPart("GoldenFuller", Vector3.new(0.065, 0.11, 1.9), S * CFrame.new(0, 0, -1.5), isGolden and Color3.fromRGB(255, 244, 190) or GLOW_GOLD, Enum.Material.Neon, gear, 0.3)
	swordParts = { grip, pommel, guard, blade, tip, rune }
	if isGolden then
		-- 황금검 전용: 검날을 감싸는 반짝이는 황금빛 오라 한 줄
		local bladeAura = gearPart("GoldenBladeAura", Vector3.new(0.34, 0.2, 2.55), S * CFrame.new(0, 0, -1.56), GLOW_GOLD, Enum.Material.Neon, gear, 0.72)
		bladeAura.CastShadow = false
		swordParts[#swordParts + 1] = bladeAura
	end
	for _, sp in ipairs(swordParts) do
		weldTo(sp, rightHand)
	end

	-- ── 로마 방패 (왼손) ── 큰 사각 스쿠툼 + 금테 + 중앙 보스
	local SH = leftHand.CFrame * CFrame.new(0, handY, -0.32) * CFrame.Angles(-0.85, 0, 0)
	local board = gearPart("ShieldBoard", Vector3.new(1.8, 2.4, 0.16), SH, CRIMSON, Enum.Material.Plastic, gear)
	local rimT = gearPart("ShieldRimTop", Vector3.new(2.0, 0.16, 0.22), SH * CFrame.new(0, 1.2, 0), GOLD, Enum.Material.Foil, gear)
	local rimB = gearPart("ShieldRimBottom", Vector3.new(2.0, 0.16, 0.22), SH * CFrame.new(0, -1.2, 0), GOLD, Enum.Material.Foil, gear)
	local rimL = gearPart("ShieldRimLeft", Vector3.new(0.16, 2.42, 0.22), SH * CFrame.new(-0.92, 0, 0), GOLD, Enum.Material.Foil, gear)
	local rimR = gearPart("ShieldRimRight", Vector3.new(0.16, 2.42, 0.22), SH * CFrame.new(0.92, 0, 0), GOLD, Enum.Material.Foil, gear)
	local stripeH = gearPart("ShieldStripeH", Vector3.new(1.8, 0.12, 0.05), SH * CFrame.new(0, 0, -0.1), GOLD, Enum.Material.Foil, gear, 0.15)
	local stripeV = gearPart("ShieldStripeV", Vector3.new(0.12, 2.4, 0.05), SH * CFrame.new(0, 0, -0.1), GOLD, Enum.Material.Foil, gear, 0.15)
	local boss = gearPart("ShieldBoss", Vector3.new(0.22, 0.56, 0.56), SH * CFrame.new(0, 0, -0.12) * CFrame.Angles(0, math.rad(90), 0), GOLD, Enum.Material.Foil, gear)
	boss.Shape = Enum.PartType.Cylinder
	local shieldParts = { board, rimT, rimB, rimL, rimR, stripeH, stripeV, boss }
	for _, sp in ipairs(shieldParts) do
		weldTo(sp, leftHand)
	end

	gear.Parent = character
	return gear
end

--==========================================================================
-- 6. 전투 상태(Combatant) 저장소
--==========================================================================
local allList = {}
local playerCombatants = {}
local botCombatants = {}

-- v2: 매칭·시즌 상태 (아래 v2 섹션에서 채워진다)
local queues = { ["1v1"] = {}, ["2v2"] = {}, ["3v3"] = {} }
local playerQueueMode = {}       -- [player] = 대기 중인 모드
local playerLang = {}            -- [player] = "ko" | "en"
local matchPhase = "idle"         -- "idle" | "countdown" | "fighting" | "result"
local matchMode = nil
local matchTeams = { A = {}, B = {} }
local matchReserved = {}
local matchCountdownEndsAt = 0
local matchStartAt = 0
local matchEndsAt = 0
local matchResultEndsAt = 0
local matchArenaIndex = 0
local matchEliminated = {}
local matchDuelBot = nil
local matchBotDuelPending = false
local matchResultInfo = nil
local onMatchDeath = nil -- v2 블록에서 연결

local function addToAll(c)
	allList[#allList + 1] = c
end
local function removeFromAll(c)
	for i, o in ipairs(allList) do
		if o == c then
			table.remove(allList, i)
			break
		end
	end
end

local function isReserved(c)
	for _, o in ipairs(matchReserved) do
		if o == c then return true end
	end
	return false
end

-- 대기열/카운트다운 중인 플레이어는 연습 봇이 공격하지 않는다 (로비에서 안전하게 대기)
local function isQueuedOrReserved(o)
	if o.kind ~= "player" or not o.player then return false end
	if playerQueueMode[o.player] ~= nil then return true end
	return isReserved(o)
end

local function getEnemies(c)
	local out = {}
	local fighting = (matchPhase == "fighting")
	for _, o in ipairs(allList) do
		if o ~= c and o.alive and o.character and o.root and o.hp > 0 and not o.spectating then
			local ok = false
			if c.kind == "bot" then
				if o.kind == "player" then
					if c.duel then
						-- 결투 봇: 진행 중인 경기의 상대 팀 플레이어만
						ok = fighting and o.inMatch == true and o.team ~= c.team
					else
						-- 연습 봇: 로비에 있는 플레이어 중 경기/대기열에 없는 사람만
						ok = (not o.inMatch) and (not isQueuedOrReserved(o))
					end
				end
			else
				if c.inMatch and fighting then
					-- 매칭 경기 중: 상대 팀만 — 같은 팀끼리는 팀킬 불가
					if o.kind == "player" and o.inMatch and o.team ~= c.team then ok = true end
					if o.kind == "bot" and o.duel and o.team ~= c.team then ok = true end
				elseif not c.inMatch then
					-- 로비: v1 그대로 자유 난투 (봇 + 경기 중이 아닌 플레이어)
					if o.kind == "bot" then
						ok = not o.duel
					else
						ok = not (o.inMatch and fighting)
					end
				end
			end
			if ok then out[#out + 1] = o end
		end
	end
	return out
end

local function queueCount(mode)
	local q = queues[mode]
	return q and #q or 0
end

local function queueCountsPayload()
	return { ["1v1"] = queueCount("1v1"), ["2v2"] = queueCount("2v2"), ["3v3"] = queueCount("3v3") }
end

local function refreshSpeed(c)
	if not c.humanoid then return end
	local t = now()
	local speed
	if not c.alive then
		speed = 0
	elseif t < c.stunnedUntil then
		speed = 0
	elseif c.ultActive then
		speed = 0
	elseif c.blocking then
		speed = CONFIG.BLOCK_MOVE_SPEED
	elseif c.kind == "bot" then
		speed = CONFIG.BOT_WALK_SPEED
	else
		speed = CONFIG.BASE_WALK_SPEED
	end
	c.humanoid.WalkSpeed = speed
end

--==========================================================================
-- 6-B. v3: 로벅스 게임패스 상태 (플레이어별 보유/테스트 여부)
--==========================================================================
PASS.idOf = function(key)
	local id = GAMEPASS_IDS[key]
	local n = tonumber(id)
	if n and n > 0 then return math.floor(n) end
	return 0
end
-- ID 가 0 이면 스튜디오 테스트 모드(상점에서 무료로 켜고 끄기 가능)
PASS.isTest = function(key)
	return PASS.idOf(key) == 0
end
PASS.has = function(c, key)
	if not c or c.kind ~= "player" or not c.player then return false end
	local owned = PASS.players[c.player]
	return (owned ~= nil) and (owned[key] == true)
end
PASS.nameOf = function(key, langCode)
	local cfg = PASS.config[key]
	if not cfg then return tostring(key) end
	if langCode == "en" then return cfg.en end
	return cfg.ko
end
PASS.snapshotOwned = function(player)
	local out = { VIP = false, DoubleGold = false, GoldenSword = false }
	local owned = player and PASS.players[player]
	if owned then
		for _, key in ipairs(PASS.order) do
			out[key] = owned[key] == true
		end
	end
	return out
end
PASS.testFlags = function()
	local out = {}
	for _, key in ipairs(PASS.order) do
		out[key] = PASS.isTest(key)
	end
	return out
end

-- 매칭 결투 중 상대 팀 남은 체력 (전투 최소 HUD 용) — 내 스냅샷에 함께 보낸다
PASS.foeInfo = function(c)
	local info = { hp = 0, maxHp = 0, alive = 0, count = 0, name = "" }
	if not c.inMatch or matchPhase ~= "fighting" or not c.team then return info end
	local enemyTeam = (c.team == "A") and "B" or "A"
	local members = matchTeams[enemyTeam] or {}
	local singleName = nil
	local function addUnit(unit)
		if not unit then return end
		info.count = info.count + 1
		info.maxHp = info.maxHp + (unit.maxHp or CONFIG.MAX_HP)
		local aliveUnit = false
		if unit.kind == "player" then
			aliveUnit = (not matchEliminated[unit.player]) and unit.alive == true and (unit.hp or 0) > 0
		else
			aliveUnit = unit.alive == true and (unit.hp or 0) > 0
		end
		if aliveUnit then
			info.alive = info.alive + 1
			info.hp = info.hp + (unit.hp or 0)
			singleName = unit.displayName or unit.name
		end
	end
	for _, unit in ipairs(members) do addUnit(unit) end
	-- 봇 결투: 결투 봇은 matchTeams 에 안 들어가므로 따로 합산 (팀 B)
	if enemyTeam == "B" and matchDuelBot then addUnit(matchDuelBot) end
	if info.count == 1 and singleName then info.name = tostring(singleName) end
	return info
end

local function buildSnapshot(c)
	local t = now()
	local dashCd = c.dashCdUntil - t
	if dashCd < 0 then dashCd = 0 end
	local stunned = c.stunnedUntil - t
	if stunned < 0 then stunned = 0 end
	local invuln = c.invincibleUntil - t
	if invuln < 0 then invuln = 0 end
	local dashing = c.dashUntil - t
	if dashing < 0 then dashing = 0 end
	local cd = 0
	if matchPhase == "countdown" and isReserved(c) then
		cd = matchCountdownEndsAt - t
		if cd < 0 then cd = 0 end
	end
	local remain = 0
	if matchPhase == "fighting" and c.inMatch then
		remain = matchEndsAt - t
		if remain < 0 then remain = 0 end
	end
	local foe = PASS.foeInfo(c)
	return {
		hp = c.hp,
		maxHp = c.maxHp,
		ult = c.ult,
		ultMax = CONFIG.ULT_COST,
		kills = c.kills or 0,
		streak = c.streak or 0,
		gold = c.gold or 0,
		dashCd = dashCd,
		dashCdMax = CONFIG.DASH_COOLDOWN,
		stunned = stunned,
		blocking = c.blocking == true,
		invuln = invuln,
		dashing = dashing,
		ultActive = c.ultActive == true,
		alive = c.alive == true,
		comboStage = c.comboStage or 0,
		-- v2
		wins = c.wins or 0,
		losses = c.losses or 0,
		winStreak = c.winStreak or 0,
		bestWinStreak = c.bestWinStreak or 0,
		seasonPoints = c.seasonPoints or 0,
		seasonId = seasonId,
		seasonPlayed = c.seasonPlayed == true,
		titleTier = titleFor(c.wins or 0, c.seasonPoints or 0),
		inMatch = c.inMatch == true,
		team = c.team or "",
		queueMode = (c.player and playerQueueMode[c.player]) or "",
		queueCounts = queueCountsPayload(),
		queueNeeds = { ["1v1"] = MODE_TEAM_SIZE["1v1"] * 2, ["2v2"] = MODE_TEAM_SIZE["2v2"] * 2, ["3v3"] = MODE_TEAM_SIZE["3v3"] * 2 },
		reservedMode = (isReserved(c) and matchMode) or "",
		matchPhase = matchPhase,
		matchMode = matchMode or "",
		matchCountdown = cd,
		matchRemain = remain,
		lang = (c.player and playerLang[c.player]) or "ko",
		-- v3: 게임패스 보유/테스트 여부 + 전투 최소 HUD 용 상대 체력
		passes = PASS.snapshotOwned(c.player),
		passTest = PASS.testFlags(),
		foeHp = foe.hp,
		foeMaxHp = foe.maxHp,
		foeAlive = foe.alive,
		foeCount = foe.count,
		foeName = foe.name,
	}
end

local function fireState(c)
	if c and c.kind == "player" and c.player then
		StateRemote:FireClient(c.player, buildSnapshot(c))
	end
end

local function addUlt(c, amount, force)
	if c.ultActive and not force then return end
	c.ult = math.clamp(c.ult + amount, 0, CONFIG.ULT_COST)
end

--==========================================================================
-- 7. DataStore (전부 pcall — 미게시 스튜디오에서도 에러 0개)
--==========================================================================
local profileStore = nil
local orderedStore = nil
local metaStore = nil
do
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore("ColosseumArena_v1")
	end)
	if ok and store then profileStore = store end
	local ok2, ostore = pcall(function()
		return DataStoreService:GetOrderedDataStore("ColosseumArenaSeasonRanking_v1")
	end)
	if ok2 and ostore then orderedStore = ostore end
	local ok3, mstore = pcall(function()
		return DataStoreService:GetDataStore("ColosseumArenaRankingMeta_v1")
	end)
	if ok3 and mstore then metaStore = mstore end
end

local saveDebounce = {}
local lastSaveError = nil

local function loadProfile(player)
	local data = nil
	if profileStore then
		local ok, res = pcall(function()
			return profileStore:GetAsync("save_" .. tostring(player.UserId))
		end)
		if ok and type(res) == "table" then data = res end
		if not data then
			-- v1 저장 키(p_<userId>) 호환
			local ok2, res2 = pcall(function()
				return profileStore:GetAsync("p_" .. tostring(player.UserId))
			end)
			if ok2 and type(res2) == "table" then data = res2 end
		end
	end
	data = data or {}
	local prof = {
		kills = tonumber(data.kills) or 0,
		gold = tonumber(data.gold) or 0,
		bestStreak = tonumber(data.bestStreak) or 0,
		wins = tonumber(data.Wins or data.wins) or 0,
		losses = tonumber(data.Losses or data.losses) or 0,
		winStreak = tonumber(data.WinStreak or data.winStreak) or 0,
		bestWinStreak = tonumber(data.BestStreak) or tonumber(data.bestWinStreak) or 0,
		seasonPoints = tonumber(data.SeasonPoints) or 0,
		seasonId = (data.SeasonId ~= nil) and tostring(data.SeasonId) or "",
	}
	-- 시즌(연월)이 바뀌었으면 시즌 포인트 자동 리셋
	if prof.seasonId ~= seasonId then
		prof.seasonPoints = 0
		prof.seasonId = seasonId
	end
	if prof.winStreak > prof.bestWinStreak then prof.bestWinStreak = prof.winStreak end
	return prof
end

local function saveProfile(player)
	local c = playerCombatants[player]
	if not c or not profileStore then return end
	local payload = {
		kills = c.kills or 0,
		gold = c.gold or 0,
		bestStreak = c.bestStreak or 0,
		Wins = c.wins or 0,
		Losses = c.losses or 0,
		WinStreak = c.winStreak or 0,
		BestStreak = c.bestWinStreak or 0,
		SeasonPoints = c.seasonPoints or 0,
		SeasonId = seasonId,
	}
	local ok, err = pcall(function()
		profileStore:SetAsync("save_" .. tostring(player.UserId), payload)
	end)
	if not ok then
		lastSaveError = tostring(err)
	end
	-- v1 호환 키(p_<userId>)도 함께 기록
	pcall(function()
		profileStore:SetAsync("p_" .. tostring(player.UserId), { kills = payload.kills, gold = payload.gold, bestStreak = payload.bestStreak })
	end)
	-- 시즌 랭킹 저장: OrderedDataStore(점수) + 이름·전적 메타
	if orderedStore then
		pcall(function()
			orderedStore:SetAsync(seasonId .. "_" .. tostring(player.UserId), math.floor(c.seasonPoints or 0))
		end)
	end
	if metaStore then
		pcall(function()
			metaStore:SetAsync("meta_" .. seasonId .. "_" .. tostring(player.UserId), {
				name = c.displayName or c.name or player.Name,
				titleTier = titleFor(c.wins or 0, c.seasonPoints or 0),
				wins = c.wins or 0,
				losses = c.losses or 0,
				winStreak = c.winStreak or 0,
				points = c.seasonPoints or 0,
				vip = PASS.has(c, "VIP"),
			})
		end)
	end
end

local function scheduleSave(player)
	if not player or saveDebounce[player] then return end
	saveDebounce[player] = true
	task.delay(6, function()
		saveDebounce[player] = nil
		saveProfile(player)
	end)
end

--==========================================================================
-- 8. 데미지 / 스턴 / 넉백 / 사망 처리
--==========================================================================
local handleDeath -- forward
local applyStun
local refreshBotTag

local function applyKnockback(c, dir, power, upPower)
	local d = flatUnit(dir, Vector3.new(0, 0, -1))
	local vel = d * power + Vector3.new(0, upPower or 0, 0)
	if c.kind == "bot" then
		if c.root then
			c.root.AssemblyLinearVelocity = vel
		end
	else
		sendTo(c, { type = "knockback", velocity = vel })
	end
end

local function applyDamage(target, amount, meta)
	local t = now()
	if not target.alive then return 0, "dead" end
	if t < target.invincibleUntil then return 0, "dodged" end
	if not amount or amount <= 0 then return 0, "none" end
	target.hp = math.max(0, target.hp - amount)
	target.lastDamagedAt = t
	if meta and meta.source and meta.source ~= target then
		target.lastAttacker = meta.source
		target.lastAttackAt = t
	end
	if target.kind == "player" then
		sendTo(target, { type = "hurt", amount = amount })
	end
	if target.kind == "bot" and target.hpFill then
		target.hpFill.Size = UDim2.new(math.clamp(target.hp / target.maxHp, 0, 1), 0, 1, 0)
	end
	if target.hp <= 0 then
		handleDeath(target, meta and meta.source)
		return amount, "killed"
	end
	if target.humanoid then
		target.humanoid.Health = target.hp
	end
	fireState(target)
	return amount, "hit"
end

applyStun = function(c, duration, reason)
	local t = now()
	c.stunnedUntil = t + duration
	c.blocking = false
	c.parryUntil = 0
	c.attack = nil
	c.comboStage = 0
	c.dashUntil = 0
	refreshSpeed(c)
	if c.kind == "bot" then
		if c.humanoid and c.root then
			c.humanoid:MoveTo(c.root.Position)
		end
		if c.ai then c.ai.walking = false end
		if c.glow then c.glow.Transparency = 1 end
		refreshBotTag(c)
	end
	broadcast({ type = "stun", caster = c.character, duration = duration, reason = reason })
	fireState(c)
end

handleDeath = function(victim, killer)
	if victim.deathHandled then return end
	victim.deathHandled = true
	local t = now()
	victim.alive = false
	victim.hp = 0
	victim.attack = nil
	victim.blocking = false
	victim.parryUntil = 0
	victim.dashUntil = 0
	victim.stunnedUntil = 0
	victim.ultActive = false
	if victim.humanoid then
		victim.humanoid.Health = 0
	end
	refreshSpeed(victim)
	if victim.kind == "bot" and victim.hpFill then
		victim.hpFill.Size = UDim2.new(0, 0, 1, 0)
	end

	if killer and killer ~= victim and killer.kind == "player" and killer.player then
		local gold = math.random(CONFIG.GOLD_MIN, CONFIG.GOLD_MAX)
		-- v3: 💰 골드 2배 패스 — 처치(봇 포함) 골드 보상 2배
		if PASS.has(killer, "DoubleGold") then
			gold = gold * (PASS.config.DoubleGold.goldMult or 2)
		end
		killer.kills = (killer.kills or 0) + 1
		killer.streak = (killer.streak or 0) + 1
		if killer.streak > (killer.bestStreak or 0) then
			killer.bestStreak = killer.streak
		end
		killer.gold = (killer.gold or 0) + gold
		addUlt(killer, CONFIG.ULT_GAIN_KILL, true)
		sendTo(killer, {
			type = "popup",
			key = "kill",
			value = gold,
			victimName = victim.displayName or victim.name,
		})
		broadcast({ type = "kill", killer = killer.character, victim = victim.character, name = victim.displayName or victim.name })
		fireState(killer)
		scheduleSave(killer.player)
	end

	if victim.kind == "player" then
		victim.streak = 0
		sendTo(victim, { type = "popup", key = "death" })
		broadcast({ type = "death", victim = victim.character, name = victim.displayName or victim.name })
		fireState(victim)
		scheduleSave(victim.player)
	else
		victim.pendingRespawnAt = t + CONFIG.BOT_RESPAWN
		if victim.ai then victim.ai.walking = false end
		if victim.glow then victim.glow.Transparency = 1 end
		if victim.statusLabel then victim.statusLabel.Visible = false end
		broadcast({ type = "botDeath", caster = victim.character, index = victim.index })
	end

	-- v2: 매칭 경기 중 탈락/결투 봇 처치 통지
	if onMatchDeath then
		local okHook, hookErr = pcall(onMatchDeath, victim, killer)
		if not okHook then warn("[Colosseum] 경기 사망 처리 오류: " .. tostring(hookErr)) end
	end
end

local function onHumanoidDied(c)
	if c.deathHandled then return end
	local t = now()
	local killer = nil
	if c.lastAttacker and c.lastAttacker ~= c and (t - (c.lastAttackAt or 0)) <= 6 then
		killer = c.lastAttacker
	end
	handleDeath(c, killer)
end

--==========================================================================
-- 9. 공격 판정 (패링 · 가드 브레이크 · 방패 막기 · 일반 피격)
--==========================================================================
local function applyHit(attacker, target, hit)
	local t = now()
	-- v2: 같은 팀 팀킬 방지 (이중 안전장치)
	if attacker.kind == "player" and target.kind == "player" and matchPhase == "fighting"
		and attacker.inMatch and target.inMatch and attacker.team == target.team then
		return "team"
	end
	local dir = flatUnit(hit.dir or (target.root.Position - attacker.root.Position), Vector3.new(0, 0, -1))
	local pos = target.root.Position + Vector3.new(0, 1.5, 0)

	-- ① 대시 회피(무적) 프레임
	if t < target.invincibleUntil then
		broadcast({ type = "dodge", caster = target.character, pos = pos })
		sendTo(target, { type = "popup", key = "dodged" })
		if attacker.kind == "player" then
			sendTo(attacker, { type = "popup", key = "dodged_foe" })
		end
		return "dodged"
	end

	if target.blocking and t >= target.stunnedUntil then
		-- ② 완벽 패링! (F 누른 직후 0.28초 이내)
		if t <= target.parryUntil then
			target.parryUntil = 0
			addUlt(target, CONFIG.ULT_GAIN_PARRY)
			local reflect = hit.damage * CONFIG.PARRY_REFLECT
			applyDamage(attacker, reflect, { source = target, isReflect = true })
			applyStun(attacker, CONFIG.PARRY_STUN, "parry")
			sendTo(target, { type = "popup", key = "parry", reflect = reflect })
			if attacker.kind == "player" then
				sendTo(attacker, { type = "popup", key = "parried", reflect = reflect })
			end
			if attacker.root then
				broadcast({ type = "hit", pos = attacker.root.Position + Vector3.new(0, 1.5, 0), heavy = false, reflect = true, amount = reflect, caster = attacker.character })
			end
			broadcast({ type = "parry", pos = pos, attacker = attacker.character, target = target.character })
			broadcast({ type = "shake", pos = pos, power = 0.6, duration = 0.22 })
			fireState(target)
			fireState(attacker)
			return "parried"
		end

		-- ③ 강공격은 방패를 깨고 스턴! (가드 브레이크)
		if hit.kind == "heavy" then
			target.blocking = false
			target.parryUntil = 0
			applyDamage(target, hit.damage, { source = attacker })
			if target.alive then
				applyStun(target, CONFIG.HEAVY_GUARD_STUN, "guardbreak")
				applyKnockback(target, dir, CONFIG.HEAVY_KNOCKBACK, CONFIG.HEAVY_KNOCKBACK * 0.2)
			end
			if attacker.kind == "player" then
				addUlt(attacker, hit.damage * CONFIG.ULT_GAIN_PER_DMG)
				sendTo(attacker, { type = "popup", key = "guardbreak" })
			end
			sendTo(target, { type = "popup", key = "guardbreak_self" })
			broadcast({ type = "guardbreak", pos = pos, caster = target.character })
			broadcast({ type = "hit", pos = pos, heavy = true, amount = hit.damage, caster = target.character })
			fireState(target)
			fireState(attacker)
			return "guardbreak"
		end

		-- ④ 일반 방패 막기: 일반 공격 데미지 75% 경감
		local dmg = hit.damage * (1 - CONFIG.BLOCK_REDUCTION)
		addUlt(target, CONFIG.ULT_GAIN_BLOCK)
		applyDamage(target, dmg, { source = attacker })
		if target.alive then
			applyKnockback(target, dir, CONFIG.LIGHT_KNOCKBACK, 0)
		end
		if attacker.kind == "player" then
			addUlt(attacker, CONFIG.ULT_GAIN_BLOCK_ATTACKER)
		end
		sendTo(target, { type = "popup", key = "blocked" })
		broadcast({ type = "block", pos = pos, caster = target.character })
		fireState(target)
		fireState(attacker)
		return "blocked"
	end

	-- ⑤ 그냥 맞았을 때
	local dealt, res = applyDamage(target, hit.damage, { source = attacker })
	if target.alive then
		if hit.kind == "heavy" then
			applyKnockback(target, dir, CONFIG.HEAVY_KNOCKBACK, CONFIG.HEAVY_KNOCKBACK * 0.2)
		else
			applyKnockback(target, dir, CONFIG.LIGHT_KNOCKBACK, 4)
		end
	end
	if attacker.kind == "player" and attacker.alive then
		addUlt(attacker, dealt * CONFIG.ULT_GAIN_PER_DMG)
		sendTo(attacker, { type = "hitConfirm", heavy = hit.kind == "heavy" })
	end
	if target.alive then
		sendTo(target, { type = "hitSelf", heavy = hit.kind == "heavy" })
	end
	broadcast({ type = "hit", pos = pos, heavy = hit.kind == "heavy", amount = hit.damage, caster = target.character })
	fireState(target)
	fireState(attacker)
	if res == "killed" then return "killed" end
	return "hit"
end

local function resolveAttackHit(c, kind, stage)
	local t = now()
	if not c.alive or not c.root or not c.character then return end
	local isHeavy = (kind == "heavy")
	local damage, range, coneDot
	if c.kind == "bot" then
		damage = isHeavy and CONFIG.BOT_DAMAGE_HEAVY or CONFIG.BOT_DAMAGE_LIGHT
	else
		damage = isHeavy and CONFIG.HEAVY_DAMAGE or (CONFIG.LIGHT_DAMAGE[stage] or CONFIG.LIGHT_DAMAGE[1])
		-- v3: ⚔ 전용 황금검 패스 — 공격력 +10% (밸런스를 크게 해치지 않는 소폭 보너스)
		if PASS.has(c, "GoldenSword") then
			damage = damage * (PASS.config.GoldenSword.damageMult or 1.10)
		end
	end
	range = isHeavy and CONFIG.HEAVY_RANGE or CONFIG.LIGHT_RANGE
	coneDot = isHeavy and CONFIG.HEAVY_CONE_DOT or CONFIG.LIGHT_CONE_DOT

	local origin = c.root.Position
	local facing = flatUnit(c.root.CFrame.LookVector, Vector3.new(0, 0, -1))
	local hitCount = 0
	for _, target in ipairs(getEnemies(c)) do
		if target.alive and target.root then
			local delta = flat(target.root.Position - origin)
			local dist = delta.Magnitude
			if dist <= range + CONFIG.HIT_MARGIN then
				local ok = dist <= 3.2
				if not ok then
					local d = dist > 0.01 and delta.Unit or facing
					ok = facing:Dot(d) >= coneDot
				end
				if ok then
					local dir = dist > 0.01 and delta.Unit or facing
					applyHit(c, target, { kind = kind, stage = stage, damage = damage, dir = dir })
					hitCount = hitCount + 1
				end
			end
		end
	end
	broadcast({ type = "slash", caster = c.character, kind = kind, stage = stage, hit = hitCount > 0 })
end

--==========================================================================
-- 10. 행동 시작 (일반 베기 / 강공 / 막기 / 대시 / 궁극기)
--==========================================================================
local function canAct(c, t)
	if not c.alive or not c.character or not c.root or not c.humanoid then return false end
	if t < c.stunnedUntil then return false end
	if c.ultActive then return false end
	return true
end

local function startAttack(c, kind)
	local t = now()
	if not canAct(c, t) then return false end
	if c.attack and t < c.attack.endAt then return false end
	if t < c.dashUntil then return false end
	if kind == "light" then
		if t < c.nextLightAt then return false end
		if t > c.comboExpireAt then c.comboStage = 0 end
		c.comboStage = (c.comboStage % #CONFIG.LIGHT_DAMAGE) + 1
		c.attack = {
			kind = "light",
			stage = c.comboStage,
			startedAt = t,
			resolveAt = t + CONFIG.LIGHT_WINDUP,
			endAt = t + CONFIG.LIGHT_WINDUP + CONFIG.LIGHT_RECOVER,
			resolved = false,
		}
		c.nextLightAt = t + CONFIG.LIGHT_COOLDOWN
		c.comboExpireAt = t + CONFIG.COMBO_RESET
	elseif kind == "heavy" then
		if t < c.nextHeavyAt then return false end
		c.attack = {
			kind = "heavy",
			stage = 1,
			startedAt = t,
			resolveAt = t + CONFIG.HEAVY_WINDUP,
			endAt = t + CONFIG.HEAVY_WINDUP + CONFIG.HEAVY_RECOVER,
			resolved = false,
		}
		c.nextHeavyAt = t + CONFIG.HEAVY_COOLDOWN
		c.comboStage = 0
		c.comboExpireAt = 0
	else
		return false
	end
	c.blocking = false
	c.parryUntil = 0
	refreshSpeed(c)
	broadcast({ type = "swing", caster = c.character, kind = kind, stage = c.attack.stage })
	fireState(c)
	return true
end

local function setBlocking(c, on)
	local t = now()
	if not c.alive or not c.character then return end
	if on then
		if t < c.stunnedUntil or c.ultActive then return end
		if c.attack and t < c.attack.endAt then return end
		if t < c.dashUntil then return end
		if c.blocking then return end -- 계속 누르고 있어도 패링 판정은 다시 안 열린다 (떼었다 다시 눌러야 함)
		c.blocking = true
		c.parryUntil = (c.kind == "bot") and 0 or (t + CONFIG.PARRY_WINDOW)
		refreshSpeed(c)
		if c.kind == "bot" then refreshBotTag(c) end
		broadcast({ type = "blockUp", caster = c.character })
		fireState(c)
	else
		if c.blocking then
			c.blocking = false
			c.parryUntil = 0
			refreshSpeed(c)
			if c.kind == "bot" then refreshBotTag(c) end
			fireState(c)
		end
	end
end

local function tryDash(c, dir)
	local t = now()
	if not c.alive or not c.character or not c.root or not c.humanoid then return false, "dead" end
	if t < c.stunnedUntil then return false, "stunned" end
	if c.ultActive then return false, "busy" end
	if t < c.dashUntil then return false, "dashing" end
	if t < c.dashCdUntil then return false, "cooldown" end

	local d = nil
	if typeof(dir) == "Vector3" and dir.X == dir.X and dir.Z == dir.Z then
		d = flat(dir)
	end
	if not d or d.Magnitude < 0.05 then
		d = flat(c.root.CFrame.LookVector)
	end
	if d.Magnitude < 0.05 then
		d = Vector3.new(0, 0, -1)
	end
	d = d.Unit

	-- 대시는 공격/막기를 끊는다
	c.attack = nil
	c.blocking = false
	c.parryUntil = 0
	c.comboStage = 0
	c.dashDir = d
	c.dashUntil = t + CONFIG.DASH_DURATION
	c.dashCdUntil = t + CONFIG.DASH_COOLDOWN
	if t + CONFIG.DASH_INVINCIBLE > c.invincibleUntil then
		c.invincibleUntil = t + CONFIG.DASH_INVINCIBLE
	end
	refreshSpeed(c)
	broadcast({ type = "dash", caster = c.character, dir = d })
	if c.kind == "bot" then
		c.root.AssemblyLinearVelocity = d * CONFIG.DASH_SPEED + Vector3.new(0, 0, 0)
		if c.ai then c.ai.walking = false end
	else
		sendTo(c, { type = "dashGrant", dir = d, duration = CONFIG.DASH_DURATION, speed = CONFIG.DASH_SPEED })
	end
	fireState(c)
	return true
end

local function tryUlt(c)
	local t = now()
	if not canAct(c, t) then
		if c.kind == "player" then
			sendTo(c, { type = "popup", key = "cant_act" })
		end
		return false
	end
	if t < c.dashUntil then return false end
	if c.ult < CONFIG.ULT_COST then
		if c.kind == "player" then
			sendTo(c, { type = "popup", key = "ult_not_ready" })
		end
		return false
	end
	c.ult = 0
	c.attack = nil
	c.blocking = false
	c.parryUntil = 0
	c.comboStage = 0
	c.ultActive = true
	c.ultStart = t
	c.ultEnd = t + CONFIG.ULT_DURATION
	c.ultHitIndex = 0
	c.ultBurstDone = false
	if t + CONFIG.ULT_INVINCIBLE > c.invincibleUntil then
		c.invincibleUntil = t + CONFIG.ULT_INVINCIBLE
	end
	refreshSpeed(c)
	if c.kind == "bot" and c.humanoid and c.root then
		c.humanoid:MoveTo(c.root.Position)
		if c.ai then c.ai.walking = false end
	end
	broadcast({ type = "ult", caster = c.character })
	broadcast({ type = "shake", pos = c.root.Position, power = 0.85, duration = 0.5 })
	sendTo(c, { type = "popup", key = "ult_cast" })
	fireState(c)
	return true
end

local function applyUltDamage(caster, target, amount)
	local t = now()
	if not target.alive or not target.root then return end
	-- v3: ⚔ 전용 황금검 패스 — 궁극기 데미지에도 +10% 적용
	if caster.kind == "player" and PASS.has(caster, "GoldenSword") then
		amount = amount * (PASS.config.GoldenSword.damageMult or 1.10)
	end
	if t < target.invincibleUntil then
		broadcast({ type = "dodge", caster = target.character, pos = target.root.Position + Vector3.new(0, 1.5, 0) })
		return
	end
	local pos = target.root.Position + Vector3.new(0, 1.5, 0)
	applyDamage(target, amount, { source = caster, isUlt = true })
	broadcast({ type = "hit", pos = pos, heavy = true, ult = true, amount = amount, caster = target.character })
end

local function processUlt(c, t)
	if not c.ultActive then return end
	if not c.alive or not c.root then
		c.ultActive = false
		return
	end
	local origin = c.root.Position
	-- 5연속 참격
	while c.ultHitIndex < #CONFIG.ULT_FLURRY_TIMES and t >= c.ultStart + CONFIG.ULT_FLURRY_TIMES[c.ultHitIndex + 1] do
		c.ultHitIndex = c.ultHitIndex + 1
		broadcast({ type = "ultSlash", caster = c.character, index = c.ultHitIndex })
		for _, target in ipairs(getEnemies(c)) do
			if target.alive and target.root then
				local d = flat(target.root.Position - origin).Magnitude
				if d <= CONFIG.ULT_RADIUS then
					applyUltDamage(c, target, CONFIG.ULT_DAMAGE_FLURRY)
				end
			end
		end
	end
	-- 마무리 폭발
	if not c.ultBurstDone and t >= c.ultStart + CONFIG.ULT_BURST_TIME then
		c.ultBurstDone = true
		broadcast({ type = "ultBurst", caster = c.character })
		broadcast({ type = "shake", pos = origin, power = 1.0, duration = 0.35 })
		for _, target in ipairs(getEnemies(c)) do
			if target.alive and target.root then
				local delta = flat(target.root.Position - origin)
				if delta.Magnitude <= CONFIG.ULT_RADIUS then
					applyUltDamage(c, target, CONFIG.ULT_DAMAGE_BURST)
					if target.alive then
						applyKnockback(target, flatUnit(delta, Vector3.new(0, 0, -1)), CONFIG.ULT_KNOCKBACK, CONFIG.ULT_KNOCKBACK * 0.25)
					end
				end
			end
		end
	end
	if t >= c.ultEnd then
		c.ultActive = false
		c.ultBurstDone = false
		refreshSpeed(c)
		fireState(c)
	end
end

--==========================================================================
-- 11. 연습용 검투사 봇 (GladiatorBot) — 모델 제작 / AI / 리스폰
--==========================================================================
local function poseMotor(entry, rx, ry, rz)
	if not entry then return end
	local motor, base = entry.motor, entry.base
	if rx == 0 and ry == 0 and rz == 0 then
		motor.C0 = base
	else
		local p = base.Position
		motor.C0 = CFrame.new(p) * CFrame.Angles(rx, ry, rz) * CFrame.new(-p) * base
	end
end

local function findBotMotor(model, wanted)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Motor6D") then
			local n = string.lower(d.Name)
			n = string.gsub(n, "%s", "")
			if n == wanted then
				return { motor = d, base = d.C0 }
			end
		end
	end
	return nil
end

local function botPart(model, name, size, cframe, color, material, canCollide)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Anchored = false
	p.CanCollide = canCollide == true
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = (name ~= "HumanoidRootPart")
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = model
	return p
end

local function botJoint(name, part0, part1, c0, parent)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = part0
	m.Part1 = part1
	m.C0 = c0
	m.C1 = CFrame.new(0, 0, 0)
	m.Parent = parent
	return m
end

local function buildBotTag(head, index)
	local bb = Instance.new("BillboardGui")
	bb.Name = "BotTag"
	bb.Size = UDim2.new(0, 180, 0, 58)
	bb.StudsOffset = Vector3.new(0, 2.7, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	bb.Enabled = not PASS.signageHidden -- v3: 매칭 결투 중에는 봇 이름표 숨김
	bb.Parent = head

	local status = Instance.new("TextLabel")
	status.Name = "Status"
	status.Size = UDim2.new(1, 0, 0, 20)
	status.Position = UDim2.new(0, 0, 0, 0)
	status.BackgroundTransparency = 1
	status.Font = Enum.Font.Garamond
	status.TextSize = 18
	status.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	status.TextStrokeTransparency = 0.2
	status.TextColor3 = GLOW_ORANGE
	status.Text = ""
	status.Visible = false
	status.Parent = bb

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Name = "NameLabel"
	nameLbl.Size = UDim2.new(1, 0, 0, 22)
	nameLbl.Position = UDim2.new(0, 0, 0, 20)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.Garamond
	nameLbl.TextSize = 17
	nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	nameLbl.TextStrokeTransparency = 0.25
	nameLbl.TextColor3 = GOLD
	nameLbl.Text = "⚔ " .. BOT_PREFIX .. " " .. tostring(index)
	nameLbl.Parent = bb

	local back = Instance.new("Frame")
	back.Name = "HpBack"
	back.Size = UDim2.new(1, 0, 0, 10)
	back.Position = UDim2.new(0, 0, 0, 44)
	back.BackgroundColor3 = Color3.fromRGB(40, 18, 14)
	back.BackgroundTransparency = 0.15
	back.BorderSizePixel = 0
	back.Parent = bb
	local backCorner = Instance.new("UICorner")
	backCorner.CornerRadius = UDim.new(0, 3)
	backCorner.Parent = back

	local fill = Instance.new("Frame")
	fill.Name = "HpFill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(214, 60, 48)
	fill.BorderSizePixel = 0
	fill.Parent = back
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 3)
	fillCorner.Parent = fill

	return bb, status, fill
end

local function buildBotModel(bot, index, spawnCF)
	local model = Instance.new("Model")
	model.Name = "GladiatorBot_" .. tostring(index)
	local cf = spawnCF or CFrame.new(0, 3.05, 0)
	local rootCF = cf

	local root = botPart(model, "HumanoidRootPart", Vector3.new(2, 2, 1), rootCF, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, false)
	root.Transparency = 1
	local torso = botPart(model, "Torso", Vector3.new(2, 2, 1), rootCF, LEATHER, Enum.Material.Leather, true)
	local head = botPart(model, "Head", Vector3.new(1.5, 1.5, 1.5), rootCF * CFrame.new(0, 1.75, 0), SKIN, Enum.Material.SmoothPlastic, false)
	local rArm = botPart(model, "Right Arm", Vector3.new(1, 2, 1), rootCF * CFrame.new(1.5, 0, 0), SKIN, Enum.Material.SmoothPlastic, false)
	local lArm = botPart(model, "Left Arm", Vector3.new(1, 2, 1), rootCF * CFrame.new(-1.5, 0, 0), SKIN, Enum.Material.SmoothPlastic, false)
	local rLeg = botPart(model, "Right Leg", Vector3.new(1, 2, 1), rootCF * CFrame.new(0.5, -2, 0), Color3.fromRGB(70, 45, 30), Enum.Material.Leather, false)
	local lLeg = botPart(model, "Left Leg", Vector3.new(1, 2, 1), rootCF * CFrame.new(-0.5, -2, 0), Color3.fromRGB(70, 45, 30), Enum.Material.Leather, false)

	botJoint("RootJoint", root, torso, CFrame.new(0, 0, 0), root)
	botJoint("Neck", torso, head, CFrame.new(0, 1.75, 0), torso)
	botJoint("Right Shoulder", torso, rArm, CFrame.new(1.5, 0, 0), torso)
	botJoint("Left Shoulder", torso, lArm, CFrame.new(-1.5, 0, 0), torso)
	botJoint("Right Hip", torso, rLeg, CFrame.new(0.5, -2, 0), torso)
	botJoint("Left Hip", torso, lLeg, CFrame.new(-0.5, -2, 0), torso)

	-- ── 로마 검투사 장식 (헬멧 · 크레스트 · 견갑 · 벨트 · 스커트)
	local function cosmetic(name, size, relCF, parentPart, color, material)
		local p = botPart(model, name, size, parentPart.CFrame * relCF, color or BRONZE, material or Enum.Material.Metal, false)
		weldTo(p, parentPart)
		return p
	end
	cosmetic("Helmet", Vector3.new(1.68, 0.78, 1.68), CFrame.new(0, 0.42, 0), head, BRONZE, Enum.Material.Metal)
	cosmetic("FaceGuard", Vector3.new(1.1, 0.42, 0.22), CFrame.new(0, -0.12, -0.74), head, BRONZE, Enum.Material.Metal)
	cosmetic("EyeSlit", Vector3.new(0.72, 0.1, 0.06), CFrame.new(0, 0.08, -0.86), head, Color3.fromRGB(20, 16, 12), Enum.Material.SmoothPlastic)
	cosmetic("Crest", Vector3.new(0.24, 0.5, 1.7), CFrame.new(0, 0.98, 0.04), head, CRIMSON, Enum.Material.SmoothPlastic)
	cosmetic("PauldronLeft", Vector3.new(1.3, 0.5, 1.3), CFrame.new(0, 0.8, 0), lArm, BRONZE, Enum.Material.Metal)
	cosmetic("PauldronRight", Vector3.new(1.15, 0.42, 1.15), CFrame.new(0, 0.82, 0), rArm, BRONZE, Enum.Material.Metal)
	cosmetic("ChestPlate", Vector3.new(1.3, 1.2, 0.1), CFrame.new(0, 0.15, -0.56), torso, GOLD, Enum.Material.Foil)
	cosmetic("Belt", Vector3.new(2.08, 0.3, 1.08), CFrame.new(0, -0.85, 0), torso, GOLD, Enum.Material.Foil)
	cosmetic("Skirt", Vector3.new(2.08, 0.85, 1.08), CFrame.new(0, -1.42, 0), torso, CRIMSON, Enum.Material.Plastic)

	-- ── 경고 글로우 (공격 예비 동작: 주황/빨강 네온)
	local glow = botPart(model, "TelegraphGlow", Vector3.new(6.5, 6.5, 6.5), rootCF, GLOW_ORANGE, Enum.Material.Neon, false)
	glow.Shape = Enum.PartType.Ball
	glow.Transparency = 1
	glow.CastShadow = false
	weldTo(glow, torso)

	-- ── Humanoid
	local hum = Instance.new("Humanoid")
	hum.Name = "Humanoid"
	hum.RigType = Enum.HumanoidRigType.R6
	hum.MaxHealth = CONFIG.BOT_HP
	hum.Health = CONFIG.BOT_HP
	hum.WalkSpeed = CONFIG.BOT_WALK_SPEED
	hum.JumpPower = 0
	hum.UseJumpPower = true
	hum.AutoRotate = true
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.NameDisplayDistance = 0
	hum.BreakJointsOnDeath = false
	hum.Parent = model

	model.PrimaryPart = root
	model.Parent = botsFolder

	-- ── 무기(검 + 방패) 부착
	attachGear(model, hum)

	-- ── 머리 위 이름/체력/상태표시
	local bb, statusLabel, hpFill = buildBotTag(head, index)

	-- ── 모터 저장 (서버 측 포즈 애니메이션용)
	bot.motors = {
		rs = findBotMotor(model, "rightshoulder"),
		ls = findBotMotor(model, "leftshoulder"),
		lh = findBotMotor(model, "lefthip"),
		rh = findBotMotor(model, "righthip"),
		nk = findBotMotor(model, "neck"),
	}

	bot.model = model
	bot.character = model
	bot.humanoid = hum
	bot.root = root
	bot.glow = glow
	bot.tagGui = bb
	bot.statusLabel = statusLabel
	bot.hpFill = hpFill
	bot.head = head
	bot.torso = torso
	return model, hum, root
end

refreshBotTag = function(bot)
	if not bot or not bot.statusLabel then return end
	local t = now()
	local lbl = bot.statusLabel
	if not bot.alive then
		lbl.Visible = false
		return
	end
	if t < bot.stunnedUntil then
		lbl.Visible = true
		lbl.Text = "💫 기절!"
		lbl.TextColor3 = Color3.fromRGB(160, 220, 255)
	elseif bot.attack and not bot.attack.resolved then
		lbl.Visible = true
		if bot.attack.kind == "heavy" then
			lbl.Text = "⚠️ 강공!!"
			lbl.TextColor3 = GLOW_RED
		else
			lbl.Text = "⚠️ 공격!"
			lbl.TextColor3 = GLOW_ORANGE
		end
	elseif bot.blocking then
		lbl.Visible = true
		lbl.Text = "🛡 방어 중"
		lbl.TextColor3 = Color3.fromRGB(140, 200, 255)
	else
		lbl.Visible = false
	end
end

local function newBotAI(t)
	return {
		nextAttackAt = t + 0.8 + math.random() * 0.8,
		attackCount = 0,
		moveAt = 0,
		walking = false,
		blockUntil = 0,
		nextBlockAt = t + 3.0 + math.random() * 3.0,
	}
end

local function showTelegraph(bot, heavy, dur)
	local t = now()
	if bot.glow then
		bot.glow.Color = heavy and GLOW_RED or GLOW_ORANGE
		bot.glow.Transparency = heavy and 0.35 or 0.5
		bot.glow.Size = heavy and Vector3.new(8.5, 8.5, 8.5) or Vector3.new(6.5, 6.5, 6.5)
		bot.glowOffAt = t + dur
	end
	if bot.statusLabel then
		bot.statusLabel.Visible = true
		bot.statusLabel.Text = heavy and "⚠️ 강공!!" or "⚠️ 공격!"
		bot.statusLabel.TextColor3 = heavy and GLOW_RED or GLOW_ORANGE
	end
	broadcast({ type = "telegraph", caster = bot.character, heavy = heavy, duration = dur })
end

local function hideTelegraph(bot)
	if bot.glow then bot.glow.Transparency = 1 end
	refreshBotTag(bot)
end

local function startBotAttack(bot, heavy, telegraph)
	local t = now()
	local kind = heavy and "heavy" or "light"
	bot.attack = {
		kind = kind,
		stage = 1,
		startedAt = t,
		resolveAt = t + telegraph,
		endAt = t + telegraph + CONFIG.BOT_RECOVER,
		resolved = false,
		bot = true,
	}
	bot.blocking = false
	bot.parryUntil = 0
	refreshSpeed(bot)
	if bot.ai then bot.ai.walking = false end
	showTelegraph(bot, heavy, telegraph)
	broadcast({ type = "swing", caster = bot.character, kind = kind, stage = 1 })
end

local function botAfterAttack(bot, t)
	refreshBotTag(bot)
	if not bot.alive or t < bot.stunnedUntil then return end
	local ai = bot.ai
	if t >= ai.nextBlockAt and math.random() < CONFIG.BOT_BLOCK_CHANCE then
		ai.blockUntil = t + CONFIG.BOT_BLOCK_TIME
		ai.nextBlockAt = t + CONFIG.BOT_BLOCK_INTERVAL_MIN + math.random() * 4.0
		if bot.root then bot.humanoid:MoveTo(bot.root.Position) end
		setBlocking(bot, true)
	end
end

local function findNearestPlayerTarget(bot)
	local bp = bot.root and bot.root.Position
	if not bp then return nil, math.huge end
	local best, bestDist = nil, math.huge
	for _, o in ipairs(allList) do
		if o.kind == "player" and o.alive and o.root and o.root.Parent ~= nil and not o.spectating then
			local eligible
			if bot.duel then
				-- 결투 봇(v2): 진행 중인 매칭 경기의 상대 팀 플레이어만 노린다
				eligible = (matchPhase == "fighting") and o.inMatch == true and o.team ~= bot.team
			else
				-- 연습 봇: 경기 중·대기열 중인 플레이어는 방해하지 않는다
				eligible = (not o.inMatch) and (not isQueuedOrReserved(o))
			end
			if eligible then
				local d = flat(o.root.Position - bp).Magnitude
				if d < bestDist then
					bestDist = d
					best = o
				end
			end
		end
	end
	return best, bestDist
end

local function botAI(bot, t)
	if not bot.alive or not bot.root or not bot.humanoid then return end
	if t < bot.stunnedUntil then return end
	local ai = bot.ai
	if bot.attack then
		if not bot.attack.resolved then return end
		return
	end
	local target, dist = findNearestPlayerTarget(bot)
	local bp = bot.root.Position
	if not target then
		if ai.walking then
			bot.humanoid:MoveTo(bp)
			ai.walking = false
		end
		return
	end
	local tp = target.root.Position
	local lookPos = Vector3.new(tp.X, bp.Y, tp.Z)
	local toLook = lookPos - bp
	if toLook.Magnitude > 0.5 then
		local curLook = bot.root.CFrame.LookVector
		local wantLook = toLook.Unit
		if flat(curLook):Dot(wantLook) < 0.97 then
			bot.model:PivotTo(CFrame.lookAt(bp, lookPos))
		end
	end

	-- 방패 들고 있던 시간이 끝나면 내린다
	if bot.blocking and t >= ai.blockUntil then
		setBlocking(bot, false)
	end

	if bot.blocking then
		-- 방어 자세 유지 (제자리)
		if ai.walking then
			bot.humanoid:MoveTo(bp)
			ai.walking = false
		end
		return
	end

	if dist <= CONFIG.BOT_ATTACK_RANGE + 0.3 then
		if ai.walking then
			bot.humanoid:MoveTo(bp)
			ai.walking = false
		end
		if t >= ai.nextAttackAt then
			local heavy = (ai.attackCount % 3 == 2) -- 1,2번째는 약공, 3번째마다 강공
			ai.attackCount = ai.attackCount + 1
			local tele = heavy and CONFIG.BOT_TELEGRAPH_HEAVY or CONFIG.BOT_TELEGRAPH_LIGHT
			startBotAttack(bot, heavy, tele)
			ai.nextAttackAt = t + tele + CONFIG.BOT_RECOVER + CONFIG.BOT_COOLDOWN + math.random() * 0.5
		end
	elseif dist <= CONFIG.BOT_AGGRO_RANGE then
		if t >= ai.moveAt then
			bot.humanoid:MoveTo(tp)
			ai.moveAt = t + 0.2
			ai.walking = true
		end
	end
end

local function animateBot(bot, t)
	if not bot.alive or not bot.motors or not bot.humanoid then return end
	local m = bot.motors
	local rsx, rsy, rsz, lsx, lsy, lsz, lhx, rhx, nk = 0, 0, 0, 0, 0, 0, 0, 0, 0
	if t < bot.stunnedUntil then
		rsx, rsz = -0.4, 0.5
		lsx, lsz = -0.4, -0.5
		nk = 0.35 + math.sin(t * 9) * 0.1
	elseif bot.attack then
		local atk = bot.attack
		local tele = atk.resolveAt - atk.startedAt
		local tp = math.clamp((t - atk.startedAt) / math.max(tele, 0.01), 0, 1)
		local since = t - atk.resolveAt
		if atk.kind == "heavy" then
			if since < 0 then
				rsx = 0.2 + tp * 2.3
				rsy = -0.6 * tp
				rsz = -0.2 * tp
				lsx = 0.5 * tp
			else
				local k = math.clamp(since / 0.4, 0, 1)
				rsx = 2.5 - k * 2.3
				rsy = -0.6 + k * 1.1
				lsx = 0.5 * (1 - k)
			end
		else
			if since < 0 then
				rsx = 0.2 + tp * 1.9
				rsy = -0.5 * tp
			else
				local k = math.clamp(since / 0.25, 0, 1)
				rsx = 2.1 - k * 1.75
				rsy = -0.5 + k * 0.9
			end
		end
	elseif bot.blocking then
		lsx, lsy, lsz = 0.85, -0.22, -0.15
		rsx, rsy = 0.3, 0.25
	elseif bot.ai and bot.ai.walking and bot.humanoid.MoveDirection.Magnitude > 0.1 then
		local s = math.sin(t * 10)
		lhx = s * 0.55
		rhx = -s * 0.55
		rsx = -s * 0.35 - 0.1
		lsx = s * 0.35
	else
		rsx = math.sin(t * 1.7) * 0.05
		lsx = 0.1 + math.sin(t * 1.7 + 0.6) * 0.05
	end
	poseMotor(m.rs, rsx, rsy, rsz)
	poseMotor(m.ls, lsx, lsy, lsz)
	poseMotor(m.lh, lhx, 0, 0)
	poseMotor(m.rh, rhx, 0, 0)
	poseMotor(m.nk, nk, 0, 0)
end

local function respawnBot(bot)
	local spawnCF = botSpawns[bot.index] or CFrame.new(0, 3.05, 0)
	if bot.model then
		pcall(function() bot.model:Destroy() end)
	end
	bot.displayName = BOT_PREFIX .. " " .. tostring(bot.index) .. " · GladiatorBot"
	buildBotModel(bot, bot.index, spawnCF)
	bot.hp = CONFIG.BOT_HP
	bot.maxHp = CONFIG.BOT_HP
	bot.alive = true
	bot.deathHandled = false
	bot.processedDeath = false
	bot.stunnedUntil = 0
	bot.blocking = false
	bot.parryUntil = 0
	bot.invincibleUntil = 0
	bot.dashUntil = 0
	bot.dashCdUntil = 0
	bot.attack = nil
	bot.pendingRespawnAt = nil
	bot.lastAttacker = nil
	bot.lastAttackAt = 0
	bot.ult = 0
	bot.ai = newBotAI(now())
	bot.model.Name = "GladiatorBot_" .. tostring(bot.index)
	bot.humanoid.Died:Connect(function()
		onHumanoidDied(bot)
	end)
	broadcast({ type = "botSpawn", caster = bot.character, index = bot.index })
end

local function spawnAllBots()
	-- v3.3: 로비 연습 봇 제거 — BOT_COUNT = 0 이면 아무 봇도 스폰하지 않는다.
	if CONFIG.BOT_COUNT <= 0 then return end
	for i = 1, CONFIG.BOT_COUNT do
		local bot = {
			kind = "bot",
			index = i,
			id = "bot_" .. tostring(i),
			name = BOT_PREFIX .. " " .. tostring(i),
			displayName = BOT_PREFIX .. " " .. tostring(i) .. " · GladiatorBot",
			hp = CONFIG.BOT_HP,
			maxHp = CONFIG.BOT_HP,
			alive = false,
			deathHandled = true,
			blocking = false,
			parryUntil = 0,
			stunnedUntil = 0,
			invincibleUntil = 0,
			dashUntil = 0,
			dashCdUntil = 0,
			attack = nil,
			comboStage = 0,
			comboExpireAt = 0,
			nextLightAt = 0,
			nextHeavyAt = 0,
			ult = 0,
			ultActive = false,
			lastDamagedAt = 0,
			lastAttacker = nil,
			lastAttackAt = 0,
			ai = newBotAI(now()),
		}
		botCombatants[i] = bot
		addToAll(bot)
		respawnBot(bot)
	end
end

--==========================================================================
-- 11-B. v2: 매칭(1v1·2v2·3v3) · 승패/연승 보상 · 시즌 랭킹 · 칭호 · 포탈 · 랭킹 간판
--==========================================================================
local titleBillboards = {}   -- [player] = 머리 위 칭호 BillboardGui
local rankingState = { seasonId = seasonId, entries = {}, total = 0, full = {}, updatedAt = 0 }
local rankingExternal = {}   -- OrderedDataStore 폴백 항목
local rankingLastExternalAt = -999
local boardRefs = nil
local tryStartMatch, abortCountdown, startCountdown, refreshQueueUI
local joinQueue, leaveQueue, startBotDuel
local refreshRanking, refreshTitleBillboard, refreshAllTitleBillboards

local function playerLangOf(player)
	local l = player and playerLang[player]
	if l == "en" then return "en" end
	return "ko"
end

local function titleName(tier, langCode)
	local t = TITLES[tier] or TITLES[1]
	if langCode == "en" then return t.en end
	return t.ko
end

-- 플레이어 Attribute 에 v2 기록 동기화 (Wins / Losses / WinStreak / BestStreak / SeasonPoints / SeasonId / Title)
local function syncAttributes(c)
	local p = c and c.player
	if not p then return end
	pcall(function()
		local tier = titleFor(c.wins or 0, c.seasonPoints or 0)
		p:SetAttribute("Wins", c.wins or 0)
		p:SetAttribute("Losses", c.losses or 0)
		p:SetAttribute("WinStreak", c.winStreak or 0)
		p:SetAttribute("BestStreak", c.bestWinStreak or 0)
		p:SetAttribute("SeasonPoints", c.seasonPoints or 0)
		p:SetAttribute("SeasonId", seasonId)
		p:SetAttribute("TitleTier", tier)
		p:SetAttribute("Title", titleName(tier, "ko"))
	end)
end

-- ── 머리 위 3D 칭호 BillboardGui (이름 + 칭호 + 연승 배지, 한국어/영어 실시간 전환) ──
refreshTitleBillboard = function(c)
	local bb = c and c.titleGui
	if not bb then return end
	local langCode = playerLangOf(c.player)
	local tier = titleFor(c.wins or 0, c.seasonPoints or 0)
	local badge = bb:FindFirstChild("StreakBadge")
	local titleLbl = bb:FindFirstChild("TitleLabel")
	local nameLbl = bb:FindFirstChild("NameLabel")
	local streak = c.winStreak or 0
	if badge then
		if streak >= 1 then
			badge.Text = string.format((langCode == "en") and "🔥 %d WIN STREAK" or "🔥 %d연승", streak)
		else
			badge.Text = ""
		end
	end
	if titleLbl then
		-- v3: 👑 VIP 검투사 패스 — 칭호 앞에 [VIP] 황금 태그
		if PASS.has(c, "VIP") then
			titleLbl.Text = "[VIP] 🎖 " .. titleName(tier, langCode)
			titleLbl.TextColor3 = GOLD_BRIGHT
		else
			titleLbl.Text = "🎖 " .. titleName(tier, langCode)
		end
	end
	if nameLbl then
		nameLbl.Text = string.format("%s  ·  %d승 %d패", tostring(c.displayName or c.name or ""), c.wins or 0, c.losses or 0)
	end
end

refreshAllTitleBillboards = function()
	for _, c in ipairs(allList) do
		if c.kind == "player" then
			pcall(refreshTitleBillboard, c)
		end
	end
end

local function attachTitleBillboard(c, character)
	local ok, err = pcall(function()
		local old = titleBillboards[c.player]
		if old then pcall(function() old:Destroy() end) end
		titleBillboards[c.player] = nil
		c.titleGui = nil
		if not character then return end
		local head = character:FindFirstChild("Head")
		if not head then return end
		local existing = head:FindFirstChild("GladiatorTitle")
		if existing then pcall(function() existing:Destroy() end) end
		local bb = Instance.new("BillboardGui")
		bb.Name = "GladiatorTitle"
		bb.Size = UDim2.new(0, 230, 0, 56)
		bb.StudsOffset = Vector3.new(0, 3.2, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 140
		bb.Enabled = not PASS.signageHidden -- v3: 매칭 결투 중에는 머리 위 칭호 간판 숨김
		bb.Parent = head
		local badge = Instance.new("TextLabel")
		badge.Name = "StreakBadge"
		badge.Size = UDim2.new(1, 0, 0, 18)
		badge.BackgroundTransparency = 1
		badge.Font = Enum.Font.Garamond
		badge.TextSize = 15
		badge.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		badge.TextStrokeTransparency = 0.2
		badge.TextColor3 = GLOW_ORANGE
		badge.Text = ""
		badge.Parent = bb
		local titleLbl = Instance.new("TextLabel")
		titleLbl.Name = "TitleLabel"
		titleLbl.Size = UDim2.new(1, 0, 0, 22)
		titleLbl.Position = UDim2.new(0, 0, 0, 16)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.Garamond
		titleLbl.TextSize = 19
		titleLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		titleLbl.TextStrokeTransparency = 0.15
		titleLbl.TextColor3 = GLOW_GOLD
		titleLbl.Text = ""
		titleLbl.Parent = bb
		local nameLbl = Instance.new("TextLabel")
		nameLbl.Name = "NameLabel"
		nameLbl.Size = UDim2.new(1, 0, 0, 18)
		nameLbl.Position = UDim2.new(0, 0, 0, 36)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.Garamond
		nameLbl.TextSize = 15
		nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		nameLbl.TextStrokeTransparency = 0.25
		nameLbl.TextColor3 = Color3.fromRGB(245, 232, 205)
		nameLbl.Text = ""
		nameLbl.Parent = bb
		titleBillboards[c.player] = bb
		c.titleGui = bb
		refreshTitleBillboard(c)
	end)
	if not ok then
		warn("[Colosseum] 칭호 표시 오류: " .. tostring(err))
	end
end

-- ── 시즌 랭킹 (서버 실시간 + OrderedDataStore 폴백) ──
local function entrySort(a, b)
	if (a.points or 0) ~= (b.points or 0) then return (a.points or 0) > (b.points or 0) end
	if (a.wins or 0) ~= (b.wins or 0) then return (a.wins or 0) > (b.wins or 0) end
	if (a.winStreak or 0) ~= (b.winStreak or 0) then return (a.winStreak or 0) > (b.winStreak or 0) end
	return tostring(a.name or "") < tostring(b.name or "")
end

local function fetchExternalRanking()
	local out = {}
	if not orderedStore then return out end
	local ok, pages = pcall(function() return orderedStore:GetSortedAsync(false, CONFIG.MAX_RANKING) end)
	if not ok or not pages then return out end
	local ok2, page = pcall(function() return pages:GetCurrentPage() end)
	if not ok2 or type(page) ~= "table" then return out end
	local prefix = seasonId .. "_"
	for _, item in ipairs(page) do
		if type(item) == "table" and type(item.key) == "string" and string.sub(item.key, 1, #prefix) == prefix then
			local userId = string.sub(item.key, #prefix + 1)
			local meta = nil
			if metaStore then
				local ok3, m = pcall(function() return metaStore:GetAsync("meta_" .. item.key) end)
				if ok3 and type(m) == "table" then meta = m end
			end
			out[#out + 1] = {
				userId = tonumber(userId) or userId,
				name = (meta and meta.name) or ("Gladiator_" .. tostring(userId)),
				titleTier = (meta and tonumber(meta.titleTier)) or titleFor((meta and meta.wins) or 0, item.value or 0),
				wins = (meta and tonumber(meta.wins)) or 0,
				losses = (meta and tonumber(meta.losses)) or 0,
				winStreak = (meta and tonumber(meta.winStreak)) or 0,
				points = tonumber(item.value) or 0,
				offline = true,
				seasonId = seasonId,
				vip = (meta and meta.vip == true) or false,
			}
		end
	end
	return out
end

local function computeRanking()
	local byId = {}
	for _, e in ipairs(rankingExternal) do
		if e.seasonId == nil or e.seasonId == seasonId then
			byId[tostring(e.userId)] = e
		end
	end
	for _, c in ipairs(allList) do
		if c.kind == "player" and c.player and playerCombatants[c.player] == c then
			-- 이번 시즌에 경기를 뛰었거나 시즌 포인트가 있는 플레이어만 랭킹에 올린다
			local played = (c.seasonPlayed == true) or ((c.seasonPoints or 0) > 0)
			if played then
				local uid = c.userId or c.player.UserId
				byId[tostring(uid)] = {
					userId = uid,
					name = c.displayName or c.name or c.player.Name,
					titleTier = titleFor(c.wins or 0, c.seasonPoints or 0),
					wins = c.wins or 0,
					losses = c.losses or 0,
					winStreak = c.winStreak or 0,
					points = c.seasonPoints or 0,
					offline = false,
					seasonId = seasonId,
					vip = PASS.has(c, "VIP"),
				}
			end
		end
	end
	local merged = {}
	for _, e in pairs(byId) do merged[#merged + 1] = e end
	table.sort(merged, entrySort)
	for i, e in ipairs(merged) do e.rank = i end
	local top = {}
	for i = 1, math.min(CONFIG.MAX_RANKING, #merged) do top[i] = merged[i] end
	return top, #merged, merged
end

-- 3D RankingBoard SurfaceGui — 가장 넓은 앞면에 TOP 10 렌더링
local function ensureBoardGui()
	if not rankingBoardPart then return nil end
	local existing = rankingBoardPart:FindFirstChild("ColosseumRankingGui")
	if existing and boardRefs then return existing end
	local ok, gui = pcall(function()
		if existing then existing:Destroy() end
		local g = Instance.new("SurfaceGui")
		g.Name = "ColosseumRankingGui"
		g.Face = boardFaceOf(rankingBoardPart)
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 40
		g.LightInfluence = 0
		g.AlwaysOnTop = false
		g.Enabled = not PASS.signageHidden -- v3: 매칭 결투 중에는 랭킹 간판 숨김
		g.Parent = rankingBoardPart
		local bg = Instance.new("Frame")
		bg.Name = "BoardBg"
		bg.Size = UDim2.new(1, 0, 1, 0)
		bg.BackgroundColor3 = Color3.fromRGB(22, 15, 10)
		bg.BackgroundTransparency = 0.05
		bg.BorderSizePixel = 0
		bg.Parent = g
		local title = Instance.new("TextLabel")
		title.Name = "BoardTitle"
		title.Size = UDim2.new(1, 0, 0.09, 0)
		title.Position = UDim2.new(0, 0, 0.01, 0)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.Garamond
		title.TextScaled = true
		title.TextColor3 = GLOW_GOLD
		title.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		title.Text = "🏆 시즌 결투 랭킹"
		title.Parent = bg
		local subtitle = Instance.new("TextLabel")
		subtitle.Name = "BoardSubtitle"
		subtitle.Size = UDim2.new(1, 0, 0.06, 0)
		subtitle.Position = UDim2.new(0, 0, 0.10, 0)
		subtitle.BackgroundTransparency = 1
		subtitle.Font = Enum.Font.Garamond
		subtitle.TextScaled = true
		subtitle.TextColor3 = Color3.fromRGB(245, 232, 205)
		subtitle.Text = ""
		subtitle.Parent = bg
		local header = Instance.new("TextLabel")
		header.Name = "BoardHeader"
		header.Size = UDim2.new(1, 0, 0.05, 0)
		header.Position = UDim2.new(0, 0, 0.17, 0)
		header.BackgroundTransparency = 1
		header.Font = Enum.Font.Garamond
		header.TextScaled = true
		header.TextColor3 = GOLD
		header.Text = "순위 · 검투사 · 칭호 · 승/패 · 연승 · 점수"
		header.Parent = bg
		local rows = {}
		for i = 1, CONFIG.MAX_RANKING do
			local row = Instance.new("TextLabel")
			row.Name = "RankRow" .. tostring(i)
			row.Size = UDim2.new(1, 0, 0.066, 0)
			row.Position = UDim2.new(0, 0, 0.225 + (i - 1) * 0.07, 0)
			row.BackgroundTransparency = (i % 2 == 0) and 0.75 or 1
			row.BackgroundColor3 = Color3.fromRGB(60, 42, 24)
			row.Font = Enum.Font.Garamond
			row.TextScaled = true
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.TextColor3 = (i <= 3) and GLOW_GOLD or Color3.fromRGB(245, 238, 220)
			row.Text = ""
			row.Parent = bg
			rows[i] = row
		end
		local footer = Instance.new("TextLabel")
		footer.Name = "BoardFooter"
		footer.Size = UDim2.new(1, 0, 0.04, 0)
		footer.Position = UDim2.new(0, 0, 0.955, 0)
		footer.BackgroundTransparency = 1
		footer.Font = Enum.Font.Garamond
		footer.TextScaled = true
		footer.TextColor3 = Color3.fromRGB(190, 170, 130)
		footer.Text = "시즌이 바뀌면 포인트가 초기화됩니다 · 매 경기 종료마다 자동 갱신"
		footer.Parent = bg
		boardRefs = { gui = g, title = title, subtitle = subtitle, header = header, rows = rows, footer = footer }
		return g
	end)
	if ok then return gui end
	return nil
end

local function renderRankingBoard()
	if not rankingBoardPart then return end
	local gui = ensureBoardGui()
	if not gui or not boardRefs then return end
	local ok = pcall(function()
		boardRefs.subtitle.Text = "" .. seasonName("ko") .. " SEASON GLADIATOR RANKING · TOP " .. tostring(CONFIG.MAX_RANKING)
		local entries = rankingState.entries or {}
		for i = 1, CONFIG.MAX_RANKING do
			local lbl = boardRefs.rows[i]
			local e = entries[i]
			if lbl then
				if e then
					local shownName = tostring(e.name or "?")
					if e.vip then shownName = "[VIP] " .. shownName end
					lbl.Text = string.format("%d.  %s  —  %s   ·   %d승 %d패   ·   🔥%d   ·   %d점", e.rank or i, shownName, titleName(e.titleTier or 1, "ko"), e.wins or 0, e.losses or 0, e.winStreak or 0, e.points or 0)
					lbl.Visible = true
				else
					lbl.Text = (i == 1) and "아직 기록이 없습니다 — 첫 번째 검투사가 되어 보세요!" or ""
					lbl.Visible = (i == 1)
				end
			end
		end
	end)
end

local function buildRankingPayload(myPlayer)
	local payload = {
		seasonId = seasonId,
		seasonNameKo = seasonName("ko"),
		seasonNameEn = seasonName("en"),
		entries = rankingState.entries,
		total = rankingState.total,
		updatedAt = rankingState.updatedAt,
		maxRanking = CONFIG.MAX_RANKING,
	}
	if myPlayer then
		local myRank, myEntry = 0, nil
		for _, e in ipairs(rankingState.full or {}) do
			if tostring(e.userId) == tostring(myPlayer.UserId) then
				myRank = e.rank or 0
				myEntry = e
				break
			end
		end
		payload.myRank = myRank
		payload.myEntry = myEntry
	end
	return payload
end

refreshRanking = function(broadcastIt, forceExternal)
	local t = now()
	if orderedStore and (forceExternal or (t - rankingLastExternalAt) >= 5) then
		rankingLastExternalAt = t
		local ok, ext = pcall(fetchExternalRanking)
		if ok and type(ext) == "table" then rankingExternal = ext end
	end
	local ok2, top, total, full = pcall(computeRanking)
	if not ok2 then return end
	local nowSec = 0
	pcall(function() nowSec = os.time() end)
	rankingState = { seasonId = seasonId, entries = top, total = total, full = full, updatedAt = nowSec }
	pcall(renderRankingBoard)
	if broadcastIt then
		for _, p in ipairs(Players:GetPlayers()) do
			pcall(function() RankingRemote:FireClient(p, buildRankingPayload(p)) end)
		end
	end
end

-- ── 대기열 & 매칭 루프 ──
refreshQueueUI = function(note)
	local counts = queueCountsPayload()
	for _, c in ipairs(allList) do
		if c.kind == "player" and c.player then
			sendTo(c, { type = "queue", note = note, mode = playerQueueMode[c.player], counts = counts })
			fireState(c)
		end
	end
end

local function removeFromQueue(c, mode)
	local q = queues[mode]
	if not q then return false end
	for i, o in ipairs(q) do
		if o == c then
			table.remove(q, i)
			if c.player and playerQueueMode[c.player] == mode then playerQueueMode[c.player] = nil end
			return true
		end
	end
	return false
end

local function resetCombatantForMatch(c, spawnCF)
	c.hp = CONFIG.MAX_HP
	c.maxHp = CONFIG.MAX_HP
	c.ult = 0
	c.attack = nil
	c.blocking = false
	c.parryUntil = 0
	c.stunnedUntil = 0
	c.invincibleUntil = 0
	c.dashUntil = 0
	c.dashCdUntil = 0
	c.ultActive = false
	c.comboStage = 0
	c.comboExpireAt = 0
	c.nextLightAt = 0
	c.nextHeavyAt = 0
	c.lastDamagedAt = 0
	c.lastAttacker = nil
	c.lastAttackAt = 0
	c.deathHandled = false
	c.eliminated = false
	c.spectating = false
	if c.humanoid then
		c.humanoid.MaxHealth = CONFIG.MAX_HP
		c.humanoid.Health = CONFIG.MAX_HP
	end
	refreshSpeed(c)
	if c.character and spawnCF then
		pcall(function() c.character:PivotTo(spawnCF) end)
	end
	if c.root then
		pcall(function() c.root.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end)
	end
end

local function spawnDuelBot(spawnCF)
	local bot = {
		kind = "bot", duel = true, team = "B", index = "Duel",
		id = "duel_bot",
		name = "결투 봇", displayName = "결투 봇 · DuelBot",
		hp = CONFIG.BOT_HP, maxHp = CONFIG.BOT_HP, alive = false, deathHandled = true,
		blocking = false, parryUntil = 0, stunnedUntil = 0, invincibleUntil = 0,
		dashUntil = 0, dashCdUntil = 0, attack = nil, comboStage = 0, comboExpireAt = 0,
		nextLightAt = 0, nextHeavyAt = 0, ult = 0, ultActive = false,
		lastDamagedAt = 0, lastAttacker = nil, lastAttackAt = 0,
	}
	buildBotModel(bot, "Duel", spawnCF)
	local nameLbl = bot.tagGui and bot.tagGui:FindFirstChild("NameLabel")
	if nameLbl then nameLbl.Text = "⚔ 결투 봇 · 1v1" end
	bot.alive = true
	bot.deathHandled = false
	bot.ai = newBotAI(now() + 0.5)
	if bot.humanoid then
		bot.humanoid.Died:Connect(function() onHumanoidDied(bot) end)
	end
	addToAll(bot)
	return bot
end

local function currentArena()
	local count = math.max(#arenas, 1)
	return arenas[((matchArenaIndex - 1) % count) + 1] or arenas[1]
end

local function pickArenaSpawn(team, slot)
	local arena = currentArena()
	local cf = arena and arena.spawns and arena.spawns[team] and arena.spawns[team][slot]
	if cf then return arena, cf end
	local floorY = (arena and arena.floorY) or arenaCenter.Y
	local cx = (arena and arena.center.X) or arenaCenter.X
	local cz = (arena and arena.center.Z) or arenaCenter.Z
	local sign = (team == "A") and -1 or 1
	return arena, CFrame.lookAt(Vector3.new(cx + 10 * sign, floorY + 3.5, cz), Vector3.new(cx, floorY + 3.5, cz))
end

local beginMatch -- forward
beginMatch = function()
	local mode = matchMode or "1v1"
	local teamSize = MODE_TEAM_SIZE[mode] or 1
	local reserved = matchReserved
	local isBotDuel = (matchBotDuelPending == true and #reserved == 1)
	matchBotDuelPending = false
	matchReserved = {}
	-- 팀 배정: 무작위 셔플 후 앞 절반 = 팀 A, 뒤 절반 = 팀 B
	local pool = {}
	for i, c in ipairs(reserved) do pool[i] = c end
	if not isBotDuel then
		for i = #pool, 2, -1 do
			local j = math.random(1, i)
			pool[i], pool[j] = pool[j], pool[i]
		end
	end
	matchArenaIndex = matchArenaIndex + 1
	local arena = currentArena()
	matchTeams = { A = {}, B = {} }
	matchEliminated = {}
	matchDuelBot = nil
	for i, c in ipairs(pool) do
		local team = (i <= teamSize) and "A" or "B"
		local slot = (i <= teamSize) and i or (i - teamSize)
		local _, spawnCF = pickArenaSpawn(team, slot)
		c.inMatch = true
		c.team = team
		c.matchSpawnCF = spawnCF
		c.eliminated = false
		if c.player then playerQueueMode[c.player] = nil end
		table.insert(matchTeams[team], c)
		resetCombatantForMatch(c, spawnCF)
	end
	if isBotDuel then
		local _, botCF = pickArenaSpawn("B", 1)
		matchDuelBot = spawnDuelBot(botCF)
	end
	matchPhase = "fighting"
	matchStartAt = now()
	matchEndsAt = now() + CONFIG.MATCH_MAX_TIME
	matchCountdownEndsAt = 0
	matchResultInfo = nil
	-- v3: 매칭 결투 시작 → 3D 간판(칭호·봇 이름표·랭킹 간판·포탈 프롬프트) 숨김
	if PASS.setSignageHidden then PASS.setSignageHidden(true) end
	for _, teamKey in ipairs({ "A", "B" }) do
		for _, c in ipairs(matchTeams[teamKey]) do
			sendTo(c, { type = "matchStart", mode = mode, team = teamKey, arena = (arena and arena.name) or "Arena", duration = CONFIG.MATCH_MAX_TIME })
			fireState(c)
		end
	end
	broadcast({ type = "matchBegin", mode = mode, arena = (arena and arena.name) or "Arena", botDuel = isBotDuel })
end

startCountdown = function(mode)
	local need = (MODE_TEAM_SIZE[mode] or 1) * 2
	local q = queues[mode]
	if not q or #q < need then return end
	matchReserved = {}
	for i = 1, need do
		matchReserved[i] = table.remove(q, 1)
	end
	matchMode = mode
	matchBotDuelPending = false
	matchPhase = "countdown"
	matchCountdownEndsAt = now() + CONFIG.MATCH_COUNTDOWN
	local names = {}
	for _, c in ipairs(matchReserved) do names[#names + 1] = c.displayName or c.name end
	broadcast({ type = "matchCountdown", mode = mode, seconds = CONFIG.MATCH_COUNTDOWN, players = names })
	refreshQueueUI("countdown")
end

abortCountdown = function(reason)
	if matchPhase ~= "countdown" then return end
	local modeUsed = matchMode
	local wasBotDuel = matchBotDuelPending == true
	matchBotDuelPending = false
	local reserved = matchReserved
	matchReserved = {}
	if not wasBotDuel then
		local q = queues[modeUsed]
		if q then
			-- 남은 예약자들을 원래 대기열 맨 앞으로 되돌린다
			for i = #reserved, 1, -1 do
				table.insert(q, 1, reserved[i])
			end
		end
	end
	matchPhase = "idle"
	matchMode = nil
	matchCountdownEndsAt = 0
	broadcast({ type = "matchCancelled", mode = modeUsed, reason = reason })
	refreshQueueUI("cancelled")
end

tryStartMatch = function()
	if matchPhase ~= "idle" then return end
	for _, mode in ipairs(MODE_ORDER) do
		local need = (MODE_TEAM_SIZE[mode] or 1) * 2
		if #queues[mode] >= need then
			startCountdown(mode)
			return
		end
	end
end

joinQueue = function(c, mode)
	if not c or c.kind ~= "player" then return false, "bad" end
	if not queues[mode] then return false, "bad_mode" end
	if c.inMatch or matchPhase == "countdown" or matchPhase == "fighting" or matchPhase == "result" then
		sendTo(c, { type = "queue", note = "busy", mode = nil, counts = queueCountsPayload() })
		return false, "busy"
	end
	for _, m in ipairs(MODE_ORDER) do
		if m ~= mode then removeFromQueue(c, m) end
	end
	local q = queues[mode]
	for _, o in ipairs(q) do
		if o == c then
			playerQueueMode[c.player] = mode
			refreshQueueUI("joined")
			return true, "already"
		end
	end
	q[#q + 1] = c
	playerQueueMode[c.player] = mode
	refreshQueueUI("joined")
	tryStartMatch()
	return true
end

leaveQueue = function(c, mode)
	if not c or c.kind ~= "player" then return end
	mode = (type(mode) == "string" and mode) or playerQueueMode[c.player]
	if not mode then return end
	if matchPhase == "countdown" then
		for i, o in ipairs(matchReserved) do
			if o == c then
				table.remove(matchReserved, i)
				playerQueueMode[c.player] = nil
				sendTo(c, { type = "queue", note = "left", mode = nil, counts = queueCountsPayload() })
				local need = (MODE_TEAM_SIZE[matchMode] or 1) * 2
				if matchBotDuelPending or #matchReserved < need then
					abortCountdown("player_left")
				else
					matchCountdownEndsAt = now() + CONFIG.MATCH_COUNTDOWN
					broadcast({ type = "matchCountdown", mode = matchMode, seconds = CONFIG.MATCH_COUNTDOWN, restarted = true })
				end
				return
			end
		end
	end
	if removeFromQueue(c, mode) then
		sendTo(c, { type = "queue", note = "left", mode = nil, counts = queueCountsPayload() })
		refreshQueueUI("left")
	end
end

startBotDuel = function(c)
	if not c or c.kind ~= "player" then return false, "bad" end
	if c.inMatch or matchPhase ~= "idle" then
		sendTo(c, { type = "queue", note = "busy", mode = nil, counts = queueCountsPayload() })
		return false, "busy"
	end
	for _, m in ipairs(MODE_ORDER) do removeFromQueue(c, m) end
	matchMode = "1v1"
	matchReserved = { c }
	matchBotDuelPending = true
	matchPhase = "countdown"
	matchCountdownEndsAt = now() + CONFIG.MATCH_COUNTDOWN
	playerQueueMode[c.player] = "1v1"
	broadcast({ type = "matchCountdown", mode = "1v1", seconds = CONFIG.MATCH_COUNTDOWN, players = { c.displayName or c.name }, botDuel = true })
	refreshQueueUI("countdown")
	return true
end

-- ── 승패 보상 ──
local function applyMatchWin(c)
	local oldTier = titleFor(c.wins or 0, c.seasonPoints or 0)
	c.seasonPlayed = true
	c.wins = (c.wins or 0) + 1
	c.winStreak = (c.winStreak or 0) + 1
	if c.winStreak > (c.bestWinStreak or 0) then c.bestWinStreak = c.winStreak end
	local points = CONFIG.WIN_POINTS_BASE + c.winStreak * CONFIG.WIN_POINTS_PER_STREAK
	local gold = CONFIG.WIN_GOLD_BASE + c.winStreak * CONFIG.WIN_GOLD_PER_STREAK
	-- v3: 게임패스 보상 배수
	--   👑 VIP 검투사: 매치 승리 보상(점수·골드) +20%   💰 골드 2배: 골드 ×2
	local vip = PASS.has(c, "VIP")
	local doubleGold = PASS.has(c, "DoubleGold")
	if vip then
		local bonus = 1 + (PASS.config.VIP.winBonus or 0.20)
		points = math.floor(points * bonus + 0.5)
		gold = math.floor(gold * bonus + 0.5)
	end
	if doubleGold then
		gold = gold * (PASS.config.DoubleGold.goldMult or 2)
	end
	c.seasonPoints = (c.seasonPoints or 0) + points
	c.gold = (c.gold or 0) + gold
	local newTier = titleFor(c.wins, c.seasonPoints)
	syncAttributes(c)
	refreshTitleBillboard(c)
	sendTo(c, {
		type = "matchResult", result = "win", mode = matchMode,
		points = points, gold = gold, streak = c.winStreak, wins = c.wins, losses = c.losses,
		titleTier = newTier, promoted = newTier > oldTier, titleName = titleName(newTier, playerLangOf(c.player)),
		vip = vip, doubleGold = doubleGold,
	})
	if newTier > oldTier then
		sendTo(c, { type = "titleUp", tier = newTier, name = titleName(newTier, playerLangOf(c.player)), prevTier = oldTier, nameKo = titleName(newTier, "ko"), nameEn = titleName(newTier, "en") })
		broadcast({ type = "titleUpOther", caster = c.character, name = c.displayName or c.name, tier = newTier, tierKo = titleName(newTier, "ko"), tierEn = titleName(newTier, "en") })
	end
	if c.winStreak >= CONFIG.STREAK_CELEBRATE then
		broadcast({ type = "streakCelebrate", caster = c.character, name = c.displayName or c.name, streak = c.winStreak, mode = matchMode })
	end
	scheduleSave(c.player)
	fireState(c)
end

local function applyMatchLoss(c)
	c.seasonPlayed = true
	c.losses = (c.losses or 0) + 1
	c.winStreak = 0
	c.gold = (c.gold or 0) + CONFIG.LOSS_GOLD
	syncAttributes(c)
	refreshTitleBillboard(c)
	sendTo(c, {
		type = "matchResult", result = "lose", mode = matchMode,
		points = 0, gold = CONFIG.LOSS_GOLD, streak = 0, wins = c.wins or 0, losses = c.losses,
		titleTier = titleFor(c.wins or 0, c.seasonPoints or 0), promoted = false,
	})
	scheduleSave(c.player)
	fireState(c)
end

local function applyMatchDraw(c)
	c.seasonPlayed = true
	c.gold = (c.gold or 0) + CONFIG.LOSS_GOLD
	syncAttributes(c)
	sendTo(c, {
		type = "matchResult", result = "draw", mode = matchMode,
		points = 0, gold = CONFIG.LOSS_GOLD, streak = c.winStreak or 0, wins = c.wins or 0, losses = c.losses or 0,
		titleTier = titleFor(c.wins or 0, c.seasonPoints or 0), promoted = false,
	})
	scheduleSave(c.player)
	fireState(c)
end

local function endMatch(winner, reason)
	if matchPhase ~= "fighting" then return end
	matchPhase = "result"
	matchResultEndsAt = now() + CONFIG.MATCH_RETURN_DELAY
	matchResultInfo = { winner = winner, reason = reason, mode = matchMode }
	for _, teamKey in ipairs({ "A", "B" }) do
		for _, c in ipairs(matchTeams[teamKey]) do
			local stillHere = (c.kind == "player") and (playerCombatants[c.player] == c)
			if stillHere then
				if winner == "draw" then
					applyMatchDraw(c)
				elseif teamKey == winner then
					applyMatchWin(c)
				else
					applyMatchLoss(c)
				end
			end
			fireState(c)
		end
	end
	broadcast({ type = "matchEnd", winner = winner, reason = reason, mode = matchMode })
	refreshRanking(true, true)
end

local function finishMatchReturn()
	local participants = {}
	for _, key in ipairs({ "A", "B" }) do
		for _, c in ipairs(matchTeams[key]) do participants[#participants + 1] = c end
	end
	if matchDuelBot then
		local bot = matchDuelBot
		matchDuelBot = nil
		removeFromAll(bot)
		if bot.model then pcall(function() bot.model:Destroy() end) end
	end
	local lobbyPos = arenaSpawnRootPos
	for _, c in ipairs(participants) do
		c.inMatch = false
		c.team = nil
		c.matchSpawnCF = nil
		c.eliminated = false
		c.spectating = false
		c.deathHandled = false
		c.attack = nil
		c.blocking = false
		c.parryUntil = 0
		c.stunnedUntil = 0
		c.invincibleUntil = 0
		c.dashUntil = 0
		c.dashCdUntil = 0
		c.ultActive = false
		c.comboStage = 0
		c.ult = 0
		c.hp = CONFIG.MAX_HP
		c.maxHp = CONFIG.MAX_HP
		c.alive = true
		if c.humanoid then
			c.humanoid.Health = CONFIG.MAX_HP
			c.humanoid.MaxHealth = CONFIG.MAX_HP
		end
		refreshSpeed(c)
		if c.character and c.character.Parent then
			pcall(function() c.character:PivotTo(CFrame.new(lobbyPos)) end)
		end
		if c.root then
			pcall(function() c.root.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end)
		end
		if c.player then
			sendTo(c, { type = "matchReturn", mode = matchMode or (matchResultInfo and matchResultInfo.mode) })
			fireState(c)
		end
	end
	matchTeams = { A = {}, B = {} }
	matchReserved = {}
	matchEliminated = {}
	matchMode = nil
	matchPhase = "idle"
	matchEndsAt = 0
	matchResultEndsAt = 0
	matchCountdownEndsAt = 0
	-- v3: 로비로 돌아왔으니 숨겼던 3D 간판 다시 표시
	if PASS.setSignageHidden then PASS.setSignageHidden(false) end
	broadcast({ type = "matchReturnAll" })
	tryStartMatch()
end

local function matchTick(t)
	if matchPhase == "countdown" then
		if t >= matchCountdownEndsAt then
			beginMatch()
		end
	elseif matchPhase == "fighting" then
		local winner, reason = nil, nil
		if matchDuelBot then
			if not matchDuelBot.alive then
				winner, reason = "A", "kill"
			else
				local anyAlive = false
				for _, c in ipairs(matchTeams.A) do
					if not matchEliminated[c.player] and c.alive then anyAlive = true end
				end
				if not anyAlive then winner, reason = "B", "kill" end
			end
		else
			local aliveA, aliveB = false, false
			for _, c in ipairs(matchTeams.A) do
				if not matchEliminated[c.player] and c.alive then aliveA = true end
			end
			for _, c in ipairs(matchTeams.B) do
				if not matchEliminated[c.player] and c.alive then aliveB = true end
			end
			if not aliveA and not aliveB then
				winner, reason = "draw", "wipe"
			elseif not aliveA then
				winner, reason = "B", "kill"
			elseif not aliveB then
				winner, reason = "A", "kill"
			end
		end
		if not winner and t >= matchEndsAt then
			-- 120초 시간 초과: 남은 팀 체력 합계로 판정
			local hpA, hpB = 0, 0
			for _, c in ipairs(matchTeams.A) do
				if not matchEliminated[c.player] and c.alive then hpA = hpA + math.max(c.hp or 0, 0) end
			end
			for _, c in ipairs(matchTeams.B) do
				if not matchEliminated[c.player] and c.alive then hpB = hpB + math.max(c.hp or 0, 0) end
			end
			if matchDuelBot and matchDuelBot.alive then hpB = hpB + math.max(matchDuelBot.hp or 0, 0) end
			if math.abs(hpA - hpB) < 0.01 then
				winner, reason = "draw", "time"
			elseif hpA > hpB then
				winner, reason = "A", "time"
			else
				winner, reason = "B", "time"
			end
		end
		if winner then endMatch(winner, reason) end
	elseif matchPhase == "result" then
		if t >= matchResultEndsAt then
			finishMatchReturn()
		end
	end
end

onMatchDeath = function(victim, killer)
	if matchPhase ~= "fighting" then return end
	if victim.kind == "player" and victim.inMatch then
		matchEliminated[victim.player] = true
		victim.eliminated = true
	elseif victim.kind == "bot" and victim.duel then
		if victim.pendingRespawnAt then victim.pendingRespawnAt = nil end
	end
end

-- 로비 포탈 ProximityPrompt → 대기열 참가/취소 연결
portalToggleQueue = function(player, mode)
	local c = playerCombatants[player]
	if not c or not queues[mode] then return end
	if c.inMatch then
		sendTo(c, { type = "queue", note = "busy", mode = nil, counts = queueCountsPayload() })
		return
	end
	if playerQueueMode[player] == mode then
		leaveQueue(c, mode)
	else
		joinQueue(c, mode)
	end
end

local function updatePortalTexts()
	for _, e in ipairs(portalList) do
		if e.prompt then
			local hasEn, hasKo = false, false
			for _, p in ipairs(Players:GetPlayers()) do
				if playerLang[p] == "en" then hasEn = true else hasKo = true end
			end
			local code = (hasEn and not hasKo) and "en" or "ko"
			pcall(function() e.prompt.ActionText = portalPromptText(e.mode, code) end)
		end
	end
end

-- 플레이어 퇴장 시 v2 정리 (대기열 제거 · 카운트다운 취소 · 경기 중 기권 처리)
local function handlePlayerLeaveMatch(c)
	if not c or c.kind ~= "player" then return end
	local player = c.player
	for _, m in ipairs(MODE_ORDER) do removeFromQueue(c, m) end
	playerQueueMode[player] = nil
	playerLang[player] = nil
	titleBillboards[player] = nil
	if matchPhase == "countdown" and isReserved(c) then
		for i, o in ipairs(matchReserved) do
			if o == c then
				table.remove(matchReserved, i)
				break
			end
		end
		local need = (MODE_TEAM_SIZE[matchMode] or 1) * 2
		if matchBotDuelPending or #matchReserved < need then
			abortCountdown("player_left")
		else
			matchCountdownEndsAt = now() + CONFIG.MATCH_COUNTDOWN
			broadcast({ type = "matchCountdown", mode = matchMode, seconds = CONFIG.MATCH_COUNTDOWN, restarted = true })
		end
	elseif matchPhase == "fighting" and c.inMatch then
		matchEliminated[player] = true
		c.eliminated = true
	end
	refreshQueueUI("left")
end

-- 시즌(연월) 변경 감지 → 시즌 포인트 자동 리셋 + 랭킹/간판 갱신
local lastSeasonCheckAt = 0
local function checkSeasonRollover(t)
	if t - lastSeasonCheckAt < CONFIG.SEASON_CHECK_INTERVAL then return end
	lastSeasonCheckAt = t
	local newSeason = currentSeasonId()
	if newSeason == seasonId then return end
	seasonId = newSeason
	for _, c in ipairs(allList) do
		if c.kind == "player" then
			c.seasonPoints = 0
			c.seasonPlayed = false
			c.seasonId = seasonId
			syncAttributes(c)
			refreshTitleBillboard(c)
			scheduleSave(c.player)
			sendTo(c, { type = "seasonChange", seasonId = seasonId })
			fireState(c)
		end
	end
	refreshRanking(true, true)
end

-- 서버 시작 시 저장된 랭킹을 한 번 불러와 3D 간판에 표시
pcall(function() refreshRanking(false, true) end)

--==========================================================================
-- 11-C. v3: 💎 로벅스 게임패스 (VIP · 골드 2배 · 전용 황금검) + 결투 중 3D 간판 숨김
--==========================================================================
-- 👑 VIP 전용 황금빛 오라 (캐릭터에 부착 / 패스 해제 시 제거)
PASS.updateAura = function(c)
	if not c or c.kind ~= "player" then return end
	local char = c.character
	if not char then return end
	local existing = char:FindFirstChild("VipAura")
	if not PASS.has(c, "VIP") then
		if existing then pcall(function() existing:Destroy() end) end
		return
	end
	if existing then return end
	local ok, err = pcall(function()
		local root = c.root or char:FindFirstChild("HumanoidRootPart")
		local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
		if not root or not torso then return end
		local aura = Instance.new("Model")
		aura.Name = "VipAura"
		-- 황금빛 발광 구체 (전신 오라)
		local glow = gearPart("VipAuraGlow", Vector3.new(4.4, 4.4, 4.4), root.CFrame, GLOW_GOLD, Enum.Material.Neon, aura, 0.82)
		glow.Shape = Enum.PartType.Ball
		glow.CastShadow = false
		weldTo(glow, torso)
		-- 발밑 황금 링
		local ring = gearPart("VipAuraRing", Vector3.new(0.16, 5.4, 5.4), torso.CFrame * CFrame.new(0, -2.35, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 226, 120), Enum.Material.Neon, aura, 0.35)
		ring.Shape = Enum.PartType.Cylinder
		ring.CastShadow = false
		weldTo(ring, torso)
		-- 머리 위 황금 별고리
		local crown = gearPart("VipAuraCrown", Vector3.new(0.9, 0.9, 0.9), root.CFrame * CFrame.new(0, 3.4, 0), Color3.fromRGB(255, 240, 170), Enum.Material.Neon, aura, 0.3)
		crown.Shape = Enum.PartType.Ball
		crown.CastShadow = false
		weldTo(crown, torso)
		local light = Instance.new("PointLight")
		light.Name = "VipAuraLight"
		light.Color = GLOW_GOLD
		light.Range = 10
		light.Brightness = 2
		light.Parent = glow
		aura.Parent = char
	end)
	if not ok then warn("[Colosseum] VIP 오라 오류: " .. tostring(err)) end
end

-- 게임패스 보유 상태를 캐릭터 외형/오라/칭호/Attribute/스냅샷에 반영
PASS.applyEffects = function(c)
	if not c or c.kind ~= "player" or not c.player then return end
	local p = c.player
	pcall(function()
		p:SetAttribute("Pass_VIP", PASS.has(c, "VIP"))
		p:SetAttribute("Pass_DoubleGold", PASS.has(c, "DoubleGold"))
		p:SetAttribute("Pass_GoldenSword", PASS.has(c, "GoldenSword"))
	end)
	pcall(refreshTitleBillboard, c)
	if c.character then
		local ok, err = pcall(function()
			attachGear(c.character, c.humanoid, PASS.has(c, "GoldenSword"))
			PASS.updateAura(c)
		end)
		if not ok then warn("[Colosseum] 패스 외형 적용 오류: " .. tostring(err)) end
	end
	fireState(c)
end

-- 실제 게임패스(숫자 ID) 보유 여부를 PASS.mp:UserOwnsGamePassAsync 로 확인
PASS.refreshOwnership = function(player)
	local owned = PASS.players[player]
	if not owned then return end
	if not PASS.mp then return end
	for _, key in ipairs(PASS.order) do
		local id = PASS.idOf(key)
		if id > 0 then
			local ok, res = pcall(function()
				return PASS.mp:UserOwnsGamePassAsync(player.UserId, id)
			end)
			-- 확인되면 켜기만 한다 (이미 보유 처리된 패스는 구매 직후 API 반영이 늦어도 되돌리지 않음)
			if ok and res == true then
				owned[key] = true
			end
		end
	end
end

-- 게임패스 구매 창 띄우기 (실제 ID) / 테스트 모드(ID 0)면 무료 토글
PASS.buy = function(c, key)
	if not c or c.kind ~= "player" or not c.player then return end
	if not PASS.config[key] then return end
	local id = PASS.idOf(key)
	if id > 0 then
		if PASS.mp then
			local ok, err = pcall(function()
				PASS.mp:PromptGamePassPurchase(c.player, id)
			end)
			if not ok then warn("[Colosseum] 게임패스 구매 창 오류: " .. tostring(err)) end
		end
	else
		-- 테스트 모드: 무료로 켜고 끄기
		local owned = PASS.players[c.player]
		if not owned then return end
		owned[key] = not owned[key]
		PASS.applyEffects(c)
		sendTo(c, { type = "passToggled", key = key, owned = owned[key], name = PASS.nameOf(key, playerLangOf(c.player)) })
	end
end

-- 테스트 모드(ID 0) 전용 무료 토글 — 실제 ID 가 설정된 패스는 구매해야만 켜진다
PASS.toggleTest = function(c, key)
	if not c or c.kind ~= "player" or not c.player then return end
	if not PASS.config[key] then return end
	if PASS.idOf(key) > 0 then
		sendTo(c, { type = "passTestDenied", key = key })
		return
	end
	local owned = PASS.players[c.player]
	if not owned then return end
	owned[key] = not owned[key]
	PASS.applyEffects(c)
	sendTo(c, { type = "passToggled", key = key, owned = owned[key], name = PASS.nameOf(key, playerLangOf(c.player)) })
end

-- 로벅스 결제 완료/취소 콜백 → 패스 부여 + 효과 적용
if PASS.mp and PASS.mp.PromptGamePassPurchaseFinished then
	pcall(function()
		PASS.mp.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
			local key = nil
			for _, k in ipairs(PASS.order) do
				if PASS.idOf(k) > 0 and PASS.idOf(k) == tonumber(gamePassId) then key = k break end
			end
			if not key then return end
			local c = playerCombatants[player]
			if wasPurchased then
				local owned = PASS.players[player]
				if owned then owned[key] = true end
				if c then
					PASS.applyEffects(c)
					sendTo(c, { type = "passPurchased", key = key, name = PASS.nameOf(key, playerLangOf(player)) })
				end
			elseif c then
				sendTo(c, { type = "passPurchaseCancelled", key = key })
			end
		end)
	end)
end

-- 매칭 결투 중 3D 간판 숨김/복원 (서버가 만든 것만 — 사용자 맵은 그대로)
PASS.setSignageHidden = function(hidden)
	PASS.signageHidden = hidden == true
	-- ① 3D 랭킹 간판 SurfaceGui
	if rankingBoardPart then
		local gui = rankingBoardPart:FindFirstChild("ColosseumRankingGui")
		if gui then pcall(function() gui.Enabled = not PASS.signageHidden end) end
	end
	-- ② 머리 위 칭호 BillboardGui (모든 플레이어)
	for _, c in ipairs(allList) do
		if c.kind == "player" and c.titleGui then
			pcall(function() c.titleGui.Enabled = not PASS.signageHidden end)
		end
	end
	for _, bb in pairs(titleBillboards) do
		pcall(function() bb.Enabled = not PASS.signageHidden end)
	end
	-- ③ 봇 이름표·체력판 BillboardGui (연습 봇 + 결투 봇)
	for _, bot in ipairs(allList) do
		if bot.kind == "bot" and bot.tagGui then
			pcall(function() bot.tagGui.Enabled = not PASS.signageHidden end)
		end
	end
	-- ④ 로비 포탈 ProximityPrompt
	for _, e in ipairs(portalList) do
		if e.prompt then pcall(function() e.prompt.Enabled = not PASS.signageHidden end) end
	end
end

--==========================================================================
-- 12. 플레이어 연결 / 캐릭터 바인딩
--==========================================================================
local function bindPlayerCharacter(c, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not root then return end

	c.character = character
	c.humanoid = humanoid
	c.root = root
	c.alive = true
	c.spectating = false
	c.hp = CONFIG.MAX_HP
	c.maxHp = CONFIG.MAX_HP
	c.deathHandled = false
	c.processedDeath = false
	c.blocking = false
	c.parryUntil = 0
	c.stunnedUntil = 0
	c.invincibleUntil = 0
	c.attack = nil
	c.comboStage = 0
	c.comboExpireAt = 0
	c.nextLightAt = 0
	c.nextHeavyAt = 0
	c.dashUntil = 0
	c.dashCdUntil = 0
	c.ultActive = false
	c.lastDamagedAt = 0
	c.lastAttacker = nil
	c.lastAttackAt = 0

	humanoid.MaxHealth = CONFIG.MAX_HP
	humanoid.Health = CONFIG.MAX_HP
	humanoid.WalkSpeed = CONFIG.BASE_WALK_SPEED
	-- 머리 위 기본 이름표 대신 우리 칭호 BillboardGui 를 깔끔하게 보여준다
	pcall(function() humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end)

	-- 우리가 스폰 위치를 만들었을 때만: 캐릭터가 너무 멀리 스폰되면 안전한 경기장 자리로 보정
	if createdArenaSpawn and c.root then
		local cur = c.root.Position
		if flat(cur - arenaSpawnRootPos).Magnitude > 30 then
			pcall(function()
				character:PivotTo(CFrame.new(arenaSpawnRootPos))
			end)
		end
	end

	attachGear(character, humanoid, PASS.has(c, "GoldenSword"))

	-- v2: 머리 위 칭호 BillboardGui (이름 + 칭호 + 연승 배지)
	attachTitleBillboard(c, character)

	-- v3: 👑 VIP 검투사 패스 → 황금빛 오라

	-- v2: 경기 중 부활 처리 — 탈락자는 관전자, 살아있는 참가자는 자기 팀 스폰으로
	if c.inMatch and matchPhase == "fighting" then
		if matchEliminated[c.player] or c.eliminated then
			c.spectating = true
			c.alive = false
			c.hp = 0
			pcall(function() character:PivotTo(CFrame.new(arenaSpawnRootPos)) end)
			if humanoid then humanoid.WalkSpeed = CONFIG.BASE_WALK_SPEED end
		elseif c.matchSpawnCF then
			c.hp = CONFIG.MAX_HP
			humanoid.Health = CONFIG.MAX_HP
			pcall(function() character:PivotTo(c.matchSpawnCF) end)
		end
	end

	humanoid.Died:Connect(function()
		onHumanoidDied(c)
	end)

	fireState(c)
	sendTo(c, { type = "welcome" })
end

local function onCharacterAdded(c, character)
	local ok, err = pcall(function()
		bindPlayerCharacter(c, character)
	end)
	if not ok then
		warn("[Colosseum] 캐릭터 바인딩 오류: " .. tostring(err))
	end
end

local function onPlayerAdded(player)
	if playerCombatants[player] then return end
	local profile = loadProfile(player)
	local c = {
		kind = "player",
		id = "p_" .. tostring(player.UserId),
		player = player,
		name = player.Name,
		displayName = player.DisplayName or player.Name,
		hp = CONFIG.MAX_HP,
		maxHp = CONFIG.MAX_HP,
		alive = false,
		deathHandled = true,
		blocking = false,
		parryUntil = 0,
		stunnedUntil = 0,
		invincibleUntil = 0,
		dashUntil = 0,
		dashCdUntil = 0,
		attack = nil,
		comboStage = 0,
		comboExpireAt = 0,
		nextLightAt = 0,
		nextHeavyAt = 0,
		ult = 0,
		kills = profile.kills or 0,
		gold = profile.gold or 0,
		streak = 0,
		bestStreak = profile.bestStreak or 0,
		ultActive = false,
		lastDamagedAt = 0,
		lastAttacker = nil,
		lastAttackAt = 0,
		-- v2
		userId = player.UserId,
		wins = profile.wins or 0,
		losses = profile.losses or 0,
		winStreak = profile.winStreak or 0,
		bestWinStreak = profile.bestWinStreak or 0,
		seasonPoints = profile.seasonPoints or 0,
		seasonId = profile.seasonId or seasonId,
		inMatch = false,
		team = nil,
		spectating = false,
		seasonPlayed = false,
		eliminated = false,
		matchSpawnCF = nil,
		titleGui = nil,
	}
	playerCombatants[player] = c
	playerLang[player] = "ko"
	PASS.players[player] = { VIP = false, DoubleGold = false, GoldenSword = false }
	-- v3: 실제 게임패스(숫자 ID) 보유 여부 확인 — pcall 안전 (스튜디오/미게시에서도 에러 0)
	PASS.refreshOwnership(player)
	addToAll(c)
	syncAttributes(c)
	PASS.applyEffects(c)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(c, character)
	end)
	player.CharacterRemoving:Connect(function(oldChar)
		if c.character == oldChar then
			c.blocking = false
			c.parryUntil = 0
			c.attack = nil
		end
	end)

	if player.Character then
		task.spawn(function()
			onCharacterAdded(c, player.Character)
		end)
	end
	-- 첫 스폰 전에도 HUD 가 기본값으로 뜨도록 한 번 보내둔다 (+ v2 랭킹 첫 전송)
	task.spawn(function()
		task.wait(0.5)
		fireState(c)
		pcall(function()
			if player.Parent ~= nil or playerCombatants[player] == c then
				RankingRemote:FireClient(player, buildRankingPayload(player))
			end
		end)
	end)
end

local function onPlayerRemoving(player)
	local c = playerCombatants[player]
	if not c then return end
	pcall(handlePlayerLeaveMatch, c)
	saveProfile(player)
	playerCombatants[player] = nil
	PASS.players[player] = nil
	removeFromAll(c)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

--==========================================================================
-- 13. 클라이언트 입력 처리
--==========================================================================
local ACTION_HANDLERS = {
	light = function(c) startAttack(c, "light") end,
	heavy = function(c) startAttack(c, "heavy") end,
	block = function(c) setBlocking(c, true) end,
	unblock = function(c) setBlocking(c, false) end,
	dash = function(c, a) tryDash(c, a) end,
	ult = function(c) tryUlt(c) end,
	hello = function(c) fireState(c) end,
	ping = function(c) fireState(c) end,
	-- v2: 매칭 / 랭킹 / 언어
	queue_join = function(c, a)
		if type(a) == "string" and queues[a] then joinQueue(c, a) end
	end,
	queue_leave = function(c, a)
		leaveQueue(c, (type(a) == "string" and a) or nil)
	end,
	queue_toggle = function(c, a)
		if type(a) == "string" and queues[a] then
			if c.player and playerQueueMode[c.player] == a then
				leaveQueue(c, a)
			else
				joinQueue(c, a)
			end
		end
	end,
	bot_duel = function(c) startBotDuel(c) end,
	set_lang = function(c, a)
		if c.player and (a == "en" or a == "ko") then
			playerLang[c.player] = a
			refreshAllTitleBillboards()
			updatePortalTexts()
			fireState(c)
		end
	end,
	get_ranking = function(c)
		pcall(refreshRanking, false, false)
		if c.player then
			pcall(function() RankingRemote:FireClient(c.player, buildRankingPayload(c.player)) end)
		end
	end,
	-- v3: 💎 로벅스 게임패스 상점
	pass_buy = function(c, a)
		if type(a) == "string" then PASS.buy(c, a) end
	end,
	pass_test_toggle = function(c, a)
		if type(a) == "string" then PASS.toggleTest(c, a) end
	end,
	pass_refresh = function(c)
		if c.player then
			PASS.refreshOwnership(c.player)
			PASS.applyEffects(c)
		end
	end,
}

ActionRemote.OnServerEvent:Connect(function(player, action, a)
	local c = playerCombatants[player]
	if not c then return end
	if type(action) ~= "string" then return end
	local handler = ACTION_HANDLERS[action]
	if handler then
		local ok, err = pcall(handler, c, a)
		if not ok then
			warn("[Colosseum] 액션 오류 (" .. action .. "): " .. tostring(err))
		end
	end
end)

--==========================================================================
-- 14. 메인 서버 루프 (전투 틱 · 봇 AI · 재생 · 상태 전송)
--==========================================================================
local lastBroadcastAt = 0
local lastBotAnimAt = 0

local function serverTick(dt)
	local t = now()

	-- ① 공격 판정 / 공격 종료
	for _, c in ipairs(allList) do
		if c.alive and c.attack then
			local atk = c.attack
			if not atk.resolved and t >= atk.resolveAt then
				atk.resolved = true
				if c.kind == "bot" then
					hideTelegraph(c)
				end
				resolveAttackHit(c, atk.kind, atk.stage)
				refreshBotTag(c)
			end
			if c.attack == atk and t >= atk.endAt then
				c.attack = nil
				if c.kind == "bot" then
					refreshSpeed(c)
					botAfterAttack(c, t)
				end
			end
		end

		-- ② 기절 종료 복구
		if c.alive and c.stunWasActive and t >= c.stunnedUntil then
			c.stunWasActive = false
			refreshSpeed(c)
			if c.kind == "bot" then refreshBotTag(c) end
			fireState(c)
		end
		if c.alive and t < c.stunnedUntil then
			c.stunWasActive = true
		end

		-- ③ 체력 자연 회복 (5초 동안 피격이 없으면 초당 7)
		if c.alive and c.hp > 0 and c.hp < c.maxHp and (t - (c.lastDamagedAt or 0)) >= CONFIG.REGEN_DELAY then
			c.hp = math.min(c.maxHp, c.hp + CONFIG.REGEN_RATE * dt)
			if c.humanoid then c.humanoid.Health = c.hp end
			if c.kind == "bot" and c.hpFill then
				c.hpFill.Size = UDim2.new(math.clamp(c.hp / c.maxHp, 0, 1), 0, 1, 0)
			end
		end

		-- ④ 궁극기 처리
		if c.ultActive then
			processUlt(c, t)
		end
	end

	-- ⑤ 봇 AI / 경고 글로우 끄기 / 리스폰
	for _, bot in ipairs(botCombatants) do
		if bot.alive then
			if bot.glow and bot.glowOffAt and t >= bot.glowOffAt then
				bot.glow.Transparency = 1
				bot.glowOffAt = nil
			end
			botAI(bot, t)
		elseif bot.pendingRespawnAt and t >= bot.pendingRespawnAt then
			respawnBot(bot)
		end
	end

	-- ⑤-b v2: 1v1 봇 결투 봇 AI
	if matchDuelBot and matchDuelBot.alive then
		if matchDuelBot.glow and matchDuelBot.glowOffAt and t >= matchDuelBot.glowOffAt then
			matchDuelBot.glow.Transparency = 1
			matchDuelBot.glowOffAt = nil
		end
		botAI(matchDuelBot, t)
	end

	-- ⑥ 상태 스냅샷 10Hz 전송 (플레이어)
	if t - (lastBroadcastAt or 0) >= CONFIG.STATE_INTERVAL then
		lastBroadcastAt = t
		for _, c in ipairs(allList) do
			if c.kind == "player" and c.alive then
				fireState(c)
			end
		end
	end

	-- ⑦ 봇 포즈 애니메이션 (약 20Hz)
	if t - (lastBotAnimAt or 0) >= 0.05 then
		lastBotAnimAt = t
		for _, bot in ipairs(botCombatants) do
			if bot.alive then
				animateBot(bot, t)
			end
		end
		if matchDuelBot and matchDuelBot.alive then
			animateBot(matchDuelBot, t)
		end
	end

	-- ⑧ v2: 매칭 진행 루프 (카운트다운 → 경기 → 결과 → 로비 복귀)
	if matchPhase ~= "idle" then
		local okMatch, errMatch = pcall(matchTick, t)
		if not okMatch then
			warn("[Colosseum] 매칭 틱 오류: " .. tostring(errMatch))
		end
	end

	-- ⑨ v2: 시즌(연월) 변경 감지 → 시즌 포인트 자동 리셋
	checkSeasonRollover(t)
end

--==========================================================================
-- 15. 시작!
--==========================================================================
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		onPlayerAdded(p)
	end)
end

spawnAllBots()

-- 자동 저장 (60초마다)
task.spawn(function()
	while true do
		task.wait(60)
		for _, p in ipairs(Players:GetPlayers()) do
			saveProfile(p)
		end
	end
end)

-- 메인 루프
local tickErrors = 0
task.spawn(function()
	while true do
		local dt = task.wait(0.02)
		if type(dt) ~= "number" or dt <= 0 or dt > 0.5 then dt = 0.02 end
		local ok, err = pcall(serverTick, dt)
		if not ok then
			tickErrors = tickErrors + 1
			if tickErrors <= 5 then
				warn("[Colosseum] 서버 틱 오류: " .. tostring(err))
			end
		end
	end
end)

game:BindToClose(function()
	for _, p in ipairs(Players:GetPlayers()) do
		saveProfile(p)
	end
end)
