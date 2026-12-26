-- ╔══════════════════════════════════════════════════════════════════════╗
-- ║  위험구역 파밍 & 약탈전 — ① 서버 스크립트 (게임 규칙 전부 여기!)        ║
-- ║  붙여넣는 곳 : Explorer → ServerScriptService → Script 하나            ║
-- ║  (종류는 꼭 'Script' ! LocalScript 가 아니에요)                        ║
-- ╚══════════════════════════════════════════════════════════════════════╝
--
--  [이 스크립트가 하는 일]
--   1. Workspace 의 SafeZone / DangerZone 파트를 읽어서 "지금 안전구역인지 위험구역인지" 판정
--   2. 위험구역에 전리품(코인·보석·황금 유물)을 주기적으로 스폰 → 가까이 가면 가방에 자동으로 담김
--   3. 위험구역에 들어가면 '약탈용 검'을 주고, 위험구역 안에서만 PvP(서로 공격) 가능
--   4. 쓰러지면 가방에 든 미정산 전리품을 바닥에 떨어뜨림
--   5. 안전구역으로 살아서 돌아오면 가방을 자동 정산 → 보유 코인(Cash) + leaderstats + DataStore 저장
--   6. 화면(HUD)에 보여 줄 값들을 player 의 Attribute 로 올려 보냄 (클라이언트 스크립트가 읽음)
--
--  [Workspace 에 필요한 것] — 이름은 대소문자·철자까지 똑같이, Workspace 바로 아래에!
--   • SafeZone   (Part)   : 안전구역 바닥 (초록)
--   • DangerZone (Part)   : 위험구역 바닥 (빨강)
--   • LootSpawns (Folder) : 전리품이 생길 자리 표시용 Part 들을 넣는 폴더
--                           (폴더가 없거나 비어 있으면 위험구역 안에 자동으로 랜덤 스폰돼요)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Workspace = workspace

-- ══════════════════════════════════════════════════════════════════════
-- ⚙️ 1. 설정값 — 여기 숫자만 바꾸면 게임 밸런스가 바뀝니다
-- ══════════════════════════════════════════════════════════════════════
local MAX_BAG_SLOTS         = 10    -- 기본 가방 칸 수 (HUD 에 "3 / 10" 으로 표시)
local PICKUP_RADIUS         = 6     -- 이 거리(스터드) 안으로 오면 자동으로 줍기
local LOOT_SPAWN_INTERVAL   = 3     -- 몇 초마다 전리품을 새로 뽑을지
local LOOT_PER_SPAWN_TICK   = 2     -- 한 번 뽑을 때 몇 개나 생길지
local MAX_LOOT_ON_FIELD     = 24    -- 바닥에 동시에 존재할 수 있는 전리품 최대 개수
local DROPPED_LOOT_LIFETIME = 120   -- 죽어서 떨어진 전리품이 사라지기까지 걸리는 시간(초)

local ATTACK_RANGE          = 9     -- 검 공격이 닿는 거리(스터드)
local ATTACK_DAMAGE         = 22    -- 검 1방 데미지 (체력 100 → 5방에 쓰러짐)
local ATTACK_COOLDOWN       = 0.6   -- 검 공격 쿨다운(초)
local DASH_COOLDOWN         = 2.5   -- 대시 쿨다운(초) — 클라이언트가 이 값을 읽어요

local RESPAWN_TIME          = 3     -- 죽은 뒤 다시 살아나기까지(초)

-- 전리품 종류 (Value = 정산되는 코인, Weight = 나올 확률 가중치, Shape·Size = 생김새)
local LOOT_TYPES = {
	{ Key = "coin",  Name = "코인",      Value = 10,  Weight = 60, Color = Color3.fromRGB(255, 200, 40),  Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 2.0, 2.0) },
	{ Key = "gem",   Name = "보석",      Value = 50,  Weight = 30, Color = Color3.fromRGB(80, 210, 255),  Shape = Enum.PartType.Ball,     Size = Vector3.new(1.6, 1.6, 1.6) },
	{ Key = "relic", Name = "황금 유물", Value = 200, Weight = 10, Color = Color3.fromRGB(255, 90, 200),  Shape = Enum.PartType.Block,    Size = Vector3.new(1.8, 1.8, 1.8) },
}
local LOOT_TYPE_BY_KEY = {}
local TOTAL_WEIGHT = 0
for _, lootType in ipairs(LOOT_TYPES) do
	LOOT_TYPE_BY_KEY[lootType.Key] = lootType
	TOTAL_WEIGHT = TOTAL_WEIGHT + lootType.Weight
end

local SWORD_NAME = "약탈용 검"

-- ══════════════════════════════════════════════════════════════════════
-- 📡 2. RemoteEvent 3개를 코드로 자동 생성 (직접 만들 필요 없음!)
--   DZ_Attack : 클라이언트 → 서버 (공격 요청)
--   DZ_Notify : 서버 → 클라이언트 (화면에 잠깐 뜨는 메시지)
--   DZ_Swing  : 서버 → 클라이언트 (공격이 맞았는지 알려 줌)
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

-- ══════════════════════════════════════════════════════════════════════
-- 🧰 3. 작은 도우미 함수들
-- ══════════════════════════════════════════════════════════════════════
-- 12345 → "12,345" 로 보기 좋게
local function formatNumber(amount)
	local text = tostring(math.floor(tonumber(amount) or 0))
	local grouped = string.gsub(string.reverse(text), "(%d%d%d)", "%1,")
	return (string.gsub(string.reverse(grouped), "^,", ""))
end

-- 플레이어 화면에 메시지 띄우기 (kind = "info" | "good" | "warn" | "bad")
local function notify(player, message, kind)
	NotifyRemote:FireClient(player, message, kind or "info")
end

-- ══════════════════════════════════════════════════════════════════════
-- 💾 4. DataStore (보유 코인 저장) — Studio 에서 저장 기능이 꺼져 있어도 게임은 정상 동작!
-- ══════════════════════════════════════════════════════════════════════
local okStore, cashStoreOrErr = pcall(function()
	return DataStoreService:GetDataStore("DangerZoneCash_v1")
end)
local cashStore = okStore and cashStoreOrErr or nil
if not okStore then
	warn("[위험구역] 아직 게시(Publish) 전이라 저장 기능(DataStore) 없이 테스트 모드로 실행해요:", cashStoreOrErr)
end

local Bags = {}             -- [player] = { { Key = "coin", Value = 10 }, ... } 가방 속 미정산 전리품
local Cash = {}             -- [player] = 보유 코인 숫자
local DataLoaded = {}       -- [player] = DataStore 불러오기를 시도했는지
local DataOk = {}           -- [player] = DataStore 를 쓸 수 있는지 (불러오기 성공 여부)
local ZoneStates = {}       -- [player] = "safe" | "danger" | "outside"
local LastAttack = {}       -- [player] = 마지막 공격 시각 (서버 쿨다운용)
local LastBagFullWarn = {}  -- [player] = 마지막 "가방 가득" 안내 시각
local ActiveLoot = {}       -- [Part] = { Type = lootType, BasePos = Vector3, Spin = number, ExpiresAt = number? }

local function setupLeaderstats(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local cashValue = Instance.new("IntValue")
	cashValue.Name = "Cash"
	cashValue.Value = 0
	cashValue.Parent = leaderstats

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

local function saveCash(player)
	if not cashStore or not DataLoaded[player] or not DataOk[player] then
		return
	end
	local amount = Cash[player] or 0
	local ok, err = pcall(function()
		cashStore:SetAsync("cash_" .. tostring(player.UserId), amount)
	end)
	if not ok then
		warn("[위험구역] 저장 실패:", err)
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🛒 5. [게임패스 붙이는 곳] — 나중에 2단계에서 현질 상품을 붙일 자리!
--    지금은 기본값만 돌려주고, 게임패스를 만들면 이 함수들만 고치면 됩니다.
-- ══════════════════════════════════════════════════════════════════════
-- ★★★ [게임패스 붙이는 곳 ①] 가방 2배 게임패스 ★★★
--   예시)
--     local MarketplaceService = game:GetService("MarketplaceService")
--     local GAMEPASS_BAG_2X = 000000000   -- 게임패스 ID
--     if MarketplaceService:UserOwnsGamePassAsync(player.UserId, GAMEPASS_BAG_2X) then
--         return MAX_BAG_SLOTS * 2
--     end
local function getBagCapacity(player)
	return MAX_BAG_SLOTS
end

-- ★★★ [게임패스 붙이는 곳 ②] 코인 2배 게임패스 ★★★
--   정산할 때 이 배수를 곱합니다. 게임패스를 산 사람은 return 2
local function getCashMultiplier(player)
	return 1
end

-- ★★★ [게임패스 붙이는 곳 ③] 사망 시 아이템 보호권 ★★★
--   쓰러졌을 때 '가장 비싼 아이템 N개'는 안 떨어뜨리고 가방에 남겨 줍니다.
--   지금은 0개(전부 떨어짐). 보호권 상품이 생기면 조건문으로 1을 돌려주세요.
local function getProtectedItemCount(player)
	return 0
end

-- ★★★ [게임패스 붙이는 곳 ④] 대시 쿨다운 단축 / 이속 부스트 ★★★
--   클라이언트 스크립트가 player:GetAttribute("DashCooldown") 값을 그대로 씁니다.
--   (예: return 1.2 → 대시를 두 배 자주!)
local function getDashCooldown(player)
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

-- ══════════════════════════════════════════════════════════════════════
-- 🟩🟥 7. 구역 판정 — SafeZone / DangerZone 파트의 위치·크기를 그대로 사용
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

-- ══════════════════════════════════════════════════════════════════════
-- ⚔️ 8. 약탈용 검 — 위험구역에 들어가면 지급, 나가면 회수
-- ══════════════════════════════════════════════════════════════════════
local function buildSword()
	local tool = Instance.new("Tool")
	tool.Name = SWORD_NAME
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.ToolTip = "위험구역 전용 · 클릭(또는 F)으로 공격"

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.35, 3.4, 0.35)
	handle.Color = Color3.fromRGB(255, 235, 160)
	handle.Material = Enum.Material.Neon
	handle.TopSurface = Enum.SurfaceType.Smooth
	handle.BottomSurface = Enum.SurfaceType.Smooth
	handle.Anchored = false
	handle.CanCollide = false
	handle.CanTouch = false
	handle.Massless = true
	handle.Parent = tool

	tool.Grip = CFrame.new(0, -0.9, 0)   -- 손에 잡히는 위치 (모양은 나중에 바꿔도 돼요)
	return tool
end

local function giveSword(player)
	local character = player.Character
	local backpack = player:FindFirstChild("Backpack")
	if not character or not backpack then return end
	if backpack:FindFirstChild(SWORD_NAME) or character:FindFirstChild(SWORD_NAME) then
		return
	end
	local tool = buildSword()
	tool.Parent = backpack
	-- 바로 손에 들려 주기 → 들어가자마자 클릭 한 번이면 공격!
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		pcall(function()
			humanoid:EquipTool(tool)
		end)
	end
end

local function removeSword(player)
	local character = player.Character
	if character then
		local held = character:FindFirstChild(SWORD_NAME)
		if held then held:Destroy() end
	end
	local backpack = player:FindFirstChild("Backpack")
	if backpack then
		local stored = backpack:FindFirstChild(SWORD_NAME)
		if stored then stored:Destroy() end
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 💰 9. 정산 — 안전구역으로 살아서 돌아오면 가방 속 전리품을 코인으로!
-- ══════════════════════════════════════════════════════════════════════
local function settleBag(player)
	local bag = getBag(player)
	if #bag == 0 then return end

	local itemCount = #bag
	local rawValue = getBagTotalValue(bag)
	local gained = math.floor(rawValue * getCashMultiplier(player))

	Bags[player] = {}
	Cash[player] = (Cash[player] or 0) + gained
	pushCash(player)
	pushBag(player)
	saveCash(player)

	notify(player, "정산 완료! 전리품 " .. itemCount .. "개 → +" .. formatNumber(gained) .. " 코인", "good")
end

-- ══════════════════════════════════════════════════════════════════════
-- 💎 10. 전리품(Loot) 만들기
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
	part.Parent = getLootFolder()

	-- 머리 위에 "코인  10" 같은 이름표를 띄움
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(130, 42)
	billboard.StudsOffset = Vector3.new(0, 2.2, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = part
	billboard.Parent = part

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.35
	label.Text = lootType.Name .. "  " .. tostring(lootType.Value)
	label.Parent = billboard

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

local function randomPointInDangerZone(dangerZone)
	local halfSize = dangerZone.Size * 0.5
	local offset = Vector3.new(
		(math.random() - 0.5) * halfSize.X * 1.6,
		halfSize.Y + 1.8,
		(math.random() - 0.5) * halfSize.Z * 1.6
	)
	return (dangerZone.CFrame * CFrame.new(offset)).Position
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

	local markers = getLootMarkers()
	local freeMarkers = {}
	for _, marker in ipairs(markers) do
		if isInsideZone(dangerZone, marker.Position) then
			local markerPos = marker.Position + Vector3.new(0, 1.7, 0)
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
-- 💀 11. 쓰러졌을 때 — 가방 속 미정산 전리품을 바닥에 떨어뜨림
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
		notify(player, "쓰러졌어요! 가방의 전리품 " .. #dropped .. "개(" .. formatNumber(droppedValue) .. " 코인)를 바닥에 떨어뜨렸어요.", "bad")
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🔄 12. 구역 판정 + 전환 처리 (0.12초마다 호출)
-- ══════════════════════════════════════════════════════════════════════
local function updateZones()
	local safeZone = getZonePart("SafeZone")
	local dangerZone = getZonePart("DangerZone")

	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")

		if humanoid and root and humanoid.Health > 0 then
			local newZone = "outside"
			if isInsideZone(dangerZone, root.Position) then
				newZone = "danger"
			elseif isInsideZone(safeZone, root.Position) then
				newZone = "safe"
			end

			local oldZone = ZoneStates[player]
			if newZone ~= oldZone then
				ZoneStates[player] = newZone
				player:SetAttribute("Zone", newZone)

				if newZone == "danger" then
					giveSword(player)
					notify(player, "위험구역 진입! 이제 다른 플레이어를 공격할 수 있어요.", "warn")
				else
					removeSword(player)
					if newZone == "safe" then
						settleBag(player)   -- 가방이 비어 있으면 아무 일도 안 함
					end
				end
			end
		end
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🖱 13. 공격 요청 처리 — 서버가 거리·방향·쿨다운을 직접 검사 (치트 방지)
-- ══════════════════════════════════════════════════════════════════════
local function onAttackRequest(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then return end

	-- 위험구역 안에서만 PvP 가능!
	if ZoneStates[player] ~= "danger" then return end

	local now = os.clock()
	if now - (LastAttack[player] or 0) < ATTACK_COOLDOWN then return end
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
				if flatDistance <= ATTACK_RANGE and math.abs(offset.Y) <= 6 then
					-- 앞쪽 반원(180도) 안에 있는 상대만 맞음
					local isInFront = true
					if flatDistance > 0.05 then
						isInFront = flatOffset.Unit:Dot(lookFlat) > 0
					end
					if isInFront then
						otherHumanoid:TakeDamage(ATTACK_DAMAGE)
						hitCount = hitCount + 1
						hitName = other.DisplayName
					end
				end
			end
		end
	end

	SwingRemote:FireClient(player, hitName, ATTACK_DAMAGE)

	if hitCount > 0 then
		-- [나중에 확장] 킬 보상, 처치 수 기록 등을 붙이고 싶으면 여기에!
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 🎒 14. 전리품 줍기 처리 (0.1초마다 호출)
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
			else
				-- 가방이 꽉 찬 사람이 바로 옆에 있으면 2초에 한 번만 알려 줌
				for player, info in pairs(collectors) do
					if #info.Bag >= info.Capacity and (info.Position - lootPosition).Magnitude <= PICKUP_RADIUS then
						if now - (LastBagFullWarn[player] or 0) > 2 then
							LastBagFullWarn[player] = now
							notify(player, "가방이 가득 찼어요! 안전구역으로 돌아가 정산하세요.", "warn")
						end
						break
					end
				end
			end
		end
	end
end

-- ══════════════════════════════════════════════════════════════════════
-- 👤 15. 플레이어 입장 / 캐릭터 생성 / 퇴장
-- ══════════════════════════════════════════════════════════════════════
local function onCharacterSpawned(player, character)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if humanoid then
		humanoid.Died:Connect(function()
			dropBagOnDeath(player, character)
			ZoneStates[player] = nil
			player:SetAttribute("Zone", "outside")
		end)
	end

	-- 매번 SafeZone 한가운데 위로 리스폰 (기본 SpawnLocation 이 어디에 있든 OK)
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root then
		task.wait(0.15)
		local safeZone = getZonePart("SafeZone")
		if safeZone and character.Parent then
			local spawnCFrame = safeZone.CFrame * CFrame.new(0, safeZone.Size.Y * 0.5 + 4, 0)
			character:PivotTo(CFrame.new(spawnCFrame.Position))
		end
	end
end

local function onPlayerAdded(player)
	Bags[player] = {}
	Cash[player] = 0
	DataLoaded[player] = false
	DataOk[player] = false
	ZoneStates[player] = nil

	setupLeaderstats(player)

	-- HUD 가 바로 읽을 수 있게 기본값 세팅
	player:SetAttribute("Zone", "outside")
	player:SetAttribute("BagCount", 0)
	player:SetAttribute("BagMax", getBagCapacity(player))
	player:SetAttribute("BagValue", 0)
	player:SetAttribute("Cash", 0)
	player:SetAttribute("AttackCooldown", ATTACK_COOLDOWN)
	player:SetAttribute("DashCooldown", getDashCooldown(player))

	player.CharacterAdded:Connect(function(character)
		onCharacterSpawned(player, character)
	end)

	-- DataStore 에서 보유 코인 불러오기 (실패해도 게임은 그대로 진행)
	task.spawn(function()
		local ok, result = pcall(function()
			if not cashStore then
				error("DataStore unavailable before publish")
			end
			return cashStore:GetAsync("cash_" .. tostring(player.UserId))
		end)
		DataLoaded[player] = true
		DataOk[player] = ok
		if ok then
			Cash[player] = tonumber(result) or 0
			pushCash(player)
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
					notify(player, "지난번 보유 코인 " .. formatNumber(Cash[player]) .. " 코인을 불러왔어요.", "info")
				end
			else
				notify(player, "저장 기능(DataStore)이 꺼져 있어 이번 판 기록은 저장되지 않아요. (가이드 7단계 참고)", "warn")
			end
		end

		local missing = {}
		if not getZonePart("SafeZone") then table.insert(missing, "SafeZone") end
		if not getZonePart("DangerZone") then table.insert(missing, "DangerZone") end
		if #missing > 0 then
			notify(player, "Workspace 에 " .. table.concat(missing, ", ") .. " 파트가 없어요! 가이드 2~3단계를 확인해 주세요.", "warn")
		end
	end)
end

local function onPlayerRemoving(player)
	saveCash(player)
	Bags[player] = nil
	Cash[player] = nil
	DataLoaded[player] = nil
	DataOk[player] = nil
	ZoneStates[player] = nil
	LastAttack[player] = nil
	LastBagFullWarn[player] = nil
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

-- 서버가 꺼질 때도 코인 저장
game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		saveCash(player)
	end
end)

-- ══════════════════════════════════════════════════════════════════════
-- ▶ 16. 계속 돌아가는 반복 작업들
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

-- ⑤ 보유 코인 자동 저장 (60초마다)
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do
			saveCash(player)
		end
	end
end)

print("[위험구역] 서버 스크립트 시작 완료! Workspace 에 SafeZone / DangerZone 파트가 있는지 확인하세요.")
