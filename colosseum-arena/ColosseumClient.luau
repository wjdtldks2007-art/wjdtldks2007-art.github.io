--[[
	⚔️ COLOSSEUM ARENA v3.4 — 콜로세움 검투사 아레나 (클라이언트 LocalScript)
	──────────────────────────────────────────────────────────────────────────
	설치: Roblox Studio → StarterPlayer → StarterPlayerScripts 안에
	      LocalScript 1개 만들어서 이 코드를 통째로 붙여넣고, 이름을 "ColosseumClient" 로 하면 끝.

	■ 입력: 좌클릭 3연타 베기 | 우클릭 강공(가드 브레이크) | F 막기·완벽 패링 | Q/Shift 대시 | X 궁극기
	        📱 모바일 터치 버튼 5개(⚔️ 베기 · 💥 강공 · 🛡️ 막기/패링 · ⚡ 대시 · 🌟 궁극기) · 오른쪽 아래 점프 버튼 위쪽
	        🎮 콘솔 게임패드 RT 베기 · LT 강공 · LB(L1)/B 막기/패링 · X 대시 · Y 궁극기
	■ 담당: 고대 로마풍 HUD (체력·대시 쿨·궁극기 게이지·킬/승/패/연승/골드·칭호·한/영 전환),
	        검 휘두르기·방패 들기·기절 포즈(실시간), 3D 검기 호·패링 황금 충격파·피격 스파크·데미지 숫자,
	        대시 잔상·궁극기 황금 일섬 연출·카메라 쉐이크·효과음
	■ [v2 유지]
	   ① 상단 ⚔ 경기 신청 버튼 → 1v1 / 2v2 / 3v3 대기열 참가·취소 모달 + 🤖 1v1 봇 결투 바로 시작
	   ② 상단 🏆 랭킹 버튼 → 고대 로마풍 시즌 결투 랭킹 TOP 10 모달 (내 순위 표시, DZ_ColosseumRanking 수신)
	   ③ 카운트다운 · 경기 배너(팀·남은 시간) · 승리/패배 결과 팝업 · 3연승 축하 · 칭호 승급 팝업
	■ [v3 추가]
	   ④ 매칭 결투 중(전투 중)에는 시야를 가리는 상단 간판(TopBar)과 모달을 깔끔하게 숨기고,
	      전투에 꼭 필요한 최소 HUD(내 체력·상대 체력·타이머·대시/궁 쿨다운)만 남긴다. 로비로 돌아오면 다시 표시.
	   ⑤ 상단 💎 패스 상점 버튼 → 로벅스 게임패스 상점 모달 (👑 VIP 검투사 · 💰 골드 2배 · ⚔ 전용 황금검)
	      * 실제 ID 설정 시 💎 구매 → 실제 로벅스 결제 창 / ID 0(테스트 모드)면 무료로 켜고 끄기
	      * VIP: 칭호 앞 [VIP] 황금 태그 / 골드검: 황금빛 베기·패링 이펙트 / 전투 중 [VIP] 오라는 서버가 부착
	■ [v3.1 수정]
	   ⑥ 위쪽 2줄 간판(TopBar)은 기본 숨김! 화면 왼쪽 중단의 작은 `☰ 메뉴` 버튼을 누를 때만 열리고
	      다시 누르거나 모달을 열면 깔끔하게 닫힌다. 결투 중에는 열려 있던 패널을 자동으로 닫고
	      왼쪽 메뉴 버튼도 숨긴다(로비 복귀 시 메뉴 버튼 다시 표시).
	   ⑦ 대시 잔상(spawnAfterimage)이 악세서리(왕관 등)의 MeshPart Handle 의 Shape 를 건드리다
	      나던 런타임 에러 수정 — 악세서리 파츠는 잔상에서 건너뛰고 Shape 는 Part 일 때만 복사 + pcall 보호.
	■ [v3.2 추가]
	   ⑧ 📱 모바일 터치 버튼: UserInputService.TouchEnabled(키보드+마우스 PC 제외)에서만 오른쪽 아래 자동 표시.
	      ⚔️ 베기 · 💥 강공 · 🛡️ 막기/패링(홀드) · ⚡ 대시 · 🌟 궁극기(게이지 100% 황금 강조).
	      로비에서는 반투명, 결투 중 선명, 모달·메뉴가 열리면 숨김.
	   ⑨ 🎮 콘솔 게임패드: Gamepad1~8 ButtonR2/L2/L1/B/X/Y 바인딩 + GamepadEnabled 면 하단 조작 안내 자동 전환(한/영).
	      모달을 열면 GuiService.SelectedObject 로 첫 버튼에 포커스.
	   ⑩ 반응형 스케일: 화면(ViewportSize)에 맞춰 UIScale 로 TopBar · 모달 3종 · 하단 전투 HUD · CombatHud ·
	      메뉴 버튼 · 터치 패드를 자동 축소(844×390 같은 작은 가로 화면에서도 화면 밖·겹침 없음).
	■ [v3.3 수정]
	   ⑪ 모바일 터치 감지 확실화: UserInputService.TouchEnabled == true 이면 터치 버튼 표시.
	      (iPhone/iPad 일부는 KeyboardEnabled·MouseEnabled 까지 true 로 잡혀 예전 조건이 터치 버튼을 숨겼다)
	   ⑫ 모바일 하단 전투 HUD(BottomPanel)를 왼쪽 아래 구석으로 작게(가로 약 260~290px · 0.44~0.48배) 옮기고
	      조작법 줄(KeyGuide)은 숨겨 컴팩트하게 — 화면 가운데와 오른쪽 점프/터치 버튼 영역을 가리지 않는다.
	      PC/콘솔(touchOn=false)은 하단 중앙 유지 + 살짝 슬림하게(580×130).
	   ⑬ 오른쪽 터치 패드(TouchPad)도 0.78~0.88배로 작게, 오른쪽 10px · 아래 110px 위에 배치해
	      기본 점프 버튼(약 90×90)과 절대 겹치지 않는다.
	■ [v3.4 수정]
	   ⑭ PC/콘솔(touchOn=false)일 때도 하단 전투 HUD(BottomPanel)를 왼쪽 아래 구석으로 옮기고
	      작게(0.52~0.62배 · 1280×720에서 0.62배 → 약 360×81px · Position (0,12, 1,-12)) 줄인다.
	      조작법 줄(KeyGuide)은 PC/콘솔에서 그대로 표시, 모바일은 v3.3 그대로(0.44~0.48배 · (0,10, 1,-10)).
	      → PC·모바일 모두 왼쪽 아래 구석에 작게 — 화면 가운데와 시야를 전혀 가리지 않는다.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
if not player then return end

local remotes = ReplicatedStorage:WaitForChild("ColosseumRemotes", 30)
if not remotes then return end
local ActionRemote = remotes:WaitForChild("Action", 15)
local StateRemote = remotes:WaitForChild("State", 15)
local FxRemote = remotes:WaitForChild("Fx", 15)
if not ActionRemote or not StateRemote or not FxRemote then return end
local RankingRemote = remotes:FindFirstChild("DZ_ColosseumRanking") or remotes:WaitForChild("DZ_ColosseumRanking", 10)

local playerGui = player:WaitForChild("PlayerGui", 15)
if not playerGui then return end

--==========================================================================
-- 1. 상수 (서버와 같은 타이밍)
--==========================================================================
local T = {
	LIGHT_WINDUP = 0.10,
	LIGHT_TOTAL = 0.28,
	LIGHT_CD = 0.35,
	COMBO_RESET = 1.10,
	HEAVY_WINDUP = 0.45,
	HEAVY_TOTAL = 0.90,
	HEAVY_CD = 1.10,
	DASH_CD = 2.0,
	DASH_DURATION = 0.22,
	DASH_SPEED = 78,
	ULT_DURATION = 1.0,
	ULT_CD = 0,
	PARRY_WINDOW = 0.28,
}

local GOLD = Color3.fromRGB(212, 175, 55)
local GOLD_BRIGHT = Color3.fromRGB(255, 226, 120)
local PARCHMENT = Color3.fromRGB(245, 232, 205)
local PANEL_BG = Color3.fromRGB(26, 19, 14)
local PANEL_BG2 = Color3.fromRGB(44, 32, 22)
local CRIMSON = Color3.fromRGB(160, 34, 30)
local CYAN = Color3.fromRGB(70, 200, 235)
local DARK_TEXT = Color3.fromRGB(30, 20, 12)
local BLACK = Color3.fromRGB(0, 0, 0)

--==========================================================================
-- 2. 한국어 / English 문자열
--==========================================================================
local STR = {
	ko = {
		title = "⚔ 콜로세움 검투사",
		kills = "⚔ 킬",
		streak = "🔥 연승",
		gold = "🪙 골드",
		hp_fmt = "❤ %d / %d",
		dash_name = "⚡ 대시 [Q/Shift]",
		dash_ready = "⚡ 대시 준비 완료! [Q/Shift]",
		dash_cd_fmt = "⚡ 대시 %.1f초",
		ult_name = "궁극기",
		ult_fmt = "[X] 궁극기 %d%%",
		ult_ready = "⚡ [X] 궁극기 준비 완료!! ⚡",
		guide = "좌클릭 베기  ·  우클릭 강공  ·  F 막기/패링  ·  Q/Shift 대시  ·  X 궁극기",
		lang_btn = "🌐 EN",
		combo_fmt = "연타 ×%d",
		status_stun = "💫 기절 %.1f초",
		status_block = "🛡 방어 중",
		status_invuln = "✨ 무적",
		status_ult = "⚔ 궁극기 시전!",
		death_title = "☠ 쓰러졌다...",
		death_sub = "잠시 후 콜로세움으로 부활합니다",
		-- 팝업
		parry = "⚡ 완벽 패링!",
		parry_sub = "반사 %.1f · 상대 1.3초 기절 · 궁극기 +30%%",
		parried = "⚡ 패링당했다!",
		parried_sub = "반사 피해 %.1f · 1.3초 기절",
		guardbreak = "🛡💥 가드 브레이크!",
		guardbreak_sub = "강공격으로 방패를 부쉈다!",
		guardbreak_self = "💥 방패가 깨졌다!",
		guardbreak_self_sub = "강공격에 1초 기절!",
		blocked = "🛡 방패로 막음 (-75%)",
		dodged = "✨ 회피!",
		dodged_foe = "💨 상대가 회피했다",
		kill_fmt = "⚔ 처치!  +%s 🪙",
		death = "☠ 쓰러졌다...",
		ult_cast = "⚔ 황금 일섬!",
		ult_cast_sub = "검투사의 분노 — 총 55 피해",
		ult_not_ready = "궁극기 게이지가 부족합니다",
		cant_act = "지금은 행동할 수 없습니다",
		welcome = "⚔ 콜로세움 아레나에 입장!",
		stunned = "💫 기절!",
		-- v2: 매칭
		wins = "🏆 승",
		losses = "💀 패",
		queue_btn = "⚔ 경기 신청",
		queue_in_match = "⚔ 경기 중",
		queue_cancel_fmt = "✖ 대기 취소 · %s",
		queue_modal_title = "⚔ 경기 신청",
		queue_modal_sub = "방식을 고르면 자동으로 상대를 찾아 3초 카운트다운 뒤 투기장으로 이동합니다 (최대 120초)",
		queue_mode_1v1 = "1v1 · 1:1 결투",
		queue_mode_2v2 = "2v2 · 2:2 팀전",
		queue_mode_3v3 = "3v3 · 3:3 팀전",
		queue_wait_fmt = "대기 %d / %d명",
		queue_join = "참가",
		queue_cancel = "취소",
		queue_bot_duel = "🤖 1v1 봇 결투 바로 시작",
		queue_bot_duel_sub = "혼자 스튜디오에서 바로 테스트 — 3초 뒤 결투가 시작됩니다 (승리도 기록에 반영)",
		queue_hint = "로비의 1v1 / 2v2 / 3v3 포탈에 다가가 E 를 눌러도 대기열에 들어갈 수 있어요!",
		queue_joined_fmt = "⚔ %s 대기열 참가! (%d/%d명)",
		queue_left = "대기열에서 나왔습니다",
		queue_busy = "지금은 경기 중이라 신청할 수 없습니다",
		queue_cancelled = "인원이 부족해 매칭이 취소되었습니다",
		close = "✕ 닫기",
		countdown_fmt = "⚔ %s 시작까지 %d",
		countdown_sub = "팀이 배정되었습니다 — 잠시 후 투기장으로 이동합니다",
		match_start_fmt = "⚔ %s 경기 시작!",
		match_start_sub = "상대 팀을 모두 쓰러뜨려라! ⏱ 최대 %d초",
		match_banner_fmt = "⚔ %s · %s · ⏱ %d초",
		match_result_banner = "🏁 경기 종료 — 3초 뒤 로비로 복귀합니다",
		team_a = "🔵 팀 A",
		team_b = "🔴 팀 B",
		match_win = "🏆 승리!",
		match_win_sub_fmt = "시즌 점수 +%d · 골드 +%d 🪙 · 🔥%d연승",
		match_lose = "💀 패배...",
		match_lose_sub = "위로 골드 +15 🪙 · 다음엔 이겨요!",
		match_draw = "🤝 무승부",
		match_draw_sub = "참여 골드 +15 🪙",
		match_return = "🏛 로비로 복귀했습니다",
		death_sub_match = "경기가 끝나면 로비로 돌아갑니다 (관전 중)",
		title_up = "🎖 칭호 승급!",
		title_up_sub_fmt = "'%s' 해금!",
		title_up_other_fmt = "🎖 %s 님이 '%s' 칭호를 획득!",
		title_fmt = "🎖 %s",
		streak_celebrate_fmt = "🎉 %s 님이 %d연승 달성! 🔥",
		season_fmt = "시즌 %s",
		season_change_fmt = "🏆 새 시즌 시작! (%s) — 시즌 포인트가 초기화되었습니다",
		-- v2: 랭킹
		rank_btn = "🏆 랭킹",
		rank_modal_title = "🏆 시즌 결투 랭킹",
		rank_modal_sub_fmt = "%s · TOP %d",
		rank_col_rank = "순위",
		rank_col_name = "검투사",
		rank_col_title = "칭호",
		rank_col_wl = "승 / 패",
		rank_col_streak = "연승",
		rank_col_points = "점수",
		rank_empty = "아직 기록이 없습니다.\n첫 경기를 치르고 랭킹 1위에 올라 보세요!",
		rank_loading = "랭킹을 불러오는 중...",
		rank_my_fmt = "내 순위: %d위 · %d점 (승 %d / 패 %d · 🔥%d연승)",
		rank_my_unranked = "내 순위: 아직 순위 밖 — 경기에 참가해서 점수를 쌓아 보세요!",
		rank_updated_fmt = "시즌 %s 기준 · 실시간 서버 랭킹 + OrderedDataStore",
		-- v3: 게임패스 상점
		pass_btn = "💎 패스 상점",
		pass_modal_title = "💎 로벅스 게임패스 상점",
		pass_modal_sub = "패스는 계정에 영구 적용! 테스트 모드(ID 0)인 패스는 무료로 켜고 끌 수 있어요.",
		pass_vip_name = "👑 VIP 검투사",
		pass_vip_desc = "칭호 앞 [VIP] 황금 태그 · 전용 황금빛 오라 · 매치 승리 보상 +20%",
		pass_doublegold_name = "💰 골드 2배",
		pass_doublegold_desc = "승리 · 연승 · 봇 처치 골드 보상 2배",
		pass_goldensword_name = "⚔ 전용 황금검",
		pass_goldensword_desc = "황금 검 외형 · 황금빛 베기·패링 이펙트 · 공격력 +10%",
		pass_buy = "💎 구매",
		pass_owned = "✅ 보유 중",
		pass_state_test = "🧪 테스트 모드 (ID 0)",
		pass_state_locked = "🔒 미보유",
		pass_owned_test = "✅ 테스트 ON",
		pass_test_on = "🧪 무료 테스트 켜기",
		pass_test_off = "🧪 테스트 끄기",
		pass_test_hint = "🧪 표시된 패스는 ID가 0(테스트 모드)이라 무료로 켜고 끌 수 있어요. Creator Hub에서 게임패스를 만든 뒤 서버 코드 맨 위 GAMEPASS_IDS에 숫자 ID를 넣으면 실제 로벅스 결제 창이 뜹니다.",
		pass_toggled_on_fmt = "🧪 테스트 모드: '%s' 효과 ON",
		pass_toggled_off_fmt = "🧪 테스트 모드: '%s' 효과 OFF",
		pass_purchased_fmt = "💎 '%s' 패스 구매 완료!",
		pass_purchase_cancelled = "구매가 취소되었습니다",
		pass_test_denied = "실제 게임패스가 설정된 패스는 구매해야 켜집니다",
		-- v3: 전투 최소 HUD
		combat_foe_fmt = "⚔ 상대 팀  ❤ %d / %d",
		combat_foe_single_fmt = "⚔ %s  ❤ %d / %d",
		-- v3.1: 왼쪽 미니 메뉴 버튼
		menu_btn = "☰ 메뉴",
		menu_close = "✕ 닫기",
		-- v3.2: 모바일 터치 · 콘솔 게임패드
		guide_gamepad = "RT 베기 · LT 강공 · LB 막기/패링 · X 대시 · Y 궁극기",
		guide_touch = "오른쪽 버튼: ⚔️ 베기 · 💥 강공 · 🛡️ 막기/패링 · ⚡ 대시 · 🌟 궁극기",
		touch_slash = "⚔️ 베기",
		touch_heavy = "💥 강공",
		touch_block = "🛡️ 막기/패링",
		touch_blocking = "🛡️ 막는 중",
		touch_dash = "⚡ 대시",
		touch_ult = "🌟 궁극기",
	},
	en = {
		title = "⚔ COLOSSEUM GLADIATOR",
		kills = "⚔ KILLS",
		streak = "🔥 STREAK",
		gold = "🪙 GOLD",
		hp_fmt = "❤ %d / %d",
		dash_name = "⚡ DASH [Q/Shift]",
		dash_ready = "⚡ DASH READY! [Q/Shift]",
		dash_cd_fmt = "⚡ DASH %.1fs",
		ult_name = "ULT",
		ult_fmt = "[X] ULT %d%%",
		ult_ready = "⚡ [X] ULT READY!! ⚡",
		guide = "L-Click Slash  ·  R-Click Heavy  ·  F Block/Parry  ·  Q/Shift Dash  ·  X Ultimate",
		lang_btn = "🌐 한",
		combo_fmt = "COMBO ×%d",
		status_stun = "💫 STUNNED %.1fs",
		status_block = "🛡 BLOCKING",
		status_invuln = "✨ INVINCIBLE",
		status_ult = "⚔ ULTIMATE!",
		death_title = "☠ YOU FELL...",
		death_sub = "Respawning in the Colosseum...",
		parry = "⚡ PERFECT PARRY!",
		parry_sub = "Reflect %.1f · Foe stunned 1.3s · ULT +30%%",
		parried = "⚡ PARRIED!",
		parried_sub = "Reflected %.1f · Stunned 1.3s",
		guardbreak = "🛡💥 GUARD BREAK!",
		guardbreak_sub = "Heavy blow shattered the shield!",
		guardbreak_self = "💥 SHIELD BROKEN!",
		guardbreak_self_sub = "Stunned for 1s by a heavy blow!",
		blocked = "🛡 Blocked (-75%)",
		dodged = "✨ DODGE!",
		dodged_foe = "💨 Foe dodged",
		kill_fmt = "⚔ KILL!  +%s 🪙",
		death = "☠ YOU FELL...",
		ult_cast = "⚔ GOLDEN FLASH!",
		ult_cast_sub = "Gladiator's Wrath — 55 damage",
		ult_not_ready = "Ultimate gauge is not full",
		cant_act = "You cannot act right now",
		welcome = "⚔ Welcome to the Colosseum Arena!",
		stunned = "💫 STUNNED!",
		-- v2
		wins = "🏆 WINS",
		losses = "💀 LOSSES",
		queue_btn = "⚔ FIND MATCH",
		queue_in_match = "⚔ IN MATCH",
		queue_cancel_fmt = "✖ CANCEL · %s",
		queue_modal_title = "⚔ FIND MATCH",
		queue_modal_sub = "Pick a mode — automatic matching, 3s countdown, then teleport to the arena (max 120s)",
		queue_mode_1v1 = "1v1 · Duel",
		queue_mode_2v2 = "2v2 · Team Battle",
		queue_mode_3v3 = "3v3 · Team Battle",
		queue_wait_fmt = "Waiting %d / %d",
		queue_join = "Join",
		queue_cancel = "Cancel",
		queue_bot_duel = "🤖 Start 1v1 Bot Duel Now",
		queue_bot_duel_sub = "Solo Studio test — duel starts in 3s (win counts in your record)",
		queue_hint = "Walk to a 1v1 / 2v2 / 3v3 portal in the lobby and press E to queue too!",
		queue_joined_fmt = "⚔ Joined %s queue! (%d/%d)",
		queue_left = "Left the queue",
		queue_busy = "You cannot queue right now (in a match)",
		queue_cancelled = "Not enough players — matchmaking cancelled",
		close = "✕ Close",
		countdown_fmt = "⚔ %s starts in %d",
		countdown_sub = "Teams assigned — teleporting to the arena soon",
		match_start_fmt = "⚔ %s MATCH START!",
		match_start_sub = "Defeat the enemy team! ⏱ Max %d seconds",
		match_banner_fmt = "⚔ %s · %s · ⏱ %ds",
		match_result_banner = "🏁 Match over — returning to lobby in 3s",
		team_a = "🔵 TEAM A",
		team_b = "🔴 TEAM B",
		match_win = "🏆 VICTORY!",
		match_win_sub_fmt = "Season points +%d · Gold +%d 🪙 · 🔥%d win streak",
		match_lose = "💀 DEFEAT...",
		match_lose_sub = "Consolation gold +15 🪙 — get them next time!",
		match_draw = "🤝 DRAW",
		match_draw_sub = "Participation gold +15 🪙",
		match_return = "🏛 Returned to the lobby",
		death_sub_match = "You return to the lobby when the match ends (spectating)",
		title_up = "🎖 TITLE PROMOTED!",
		title_up_sub_fmt = "'%s' unlocked!",
		title_up_other_fmt = "🎖 %s earned the '%s' title!",
		title_fmt = "🎖 %s",
		streak_celebrate_fmt = "🎉 %s hit a %d win streak! 🔥",
		season_fmt = "Season %s",
		season_change_fmt = "🏆 New season started! (%s) — season points reset",
		-- v2: ranking
		rank_btn = "🏆 RANKING",
		rank_modal_title = "🏆 SEASON DUEL RANKING",
		rank_modal_sub_fmt = "%s · TOP %d",
		rank_col_rank = "Rank",
		rank_col_name = "Gladiator",
		rank_col_title = "Title",
		rank_col_wl = "W / L",
		rank_col_streak = "Streak",
		rank_col_points = "Points",
		rank_empty = "No records yet.\nPlay your first match and claim rank #1!",
		rank_loading = "Loading ranking...",
		rank_my_fmt = "My rank: #%d · %d pts (Wins %d / Losses %d · 🔥%d streak)",
		rank_my_unranked = "My rank: unranked — join a match and earn points!",
		rank_updated_fmt = "Season %s · live server ranking + OrderedDataStore",
		-- v3: pass shop
		pass_btn = "💎 PASS SHOP",
		pass_modal_title = "💎 ROBUX GAMEPASS SHOP",
		pass_modal_sub = "Passes stay on your account forever! Passes in test mode (ID 0) can be toggled free.",
		pass_vip_name = "👑 VIP Gladiator",
		pass_vip_desc = "Golden [VIP] tag · exclusive golden aura · +20% match win rewards",
		pass_doublegold_name = "💰 Double Gold",
		pass_doublegold_desc = "2× gold from wins, win streaks, and bot kills",
		pass_goldensword_name = "⚔ Golden Sword",
		pass_goldensword_desc = "Golden blade look · golden slash & parry FX · +10% attack",
		pass_buy = "💎 BUY",
		pass_owned = "✅ OWNED",
		pass_state_test = "🧪 Test mode (ID 0)",
		pass_state_locked = "🔒 Locked",
		pass_owned_test = "✅ Test ON",
		pass_test_on = "🧪 Free test ON",
		pass_test_off = "🧪 Test OFF",
		pass_test_hint = "🧪 Passes marked as test mode have ID 0 and can be toggled free. After creating passes on Creator Hub, paste the numeric IDs into GAMEPASS_IDS at the top of the server script to open the real Robux purchase window.",
		pass_toggled_on_fmt = "🧪 Test mode: '%s' effect ON",
		pass_toggled_off_fmt = "🧪 Test mode: '%s' effect OFF",
		pass_purchased_fmt = "💎 Purchased the '%s' pass!",
		pass_purchase_cancelled = "Purchase cancelled",
		pass_test_denied = "This pass has a real gamepass ID — purchase it to activate",
		-- v3: minimal combat HUD
		combat_foe_fmt = "⚔ ENEMY TEAM  ❤ %d / %d",
		combat_foe_single_fmt = "⚔ %s  ❤ %d / %d",
		-- v3.1: left mini menu button
		menu_btn = "☰ MENU",
		menu_close = "✕ CLOSE",
		-- v3.2: mobile touch · console gamepad
		guide_gamepad = "RT Slash · LT Heavy · LB Block/Parry · X Dash · Y Ultimate",
		guide_touch = "On-screen buttons: ⚔️ Slash · 💥 Heavy · 🛡️ Block/Parry · ⚡ Dash · 🌟 Ultimate",
		touch_slash = "⚔️ Slash",
		touch_heavy = "💥 Heavy",
		touch_block = "🛡️ Block/Parry",
		touch_blocking = "🛡️ Blocking",
		touch_dash = "⚡ Dash",
		touch_ult = "🌟 Ult",
	},
}

local lang = "ko"
local function L(key)
	local t = STR[lang]
	if t then
		local v = t[key]
		if v ~= nil then return v end
	end
	local k = STR.ko
	return (k and k[key]) or tostring(key)
end

-- v2: 검투사 칭호 6단계 (서버 TITLES 와 같은 순서)
local TITLE_NAMES = {
	{ ko = "초보 검투사", en = "Novice Gladiator" },
	{ ko = "투기장의 도전자", en = "Arena Challenger" },
	{ ko = "피의 검투사", en = "Blood Gladiator" },
	{ ko = "백전노장", en = "Iron Veteran" },
	{ ko = "콜로세움의 패왕", en = "Colosseum Overlord" },
	{ ko = "전설의 챔피언", en = "Legendary Champion" },
}
local function titleName(tier)
	local t = TITLE_NAMES[tier] or TITLE_NAMES[1]
	if lang == "en" then return t.en end
	return t.ko
end
local MODE_ORDER = { "1v1", "2v2", "3v3" }
local MODE_NEED = { ["1v1"] = 2, ["2v2"] = 4, ["3v3"] = 6 }
local MODE_LABEL_KEY = { ["1v1"] = "queue_mode_1v1", ["2v2"] = "queue_mode_2v2", ["3v3"] = "queue_mode_3v3" }

local BIG_KEYS = {
	parry = true, parried = true, guardbreak = true, guardbreak_self = true,
	ult_cast = true, death = true, ult_not_ready = true, cant_act = true,
}
local POPUP_COLORS = {
	parry = GOLD_BRIGHT, parried = Color3.fromRGB(255, 130, 110),
	guardbreak = Color3.fromRGB(255, 170, 60), guardbreak_self = Color3.fromRGB(255, 110, 70),
	blocked = Color3.fromRGB(140, 200, 255), dodged = Color3.fromRGB(170, 240, 255),
	dodged_foe = Color3.fromRGB(200, 220, 230), parried = Color3.fromRGB(255, 130, 110),
	kill = GOLD_BRIGHT, death = Color3.fromRGB(255, 90, 80), ult_cast = GOLD_BRIGHT,
	ult_not_ready = Color3.fromRGB(200, 190, 170), cant_act = Color3.fromRGB(200, 190, 170),
	welcome = GOLD_BRIGHT, stunned = Color3.fromRGB(160, 220, 255),
}

--==========================================================================
-- 3. HUD 만들기 (고대 로마풍 — 대리석/금테/진홍)
--==========================================================================
local gui = Instance.new("ScreenGui")
gui.Name = "ColosseumHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 20
if Enum.ZIndexBehavior and Enum.ZIndexBehavior.Sibling then
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
end
gui.Parent = playerGui

local function new(className, props, parent)
	local inst = Instance.new(className)
	if props then
		for k, v in pairs(props) do
			if k ~= "Parent" then
				inst[k] = v
			end
		end
	end
	if parent then inst.Parent = parent end
	return inst
end

local function addStroke(inst, color, thickness, transparency)
	local st = Instance.new("UIStroke")
	st.Color = color or GOLD
	st.Thickness = thickness or 2
	st.Transparency = transparency or 0.1
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = inst
	return st
end
local function addCorner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = inst
	return c
end

-- ── v3.2: 반응형 스케일(UIScale) · 입력 장치 감지 도우미 ─────────────────────
local uiKit = {
	scales = {},
	state = { w = 0, h = 0, touch = false, padScale = 1, gamepad = false },
}
function uiKit.attach(inst)
	local s = Instance.new("UIScale")
	s.Name = "UIScale"
	s.Scale = 1
	s.Parent = inst
	return s
end
function uiKit.isTouch()
	-- v3.3: TouchEnabled == true 이면 터치 기기로 본다. (PC 데스크톱은 TouchEnabled 가 false 라 안전)
	-- iPhone/iPad 일부는 KeyboardEnabled·MouseEnabled 가 함께 true 로 잡혀서 예전 조건이 터치 버튼을 숨겼다.
	return UserInputService.TouchEnabled == true
end
function uiKit.isGamepad()
	return UserInputService.GamepadEnabled == true
end
function uiKit.isGamepadInput(ut)
	return ut == Enum.UserInputType.Gamepad1 or ut == Enum.UserInputType.Gamepad2
		or ut == Enum.UserInputType.Gamepad3 or ut == Enum.UserInputType.Gamepad4
		or ut == Enum.UserInputType.Gamepad5 or ut == Enum.UserInputType.Gamepad6
		or ut == Enum.UserInputType.Gamepad7 or ut == Enum.UserInputType.Gamepad8
end
function uiKit.guideKey()
	if UserInputService.GamepadEnabled == true then return "guide_gamepad" end
	if uiKit.isTouch() then return "guide_touch" end
	return "guide"
end
function uiKit.focus(btn)
	-- 콘솔/패드: 모달을 열면 첫 버튼에 포커스, 닫으면 해제 (GuiService.SelectedObject)
	pcall(function()
		if GuiService then GuiService.SelectedObject = btn end
	end)
end

-- ── 상단 바: 킬 / 승 / 패 / 연승 / 골드 + 칭호 + 경기 신청 / 랭킹 / 언어 버튼 ──
-- v3.1: 기본은 숨김(Visible = false). 왼쪽 작은 ☰ 메뉴 버튼을 누를 때만 열린다.
local topBar = new("Frame", {
	Name = "TopBar",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.new(0, 760, 0, 108),
	BackgroundColor3 = PANEL_BG,
	BackgroundTransparency = 0.12,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 10,
}, gui)
addStroke(topBar, GOLD, 2.5, 0.12)
addCorner(topBar, 12)
uiKit.scales.topBar = uiKit.attach(topBar)

-- ── v3.1: 왼쪽 미니 메뉴 버튼 (화면 왼쪽 중단 · 시야를 가리지 않는 작은 크기) ──
local menuButton = new("TextButton", {
	Name = "MenuButton",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 14, 0.38, 0),
	Size = UDim2.new(0, 96, 0, 40),
	BackgroundColor3 = PANEL_BG,
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
	Font = Enum.Font.Garamond,
	TextSize = 17,
	TextColor3 = GOLD_BRIGHT,
	Text = L("menu_btn"),
	AutoButtonColor = true,
	ZIndex = 30,
}, gui)
addStroke(menuButton, GOLD, 2, 0.12)
addCorner(menuButton, 10)
uiKit.scales.menuButton = uiKit.attach(menuButton)

-- v3.1: 메뉴 패널(TopBar) 열림 상태 — 기본 닫힘
local menuOpen = false
local function refreshMenuText()
	if menuButton then
		menuButton.Text = menuOpen and L("menu_close") or L("menu_btn")
	end
end
local function setMenuOpen(open)
	menuOpen = open == true
	topBar.Visible = menuOpen
	refreshMenuText()
end
local STAT_X = { 12, 108, 204, 300, 396 }
local function makeStat(name, x, captionKey, accent)
	local stat = new("Frame", {
		Name = name,
		Position = UDim2.new(0, x, 0, 4),
		Size = UDim2.new(0, 94, 0, 54),
		BackgroundTransparency = 1,
	}, topBar)
	local cap = new("TextLabel", {
		Name = "Caption",
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		TextSize = 14,
		TextColor3 = accent or GOLD,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = L(captionKey),
	}, stat)
	local val = new("TextLabel", {
		Name = "Value",
		Position = UDim2.new(0, 0, 0, 16),
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		TextSize = 27,
		TextColor3 = PARCHMENT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "0",
	}, stat)
	return stat, cap, val
end
local _, killsCap, killsValue = makeStat("Stat1", STAT_X[1], "kills", Color3.fromRGB(255, 150, 130))
local _, winsCap, winsValue = makeStat("StatWins", STAT_X[2], "wins", GOLD_BRIGHT)
local _, lossesCap, lossesValue = makeStat("StatLosses", STAT_X[3], "losses", Color3.fromRGB(190, 194, 208))
local _, streakCap, streakValue = makeStat("Stat2", STAT_X[4], "streak", Color3.fromRGB(255, 190, 90))
local _, goldCap, goldValue = makeStat("Stat3", STAT_X[5], "gold", GOLD_BRIGHT)

-- 세로 구분선
for i = 1, 4 do
	new("Frame", {
		Name = "Divider" .. i,
		Position = UDim2.new(0, 104 + (i - 1) * 96, 0, 10),
		Size = UDim2.new(0, 1, 0, 42),
		BackgroundColor3 = GOLD,
		BackgroundTransparency = 0.65,
		BorderSizePixel = 0,
	}, topBar)
end

local function makeTopButton(name, x, w, text)
	local b = new("TextButton", {
		Name = name,
		Position = UDim2.new(0, x, 0, 64),
		Size = UDim2.new(0, w, 0, 34),
		BackgroundColor3 = PANEL_BG2,
		BorderSizePixel = 0,
		Font = Enum.Font.Garamond,
		TextSize = 17,
		TextColor3 = GOLD_BRIGHT,
		Text = text,
		AutoButtonColor = true,
		ZIndex = 11,
	}, topBar)
	addStroke(b, GOLD, 2, 0.15)
	addCorner(b, 8)
	return b
end

-- v2: 칭호 · 시즌 · 경기 신청 · 랭킹 버튼 (상단 바 2번째 줄)
local titleLabel = new("TextLabel", {
	Name = "TitleLabel",
	Position = UDim2.new(0, 12, 0, 66),
	Size = UDim2.new(0, 190, 0, 30),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 17,
	TextColor3 = GOLD_BRIGHT,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = string.format(L("title_fmt"), titleName(1)),
	ZIndex = 11,
}, topBar)
local queueButton = makeTopButton("QueueButton", 206, 146, L("queue_btn"))
local rankButton = makeTopButton("RankButton", 356, 104, L("rank_btn"))
local passButton = makeTopButton("PassShopButton", 464, 140, L("pass_btn"))
local seasonLabel = new("TextLabel", {
	Name = "SeasonLabel",
	Position = UDim2.new(0, 608, 0, 68),
	Size = UDim2.new(0, 140, 0, 26),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 13,
	TextColor3 = Color3.fromRGB(200, 180, 140),
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
	ZIndex = 11,
}, topBar)

local langButton = new("TextButton", {
	Name = "LangButton",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -8, 0, 5),
	Size = UDim2.new(0, 72, 0, 30),
	BackgroundColor3 = PANEL_BG2,
	BorderSizePixel = 0,
	Font = Enum.Font.Garamond,
	TextSize = 17,
	TextColor3 = GOLD_BRIGHT,
	Text = L("lang_btn"),
	AutoButtonColor = true,
	ZIndex = 11,
}, topBar)
addStroke(langButton, GOLD, 2, 0.15)
addCorner(langButton, 8)

-- ── 하단 패널: 체력 · 대시 · 궁극기 · 조작키 안내 ─────────────────────────
local bottom = new("Frame", {
	Name = "BottomPanel",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -12),
	Size = UDim2.new(0, 580, 0, 130),
	BackgroundColor3 = PANEL_BG,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	ZIndex = 10,
}, gui)
addStroke(bottom, GOLD, 2.5, 0.12)
addCorner(bottom, 14)
uiKit.scales.bottom = uiKit.attach(bottom)

-- 체력 바
local hpWrap = new("Frame", {
	Name = "HPWrap",
	Position = UDim2.new(0, 16, 0, 10),
	Size = UDim2.new(1, -32, 0, 26),
	BackgroundColor3 = Color3.fromRGB(62, 16, 14),
	BorderSizePixel = 0,
	ZIndex = 11,
}, bottom)
addCorner(hpWrap, 7)
local hpFill = new("Frame", {
	Name = "HPFill",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(210, 48, 42),
	BorderSizePixel = 0,
	ZIndex = 12,
}, hpWrap)
addCorner(hpFill, 7)
local hpGrad = new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 24, 24)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(240, 86, 64)),
	}),
	Rotation = 0,
}, hpFill)
local hpText = new("TextLabel", {
	Name = "HPText",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 18,
	TextColor3 = Color3.fromRGB(255, 246, 230),
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.25,
	Text = "❤ 100 / 100",
	ZIndex = 13,
}, hpWrap)

-- 대시 바 (왼쪽)
local dashWrap = new("Frame", {
	Name = "DashWrap",
	Position = UDim2.new(0, 16, 0, 42),
	Size = UDim2.new(0.44, -6, 0, 28),
	BackgroundColor3 = Color3.fromRGB(18, 32, 50),
	BorderSizePixel = 0,
	ZIndex = 11,
}, bottom)
addCorner(dashWrap, 7)
local dashFill = new("Frame", {
	Name = "DashFill",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = CYAN,
	BorderSizePixel = 0,
	ZIndex = 12,
}, dashWrap)
addCorner(dashFill, 7)
new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 120, 170)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 225, 255)),
	}),
}, dashFill)
local dashText = new("TextLabel", {
	Name = "DashText",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 16,
	TextColor3 = Color3.fromRGB(240, 250, 255),
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.25,
	Text = L("dash_ready"),
	ZIndex = 13,
}, dashWrap)

-- 궁극기 바 (오른쪽)
local ultWrap = new("Frame", {
	Name = "UltWrap",
	Position = UDim2.new(1, -16, 0, 42),
	AnchorPoint = Vector2.new(1, 0),
	Size = UDim2.new(0.56, -16, 0, 28),
	BackgroundColor3 = Color3.fromRGB(48, 32, 12),
	BorderSizePixel = 0,
	ZIndex = 11,
}, bottom)
local ultStroke = addStroke(ultWrap, GOLD, 1.5, 0.3)
addCorner(ultWrap, 7)
local ultFill = new("Frame", {
	Name = "UltFill",
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(255, 200, 60),
	BorderSizePixel = 0,
	ZIndex = 12,
}, ultWrap)
addCorner(ultFill, 7)
new("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(212, 150, 30)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 240, 150)),
	}),
}, ultFill)
local ultText = new("TextLabel", {
	Name = "UltText",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 16,
	TextColor3 = PARCHMENT,
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.2,
	Text = "[X] 궁극기 0%",
	ZIndex = 13,
}, ultWrap)

-- 조작키 미니 가이드
local keyGuide = new("TextLabel", {
	Name = "KeyGuide",
	Position = UDim2.new(0, 8, 0, 74),
	Size = UDim2.new(1, -16, 0, 20),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 15,
	TextColor3 = Color3.fromRGB(222, 202, 158),
	TextXAlignment = Enum.TextXAlignment.Center,
	Text = L("guide"),
	ZIndex = 12,
}, bottom)
function uiKit.refreshGuide()
	-- v3.2: 입력 장치에 따라 조작 안내 자동 전환 (PC 키보드·마우스 / 모바일 터치 / 콘솔 게임패드)
	if keyGuide then keyGuide.Text = L(uiKit.guideKey()) end
end
uiKit.refreshGuide()

-- 상태 표시 (기절 / 방어 / 무적 / 궁)
local statusLabel = new("TextLabel", {
	Name = "StatusLabel",
	Position = UDim2.new(0, 8, 0, 94),
	Size = UDim2.new(1, -16, 0, 24),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 18,
	TextColor3 = GOLD_BRIGHT,
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.3,
	Text = "",
	ZIndex = 12,
}, bottom)

-- ── 연타 표시 ──
local comboLabel = new("TextLabel", {
	Name = "ComboLabel",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -26, 1, -164),
	Size = UDim2.new(0, 260, 0, 42),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 28,
	TextColor3 = GOLD_BRIGHT,
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
	ZIndex = 14,
}, gui)

-- ── 토스트 (작은 알림: 처치/막음/회피 등) ──
local toastLabel = new("TextLabel", {
	Name = "Toast",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 90),
	Size = UDim2.new(0, 640, 0, 30),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 22,
	TextColor3 = GOLD_BRIGHT,
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.2,
	TextXAlignment = Enum.TextXAlignment.Center,
	Text = "",
	Visible = false,
	ZIndex = 40,
}, gui)

-- ── 큼직한 중앙 팝업 (패링! / 가드 브레이크! / 궁극기!) ──
local bigPopup = new("TextLabel", {
	Name = "BigPopup",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.40, 0),
	Size = UDim2.new(0, 980, 0, 118),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 72,
	TextScaled = true,
	TextColor3 = GOLD_BRIGHT,
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.15,
	Text = "",
	Visible = false,
	ZIndex = 60,
}, gui)
local subPopup = new("TextLabel", {
	Name = "SubPopup",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.40, 0),
	Size = UDim2.new(0, 820, 0, 38),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 24,
	TextColor3 = PARCHMENT,
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.2,
	Text = "",
	Visible = false,
	ZIndex = 60,
}, gui)

-- ── 화면 플래시 (패링 황금 섬광 / 피격 붉은 섬광) ──
local flash = new("Frame", {
	Name = "Flash",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = GOLD_BRIGHT,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 70,
}, gui)

-- ── 사망 오버레이 ──
local deathOverlay = new("Frame", {
	Name = "DeathOverlay",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(8, 4, 4),
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 55,
}, gui)
local deathTitle = new("TextLabel", {
	Name = "DeathTitle",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.42, 0),
	Size = UDim2.new(0, 700, 0, 70),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 54,
	TextColor3 = Color3.fromRGB(255, 96, 80),
	Text = "☠",
	ZIndex = 56,
}, deathOverlay)
local deathSub = new("TextLabel", {
	Name = "DeathSub",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.42, 0),
	Size = UDim2.new(0, 700, 0, 36),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 24,
	TextColor3 = PARCHMENT,
	Text = "",
	ZIndex = 56,
}, deathOverlay)

--==========================================================================
-- 3-B. v2: 매칭 카운트다운 · 경기 배너 · 경기 신청 모달 · 시즌 랭킹 모달
--==========================================================================
-- 클라이언트 상태 (서버 스냅샷으로 갱신) — 모달/버튼 핸들러보다 먼저 선언
local state = {
	hp = 100, maxHp = 100, ult = 0, ultMax = 100, kills = 0, streak = 0, gold = 0,
	dashCd = 0, dashCdMax = T.DASH_CD, stunned = 0, blocking = false, invuln = 0,
	dashing = 0, ultActive = false, alive = true, comboStage = 0,
	-- v2
	wins = 0, losses = 0, winStreak = 0, bestWinStreak = 0, seasonPoints = 0,
	seasonId = "", titleTier = 1,
	inMatch = false, team = nil, queueMode = nil, queueCounts = nil, queueNeeds = nil,
	reservedMode = nil, matchPhase = "idle", matchMode = nil, matchCountdown = 0, matchRemain = 0,
	lang = "ko",
	-- v3: 게임패스 보유/테스트 여부 + 전투 최소 HUD 용 상대 체력
	passes = { VIP = false, DoubleGold = false, GoldenSword = false },
	passTest = { VIP = true, DoubleGold = true, GoldenSword = true },
	foeHp = 0, foeMaxHp = 0, foeAlive = 0, foeCount = 0, foeName = "",
}
local showToastV2 = function() end -- 아래 showToast 정의 후 연결

local countdownLabel = new("TextLabel", {
	Name = "CountdownLabel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.31, 0),
	Size = UDim2.new(0, 760, 0, 84),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 58,
	TextScaled = true,
	TextColor3 = GOLD_BRIGHT,
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.15,
	Text = "",
	Visible = false,
	ZIndex = 58,
}, gui)
uiKit.scales.countdown = uiKit.attach(countdownLabel)
local countdownSub = new("TextLabel", {
	Name = "CountdownSub",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.31, 58),
	Size = UDim2.new(0, 680, 0, 30),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 21,
	TextColor3 = PARCHMENT,
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.2,
	Text = "",
	Visible = false,
	ZIndex = 58,
}, gui)
-- v3: 경기 타이머 배너 — 전투 중에는 TopBar 를 숨기므로 화면 맨 위 중앙에 작게 떠있는 타이머 줄로 바뀐다
local matchBanner = new("TextLabel", {
	Name = "MatchBanner",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.new(0, 400, 0, 30),
	BackgroundColor3 = PANEL_BG,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	Font = Enum.Font.Garamond,
	TextSize = 19,
	TextColor3 = PARCHMENT,
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.2,
	Text = "",
	Visible = false,
	ZIndex = 15,
}, gui)
addStroke(matchBanner, GOLD, 1.5, 0.3)
addCorner(matchBanner, 8)
uiKit.scales.matchBanner = uiKit.attach(matchBanner)

-- v3: 전투 최소 HUD — 상대 체력 바 (전투 중에만 표시). 내 체력·대시·궁 쿨다운은 하단 패널에 그대로.
local combatHud = new("Frame", {
	Name = "CombatHud",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 46),
	Size = UDim2.new(0, 400, 0, 50),
	BackgroundColor3 = PANEL_BG,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 15,
}, gui)
addStroke(combatHud, GOLD, 1.5, 0.3)
addCorner(combatHud, 10)
local combatFoeLabel = new("TextLabel", {
	Name = "CombatFoeLabel",
	Position = UDim2.new(0, 12, 0, 5),
	Size = UDim2.new(1, -24, 0, 18),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 15,
	TextColor3 = GOLD_BRIGHT,
	TextStrokeColor3 = BLACK,
	TextStrokeTransparency = 0.3,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "",
	ZIndex = 16,
}, combatHud)
local combatFoeWrap = new("Frame", {
	Name = "CombatFoeHpWrap",
	Position = UDim2.new(0, 12, 0, 26),
	Size = UDim2.new(1, -24, 0, 15),
	BackgroundColor3 = Color3.fromRGB(62, 16, 14),
	BorderSizePixel = 0,
	ZIndex = 16,
}, combatHud)
addCorner(combatFoeWrap, 5)
local combatFoeFill = new("Frame", {
	Name = "CombatFoeHpFill",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(210, 48, 42),
	BorderSizePixel = 0,
	ZIndex = 17,
}, combatFoeWrap)
addCorner(combatFoeFill, 5)
uiKit.scales.combatHud = uiKit.attach(combatHud)

--==========================================================================
-- 3-C. v3.2: 📱 모바일 터치 전투 버튼 (오른쪽 아래 · 기본 점프 버튼 위쪽)
--   · v3.3: UserInputService.TouchEnabled == true 인 모바일/태블릿에서 표시 (PC 데스크톱은 false)
--   · ⚔️ 베기 · 💥 강공 · 🛡️ 막기/패링(홀드) · ⚡ 대시 · 🌟 궁극기 — 데스크톱 키/마우스와 완전히 같은 함수
--   · 오른쪽 10px · 아래 110px 은 Roblox 기본 점프 버튼(약 90×90) 자리로 비워 둔다
--==========================================================================
local touchUI = {
	buttons = {},
	labelKey = {
		TouchSlash = "touch_slash", TouchHeavy = "touch_heavy", TouchBlock = "touch_block",
		TouchDash = "touch_dash", TouchUlt = "touch_ult",
	},
	padScale = 1,
}
touchUI.pad = new("Frame", {
	Name = "TouchPad",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -10, 1, -110),
	Size = UDim2.new(0, 200, 0, 176),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 25,
}, gui)
uiKit.scales.touchPad = uiKit.attach(touchUI.pad)

function touchUI.makeButton(name, x, y, w, h, key, accent, bg)
	local b = new("TextButton", {
		Name = name,
		Position = UDim2.new(0, x, 0, y),
		Size = UDim2.new(0, w, 0, h),
		BackgroundColor3 = bg or PANEL_BG2,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Font = Enum.Font.Garamond,
		TextSize = 16,
		TextScaled = true,
		TextColor3 = PARCHMENT,
		Text = L(key),
		AutoButtonColor = true,
		ZIndex = 26,
	}, touchUI.pad)
	addStroke(b, accent or GOLD, 2, 0.2)
	addCorner(b, 12)
	touchUI.buttons[name] = b
	return b
end
-- 1행: 🌟 궁극기 (가로 전체 · 게이지 100%면 황금빛 강조)
touchUI.makeButton("TouchUlt", 0, 0, 200, 44, "touch_ult", GOLD, Color3.fromRGB(60, 44, 18))
-- 2행: 🛡️ 막기/패링 (홀드) · ⚡ 대시
touchUI.makeButton("TouchBlock", 0, 48, 100, 60, "touch_block", Color3.fromRGB(120, 190, 255))
touchUI.makeButton("TouchDash", 108, 48, 92, 60, "touch_dash", CYAN, Color3.fromRGB(24, 58, 84))
-- 3행: ⚔️ 베기 (주 버튼 · 크게) · 💥 강공
touchUI.makeButton("TouchSlash", 0, 116, 108, 60, "touch_slash", GOLD)
touchUI.makeButton("TouchHeavy", 116, 116, 84, 60, "touch_heavy", Color3.fromRGB(255, 150, 100))

local function makeModal(name, w, h)
	local modal = new("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, w, 0, h),
		BackgroundColor3 = PANEL_BG,
		BackgroundTransparency = 0.04,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 80,
	}, gui)
	addStroke(modal, GOLD, 3, 0.08)
	addCorner(modal, 16)
	-- 내부 상단 장식 띠
	local band = new("Frame", {
		Name = "TopBand",
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = GOLD,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 81,
	}, modal)
	new("UICorner", { CornerRadius = UDim.new(0, 16) }, band)
	return modal
end

local function makeModalClose(name, parent, yFromBottom)
	local btn = new("TextButton", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(yFromBottom or 14)),
		Size = UDim2.new(0, 130, 0, 34),
		BackgroundColor3 = PANEL_BG2,
		BorderSizePixel = 0,
		Font = Enum.Font.Garamond,
		TextSize = 16,
		TextColor3 = GOLD_BRIGHT,
		Text = L("close"),
		AutoButtonColor = true,
		ZIndex = 86,
	}, parent)
	addStroke(btn, GOLD, 2, 0.2)
	addCorner(btn, 8)
	return btn
end

-- ── ⚔ 경기 신청 모달 ──
local queueModal = makeModal("MatchmakingModal", 440, 486)
uiKit.scales.queueModal = uiKit.attach(queueModal)
local queueModalTitle = new("TextLabel", {
	Name = "ModalTitle",
	Size = UDim2.new(1, 0, 0, 34),
	Position = UDim2.new(0, 0, 0, 16),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 27,
	TextColor3 = GOLD_BRIGHT,
	Text = L("queue_modal_title"),
	ZIndex = 82,
}, queueModal)
local queueModalSub = new("TextLabel", {
	Name = "ModalSub",
	Position = UDim2.new(0, 16, 0, 52),
	Size = UDim2.new(1, -32, 0, 40),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 13,
	TextColor3 = Color3.fromRGB(210, 190, 150),
	TextWrapped = true,
	Text = L("queue_modal_sub"),
	ZIndex = 82,
}, queueModal)

local queueRows = {}
for i, mode in ipairs(MODE_ORDER) do
	local row = new("Frame", {
		Name = "ModeRow_" .. mode,
		Position = UDim2.new(0, 16, 0, 98 + (i - 1) * 68),
		Size = UDim2.new(1, -32, 0, 58),
		BackgroundColor3 = PANEL_BG2,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 82,
	}, queueModal)
	addStroke(row, GOLD, 1.5, 0.4)
	addCorner(row, 10)
	local modeLbl = new("TextLabel", {
		Name = "ModeName",
		Position = UDim2.new(0, 12, 0, 5),
		Size = UDim2.new(0, 230, 0, 24),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		TextSize = 19,
		TextColor3 = PARCHMENT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = L(MODE_LABEL_KEY[mode]),
		ZIndex = 83,
	}, row)
	local statusLbl = new("TextLabel", {
		Name = "ModeStatus",
		Position = UDim2.new(0, 12, 0, 30),
		Size = UDim2.new(0, 230, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		TextSize = 14,
		TextColor3 = Color3.fromRGB(200, 180, 140),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format(L("queue_wait_fmt"), 0, MODE_NEED[mode]),
		ZIndex = 83,
	}, row)
	local joinBtn = new("TextButton", {
		Name = "JoinButton",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0, 84, 0, 36),
		BackgroundColor3 = Color3.fromRGB(58, 40, 18),
		BorderSizePixel = 0,
		Font = Enum.Font.Garamond,
		TextSize = 17,
		TextColor3 = GOLD_BRIGHT,
		Text = L("queue_join"),
		AutoButtonColor = true,
		ZIndex = 84,
	}, row)
	addStroke(joinBtn, GOLD, 2, 0.2)
	addCorner(joinBtn, 8)
	queueRows[mode] = { row = row, name = modeLbl, status = statusLbl, button = joinBtn }
end

local botDuelButton = new("TextButton", {
	Name = "BotDuelButton",
	Position = UDim2.new(0, 16, 0, 98 + 3 * 68 + 4),
	Size = UDim2.new(1, -32, 0, 44),
	BackgroundColor3 = Color3.fromRGB(60, 22, 18),
	BorderSizePixel = 0,
	Font = Enum.Font.Garamond,
	TextSize = 19,
	TextColor3 = Color3.fromRGB(255, 226, 190),
	Text = L("queue_bot_duel"),
	AutoButtonColor = true,
	ZIndex = 84,
}, queueModal)
addStroke(botDuelButton, Color3.fromRGB(255, 150, 100), 2, 0.2)
addCorner(botDuelButton, 10)
local botDuelSub = new("TextLabel", {
	Name = "BotDuelSub",
	Position = UDim2.new(0, 20, 0, 98 + 3 * 68 + 52),
	Size = UDim2.new(1, -40, 0, 32),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 13,
	TextColor3 = Color3.fromRGB(200, 180, 140),
	TextWrapped = true,
	Text = L("queue_bot_duel_sub"),
	ZIndex = 83,
}, queueModal)
local queueHint = new("TextLabel", {
	Name = "QueueHint",
	Position = UDim2.new(0, 20, 0, 98 + 3 * 68 + 90),
	Size = UDim2.new(1, -40, 0, 34),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 13,
	TextColor3 = Color3.fromRGB(170, 155, 125),
	TextWrapped = true,
	Text = L("queue_hint"),
	ZIndex = 83,
}, queueModal)
local queueClose = makeModalClose("CloseButton", queueModal, 12)

-- ── 🏆 시즌 랭킹 모달 ──
local rankingModal = makeModal("RankingModal", 560, 640)
uiKit.scales.rankingModal = uiKit.attach(rankingModal)
local rankModalTitle = new("TextLabel", {
	Name = "ModalTitle",
	Size = UDim2.new(1, 0, 0, 34),
	Position = UDim2.new(0, 0, 0, 14),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 27,
	TextColor3 = GOLD_BRIGHT,
	Text = L("rank_modal_title"),
	ZIndex = 82,
}, rankingModal)
local rankModalSub = new("TextLabel", {
	Name = "ModalSub",
	Position = UDim2.new(0, 0, 0, 48),
	Size = UDim2.new(1, 0, 0, 22),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 15,
	TextColor3 = Color3.fromRGB(210, 190, 150),
	Text = "",
	ZIndex = 82,
}, rankingModal)
local RANK_COLS = {
	{ key = "rank_col_rank", name = "Rank", x = 10, w = 46 },
	{ key = "rank_col_name", name = "Name", x = 58, w = 118 },
	{ key = "rank_col_title", name = "Title", x = 180, w = 126 },
	{ key = "rank_col_wl", name = "WL", x = 308, w = 72 },
	{ key = "rank_col_streak", name = "Streak", x = 382, w = 48 },
	{ key = "rank_col_points", name = "Points", x = 432, w = 116 },
}
local rankHeaders = {}
local rankHeaderRow = new("Frame", {
	Name = "HeaderRow",
	Position = UDim2.new(0, 12, 0, 78),
	Size = UDim2.new(1, -24, 0, 24),
	BackgroundColor3 = Color3.fromRGB(50, 36, 20),
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ZIndex = 82,
}, rankingModal)
for _, col in ipairs(RANK_COLS) do
	local h = new("TextLabel", {
		Name = "ColHeader_" .. col.name,
		Position = UDim2.new(0, col.x, 0, 0),
		Size = UDim2.new(0, col.w, 1, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		TextSize = 13,
		TextColor3 = GOLD,
		TextXAlignment = (col.name == "Rank" or col.name == "Streak" or col.name == "Points") and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
		Text = L(col.key),
		ZIndex = 83,
	}, rankHeaderRow)
	rankHeaders[col.name] = h
end

local rankRows = {}
for i = 1, 10 do
	local row = new("Frame", {
		Name = "RankRow" .. i,
		Position = UDim2.new(0, 12, 0, 104 + (i - 1) * 38),
		Size = UDim2.new(1, -24, 0, 36),
		BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(42, 31, 21) or Color3.fromRGB(30, 22, 16),
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 82,
	}, rankingModal)
	addCorner(row, 6)
	local function cell(suffix, col, centered, color)
		return new("TextLabel", {
			Name = suffix,
			Position = UDim2.new(0, col.x, 0, 0),
			Size = UDim2.new(0, col.w, 1, 0),
			BackgroundTransparency = 1,
			Font = Enum.Font.Garamond,
			TextSize = 15,
			TextColor3 = color or PARCHMENT,
			TextXAlignment = centered and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
			Text = "",
			ZIndex = 83,
		}, row)
	end
	rankRows[i] = {
		row = row,
		rank = cell("RankText", RANK_COLS[1], true, GOLD_BRIGHT),
		name = cell("NameText", RANK_COLS[2], false, PARCHMENT),
		title = cell("TitleText", RANK_COLS[3], false, GOLD_BRIGHT),
		wl = cell("WLText", RANK_COLS[4], false, PARCHMENT),
		streak = cell("StreakText", RANK_COLS[5], true, Color3.fromRGB(255, 180, 90)),
		points = cell("PointsText", RANK_COLS[6], true, GOLD_BRIGHT),
	}
end
local rankEmpty = new("TextLabel", {
	Name = "RankEmpty",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0, 300),
	Size = UDim2.new(0, 420, 0, 80),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 19,
	TextColor3 = Color3.fromRGB(200, 180, 140),
	TextWrapped = true,
	Text = L("rank_empty"),
	Visible = false,
	ZIndex = 83,
}, rankingModal)
local myRankLabel = new("TextLabel", {
	Name = "MyRankLabel",
	Position = UDim2.new(0, 16, 0, 104 + 10 * 38 + 8),
	Size = UDim2.new(1, -32, 0, 26),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 16,
	TextColor3 = GOLD_BRIGHT,
	Text = L("rank_my_unranked"),
	ZIndex = 83,
}, rankingModal)
local rankUpdatedLabel = new("TextLabel", {
	Name = "RankUpdatedLabel",
	Position = UDim2.new(0, 16, 0, 104 + 10 * 38 + 36),
	Size = UDim2.new(1, -32, 0, 20),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 12,
	TextColor3 = Color3.fromRGB(160, 145, 115),
	Text = "",
	ZIndex = 83,
}, rankingModal)
local rankClose = makeModalClose("CloseButton", rankingModal, 12)

-- ── 💎 v3: 로벅스 게임패스 상점 모달 ──
local PASS_ORDER = { "VIP", "DoubleGold", "GoldenSword" }
local PASS_NAME_KEY = { VIP = "pass_vip_name", DoubleGold = "pass_doublegold_name", GoldenSword = "pass_goldensword_name" }
local PASS_DESC_KEY = { VIP = "pass_vip_desc", DoubleGold = "pass_doublegold_desc", GoldenSword = "pass_goldensword_desc" }
local passShopModal = makeModal("PassShopModal", 600, 540)
uiKit.scales.passModal = uiKit.attach(passShopModal)
local passModalTitle = new("TextLabel", {
	Name = "ModalTitle",
	Size = UDim2.new(1, 0, 0, 34),
	Position = UDim2.new(0, 0, 0, 14),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 27,
	TextColor3 = GOLD_BRIGHT,
	Text = L("pass_modal_title"),
	ZIndex = 82,
}, passShopModal)
local passModalSub = new("TextLabel", {
	Name = "ModalSub",
	Position = UDim2.new(0, 16, 0, 50),
	Size = UDim2.new(1, -32, 0, 34),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 13,
	TextColor3 = Color3.fromRGB(210, 190, 150),
	TextWrapped = true,
	Text = L("pass_modal_sub"),
	ZIndex = 82,
}, passShopModal)
local passRows = {}
for i, key in ipairs(PASS_ORDER) do
	local row = new("Frame", {
		Name = "PassRow_" .. key,
		Position = UDim2.new(0, 16, 0, 92 + (i - 1) * 104),
		Size = UDim2.new(1, -32, 0, 94),
		BackgroundColor3 = PANEL_BG2,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 82,
	}, passShopModal)
	addStroke(row, GOLD, 1.5, 0.4)
	addCorner(row, 10)
	local nameLbl = new("TextLabel", {
		Name = "PassName",
		Position = UDim2.new(0, 14, 0, 6),
		Size = UDim2.new(0, 350, 0, 24),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		TextSize = 20,
		TextColor3 = GOLD_BRIGHT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = L(PASS_NAME_KEY[key]),
		ZIndex = 83,
	}, row)
	local descLbl = new("TextLabel", {
		Name = "PassDesc",
		Position = UDim2.new(0, 14, 0, 31),
		Size = UDim2.new(0, 350, 0, 56),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		TextSize = 13,
		TextColor3 = PARCHMENT,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = L(PASS_DESC_KEY[key]),
		ZIndex = 83,
	}, row)
	local stateLbl = new("TextLabel", {
		Name = "PassState",
		Position = UDim2.new(0, 374, 0, 9),
		Size = UDim2.new(0, 210, 0, 20),
		BackgroundTransparency = 1,
		Font = Enum.Font.Garamond,
		TextSize = 13,
		TextColor3 = Color3.fromRGB(200, 180, 140),
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
		ZIndex = 83,
	}, row)
	local actBtn = new("TextButton", {
		Name = "ActButton",
		Position = UDim2.new(0, 374, 0, 34),
		Size = UDim2.new(0, 210, 0, 44),
		BackgroundColor3 = Color3.fromRGB(58, 40, 18),
		BorderSizePixel = 0,
		Font = Enum.Font.Garamond,
		TextSize = 16,
		TextColor3 = GOLD_BRIGHT,
		Text = L("pass_buy"),
		AutoButtonColor = true,
		ZIndex = 84,
	}, row)
	addStroke(actBtn, GOLD, 2, 0.2)
	addCorner(actBtn, 8)
	passRows[key] = { row = row, name = nameLbl, desc = descLbl, state = stateLbl, button = actBtn }
end
local passHint = new("TextLabel", {
	Name = "PassHint",
	Position = UDim2.new(0, 18, 0, 404),
	Size = UDim2.new(1, -36, 0, 56),
	BackgroundTransparency = 1,
	Font = Enum.Font.Garamond,
	TextSize = 12,
	TextColor3 = Color3.fromRGB(170, 155, 125),
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = L("pass_test_hint"),
	ZIndex = 83,
}, passShopModal)
local passClose = makeModalClose("CloseButton", passShopModal, 12)

-- ── v3.2: 모달 열림 여부 · 반응형 레이아웃(화면 크기/장치별 UIScale) ──
function uiKit.modalOpen()
	return queueModal.Visible == true or rankingModal.Visible == true or passShopModal.Visible == true
end
-- v3.4: 하단 전투 HUD 배치 — PC/콘솔·모바일 모두 왼쪽 아래 구석에 작게
--   모바일(touchOn=true): v3.3 그대로 — AnchorPoint(0,1) · Position (0,10, 1,-10) · 600×104 · 조작법 줄 숨김 · 스케일 0.44~0.48
--   PC/콘솔(touchOn=false): AnchorPoint(0,1) · Position (0,12, 1,-12) · 580×130 · 조작법 줄 표시 · 스케일 0.52~0.62
function uiKit.layoutBottom(touchOn)
	if touchOn then
		bottom.AnchorPoint = Vector2.new(0, 1)
		bottom.Position = UDim2.new(0, 10, 1, -10)
		bottom.Size = UDim2.new(0, 600, 0, 104)
		keyGuide.Visible = false
		statusLabel.Position = UDim2.new(0, 8, 0, 72)
		statusLabel.Size = UDim2.new(1, -16, 0, 24)
	else
		bottom.AnchorPoint = Vector2.new(0, 1)
		bottom.Position = UDim2.new(0, 12, 1, -12)
		bottom.Size = UDim2.new(0, 580, 0, 130)
		keyGuide.Visible = true
		keyGuide.Position = UDim2.new(0, 8, 0, 74)
		keyGuide.Size = UDim2.new(1, -16, 0, 20)
		statusLabel.Position = UDim2.new(0, 8, 0, 94)
		statusLabel.Size = UDim2.new(1, -16, 0, 24)
	end
end
function uiKit.applyLayout(vw, vh, touchOn)
	vw = math.max(tonumber(vw) or 1280, 1)
	vh = math.max(tonumber(vh) or 720, 1)
	local st = uiKit.state
	-- ① 오른쪽 아래 터치 패드(200×176 기준) — v3.3 콤팩트: 844×390 = 0.88, 작은 폰 0.78~, 큰 화면도 최대 0.88
	local padS = math.clamp(math.min(vw / 844, vh / 390), 0.78, 0.88)
	uiKit.scales.touchPad.Scale = padS
	-- ② 상단 TopBar(760×108) · 왼쪽 메뉴(96×40) · 상대 체력 바(400×50)
	uiKit.scales.topBar.Scale = math.clamp(math.min((vw - 16) / 760, (vh * 0.44) / 108), 0.55, 1)
	uiKit.scales.menuButton.Scale = math.clamp(math.min(vw / 560, vh / 320), 0.85, 1)
	-- ③ 하단 전투 HUD — v3.4: PC/콘솔·모바일 모두 왼쪽 아래 구석에 작게
	--    모바일: 가로 약 260~290px · 0.44~0.48배 (v3.3 그대로)
	--    PC/콘솔: 가로 약 320~370px · 0.52~0.62배 (1280×720에서 0.62배 → 약 360×81px)
	uiKit.layoutBottom(touchOn)
	local bottomS
	if touchOn then
		bottomS = math.clamp(math.min((vw * 0.34) / 600, (vh * 0.28) / 104), 0.44, 0.48)
	else
		bottomS = math.clamp(math.min((vw * 0.30) / 580, (vh * 0.24) / 130), 0.52, 0.62)
	end
	uiKit.scales.bottom.Scale = bottomS
	uiKit.scales.combatHud.Scale = math.clamp(math.min((vw - 16) / 400, (vh * 0.24) / 50), 0.6, 1)
	uiKit.scales.matchBanner.Scale = math.clamp((vw - 16) / 400, 0.6, 1)
	uiKit.scales.countdown.Scale = math.clamp((vw - 16) / 760, 0.55, 1)
	-- ③ 모달 3종 — 화면 안(가로·세로 8px 여백)에 들어오도록 각자 맞춤
	uiKit.scales.queueModal.Scale = math.clamp(math.min((vw - 16) / 440, (vh - 16) / 486), 0.45, 1)
	uiKit.scales.rankingModal.Scale = math.clamp(math.min((vw - 16) / 560, (vh - 16) / 640), 0.45, 1)
	uiKit.scales.passModal.Scale = math.clamp(math.min((vw - 16) / 600, (vh - 16) / 540), 0.45, 1)
	st.w, st.h, st.touch, st.padScale = vw, vh, touchOn, padS
	touchUI.padScale = padS
end
uiKit.applyLayout(1280, 720, false)

local rankingData = nil
local function seasonText()
	local sid = (rankingData and rankingData.seasonId) or (state and state.seasonId) or ""
	if lang == "en" then return "Season " .. tostring(sid) end
	return "시즌 " .. tostring(sid)
end
local function renderRankingModal()
	if not rankingModal then return end
	local entries = (rankingData and rankingData.entries) or {}
	local maxRank = (rankingData and rankingData.maxRanking) or 10
	rankModalSub.Text = string.format(L("rank_modal_sub_fmt"), seasonText(), maxRank)
	for i = 1, 10 do
		local cells = rankRows[i]
		local e = entries[i]
		if cells then
			if e then
				cells.row.Visible = true
				cells.rank.Text = "#" .. tostring(e.rank or i)
				cells.name.Text = ((e.vip == true) and "[VIP] " or "") .. tostring(e.name or "?")
				cells.title.Text = titleName(e.titleTier or 1)
				cells.wl.Text = string.format("%d / %d", e.wins or 0, e.losses or 0)
				cells.streak.Text = string.format("🔥%d", e.winStreak or 0)
				cells.points.Text = tostring(e.points or 0)
			else
				cells.row.Visible = false
			end
		end
	end
	rankEmpty.Visible = (#entries == 0)
	if rankingData == nil then
		rankEmpty.Text = L("rank_loading")
		rankEmpty.Visible = true
	else
		rankEmpty.Text = L("rank_empty")
		rankEmpty.Visible = (#entries == 0)
	end
	local myRank = rankingData and rankingData.myRank or 0
	local myEntry = rankingData and rankingData.myEntry
	if myRank <= 0 then
		-- 페이로드에 myRank 가 없으면 목록에서 내 UserId 로 찾는다
		for _, e in ipairs(entries) do
			if tostring(e.userId) == tostring(player.UserId) then
				myRank = e.rank or 0
				myEntry = e
				break
			end
		end
	end
	if myRank > 0 and myEntry then
		myRankLabel.Text = string.format(L("rank_my_fmt"), myRank, myEntry.points or 0, myEntry.wins or 0, myEntry.losses or 0, myEntry.winStreak or 0)
	else
		myRankLabel.Text = L("rank_my_unranked")
	end
	rankUpdatedLabel.Text = string.format(L("rank_updated_fmt"), tostring((rankingData and rankingData.seasonId) or (state and state.seasonId) or ""))
end

local function updateQueueModal()
	local counts = (state and state.queueCounts) or {}
	local needs = (state and state.queueNeeds) or MODE_NEED
	for _, mode in ipairs(MODE_ORDER) do
		local row = queueRows[mode]
		if row then
			local c = counts[mode] or 0
			local need = needs[mode] or MODE_NEED[mode]
			row.status.Text = string.format(L("queue_wait_fmt"), c, need)
			local queued = (state.queueMode == mode)
			row.button.Text = queued and L("queue_cancel") or L("queue_join")
			row.button.BackgroundColor3 = queued and Color3.fromRGB(92, 28, 24) or Color3.fromRGB(58, 40, 18)
		end
	end
end

local updatePassModal -- 아래에서 채워짐 (openModal 이 먼저 참조)

local function openModal(which)
	if which == "queue" then
		rankingModal.Visible = false
		passShopModal.Visible = false
		queueModal.Visible = not queueModal.Visible
		if queueModal.Visible then
			updateQueueModal()
			pcall(function() ActionRemote:FireServer("hello") end)
			uiKit.focus(queueRows["1v1"] and queueRows["1v1"].button)
		else
			uiKit.focus(nil)
		end
	elseif which == "ranking" then
		queueModal.Visible = false
		passShopModal.Visible = false
		rankingModal.Visible = not rankingModal.Visible
		if rankingModal.Visible then
			renderRankingModal()
			pcall(function() ActionRemote:FireServer("get_ranking") end)
			uiKit.focus(rankClose)
		else
			uiKit.focus(nil)
		end
	elseif which == "pass" then
		-- v3: 💎 패스 상점 모달
		queueModal.Visible = false
		rankingModal.Visible = false
		passShopModal.Visible = not passShopModal.Visible
		if passShopModal.Visible then
			updatePassModal()
			pcall(function() ActionRemote:FireServer("pass_refresh") end)
			uiKit.focus(passRows[PASS_ORDER[1]] and passRows[PASS_ORDER[1]].button)
		else
			uiKit.focus(nil)
		end
	elseif which == "close" then
		queueModal.Visible = false
		rankingModal.Visible = false
		passShopModal.Visible = false
		uiKit.focus(nil)
	end
	-- v3.1: 모달을 열면 왼쪽 미니 메뉴에서 펼쳐 둔 TopBar 패널은 깔끔하게 닫는다
	if which ~= "close" and (queueModal.Visible or rankingModal.Visible or passShopModal.Visible) then
		setMenuOpen(false)
	end
end

-- v3: 게임패스 보유/테스트 상태 도우미
local function passOwned(key)
	return state.passes ~= nil and state.passes[key] == true
end
local function passTestMode(key)
	if state.passTest == nil then return true end
	return state.passTest[key] ~= false
end
local function updatePassModalImpl()
	if not passShopModal then return end
	for _, key in ipairs(PASS_ORDER) do
		local row = passRows[key]
		if row then
			local owned = passOwned(key)
			local test = passTestMode(key)
			if test then
				row.state.Text = owned and L("pass_owned_test") or L("pass_state_test")
				row.button.Text = owned and L("pass_test_off") or L("pass_test_on")
				row.button.BackgroundColor3 = owned and Color3.fromRGB(92, 28, 24) or Color3.fromRGB(30, 70, 40)
			else
				row.state.Text = owned and L("pass_owned") or L("pass_state_locked")
				row.button.Text = owned and L("pass_owned") or L("pass_buy")
				row.button.BackgroundColor3 = owned and Color3.fromRGB(30, 70, 40) or Color3.fromRGB(58, 40, 18)
			end
			row.state.TextColor3 = owned and Color3.fromRGB(140, 230, 150) or Color3.fromRGB(200, 180, 140)
		end
	end
end
updatePassModal = updatePassModalImpl

queueButton.Activated:Connect(function() openModal("queue") end)
rankButton.Activated:Connect(function() openModal("ranking") end)
passButton.Activated:Connect(function() openModal("pass") end)
queueClose.Activated:Connect(function() openModal("close") end)
rankClose.Activated:Connect(function() openModal("close") end)
passClose.Activated:Connect(function() openModal("close") end)

-- v3.1: 왼쪽 미니 메뉴 버튼 — 누르면 TopBar 패널 열기/닫기 토글 (열려 있던 모달은 정리)
menuButton.Activated:Connect(function()
	if state and state.inMatch == true then
		-- 결투 중에는 메뉴를 열지 않는다 (updateHUD 가 버튼·패널을 숨김)
		setMenuOpen(false)
		return
	end
	if menuOpen then
		openModal("close")
		setMenuOpen(false)
	else
		openModal("close")
		setMenuOpen(true)
	end
end)
for _, key in ipairs(PASS_ORDER) do
	local row = passRows[key]
	row.button.Activated:Connect(function()
		if passTestMode(key) then
			pcall(function() ActionRemote:FireServer("pass_test_toggle", key) end)
		elseif not passOwned(key) then
			pcall(function() ActionRemote:FireServer("pass_buy", key) end)
		end
	end)
end
for _, mode in ipairs(MODE_ORDER) do
	local row = queueRows[mode]
	row.button.Activated:Connect(function()
		if state.queueMode == mode then
			pcall(function() ActionRemote:FireServer("queue_leave", mode) end)
		elseif state.inMatch or state.matchPhase == "countdown" then
			showToastV2(L("queue_busy"), Color3.fromRGB(255, 160, 120))
		else
			pcall(function() ActionRemote:FireServer("queue_join", mode) end)
		end
	end)
end
botDuelButton.Activated:Connect(function()
	if state.inMatch or state.matchPhase == "countdown" then
		showToastV2(L("queue_busy"), Color3.fromRGB(255, 160, 120))
	else
		pcall(function() ActionRemote:FireServer("bot_duel") end)
	end
end)

--==========================================================================
-- 4. 효과음 (Roblox 기본 내장 사운드 + pcall 폴백)
--==========================================================================
local fxFolder = workspace:FindFirstChild("ColosseumFxLocal")
if not fxFolder then
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "ColosseumFxLocal"
	fxFolder.Parent = workspace
end

local SFX = {
	slash = "rbxasset://sounds/swordslash.wav",
	heavy = "rbxasset://sounds/swordlunge.wav",
	metal = "rbxasset://sounds/metal.ogg",
	unseath = "rbxasset://sounds/unsheath.wav",
	ping = "rbxasset://sounds/electronicpingshort.wav",
}

local function playSound(soundId, pos, volume, pitch)
	pcall(function()
		local host = nil
		if pos then
			host = Instance.new("Part")
			host.Name = "SfxHost"
			host.Size = Vector3.new(0.2, 0.2, 0.2)
			host.Transparency = 1
			host.Anchored = true
			host.CanCollide = false
			host.CanQuery = false
			host.CanTouch = false
			host.CastShadow = false
			host.CFrame = CFrame.new(pos)
			host.Parent = fxFolder
		end
		local s = Instance.new("Sound")
		s.Name = "GladiatorSfx"
		s.SoundId = soundId
		s.Volume = volume or 0.6
		s.PlaybackSpeed = pitch or 1
		s.RollOffMaxDistance = 130
		s.RollOffMinDistance = 10
		s.Parent = host or (workspace.CurrentCamera or fxFolder)
		s:Play()
		task.delay(4, function()
			if s then pcall(function() s:Destroy() end) end
			if host then pcall(function() host:Destroy() end) end
		end)
	end)
end

--==========================================================================
-- 5. 3D 이펙트 도우미
--==========================================================================
local function fxPart(name, size, cframe, color, material, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Color = color or GOLD_BRIGHT
	p.Material = material or Enum.Material.Neon
	p.Transparency = transparency or 0.1
	p.Parent = fxFolder
	return p
end

local function destroyLater(inst, delayT)
	task.delay(delayT, function()
		if inst and inst.Parent then
			pcall(function() inst:Destroy() end)
		end
	end)
end

local function tween(inst, timeT, props, style, dir)
	local ok = pcall(function()
		local ti = TweenInfo.new(timeT, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out)
		local tw = TweenService:Create(inst, ti, props)
		tw:Play()
	end)
	return ok
end

local function getRoot(character)
	if character then
		return character:FindFirstChild("HumanoidRootPart")
	end
	return nil
end
local function getRootPos(character)
	local r = getRoot(character)
	if r then return r.Position end
	return nil
end

-- 3D 검기 호 (여러 조각이 순서대로 번쩍이며 부채꼴을 그린다)
local function spawnSlashArc(caster, kind, stage)
	local root = getRoot(caster)
	if not root then return end
	local heavy = (kind == "heavy")
	local ult = (kind == "ult")
	local look = root.CFrame.LookVector
	local f = Vector3.new(look.X, 0, look.Z)
	if f.Magnitude < 0.01 then f = Vector3.new(0, 0, -1) else f = f.Unit end
	local base = root.CFrame.Position
	local origin = base + Vector3.new(0, 1.2, 0) + f * 0.8
	local baseCF = CFrame.lookAt(origin, origin + f)

	local radius = 3.7
	local segs = 8
	local arcDeg = 125
	local color = Color3.fromRGB(255, 240, 200)
	local thick = 0.3
	if heavy then
		radius = 4.8; segs = 12; arcDeg = 155
		color = Color3.fromRGB(255, 165, 60); thick = 0.42
	elseif ult then
		radius = 6.2; segs = 16; arcDeg = 360
		color = GOLD_BRIGHT; thick = 0.5
	end
	-- v3: ⚔ 전용 황금검 패스 — 내 베기 궤적이 황금빛으로 빛난다
	local golden = (caster == player.Character) and (state.passes ~= nil) and (state.passes.GoldenSword == true)
	if golden and not ult then
		color = heavy and Color3.fromRGB(255, 190, 40) or GOLD_BRIGHT
		thick = thick + 0.08
	end
	local sgn = 1
	if kind == "light" and stage == 2 then sgn = -1 end

	local segLen = (2 * math.pi * radius * (arcDeg / 360)) / segs * 1.25
	for i = 1, segs do
		local p = (i - 1) / math.max(segs - 1, 1)
		local a = -math.rad(arcDeg / 2) * sgn + sgn * p * math.rad(arcDeg)
		local px = math.sin(a) * radius
		local py = math.cos(a) * radius * 0.92
		local segCF = baseCF * CFrame.new(px, py, -0.5 + math.sin(a) * 0.25) * CFrame.Angles(0, 0, -a * sgn)
		local part = fxPart("SlashArc", Vector3.new(segLen, thick, 0.2), segCF, color, Enum.Material.Neon, 0.1)
		local d = (i - 1) * 0.012
		task.delay(d, function()
			if part and part.Parent then
				tween(part, heavy and 0.32 or 0.24, { Transparency = 1, Size = Vector3.new(segLen * 1.15, thick * 0.6, 0.2) })
			end
		end)
		destroyLater(part, d + (heavy and 0.4 or 0.3))
	end
end

-- 피격 스파크 + 별가루
local function spawnHitSpark(pos, scale)
	if not pos then return end
	local n = 6
	for i = 1, n do
		local ang = (i / n) * math.pi * 2 + math.random() * 0.5
		local el = (math.random() - 0.3) * 1.4
		local dir = Vector3.new(math.cos(ang), el, math.sin(ang)).Unit
		local part = fxPart("HitSpark", Vector3.new(0.22, 0.22, 0.85 * (scale or 1)), CFrame.lookAt(pos, pos + dir), Color3.fromRGB(255, 235, 170), Enum.Material.Neon, 0.05)
		tween(part, 0.28, { CFrame = CFrame.lookAt(pos + dir * 3.6 * (scale or 1), pos + dir * 4.6), Transparency = 1 })
		destroyLater(part, 0.32)
	end
	local flashBall = fxPart("HitFlash", Vector3.new(1.8, 1.8, 1.8) * (scale or 1), CFrame.new(pos), Color3.fromRGB(255, 250, 220), Enum.Material.Neon, 0.15)
	flashBall.Shape = Enum.PartType.Ball
	tween(flashBall, 0.18, { Size = Vector3.new(3.4, 3.4, 3.4) * (scale or 1), Transparency = 1 })
	destroyLater(flashBall, 0.22)
end

-- 방패로 막았을 때: 푸른 스파크
local function spawnBlockSpark(pos)
	if not pos then return end
	for i = 1, 5 do
		local ang = (i / 5) * math.pi * 2
		local dir = Vector3.new(math.cos(ang), 0.5 + math.sin(ang * 2) * 0.4, math.sin(ang)).Unit
		local part = fxPart("BlockSpark", Vector3.new(0.2, 0.2, 0.7), CFrame.lookAt(pos, pos + dir), Color3.fromRGB(150, 215, 255), Enum.Material.Neon, 0.05)
		tween(part, 0.25, { CFrame = CFrame.lookAt(pos + dir * 2.8, pos + dir * 3.6), Transparency = 1 })
		destroyLater(part, 0.3)
	end
end

-- 완벽 패링: 황금 충격파 링 2겹 + 별 모양 스파크 (v3: 황금검 보유 시 더 크고 화려하게)
local function spawnParryFx(pos, strong)
	if not pos then return end
	local ringCount = strong and 3 or 2
	for ring = 1, ringCount do
		local p = fxPart("ParryRing", Vector3.new(0.3, 2.2, 2.2), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), GOLD_BRIGHT, Enum.Material.Neon, 0.05)
		p.Shape = Enum.PartType.Cylinder
		local d = (ring - 1) * 0.07
		task.delay(d, function()
			if p and p.Parent then
				tween(p, 0.45, { Size = Vector3.new(0.18, 15 + ring * 7, 15 + ring * 7), Transparency = 1 })
			end
		end)
		destroyLater(p, d + 0.5)
	end
	for i = 1, (strong and 14 or 10) do
		local ang = (i / 10) * math.pi * 2
		local dir = Vector3.new(math.cos(ang), 0.15 + math.abs(math.sin(ang)), math.sin(ang)).Unit
		local part = fxPart("ParrySpark", Vector3.new(0.3, 0.3, 1.1), CFrame.lookAt(pos, pos + dir), GOLD_BRIGHT, Enum.Material.Neon, 0.02)
		tween(part, 0.34, { CFrame = CFrame.lookAt(pos + dir * 6, pos + dir * 7.5), Transparency = 1 })
		destroyLater(part, 0.4)
	end
	local ball = fxPart("ParryFlash", Vector3.new(2.4, 2.4, 2.4), CFrame.new(pos), Color3.fromRGB(255, 248, 200), Enum.Material.Neon, 0.05)
	ball.Shape = Enum.PartType.Ball
	tween(ball, 0.2, { Size = Vector3.new(7, 7, 7), Transparency = 1 })
	destroyLater(ball, 0.25)
end

-- 가드 브레이크: 주황 충격파 + 부서진 방패 파편
local function spawnGuardBreakFx(pos)
	if not pos then return end
	local ring = fxPart("GuardBreakRing", Vector3.new(0.3, 2.4, 2.4), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(255, 130, 50), Enum.Material.Neon, 0.05)
	ring.Shape = Enum.PartType.Cylinder
	tween(ring, 0.38, { Size = Vector3.new(0.2, 12, 12), Transparency = 1 })
	destroyLater(ring, 0.42)
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2
		local dir = Vector3.new(math.cos(ang), 0.35 + math.random() * 0.5, math.sin(ang)).Unit
		local part = fxPart("ShieldShard", Vector3.new(0.5, 0.14, 0.5), CFrame.new(pos) * CFrame.Angles(ang, ang * 1.3, ang * 0.7), Color3.fromRGB(190, 50, 40), Enum.Material.Plastic, 0.05)
		tween(part, 0.45, { CFrame = CFrame.new(pos + dir * 4.5) * CFrame.Angles(ang * 3, ang * 2, ang * 4), Transparency = 1 })
		destroyLater(part, 0.5)
	end
end

-- 회피: 하늘색 물결
local function spawnDodgeFx(pos)
	if not pos then return end
	local ring = fxPart("DodgeRing", Vector3.new(0.2, 2, 2), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(150, 230, 255), Enum.Material.Neon, 0.15)
	ring.Shape = Enum.PartType.Cylinder
	tween(ring, 0.28, { Size = Vector3.new(0.15, 7, 7), Transparency = 1 })
	destroyLater(ring, 0.3)
end

-- 기절: 머리 위 별
local function spawnStunFx(caster)
	local root = getRoot(caster)
	if not root then return end
	local pos = root.Position + Vector3.new(0, 2.8, 0)
	local host = fxPart("StunStarsHost", Vector3.new(0.1, 0.1, 0.1), CFrame.new(pos), GOLD_BRIGHT, Enum.Material.Neon, 1)
	local bb = Instance.new("BillboardGui")
	bb.Name = "StunStars"
	bb.Size = UDim2.new(0, 140, 0, 50)
	bb.AlwaysOnTop = true
	bb.Parent = host
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Garamond
	lbl.TextSize = 34
	lbl.Text = "💫 ✨ 💫"
	lbl.TextColor3 = Color3.fromRGB(170, 230, 255)
	lbl.Parent = bb
	destroyLater(host, 1.4)
end

-- 궁극기 시작: 거대한 황금 원 + 기둥 광선
local function spawnUltFx(caster, pos)
	local ring = fxPart("UltRing", Vector3.new(0.4, 4, 4), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), GOLD_BRIGHT, Enum.Material.Neon, 0.05)
	ring.Shape = Enum.PartType.Cylinder
	tween(ring, 0.65, { Size = Vector3.new(0.3, 34, 34), Transparency = 1 })
	destroyLater(ring, 0.7)
	local beam = fxPart("UltBeam", Vector3.new(2.2, 26, 2.2), CFrame.new(pos + Vector3.new(0, 12, 0)), Color3.fromRGB(255, 230, 140), Enum.Material.Neon, 0.25)
	tween(beam, 0.75, { Transparency = 1, Size = Vector3.new(5, 30, 5) })
	destroyLater(beam, 0.8)
	-- 황금 검 5자루가 주위에 원을 그리며 떠오른다
	for i = 1, 5 do
		local ang = (i / 5) * math.pi * 2
		local off = Vector3.new(math.cos(ang) * 5, 3.5, math.sin(ang) * 5)
		local sword = fxPart("UltSword", Vector3.new(0.28, 4.2, 0.28), CFrame.lookAt(pos + off, pos + off + Vector3.new(0, 1, 0)), GOLD_BRIGHT, Enum.Material.Neon, 0.1)
		tween(sword, 0.8, { CFrame = CFrame.lookAt(pos + off * 1.1 + Vector3.new(0, 3, 0), pos + off * 1.1 + Vector3.new(0, 4, 0)) * CFrame.Angles(math.rad(90), 0, 0), Transparency = 1 })
		destroyLater(sword, 0.9)
	end
end

-- 궁극기 연속 참격: 사방으로 뻗는 황금 칼자국
local function spawnUltSlashFx(pos, index)
	local center = pos + Vector3.new(0, 1.4, 0)
	local baseAng = index * 0.7
	for i = 1, 3 do
		local ang = baseAng + i * (math.pi * 2 / 3)
		local elev = (i - 2) * 0.5 + (index % 2) * 0.4
		local dir = Vector3.new(math.cos(ang), elev, math.sin(ang)).Unit
		local start = center - dir * 7
		local mid = center + dir * 0.5
		local part = fxPart("UltSlash", Vector3.new(0.45, 0.35, 14), CFrame.lookAt(start, start + dir), GOLD_BRIGHT, Enum.Material.Neon, 0.02)
		part.CFrame = CFrame.lookAt(mid, mid + dir)
		tween(part, 0.28, { Transparency = 1, Size = Vector3.new(0.45, 0.2, 20) })
		destroyLater(part, 0.32)
	end
end

-- 궁극기 마무리 폭발
local function spawnUltBurstFx(pos)
	for ring = 1, 3 do
		local p = fxPart("UltBurstRing", Vector3.new(0.35, 3, 3), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), GOLD_BRIGHT, Enum.Material.Neon, 0.03)
		p.Shape = Enum.PartType.Cylinder
		local d = (ring - 1) * 0.08
		task.delay(d, function()
			if p and p.Parent then
				tween(p, 0.55, { Size = Vector3.new(0.25, 30 + ring * 8, 30 + ring * 8), Transparency = 1 })
			end
		end)
		destroyLater(p, d + 0.6)
	end
	local ball = fxPart("UltBurstBall", Vector3.new(4, 4, 4), CFrame.new(pos + Vector3.new(0, 1.5, 0)), Color3.fromRGB(255, 245, 200), Enum.Material.Neon, 0.05)
	ball.Shape = Enum.PartType.Ball
	tween(ball, 0.3, { Size = Vector3.new(20, 20, 20), Transparency = 1 })
	destroyLater(ball, 0.35)
end

-- 데미지 숫자 (월드 빌보드)
local function spawnDamageNumber(pos, amount, isUlt, isReflect)
	if not pos then return end
	local rnd = Vector3.new((math.random() - 0.5) * 1.6, math.random() * 0.6 + 0.4, (math.random() - 0.5) * 1.6)
	local host = fxPart("DmgHost", Vector3.new(0.1, 0.1, 0.1), CFrame.new(pos + rnd), GOLD_BRIGHT, Enum.Material.Neon, 1)
	local bb = Instance.new("BillboardGui")
	bb.Name = "DmgGui"
	bb.Size = UDim2.new(0, 130, 0, 46)
	bb.AlwaysOnTop = true
	bb.Parent = host
	local lbl = Instance.new("TextLabel")
	lbl.Name = "DmgLabel"
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Garamond
	lbl.TextSize = isUlt and 36 or 28
	lbl.TextColor3 = isReflect and Color3.fromRGB(255, 235, 150) or (isUlt and GOLD_BRIGHT or Color3.fromRGB(255, 246, 225))
	lbl.TextStrokeColor3 = BLACK
	lbl.TextStrokeTransparency = 0.15
	local rounded = math.floor((amount or 0) * 10 + 0.5) / 10
	local txt
	if math.abs(rounded - math.floor(rounded + 0.5)) < 0.01 then
		txt = string.format("-%d", math.floor(rounded + 0.5))
	else
		txt = string.format("-%.1f", rounded)
	end
	if isReflect then txt = "⚡ " .. txt end
	lbl.Text = txt
	lbl.Parent = bb
	tween(host, 0.65, { CFrame = CFrame.new(pos + rnd + Vector3.new(0, 2.4, 0)) })
	destroyLater(host, 0.75)
end

-- 반투명 대시 잔상
-- v3.1 수정: 악세서리(왕관 등)의 Handle 이 MeshPart 인 경우 `d.Shape` 가 존재하지 않아
--   "Shape is not a valid member of MeshPart" 런타임 에러가 났다. 이제
--   ① 악세서리(Accoutrement/Accessory) 파츠는 잔상에서 건너뛰고(머리 위 장식은 네온 박스로 그리지 않음),
--   ② Shape 는 순수 Part 일 때만 복사하며(MeshPart·Union 등은 기본 Block),
--   ③ 파츠 1개 처리 실패가 대시 잔상 전체를 멈추지 않도록 파츠마다 pcall 로 보호한다.
local function spawnAfterimage(character, color)
	if not character then return end
	local okDesc, parts = pcall(function() return character:GetDescendants() end)
	if not okDesc or type(parts) ~= "table" then return end
	local count = 0
	for _, d in ipairs(parts) do
		if count > 26 then break end
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			local isAccessory = false
			local okAcc = pcall(function()
				isAccessory = d:FindFirstAncestorOfClass("Accoutrement") ~= nil
			end)
			if not okAcc then isAccessory = true end
			local tr = 1
			pcall(function() tr = d.Transparency end)
			if (not isAccessory) and tr < 0.9 then
				count = count + 1
				pcall(function()
					local g = Instance.new("Part")
					g.Name = "Afterimage"
					g.Size = d.Size
					g.CFrame = d.CFrame
					-- Shape 는 Part 전용 속성 (MeshPart 등에서 읽으면 에러)
					if d:IsA("Part") then
						g.Shape = d.Shape
					end
					g.Anchored = true
					g.CanCollide = false
					g.CanQuery = false
					g.CanTouch = false
					g.CastShadow = false
					g.Material = Enum.Material.Neon
					g.Color = color or Color3.fromRGB(120, 205, 255)
					g.Transparency = 0.55
					g.Parent = fxFolder
					tween(g, 0.3, { Transparency = 1 })
					destroyLater(g, 0.34)
				end)
			end
		end
	end
end

--==========================================================================
-- 6. 카메라 쉐이크 / 화면 플래시 / 팝업
--==========================================================================
local shake = { active = false, base = nil, power = 0, untilT = 0 }
local function triggerShake(power, duration)
	local cam = workspace.CurrentCamera
	if not cam then return end
	local t = os.clock()
	if not shake.active then
		shake.base = cam.CFrame
		shake.active = true
	end
	if power > shake.power then shake.power = power end
	local untilT = t + (duration or 0.2)
	if untilT > shake.untilT then shake.untilT = untilT end
end

local function flashScreen(color, startTransparency, duration)
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = startTransparency
	tween(flash, duration or 0.3, { BackgroundTransparency = 1 })
end

local bigPopupUntil = 0
local toastUntil = 0

local function showBigPopup(text, sub, color, duration)
	bigPopup.Text = text
	bigPopup.TextColor3 = color or GOLD_BRIGHT
	bigPopup.TextTransparency = 0
	bigPopup.Visible = true
	subPopup.Text = sub or ""
	subPopup.Visible = (sub ~= nil and sub ~= "")
	subPopup.TextTransparency = 0
	bigPopupUntil = os.clock() + (duration or 1.15)
end

local function showToast(text, color)
	toastLabel.Text = text
	toastLabel.TextColor3 = color or GOLD_BRIGHT
	toastLabel.TextTransparency = 0
	toastLabel.Visible = true
	toastUntil = os.clock() + 1.5
end
showToastV2 = function(text, color)
	showToast(text, color)
end

local function handlePopup(fx)
	local key = fx.key
	if not key then return end
	local color = POPUP_COLORS[key] or GOLD_BRIGHT
	local text = L(key)
	local sub = nil
	if key == "parry" then
		text = L("parry")
		if fx.reflect then
			sub = string.format(L("parry_sub"), fx.reflect)
		end
	elseif key == "parried" then
		text = L("parried")
		if fx.reflect then
			sub = string.format(L("parried_sub"), fx.reflect)
		end
	elseif key == "guardbreak" then
		text = L("guardbreak")
		sub = L("guardbreak_sub")
	elseif key == "guardbreak_self" then
		text = L("guardbreak_self")
		sub = L("guardbreak_self_sub")
	elseif key == "ult_cast" then
		text = L("ult_cast")
		sub = L("ult_cast_sub")
	elseif key == "death" then
		text = L("death")
		sub = L("death_sub")
	elseif key == "kill" then
		text = string.format(L("kill_fmt"), tostring(fx.value or 0))
	end

	if key == "death" then
		-- 사망 오버레이로 대신 표시
		showBigPopup(text, sub, color, 1.6)
		return
	end
	if BIG_KEYS[key] then
		local dur = 1.15
		if key == "parry" then dur = 1.05 end
		if key == "ult_cast" then dur = 1.3 end
		if key == "ult_not_ready" or key == "cant_act" then dur = 0.9 end
		showBigPopup(text, sub, color, dur)
	else
		showToast(text, color)
	end
end

--==========================================================================
-- 7. 클라이언트 상태 & HUD 갱신
--==========================================================================
local dashReadyAt = 0
local stunUntilLocal = 0
local invulnUntilLocal = 0
local comboExpireLocal = 0
local keyDownF = false
local character = player.Character
local localAttack = nil
local localUlt = nil
local localDash = nil
local dashPendingUntil = 0

local function updateHUD(now)
	-- 체력
	local maxHp = math.max(state.maxHp or 100, 1)
	local hpRatio = math.clamp((state.hp or 0) / maxHp, 0, 1)
	hpFill.Size = UDim2.new(hpRatio, 0, 1, 0)
	hpText.Text = string.format(L("hp_fmt"), math.ceil(state.hp or 0), math.floor(maxHp))

	-- 대시
	local dashRemain = dashReadyAt - now
	if dashRemain < 0 then dashRemain = 0 end
	local dashRatio = 1 - math.clamp(dashRemain / T.DASH_CD, 0, 1)
	dashFill.Size = UDim2.new(dashRatio, 0, 1, 0)
	if dashRatio >= 0.999 then
		dashText.Text = L("dash_ready")
		dashFill.BackgroundColor3 = CYAN
	else
		dashText.Text = string.format(L("dash_cd_fmt"), dashRemain)
		dashFill.BackgroundColor3 = Color3.fromRGB(60, 110, 140)
	end

	-- 궁극기
	local ultRatio = math.clamp((state.ult or 0) / 100, 0, 1)
	ultFill.Size = UDim2.new(ultRatio, 0, 1, 0)
	if (state.ult or 0) >= 100 and not state.ultActive then
		ultText.Text = L("ult_ready")
		ultText.TextColor3 = GOLD_BRIGHT
		ultStroke.Transparency = 0.05 + 0.2 * (0.5 + 0.5 * math.sin(now * 9))
		ultStroke.Thickness = 3
	else
		ultText.Text = string.format(L("ult_fmt"), math.floor((state.ult or 0) + 0.5))
		ultText.TextColor3 = PARCHMENT
		ultStroke.Transparency = 0.3
		ultStroke.Thickness = 1.5
	end

	-- 킬 / 승 / 패 / 연승 / 골드 (v2: 연승은 매칭 승리 연속 기록)
	killsValue.Text = tostring(state.kills or 0)
	winsValue.Text = tostring(state.wins or 0)
	lossesValue.Text = tostring(state.losses or 0)
	streakValue.Text = tostring(state.winStreak or 0)
	goldValue.Text = tostring(state.gold or 0)

	-- v2: 칭호 · 시즌 · 경기 신청 버튼 (v3: VIP 패스 보유 시 칭호 앞 [VIP] 황금 태그)
	local vipPrefix = ((state.passes ~= nil) and (state.passes.VIP == true)) and "[VIP] " or ""
	titleLabel.Text = vipPrefix .. string.format(L("title_fmt"), titleName(state.titleTier or 1))
	local sid = tostring(state.seasonId or "")
	local wantSeason = (sid ~= "") and string.format(L("season_fmt"), sid) or L("season_fmt")
	if seasonLabel.Text ~= wantSeason then seasonLabel.Text = wantSeason end
	if state.inMatch then
		queueButton.Text = L("queue_in_match")
	elseif state.queueMode then
		queueButton.Text = string.format(L("queue_cancel_fmt"), tostring(state.queueMode))
	elseif state.matchPhase == "countdown" and state.reservedMode then
		queueButton.Text = string.format(L("queue_cancel_fmt"), tostring(state.reservedMode))
	else
		queueButton.Text = L("queue_btn")
	end
	if queueModal.Visible then updateQueueModal() end
	if passShopModal.Visible then updatePassModal() end

	-- v2: 카운트다운 (참가 예약자에게만 표시)
	local inCd = (state.matchPhase == "countdown") and (state.reservedMode ~= nil) and ((state.matchCountdown or 0) > 0)
	if inCd then
		countdownLabel.Visible = true
		countdownLabel.Text = string.format(L("countdown_fmt"), tostring(state.matchMode or state.reservedMode or ""), math.max(1, math.ceil(state.matchCountdown or 0)))
		countdownSub.Visible = true
		countdownSub.Text = L("countdown_sub")
	else
		countdownLabel.Visible = false
		countdownSub.Visible = false
	end

	-- v2: 경기 배너 (진행 중: 모드 · 팀 · 남은 시간 / 결과 대기)
	if state.inMatch and state.matchPhase == "fighting" then
		matchBanner.Visible = true
		local teamTxt = (state.team == "A") and L("team_a") or L("team_b")
		matchBanner.Text = string.format(L("match_banner_fmt"), tostring(state.matchMode or "1v1"), teamTxt, math.max(0, math.ceil(state.matchRemain or 0)))
	elseif state.inMatch and state.matchPhase == "result" then
		matchBanner.Visible = true
		matchBanner.Text = L("match_result_banner")
	else
		matchBanner.Visible = false
	end

	-- v3: 전투 중(경기 진행·결과 대기)에는 시야를 가리는 상단 간판(TopBar)과 모달을 숨기고
	--     전투 최소 HUD(내 체력·상대 체력·타이머·대시/궁 쿨다운)만 남긴다. 로비로 돌아오면 다시 표시.
	-- v3.1: TopBar 는 기본 숨김이고 왼쪽 미니 메뉴 버튼으로만 연다. 결투 중에는 열려 있던 패널을
	--       자동으로 닫고 왼쪽 메뉴 버튼도 숨긴다(로비 복귀 시 메뉴 버튼만 다시 표시).
	local inCombat = state.inMatch == true
	local inFight = inCombat and state.matchPhase == "fighting"
	if inCombat then
		if menuOpen then setMenuOpen(false) end
		topBar.Visible = false
	else
		topBar.Visible = menuOpen
	end
	menuButton.Visible = not inCombat
	if inCombat then
		if queueModal.Visible then queueModal.Visible = false end
		if rankingModal.Visible then rankingModal.Visible = false end
		if passShopModal.Visible then passShopModal.Visible = false end
	end
	if inFight then
		combatHud.Visible = true
		local foeMax = math.max(state.foeMaxHp or 0, 1)
		local foeHp = math.clamp(state.foeHp or 0, 0, foeMax)
		combatFoeFill.Size = UDim2.new(foeHp / foeMax, 0, 1, 0)
		local foeName = tostring(state.foeName or "")
		if foeName ~= "" then
			combatFoeLabel.Text = string.format(L("combat_foe_single_fmt"), foeName, math.ceil(foeHp), math.floor(foeMax))
		else
			combatFoeLabel.Text = string.format(L("combat_foe_fmt"), math.ceil(foeHp), math.floor(foeMax))
		end
	else
		combatHud.Visible = false
	end

	-- v3.2: 📱 터치 전투 버튼 — 터치 기기에서만 표시 · 모달/메뉴가 열리면 숨김 · 로비는 반투명, 결투 중 선명
	local modalOpenNow = uiKit.modalOpen()
	local showTouch = uiKit.isTouch() and (not modalOpenNow) and (not menuOpen)
	if touchUI.pad.Visible ~= showTouch then touchUI.pad.Visible = showTouch end
	if showTouch then
		local inMatchNow = state.inMatch == true
		local bgAlpha = inMatchNow and 0.06 or 0.34
		local btnSlash = touchUI.buttons.TouchSlash
		local btnHeavy = touchUI.buttons.TouchHeavy
		local btnBlock = touchUI.buttons.TouchBlock
		local btnDash = touchUI.buttons.TouchDash
		local btnUlt = touchUI.buttons.TouchUlt
		if btnSlash and btnSlash.BackgroundTransparency ~= bgAlpha then
			btnSlash.BackgroundTransparency = bgAlpha
			btnHeavy.BackgroundTransparency = bgAlpha
			btnBlock.BackgroundTransparency = bgAlpha
			btnDash.BackgroundTransparency = bgAlpha
			btnUlt.BackgroundTransparency = bgAlpha
		end
		-- 🛡️ 막기/패링 홀드 중이면 버튼이 파랗게 · 문구 "막는 중"
		local held = (keyDownF == true) or (state.blocking == true)
		if btnBlock and (btnBlock:GetAttribute("vHeld") == true) ~= held then
			btnBlock:SetAttribute("vHeld", held)
			btnBlock.Text = held and L("touch_blocking") or L("touch_block")
			btnBlock.BackgroundColor3 = held and Color3.fromRGB(40, 92, 140) or PANEL_BG2
			local heldStroke = btnBlock:FindFirstChildOfClass("UIStroke")
			if heldStroke then heldStroke.Color = held and CYAN or Color3.fromRGB(120, 190, 255) end
		end
		-- ⚡ 대시 준비/쿨다운
		if btnDash then
			local dashReadyNow = dashReadyAt <= now
			if (btnDash:GetAttribute("vReady") == true) ~= dashReadyNow then
				btnDash:SetAttribute("vReady", dashReadyNow)
				btnDash.BackgroundColor3 = dashReadyNow and Color3.fromRGB(24, 58, 84) or Color3.fromRGB(30, 28, 26)
				btnDash.TextColor3 = dashReadyNow and Color3.fromRGB(190, 240, 255) or Color3.fromRGB(150, 140, 125)
			end
		end
		-- 🌟 궁극기 게이지 100% → 황금빛 강조(테두리 반짝임)
		if btnUlt then
			local ultReadyNow = (state.ult or 0) >= 100 and not state.ultActive
			if (btnUlt:GetAttribute("vUltReady") == true) ~= ultReadyNow then
				btnUlt:SetAttribute("vUltReady", ultReadyNow)
				btnUlt.BackgroundColor3 = ultReadyNow and Color3.fromRGB(128, 92, 18) or Color3.fromRGB(60, 44, 18)
				btnUlt.TextColor3 = ultReadyNow and GOLD_BRIGHT or PARCHMENT
				local ultStroke = btnUlt:FindFirstChildOfClass("UIStroke")
				if ultStroke then
					ultStroke.Color = ultReadyNow and GOLD_BRIGHT or GOLD
					ultStroke.Thickness = ultReadyNow and 3 or 2
				end
			end
			if ultReadyNow then
				local pulse = 0.5 + 0.5 * math.sin(now * 9)
				local ultStroke = btnUlt:FindFirstChildOfClass("UIStroke")
				if ultStroke then ultStroke.Transparency = 0.05 + 0.2 * pulse end
				btnUlt.BackgroundColor3 = Color3.fromRGB(math.floor(122 + 34 * pulse), 88 + math.floor(18 * pulse), 16)
			end
		end
	end

	-- 연타
	if (state.comboStage or 0) >= 2 and now < (comboExpireLocal or 0) then
		comboLabel.Text = string.format(L("combo_fmt"), state.comboStage)
	else
		comboLabel.Text = ""
	end

	-- 상태 표시줄
	local tags = {}
	if now < stunUntilLocal then
		tags[#tags + 1] = string.format(L("status_stun"), stunUntilLocal - now)
	elseif state.ultActive then
		tags[#tags + 1] = L("status_ult")
	elseif state.blocking then
		tags[#tags + 1] = L("status_block")
	end
	if invulnUntilLocal > now then
		tags[#tags + 1] = L("status_invuln")
	end
	statusLabel.Text = table.concat(tags, "   ·   ")

	-- 사망 오버레이
	local dead = (state.alive == false)
	if deathOverlay.Visible ~= dead then
		deathOverlay.Visible = dead
		if dead then
			deathTitle.Text = L("death_title")
			deathSub.Text = L("death_sub")
		end
	end
	if dead then
		local wantSub = state.inMatch and L("death_sub_match") or L("death_sub")
		if deathSub.Text ~= wantSub then deathSub.Text = wantSub end
	end

	-- 팝업 페이드
	if bigPopup.Visible and now > bigPopupUntil then
		bigPopup.Visible = false
	end
	if subPopup.Visible and now > bigPopupUntil then
		subPopup.Visible = false
	end
	if toastLabel.Visible and now > toastUntil then
		toastLabel.Visible = false
	end
end

local function applyLanguage()
	killsCap.Text = L("kills")
	winsCap.Text = L("wins")
	lossesCap.Text = L("losses")
	streakCap.Text = L("streak")
	goldCap.Text = L("gold")
	uiKit.refreshGuide()
	langButton.Text = L("lang_btn")
	refreshMenuText()
	deathTitle.Text = L("death_title")
	deathSub.Text = L("death_sub")
	-- v2 모달/버튼 문자열
	queueButton.Text = L("queue_btn")
	rankButton.Text = L("rank_btn")
	queueModalTitle.Text = L("queue_modal_title")
	queueModalSub.Text = L("queue_modal_sub")
	botDuelButton.Text = L("queue_bot_duel")
	botDuelSub.Text = L("queue_bot_duel_sub")
	queueHint.Text = L("queue_hint")
	queueClose.Text = L("close")
	for _, mode in ipairs(MODE_ORDER) do
		local row = queueRows[mode]
		if row then
			row.name.Text = L(MODE_LABEL_KEY[mode])
		end
	end
	rankModalTitle.Text = L("rank_modal_title")
	rankClose.Text = L("close")
	for _, col in ipairs(RANK_COLS) do
		local h = rankHeaders[col.name]
		if h then h.Text = L(col.key) end
	end
	renderRankingModal()
	-- v3: 패스 상점 문자열
	passButton.Text = L("pass_btn")
	passModalTitle.Text = L("pass_modal_title")
	passModalSub.Text = L("pass_modal_sub")
	passHint.Text = L("pass_test_hint")
	passClose.Text = L("close")
	for _, key in ipairs(PASS_ORDER) do
		local row = passRows[key]
		if row then
			row.name.Text = L(PASS_NAME_KEY[key])
			row.desc.Text = L(PASS_DESC_KEY[key])
		end
	end
	updatePassModal()
	-- v3.2: 터치 버튼 문구 한/영 전환 (막기 홀드 중이면 '막는 중' 유지)
	for name, key in pairs(touchUI.labelKey) do
		local b = touchUI.buttons[name]
		if b then
			if name == "TouchBlock" and ((keyDownF == true) or (state.blocking == true)) then
				b.Text = L("touch_blocking")
			else
				b.Text = L(key)
			end
		end
	end
	updateHUD(os.clock())
end

langButton.Activated:Connect(function()
	lang = (lang == "ko") and "en" or "ko"
	applyLanguage()
	-- 머리 위 칭호 BillboardGui 도 서버에서 즉시 한/영 전환
	pcall(function() ActionRemote:FireServer("set_lang", lang) end)
end)
langButton.MouseButton1Click:Connect(function()
	-- Activated 가 없는 환경(터치 등)을 위한 보조 연결
end)

--==========================================================================
-- 8. 캐릭터 리그 포즈 (검 휘두르기 · 방패 들기 · 기절 · 대시 · 궁극기)
--==========================================================================
local rig = {}
local smoothPose = { rsx = 0, rsy = 0.08, rsz = 0, lsx = 0.1, lsy = 0, lsz = -0.08, nk = 0, rex = 0, lex = 0 }

local function setupRig(char)
	rig = { rs = nil, ls = nil, re = nil, le = nil, nk = nil }
	if not char then return rig end
	local ok = pcall(function()
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("Motor6D") then
				local n = string.lower(d.Name)
				n = string.gsub(n, "%s", "")
				if n == "rightshoulder" then rig.rs = d; rig.rsBase = d.C0
				elseif n == "leftshoulder" then rig.ls = d; rig.lsBase = d.C0
				elseif n == "rightelbow" then rig.re = d; rig.reBase = d.C0
				elseif n == "leftelbow" then rig.le = d; rig.leBase = d.C0
				elseif n == "neck" then rig.nk = d; rig.nkBase = d.C0
				end
			end
		end
	end)
	if not ok then rig = {} end
	return rig
end

local function setJoint(motor, base, rx, ry, rz)
	if not motor or not base then return end
	if math.abs(rx) < 1e-5 and math.abs(ry) < 1e-5 and math.abs(rz) < 1e-5 then
		motor.C0 = base
	else
		local p = base.Position
		motor.C0 = CFrame.new(p) * CFrame.Angles(rx, ry, rz) * CFrame.new(-p) * base
	end
end

local function clamp01(v)
	if v < 0 then return 0 end
	if v > 1 then return 1 end
	return v
end
local function lerp(a, b, t)
	return a + (b - a) * t
end
local function easeOut(t)
	return 1 - (1 - t) * (1 - t)
end

local function canActLocal(now)
	if state.alive == false then return false end
	if now < stunUntilLocal then return false end
	if state.ultActive then return false end
	return true
end

local function updateRig(dt, now)
	if not character then return end
	local tgt = { rsx = 0, rsy = 0.08, rsz = 0, lsx = 0.1, lsy = 0, lsz = -0.08, nk = 0, rex = 0, lex = 0 }
	local direct = false
	local stunned = now < stunUntilLocal

	if stunned then
		tgt.rsx = -0.4; tgt.rsz = 0.55
		tgt.lsx = -0.4; tgt.lsz = -0.55
		tgt.nk = 0.35 + math.sin(now * 9) * 0.1
	elseif localUlt and (now - localUlt.startedAt) < T.ULT_DURATION then
		direct = true
		local p = clamp01((now - localUlt.startedAt) / T.ULT_DURATION)
		if p < 0.5 then
			local k = easeOut(p / 0.5)
			tgt.rsx = lerp(0.1, 2.6, k); tgt.rsy = lerp(0.08, -0.5, k); tgt.rsz = lerp(0, -0.2, k)
			tgt.lsx = lerp(0.1, 2.3, k); tgt.lsy = lerp(0, 0.5, k); tgt.lsz = lerp(0, 0.2, k)
			tgt.nk = -0.15
		else
			local k = easeOut((p - 0.5) / 0.5)
			tgt.rsx = lerp(2.6, 0.3, k); tgt.rsy = lerp(-0.5, 0.6, k)
			tgt.lsx = lerp(2.3, 0.35, k); tgt.lsy = lerp(0.5, -0.6, k)
		end
	elseif localAttack and (now - localAttack.startedAt) < localAttack.total then
		direct = true
		local a = localAttack
		local el = now - a.startedAt
		if a.kind == "heavy" then
			if el < T.HEAVY_WINDUP then
				local k = el / T.HEAVY_WINDUP
				tgt.rsx = lerp(0.1, 2.55, k); tgt.rsy = lerp(0.08, -0.75, k); tgt.rsz = lerp(0, -0.25, k)
				tgt.rex = -0.4 * k; tgt.lsx = lerp(0.1, 0.55, k); tgt.lsz = -0.1
				tgt.nk = -0.08 * k
			elseif el < T.HEAVY_WINDUP + 0.11 then
				local k = easeOut((el - T.HEAVY_WINDUP) / 0.11)
				tgt.rsx = lerp(2.55, 0.25, k); tgt.rsy = lerp(-0.75, 0.55, k); tgt.rsz = lerp(-0.25, 0.2, k)
				tgt.rex = lerp(-0.4, 0.1, k); tgt.lsx = lerp(0.55, 0.25, k)
			else
				local k = clamp01((el - T.HEAVY_WINDUP - 0.11) / (T.HEAVY_TOTAL - T.HEAVY_WINDUP - 0.11))
				tgt.rsx = lerp(0.25, 0.1, k); tgt.rsy = lerp(0.55, 0.08, k); tgt.rsz = lerp(0.2, 0, k)
				tgt.rex = lerp(0.1, 0, k); tgt.lsx = lerp(0.25, 0.1, k)
			end
		else
			local stage = a.stage or 1
			local sgn = (stage == 2) and -1 or 1
			local wind = T.LIGHT_WINDUP
			local endRx, endRy, endRz
			if stage == 3 then
				endRx, endRy, endRz = 0.3, 0.08, 0
			else
				endRx, endRy, endRz = 0.55, 0.8 * sgn, 0.35 * sgn
			end
			if el < wind then
				local k = el / wind
				tgt.rsx = lerp(0.1, 2.25, k); tgt.rsy = lerp(0.08, -0.55 * sgn, k); tgt.rsz = lerp(0, -0.25 * sgn, k)
				tgt.rex = -0.3 * k
			elseif el < wind + 0.11 then
				local k = easeOut((el - wind) / 0.11)
				tgt.rsx = lerp(2.25, endRx, k)
				tgt.rsy = lerp(-0.55 * sgn, endRy, k)
				tgt.rsz = lerp(-0.25 * sgn, endRz, k)
				tgt.rex = lerp(-0.3, 0.1, k)
			else
				local k = clamp01((el - wind - 0.11) / (T.LIGHT_TOTAL - wind - 0.11))
				tgt.rsx = lerp(endRx, 0.1, k); tgt.rsy = lerp(endRy, 0.08, k); tgt.rsz = lerp(endRz, 0, k)
				tgt.rex = lerp(0.1, 0, k)
			end
		end
	elseif localDash and (now - localDash.startedAt) < localDash.duration + 0.12 then
		tgt.rsx = -0.7; tgt.rsy = 0.3
		tgt.lsx = -0.45; tgt.lsz = 0.3
		tgt.nk = -0.15
	elseif state.blocking or (keyDownF and canActLocal(now)) then
		tgt.lsx = 0.85; tgt.lsy = -0.22; tgt.lsz = -0.15
		tgt.rsx = 0.3; tgt.rsy = 0.3
		tgt.lex = -1.15; tgt.rex = -0.55
		tgt.nk = 0.05
	else
		tgt.rsx = 0.06 + math.sin(now * 1.7) * 0.05
		tgt.rsy = 0.08
		tgt.lsx = 0.1 + math.sin(now * 1.7 + 0.6) * 0.05
		tgt.lsz = -0.08
	end

	if direct then
		smoothPose.rsx = tgt.rsx; smoothPose.rsy = tgt.rsy; smoothPose.rsz = tgt.rsz
		smoothPose.lsx = tgt.lsx; smoothPose.lsy = tgt.lsy; smoothPose.lsz = tgt.lsz
		smoothPose.nk = tgt.nk; smoothPose.rex = tgt.rex; smoothPose.lex = tgt.lex
	else
		local alpha = 1 - math.exp(-dt * 16)
		for k, v in pairs(tgt) do
			smoothPose[k] = (smoothPose[k] or 0) + (v - (smoothPose[k] or 0)) * alpha
		end
	end

	setJoint(rig.rs, rig.rsBase, smoothPose.rsx, smoothPose.rsy, smoothPose.rsz)
	setJoint(rig.ls, rig.lsBase, smoothPose.lsx, smoothPose.lsy, smoothPose.lsz)
	setJoint(rig.re, rig.reBase, smoothPose.rex, 0, 0)
	setJoint(rig.le, rig.leBase, smoothPose.lex, 0, 0)
	setJoint(rig.nk, rig.nkBase, smoothPose.nk, 0, 0)
end

--==========================================================================
-- 9. 입력 처리
--==========================================================================
local nextLightAtLocal = 0
local nextHeavyAtLocal = 0
local comboStageLocal = 0

local function isTyping()
	local ok, focused = pcall(function()
		if UserInputService.GetFocusedTextBox then
			return UserInputService:GetFocusedTextBox()
		end
		return nil
	end)
	if ok and focused then return true end
	return false
end

local function onLight()
	local now = os.clock()
	if uiKit.modalOpen() then return end
	if not canActLocal(now) then return end
	if now < nextLightAtLocal then return end
	if localAttack and now < localAttack.startedAt + localAttack.total then return end
	if now < dashPendingUntil then return end
	if now > comboExpireLocal then comboStageLocal = 0 end
	comboStageLocal = (comboStageLocal % 3) + 1
	comboExpireLocal = now + T.COMBO_RESET
	nextLightAtLocal = now + T.LIGHT_CD
	localAttack = { kind = "light", stage = comboStageLocal, startedAt = now, total = T.LIGHT_TOTAL }
	-- 콤보 표시용 로컬 값 (서버 스냅샷이 오기 전까지)
	state.comboStage = comboStageLocal
	ActionRemote:FireServer("light")
	playSound(SFX.slash, nil, 0.5, 0.95 + math.random() * 0.15)
end

local function onHeavy()
	local now = os.clock()
	if uiKit.modalOpen() then return end
	if not canActLocal(now) then return end
	if now < nextHeavyAtLocal then return end
	if localAttack and now < localAttack.startedAt + localAttack.total then return end
	if now < dashPendingUntil then return end
	nextHeavyAtLocal = now + T.HEAVY_CD
	comboStageLocal = 0
	comboExpireLocal = 0
	localAttack = { kind = "heavy", stage = 1, startedAt = now, total = T.HEAVY_TOTAL }
	ActionRemote:FireServer("heavy")
	playSound(SFX.heavy, nil, 0.55, 1.0)
end

local function onDash()
	local now = os.clock()
	if uiKit.modalOpen() then return end
	if not canActLocal(now) then return end
	if now < dashReadyAt then return end
	if localDash and (now - localDash.startedAt) < localDash.duration then return end
	if now < dashPendingUntil then return end
	local dir = nil
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local move = hum and hum.MoveDirection
	if move and move.Magnitude > 0.1 then
		dir = Vector3.new(move.X, 0, move.Z)
	else
		local cam = workspace.CurrentCamera
		if cam then
			local lv = cam.CFrame.LookVector
			dir = Vector3.new(lv.X, 0, lv.Z)
		end
	end
	if not dir or dir.Magnitude < 0.05 then dir = Vector3.new(0, 0, -1) end
	dashPendingUntil = now + 0.25
	dashReadyAt = now + T.DASH_CD
	localAttack = nil
	ActionRemote:FireServer("dash", dir)
end

local function onUlt()
	local now = os.clock()
	if uiKit.modalOpen() then return end
	if not canActLocal(now) then return end
	if (state.ult or 0) < 100 then
		showToast(L("ult_not_ready"), Color3.fromRGB(220, 205, 180))
		ActionRemote:FireServer("ult")
		return
	end
	if (localAttack and now < localAttack.startedAt + localAttack.total) or (now < dashPendingUntil) then
		return
	end
	state.ult = 0
	localUlt = { startedAt = now }
	ActionRemote:FireServer("ult")
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if isTyping() then return end
	local key = input.KeyCode
	local ut = input.UserInputType
	if ut == Enum.UserInputType.MouseButton1 then
		onLight()
	elseif ut == Enum.UserInputType.MouseButton2 then
		onHeavy()
	elseif key == Enum.KeyCode.F then
		touchUI.blockStart()
	elseif key == Enum.KeyCode.Q or key == Enum.KeyCode.LeftShift then
		onDash()
	elseif key == Enum.KeyCode.X then
		onUlt()
	-- v3.2: 🎮 콘솔 게임패드 (Gamepad1~8) — RT 베기 · LT 강공 · LB/B 막기/패링 · X 대시 · Y 궁극기
	elseif uiKit.isGamepadInput(ut) then
		if key == Enum.KeyCode.ButtonR2 then
			onLight()
		elseif key == Enum.KeyCode.ButtonL2 then
			onHeavy()
		elseif key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.ButtonB then
			if not uiKit.modalOpen() then touchUI.blockStart() end
		elseif key == Enum.KeyCode.ButtonX then
			onDash()
		elseif key == Enum.KeyCode.ButtonY then
			onUlt()
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local key = input.KeyCode
	if key == Enum.KeyCode.F then
		touchUI.blockEnd()
	elseif (key == Enum.KeyCode.ButtonL1 or key == Enum.KeyCode.ButtonB) and uiKit.isGamepadInput(input.UserInputType) then
		touchUI.blockEnd()
	end
end)

--==========================================================================
-- 9-B. v3.2: 🛡️ 막기/패링 홀드 공통 로직 + 📱 터치 버튼 연결
--    F 키 · 터치 버튼(누르는 동안) · 패드 LB/B 모두 같은 blockStart/blockEnd 를 쓴다
--==========================================================================
touchUI.blockStart = function()
	if uiKit.modalOpen() then return end
	if keyDownF then return end
	keyDownF = true
	if canActLocal(os.clock()) then
		ActionRemote:FireServer("block")
	end
end
touchUI.blockEnd = function()
	if not keyDownF then return end
	keyDownF = false
	ActionRemote:FireServer("unblock")
end

-- 탭으로 발동하는 4개 버튼: 좌클릭·우클릭·Q/Shift·X 와 완전히 같은 함수를 호출한다
touchUI.buttons.TouchSlash.Activated:Connect(function() onLight() end)
touchUI.buttons.TouchHeavy.Activated:Connect(function() onHeavy() end)
touchUI.buttons.TouchDash.Activated:Connect(function() onDash() end)
touchUI.buttons.TouchUlt.Activated:Connect(function() onUlt() end)
-- 🛡️ 막기/패링: InputBegan/InputEnded(터치) 와 MouseButton1Down/Up(마우스·터치) 모두 처리
--   두 이벤트가 같은 누름에 함께 올 수 있어 blockStart/blockEnd 의 keyDownF 가드로 1번만 전송된다
touchUI.buttons.TouchBlock.InputBegan:Connect(function(input)
	if isTyping() then return end
	local ut = input and input.UserInputType
	if ut == Enum.UserInputType.Touch or ut == Enum.UserInputType.MouseButton1 then
		touchUI.blockStart()
	end
end)
touchUI.buttons.TouchBlock.InputEnded:Connect(function(input)
	local ut = input and input.UserInputType
	if ut == Enum.UserInputType.Touch or ut == Enum.UserInputType.MouseButton1 then
		touchUI.blockEnd()
	end
end)
touchUI.buttons.TouchBlock.MouseButton1Down:Connect(function()
	if isTyping() then return end
	touchUI.blockStart()
end)
touchUI.buttons.TouchBlock.MouseButton1Up:Connect(function()
	touchUI.blockEnd()
end)

--==========================================================================
-- 10. 서버 상태 수신
--==========================================================================
StateRemote.OnClientEvent:Connect(function(snap)
	if type(snap) ~= "table" then return end
	local now = os.clock()
	for k, v in pairs(snap) do
		state[k] = v
	end
	-- 서버는 없는 값을 "" 로 보낸다 (nil 은 전송되지 않아 이전 값이 남기 때문)
	if snap.team == "" then state.team = nil end
	if snap.queueMode == "" then state.queueMode = nil end
	if snap.matchMode == "" then state.matchMode = nil end
	if snap.reservedMode == "" then state.reservedMode = nil end
	dashReadyAt = now + (snap.dashCd or 0)
	if (snap.dashCd or 0) <= 0 then dashReadyAt = now end
	if (snap.stunned or 0) > 0 then
		stunUntilLocal = now + snap.stunned
		localAttack = nil
	else
		stunUntilLocal = 0
	end
	if (snap.invuln or 0) > 0 then
		invulnUntilLocal = now + snap.invuln
	end
	-- 기절/공격이 끝나고 F 를 계속 누르고 있으면 다시 방패 들기
	if keyDownF and snap.alive and (snap.stunned or 0) <= 0 and not snap.blocking and not snap.dashing and not snap.ultActive then
		ActionRemote:FireServer("block")
	end
	-- 연타 표시 만료
	if (snap.comboStage or 0) > 0 then
		comboExpireLocal = now + 1.1
	end
end)

--==========================================================================
-- 11. 서버 이펙트 수신
--==========================================================================
FxRemote.OnClientEvent:Connect(function(fx)
	if type(fx) ~= "table" then return end
	local kind = fx.type
	local now = os.clock()
	local ok, err = pcall(function()
		if kind == "slash" then
			local caster = fx.caster
			if caster then
				spawnSlashArc(caster, fx.kind, fx.stage)
				local pos = getRootPos(caster)
				if pos then
					if fx.kind == "heavy" then
						playSound(SFX.heavy, pos, 0.7, 0.95)
					elseif caster ~= character then
						playSound(SFX.slash, pos, 0.55, 0.95 + math.random() * 0.15)
					end
				end
				if fx.kind == "heavy" and caster == character then
					triggerShake(0.22, 0.12)
				end
			end
		elseif kind == "hit" then
			local pos = fx.pos
			spawnHitSpark(pos, fx.heavy and 1.5 or 1.0)
			local dmgNum = fx.amount
			if dmgNum == nil then
				dmgNum = fx.heavy and 32 or 14
			end
			spawnDamageNumber(pos, dmgNum, fx.ult, fx.reflect)
			playSound(SFX.metal, pos, 0.65, fx.heavy and 0.85 or 1.25)
		elseif kind == "hitConfirm" then
			triggerShake(fx.heavy and 0.36 or 0.14, fx.heavy and 0.18 or 0.1)
		elseif kind == "hitSelf" then
			triggerShake(fx.heavy and 0.6 or 0.28, 0.2)
			flashScreen(Color3.fromRGB(255, 60, 50), 0.55, 0.3)
		elseif kind == "block" then
			spawnBlockSpark(fx.pos)
			playSound(SFX.metal, fx.pos, 0.55, 0.7)
		elseif kind == "parry" then
			local goldenParry = (state.passes ~= nil) and (state.passes.GoldenSword == true)
			spawnParryFx(fx.pos, goldenParry)
			playSound(SFX.metal, fx.pos, 1.0, 1.5)
			playSound(SFX.ping, fx.pos, 0.55, 1.25)
			if fx.target == character or fx.attacker == character then
				triggerShake(0.5, 0.25)
				flashScreen(Color3.fromRGB(255, 225, 120), 0.45, 0.32)
			end
		elseif kind == "guardbreak" then
			spawnGuardBreakFx(fx.pos)
			playSound(SFX.metal, fx.pos, 0.9, 0.55)
			playSound(SFX.heavy, fx.pos, 0.6, 0.7)
		elseif kind == "dodge" then
			spawnDodgeFx(fx.pos)
			playSound(SFX.slash, fx.pos, 0.35, 1.7)
		elseif kind == "stun" then
			spawnStunFx(fx.caster)
		elseif kind == "popup" then
			handlePopup(fx)
		elseif kind == "shake" then
			local cam = workspace.CurrentCamera
			local okDist = true
			if fx.pos and cam then
				local d = (cam.CFrame.Position - fx.pos).Magnitude
				if d > 80 then okDist = false end
			end
			if okDist then triggerShake(fx.power or 0.3, fx.duration or 0.2) end
		elseif kind == "knockback" then
			local root = getRoot(character)
			if root and fx.velocity then
				root.AssemblyLinearVelocity = fx.velocity
			end
		elseif kind == "dashGrant" then
			dashPendingUntil = 0
			localDash = {
				dir = fx.dir or Vector3.new(0, 0, -1),
				startedAt = now,
				duration = fx.duration or T.DASH_DURATION,
				speed = fx.speed or T.DASH_SPEED,
				lastGhostAt = -1,
			}
			dashReadyAt = now + T.DASH_CD
			triggerShake(0.15, 0.1)
			playSound(SFX.slash, getRootPos(character), 0.5, 1.85)
		elseif kind == "dash" then
			if fx.caster and fx.caster ~= character then
				spawnAfterimage(fx.caster)
				local target = fx.caster
				task.delay(0.07, function()
					if target and target.Parent then spawnAfterimage(target) end
				end)
			end
		elseif kind == "ult" then
			local pos = getRootPos(fx.caster)
			if pos then spawnUltFx(fx.caster, pos) end
			playSound(SFX.heavy, pos, 0.9, 0.6)
			if fx.caster == character then
				flashScreen(Color3.fromRGB(255, 225, 120), 0.55, 0.45)
				triggerShake(0.7, 0.5)
				localUlt = { startedAt = now }
			end
		elseif kind == "ultSlash" then
			local pos = getRootPos(fx.caster)
			if pos then spawnUltSlashFx(pos, fx.index or 1) end
			playSound(SFX.slash, pos, 0.7, 0.8 + (fx.index or 1) * 0.07)
		elseif kind == "ultBurst" then
			local pos = getRootPos(fx.caster) or Vector3.new(0, 0, 0)
			spawnUltBurstFx(pos)
			playSound(SFX.metal, pos, 1.0, 0.5)
			if fx.caster == character then triggerShake(0.9, 0.4) end
		elseif kind == "hurt" then
			flashScreen(Color3.fromRGB(160, 20, 20), 0.82, 0.35)
		elseif kind == "death" then
			if fx.victim == character then triggerShake(0.5, 0.3) end
		elseif kind == "welcome" then
			showToast(L("welcome"), GOLD_BRIGHT)
		elseif kind == "queue" then
			-- v2: 대기열 상태 변화 안내
			if fx.note == "joined" and fx.mode then
				local counts = fx.counts or {}
				local need = MODE_NEED[fx.mode] or 2
				showToast(string.format(L("queue_joined_fmt"), tostring(fx.mode), (counts[fx.mode] or 1), need), GOLD_BRIGHT)
			elseif fx.note == "left" then
				showToast(L("queue_left"), PARCHMENT)
			elseif fx.note == "busy" then
				showToast(L("queue_busy"), Color3.fromRGB(255, 160, 120))
			elseif fx.note == "cancelled" then
				showToast(L("queue_cancelled"), Color3.fromRGB(255, 160, 120))
			end
		elseif kind == "matchCountdown" then
			showToast(string.format(L("countdown_fmt"), tostring(fx.mode or ""), math.max(1, math.ceil(fx.seconds or 3))), GOLD_BRIGHT)
		elseif kind == "matchCancelled" then
			showToast(L("queue_cancelled"), Color3.fromRGB(255, 160, 120))
		elseif kind == "matchStart" then
			showBigPopup(string.format(L("match_start_fmt"), tostring(fx.mode or "")), string.format(L("match_start_sub"), fx.duration or 120), GOLD_BRIGHT, 1.5)
			flashScreen(GOLD_BRIGHT, 0.5, 0.45)
			triggerShake(0.5, 0.3)
		elseif kind == "matchResult" then
			local res = fx.result
			if res == "win" then
				showBigPopup(L("match_win"), string.format(L("match_win_sub_fmt"), fx.points or 0, fx.gold or 0, fx.streak or 0), GOLD_BRIGHT, 2.4)
				flashScreen(GOLD_BRIGHT, 0.45, 0.5)
				triggerShake(0.4, 0.25)
			elseif res == "lose" then
				showBigPopup(L("match_lose"), L("match_lose_sub"), Color3.fromRGB(255, 130, 110), 2.4)
			else
				showBigPopup(L("match_draw"), L("match_draw_sub"), PARCHMENT, 2.4)
			end
		elseif kind == "titleUp" then
			showBigPopup(L("title_up"), string.format(L("title_up_sub_fmt"), tostring(fx.name or titleName(fx.tier or 1))), GOLD_BRIGHT, 2.2)
			flashScreen(GOLD_BRIGHT, 0.4, 0.5)
		elseif kind == "titleUpOther" then
			local tn = (lang == "en") and (fx.tierEn or fx.tierKo or "") or (fx.tierKo or fx.tierEn or "")
			showToast(string.format(L("title_up_other_fmt"), tostring(fx.name or "?"), tostring(tn)), GOLD_BRIGHT)
		elseif kind == "streakCelebrate" then
			showToast(string.format(L("streak_celebrate_fmt"), tostring(fx.name or "?"), fx.streak or 3), GOLD_BRIGHT)
		elseif kind == "matchReturn" then
			showToast(L("match_return"), PARCHMENT)
		elseif kind == "seasonChange" then
			showToast(string.format(L("season_change_fmt"), tostring(fx.seasonId or "")), GOLD_BRIGHT)
		-- v3: 게임패스 상점 알림
		elseif kind == "passToggled" then
			local nm = tostring(fx.name or fx.key or "")
			showToast(string.format(fx.owned and L("pass_toggled_on_fmt") or L("pass_toggled_off_fmt"), nm), fx.owned and GOLD_BRIGHT or PARCHMENT)
			updatePassModal()
		elseif kind == "passPurchased" then
			showToast(string.format(L("pass_purchased_fmt"), tostring(fx.name or fx.key or "")), GOLD_BRIGHT)
			flashScreen(GOLD_BRIGHT, 0.4, 0.5)
			updatePassModal()
		elseif kind == "passPurchaseCancelled" then
			showToast(L("pass_purchase_cancelled"), Color3.fromRGB(220, 205, 180))
		elseif kind == "passTestDenied" then
			showToast(L("pass_test_denied"), Color3.fromRGB(255, 160, 120))
		end
	end)
	if not ok then
		warn("[ColosseumClient] FX 오류 (" .. tostring(kind) .. "): " .. tostring(err))
	end
end)

-- v2: 시즌 랭킹 수신 (DZ_ColosseumRanking) → 랭킹 모달 갱신
if RankingRemote then
	RankingRemote.OnClientEvent:Connect(function(payload)
		if type(payload) ~= "table" then return end
		rankingData = payload
		local ok, err = pcall(renderRankingModal)
		if not ok then warn("[ColosseumClient] 랭킹 표시 오류: " .. tostring(err)) end
	end)
end

--==========================================================================
-- 12. 캐릭터 변경 감지
--==========================================================================
setupRig(character)

player.CharacterAdded:Connect(function(char)
	character = char
	localAttack = nil
	localUlt = nil
	localDash = nil
	keyDownF = false
	stunUntilLocal = 0
	invulnUntilLocal = 0
	dashReadyAt = 0
	comboStageLocal = 0
	smoothPose = { rsx = 0, rsy = 0.08, rsz = 0, lsx = 0.1, lsy = 0, lsz = -0.08, nk = 0, rex = 0, lex = 0 }
	setupRig(char)
	ActionRemote:FireServer("hello")
end)

player.CharacterRemoving:Connect(function()
	localAttack = nil
	localUlt = nil
	localDash = nil
end)

ActionRemote:FireServer("hello")

--==========================================================================
-- 13. 매 프레임 루프 (HUD · 포즈 · 대시 이동 · 카메라 쉐이크)
--==========================================================================
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if not dt or dt <= 0 then dt = 1 / 60 end

	-- ⓪ v3.2: 화면 크기·입력 장치(터치/게임패드) 변화 감지 → 반응형 UIScale · 조작 안내 자동 전환
	local camNow = workspace.CurrentCamera
	local vpNow = (camNow and camNow.ViewportSize) or Vector2.new(1280, 720)
	local touchNow = uiKit.isTouch()
	local gamepadNow = uiKit.isGamepad()
	if vpNow.X ~= uiKit.state.w or vpNow.Y ~= uiKit.state.h or touchNow ~= uiKit.state.touch then
		local touchChanged = touchNow ~= uiKit.state.touch
		uiKit.applyLayout(vpNow.X, vpNow.Y, touchNow)
		if touchChanged then uiKit.refreshGuide() end
	end
	if gamepadNow ~= uiKit.state.gamepad then
		uiKit.state.gamepad = gamepadNow
		uiKit.refreshGuide()
	end

	-- ① 로컬 대시 이동 + 잔상
	if localDash then
		local el = now - localDash.startedAt
		if el <= localDash.duration then
			local root = getRoot(character)
			if root then
				local v = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(localDash.dir.X * localDash.speed, v.Y, localDash.dir.Z * localDash.speed)
			end
			if now - (localDash.lastGhostAt or -1) >= 0.045 then
				localDash.lastGhostAt = now
				spawnAfterimage(character)
			end
		else
			localDash = nil
		end
	end

	-- ② 포즈 애니메이션
	updateRig(dt, now)

	-- ③ HUD
	updateHUD(now)

	-- ④ 카메라 쉐이크
	if shake.active then
		local cam = workspace.CurrentCamera
		if cam and shake.base then
			if now < shake.untilT then
				local remain = shake.untilT - now
				local k = math.min(remain * 10, 1)
				local mag = shake.power * k
				local tt = now * 70
				local off = CFrame.Angles(math.sin(tt * 1.3) * mag * 0.05, math.sin(tt * 1.7 + 1) * mag * 0.05, math.sin(tt * 2.1 + 2) * mag * 0.035)
				cam.CFrame = shake.base * off
			else
				cam.CFrame = shake.base
				shake.active = false
				shake.base = nil
				shake.power = 0
			end
		else
			shake.active = false
		end
	end
end)

-- 초기 HUD 표시
applyLanguage()
