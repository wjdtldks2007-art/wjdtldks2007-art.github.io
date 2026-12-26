--[[
	⚔️ COLOSSEUM ARENA — 콜로세움 검투사 아레나 (서버 스크립트)
	──────────────────────────────────────────────────────────────────────────
	설치: Roblox Studio → ServerScriptService 에 Script(스크립트) 1개 만들어서
	      이 코드를 통째로 붙여넣고, 이름을 "ColosseumServer" 로 하면 끝.

	■ 사용자가 직접 만든 콜로세움 맵 / 스카이박스 / SpawnLocation 은 절대 건드리지 않는다.
	  (이 스크립트는 전투 · 무기 · 패링 · 궁극기 · 연습 봇 · 킬/골드 저장 · HUD 신호만 담당)
	■ 조작: 좌클릭 3연타 베기 | 우클릭 강공(가드 브레이크) | F 막기/완벽 패링 | Q/Shift 대시 | X 궁극기
	■ 궁극기: 황금 일섬 / 검투사의 분노 — 5연속 참격(9×5) + 마무리 폭발(10) = 총 55 데미지
	■ 연습 봇(GladiatorBot) 2기 자동 스폰: 예비 동작(빨강/주황 글로우) 후 공격 → 패링 연습용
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

	-- 연습용 검투사 봇 (GladiatorBot)
	BOT_COUNT = 2,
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
local ActionRemote = makeRemote("Action") -- 클라이언트 → 서버 (조작 입력)
local StateRemote = makeRemote("State")   -- 서버 → 클라이언트 (내 HUD 상태 스냅샷)
local FxRemote = makeRemote("Fx")         -- 서버 → 클라이언트 (이펙트/팝업/카메라 쉐이크)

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

local function attachGear(character, humanoid)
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
	local handY = (rigType == "R15") and -0.05 or -0.75

	-- ── 글라디우스 검 (오른손) ── 검날 방향 = -Z
	local S = rightHand.CFrame * CFrame.new(0, handY, -0.12)
	local swordParts = {}
	local grip = gearPart("Grip", Vector3.new(0.17, 0.17, 0.8), S * CFrame.new(0, 0, 0.12), LEATHER, Enum.Material.Leather, gear)
	local pommel = gearPart("Pommel", Vector3.new(0.3, 0.3, 0.24), S * CFrame.new(0, 0, 0.62), GOLD, Enum.Material.Foil, gear)
	local guard = gearPart("Guard", Vector3.new(0.74, 0.24, 0.16), S * CFrame.new(0, 0, -0.3), GOLD, Enum.Material.Foil, gear)
	local blade = gearPart("Blade", Vector3.new(0.2, 0.09, 2.3), S * CFrame.new(0, 0, -1.52), STEEL, Enum.Material.Metal, gear)
	local tip = gearPart("BladeTip", Vector3.new(0.14, 0.07, 0.42), S * CFrame.new(0, 0, -2.86), STEEL, Enum.Material.Metal, gear)
	local rune = gearPart("GoldenFuller", Vector3.new(0.065, 0.11, 1.9), S * CFrame.new(0, 0, -1.5), GLOW_GOLD, Enum.Material.Neon, gear, 0.3)
	swordParts = { grip, pommel, guard, blade, tip, rune }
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

local function getEnemies(c)
	local out = {}
	for _, o in ipairs(allList) do
		if o ~= c and o.alive and o.character and o.root and o.hp > 0 then
			if c.kind == "bot" then
				if o.kind == "player" then out[#out + 1] = o end
			else
				out[#out + 1] = o -- 플레이어는 봇 + 다른 플레이어 모두 타격 가능 (PvP 아레나)
			end
		end
	end
	return out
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
do
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore("ColosseumArena_v1")
	end)
	if ok and store then profileStore = store end
end

local saveDebounce = {}
local lastSaveError = nil

local function loadProfile(player)
	local data = nil
	if profileStore then
		local ok, res = pcall(function()
			return profileStore:GetAsync("p_" .. tostring(player.UserId))
		end)
		if ok and type(res) == "table" then
			data = res
		end
	end
	data = data or {}
	return {
		kills = tonumber(data.kills) or 0,
		gold = tonumber(data.gold) or 0,
		bestStreak = tonumber(data.bestStreak) or 0,
	}
end

local function saveProfile(player)
	local c = playerCombatants[player]
	if not c or not profileStore then return end
	local payload = { kills = c.kills or 0, gold = c.gold or 0, bestStreak = c.bestStreak or 0 }
	local ok, err = pcall(function()
		profileStore:SetAsync("p_" .. tostring(player.UserId), payload)
	end)
	if not ok then
		lastSaveError = tostring(err)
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
		if o.kind == "player" and o.alive and o.root and o.root.Parent ~= nil then
			local d = flat(o.root.Position - bp).Magnitude
			if d < bestDist then
				bestDist = d
				best = o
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

	-- 우리가 스폰 위치를 만들었을 때만: 캐릭터가 너무 멀리 스폰되면 안전한 경기장 자리로 보정
	if createdArenaSpawn and c.root then
		local cur = c.root.Position
		if flat(cur - arenaSpawnRootPos).Magnitude > 30 then
			pcall(function()
				character:PivotTo(CFrame.new(arenaSpawnRootPos))
			end)
		end
	end

	attachGear(character, humanoid)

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
	}
	playerCombatants[player] = c
	addToAll(c)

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
	-- 첫 스폰 전에도 HUD 가 기본값으로 뜨도록 한 번 보내둔다
	task.spawn(function()
		task.wait(0.5)
		fireState(c)
	end)
end

local function onPlayerRemoving(player)
	local c = playerCombatants[player]
	if not c then return end
	saveProfile(player)
	playerCombatants[player] = nil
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
	end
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
