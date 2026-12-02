/* ==========================================================================
   BLACK SYNDICATE — 직접 조종하는 2D 탑다운 액션 경영
   SIAN STUDIO · Web Game 05
   순수 바닐라 JS · Canvas 2D · localStorage 저장 · 서버 없음
   ========================================================================== */
'use strict';

/* ==========================================================================
   1. 데이터
   ========================================================================== */
const SAVE_KEY = 'blackSyndicate.save.v1';
const WORLD = { w: 2400, h: 1800 };

const GROWTH = 1.14;
const MS_STEP = 25;
const START_CASH = 1500;
const OFFLINE_CAP = 8 * 3600;
const OFFLINE_RATE = 0.55;
const PRESTIGE_REQ = 8000000;
const PRESTIGE_BONUS = 0.35;
const VAULT_RATE = 1.15;
const VAULT_CAP = 180;
const FEVER_MS = 10000;

const WALK_SPEED = 208;
const DASH_SPEED = 760;
const DASH_TIME = 0.18;
const DASH_CD = 1.35;
const PLAYER_R = 13;

/* --- 전투 --- */
const HP_MAX = 100;
const HP_REGEN_DELAY = 6.2;   // 피격 후 회복 시작까지
const HP_REGEN_RATE = 7;      // 초당 회복
const RESPAWN_TIME = 1.9;
const INV_TIME = 2.4;         // 리스폰 무적
const SAFE_SPAWN = { x: 225, y: 470 };  // 골목 시작점
const NPC_R = 15;
const NPC_HP = 90;
const NPC_HP_BOSS = 180;
const NPC_AGGRO = 340;
const NPC_RANGE = 420;
const NPC_RESPAWN = 20;

const GUNS = [
  { id: 'pistol',   name: '낡은 권총',      en: 'PISTOL',       dmg: 26,  cd: .30, pellets: 1, spread: .030, spd: 1120, ammo: 18, reload: .95, color: '#FFE3A6', shake: .14, cost: 0 },
  { id: 'revolver', name: '리볼버',         en: 'REVOLVER',     dmg: 48,  cd: .40, pellets: 1, spread: .020, spd: 1240, ammo: 12, reload: 1.05, color: '#FFD08A', shake: .26, cost: 9000 },
  { id: 'shotgun',  name: '소드오프 샷건',  en: 'SHOTGUN',      dmg: 34,  cd: .62, pellets: 4, spread: .150, spd: 980,  ammo: 8,  reload: 1.25, color: '#FFC77A', shake: .46, cost: 65000 },
  { id: 'smg',      name: '기관단총',       en: 'SMG',          dmg: 18,  cd: .10, pellets: 1, spread: .065, spd: 1320, ammo: 40, reload: 1.15, color: '#FFE9B8', shake: .10, cost: 520000 },
  { id: 'golden',   name: '황금 데저트 이글', en: 'GOLDEN EAGLE', dmg: 105, cd: .46, pellets: 1, spread: .012, spd: 1500, ammo: 14, reload: 1.00, color: '#FFF0B4', shake: .50, cost: 4200000 }
];

/* --- 내 조직원(크루) --- */
const CREW_MAX_LV = 20;
const CREW_ROLES = [
  {
    id: 'shooter', name: '행동대원', en: 'SHOOTER', ico: '🔫', max: 3,
    color: '#5FE3C0', hire: [2200, 9500, 42000], upBase: 1500,
    tag: '보디가드 · 슈터',
    desc: '검은 정장에 선글라스. 보스 뒤를 지키며 사거리 안의 라이벌을 자동으로 조준해 함께 쏩니다.'
  },
  {
    id: 'collector', name: '수금원', en: 'COLLECTOR', ico: '💼', max: 2,
    color: '#E8C87E', hire: [3800, 24000], upBase: 1900,
    tag: '콜렉터 · 회수',
    desc: '인수한 사업장을 직접 돌며 금고를 비우고, 길에 떨어진 현금 다발까지 주워 보스 계좌로 넣습니다.'
  },
  {
    id: 'fixer', name: '해결사', en: 'FIXER', ico: '🩺', max: 1,
    color: '#7BE0A0', hire: [6500], upBase: 2400,
    tag: '메딕 · 로비스트',
    desc: '곁에서 체력을 계속 회복시키고 수배 감소를 앞당깁니다. 가까운 라이벌에게 견제 사격도 합니다.'
  }
];

const RIVAL_CAMPS = [
  { id: 'alley',  name: '레드 스컬', x: 610,  y: 800,  r: 170 },
  { id: 'docks',  name: '레드 스컬', x: 790,  y: 1445, r: 200 },
  { id: 'casino', name: '레드 스컬', x: 2240, y: 720,  r: 180 }
];

const BOOT_TS = Date.now();

const RANKS = [
  { name: '뒷골목 심부름꾼',        en: 'STREET RUNNER',       sig: '♠', at: 0,          mult: 1.00 },
  { name: '구역 행동대장',          en: 'BLOCK CAPTAIN',       sig: '♣', at: 5000,       mult: 1.15 },
  { name: '사설 카지노 오너',       en: 'CASINO OWNER',        sig: '♦', at: 60000,      mult: 1.35 },
  { name: '밤의 대부',              en: 'THE GODFATHER',       sig: '♥', at: 800000,     mult: 1.60 },
  { name: '도시의 황제',            en: 'CITY EMPEROR',        sig: '♛', at: 12000000,   mult: 1.90 },
  { name: '글로벌 신디케이트 회장',  en: 'SYNDICATE CHAIRMAN',  sig: '♚', at: 200000000,  mult: 2.30 },
  { name: '밤의 전설',              en: 'LEGEND OF THE NIGHT', sig: '★', at: 5000000000, mult: 3.00 }
];

const BUILDINGS = [
  { name: '심야 불법 오락실',       desc: '동전 하나로 시작하는 밤의 온상', sign: '오락실',   x: 110,  y: 150, w: 230, h: 180, dx: 225,  dy: 405, base: 2.5,    cost: 1000,      neon: '#ff3d71', wall: '#20161f' },
  { name: '현금 세탁소',            desc: '깨끗한 돈으로 갈아 드립니다',     sign: '세탁',     x: 390,  y: 150, w: 230, h: 180, dx: 505,  dy: 405, base: 14,     cost: 7500,      neon: '#4de1ff', wall: '#14202a' },
  { name: '비밀 VIP 바',            desc: '뒷문 암호를 아는 손님만',         sign: 'VIP BAR',  x: 860,  y: 130, w: 250, h: 200, dx: 985,  dy: 405, base: 78,     cost: 52000,     neon: '#c77dff', wall: '#1e1428' },
  { name: '사설 카지노',            desc: '룰렛은 언제나 주인 편',           sign: 'CASINO',   x: 1210, y: 130, w: 250, h: 200, dx: 1335, dy: 405, base: 420,    cost: 380000,    neon: '#ffd166', wall: '#241c10' },
  { name: '카지노 호텔',            desc: '층마다 다른 이름의 금고',         sign: 'HOTEL',    x: 1830, y: 110, w: 240, h: 220, dx: 1950, dy: 405, base: 2400,   cost: 2900000,   neon: '#ffb703', wall: '#241a10' },
  { name: '해상 밀수 루트',         desc: '새벽 두 시, 부두에서',            sign: 'PIER 9',   x: 140,  y: 900, w: 300, h: 210, dx: 290,  dy: 1185, base: 14000, cost: 24000000,  neon: '#57e08a', wall: '#12211a' },
  { name: '다국적 페이퍼 컴퍼니',   desc: '본사는 아무도 없는 섬',           sign: 'PAPER CO', x: 1060, y: 890, w: 320, h: 220, dx: 1220, dy: 1185, base: 82000, cost: 190000000, neon: '#8ecae6', wall: '#141b26' },
  { name: '달 뒷면 카지노',         desc: '중력도 세금도 없는 테이블',       sign: 'DARKSIDE', x: 2110, y: 110, w: 220, h: 220, dx: 2220, dy: 405, base: 700000, cost: 420000000, neon: '#9d7bff', wall: '#191428' }
];

const DISTRICTS = [
  { kr: '골목',        en: 'BACK ALLEY',    x: 0,    y: 0,   w: 660,  h: 620 },
  { kr: '유흥가',      en: 'NEON STRIP',    x: 800,  y: 0,   w: 840,  h: 620 },
  { kr: '카지노 타워', en: 'CASINO TOWER',  x: 1780, y: 0,   w: 620,  h: 620 },
  { kr: '부두',        en: 'THE DOCKS',     x: 0,    y: 780, w: 660,  h: 680 },
  { kr: '금융가',      en: 'FINANCE ROW',   x: 800,  y: 780, w: 840,  h: 680 },
  { kr: '선착장',      en: 'PIER 9',        x: 1780, y: 780, w: 620,  h: 680 }
];

const PROPS = [
  { x: 62,   y: 518, w: 76,  h: 46,  type: 'dumpster' },
  { x: 556,  y: 518, w: 76,  h: 46,  type: 'dumpster' },
  { x: 912,  y: 518, w: 84,  h: 44,  type: 'crate' },
  { x: 1488, y: 518, w: 72,  h: 44,  type: 'crate' },
  { x: 50,   y: 1326, w: 124, h: 66, type: 'container' },
  { x: 466,  y: 1326, w: 124, h: 66, type: 'container' },
  { x: 1980, y: 960, w: 150, h: 150, type: 'fountain' }
];

const WATER = { y: 1620, h: 180 };
const PIERS = [ { x: 220, w: 140 }, { x: 1080, w: 140 }, { x: 1900, w: 140 } ];
const WATER_SOLIDS = [
  { x: 0,    y: 1620, w: 220,  h: 180 },
  { x: 360,  y: 1620, w: 720,  h: 180 },
  { x: 1220, y: 1620, w: 680,  h: 180 },
  { x: 2040, y: 1620, w: 360,  h: 180 }
];

const SPAWNS = [
  { x: 225, y: 470 }, { x: 505, y: 470 }, { x: 110, y: 420 }, { x: 320, y: 540 }, { x: 600, y: 330 },
  { x: 985, y: 470 }, { x: 1340, y: 470 }, { x: 900, y: 540 }, { x: 1450, y: 540 }, { x: 1160, y: 560 },
  { x: 1950, y: 470 }, { x: 2225, y: 470 }, { x: 1800, y: 540 }, { x: 2300, y: 560 }, { x: 1990, y: 560 },
  { x: 290, y: 1260 }, { x: 1220, y: 1260 }, { x: 110, y: 1420 }, { x: 560, y: 1400 }, { x: 900, y: 1300 },
  { x: 1500, y: 1300 }, { x: 1880, y: 1300 }, { x: 2250, y: 1350 }, { x: 700, y: 900 }, { x: 1720, y: 900 },
  { x: 300, y: 820 }, { x: 1400, y: 820 }, { x: 2060, y: 820 }
];

const PATROLS = [
  [[730, 700], [1710, 700], [1710, 1520], [730, 1520]],
  [[100, 700], [730, 700]],
  [[1710, 700], [2320, 700]],
  [[730, 140], [730, 1520]],
  [[1710, 140], [1710, 1520]],
  [[100, 1520], [730, 1520]],
  [[1710, 1520], [2320, 1520]]
];

const SOLIDS = [];

/* ==========================================================================
   2. 유틸
   ========================================================================== */
const TAU = Math.PI * 2;
const clamp = (v, a, b) => v < a ? a : (v > b ? b : v);
const lerp = (a, b, t) => a + (b - a) * t;
const rand = (a, b) => a + Math.random() * (b - a);
const dist2 = (ax, ay, bx, by) => { const dx = ax - bx, dy = ay - by; return dx * dx + dy * dy; };
function hash(n) { const x = Math.sin(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); }
function hexA(hex, a) {
  const h = hex.replace('#', '');
  const r = parseInt(h.slice(0, 2), 16), g = parseInt(h.slice(2, 4), 16), b = parseInt(h.slice(4, 6), 16);
  return 'rgba(' + r + ',' + g + ',' + b + ',' + a + ')';
}
function rrect(g, x, y, w, h, r) {
  r = Math.min(r, w / 2, h / 2);
  g.beginPath();
  g.moveTo(x + r, y);
  g.arcTo(x + w, y, x + w, y + h, r);
  g.arcTo(x + w, y + h, x, y + h, r);
  g.arcTo(x, y + h, x, y, r);
  g.arcTo(x, y, x + w, y, r);
  g.closePath();
}
function trimNum(v, d) { return v.toFixed(d).replace(/\.0+$/, '').replace(/(\.\d*[1-9])0+$/, '$1'); }
function fmt(n) {
  n = Math.max(0, Number(n) || 0);
  if (n < 10000) return '₩' + Math.floor(n).toLocaleString('ko-KR');
  const units = [[1e16, '경'], [1e12, '조'], [1e8, '억'], [1e4, '만']];
  for (let i = 0; i < units.length; i++) {
    const v = units[i][0], label = units[i][1];
    if (n >= v) {
      const x = n / v;
      const d = x >= 100 ? 0 : x >= 10 ? 1 : 2;
      const fixed = trimNum(x, d);
      const parts = fixed.split('.');
      return '₩\u2009' + Number(parts[0]).toLocaleString('ko-KR') + (parts[1] ? '.' + parts[1] : '') + label;
    }
  }
  return '₩\u2009' + Math.floor(n).toLocaleString('ko-KR');
}
function fmtNoWon(n) { return fmt(n).replace(/^₩\u2009?/, ''); }
function fmtExact(n) { return '₩\u2009' + Math.floor(Math.max(0, n)).toLocaleString('ko-KR'); }
function duration(sec) {
  sec = Math.max(0, Math.floor(sec));
  const h = Math.floor(sec / 3600), m = Math.floor((sec % 3600) / 60);
  if (h > 0) return h + '시간 ' + m + '분';
  if (m > 0) return m + '분';
  return sec + '초';
}

/* ==========================================================================
   3. 상태
   ========================================================================== */
function defaultState() {
  return {
    v: 2,
    name: '정시안',
    cash: START_CASH,
    tapLv: 0,
    biz: BUILDINGS.map(() => 0),
    vault: BUILDINGS.map(() => 0),
    lifetime: START_CASH,
    runEarned: 0,
    cities: 0,
    taps: 0,
    fevers: 0,
    heat: 0,
    fever: 0,
    feverUntil: 0,
    buffs: [],
    intro: false,
    lastSeen: 0,
    savedCps: 0,
    px: 225,
    py: 470,
    gunLv: 0,
    crew: { shooter: [], collector: [], fixer: [] },
    crewEarned: 0,
    kills: 0,
    deaths: 0,
    lastEvent: 0,
    createdAt: Date.now()
  };
}

function num(v, fb) { return (typeof v === 'number' && isFinite(v)) ? v : fb; }

function loadState() {
  const d = defaultState();
  let raw = null;
  try { raw = localStorage.getItem(SAVE_KEY); } catch (e) { raw = null; }
  if (!raw) return d;
  let s = null;
  try { s = JSON.parse(raw); } catch (e) { return d; }
  if (!s || typeof s !== 'object') return d;

  const out = Object.assign({}, d, s);
  out.name = typeof s.name === 'string' ? s.name.slice(0, 12) : d.name;
  out.cash = Math.max(0, num(s.cash, d.cash));
  out.tapLv = Math.max(0, Math.floor(num(s.tapLv, 0)));
  out.lifetime = Math.max(START_CASH, num(s.lifetime, d.lifetime));
  out.runEarned = Math.max(0, num(s.runEarned, 0));
  out.cities = Math.max(0, Math.floor(num(s.cities, 0)));
  out.taps = Math.max(0, Math.floor(num(s.taps, 0)));
  out.fevers = Math.max(0, Math.floor(num(s.fevers, 0)));
  out.heat = clamp(num(s.heat, 0), 0, 100);
  out.fever = clamp(num(s.fever, 0), 0, 100);
  out.feverUntil = num(s.feverUntil, 0);
  out.biz = BUILDINGS.map((_, i) => Math.max(0, Math.floor(num(s.biz && s.biz[i], 0))));
  out.vault = BUILDINGS.map((_, i) => Math.max(0, num(s.vault && s.vault[i], 0)));
  out.buffs = Array.isArray(s.buffs)
    ? s.buffs.filter(b => b && typeof b.mult === 'number' && b.until > Date.now()).slice(0, 12)
    : [];
  out.intro = !!s.intro;
  out.lastSeen = num(s.lastSeen, 0);
  out.savedCps = Math.max(0, num(s.savedCps, 0));
  out.px = clamp(num(s.px, d.px), 20, WORLD.w - 20);
  out.py = clamp(num(s.py, d.py), 20, WORLD.h - 20);
  out.gunLv = clamp(Math.floor(num(s.gunLv, 0)), 0, GUNS.length - 1);
  out.crew = { shooter: [], collector: [], fixer: [] };
  if (s.crew && typeof s.crew === 'object') {
    for (let r = 0; r < CREW_ROLES.length; r++) {
      const role = CREW_ROLES[r];
      const arr = Array.isArray(s.crew[role.id]) ? s.crew[role.id] : [];
      out.crew[role.id] = arr.slice(0, role.max)
        .map(v => clamp(Math.floor(num(v, 1)), 1, CREW_MAX_LV));
    }
  }
  out.crewEarned = Math.max(0, num(s.crewEarned, 0));
  out.kills = Math.max(0, Math.floor(num(s.kills, 0)));
  out.deaths = Math.max(0, Math.floor(num(s.deaths, 0)));
  return out;
}

const S = loadState();
const AWAY_AT_BOOT = S.lastSeen ? Math.max(0, (BOOT_TS - S.lastSeen) / 1000) : 0;

/* 계산 */
function bizMilestone(lv) { return Math.pow(2, Math.floor(lv / MS_STEP)); }
function bizCps(i) {
  const lv = S.biz[i];
  if (!lv) return 0;
  return BUILDINGS[i].base * lv * bizMilestone(lv);
}
function cpsBase() {
  let t = 0;
  for (let i = 0; i < BUILDINGS.length; i++) t += bizCps(i);
  return t;
}
function buffMult() {
  let m = 1; const now = Date.now();
  for (const b of S.buffs) if (b.until > now) m *= b.mult;
  return m;
}
function feverOn() { return S.feverUntil > Date.now(); }
function rankIndex() {
  let idx = 0;
  for (let i = 0; i < RANKS.length; i++) if (S.lifetime >= RANKS[i].at) idx = i;
  return idx;
}
function rankObj() { return RANKS[rankIndex()]; }
function rankMult() { return rankObj().mult; }
function prestigeMult() { return 1 + PRESTIGE_BONUS * S.cities; }
function cpsIdle() { return cpsBase() * rankMult() * prestigeMult(); }
function cpsNow() {
  return cpsBase() * rankMult() * prestigeMult() * buffMult() * (feverOn() ? 2 : 1);
}
function collectBonus() { return 1 + S.tapLv * 0.12; }
function tapUpCost() { return Math.floor(1500 * Math.pow(1.18, S.tapLv)); }
function costFor(i, count) {
  if (count <= 0) return 0;
  const first = BUILDINGS[i].cost * Math.pow(GROWTH, S.biz[i]);
  return first * (Math.pow(GROWTH, count) - 1) / (GROWTH - 1);
}
function maxAffordable(i) {
  const first = BUILDINGS[i].cost * Math.pow(GROWTH, S.biz[i]);
  if (S.cash < first) return 0;
  let n = Math.floor(Math.log(1 + (S.cash * (GROWTH - 1)) / first) / Math.log(GROWTH));
  n = clamp(n, 0, 5000);
  while (n > 0 && costFor(i, n) > S.cash) n--;
  while (n < 5000 && costFor(i, n + 1) <= S.cash) n++;
  return n;
}
/* --- 조직원 계산 --- */
function crewRole(id) {
  for (let i = 0; i < CREW_ROLES.length; i++) if (CREW_ROLES[i].id === id) return CREW_ROLES[i];
  return CREW_ROLES[0];
}
function crewLv(roleId, i) {
  const arr = S.crew && S.crew[roleId];
  if (!arr || i < 0 || i >= arr.length) return 0;
  return clamp(Math.floor(arr[i] || 1), 1, CREW_MAX_LV);
}
function crewCount() {
  let n = 0;
  for (let r = 0; r < CREW_ROLES.length; r++) {
    const arr = S.crew[CREW_ROLES[r].id];
    if (arr) n += arr.length;
  }
  return n;
}
function crewStats(roleId, lv) {
  const k = clamp((lv | 0) - 1, 0, CREW_MAX_LV - 1);
  if (roleId === 'shooter') {
    return {
      dmg: 10 + k * 2.3,
      cd: Math.max(.42, .92 - k * .025),
      spd: 214 + k * 4.2,
      range: 300 + k * 6
    };
  }
  if (roleId === 'collector') {
    return { bonus: .06 + k * .03, spd: 200 + k * 4.6, range: 340 };
  }
  return {
    heal: 1.8 + k * .5,
    heat: 2.2 + k * .09,
    dmg: 6 + k * 1.2,
    cd: Math.max(.9, 1.6 - k * .035),
    spd: 220 + k * 3.6,
    range: 270 + k * 5
  };
}
function crewHireCost(roleId) {
  const role = crewRole(roleId);
  const arr = S.crew[roleId] || [];
  if (arr.length >= role.max) return -1;
  return role.hire[Math.min(arr.length, role.hire.length - 1)];
}
function crewUpCost(roleId, i) {
  const lv = crewLv(roleId, i);
  if (lv <= 0 || lv >= CREW_MAX_LV) return -1;
  return Math.ceil(crewRole(roleId).upBase * Math.pow(1.52, lv - 1) / 50) * 50;
}
function crewFixerLv() { return crewLv('fixer', 0); }
function crewHeatMult() {
  const lv = crewFixerLv();
  return lv ? crewStats('fixer', lv).heat : 1;
}

function wantedLevel() {
  if (S.heat >= 85) return 3;
  if (S.heat >= 55) return 2;
  if (S.heat >= 20) return 1;
  return 0;
}

/* ==========================================================================
   4. DOM
   ========================================================================== */
const $ = (id) => document.getElementById(id);
const el = {};
[
  'cash', 'cps', 'hudSig', 'hudRankName', 'feverBar', 'feverTxt', 'heatBar', 'heatTxt',
  'districtTag', 'ctxPrompt', 'btnInteract', 'itIco', 'itLabel', 'itValue', 'btnDash', 'dashFill',
  'stick', 'stickKnob', 'tabbar', 'bizList', 'bizTotalCps', 'tapLv', 'tapUpCost', 'tapUpBtn',
  'bossName', 'cpSig', 'cpRank', 'cpAssets', 'cpCps', 'cpCities', 'cpName', 'cpWm',
  'msBiz', 'msCities', 'msWanted', 'wantedChip', 'cityCount', 'permMult', 'pzGain', 'pzBar',
  'pzNeed', 'prestigeBtn', 'saveCard', 'shareLink', 'resetBtn', 'saveState',
  'modalRoot', 'toastWrap', 'loading', 'hud', 'sheet-biz', 'sheet-card',
  'mpBtn', 'mpDot', 'mpPanel', 'mpPanelCode', 'mpPanelCount', 'mpPanelList',
  'hpBar', 'hpTxt', 'hpMeter', 'btnFire', 'fireAmmo', 'gunName', 'gunStat', 'gunUpCost',
  'gunUpBtn', 'killCount', 'armoryChip',
  'crewList', 'crewTeamCount', 'crewEarned', 'crewLvTotal', 'crewTabBadge', 'sheet-crew'
].forEach(id => { el[id] = document.getElementById(id); });

/* ==========================================================================
   5. 캔버스 / 카메라
   ========================================================================== */
const cv = document.getElementById('game');
const ctx = cv.getContext('2d', { alpha: false });
let vw = 0, vh = 0, dpr = 1, zoom = 1, hudH = 110, tabH = 58;

const P = {
  x: S.px, y: S.py,
  dirX: 0, dirY: 1,
  walk: 0, moving: false,
  dashT: 0, dashCd: 0,
  footT: 0,
  hp: HP_MAX, hpMax: HP_MAX,
  ammo: GUNS[0].ammo,
  fireCd: 0, reloadT: 0, muzzleT: 0,
  hurtT: 99, invT: 0, downT: 0,
  aimA: Math.PI / 2
};
const cam = { x: 0, y: 0, shake: 0 };

function resize() {
  vw = window.innerWidth;
  vh = window.innerHeight;
  dpr = Math.min(window.devicePixelRatio || 1, 2);
  cv.width = Math.max(1, Math.round(vw * dpr));
  cv.height = Math.max(1, Math.round(vh * dpr));
  cv.style.width = vw + 'px';
  cv.style.height = vh + 'px';
  zoom = clamp(Math.min(vw / 475, vh / 880), 0.6, 1.18);
  syncHudHeight();
  computeCamera(true);
}

function syncHudHeight() {
  if (el.hud) hudH = el.hud.offsetHeight || 110;
  if (el.tabbar) tabH = el.tabbar.offsetHeight || 58;
  document.documentElement.style.setProperty('--hud-h', hudH + 'px');
}

function computeCamera(snap) {
  const padTop = hudH + 6;
  const padBottom = tabH + 8;
  const cy = padTop + Math.max(120, (vh - padTop - padBottom) / 2);
  const tx = P.x - (vw / 2) / zoom;
  const ty = P.y - cy / zoom;
  const maxX = Math.max(0, WORLD.w - vw / zoom);
  const maxY = Math.max(0, WORLD.h - vh / zoom);
  cam.x = clamp(tx, 0, maxX);
  cam.y = clamp(ty, 0, maxY);
  if (snap) { cam.x = clamp(tx, 0, maxX); cam.y = clamp(ty, 0, maxY); }
}

/* ==========================================================================
   6. 충돌 / 월드
   ========================================================================== */
function buildSolids() {
  SOLIDS.length = 0;
  BUILDINGS.forEach(b => SOLIDS.push({ x: b.x - 4, y: b.y - 4, w: b.w + 8, h: b.h + 8 }));
  PROPS.forEach(p => {
    if (p.type === 'fountain') SOLIDS.push({ x: p.x + 10, y: p.y + 10, w: p.w - 20, h: p.h - 20 });
    else SOLIDS.push({ x: p.x, y: p.y, w: p.w, h: p.h });
  });
  WATER_SOLIDS.forEach(r => SOLIDS.push(r));
}

function blocked(x, y, r) {
  if (x < r || y < r || x > WORLD.w - r || y > WORLD.h - r) return true;
  for (let i = 0; i < SOLIDS.length; i++) {
    const s = SOLIDS[i];
    const nx = Math.max(s.x, Math.min(x, s.x + s.w));
    const ny = Math.max(s.y, Math.min(y, s.y + s.h));
    const dx = x - nx, dy = y - ny;
    if (dx * dx + dy * dy < r * r) return true;
  }
  return false;
}

function movePlayer(dx, dy) {
  if (dx) {
    const nx = P.x + dx;
    if (!blocked(nx, P.y, PLAYER_R)) P.x = nx;
  }
  if (dy) {
    const ny = P.y + dy;
    if (!blocked(P.x, ny, PLAYER_R)) P.y = ny;
  }
  P.x = clamp(P.x, 16, WORLD.w - 16);
  P.y = clamp(P.y, 16, WORLD.h - 16);
}

/* ==========================================================================
   7. 배경 프리렌더
   ========================================================================== */
let bgCanvas = null;

function drawRoadRect(g, x, y, w, h) {
  g.fillStyle = '#12121a';
  g.fillRect(x, y, w, h);
  const n = Math.floor((w * h) / 5200);
  for (let i = 0; i < n; i++) {
    const a = 0.012 + hash(i * 1.7 + x) * 0.022;
    g.fillStyle = 'rgba(255,255,255,' + a.toFixed(3) + ')';
    g.fillRect(x + hash(i * 3.1) * w, y + hash(i * 7.7) * h, 2, 2);
  }
  // 가장자리 그늘
  const vert = h > w;
  if (vert) {
    const lg = g.createLinearGradient(x, 0, x + w, 0);
    lg.addColorStop(0, 'rgba(0,0,0,.55)'); lg.addColorStop(.12, 'rgba(0,0,0,0)');
    lg.addColorStop(.88, 'rgba(0,0,0,0)'); lg.addColorStop(1, 'rgba(0,0,0,.55)');
    g.fillStyle = lg; g.fillRect(x, y, w, h);
  } else {
    const lg = g.createLinearGradient(0, y, 0, y + h);
    lg.addColorStop(0, 'rgba(0,0,0,.55)'); lg.addColorStop(.1, 'rgba(0,0,0,0)');
    lg.addColorStop(.9, 'rgba(0,0,0,0)'); lg.addColorStop(1, 'rgba(0,0,0,.55)');
    g.fillStyle = lg; g.fillRect(x, y, w, h);
  }
  // 맨홀
  for (let i = 0; i < 3; i++) {
    const mx = x + 30 + hash(i + x * 0.1) * (w - 60);
    const my = y + 30 + hash(i * 5 + y * 0.1) * (h - 60);
    g.strokeStyle = 'rgba(255,255,255,.045)'; g.lineWidth = 1.5;
    g.beginPath(); g.arc(mx, my, 9, 0, TAU); g.stroke();
  }
}

function lane(g, x, y, len, vertical) {
  g.save();
  g.strokeStyle = 'rgba(232,200,126,.14)';
  g.lineWidth = 2;
  g.setLineDash([24, 26]);
  g.beginPath();
  if (vertical) { g.moveTo(x, y); g.lineTo(x, y + len); }
  else { g.moveTo(x, y); g.lineTo(x + len, y); }
  g.stroke();
  g.restore();
}

function zebra(g, x, y, w, h, vertical) {
  g.save();
  g.fillStyle = 'rgba(228,222,206,.13)';
  if (vertical) {
    for (let i = 0; i < 6; i++) g.fillRect(x + 5, y + 8 + i * ((h - 16) / 6), w - 10, 5);
  } else {
    for (let i = 0; i < 6; i++) g.fillRect(x + 8 + i * ((w - 16) / 6), y + 5, 5, h - 10);
  }
  g.restore();
}

function buildBackground() {
  const W = WORLD.w, H = WORLD.h;
  const c = document.createElement('canvas');
  c.width = W; c.height = H;
  const g = c.getContext('2d');

  g.fillStyle = '#06060a'; g.fillRect(0, 0, W, H);

  /* --- 보도 블록 --- */
  const blocks = [
    [0, 0, 660, 620], [800, 0, 840, 620], [1780, 0, 620, 620],
    [0, 780, 660, 680], [800, 780, 840, 680], [1780, 780, 620, 680]
  ];
  blocks.forEach((bb, bi) => {
    const x = bb[0], y = bb[1], w = bb[2], h = bb[3];
    g.fillStyle = '#191823';
    g.fillRect(x, y, w, h);
    g.strokeStyle = 'rgba(255,255,255,.028)';
    g.lineWidth = 1;
    for (let tx = x + 20; tx < x + w; tx += 40) { g.beginPath(); g.moveTo(tx + .5, y); g.lineTo(tx + .5, y + h); g.stroke(); }
    for (let ty = y + 20; ty < y + h; ty += 40) { g.beginPath(); g.moveTo(x, ty + .5); g.lineTo(x + w, ty + .5); g.stroke(); }
    for (let i = 0; i < 30; i++) {
      const rx = x + hash(bi * 91 + i) * w, ry = y + hash(bi * 57 + i * 3) * h;
      g.fillStyle = 'rgba(0,0,0,' + (.04 + hash(i + bi * 3) * .07).toFixed(3) + ')';
      g.beginPath();
      g.ellipse(rx, ry, 10 + hash(i * 7) * 30, 6 + hash(i * 3) * 16, hash(i) * 3, 0, TAU);
      g.fill();
    }
    g.strokeStyle = 'rgba(0,0,0,.7)'; g.lineWidth = 5;
    g.strokeRect(x + 2.5, y + 2.5, w - 5, h - 5);
    g.strokeStyle = 'rgba(255,255,255,.05)'; g.lineWidth = 1;
    g.strokeRect(x + 6, y + 6, w - 12, h - 12);
  });

  /* --- 도로 --- */
  drawRoadRect(g, 0, 620, W, 160);
  drawRoadRect(g, 0, 1460, W, 120);
  drawRoadRect(g, 660, 0, 140, 1620);
  drawRoadRect(g, 1640, 0, 140, 1620);

  lane(g, 0, 700, W, false);
  lane(g, 0, 1520, W, false);
  lane(g, 730, 0, 1620, true);
  lane(g, 1710, 0, 1620, true);

  zebra(g, 664, 628, 132, 144, true);
  zebra(g, 1644, 628, 132, 144, true);
  zebra(g, 664, 1468, 132, 104, true);
  zebra(g, 1644, 1468, 132, 104, true);

  /* --- 횡단보도 밖 정지선 --- */
  g.fillStyle = 'rgba(228,222,206,.07)';
  g.fillRect(660, 750, 140, 6);
  g.fillRect(1640, 750, 140, 6);

  /* --- 가로수 / 가로등 --- */
  const lamps = [
    [120, 640], [420, 640], [900, 640], [1300, 640], [1900, 640], [2200, 640],
    [120, 1444], [520, 1444], [1120, 1444], [1520, 1444], [1940, 1444], [2260, 1444],
    [686, 320], [686, 1120], [1666, 320], [1666, 1120], [686, 1476], [1666, 1476],
    [722, 190], [722, 500], [722, 900], [722, 1250], [722, 1560],
    [1678, 190], [1678, 500], [1678, 900], [1678, 1250], [1678, 1560]
  ];
  lamps.forEach((lp, i) => {
    const lx = lp[0], ly = lp[1];
    const gl = g.createRadialGradient(lx, ly, 4, lx, ly, 150);
    gl.addColorStop(0, 'rgba(255,214,150,.28)');
    gl.addColorStop(.32, 'rgba(255,196,120,.11)');
    gl.addColorStop(1, 'rgba(255,180,100,0)');
    g.fillStyle = gl;
    g.fillRect(lx - 150, ly - 150, 300, 300);
    g.fillStyle = '#0a090d';
    g.beginPath(); g.arc(lx, ly, 5, 0, TAU); g.fill();
    g.fillStyle = '#ffd79a';
    g.beginPath(); g.arc(lx, ly, 2.4, 0, TAU); g.fill();
  });

  /* --- 주차 차량 --- */
  const cars = [
    [150, 588, '#232630', 0], [330, 588, '#2b2230', 0], [520, 588, '#202832', 0],
    [960, 588, '#2a2430', 0], [1180, 588, '#232a26', 0], [1420, 588, '#2c2430', 0],
    [1860, 588, '#2a2620', 0], [2140, 588, '#22222e', 0],
    [180, 1432, '#252830', 0], [760, 1432, '#2a2230', 0], [1280, 1432, '#222a2c', 0],
    [1800, 1432, '#2b2620', 0], [2120, 1432, '#232430', 0]
  ];
  cars.forEach(cr => {
    const x = cr[0], y = cr[1];
    g.save(); g.translate(x, y);
    g.fillStyle = 'rgba(0,0,0,.5)'; rrect(g, -28, -12, 60, 28, 7); g.fill();
    g.fillStyle = cr[2]; rrect(g, -30, -14, 60, 28, 7); g.fill();
    g.strokeStyle = 'rgba(255,255,255,.07)'; g.lineWidth = 1; g.stroke();
    g.fillStyle = 'rgba(120,170,210,.13)'; rrect(g, -12, -9, 16, 18, 3); g.fill();
    g.fillStyle = 'rgba(120,170,210,.08)'; rrect(g, 10, -9, 10, 18, 3); g.fill();
    g.restore();
  });

  /* --- 건물 앞 네온 반사 --- */
  BUILDINGS.forEach(b => {
    const grd = g.createLinearGradient(0, b.y + b.h, 0, b.y + b.h + 170);
    grd.addColorStop(0, hexA(b.neon, .16));
    grd.addColorStop(.45, hexA(b.neon, .06));
    grd.addColorStop(1, hexA(b.neon, 0));
    g.fillStyle = grd;
    g.fillRect(b.x + 14, b.y + b.h, b.w - 28, 170);
  });

  /* --- 물웅덩이 --- */
  const puddles = [[210, 520, 62, 22], [640, 520, 42, 16], [1040, 540, 70, 24], [1570, 520, 54, 18], [1990, 545, 76, 26], [360, 1410, 60, 20], [1310, 1400, 74, 24], [2150, 1420, 66, 22]];
  puddles.forEach(p => {
    g.fillStyle = 'rgba(10,14,20,.85)';
    g.beginPath(); g.ellipse(p[0], p[1], p[2], p[3], 0, 0, TAU); g.fill();
    g.fillStyle = 'rgba(110,170,220,.07)';
    g.beginPath(); g.ellipse(p[0] - 6, p[1] - 3, p[2] * .6, p[3] * .45, 0, 0, TAU); g.fill();
  });

  /* --- 프롭 --- */
  PROPS.forEach(p => {
    if (p.type === 'dumpster') {
      g.fillStyle = 'rgba(0,0,0,.5)'; rrect(g, p.x + 4, p.y + 6, p.w, p.h, 4); g.fill();
      g.fillStyle = '#232a24'; rrect(g, p.x, p.y, p.w, p.h, 4); g.fill();
      g.strokeStyle = 'rgba(120,160,130,.14)'; g.lineWidth = 1; g.stroke();
      g.fillStyle = '#1a201c'; rrect(g, p.x + 4, p.y + 3, p.w - 8, p.h * .42, 3); g.fill();
      g.strokeStyle = 'rgba(0,0,0,.3)'; g.beginPath(); g.moveTo(p.x + 10, p.y + p.h * .62); g.lineTo(p.x + p.w - 10, p.y + p.h * .62); g.stroke();
    } else if (p.type === 'crate') {
      g.fillStyle = 'rgba(0,0,0,.45)'; rrect(g, p.x + 4, p.y + 5, p.w, p.h, 3); g.fill();
      g.fillStyle = '#2b2418'; rrect(g, p.x, p.y, p.w, p.h, 3); g.fill();
      g.strokeStyle = 'rgba(232,200,126,.14)'; g.strokeRect(p.x + 3, p.y + 3, p.w - 6, p.h - 6);
      g.beginPath(); g.moveTo(p.x + 3, p.y + 3); g.lineTo(p.x + p.w - 3, p.y + p.h - 3); g.stroke();
    } else if (p.type === 'container') {
      g.fillStyle = 'rgba(0,0,0,.5)'; rrect(g, p.x + 5, p.y + 7, p.w, p.h, 3); g.fill();
      g.fillStyle = '#2c1b1c'; rrect(g, p.x, p.y, p.w, p.h, 3); g.fill();
      g.strokeStyle = 'rgba(224,120,100,.18)'; g.lineWidth = 1; g.stroke();
      for (let i = 1; i < 6; i++) {
        g.beginPath(); g.moveTo(p.x + i * (p.w / 6), p.y + 4); g.lineTo(p.x + i * (p.w / 6), p.y + p.h - 4); g.stroke();
      }
    } else if (p.type === 'fountain') {
      const cx = p.x + p.w / 2, cy = p.y + p.h / 2;
      g.fillStyle = 'rgba(0,0,0,.45)';
      g.beginPath(); g.arc(cx, cy + 6, p.w / 2 + 4, 0, TAU); g.fill();
      g.fillStyle = '#1a1e26';
      g.beginPath(); g.arc(cx, cy, p.w / 2, 0, TAU); g.fill();
      g.strokeStyle = 'rgba(140,190,220,.25)'; g.lineWidth = 2; g.stroke();
      const wg = g.createRadialGradient(cx, cy, 4, cx, cy, p.w / 2 - 12);
      wg.addColorStop(0, 'rgba(80,150,190,.35)');
      wg.addColorStop(1, 'rgba(30,60,90,.15)');
      g.fillStyle = wg;
      g.beginPath(); g.arc(cx, cy, p.w / 2 - 14, 0, TAU); g.fill();
      g.fillStyle = 'rgba(160,210,240,.16)';
      g.beginPath(); g.arc(cx, cy, 8, 0, TAU); g.fill();
    }
  });

  /* --- 물 / 부두 --- */
  const wg = g.createLinearGradient(0, WATER.y - 40, 0, H);
  wg.addColorStop(0, '#0a1420');
  wg.addColorStop(.4, '#071019');
  wg.addColorStop(1, '#040a10');
  g.fillStyle = wg;
  g.fillRect(0, WATER.y - 40, W, H - WATER.y + 40);
  // 물결
  for (let i = 0; i < 160; i++) {
    const x = hash(i * 3.3) * W, y = WATER.y - 20 + hash(i * 7.1) * (H - WATER.y + 20);
    g.strokeStyle = 'rgba(110,180,230,' + (.02 + hash(i) * .05).toFixed(3) + ')';
    g.lineWidth = 1;
    g.beginPath(); g.moveTo(x, y); g.lineTo(x + 18 + hash(i * 2) * 40, y); g.stroke();
  }
  // 부두
  PIERS.forEach(p => {
    const px = p.x, pw = p.w;
    g.fillStyle = 'rgba(0,0,0,.5)'; g.fillRect(px + 6, 1556, pw, 250);
    g.fillStyle = '#2a2118'; g.fillRect(px, 1552, pw, 250);
    for (let yy = 1556; yy < 1800; yy += 14) {
      g.fillStyle = 'rgba(0,0,0,.22)'; g.fillRect(px + 3, yy, pw - 6, 3);
      g.fillStyle = 'rgba(232,200,126,.05)'; g.fillRect(px + 3, yy + 3, pw - 6, 1);
    }
    g.fillStyle = 'rgba(232,200,126,.10)';
    g.fillRect(px + 3, 1552, 5, 250);
    g.fillRect(px + pw - 8, 1552, 5, 250);
    // 기둥
    for (let yy = 1580; yy < 1800; yy += 74) {
      g.fillStyle = '#14110c'; g.fillRect(px + 4, yy, 10, 10); g.fillRect(px + pw - 14, yy, 10, 10);
    }
  });
  // 물가 라인
  g.strokeStyle = 'rgba(140,200,235,.18)'; g.lineWidth = 2;
  g.beginPath(); g.moveTo(0, WATER.y - 2); g.lineTo(W, WATER.y - 2); g.stroke();

  /* --- 낙서 --- */
  const tags = [
    ['BLACK SYNDICATE', 70, 660, -.03, 'rgba(232,200,126,.055)'],
    ['NO COPS', 1850, 660, .02, 'rgba(224,90,70,.07)'],
    ['PIER 9', 60, 1580, 0, 'rgba(120,200,170,.07)'],
    ['MONEY NEVER SLEEPS', 1180, 1580, 0, 'rgba(232,200,126,.05)']
  ];
  tags.forEach(t => {
    g.save(); g.translate(t[1], t[2]); g.rotate(t[3]);
    g.fillStyle = t[4]; g.font = '800 26px Pretendard, sans-serif'; g.textAlign = 'center';
    g.fillText(t[0], 0, 0); g.restore();
  });

  /* --- 잡동사니 --- */
  const junk = [
    [96, 470, 'bag'], [560, 468, 'bag'], [300, 500, 'bag'], [905, 462, 'bag'], [1300, 470, 'bag'],
    [1870, 480, 'bag'], [2180, 468, 'bag'], [120, 1240, 'bag'], [600, 1240, 'bag'], [1050, 1240, 'bag'],
    [2280, 1240, 'bag'], [420, 1450, 'bag'],
    [186, 596, 'hydrant'], [760, 608, 'hydrant'], [1520, 608, 'hydrant'], [2110, 608, 'hydrant'],
    [700, 240, 'pole'], [760, 240, 'pole'], [1680, 240, 'pole'], [1740, 240, 'pole'],
    [700, 1180, 'pole'], [760, 1180, 'pole'], [1680, 1180, 'pole'], [1740, 1180, 'pole'],
    [1060, 620, 'pole'], [2320, 1440, 'pole']
  ];
  junk.forEach(function (j) {
    const x = j[0], y = j[1], ty = j[2];
    if (ty === 'bag') {
      g.fillStyle = 'rgba(0,0,0,.45)';
      g.beginPath(); g.ellipse(x + 3, y + 4, 11, 7, 0, 0, TAU); g.fill();
      g.fillStyle = '#1b1f1c';
      g.beginPath(); g.ellipse(x, y, 11, 8, .3, 0, TAU); g.fill();
      g.fillStyle = 'rgba(255,255,255,.05)';
      g.beginPath(); g.ellipse(x - 3, y - 2, 5, 3, .3, 0, TAU); g.fill();
    } else if (ty === 'hydrant') {
      g.fillStyle = 'rgba(0,0,0,.4)';
      g.beginPath(); g.arc(x + 2, y + 3, 6, 0, TAU); g.fill();
      g.fillStyle = '#7c2a22';
      g.beginPath(); g.arc(x, y, 5.5, 0, TAU); g.fill();
      g.fillStyle = 'rgba(255,180,160,.25)';
      g.beginPath(); g.arc(x - 1.5, y - 1.5, 2.2, 0, TAU); g.fill();
    } else {
      g.fillStyle = 'rgba(0,0,0,.45)';
      g.beginPath(); g.arc(x + 3, y + 4, 6, 0, TAU); g.fill();
      g.fillStyle = '#15151b';
      g.beginPath(); g.arc(x, y, 5, 0, TAU); g.fill();
      g.strokeStyle = 'rgba(255,255,255,.08)'; g.lineWidth = 1; g.stroke();
    }
  });

  /* --- 버려진 전단 --- */
  for (let i = 0; i < 40; i++) {
    const x = 40 + hash(i * 2.7) * (W - 80);
    const y = 40 + hash(i * 5.9) * 1500;
    g.save(); g.translate(x, y); g.rotate(hash(i) * 3);
    g.fillStyle = 'rgba(210,200,175,.10)';
    g.fillRect(-4, -3, 8, 6);
    g.restore();
  }

  /* --- 지구 라벨 --- */
  DISTRICTS.forEach(d => {
    g.save();
    g.globalAlpha = .5;
    g.fillStyle = 'rgba(232,200,126,.16)';
    g.font = '800 11px Pretendard, sans-serif';
    g.textAlign = 'left';
    g.fillText(d.en, d.x + 26, d.y + 42);
    g.font = '700 9px Pretendard, sans-serif';
    g.fillStyle = 'rgba(232,200,126,.10)';
    g.fillText('BLACK SYNDICATE · ' + d.kr, d.x + 26, d.y + 58);
    g.restore();
  });

  bgCanvas = c;
}

/* ==========================================================================
   8. 스프라이트
   ========================================================================== */
const spr = {};
function makeGlow(color) {
  const c = document.createElement('canvas'); c.width = c.height = 128;
  const g = c.getContext('2d');
  const gr = g.createRadialGradient(64, 64, 2, 64, 64, 62);
  gr.addColorStop(0, hexA(color, .55));
  gr.addColorStop(.35, hexA(color, .2));
  gr.addColorStop(1, hexA(color, 0));
  g.fillStyle = gr; g.fillRect(0, 0, 128, 128);
  return c;
}
function buildSprites() {
  // 현금 다발
  let c = document.createElement('canvas'); c.width = c.height = 72;
  let g = c.getContext('2d');
  let gr = g.createRadialGradient(36, 36, 4, 36, 36, 34);
  gr.addColorStop(0, 'rgba(255,214,120,.55)'); gr.addColorStop(1, 'rgba(255,214,120,0)');
  g.fillStyle = gr; g.fillRect(0, 0, 72, 72);
  g.save(); g.translate(36, 38); g.rotate(-.18);
  g.fillStyle = '#7c5f24'; rrect(g, -17, -10, 34, 20, 3); g.fill();
  g.fillStyle = '#e6cc8c'; rrect(g, -16, -11, 32, 20, 3); g.fill();
  g.fillStyle = '#fbf0cf'; rrect(g, -13, -8, 26, 14, 2); g.fill();
  g.fillStyle = '#98762e'; g.font = 'bold 11px Georgia, serif'; g.textAlign = 'center'; g.fillText('₩', 0, 3);
  g.restore();
  spr.cash = c;

  // 황금 칩
  c = document.createElement('canvas'); c.width = c.height = 72;
  g = c.getContext('2d');
  gr = g.createRadialGradient(36, 36, 4, 36, 36, 34);
  gr.addColorStop(0, 'rgba(255,226,140,.6)'); gr.addColorStop(1, 'rgba(255,200,90,0)');
  g.fillStyle = gr; g.fillRect(0, 0, 72, 72);
  const cg = g.createRadialGradient(30, 28, 3, 36, 36, 18);
  cg.addColorStop(0, '#ffe9a8'); cg.addColorStop(.5, '#d9a94e'); cg.addColorStop(1, '#8c6722');
  g.fillStyle = cg; g.beginPath(); g.arc(36, 36, 16, 0, TAU); g.fill();
  g.strokeStyle = 'rgba(255,240,190,.7)'; g.lineWidth = 1.5; g.stroke();
  g.strokeStyle = 'rgba(90,66,20,.7)'; g.lineWidth = 1;
  g.beginPath(); g.arc(36, 36, 11, 0, TAU); g.stroke();
  g.fillStyle = '#6b4d18'; g.font = 'bold 12px Georgia'; g.textAlign = 'center';
  g.fillText('◆', 36, 40);
  spr.chip = c;

  spr.glowGold = makeGlow('#ffd166');
  spr.glowRed = makeGlow('#ff3b4d');
  spr.glowBlue = makeGlow('#5fa8ff');
  spr.glowViolet = makeGlow('#c77dff');
  spr.glowGreen = makeGlow('#57e08a');
}

/* ==========================================================================
   9. 입력
   ========================================================================== */
const keys = {};
const stick = { active: false, id: null, nx: 0, ny: 0, cx: 0, cy: 0 };

function keyDown(e) {
  const tag = (e.target && e.target.tagName) || '';
  if (tag === 'INPUT' || tag === 'TEXTAREA') return;
  const k = e.key.toLowerCase();
  gestureSeen = true;
  if (['arrowup', 'arrowdown', 'arrowleft', 'arrowright', ' ', 'shift'].indexOf(k) >= 0) e.preventDefault();
  if (e.repeat) { keys[k] = true; return; }
  keys[k] = true;

  if (k === 'shift') tryDash();
  if (k === ' ' || k === 'f') { sfxBoot(); firing = true; tryFire(); }
  if (k === 'r') startReload();
  if (k === 'w' || k === 'a' || k === 's' || k === 'd' || k.indexOf('arrow') === 0) mouseAimT = 0;
  if (k === 'e' || k === 'enter') { interact(); }
  if (k === '1') setTab('map');
  if (k === '2') setTab('biz');
  if (k === '3') setTab('crew');
  if (k === '4') setTab('card');
  if (k === 'escape') { if (modalOpen) closeModal(); else setTab('map'); }
}
function keyUp(e) {
  const k = e.key.toLowerCase();
  keys[k] = false;
  if (k === ' ' || k === 'f') firing = false;
}

function inputVec() {
  let x = 0, y = 0;
  if (keys['a'] || keys['arrowleft']) x -= 1;
  if (keys['d'] || keys['arrowright']) x += 1;
  if (keys['w'] || keys['arrowup']) y -= 1;
  if (keys['s'] || keys['arrowdown']) y += 1;
  if (stick.active) {
    const mag = Math.hypot(stick.nx, stick.ny);
    if (mag > 0.14) { x += stick.nx; y += stick.ny; }
  }
  const len = Math.hypot(x, y);
  if (len > 1) { x /= len; y /= len; }
  return { x: x, y: y, l: Math.min(len, 1) };
}

function bindStick() {
  const se = el.stick, knob = el.stickKnob;
  if (!se) return;
  function start(e) {
    if (modalOpen || sheetOpen) return;
    stick.active = true;
    stick.id = e.pointerId;
    const r = se.getBoundingClientRect();
    stick.cx = r.left + r.width / 2;
    stick.cy = r.top + r.height / 2;
    se.classList.add('active');
    try { se.setPointerCapture(e.pointerId); } catch (err) {}
    move(e);
    e.preventDefault();
  }
  function move(e) {
    if (!stick.active || e.pointerId !== stick.id) return;
    let dx = e.clientX - stick.cx, dy = e.clientY - stick.cy;
    const max = (se.offsetWidth / 2) * 0.62;
    const len = Math.hypot(dx, dy) || 1;
    if (len > max) { dx = dx / len * max; dy = dy / len * max; }
    knob.style.transform = 'translate(' + dx.toFixed(1) + 'px,' + dy.toFixed(1) + 'px)';
    stick.nx = dx / max;
    stick.ny = dy / max;
    const m = Math.hypot(stick.nx, stick.ny);
    if (m > 1) { stick.nx /= m; stick.ny /= m; }
    e.preventDefault();
  }
  function end(e) {
    if (e && e.pointerId !== stick.id) return;
    stick.active = false; stick.id = null;
    stick.nx = 0; stick.ny = 0;
    knob.style.transform = 'translate(0,0)';
    se.classList.remove('active');
  }
  se.addEventListener('pointerdown', start, { passive: false });
  se.addEventListener('pointermove', move, { passive: false });
  se.addEventListener('pointerup', end);
  se.addEventListener('pointercancel', end);
  se.addEventListener('lostpointercapture', end);
}

function tryDash() {
  if (modalOpen || sheetOpen) return;
  if (P.downT > 0) return;
  if (P.dashCd > 0) return;
  const iv = inputVec();
  if (iv.l > 0.1) { P.dirX = iv.x; P.dirY = iv.y; }
  const l = Math.hypot(P.dirX, P.dirY) || 1;
  P.dirX /= l; P.dirY /= l;
  P.dashT = DASH_TIME;
  P.dashCd = DASH_CD;
  if (navigator.vibrate) { try { navigator.vibrate(10); } catch (e) {} }
  for (let i = 0; i < 3; i++) {
    trails.push({ x: P.x, y: P.y, dirX: P.dirX, dirY: P.dirY, t: 0, dur: .35, walk: P.walk });
  }
}

/* ==========================================================================
   10. 엔티티
   ========================================================================== */
const pickups = [];
const vips = [];
const cops = [];
const parts = [];
const floats = [];
const trails = [];
let heatHoldT = 0;
let spawnT = 0;
let vipT = 22;
let pauseUI = false;
let flash = 0;

function rankName() { return rankObj().name; }

function addCash(amount) {
  amount = Math.max(0, amount || 0);
  if (!amount) return;
  S.cash += amount;
  S.runEarned += amount;
  S.lifetime += amount;
}

function payCash(amount) {
  const a = Math.min(S.cash, Math.max(0, amount));
  S.cash -= a;
  return a;
}

function toast(msg, sub, kind, ms) {
  const t = document.createElement('div');
  t.className = 'toast' + (kind === 'bad' ? ' crimson' : kind === 'gold' ? ' gold' : '');
  t.innerHTML = msg + (sub ? '<small>' + sub + '</small>' : '');
  el.toastWrap.appendChild(t);
  while (el.toastWrap.children.length > 3) el.toastWrap.firstChild.remove();
  setTimeout(() => {
    t.classList.add('out');
    setTimeout(() => t.remove(), 340);
  }, ms || 2400);
}

function addFloat(x, y, text, color, size, vy) {
  floats.push({ x: x, y: y, text: text, color: color || '#F6E3B4', size: size || 15, t: 0, dur: 1.25, vy: vy == null ? -34 : vy });
}

function spawnMoneyBurst(x, y, n) {
  for (let i = 0; i < n; i++) {
    parts.push({
      x: x + rand(-14, 14), y: y + rand(-12, 12),
      t: -(i * 0.045), dur: rand(.45, .8),
      rot: rand(0, TAU), spin: rand(-9, 9),
      size: rand(5, 8), kind: Math.random() < .2 ? 'chip' : 'bill'
    });
  }
}

function spawnSpark(x, y, color, n) {
  for (let i = 0; i < (n || 8); i++) {
    const a = rand(0, TAU), s = rand(30, 130);
    parts.push({ x: x, y: y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, t: 0, dur: rand(.35, .7), kind: 'spark', color: color, size: rand(1.6, 3.2) });
  }
}

function addHeat(v) { S.heat = clamp(S.heat + v, 0, 100); heatHoldT = 0.9; }
function addFever(v) {
  if (feverOn()) return;
  S.fever = clamp(S.fever + v, 0, 100);
  if (S.fever >= 100) startFever();
}
function startFever() {
  S.feverUntil = Date.now() + FEVER_MS;
  S.fever = 0;
  S.fevers++;
  document.body.classList.add('fever');
  cam.shake = Math.max(cam.shake, .6);
  toast('🔥 FEVER TIME', '10초간 수익 ×2 · 모든 수금 ×2', 'gold', 2400);
}

/* --- 수금 --- */
function collectVault(i) {
  const v = S.vault[i];
  if (v < 1) return;
  const gain = v * collectBonus() * (feverOn() ? 2 : 1);
  S.vault[i] = 0;
  addCash(gain);
  const b = BUILDINGS[i];
  spawnMoneyBurst(b.dx, b.dy - 16, clamp(Math.round(4 + Math.log10(gain + 10) * 2.2), 4, 14));
  addFloat(b.dx, b.dy - 96, '+' + fmt(gain), '#F8E9C4', 17);
  addHeat(4.5);
  addFever(9);
  cam.shake = Math.max(cam.shake, Math.min(.5, .12 + gain / 400000));
  if (navigator.vibrate) { try { navigator.vibrate(14); } catch (e) {} }
}

/* --- 스폰 --- */
function nearSpawn(minD, maxD) {
  const pool = SPAWNS.filter(s => {
    const d = Math.hypot(s.x - P.x, s.y - P.y);
    return d > (minD || 80) && d < (maxD || 1100);
  });
  return pool.length ? pool[Math.floor(Math.random() * pool.length)] : null;
}

function spawnPickup() {
  if (pickups.length >= 26) return;
  const s = nearSpawn(90, 1150);
  if (!s) return;
  const x = clamp(s.x + rand(-42, 42), 30, WORLD.w - 30);
  const y = clamp(s.y + rand(-32, 32), 30, WORLD.h - 30);
  if (blocked(x, y, 12)) return;
  const chip = Math.random() < .16;
  const base = Math.max(chip ? 480 : 170, cpsIdle() * (chip ? 34 : 11));
  pickups.push({ x: x, y: y, val: base, chip: chip, t: 0, life: 75, ph: rand(0, TAU) });
}

function spawnVip() {
  const s = nearSpawn(150, 760);
  if (!s) return;
  vips.push({ x: s.x + rand(-30, 30), y: s.y + rand(-24, 24), t: 0, life: 34, ph: rand(0, TAU), bob: rand(0, 6) });
}

function makeCop() {
  let best = null, bd = 1e9;
  for (let pi = 0; pi < PATROLS.length; pi++) {
    const path = PATROLS[pi];
    for (let k = 0; k < path.length; k++) {
      const d = Math.hypot(path[k][0] - P.x, path[k][1] - P.y);
      if (d > 330 && d < bd) { bd = d; best = { path: path, idx: k }; }
    }
  }
  const path = best ? best.path : PATROLS[0];
  const idx = best ? best.idx : 0;
  return {
    x: path[idx][0], y: path[idx][1], i: (idx + 1) % path.length, dir: 1, path: path,
    ang: 0, state: 'patrol', speed: 92, alert: 0, stun: 0, ph: rand(0, 10)
  };
}

function syncCops() {
  const want = (modalOpen || sheetOpen) ? cops.length : wantedLevel();
  while (cops.length < want) cops.push(makeCop());
  while (cops.length > want) cops.pop();
}

/* ==========================================================================
   10-1. 사운드 (Web Audio 합성)
   ========================================================================== */
const SFX = { ac: null, master: null, noise: null, muted: false };

function sfxBoot() {
  try {
    if (SFX.ac) {
      if (SFX.ac.state === 'suspended') SFX.ac.resume();
      return;
    }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    const ac = new AC();
    const master = ac.createGain();
    master.gain.value = 0.42;
    master.connect(ac.destination);
    const len = Math.floor(ac.sampleRate * 0.4);
    const buf = ac.createBuffer(1, len, ac.sampleRate);
    const d = buf.getChannelData(0);
    for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
    SFX.ac = ac; SFX.master = master; SFX.noise = buf;
  } catch (e) { SFX.ac = null; }
}

function sfxTone(type, f0, f1, dur, vol, delay) {
  if (!SFX.ac || SFX.muted) return;
  try {
    const ac = SFX.ac, t0 = ac.currentTime + (delay || 0);
    const o = ac.createOscillator(), g = ac.createGain();
    o.type = type;
    o.frequency.setValueAtTime(f0, t0);
    o.frequency.exponentialRampToValueAtTime(Math.max(24, f1), t0 + dur);
    g.gain.setValueAtTime(0.0001, t0);
    g.gain.exponentialRampToValueAtTime(Math.max(0.0003, vol), t0 + 0.006);
    g.gain.exponentialRampToValueAtTime(0.0001, t0 + dur);
    o.connect(g); g.connect(SFX.master);
    o.start(t0); o.stop(t0 + dur + 0.03);
  } catch (e) {}
}

function sfxNoise(dur, cut, vol, rate, delay) {
  if (!SFX.ac || SFX.muted || !SFX.noise) return;
  try {
    const ac = SFX.ac, t0 = ac.currentTime + (delay || 0);
    const s = ac.createBufferSource();
    s.buffer = SFX.noise;
    s.playbackRate.value = rate || 1;
    const f = ac.createBiquadFilter();
    f.type = 'lowpass';
    f.frequency.setValueAtTime(cut, t0);
    f.frequency.exponentialRampToValueAtTime(Math.max(240, cut * 0.28), t0 + dur);
    const g = ac.createGain();
    g.gain.setValueAtTime(vol, t0);
    g.gain.exponentialRampToValueAtTime(0.004, t0 + dur);
    s.connect(f); f.connect(g); g.connect(SFX.master);
    s.start(t0); s.stop(t0 + dur + 0.03);
  } catch (e) {}
}

function sfxGun(g) {
  if (!SFX.ac || SFX.muted) return;
  if (g.id === 'shotgun') {
    sfxNoise(0.22, 2200, 0.5, 0.8);
    sfxTone('square', 150, 46, 0.16, 0.22);
  } else if (g.id === 'smg') {
    sfxNoise(0.055, 4200, 0.26, 1.3);
    sfxTone('square', 320, 120, 0.05, 0.09);
  } else if (g.id === 'golden') {
    sfxNoise(0.13, 3400, 0.46, 1);
    sfxTone('sawtooth', 260, 52, 0.12, 0.2);
  } else if (g.id === 'revolver') {
    sfxNoise(0.10, 3100, 0.38, 1.05);
    sfxTone('square', 230, 60, 0.09, 0.16);
  } else {
    sfxNoise(0.085, 3600, 0.3, 1.15);
    sfxTone('square', 400, 90, 0.07, 0.11);
  }
}
function sfxHit() { sfxTone('triangle', 1500, 620, 0.055, 0.06); }
function sfxKill() {
  sfxTone('sawtooth', 330, 70, 0.3, 0.12);
  sfxNoise(0.18, 900, 0.18, 0.7);
}
function sfxHurt() {
  sfxTone('sine', 190, 62, 0.2, 0.2);
  sfxNoise(0.12, 1200, 0.12, 0.8);
}
function sfxPickup() {
  sfxTone('sine', 880, 880, 0.07, 0.08);
  sfxTone('sine', 1320, 1320, 0.09, 0.07, 0.06);
}
function sfxReload() {
  sfxTone('square', 500, 320, 0.035, 0.05);
  sfxTone('square', 380, 240, 0.04, 0.05, 0.12);
}
function sfxEmpty() { sfxTone('square', 240, 190, 0.04, 0.05); }
function sfxNpcShot() { sfxNoise(0.06, 2400, 0.13, 1.2); sfxTone('square', 300, 110, 0.05, 0.05); }

/* ==========================================================================
   10-2. 라이벌 조직 · 총기 전투
   ========================================================================== */
const npcs = [];
const bullets = [];
const drops = [];
let firing = false;
let firePressed = 0;
let mouseAimT = 0;
let mouseX = 0, mouseY = 0;
let hitFlash = 0;
let npcSfxT = 0;
let campInside = -1;
let gestureSeen = false;
let focusRival = null;
let stickTarget = null;

function vib(p) {
  if (!gestureSeen || !navigator.vibrate) return;
  try { navigator.vibrate(p); } catch (e) {}
}

function gunDef() { return GUNS[clamp(S.gunLv, 0, GUNS.length - 1)]; }

function npcById(id) {
  for (let i = 0; i < npcs.length; i++) if (npcs[i].id === id) return npcs[i];
  return null;
}

function nearestRival(x, y, maxD) {
  let best = null, bd = (maxD || 500) * (maxD || 500);
  for (let i = 0; i < npcs.length; i++) {
    const n = npcs[i];
    if (n.st === 2) continue;
    const d = dist2(x, y, n.x, n.y);
    if (d < bd) { bd = d; best = n; }
  }
  return best;
}

/* --- 생성 --- */
function makeRival(camp, campIdx, idx, tier) {
  let x = camp.x, y = camp.y;
  for (let k = 0; k < 26; k++) {
    const a = rand(0, TAU), d = rand(26, camp.r * 0.72);
    const tx = clamp(camp.x + Math.cos(a) * d, 26, WORLD.w - 26);
    const ty = clamp(camp.y + Math.sin(a) * d, 26, WORLD.h - 26);
    if (!blocked(tx, ty, NPC_R + 4)) { x = tx; y = ty; break; }
  }
  return {
    id: 'r' + campIdx + '_' + idx,
    camp: campIdx, tier: tier ? 1 : 0,
    name: tier ? '행동대장' : '라이벌 조직원',
    x: x, y: y, tx: x, ty: y, hx: camp.x, hy: camp.y,
    ang: rand(0, TAU), walk: rand(0, TAU), moving: false,
    hp: tier ? NPC_HP_BOSS : NPC_HP, hpMax: tier ? NPC_HP_BOSS : NPC_HP,
    r: tier ? 17 : NPC_R,
    st: 0, alert: 0, shCd: rand(0.4, 1.6), hurtT: 0, muzzleT: 0,
    deadT: 0, kbx: 0, kby: 0, wanderT: 0, wx: x, wy: y, ph: rand(0, 10), flash: 0
  };
}

function initRivals() {
  npcs.length = 0;
  for (let c = 0; c < RIVAL_CAMPS.length; c++) {
    const camp = RIVAL_CAMPS[c];
    for (let i = 0; i < 4; i++) npcs.push(makeRival(camp, c, i, i === 3));
  }
}

function respawnRival(n) {
  const camp = RIVAL_CAMPS[n.camp] || RIVAL_CAMPS[0];
  const fresh = makeRival(camp, n.camp, Number(String(n.id).split('_')[1]) || 0, n.tier);
  n.x = fresh.x; n.y = fresh.y; n.tx = n.x; n.ty = n.y;
  n.hp = n.hpMax; n.st = 0; n.deadT = 0; n.alert = 0; n.shCd = rand(.8, 2);
  n.kbx = n.kby = 0; n.hurtT = 0; n.muzzleT = 0;
  n.ang = rand(0, TAU);
}

function moveNpc(n, dx, dy) {
  if (dx) { const nx = n.x + dx; if (!blocked(nx, n.y, n.r)) n.x = nx; }
  if (dy) { const ny = n.y + dy; if (!blocked(n.x, ny, n.r)) n.y = ny; }
  n.x = clamp(n.x, 20, WORLD.w - 20);
  n.y = clamp(n.y, 20, WORLD.h - 20);
}

function angDiff(a, b) {
  let d = a - b;
  while (d > Math.PI) d -= TAU;
  while (d < -Math.PI) d += TAU;
  return d;
}

/* --- 총알 --- */
function spawnBullet(x, y, a, spd, dmg, owner, color, thick) {
  bullets.push({
    x: x, y: y, px: x, py: y,
    vx: Math.cos(a) * spd, vy: Math.sin(a) * spd,
    dmg: dmg, owner: owner, color: color || '#FFE3A6',
    thick: thick || 2, life: owner === 'p' ? .9 : 1.25, ang: a
  });
}

function segHitsCircle(x1, y1, x2, y2, cx, cy, cr) {
  const dx = x2 - x1, dy = y2 - y1;
  const l2 = dx * dx + dy * dy;
  let t = l2 > 0 ? ((cx - x1) * dx + (cy - y1) * dy) / l2 : 0;
  t = clamp(t, 0, 1);
  const px = x1 + dx * t, py = y1 + dy * t;
  return dist2(px, py, cx, cy) <= cr * cr;
}

function muzzleFx(x, y, a, color, size) {
  parts.push({ x: x, y: y, vx: 0, vy: 0, t: 0, dur: .09, kind: 'muzzle', size: size || 18, color: color || '#FFE3A6', ang: a });
  spawnSpark(x, y, color || '#FFD98A', 5);
}

/* --- 사격 --- */
function aimAngleNow() {
  if (mouseAimT > 0) return Math.atan2(mouseY - P.y, mouseX - P.x);
  const iv = inputVec();
  const base = Math.atan2(P.dirY, P.dirX);
  let target = null;
  if (stickTarget && stickTarget.st !== 2 && dist2(P.x, P.y, stickTarget.x, stickTarget.y) < 540 * 540) target = stickTarget;
  else target = nearestRival(P.x, P.y, 470);
  stickTarget = target;
  if (target) {
    const ta = Math.atan2(target.y - P.y, target.x - P.x);
    if (iv.l < 0.15) return ta;
    if (Math.abs(angDiff(ta, base)) < 0.6) return ta;
  }
  return base;
}

function tryFire() {
  if (pauseUI || modalOpen || sheetOpen || P.downT > 0) return;
  if (P.fireCd > 0 || P.reloadT > 0) return;
  const g = gunDef();
  if (P.ammo <= 0) { startReload(); return; }
  P.ammo--;
  P.fireCd = g.cd;
  P.muzzleT = .08;
  P.aimA = aimAngleNow();
  const iv = inputVec();
  if (iv.l < 0.15) { P.dirX = Math.cos(P.aimA); P.dirY = Math.sin(P.aimA); }
  for (let i = 0; i < g.pellets; i++) {
    const a = P.aimA + rand(-g.spread, g.spread) + (g.pellets > 1 ? rand(-.03, .03) : 0);
    spawnBullet(P.x + Math.cos(a) * 16, P.y + Math.sin(a) * 16, a, g.spd, g.dmg, 'p', g.color, g.pellets > 1 ? 1.6 : 2.3);
  }
  muzzleFx(P.x + Math.cos(P.aimA) * 22, P.y - 15 + Math.sin(P.aimA) * 14, P.aimA, g.color, g.shake > .3 ? 26 : 18);
  cam.shake = Math.max(cam.shake, g.shake);
  vib(g.pellets > 1 ? 22 : 9);
  sfxGun(g);
  if (MP.role) mpSend({ t: 'shoot', x: Math.round(P.x), y: Math.round(P.y), a: +P.aimA.toFixed(2), g: g.id });
  if (P.ammo <= 0) startReload();
}

function startReload() {
  if (P.reloadT > 0) return;
  const g = gunDef();
  if (P.ammo >= g.ammo) return;
  P.reloadT = g.reload;
  sfxReload();
}

function finishReload() {
  P.ammo = gunDef().ammo;
  P.reloadT = 0;
}

/* --- 라이벌 피격/사망 --- */
function hitRival(n, dmg, ang, fromShot) {
  if (n.st === 2) return;
  n.hp -= dmg;
  n.hurtT = .2;
  n.flash = 1;
  n.alert = 1;
  n.kbx += Math.cos(ang) * 46;
  n.kby += Math.sin(ang) * 46;
  addFloat(n.x, n.y - 52, '-' + Math.round(dmg), '#FF8A72', 15);
  spawnSpark(n.x + Math.cos(ang) * 6, n.y - 14 + Math.sin(ang) * 6, '#FF7A5C', 7);
  sfxHit();
  if (MP.role === 'host') mpSend({ t: 'nhit', id: n.id, dmg: Math.round(dmg), x: Math.round(n.x), y: Math.round(n.y) });
  if (n.hp <= 0) killRival(n);
}

function lootFor(n) {
  if (n.tier) return Math.round(rand(18000, 50000) / 100) * 100;
  return Math.round(rand(2000, 9000) / 100) * 100;
}

function killRival(n) {
  n.hp = 0;
  n.st = 2;
  n.deadT = 0;
  n.alert = 0;
  n.moving = false;
  S.kills++;
  addHeat(1.6);
  addFever(3);
  cam.shake = Math.max(cam.shake, n.tier ? .6 : .38);
  spawnMoneyBurst(n.x, n.y - 18, n.tier ? 22 : 13);
  spawnSpark(n.x, n.y - 10, '#8E1B22', 12);
  sfxKill();
  const list = [];
  const cash = lootFor(n);
  list.push({ x: n.x + rand(-10, 10), y: n.y + rand(-6, 10), val: cash, kind: 'cash' });
  list.push({ x: n.x + rand(-22, -12), y: n.y + rand(4, 14), val: 0, kind: 'ammo' });
  if (Math.random() < .22) list.push({ x: n.x + rand(12, 24), y: n.y + rand(-8, 8), val: 0, kind: 'medkit' });
  n.loot = cash;
  for (let i = 0; i < list.length; i++) addDrop(list[i]);
  if (MP.role === 'host') mpSend({ t: 'drops', ds: list });
  if (n.tier) toast('행동대장 처치', '+' + fmtExact(cash) + ' 현금이 떨어졌습니다', 'gold', 2200);
  vib([18, 30, 40]);
  updateArmory();
}

function npcFire(n) {
  const a = Math.atan2(P.y - n.y, P.x - n.x) + rand(-.11, .11);
  n.ang = a;
  n.muzzleT = .1;
  spawnBullet(n.x + Math.cos(a) * 15, n.y + Math.sin(a) * 15, a, 560, n.tier ? 9 : 5, 'n', '#FF6B4A', 2);
  muzzleFx(n.x + Math.cos(a) * 18, n.y - 15 + Math.sin(a) * 15, a, '#FF8A5C', 14);
  if (npcSfxT <= 0 && dist2(P.x, P.y, n.x, n.y) < 720 * 720) { npcSfxT = .09; sfxNpcShot(); }
  if (MP.role === 'host') mpSend({ t: 'nshot', id: n.id });
}

function damagePlayer(dmg, sx, sy) {
  if (P.downT > 0 || P.invT > 0) return;
  P.hp -= dmg;
  P.hurtT = 0;
  hitFlash = Math.min(1, hitFlash + .42);
  cam.shake = Math.max(cam.shake, .32);
  addFloat(P.x, P.y - 56, '-' + Math.round(dmg), '#FF9C86', 15);
  spawnSpark(P.x, P.y - 16, '#E04A3A', 6);
  sfxHurt();
  vib(35);
  if (P.hp <= 0) playerDown();
}

function playerDown() {
  P.hp = 0;
  P.downT = RESPAWN_TIME;
  P.dashT = 0;
  firing = false;
  P.reloadT = 0;
  S.deaths++;
  cam.shake = 1;
  addFloat(P.x, P.y - 70, 'DOWN', '#FF6B5A', 22);
  toast('병원 후송', '치료비를 내고 골목 시작점으로 돌아갑니다', 'bad', 2600);
}

function respawnPlayer() {
  const fee = Math.min(Math.floor(S.cash * 0.035), 8000);
  let paid = 0;
  if (fee > 0) paid = payCash(fee);
  P.x = SAFE_SPAWN.x;
  P.y = SAFE_SPAWN.y;
  P.hp = P.hpMax;
  P.invT = INV_TIME;
  P.hurtT = HP_REGEN_DELAY;
  P.ammo = gunDef().ammo;
  P.reloadT = 0;
  P.fireCd = 0;
  P.dashCd = 0;
  stickTarget = null;
  computeCamera(true);
  flash = .8;
  if (paid > 0) addFloat(P.x, P.y - 50, '-' + fmtExact(paid), '#FF9C86', 15);
  toast('치료 완료', paid > 0 ? '치료비 ' + fmtExact(paid) + ' · 체력 100%' : '체력 100%로 복귀했습니다', 'gold', 2400);
}

/* --- 드롭 아이템 --- */
function addDrop(d) {
  drops.push({ x: d.x, y: d.y, val: d.val || 0, kind: d.kind || 'cash', t: 0, life: 42, ph: rand(0, TAU) });
  if (drops.length > 60) drops.splice(0, drops.length - 60);
}

function collectDrop(d) {
  if (d.kind === 'cash') {
    const gain = d.val * (feverOn() ? 2 : 1);
    addCash(gain);
    addFloat(d.x, d.y - 26, '+' + fmt(gain), '#FFE9B0', 17);
    spawnMoneyBurst(d.x, d.y - 8, 10);
  } else if (d.kind === 'ammo') {
    finishReload();
    addFloat(d.x, d.y - 26, '탄약 +' + gunDef().ammo, '#FFC98A', 13);
  } else {
    P.hp = Math.min(P.hpMax, P.hp + 35);
    addFloat(d.x, d.y - 26, '+35 HP', '#8CE3A0', 14);
  }
  sfxPickup();
  spawnSpark(d.x, d.y - 8, d.kind === 'cash' ? '#FFD98A' : '#9BE7B0', 8);
  vib(8);
}

/* --- 업데이트 --- */
function updateRivals(dt, t) {
  const guest = MP.role === 'guest';
  for (let i = 0; i < npcs.length; i++) {
    const n = npcs[i];
    if (n.muzzleT > 0) n.muzzleT -= dt;
    if (n.hurtT > 0) n.hurtT -= dt;
    if (n.flash > 0) n.flash = Math.max(0, n.flash - dt * 6);

    if (n.st === 2) {
      n.deadT += dt;
      if (guest) continue;
      if (n.deadT > NPC_RESPAWN && dist2(P.x, P.y, n.hx, n.hy) > 320 * 320) respawnRival(n);
      continue;
    }

    if (guest) {
      n.x = lerp(n.x, n.tx, Math.min(1, dt * 9));
      n.y = lerp(n.y, n.ty, Math.min(1, dt * 9));
      n.walk += dt * (n.moving ? 9 : 2);
      const ta = Math.atan2((n.ty - n.y), (n.tx - n.x));
      if (Math.hypot(n.tx - n.x, n.ty - n.y) > 6) n.ang += angDiff(ta, n.ang) * Math.min(1, dt * 8);
      continue;
    }

    /* 넉백 */
    if (n.kbx || n.kby) {
      moveNpc(n, n.kbx * dt, n.kby * dt);
      n.kbx *= .84; n.kby *= .84;
      if (Math.abs(n.kbx) < 2) n.kbx = 0;
      if (Math.abs(n.kby) < 2) n.kby = 0;
    }

    const dx = P.x - n.x, dy = P.y - n.y;
    const d = Math.hypot(dx, dy) || 1;
    const canFight = P.downT <= 0;
    if (canFight && d < NPC_AGGRO) n.alert = Math.min(1, n.alert + dt * 2.2);
    else n.alert = Math.max(0, n.alert - dt * .9);

    let mvx = 0, mvy = 0;
    if (n.alert > .35 && canFight) {
      const face = Math.atan2(dy, dx);
      n.ang += angDiff(face, n.ang) * Math.min(1, dt * 7);
      if (d > 205) { mvx = dx / d; mvy = dy / d; }
      else if (d < 120) { mvx = -dx / d * .74; mvy = -dy / d * .74; }
      else { mvx = -dy / d * Math.sin(t * 1.3 + n.ph) * .6; mvy = dx / d * Math.sin(t * 1.3 + n.ph) * .6; }
      const sp = (n.tier ? 112 : 94);
      moveNpc(n, mvx * sp * dt, mvy * sp * dt);
      n.moving = Math.abs(mvx) + Math.abs(mvy) > .12;
      n.walk += dt * 9;
      n.shCd -= dt;
      const midX = (n.x + P.x) / 2, midY = (n.y + P.y) / 2;
      if (n.shCd <= 0 && d < NPC_RANGE && !blocked(midX, midY, 5)) {
        npcFire(n);
        n.shCd = rand(1.35, 2.15) * (n.tier ? .8 : 1);
      }
    } else {
      /* 순찰 */
      n.wanderT -= dt;
      if (n.wanderT <= 0) {
        n.wanderT = rand(1.6, 3.6);
        const a = rand(0, TAU), rr = rand(20, 90);
        n.wx = clamp(n.hx + Math.cos(a) * rr, 24, WORLD.w - 24);
        n.wy = clamp(n.hy + Math.sin(a) * rr, 24, WORLD.h - 24);
      }
      const wdx = n.wx - n.x, wdy = n.wy - n.y, wd = Math.hypot(wdx, wdy);
      if (wd > 12) {
        const sp = (n.tier ? 62 : 54);
        moveNpc(n, wdx / wd * sp * dt, wdy / wd * sp * dt);
        n.ang += angDiff(Math.atan2(wdy, wdx), n.ang) * Math.min(1, dt * 4);
        n.moving = true;
        n.walk += dt * 6;
      } else {
        n.moving = false;
        n.walk += dt * 1.6;
      }
    }
  }

  /* 동료끼리 겹치지 않게 서로 밀어내기 */
  if (!guest) {
    for (let i = 0; i < npcs.length; i++) {
      const n = npcs[i];
      if (n.st === 2) continue;
      for (let j = i + 1; j < npcs.length; j++) {
        const o = npcs[j];
        if (o.st === 2) continue;
        const dx = o.x - n.x, dy = o.y - n.y;
        const d2 = dx * dx + dy * dy;
        const minD = (n.r + o.r) * 1.62;
        if (d2 > 0.01 && d2 < minD * minD) {
          const d = Math.sqrt(d2) || 1;
          const push = Math.min(3.4, (minD - d) * .5);
          const ux = dx / d, uy = dy / d;
          moveNpc(n, -ux * push, -uy * push);
          moveNpc(o, ux * push, uy * push);
        }
      }
    }
  }
}

function updateBullets(dt) {
  for (let i = bullets.length - 1; i >= 0; i--) {
    const b = bullets[i];
    b.px = b.x; b.py = b.y;
    b.x += b.vx * dt;
    b.y += b.vy * dt;
    b.life -= dt;
    let dead = b.life <= 0;

    if (!dead && (b.x < 4 || b.y < 4 || b.x > WORLD.w - 4 || b.y > WORLD.h - 4)) dead = true;
    if (!dead && blocked(b.x, b.y, 2)) {
      spawnSpark(b.x, b.y - 14, '#D8C6A0', 4);
      dead = true;
    }

    if (!dead && (b.owner === 'p' || b.owner === 'a')) {
      for (let k = 0; k < npcs.length; k++) {
        const n = npcs[k];
        if (n.st === 2) continue;
        if (segHitsCircle(b.px, b.py, b.x, b.y, n.x, n.y, n.r + 3)) {
          if (MP.role === 'guest') {
            n.hp -= b.dmg; n.hurtT = .2; n.flash = 1;
            addFloat(n.x, n.y - 52, '-' + Math.round(b.dmg), '#FF8A72', 15);
            spawnSpark(b.x, b.y - 14, '#FF7A5C', 6);
            sfxHit();
            mpSend({ t: 'nhit', id: n.id, dmg: Math.round(b.dmg), x: Math.round(n.x), y: Math.round(n.y) });
          } else {
            hitRival(n, b.dmg, b.ang, true);
          }
          dead = true;
          break;
        }
      }
    } else if (!dead && b.owner === 'n') {
      if (P.downT <= 0 && P.invT <= 0 && segHitsCircle(b.px, b.py, b.x, b.y, P.x, P.y, PLAYER_R + 3)) {
        damagePlayer(b.dmg, b.px, b.py);
        dead = true;
      }
    }

    if (dead) bullets.splice(i, 1);
  }
}

function updateDrops(dt) {
  for (let i = drops.length - 1; i >= 0; i--) {
    const d = drops[i];
    d.t += dt;
    if (d.t > d.life) { drops.splice(i, 1); continue; }
    if (P.downT <= 0 && dist2(P.x, P.y, d.x, d.y) < 38 * 38) {
      collectDrop(d);
      drops.splice(i, 1);
    }
  }
}

function updateCombat(dt, t) {
  if (npcSfxT > 0) npcSfxT -= dt;
  if (P.fireCd > 0) P.fireCd -= dt;
  if (P.muzzleT > 0) P.muzzleT -= dt;
  if (mouseAimT > 0) mouseAimT -= dt;
  if (firing && mouseAimT > 0) mouseAimT = 1.4;
  if (hitFlash > 0) hitFlash = Math.max(0, hitFlash - dt * 2.4);
  if (P.invT > 0) P.invT -= dt;

  if (P.reloadT > 0) {
    P.reloadT -= dt;
    if (P.reloadT <= 0) finishReload();
  }

  if (P.downT > 0) {
    P.downT -= dt;
    firing = false;
    if (P.downT <= 0) respawnPlayer();
  } else {
    P.hurtT += dt;
    if (P.hurtT > HP_REGEN_DELAY && P.hp < P.hpMax) {
      P.hp = Math.min(P.hpMax, P.hp + HP_REGEN_RATE * dt);
    }
    if (firing && !pauseUI) tryFire();
  }

  updateRivals(dt, t);
  updateBullets(dt);
  updateDrops(dt);
  updateAllies(dt, t);

  /* 위험 구역 진입 알림 */
  let inside = -1;
  for (let i = 0; i < RIVAL_CAMPS.length; i++) {
    const c = RIVAL_CAMPS[i];
    if (dist2(P.x, P.y, c.x, c.y) < (c.r + 60) * (c.r + 60)) { inside = i; break; }
  }
  if (inside !== campInside) {
    campInside = inside;
    if (inside >= 0) toast('레드 스컬 구역', '라이벌 조직원이 순찰 중입니다 · 총으로 제압하세요', 'bad', 2600);
  }
}

/* ==========================================================================
   10-2c. 내 조직원(크루) — 대형 · 자동 전투 · 수금
   ========================================================================== */
const allies = [];
let allySfxT = 0;

/* 보스 기준 대형 위치 */
function crewSlot(roleId, idx, n) {
  const dx = P.dirX, dy = P.dirY;
  const rx = -dy, ry = dx;
  let side = 0, back = 0;
  if (roleId === 'shooter') {
    side = (idx - (n - 1) / 2) * 34;
    back = 36 + (idx % 2) * 10;
  } else if (roleId === 'collector') {
    side = idx === 0 ? -46 : 46;
    back = -10;
  } else {
    side = -30;
    back = 6;
  }
  return { x: P.x + rx * side - dx * back, y: P.y + ry * side - dy * back };
}

function findAlly(roleId, idx) {
  for (let i = 0; i < allies.length; i++) {
    if (allies[i].role === roleId && allies[i].idx === idx) return allies[i];
  }
  return null;
}

function makeAlly(roleId, idx) {
  const slot = crewSlot(roleId, idx, (S.crew[roleId] || []).length);
  let x = slot.x, y = slot.y;
  if (blocked(x, y, 11)) {
    x = P.x; y = P.y;
    for (let k = 0; k < 40; k++) {
      const ang = rand(0, TAU), d = rand(18, 64);
      const tx = clamp(P.x + Math.cos(ang) * d, 20, WORLD.w - 20);
      const ty = clamp(P.y + Math.sin(ang) * d, 20, WORLD.h - 20);
      if (!blocked(tx, ty, 11)) { x = tx; y = ty; break; }
    }
  }
  return {
    role: roleId, idx: idx, x: x, y: y, dirX: P.dirX, dirY: P.dirY,
    walk: rand(0, TAU), moving: false, aimA: P.aimA,
    fireCd: rand(.35, 1.0), muzzleT: 0, popT: 0,
    tx: x, ty: y, idleT: rand(.6, 2.4), target: -1, stuckT: 0
  };
}

/* 세이브와 실제 맵 위 크루를 맞춘다 */
function syncCrew(snap) {
  for (let r = 0; r < CREW_ROLES.length; r++) {
    const role = CREW_ROLES[r];
    const arr = S.crew[role.id] || [];
    for (let i = 0; i < arr.length; i++) {
      if (!findAlly(role.id, i)) allies.push(makeAlly(role.id, i));
    }
  }
  for (let i = allies.length - 1; i >= 0; i--) {
    const a = allies[i];
    if (!S.crew[a.role] || a.idx >= S.crew[a.role].length) allies.splice(i, 1);
  }
  if (snap) {
    for (let i = 0; i < allies.length; i++) {
      const a = allies[i];
      const n = (S.crew[a.role] || []).length;
      const slot = crewSlot(a.role, a.idx, n);
      if (blocked(slot.x, slot.y, 11)) continue;
      if (Math.hypot(a.x - P.x, a.y - P.y) > 520) { a.x = slot.x; a.y = slot.y; }
      a.tx = slot.x; a.ty = slot.y;
    }
  }
}

function moveAlly(a, dx, dy) {
  const R = 11;
  let moved = false;
  if (dx) {
    const nx = a.x + dx;
    if (!blocked(nx, a.y, R)) { a.x = nx; moved = true; }
  }
  if (dy) {
    const ny = a.y + dy;
    if (!blocked(a.x, ny, R)) { a.y = ny; moved = true; }
  }
  a.x = clamp(a.x, 18, WORLD.w - 18);
  a.y = clamp(a.y, 18, WORLD.h - 18);
  return moved;
}

/* 건물 모서리에서 막히면 45°/90° 옆으로 비켜서 따라온다 */
function allyDirOk(a, dx, dy) {
  const d = Math.hypot(dx, dy) || 1;
  return !blocked(a.x + dx / d * 16, a.y + dy / d * 16, 11);
}
function stepAlly(a, ux, uy, step) {
  const c = [
    [ux, uy],
    [ux - uy, uy + ux],
    [ux + uy, uy - ux],
    [-uy, ux],
    [uy, -ux],
    [-ux, -uy]
  ];
  for (let i = 0; i < c.length; i++) {
    const n = Math.hypot(c[i][0], c[i][1]) || 1;
    const dx = c[i][0] / n, dy = c[i][1] / n;
    if (!allyDirOk(a, dx, dy)) continue;
    if (moveAlly(a, dx * step, dy * step)) return true;
  }
  return false;
}

function lineFree(x1, y1, x2, y2) {
  for (let i = 1; i < 5; i++) {
    const k = i / 5;
    if (blocked(x1 + (x2 - x1) * k, y1 + (y2 - y1) * k, 4)) return false;
  }
  return true;
}

function sfxAllyShot() {
  if (allySfxT > 0) return;
  allySfxT = .11;
  sfxNoise(0.05, 3000, 0.07, 1.35);
  sfxTone('square', 520, 200, 0.04, 0.035);
}

/* --- 수금원 --- */
function collectorVaultTarget(a) {
  let best = -1, bd = 1e9;
  for (let i = 0; i < BUILDINGS.length; i++) {
    if (S.biz[i] <= 0) continue;
    if (S.vault[i] < Math.max(1, bizCps(i) * 8)) continue;
    let taken = false;
    for (let j = 0; j < allies.length; j++) {
      const o = allies[j];
      if (o === a || o.role !== 'collector' || o.idx > a.idx) continue;
      if (o.target === i) { taken = true; break; }
    }
    if (taken) continue;
    const d = dist2(a.x, a.y, BUILDINGS[i].dx, BUILDINGS[i].dy);
    if (d < bd) { bd = d; best = i; }
  }
  return best;
}

function crewCollectVault(a, i) {
  const v = S.vault[i];
  if (v < 1) return;
  const st = crewStats('collector', crewLv(a.role, a.idx));
  const gain = v * collectBonus() * (1 + st.bonus) * (feverOn() ? 2 : 1);
  S.vault[i] = 0;
  addCash(gain);
  S.crewEarned += gain;
  const b = BUILDINGS[i];
  addFloat(a.x, a.y - 58, '+' + fmt(gain) + ' (수금)', '#9BF0D8', 15, -30);
  spawnMoneyBurst(b.dx, b.dy - 14, 8);
  spawnSpark(a.x, a.y - 12, '#9BF0D8', 6);
  addHeat(1.6);
  addFever(3);
  a.popT = .5;
  if (dist2(P.x, P.y, a.x, a.y) < 520 * 520) sfxPickup();
}

function crewGrabPickup(a, p) {
  const idx = pickups.indexOf(p);
  if (idx < 0) return;
  pickups.splice(idx, 1);
  const st = crewStats('collector', crewLv(a.role, a.idx));
  const gain = p.val * collectBonus() * (1 + st.bonus) * (feverOn() ? 2 : 1);
  addCash(gain);
  S.crewEarned += gain;
  addFloat(p.x, p.y - 30, '+' + fmt(gain) + ' (수금)', '#9BF0D8', 14, -26);
  spawnSpark(p.x, p.y - 6, p.chip ? '#ffd166' : '#8cebd2', p.chip ? 9 : 5);
  addFever(p.chip ? 6 : 2.5);
  sfxPickup();
  a.popT = .4;
}

function collectorRoamBase(a) {
  let best = null, bd = 1e9;
  for (let i = 0; i < BUILDINGS.length; i++) {
    if (S.biz[i] <= 0) continue;
    const d = dist2(a.x, a.y, BUILDINGS[i].dx, BUILDINGS[i].dy);
    if (d < bd) { bd = d; best = BUILDINGS[i]; }
  }
  if (best) return { x: best.dx, y: best.dy + 26 };
  return { x: P.x, y: P.y };
}

/* --- 사격 --- */
function crewShoot(a, target, st) {
  const ang = Math.atan2(target.y - a.y, target.x - a.x) + rand(-.055, .055);
  a.aimA = ang;
  a.muzzleT = .1;
  a.fireCd = st.cd * rand(.92, 1.1);
  spawnBullet(a.x + Math.cos(ang) * 15, a.y - 16 + Math.sin(ang) * 13, ang, 980, st.dmg, 'a', a.role === 'fixer' ? '#B6F2A8' : '#8CEBD2', 1.9);
  muzzleFx(a.x + Math.cos(ang) * 18, a.y - 16 + Math.sin(ang) * 12, ang, a.role === 'fixer' ? '#B6F2A8' : '#9BF0D8', 13);
  if (dist2(P.x, P.y, a.x, a.y) < 640 * 640) sfxAllyShot();
}

/* --- 업데이트 --- */
function updateAllies(dt, t) {
  if (allySfxT > 0) allySfxT -= dt;
  if (!allies.length) return;

  for (let ai = 0; ai < allies.length; ai++) {
    const a = allies[ai];
    const lv = crewLv(a.role, a.idx);
    if (!lv) continue;
    const st = crewStats(a.role, lv);
    if (a.muzzleT > 0) a.muzzleT -= dt;
    if (a.fireCd > 0) a.fireCd -= dt;
    if (a.popT > 0) a.popT -= dt;

    /* 화면 밖까지 멀어지면 대형 자리로 복귀 (수금원은 임무 수행 중이므로 더 멀리서만) */
    const far = a.role === 'collector' ? 1500 : 760;
    const d2p = dist2(a.x, a.y, P.x, P.y);
    if (d2p > far * far || (a.role !== 'collector' && d2p > 380 * 380 && !lineFree(a.x, a.y, P.x, P.y))) {
      const s0 = crewSlot(a.role, a.idx, (S.crew[a.role] || []).length);
      if (!blocked(s0.x, s0.y, 11)) {
        a.x = s0.x; a.y = s0.y; a.tx = s0.x; a.ty = s0.y;
        a.target = -1; a.stuckT = 0;
      }
    }

    let goalX = a.x, goalY = a.y;
    let speed = st.spd;
    let moveK = 1;

    if (a.role === 'collector') {
      /* 1) 비울 금고 2) 떨어진 현금 3) 사업장/보스 주변 배회 */
      const bi = collectorVaultTarget(a);
      a.target = bi;
      let hasGoal = false;
      if (bi >= 0) {
        const b = BUILDINGS[bi];
        goalX = b.dx;
        goalY = b.dy + 22;
        hasGoal = true;
        if (dist2(a.x, a.y, b.dx, b.dy) < 46 * 46) crewCollectVault(a, bi);
      }
      if (!hasGoal) {
        let pk = null, pd = 340 * 340;
        for (let i = 0; i < pickups.length; i++) {
          const p = pickups[i];
          const d = dist2(a.x, a.y, p.x, p.y);
          if (d < pd) { pd = d; pk = p; }
        }
        if (pk) {
          goalX = pk.x;
          goalY = pk.y;
          hasGoal = true;
          if (pd < 30 * 30) crewGrabPickup(a, pk);
        }
      }
      if (!hasGoal) {
        a.idleT -= dt;
        if (a.idleT <= 0 || dist2(a.x, a.y, a.tx, a.ty) < 12 * 12) {
          a.idleT = rand(2.6, 4.8);
          const base = collectorRoamBase(a);
          const ang = rand(0, TAU), rr = rand(26, 120);
          a.tx = clamp(base.x + Math.cos(ang) * rr, 26, WORLD.w - 26);
          a.ty = clamp(base.y + Math.sin(ang) * rr, 26, WORLD.h - 26);
        }
        goalX = a.tx;
        goalY = a.ty;
      }
    } else {
      const n = (S.crew[a.role] || []).length;
      const slot = crewSlot(a.role, a.idx, n);
      goalX = slot.x;
      goalY = slot.y;

      const target = nearestRival(a.x, a.y, st.range);
      if (target && lineFree(a.x, a.y, target.x, target.y)) {
        a.aimA = Math.atan2(target.y - a.y, target.x - a.x);
        moveK = .38;
        if (a.fireCd <= 0) crewShoot(a, target, st);
      }

      if (a.role === 'fixer') {
        /* 체력 지속 회복 */
        if (P.downT <= 0 && dist2(a.x, a.y, P.x, P.y) < 200 * 200) {
          if (P.hp < P.hpMax) {
            P.hp = Math.min(P.hpMax, P.hp + st.heal * dt);
            if (a.popT <= 0) {
              a.popT = 2.8;
              addFloat(P.x, P.y - 62, '+치료', '#9BE7B0', 12, -22);
              spawnSpark(P.x, P.y - 14, '#9BE7B0', 3);
            }
          }
        }
      }
    }

    /* 이동 */
    const ddx = goalX - a.x, ddy = goalY - a.y;
    const dd = Math.hypot(ddx, ddy);
    if (dd > 9) {
      const ux = ddx / dd, uy = ddy / dd;
      const step = speed * moveK * dt;
      const ok = stepAlly(a, ux, uy, step);
      a.moving = true;
      a.walk += dt * (moveK < 1 ? 5 : 9.5);
      if (dd > 18) { a.dirX = ux; a.dirY = uy; }
      if (!ok) {
        a.stuckT += dt;
        if (a.stuckT > .35) {
          a.stuckT = 0;
          const ang = rand(0, TAU);
          moveAlly(a, Math.cos(ang) * step * 2, Math.sin(ang) * step * 2);
          if (a.role === 'collector') { a.idleT = 0; a.tx = a.x; a.ty = a.y; a.target = -1; }
        }
      } else {
        a.stuckT = 0;
      }
    } else {
      a.moving = false;
      a.walk += dt * 2;
      a.stuckT = 0;
    }
  }
}

/* --- 렌더 --- */
function drawAlly(a, t) {
  if (!inViewPad(a.x, a.y, 100)) return;
  const lv = crewLv(a.role, a.idx);
  const role = crewRole(a.role);
  const rgb = a.role === 'collector' ? '232,200,126' : (a.role === 'fixer' ? '123,224,160' : '95,227,192');
  const hex = role.color;
  const bob = a.moving ? -Math.abs(Math.sin(a.walk)) * 1.5 : Math.sin(t * 2 + a.idx) * .5;
  const sw = a.moving ? Math.sin(a.walk) * 2.6 : 0;

  ctx.save();

  /* 수금 직후 반짝임 */
  if (a.popT > 0) {
    ctx.fillStyle = 'rgba(' + rgb + ',' + (a.popT * .5).toFixed(2) + ')';
    ctx.beginPath(); ctx.ellipse(a.x, a.y + 2, 24, 11, 0, 0, TAU); ctx.fill();
  }

  /* 아군 표식 링 */
  const pulse = .46 + Math.sin(t * 2.6 + a.idx) * .13;
  ctx.strokeStyle = 'rgba(' + rgb + ',' + pulse.toFixed(2) + ')';
  ctx.lineWidth = 1.5;
  ctx.beginPath(); ctx.ellipse(a.x, a.y + 4, 16, 7.5, 0, 0, TAU); ctx.stroke();
  ctx.strokeStyle = 'rgba(' + rgb + ',.13)';
  ctx.lineWidth = 4.5;
  ctx.beginPath(); ctx.ellipse(a.x, a.y + 4, 16, 7.5, 0, 0, TAU); ctx.stroke();

  /* 그림자 */
  ctx.fillStyle = 'rgba(0,0,0,.5)';
  ctx.beginPath(); ctx.ellipse(a.x, a.y + 4, 12, 5.5, 0, 0, TAU); ctx.fill();

  ctx.translate(a.x, a.y + bob);

  /* 다리 */
  const liftL = Math.max(0, sw), liftR = Math.max(0, -sw);
  ctx.fillStyle = '#0c0b12';
  rrect(ctx, -7, -11 - liftL, 6, 12, 2.6); ctx.fill();
  rrect(ctx, 1, -11 - liftR, 6, 12, 2.6); ctx.fill();
  ctx.fillStyle = '#1b1724';
  rrect(ctx, -7.5, -2 - liftL, 7, 4, 2); ctx.fill();
  rrect(ctx, 0.5, -2 - liftR, 7, 4, 2); ctx.fill();

  /* 검은 정장 */
  const bodyG = ctx.createLinearGradient(-9, 0, 9, 0);
  bodyG.addColorStop(0, '#2e2c40');
  bodyG.addColorStop(.5, '#191725');
  bodyG.addColorStop(1, '#0d0c14');
  ctx.fillStyle = bodyG;
  rrect(ctx, -9, -29, 18, 21, 6); ctx.fill();
  ctx.strokeStyle = 'rgba(' + rgb + ',.48)';
  ctx.lineWidth = 1; ctx.stroke();

  /* 셔츠 + 역할색 넥타이 */
  ctx.fillStyle = '#E8E2D4';
  ctx.beginPath();
  ctx.moveTo(-3.6, -29); ctx.lineTo(3.6, -29); ctx.lineTo(1.6, -19); ctx.lineTo(-1.6, -19);
  ctx.closePath(); ctx.fill();
  ctx.fillStyle = hex;
  ctx.beginPath();
  ctx.moveTo(-1.2, -28.4); ctx.lineTo(1.2, -28.4); ctx.lineTo(1.5, -21); ctx.lineTo(0, -19); ctx.lineTo(-1.5, -21);
  ctx.closePath(); ctx.fill();

  /* 역할 배지 */
  if (a.role === 'fixer') {
    ctx.fillStyle = '#EAF7EC';
    rrect(ctx, -7.6, -26, 4.4, 4.4, .8); ctx.fill();
    ctx.fillStyle = '#2FA65A';
    ctx.fillRect(-6.4, -25.4, .9, 3.2);
    ctx.fillRect(-6.1, -24, 2.6, .9);
  } else if (a.role === 'collector') {
    ctx.fillStyle = 'rgba(232,200,126,.92)';
    ctx.beginPath(); ctx.arc(-5.6, -23.6, 2.6, 0, TAU); ctx.fill();
    ctx.fillStyle = '#2A1E08';
    ctx.font = '800 4.6px Pretendard, sans-serif';
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    ctx.fillText('₩', -5.6, -23.4);
  } else {
    ctx.fillStyle = 'rgba(95,227,192,.95)';
    rrect(ctx, -7.8, -25.6, 3.2, 3.2, 1); ctx.fill();
  }

  /* 팔 */
  ctx.fillStyle = '#191725';
  rrect(ctx, -11.6, -26 + sw * .6, 4.6, 12, 2.2); ctx.fill();
  rrect(ctx, 7, -26 - sw * .6, 4.6, 12, 2.2); ctx.fill();
  ctx.fillStyle = '#C79A78';
  ctx.beginPath(); ctx.arc(-9.4, -13.6 + sw * .6, 2.1, 0, TAU); ctx.fill();
  ctx.beginPath(); ctx.arc(9.4, -13.6 - sw * .6, 2.1, 0, TAU); ctx.fill();

  /* 목 · 머리 */
  ctx.fillStyle = '#A5765A';
  rrect(ctx, -2.6, -33, 5.2, 5, 1.8); ctx.fill();
  ctx.fillStyle = '#221b2a';
  ctx.beginPath(); ctx.arc(0, -39, 8, 0, TAU); ctx.fill();
  ctx.fillStyle = '#BE8E6C';
  ctx.beginPath(); ctx.ellipse(0, -38.6, 6.9, 7.3, 0, 0, TAU); ctx.fill();
  ctx.fillStyle = '#1d1724';
  ctx.beginPath(); ctx.arc(0, -39.4, 7.1, Math.PI * 1.02, Math.PI * 1.98); ctx.fill();
  /* 선글라스 (아군 공통) */
  ctx.fillStyle = '#06050a';
  rrect(ctx, -6, -41.4, 12, 4.4, 1.7); ctx.fill();
  ctx.fillStyle = 'rgba(' + rgb + ',.6)';
  ctx.fillRect(-5, -40.6, 2.1, 1.1);
  ctx.fillRect(2.4, -40.6, 1.5, 1);
  /* 턱 */
  ctx.fillStyle = 'rgba(90,58,42,.32)';
  ctx.fillRect(-2, -34.2, 4, 1);

  /* 무기 또는 가방 */
  if (a.role === 'collector') {
    ctx.fillStyle = '#241b0e';
    rrect(ctx, -16, -19, 9, 8.4, 1.8); ctx.fill();
    ctx.fillStyle = hex;
    rrect(ctx, -16, -19, 9, 2, 1); ctx.fill();
    ctx.strokeStyle = 'rgba(20,14,6,.7)';
    ctx.lineWidth = 1;
    ctx.beginPath(); ctx.arc(-11.5, -19.6, 2, Math.PI, TAU); ctx.stroke();
  } else {
    const fa = a.aimA;
    ctx.save();
    ctx.translate(Math.cos(fa) * 5, -17 + Math.sin(fa) * 4);
    ctx.rotate(fa);
    ctx.fillStyle = '#191725';
    rrect(ctx, -2, -2.4, 11, 4.8, 2.2); ctx.fill();
    ctx.fillStyle = a.role === 'fixer' ? '#2E4638' : '#14131b';
    rrect(ctx, 7, -1.9, 11, 3.8, 1.3); ctx.fill();
    ctx.strokeStyle = 'rgba(' + rgb + ',.5)';
    ctx.lineWidth = .8; ctx.stroke();
    ctx.fillStyle = '#3b3a48';
    rrect(ctx, 8, 1.1, 3.2, 4, 1); ctx.fill();
    if (a.muzzleT > 0) {
      const k = clamp(a.muzzleT / .1, 0, 1);
      ctx.fillStyle = 'rgba(255,240,200,' + (.9 * k).toFixed(2) + ')';
      ctx.beginPath(); ctx.arc(19, 0, 4.6 * k + 1.6, 0, TAU); ctx.fill();
      ctx.fillStyle = 'rgba(155,240,216,' + (.55 * k).toFixed(2) + ')';
      ctx.beginPath(); ctx.arc(22, 0, 7 * k + 2, 0, TAU); ctx.fill();
    }
    ctx.restore();
  }

  /* 아군 표식 (머리 위 화살표 + 레벨) */
  ctx.fillStyle = 'rgba(' + rgb + ',.95)';
  ctx.beginPath();
  ctx.moveTo(0, -50); ctx.lineTo(-4.2, -56.5); ctx.lineTo(4.2, -56.5);
  ctx.closePath(); ctx.fill();
  ctx.font = '800 8.5px Pretendard, sans-serif';
  ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
  ctx.fillStyle = 'rgba(210,255,244,.88)';
  ctx.fillText('Lv.' + lv, 0, -63);

  ctx.restore();
}

/* ==========================================================================
   10-3. 전투 렌더
   ========================================================================== */
function drawRivalZone(ci, t) {
  const c = RIVAL_CAMPS[ci];
  if (!inViewPad(c.x, c.y, c.r + 120)) return;
  const g = ctx.createRadialGradient(c.x, c.y, c.r * .25, c.x, c.y, c.r);
  g.addColorStop(0, 'rgba(180,30,40,.10)');
  g.addColorStop(.75, 'rgba(150,24,34,.05)');
  g.addColorStop(1, 'rgba(150,24,34,0)');
  ctx.save();
  ctx.fillStyle = g;
  ctx.beginPath(); ctx.ellipse(c.x, c.y, c.r, c.r * .62, 0, 0, TAU); ctx.fill();
  ctx.strokeStyle = 'rgba(226,64,64,.22)';
  ctx.lineWidth = 1.6;
  ctx.setLineDash([9, 12]);
  ctx.lineDashOffset = -t * 16;
  ctx.beginPath(); ctx.ellipse(c.x, c.y, c.r * .92, c.r * .57, 0, 0, TAU); ctx.stroke();
  ctx.setLineDash([]);
  ctx.globalAlpha = .5;
  ctx.fillStyle = '#E24A4A';
  ctx.font = '800 9px Pretendard, sans-serif';
  ctx.textAlign = 'center';
  ctx.fillText('RIVAL TERRITORY', c.x, c.y + c.r * .62 + 16);
  ctx.restore();
}

function drawDrop(d, t) {
  if (!inViewPad(d.x, d.y, 60)) return;
  const bob = Math.sin(t * 3 + d.ph) * 2.2;
  const fade = d.t > d.life - 4 ? (Math.sin(t * 14) > 0 ? 1 : .35) : 1;
  ctx.save();
  ctx.globalAlpha = fade;
  ctx.fillStyle = 'rgba(0,0,0,.4)';
  ctx.beginPath(); ctx.ellipse(d.x, d.y + 6, 12, 5, 0, 0, TAU); ctx.fill();

  if (d.kind === 'cash') {
    /* 빛기둥 + 바닥 링 */
    const beam = ctx.createLinearGradient(0, d.y - 78, 0, d.y + 4);
    beam.addColorStop(0, 'rgba(255,209,102,0)');
    beam.addColorStop(.55, 'rgba(255,209,102,.10)');
    beam.addColorStop(1, 'rgba(255,209,102,.22)');
    ctx.fillStyle = beam;
    ctx.fillRect(d.x - 14, d.y - 78, 28, 82);
    ctx.strokeStyle = 'rgba(255,209,102,' + (0.28 + Math.sin(t * 4 + d.ph) * 0.12).toFixed(2) + ')';
    ctx.lineWidth = 1.4;
    ctx.beginPath(); ctx.ellipse(d.x, d.y + 6, 17, 7, 0, 0, TAU); ctx.stroke();
    ctx.globalAlpha = fade * .55;
    ctx.drawImage(spr.glowGold, d.x - 34, d.y - 40 + bob, 68, 68);
    ctx.globalAlpha = fade;
    /* 지폐 다발 */
    ctx.fillStyle = '#A9843F';
    rrect(ctx, d.x - 14, d.y - 8 + bob, 28, 10, 2); ctx.fill();
    ctx.fillStyle = '#E8C87E';
    rrect(ctx, d.x - 14, d.y - 11 + bob, 28, 10, 2); ctx.fill();
    ctx.fillStyle = '#F6E3AE';
    rrect(ctx, d.x - 14, d.y - 14 + bob, 28, 6, 2); ctx.fill();
    ctx.fillStyle = '#6B4E1C';
    rrect(ctx, d.x - 4, d.y - 14 + bob, 8, 16, 1.6); ctx.fill();
    ctx.fillStyle = '#FFE9B8';
    ctx.font = '800 7px Pretendard, sans-serif';
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    ctx.fillText('₩', d.x, d.y - 6 + bob);
  } else if (d.kind === 'ammo') {
    ctx.fillStyle = 'rgba(255,180,90,' + (0.10 + Math.sin(t * 4 + d.ph) * .05).toFixed(2) + ')';
    ctx.beginPath(); ctx.ellipse(d.x, d.y + 6, 14, 6, 0, 0, TAU); ctx.fill();
    ctx.fillStyle = '#6E4A22';
    rrect(ctx, d.x - 10, d.y - 15 + bob, 20, 16, 2); ctx.fill();
    ctx.strokeStyle = 'rgba(255,200,120,.65)';
    ctx.lineWidth = 1; ctx.stroke();
    ctx.fillStyle = '#E0A860';
    ctx.font = '800 6px Pretendard, sans-serif';
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    ctx.fillText('AMMO', d.x, d.y - 7 + bob);
  } else {
    ctx.fillStyle = 'rgba(120,240,150,' + (0.08 + Math.sin(t * 4 + d.ph) * .04).toFixed(2) + ')';
    ctx.beginPath(); ctx.ellipse(d.x, d.y + 6, 13, 6, 0, 0, TAU); ctx.fill();
    ctx.fillStyle = '#EDE4D2';
    rrect(ctx, d.x - 10, d.y - 16 + bob, 20, 16, 2); ctx.fill();
    ctx.strokeStyle = 'rgba(60,40,30,.25)'; ctx.lineWidth = 1; ctx.stroke();
    ctx.fillStyle = '#D23B32';
    ctx.fillRect(d.x - 6.5, d.y - 10 + bob, 13, 3.4);
    ctx.fillRect(d.x - 1.7, d.y - 14.5 + bob, 3.4, 12);
  }
  ctx.restore();
  ctx.globalAlpha = 1;
}

function drawBullets(t) {
  ctx.save();
  ctx.lineCap = 'round';
  for (let i = 0; i < bullets.length; i++) {
    const b = bullets[i];
    if (!inViewPad(b.x, b.y, 60)) continue;
    const tx = b.x - b.vx * .022, ty = b.y - b.vy * .022 - 14;
    ctx.strokeStyle = hexA(b.color, .28);
    ctx.lineWidth = b.thick * 3.2;
    ctx.beginPath(); ctx.moveTo(tx, ty); ctx.lineTo(b.x, b.y - 14); ctx.stroke();
    ctx.strokeStyle = b.color;
    ctx.lineWidth = b.thick;
    ctx.beginPath(); ctx.moveTo(tx, ty); ctx.lineTo(b.x, b.y - 14); ctx.stroke();
    ctx.fillStyle = '#FFFDF2';
    ctx.beginPath(); ctx.arc(b.x, b.y - 14, b.thick * .9, 0, TAU); ctx.fill();
  }
  ctx.restore();
}

function drawRival(n, t) {
  if (!inViewPad(n.x, n.y, 130)) return;
  const dead = n.st === 2;
  const fall = dead ? clamp(n.deadT / .38, 0, 1) : 0;
  const fade = dead ? clamp(1 - (n.deadT - 1.5) / 1.7, 0, 1) : 1;
  if (fade <= 0) return;

  /* 위협 표시 */
  if (!dead && n.alert > .35) {
    const a = .18 + n.alert * .22;
    ctx.save();
    ctx.fillStyle = 'rgba(220,50,50,' + (a * .25).toFixed(3) + ')';
    ctx.beginPath(); ctx.ellipse(n.x, n.y, 44, 26, 0, 0, TAU); ctx.fill();
    ctx.restore();
  }

  ctx.save();
  ctx.globalAlpha = fade;

  /* 그림자 / 혈흔 */
  if (dead) {
    ctx.fillStyle = 'rgba(90,14,18,.45)';
    ctx.beginPath(); ctx.ellipse(n.x, n.y + 2, 22 * fall + 6, 10 * fall + 3, 0, 0, TAU); ctx.fill();
  }
  ctx.fillStyle = 'rgba(0,0,0,.5)';
  ctx.beginPath(); ctx.ellipse(n.x, n.y + 4, 13, 6, 0, 0, TAU); ctx.fill();

  const bob = dead ? 0 : (n.moving ? -Math.abs(Math.sin(n.walk)) * 1.5 : Math.sin(t * 2 + n.ph) * .6);
  const sw = n.moving ? Math.sin(n.walk) * 2.8 : 0;

  ctx.translate(n.x, n.y + bob);
  if (dead) ctx.rotate(fall * 1.35);

  /* 다리 */
  ctx.fillStyle = '#1a1013';
  rrect(ctx, -7, -10, 6, 11, 2.6); ctx.fill();
  rrect(ctx, 1, -10, 6, 11, 2.6); ctx.fill();

  /* 붉은 재킷 몸통 */
  const bodyG = ctx.createLinearGradient(-10, 0, 10, 0);
  bodyG.addColorStop(0, n.flash > .4 ? '#FF8A7A' : '#A8242C');
  bodyG.addColorStop(.5, n.flash > .4 ? '#FF6A5A' : '#7E1A22');
  bodyG.addColorStop(1, n.flash > .4 ? '#C43A3A' : '#4E0F16');
  ctx.fillStyle = bodyG;
  rrect(ctx, -9.5, -27, 19, 20, 6); ctx.fill();
  ctx.strokeStyle = 'rgba(255,120,110,.34)';
  ctx.lineWidth = 1; ctx.stroke();

  /* 스컬 엠블럼 */
  ctx.fillStyle = 'rgba(255,225,225,.65)';
  ctx.beginPath(); ctx.arc(-1, -19, 2.6, 0, TAU); ctx.fill();
  ctx.fillStyle = 'rgba(20,10,12,.7)';
  ctx.beginPath(); ctx.arc(-2.1, -19.6, .7, 0, TAU); ctx.fill();
  ctx.beginPath(); ctx.arc(0.1, -19.6, .7, 0, TAU); ctx.fill();

  /* 두건/모자 */
  ctx.fillStyle = '#2A0E12';
  rrect(ctx, -8, -43, 16, 8, 4); ctx.fill();
  ctx.fillStyle = '#C2333C';
  rrect(ctx, -8, -44, 16, 3.4, 2); ctx.fill();

  /* 복면 머리 */
  ctx.fillStyle = n.flash > .4 ? '#FFD9C8' : '#8C5B44';
  ctx.beginPath(); ctx.arc(0, -35, 7.6, 0, TAU); ctx.fill();
  ctx.fillStyle = '#241014';
  ctx.beginPath(); ctx.arc(0, -33.6, 7.4, .1, Math.PI - .1); ctx.fill();
  ctx.fillStyle = '#FF5A4A';
  ctx.fillRect(-4.6, -37.4, 3.2, 1.8);
  ctx.fillRect(1.4, -37.4, 3.2, 1.8);

  /* 팔 + 총 */
  const fa = n.ang;
  ctx.save();
  ctx.translate(Math.cos(fa) * 6, -17 + Math.sin(fa) * 4);
  ctx.rotate(fa);
  ctx.fillStyle = '#5C1218';
  rrect(ctx, -2, -2.6, 12, 5.2, 2.4); ctx.fill();
  ctx.fillStyle = '#14141A';
  rrect(ctx, 7, -1.9, 11, 3.8, 1.4); ctx.fill();
  ctx.fillStyle = '#2B2B33';
  rrect(ctx, 8.5, 1.2, 4, 4.4, 1.2); ctx.fill();
  if (n.muzzleT > 0) {
    ctx.fillStyle = 'rgba(255,225,150,.95)';
    ctx.beginPath(); ctx.arc(20, 0, 5.5, 0, TAU); ctx.fill();
    ctx.fillStyle = 'rgba(255,150,80,.7)';
    ctx.beginPath(); ctx.arc(24, 0, 8, 0, TAU); ctx.fill();
  }
  ctx.restore();

  /* 반대팔 */
  ctx.fillStyle = '#5C1218';
  rrect(ctx, -12, -25 + sw * .5, 4.6, 12, 2); ctx.fill();
  ctx.fillStyle = '#8C5B44';
  ctx.beginPath(); ctx.arc(-9.7, -13 + sw * .5, 2, 0, TAU); ctx.fill();

  ctx.restore();
  ctx.globalAlpha = 1;
  if (dead) return;

  /* HP 바 + 이름 (가장 가까운 조직원/행동대장만 이름 표시) */
  const bw = n.tier ? 52 : 40;
  const hy = n.y - 62;
  const showName = n.tier ? true : (n === focusRival);
  ctx.save();
  ctx.fillStyle = 'rgba(8,4,6,.78)';
  rrect(ctx, n.x - bw / 2 - 1, hy - 1, bw + 2, 7, 3.5); ctx.fill();
  const k = clamp(n.hp / n.hpMax, 0, 1);
  const hg = ctx.createLinearGradient(n.x - bw / 2, 0, n.x + bw / 2, 0);
  hg.addColorStop(0, '#C0392B'); hg.addColorStop(1, '#FF6B5A');
  ctx.fillStyle = hg;
  rrect(ctx, n.x - bw / 2, hy, bw * k, 5, 2.5); ctx.fill();
  if (showName) {
    ctx.font = '800 ' + (n.tier ? 10 : 9) + 'px Pretendard, sans-serif';
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    ctx.fillStyle = 'rgba(8,4,6,.62)';
    const tw = ctx.measureText(n.name).width + 8;
    rrect(ctx, n.x - tw / 2, hy - 15, tw, 12, 4); ctx.fill();
    ctx.fillStyle = n.tier ? '#FFC9A8' : '#E9C9C0';
    ctx.shadowColor = 'rgba(0,0,0,.9)'; ctx.shadowBlur = 4;
    ctx.fillText(n.name, n.x, hy - 9);
    ctx.shadowBlur = 0;
  }
  if (n.alert > .5) {
    ctx.fillStyle = '#FF6B5A';
    ctx.font = '900 13px Pretendard, sans-serif';
    ctx.textAlign = 'center';
    ctx.fillText('!', n.x + bw / 2 + 7, hy + 2 + Math.sin(t * 9) * 1.6);
  }
  ctx.restore();
}

/* 총을 든 보스 */
function drawGunOnBoss(t) {
  if (P.downT > 0) return;
  const g = gunDef();
  const a = P.aimA;
  ctx.save();
  /* 총을 오른손 쪽으로 살짝 비켜 잡은 것처럼 */
  ctx.translate(
    P.x + Math.cos(a) * 5 + Math.cos(a + Math.PI / 2) * 9,
    P.y - 19 + Math.sin(a) * 4 + Math.sin(a + Math.PI / 2) * 9
  );
  ctx.rotate(a);
  /* 팔 */
  ctx.fillStyle = '#221c2e';
  rrect(ctx, -4, -2.4, 11, 4.8, 2.2); ctx.fill();
  /* 총몸 */
  const len = g.id === 'shotgun' ? 21 : g.id === 'smg' ? 16 : g.id === 'golden' ? 19 : 14;
  ctx.fillStyle = g.id === 'golden' ? '#D9AE4E' : '#1C1B23';
  rrect(ctx, 5, -2.4, len, 4.8, 1.5); ctx.fill();
  ctx.strokeStyle = g.id === 'golden' ? 'rgba(255,236,170,.85)' : 'rgba(200,200,220,.34)';
  ctx.lineWidth = .9; ctx.stroke();
  if (g.id === 'smg') {
    ctx.fillStyle = '#2A2833';
    rrect(ctx, 10, 1.6, 3.6, 6, 1.2); ctx.fill();
  } else if (g.id === 'revolver') {
    ctx.fillStyle = '#3A2E24';
    rrect(ctx, 7, 1.6, 3, 4.4, 1); ctx.fill();
  } else if (g.id !== 'shotgun') {
    ctx.fillStyle = '#2A2833';
    rrect(ctx, 8, 1.4, 2.6, 5, 1); ctx.fill();
  }
  /* 총구 화염 */
  if (P.muzzleT > 0) {
    const k = clamp(P.muzzleT / .08, 0, 1);
    const tip = 5 + len;
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    const fg = ctx.createRadialGradient(tip, 0, 1, tip, 0, 18 * k + 6);
    fg.addColorStop(0, 'rgba(255,255,230,' + (.95 * k).toFixed(2) + ')');
    fg.addColorStop(.4, 'rgba(255,190,90,' + (.7 * k).toFixed(2) + ')');
    fg.addColorStop(1, 'rgba(255,120,40,0)');
    ctx.fillStyle = fg;
    ctx.beginPath(); ctx.arc(tip, 0, 18 * k + 6, 0, TAU); ctx.fill();
    ctx.fillStyle = 'rgba(255,246,214,' + k.toFixed(2) + ')';
    ctx.beginPath();
    ctx.moveTo(tip + 12 * k, 0); ctx.lineTo(tip - 1, -4.4 * k); ctx.lineTo(tip + 4 * k, 0); ctx.lineTo(tip - 1, 4.4 * k);
    ctx.closePath(); ctx.fill();
    ctx.restore();
  }
  ctx.restore();
}

/* ==========================================================================
   11. 업데이트
   ========================================================================== */
let lastRank = rankIndex();
let hudT = 0;
let rankPending = false;

function update(dt, t) {
  const now = Date.now();

  /* 경제 */
  const inc = cpsNow() * dt;
  if (inc > 0) { S.cash += inc; S.runEarned += inc; S.lifetime += inc; }
  for (let i = 0; i < BUILDINGS.length; i++) {
    if (S.biz[i] > 0) {
      const cap = bizCps(i) * VAULT_CAP;
      if (S.vault[i] < cap) S.vault[i] = Math.min(cap, S.vault[i] + bizCps(i) * VAULT_RATE * dt);
    }
  }

  /* 피버 */
  if (S.feverUntil && S.feverUntil <= now) {
    S.feverUntil = 0;
    document.body.classList.remove('fever');
  }
  if (!feverOn()) S.fever = Math.max(0, S.fever - dt * 1.15);

  /* 열기 */
  if (heatHoldT > 0) heatHoldT -= dt;
  else if (S.heat > 0) S.heat = Math.max(0, S.heat - dt * 1.25 * crewHeatMult());

  /* 파티클/플로터/잔상 */
  for (let i = parts.length - 1; i >= 0; i--) {
    const p = parts[i];
    p.t += dt;
    if (p.t < 0) continue;
    if (p.kind === 'spark') {
      p.x += p.vx * dt; p.y += p.vy * dt;
      p.vx *= 0.92; p.vy *= 0.92;
    }
    if (p.t >= p.dur) parts.splice(i, 1);
  }
  for (let i = floats.length - 1; i >= 0; i--) {
    const f = floats[i];
    f.t += dt;
    if (f.t >= f.dur) floats.splice(i, 1);
  }
  for (let i = trails.length - 1; i >= 0; i--) {
    trails[i].t += dt;
    if (trails[i].t >= trails[i].dur) trails.splice(i, 1);
  }

  if (cam.shake > 0) cam.shake = Math.max(0, cam.shake - dt * 2.4);
  if (flash > 0) flash = Math.max(0, flash - dt * 2.2);

  /* 친구 캐릭터 보간(멈춰 있어도 항상) */
  mpUpdateNet(dt);

  if (pauseUI) {
    computeCamera(false);
    hudT += dt;
    if (hudT > 0.1) { hudT = 0; updateHUD(); }
    return;
  }

  /* 플레이어 */
  const iv = P.downT > 0 ? { x: 0, y: 0, l: 0 } : inputVec();
  P.moving = iv.l > 0.1;
  if (P.moving) {
    const l = Math.hypot(iv.x, iv.y) || 1;
    P.dirX = iv.x / l; P.dirY = iv.y / l;
    P.walk += dt * (P.dashT > 0 ? 20 : 11);
  } else {
    P.walk += dt * 2;
  }
  const spd = (P.dashT > 0 ? DASH_SPEED : WALK_SPEED) * (feverOn() ? 1.1 : 1);
  if (P.moving) movePlayer(iv.x * spd * dt, iv.y * spd * dt);

  if (P.dashT > 0) P.dashT -= dt;
  if (P.dashCd > 0) P.dashCd -= dt;
  if (P.dashT > 0 && Math.random() < .7) {
    trails.push({ x: P.x, y: P.y, dirX: P.dirX, dirY: P.dirY, t: .1, dur: .28, walk: P.walk });
  }

  /* 전투 (총격·라이벌·드롭) */
  updateCombat(dt, t);

  /* 발자국 */
  P.footT -= dt;
  if (P.moving && P.footT <= 0) {
    P.footT = 0.19;
    floats.push({ x: P.x, y: P.y + 4, text: '', color: '', size: 0, t: 0, dur: 3.4, foot: true, ang: Math.atan2(P.dirY, P.dirX) });
  }

  /* 건물 수금 */
  for (let i = 0; i < BUILDINGS.length; i++) {
    if (S.biz[i] <= 0) continue;
    const b = BUILDINGS[i];
    if (dist2(P.x, P.y, b.dx, b.dy) < 74 * 74) {
      if (S.vault[i] >= Math.max(1, bizCps(i) * 2.2)) collectVault(i);
    }
  }

  /* 선착순 현금 / VIP 경쟁(룸) */
  for (let i = racePickups.length - 1; i >= 0; i--) {
    const rp = racePickups[i];
    rp.t += dt;
    if (rp.taken) {
      if (Date.now() - rp.takenAt > 1200) racePickups.splice(i, 1);
      continue;
    }
    if (rp.t > rp.life) { racePickups.splice(i, 1); continue; }
    if (dist2(P.x, P.y, rp.x, rp.y) < 36 * 36) mpCollectRace(rp);
  }

  /* 친구와 가까우면 하이파이브 / 시비 */
  if (MP.role && remotePlayers.size) mpProximity();

  /* 현금 줍기 */
  spawnT -= dt;
  if (spawnT <= 0) {
    spawnT = rand(1.5, 2.6);
    spawnPickup();
  }
  for (let i = pickups.length - 1; i >= 0; i--) {
    const p = pickups[i];
    p.t += dt;
    if (p.t > p.life) { pickups.splice(i, 1); continue; }
    const d2 = dist2(P.x, P.y, p.x, p.y);
    if (d2 < 34 * 34) {
      const gain = p.val * collectBonus() * (feverOn() ? 2 : 1);
      addCash(gain);
      addHeat(0.7);
      addFever(p.chip ? 7 : 3);
      addFloat(p.x, p.y - 18, '+' + fmt(gain), p.chip ? '#FFE6A8' : '#F3E4C0', p.chip ? 15 : 13);
      spawnSpark(p.x, p.y, p.chip ? '#ffd166' : '#e6cc8c', p.chip ? 10 : 6);
      pickups.splice(i, 1);
      if (navigator.vibrate) { try { navigator.vibrate(8); } catch (e) {} }
    }
  }

  /* VIP */
  vipT -= dt;
  if (vipT <= 0 && S.lifetime > 800) {
    vipT = rand(20, 34);
    if (vips.length < 3) spawnVip();
  }
  for (let i = vips.length - 1; i >= 0; i--) {
    const v = vips[i];
    v.t += dt;
    if (v.t > v.life) { vips.splice(i, 1); continue; }
    if (dist2(P.x, P.y, v.x, v.y) < 56 * 56) {
      const gain = Math.max(800, cpsIdle() * 28) * (1 + S.tapLv * 0.05) * (feverOn() ? 2 : 1);
      addCash(gain);
      addHeat(11);
      addFever(26);
      addFloat(v.x, v.y - 40, 'VIP +' + fmt(gain), '#FFE9B0', 18);
      spawnMoneyBurst(v.x, v.y - 10, 12);
      spawnSpark(v.x, v.y, '#ffd166', 16);
      cam.shake = Math.max(cam.shake, .5);
      toast('VIP 거래 성사', '+' + fmt(gain) + ' · 수배 +1', 'gold', 2200);
      vips.splice(i, 1);
      continue;
    }
  }

  /* 경찰 */
  syncCops();
  const chase = wantedLevel() > 0;
  for (let i = 0; i < cops.length; i++) {
    const c = cops[i];
    if (c.stun > 0) { c.stun -= dt; continue; }
    const d = Math.hypot(P.x - c.x, P.y - c.y);
    if (chase && d < 920) { c.state = 'chase'; c.alert = Math.min(1, c.alert + dt * 2); }
    else if (d > 1000) { c.state = 'patrol'; c.alert = Math.max(0, c.alert - dt); }

    if (c.state === 'chase') {
      const ang = Math.atan2(P.y - c.y, P.x - c.x);
      c.ang = ang;
      const sp = 168;
      c.x = clamp(c.x + Math.cos(ang) * sp * dt, 20, WORLD.w - 20);
      c.y = clamp(c.y + Math.sin(ang) * sp * dt, 20, WORLD.h - 20);
      if (d < 30 && P.dashT <= 0) policeCatch(c);
    } else {
      const tgt = c.path[c.i] || c.path[0];
      const ang = Math.atan2(tgt[1] - c.y, tgt[0] - c.x);
      let da = ang - c.ang;
      while (da > Math.PI) da -= TAU;
      while (da < -Math.PI) da += TAU;
      c.ang += da * Math.min(1, dt * 4);
      c.x += Math.cos(c.ang) * c.speed * dt;
      c.y += Math.sin(c.ang) * c.speed * dt;
      if (Math.hypot(tgt[0] - c.x, tgt[1] - c.y) < 8) {
        c.i += c.dir;
        if (c.i >= c.path.length) { c.dir = -1; c.i = c.path.length - 2; }
        if (c.i < 0) { c.dir = 1; c.i = 1; }
      }
    }
  }

  /* 등급 (전투 중에는 안내를 미룸) */
  const ri = rankIndex();
  if (ri > lastRank) {
    lastRank = ri;
    rankPending = true;
  }
  if (rankPending && !modalOpen && !pauseUI && !firing && P.downT <= 0 && !nearestRival(P.x, P.y, 520)) {
    rankPending = false;
    showRankUp();
  }

  /* 카메라 */
  computeCamera(false);

  /* UI */
  hudT += dt;
  if (hudT > 0.1) { hudT = 0; updateHUD(); updateInteract(); }
  if (Math.random() < dt * 1.2) updateDistrict();
}

function policeCatch(c) {
  const fine = Math.min(Math.floor(S.cash * 0.05), Math.max(200, Math.floor(cpsIdle() * 45)));
  if (fine > 0) payCash(fine);
  S.heat = Math.max(0, S.heat - 55);
  c.stun = 3.2;
  cam.shake = 1;
  flash = 1;
  const ang = Math.atan2(P.y - c.y, P.x - c.x);
  movePlayer(Math.cos(ang) * 26, Math.sin(ang) * 26);
  addFloat(P.x, P.y - 44, fine > 0 ? '-' + fmt(fine) : '검거', '#FF9C86', 17);
  toast('단속에 걸렸습니다', fine > 0 ? '벌금 ' + fmt(fine) + ' · 수배 -2' : '수배 단계가 내려갔습니다', 'bad', 2600);
  addFever(-10);
  if (navigator.vibrate) { try { navigator.vibrate([30, 40, 60]); } catch (e) {} }
}

/* ==========================================================================
   12. 렌더
   ========================================================================== */
function inViewPad(x, y, pad) {
  const vx = cam.x, vy = cam.y;
  return x > vx - pad && x < vx + vw / zoom + pad && y > vy - pad && y < vy + vh / zoom + pad;
}

function drawWaterFX(t) {
  const vx = cam.x, vy = cam.y, w = vw / zoom, h = vh / zoom;
  if (vy + h < WATER.y - 10) return;
  ctx.save();
  ctx.globalAlpha = .22;
  ctx.strokeStyle = '#8fd8ff';
  ctx.lineWidth = 1.4;
  for (let i = 0; i < 34; i++) {
    const baseY = WATER.y + 12 + (i * 11) % (WORLD.h - WATER.y - 20);
    const x = (i * 173 + Math.sin(t * .3 + i) * 24) % WORLD.w;
    if (x < vx - 80 || x > vx + w + 80) continue;
    const yy = baseY + Math.sin(t * 1.4 + i) * 3;
    ctx.beginPath();
    ctx.moveTo(x, yy);
    ctx.quadraticCurveTo(x + 26, yy + Math.sin(t + i) * 4, x + 58, yy);
    ctx.stroke();
  }
  ctx.restore();
}

function drawZone(i, t) {
  const b = BUILDINGS[i];
  const owned = S.biz[i] > 0;
  const pd = Math.hypot(P.x - b.dx, P.y - b.dy);
  if (pd > 460) return;
  const near = pd < 74;
  const pulse = 1 + Math.sin(t * 2.2 + i) * .05;
  const rx = 58 * pulse;

  ctx.save();
  if (owned) {
    const g = ctx.createRadialGradient(b.dx, b.dy, 2, b.dx, b.dy, rx);
    g.addColorStop(0, 'rgba(232,200,126,' + (near ? .22 : .10) + ')');
    g.addColorStop(.7, 'rgba(232,200,126,.04)');
    g.addColorStop(1, 'rgba(232,200,126,0)');
    ctx.fillStyle = g;
    ctx.beginPath(); ctx.ellipse(b.dx, b.dy, rx, rx * .52, 0, 0, TAU); ctx.fill();

    ctx.strokeStyle = 'rgba(232,200,126,' + (near ? .75 : .35) + ')';
    ctx.lineWidth = near ? 2.5 : 1.6;
    ctx.beginPath(); ctx.ellipse(b.dx, b.dy, rx, rx * .52, 0, 0, TAU); ctx.stroke();

    ctx.strokeStyle = 'rgba(232,200,126,.13)';
    ctx.lineWidth = 7;
    ctx.beginPath(); ctx.ellipse(b.dx, b.dy, rx - 5, (rx - 5) * .52, 0, 0, TAU); ctx.stroke();

    // 안쪽 화살표
    ctx.strokeStyle = 'rgba(232,200,126,' + (near ? .5 : .2) + ')';
    ctx.lineWidth = 2;
    for (let k = 0; k < 3; k++) {
      const a = t * 1.2 + k * TAU / 3;
      const ax = b.dx + Math.cos(a) * (rx * .62);
      const ay = b.dy + Math.sin(a) * (rx * .32);
      ctx.beginPath();
      ctx.moveTo(ax - 4, ay - 4); ctx.lineTo(ax + 4, ay); ctx.lineTo(ax - 4, ay + 4);
      ctx.stroke();
    }
  } else {
    ctx.strokeStyle = 'rgba(255,255,255,' + (near ? .3 : .12) + ')';
    ctx.lineWidth = 1.5;
    ctx.setLineDash([7, 9]);
    ctx.beginPath(); ctx.ellipse(b.dx, b.dy, rx, rx * .52, 0, 0, TAU); ctx.stroke();
    ctx.setLineDash([]);
  }
  ctx.restore();
}

function drawBuilding(i, t) {
  const b = BUILDINGS[i];
  if (!inViewPad(b.x + b.w / 2, b.y + b.h / 2, 320)) return;
  const owned = S.biz[i] > 0;
  const ri = rankIndex();

  /* 그림자 */
  ctx.fillStyle = 'rgba(0,0,0,.55)';
  rrect(ctx, b.x + 10, b.y + 16, b.w, b.h, 7);
  ctx.fill();

  /* 외벽 */
  const grd = ctx.createLinearGradient(0, b.y, 0, b.y + b.h);
  grd.addColorStop(0, '#241d2c');
  grd.addColorStop(.5, b.wall);
  grd.addColorStop(1, '#0d0b12');
  ctx.fillStyle = grd;
  rrect(ctx, b.x, b.y, b.w, b.h, 6);
  ctx.fill();
  ctx.strokeStyle = 'rgba(255,255,255,.07)';
  ctx.lineWidth = 1;
  ctx.stroke();

  /* 옥상 라인 */
  ctx.fillStyle = 'rgba(255,255,255,.05)';
  ctx.fillRect(b.x + 8, b.y + 8, b.w - 16, 9);
  ctx.fillStyle = 'rgba(0,0,0,.35)';
  ctx.fillRect(b.x + 8, b.y + 17, b.w - 16, 3);

  /* 창문 */
  const cols = Math.max(3, Math.round(b.w / 62));
  const rows = 2;
  const padX = 22, padY = 34;
  const cw = (b.w - padX * 2) / cols;
  const ch = (b.h - padY - 84) / rows;
  for (let r = 0; r < rows; r++) {
    for (let c = 0; c < cols; c++) {
      const wx = b.x + padX + c * cw + cw * .22;
      const wy = b.y + padY + r * ch + 5;
      const ww = cw * .56, wh = Math.max(9, ch * .46);
      const seed = i * 37 + r * 7 + c * 13;
      const lit = hash(seed) > .42;
      const warm = hash(seed * 3.3) > .5;
      if (lit) {
        const a = owned ? (warm ? .44 : .40) : .16;
        ctx.fillStyle = warm ? 'rgba(255,206,140,' + (a * .35).toFixed(2) + ')' : hexA(b.neon, a * .34);
        ctx.fillRect(wx - 2, wy - 2, ww + 4, wh + 4);
        ctx.fillStyle = warm ? 'rgba(255,214,152,' + a + ')' : hexA(b.neon, a);
      } else {
        ctx.fillStyle = owned ? 'rgba(10,9,15,.88)' : 'rgba(34,48,66,.42)';
      }
      ctx.fillRect(wx, wy, ww, wh);
      ctx.strokeStyle = 'rgba(0,0,0,.4)';
      ctx.lineWidth = 1;
      ctx.strokeRect(wx + .5, wy + .5, ww - 1, wh - 1);
      if (!lit) {
        ctx.fillStyle = 'rgba(160,200,235,.07)';
        ctx.fillRect(wx + 1, wy + 1, ww * .3, wh - 2);
      }
      ctx.fillStyle = 'rgba(0,0,0,.35)';
      ctx.fillRect(wx + ww / 2 - .5, wy, 1, wh);
    }
  }

  /* 상단 네온 라인 */
  ctx.save();
  ctx.globalAlpha = owned ? .55 : .22;
  ctx.strokeStyle = b.neon;
  ctx.lineWidth = 1.6;
  ctx.shadowColor = b.neon;
  ctx.shadowBlur = owned ? 12 : 0;
  ctx.beginPath();
  ctx.moveTo(b.x + 8, b.y + 1);
  ctx.lineTo(b.x + b.w - 8, b.y + 1);
  ctx.stroke();
  ctx.restore();

  /* 옥상 설비 */
  ctx.fillStyle = 'rgba(8,7,11,.55)';
  ctx.fillRect(b.x + 20, b.y + 3, 26, 11);
  ctx.fillRect(b.x + 56, b.y + 5, 16, 9);
  ctx.fillStyle = 'rgba(255,255,255,.07)';
  ctx.fillRect(b.x + 20, b.y + 3, 26, 2);

  /* 간판 */
  const sx = b.x + 16, sw = b.w - 32;
  const sy = b.y + b.h - 78, sh = 34;
  const flick = (hash(Math.floor(t * 6) + i * 11) > .045 ? 1 : .35) * (0.86 + 0.14 * Math.sin(t * 3 + i));
  ctx.save();
  ctx.globalAlpha = owned ? flick : .35;
  ctx.fillStyle = 'rgba(5,4,8,.92)';
  rrect(ctx, sx, sy, sw, sh, 5);
  ctx.fill();
  ctx.strokeStyle = hexA(b.neon, .8);
  ctx.lineWidth = 1.4;
  ctx.stroke();
  ctx.shadowColor = b.neon;
  ctx.shadowBlur = owned ? 16 : 6;
  ctx.fillStyle = b.neon;
  ctx.font = '700 ' + Math.round(sh * .52) + 'px "Noto Serif KR", Pretendard, serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(b.sign, sx + sw / 2, sy + sh / 2 + 1);
  ctx.restore();

  /* 어닝 */
  ctx.fillStyle = owned ? hexA(b.neon, .3) : 'rgba(255,255,255,.07)';
  ctx.fillRect(b.dx - 36, b.y + b.h - 46, 72, 6);
  ctx.fillStyle = 'rgba(0,0,0,.35)';
  ctx.fillRect(b.dx - 36, b.y + b.h - 40, 72, 2);

  /* 문 */
  const dw = 42, dh = 30;
  const dx = b.dx - dw / 2, dy = b.y + b.h - dh;
  ctx.fillStyle = owned ? '#2a1f14' : '#121016';
  ctx.fillRect(dx, dy, dw, dh);
  if (owned) {
    const dg = ctx.createLinearGradient(0, dy, 0, dy + dh + 26);
    dg.addColorStop(0, 'rgba(255,206,140,.42)');
    dg.addColorStop(1, 'rgba(255,206,140,0)');
    ctx.fillStyle = dg;
    ctx.fillRect(dx - 10, dy, dw + 20, dh + 26);
  } else {
    ctx.strokeStyle = 'rgba(210,190,150,.35)';
    ctx.lineWidth = 2.5;
    ctx.beginPath(); ctx.moveTo(dx + 3, dy + 4); ctx.lineTo(dx + dw - 3, dy + dh - 4); ctx.stroke();
    ctx.beginPath(); ctx.moveTo(dx + dw - 3, dy + 4); ctx.lineTo(dx + 3, dy + dh - 4); ctx.stroke();
  }

  /* 문 앞 계단 */
  ctx.fillStyle = 'rgba(255,255,255,.06)';
  ctx.fillRect(b.dx - 26, b.y + b.h + 2, 52, 3);
  ctx.fillStyle = 'rgba(0,0,0,.35)';
  ctx.fillRect(b.dx - 26, b.y + b.h + 5, 52, 2);

  /* 번호 배지 */
  ctx.save();
  ctx.fillStyle = 'rgba(8,7,11,.8)';
  rrect(ctx, b.x + 10, b.y + 10, 34, 20, 4);
  ctx.fill();
  ctx.strokeStyle = hexA(b.neon, .55);
  ctx.lineWidth = 1;
  ctx.stroke();
  ctx.fillStyle = hexA(b.neon, .95);
  ctx.font = '800 11px Pretendard, sans-serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(String(i + 1).padStart(2, '0'), b.x + 27, b.y + 20.5);
  ctx.restore();

  /* 등급 오라 링 (건물) */
  if (owned && ri >= 3) {
    ctx.save();
    ctx.strokeStyle = 'rgba(232,200,126,.18)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.ellipse(b.dx, b.dy, 66 + Math.sin(t * 2) * 3, 34 + Math.sin(t * 2) * 2, 0, 0, TAU);
    ctx.stroke();
    ctx.restore();
  }

  /* 수금 / 인수 라벨 */
  const pd = Math.hypot(P.x - b.dx, P.y - b.dy);
  if (owned) {
    const v = S.vault[i];
    if (v > 1 && pd < 520 && pd > 200) {
      const txt = '수금 ' + fmt(v);
      drawWorldPill(b.dx, b.dy + 130, txt, '#F8E9C4', 'rgba(20,15,8,.88)', 'rgba(232,200,126,.4)');
    }
  } else if (pd < 560 && pd > 200) {
    const can = S.cash >= b.cost;
    drawWorldPill(b.dx, b.dy + 130, (can ? '인수 ' : '필요 ') + fmt(b.cost), can ? '#FFE9B0' : '#A3987F', 'rgba(12,10,8,.88)', can ? 'rgba(232,200,126,.5)' : 'rgba(255,255,255,.12)');
  }
}

function drawWorldPill(x, y, text, color, bg, border) {
  ctx.save();
  ctx.font = '800 17px Pretendard, "Apple SD Gothic Neo", sans-serif';
  const w = ctx.measureText(text).width + 24;
  const h = 27;
  ctx.fillStyle = bg;
  rrect(ctx, x - w / 2, y - h / 2, w, h, 13);
  ctx.fill();
  ctx.strokeStyle = border || 'rgba(255,255,255,.12)';
  ctx.lineWidth = 1;
  ctx.stroke();
  ctx.fillStyle = color;
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(text, x, y + 1);
  ctx.restore();
}

function drawPickup(p, t) {
  if (!inViewPad(p.x, p.y, 40)) return;
  const bob = Math.sin(t * 2.5 + p.ph) * 3;
  const fade = p.t > p.life - 6 ? (Math.sin(t * 18 + p.ph) > 0 ? .3 : 1) : 1;
  ctx.save();
  ctx.globalAlpha = fade;
  const g = p.chip ? spr.glowGold : spr.glowGold;
  ctx.drawImage(g, p.x - 30, p.y - 32 + bob, 60, 60);
  ctx.translate(p.x, p.y + bob);
  ctx.rotate(Math.sin(t * 1.4 + p.ph) * .12);
  ctx.drawImage(p.chip ? spr.chip : spr.cash, -18, -18, 36, 36);
  ctx.restore();
}

function drawVip(v, t) {
  if (!inViewPad(v.x, v.y, 60)) return;
  const bob = Math.sin(t * 3 + v.ph) * 2.5;
  const x = v.x, y = v.y + bob;
  ctx.save();
  const pulse = .7 + Math.sin(t * 4 + v.ph) * .3;
  const beam = ctx.createLinearGradient(0, y - 160, 0, y);
  beam.addColorStop(0, 'rgba(255,209,102,0)');
  beam.addColorStop(.55, 'rgba(255,209,102,.07)');
  beam.addColorStop(1, 'rgba(255,209,102,.2)');
  ctx.fillStyle = beam;
  ctx.fillRect(x - 13, y - 160, 26, 160);
  ctx.globalAlpha = .35 + pulse * .3;
  ctx.drawImage(spr.glowGold, x - 44, y - 48, 88, 88);
  ctx.globalAlpha = 1;

  // 그림자
  ctx.fillStyle = 'rgba(0,0,0,.45)';
  ctx.beginPath(); ctx.ellipse(x, y + 12, 12, 5, 0, 0, TAU); ctx.fill();
  // 정장
  ctx.fillStyle = '#EFE6D2';
  rrect(ctx, x - 7, y - 8, 14, 20, 5); ctx.fill();
  ctx.fillStyle = '#C9A25C';
  rrect(ctx, x - 2, y - 7, 4, 12, 1.5); ctx.fill();
  // 머리
  ctx.fillStyle = '#E4C6A6';
  ctx.beginPath(); ctx.arc(x, y - 13, 6.5, 0, TAU); ctx.fill();
  ctx.fillStyle = '#2a2029';
  ctx.beginPath(); ctx.arc(x - 1, y - 15, 6, Math.PI, TAU); ctx.fill();
  // 왕관 표시
  ctx.fillStyle = '#FFD166';
  ctx.beginPath();
  ctx.moveTo(x - 7, y - 26); ctx.lineTo(x - 3, y - 32); ctx.lineTo(x, y - 26); ctx.lineTo(x + 3, y - 32); ctx.lineTo(x + 7, y - 26);
  ctx.closePath(); ctx.fill();
  // 라벨
  ctx.fillStyle = 'rgba(12,9,6,.85)';
  ctx.font = '800 10px Pretendard, sans-serif';
  ctx.textAlign = 'center';
  ctx.fillText('VIP', x, y + 30);
  ctx.restore();
}

function drawCop(c, t) {
  if (!inViewPad(c.x, c.y, 240)) return;
  const chasing = c.state === 'chase';

  /* 시야 범위 */
  ctx.save();
  ctx.translate(c.x, c.y);
  ctx.rotate(c.ang);
  const coneG = ctx.createRadialGradient(10, 0, 6, 10, 0, 250);
  if (chasing) {
    coneG.addColorStop(0, 'rgba(255,70,80,.24)');
    coneG.addColorStop(.55, 'rgba(255,60,70,.10)');
    coneG.addColorStop(1, 'rgba(255,50,60,0)');
  } else {
    coneG.addColorStop(0, 'rgba(160,200,255,.14)');
    coneG.addColorStop(.55, 'rgba(140,190,255,.05)');
    coneG.addColorStop(1, 'rgba(120,180,255,0)');
  }
  ctx.fillStyle = coneG;
  ctx.beginPath();
  ctx.moveTo(8, 0);
  ctx.arc(8, 0, 250, -0.44, 0.44);
  ctx.closePath();
  ctx.fill();
  ctx.restore();

  /* 차체 */
  ctx.save();
  ctx.translate(c.x, c.y);
  ctx.fillStyle = 'rgba(0,0,0,.5)';
  rrect(ctx, -31, -15, 62, 32, 8); ctx.fill();
  ctx.rotate(c.ang);
  const bg = ctx.createLinearGradient(-30, 0, 30, 0);
  bg.addColorStop(0, '#101726');
  bg.addColorStop(.5, '#1b2940');
  bg.addColorStop(1, '#0d1420');
  ctx.fillStyle = bg;
  rrect(ctx, -31, -15, 62, 30, 8); ctx.fill();
  ctx.strokeStyle = 'rgba(120,170,230,.3)';
  ctx.lineWidth = 1.2;
  ctx.stroke();
  // 유리
  ctx.fillStyle = 'rgba(120,180,255,.22)';
  rrect(ctx, -2, -11, 15, 22, 3); ctx.fill();
  ctx.fillStyle = 'rgba(120,180,255,.12)';
  rrect(ctx, -22, -10, 12, 20, 3); ctx.fill();
  // 경광등
  const on = Math.sin(t * 16 + c.ph) > 0;
  ctx.fillStyle = on ? '#ff2f45' : '#3a1018';
  rrect(ctx, -10, -9, 8, 7, 2); ctx.fill();
  ctx.fillStyle = on ? '#1e3a6b' : '#2f7bff';
  rrect(ctx, -10, 2, 8, 7, 2); ctx.fill();
  if (on) {
    ctx.fillStyle = 'rgba(255,60,80,.18)';
    ctx.beginPath(); ctx.arc(-6, -6, 14, 0, TAU); ctx.fill();
  }
  // 헤드라이트
  ctx.fillStyle = 'rgba(255,240,200,.5)';
  rrect(ctx, 26, -11, 5, 6, 2); ctx.fill();
  rrect(ctx, 26, 5, 5, 6, 2); ctx.fill();
  ctx.restore();
}

function drawPlayer(t) {
  drawBoss(t, P, rankIndex(), { local: true, name: MP.role ? bossName() : '' });
  drawGunOnBoss(t);
}

function drawBoss(t, a, ri, opt) {
  const px = a.x, py = a.y;
  const fx = a.dirX, fy = a.dirY;
  const faceUp = fy < -0.35;
  let side = fx;
  if (Math.abs(side) < 0.2) side = 0;

  /* 오라 */
  if (ri >= 1 || feverOn()) {
    const rad = 30 + ri * 5 + (feverOn() ? 12 : 0);
    const g = ctx.createRadialGradient(px, py + 2, 3, px, py + 2, rad);
    const a = feverOn() ? .34 : .12 + ri * .035;
    g.addColorStop(0, 'rgba(255,214,140,' + a + ')');
    g.addColorStop(.6, 'rgba(232,200,126,' + (a * .35) + ')');
    g.addColorStop(1, 'rgba(232,200,126,0)');
    ctx.fillStyle = g;
    ctx.beginPath(); ctx.arc(px, py + 2, rad, 0, TAU); ctx.fill();

    ctx.strokeStyle = 'rgba(232,200,126,' + (feverOn() ? .55 : .18 + ri * .05) + ')';
    ctx.lineWidth = 1.4;
    const pr = 21 + Math.sin(t * 2.4) * 2;
    ctx.beginPath(); ctx.ellipse(px, py + 6, pr + ri * 2, (pr + ri * 2) * .42, 0, 0, TAU); ctx.stroke();
  }

  /* 그림자 */
  ctx.fillStyle = 'rgba(0,0,0,.5)';
  ctx.beginPath(); ctx.ellipse(px, py + 4, 14, 6.5, 0, 0, TAU); ctx.fill();

  /* 대시 잔상 (내 캐릭터만) */
  if (opt && opt.local) {
    for (let i = 0; i < trails.length; i++) {
      const tr = trails[i];
      const k = 1 - tr.t / tr.dur;
      ctx.save();
      ctx.globalAlpha = k * .22;
      ctx.fillStyle = '#E8C87E';
      ctx.beginPath(); ctx.ellipse(tr.x, tr.y - 14, 9 * k + 3, 18 * k + 4, 0, 0, TAU); ctx.fill();
      ctx.restore();
    }
  }

  const bob = a.moving ? -Math.abs(Math.sin(a.walk)) * 1.6 : Math.sin(t * 2) * .6;
  const sw = a.moving ? Math.sin(a.walk) * 3.2 : 0;

  ctx.save();
  ctx.translate(px, py + bob);

  /* 코트 (등급 2+) */
  if (ri >= 2) {
    const sway = Math.sin(a.walk * .9) * 2.4;
    ctx.fillStyle = ri >= 4 ? 'rgba(74,26,30,.96)' : 'rgba(48,22,26,.94)';
    ctx.beginPath();
    ctx.moveTo(-10, -28);
    ctx.quadraticCurveTo(-19, -16, -15 + sway, -1);
    ctx.quadraticCurveTo(-7, 3, 0, -2);
    ctx.quadraticCurveTo(7, 3, 15 + sway, -1);
    ctx.quadraticCurveTo(19, -16, 10, -28);
    ctx.closePath();
    ctx.fill();
    ctx.strokeStyle = 'rgba(232,200,126,.22)';
    ctx.lineWidth = 1;
    ctx.stroke();
  }

  /* 다리 */
  const liftL = Math.max(0, sw), liftR = Math.max(0, -sw);
  ctx.fillStyle = '#0b0a10';
  rrect(ctx, -8, -11 - liftL, 7, 12, 3); ctx.fill();
  rrect(ctx, 1, -11 - liftR, 7, 12, 3); ctx.fill();
  ctx.fillStyle = '#1a1522';
  rrect(ctx, -8.5, -2 - liftL, 8, 4, 2); ctx.fill();
  rrect(ctx, 0.5, -2 - liftR, 8, 4, 2); ctx.fill();

  /* 몸통 (정장) */
  const bodyG = ctx.createLinearGradient(-11, 0, 11, 0);
  bodyG.addColorStop(0, '#3a3350');
  bodyG.addColorStop(.45, '#262136');
  bodyG.addColorStop(1, '#15121f');
  ctx.fillStyle = bodyG;
  rrect(ctx, -10.5, -30, 21, 23, 7);
  ctx.fill();
  ctx.strokeStyle = 'rgba(248,220,160,.38)';
  ctx.lineWidth = 1;
  ctx.stroke();

  if (!faceUp) {
    /* 라펠 */
    ctx.strokeStyle = 'rgba(255,255,255,.10)';
    ctx.beginPath(); ctx.moveTo(-6, -29); ctx.lineTo(-1.5, -18); ctx.stroke();
    ctx.beginPath(); ctx.moveTo(6, -29); ctx.lineTo(1.5, -18); ctx.stroke();

    /* 셔츠 · 넥타이 */
    ctx.fillStyle = '#EFE4CE';
    ctx.beginPath();
    ctx.moveTo(-4.5, -30); ctx.lineTo(4.5, -30); ctx.lineTo(2, -19); ctx.lineTo(-2, -19);
    ctx.closePath(); ctx.fill();
    ctx.fillStyle = '#B8362A';
    ctx.beginPath();
    ctx.moveTo(-1.6, -29); ctx.lineTo(1.6, -29); ctx.lineTo(2, -21); ctx.lineTo(0, -18.5); ctx.lineTo(-2, -21);
    ctx.closePath(); ctx.fill();
  } else {
    /* 뒷모습 어깨선 */
    ctx.strokeStyle = 'rgba(255,255,255,.07)';
    ctx.beginPath(); ctx.moveTo(-8, -27); ctx.lineTo(8, -27); ctx.stroke();
  }

  /* 금목걸이 */
  if (ri >= 2) {
    ctx.strokeStyle = 'rgba(232,200,126,.85)';
    ctx.lineWidth = 1.3;
    ctx.beginPath(); ctx.arc(0, -29, 5.2, .35, Math.PI - .35); ctx.stroke();
  }

  /* 팔 */
  ctx.fillStyle = '#1d1929';
  rrect(ctx, -13, -26 + sw * .8, 5, 13, 2.5); ctx.fill();
  rrect(ctx, 8, -26 - sw * .8, 5, 13, 2.5); ctx.fill();
  ctx.fillStyle = '#C79A78';
  ctx.beginPath(); ctx.arc(-10.5, -12.5 + sw * .8, 2.3, 0, TAU); ctx.fill();
  ctx.beginPath(); ctx.arc(10.5, -12.5 - sw * .8, 2.3, 0, TAU); ctx.fill();

  /* 목 */
  ctx.fillStyle = '#A5765A';
  rrect(ctx, -3, -34, 6, 6, 2); ctx.fill();

  /* 머리 */
  const hx = side * 1.2;
  const hy = -40;
  ctx.fillStyle = '#2b2333';
  ctx.beginPath(); ctx.arc(hx, hy, 8.6, 0, TAU); ctx.fill();
  ctx.strokeStyle = 'rgba(248,220,160,.22)';
  ctx.lineWidth = 1;
  ctx.stroke();

  if (!faceUp) {
    ctx.fillStyle = '#C0916D';
    ctx.beginPath(); ctx.ellipse(hx, hy + .6, 7.4, 7.9, 0, 0, TAU); ctx.fill();
    /* 머리카락 */
    ctx.fillStyle = '#221b2a';
    ctx.beginPath(); ctx.arc(hx, hy - .5, 7.7, Math.PI * 1.02, Math.PI * 1.98); ctx.fill();
    /* 선글라스 */
    const gx = hx + side * 1.4;
    ctx.fillStyle = '#06050a';
    rrect(ctx, gx - 6.4, hy - 4.2, 12.8, 4.6, 1.8);
    ctx.fill();
    ctx.fillStyle = 'rgba(232,200,126,.55)';
    ctx.fillRect(gx - 5.2, hy - 3.4, 2.2, 1.2);
    ctx.fillRect(gx + 2.4, hy - 3.4, 1.6, 1.1);
    /* 턱 */
    ctx.fillStyle = 'rgba(90,58,42,.35)';
    ctx.fillRect(gx - 2.2, hy + 3.6, 4.4, 1.1);
  } else {
    /* 뒷모습 */
    ctx.fillStyle = '#1e1826';
    ctx.beginPath(); ctx.ellipse(hx, hy, 8.3, 8.5, 0, 0, TAU); ctx.fill();
    ctx.strokeStyle = 'rgba(160,148,190,.35)';
    ctx.lineWidth = 1.7;
    ctx.beginPath(); ctx.arc(hx - 1, hy - 1, 6.2, Math.PI * 1.06, Math.PI * 1.54); ctx.stroke();
    /* 목덜미 */
    ctx.fillStyle = '#A5765A';
    rrect(ctx, hx - 3.2, hy + 5.2, 6.4, 3.2, 1.4); ctx.fill();
    /* 셔츠 깃 */
    ctx.fillStyle = '#EFE4CE';
    ctx.beginPath();
    ctx.moveTo(hx - 5.6, hy + 6.4); ctx.lineTo(hx, hy + 9.6); ctx.lineTo(hx + 5.6, hy + 6.4);
    ctx.lineTo(hx + 5.6, hy + 8.2); ctx.lineTo(hx, hy + 11.2); ctx.lineTo(hx - 5.6, hy + 8.2);
    ctx.closePath(); ctx.fill();
    /* 코트 깃 */
    ctx.fillStyle = ri >= 2 ? 'rgba(74,26,30,.95)' : 'rgba(38,33,54,.95)';
    ctx.beginPath();
    ctx.moveTo(hx - 8.6, hy + 8.6); ctx.lineTo(hx - 5.2, hy + 6.2); ctx.lineTo(hx - 3.4, hy + 8.4); ctx.closePath(); ctx.fill();
    ctx.beginPath();
    ctx.moveTo(hx + 8.6, hy + 8.6); ctx.lineTo(hx + 5.2, hy + 6.2); ctx.lineTo(hx + 3.4, hy + 8.4); ctx.closePath(); ctx.fill();
  }

  /* 등급 5+ 왕관 글린트 */
  if (ri >= 4) {
    ctx.fillStyle = 'rgba(255,226,150,.92)';
    ctx.beginPath();
    ctx.moveTo(hx - 5, hy - 8.6); ctx.lineTo(hx - 2.4, hy - 13.4); ctx.lineTo(hx, hy - 8.6);
    ctx.lineTo(hx + 2.4, hy - 13.4); ctx.lineTo(hx + 5, hy - 8.6);
    ctx.closePath(); ctx.fill();
  }

  ctx.restore();

  /* 반짝임 */
  if (ri >= 3) {
    for (let k = 0; k < 3; k++) {
      const a = t * 1.6 + k * TAU / 3;
      const sx = px + Math.cos(a) * (20 + ri * 2);
      const sy = py - 18 + Math.sin(a * 1.3) * 12;
      ctx.fillStyle = 'rgba(255,232,170,' + (.32 + .3 * Math.sin(t * 5 + k)) + ')';
      ctx.beginPath(); ctx.arc(sx, sy, 1.6, 0, TAU); ctx.fill();
    }
  }
  if (feverOn()) {
    ctx.save();
    ctx.globalAlpha = .5;
    ctx.strokeStyle = '#FFD98A';
    ctx.lineWidth = 1.2;
    for (let k = 0; k < 4; k++) {
      const a = -t * 3 + k * TAU / 4;
      ctx.beginPath();
      ctx.moveTo(px + Math.cos(a) * 18, py - 12 + Math.sin(a) * 18);
      ctx.lineTo(px + Math.cos(a) * 32, py - 12 + Math.sin(a) * 32);
      ctx.stroke();
    }
    ctx.restore();
  }

  if (opt && opt.name) drawNamePlate(px, py, opt.name, ri);
}

function drawFootprints() {
  for (let i = 0; i < floats.length; i++) {
    const f = floats[i];
    if (!f.foot) continue;
    if (!inViewPad(f.x, f.y, 30)) continue;
    const k = 1 - f.t / f.dur;
    ctx.save();
    ctx.globalAlpha = k * .16;
    ctx.translate(f.x, f.y);
    ctx.rotate(f.ang);
    ctx.fillStyle = '#05050a';
    ctx.beginPath(); ctx.ellipse(0, 0, 3.6, 2, 0, 0, TAU); ctx.fill();
    ctx.restore();
  }
}

function drawParticles(t) {
  for (let i = 0; i < parts.length; i++) {
    const p = parts[i];
    if (p.t < 0) continue;
    const k = clamp(p.t / p.dur, 0, 1);
    if (p.kind === 'spark') {
      const a = 1 - k;
      ctx.globalAlpha = a;
      ctx.fillStyle = p.color || '#FFD166';
      ctx.beginPath(); ctx.arc(p.x, p.y, p.size * (1 - k * .5), 0, TAU); ctx.fill();
      ctx.globalAlpha = 1;
      continue;
    }
    if (p.kind === 'muzzle') {
      const a = 1 - k;
      ctx.save();
      ctx.globalCompositeOperation = 'lighter';
      const r = (p.size || 18) * (0.5 + k * 0.9);
      const g = ctx.createRadialGradient(p.x, p.y, 1, p.x, p.y, r);
      g.addColorStop(0, 'rgba(255,255,235,' + (a * .9).toFixed(2) + ')');
      g.addColorStop(.45, hexA(p.color || '#FFD98A', a * .6));
      g.addColorStop(1, 'rgba(255,140,40,0)');
      ctx.fillStyle = g;
      ctx.beginPath(); ctx.arc(p.x, p.y, r, 0, TAU); ctx.fill();
      ctx.restore();
      continue;
    }
    const e = k * k * (3 - 2 * k);
    const cx = (p.x + P.x) / 2 + (p.y - P.y) * .25;
    const cy = (p.y + P.y) / 2 - 50 - k * 34;
    const x = (1 - k) * (1 - k) * p.x + 2 * (1 - k) * k * cx + k * k * (P.x + rand(-4, 4));
    const y = (1 - k) * (1 - k) * p.y + 2 * (1 - k) * k * cy + k * k * (P.y - 8);
    ctx.save();
    ctx.globalAlpha = 1 - e * .5;
    ctx.translate(x, y);
    ctx.rotate(p.rot + p.spin * k);
    if (p.kind === 'chip') {
      ctx.fillStyle = '#E8C87E';
      ctx.beginPath(); ctx.arc(0, 0, p.size * .6, 0, TAU); ctx.fill();
      ctx.fillStyle = '#8c6722';
      ctx.beginPath(); ctx.arc(0, 0, p.size * .3, 0, TAU); ctx.fill();
    } else {
      ctx.fillStyle = '#F2DFA8';
      rrect(ctx, -p.size, -p.size * .5, p.size * 2, p.size, 1.5);
      ctx.fill();
      ctx.strokeStyle = 'rgba(140,106,46,.9)';
      ctx.lineWidth = .8;
      ctx.stroke();
    }
    ctx.restore();
  }
  ctx.globalAlpha = 1;
}

function drawFloats() {
  ctx.save();
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  for (let i = 0; i < floats.length; i++) {
    const f = floats[i];
    if (f.foot) continue;
    const k = f.t / f.dur;
    ctx.globalAlpha = Math.max(0, 1 - k * k);
    ctx.font = '800 ' + f.size + 'px Pretendard, "Apple SD Gothic Neo", sans-serif';
    ctx.fillStyle = f.color;
    ctx.shadowColor = 'rgba(0,0,0,.8)';
    ctx.shadowBlur = 6;
    ctx.fillText(f.text, f.x, f.y + f.vy * k);
    ctx.shadowBlur = 0;
  }
  ctx.restore();
  ctx.globalAlpha = 1;
}

function drawGuide(t) {
  if (S.biz[0] > 0 || !S.intro) return;
  const b = BUILDINGS[0];
  const dx = b.dx - P.x, dy = b.dy - P.y;
  const d = Math.hypot(dx, dy);
  if (d < 110) return;
  const ang = Math.atan2(dy, dx);
  const ax = P.x + Math.cos(ang) * 50;
  const ay = P.y + Math.sin(ang) * 50;
  const bob = Math.sin(t * 3) * 3;
  ctx.save();
  ctx.translate(ax, ay + bob);
  ctx.rotate(ang);
  ctx.fillStyle = 'rgba(232,200,126,.85)';
  ctx.beginPath();
  ctx.moveTo(12, 0); ctx.lineTo(-7, -7); ctx.lineTo(-3, 0); ctx.lineTo(-7, 7);
  ctx.closePath();
  ctx.fill();
  ctx.restore();
  ctx.save();
  ctx.font = '800 13px Pretendard, sans-serif';
  ctx.textAlign = 'center';
  ctx.fillStyle = 'rgba(246,227,180,.9)';
  ctx.shadowColor = 'rgba(0,0,0,.9)';
  ctx.shadowBlur = 6;
  ctx.fillText('오락실 ' + Math.round(d / 10) + 'm', P.x, P.y + 62);
  ctx.restore();
}

function render(nowMs) {
  const t = nowMs / 1000;
  let sx = 0, sy = 0;
  if (cam.shake > 0) {
    const m = cam.shake * 7;
    sx = rand(-m, m); sy = rand(-m, m);
  }
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  ctx.fillStyle = '#05050a';
  ctx.fillRect(0, 0, vw, vh);

  const z = zoom;
  ctx.setTransform(dpr * z, 0, 0, dpr * z, (-cam.x * z + sx) * dpr, (-cam.y * z + sy) * dpr);

  const vx = cam.x, vy = cam.y;
  const viewW = vw / z + 3, viewH = vh / z + 3;
  const sx0 = clamp(vx, 0, WORLD.w), sy0 = clamp(vy, 0, WORLD.h);
  const sw = clamp(viewW, 0, WORLD.w - sx0), sh = clamp(viewH, 0, WORLD.h - sy0);
  if (bgCanvas && sw > 0 && sh > 0) ctx.drawImage(bgCanvas, sx0, sy0, sw, sh, sx0, sy0, sw, sh);

  drawWaterFX(t);

  /* 보스 주변 은은한 조명 */
  ctx.save();
  ctx.globalCompositeOperation = 'lighter';
  const pl = ctx.createRadialGradient(P.x, P.y, 8, P.x, P.y, 210);
  pl.addColorStop(0, 'rgba(255,214,160,.15)');
  pl.addColorStop(.35, 'rgba(255,190,130,.065)');
  pl.addColorStop(1, 'rgba(255,180,120,0)');
  ctx.fillStyle = pl;
  ctx.beginPath(); ctx.arc(P.x, P.y, 210, 0, TAU); ctx.fill();
  ctx.restore();

  /* 수금 존 */
  for (let i = 0; i < BUILDINGS.length; i++) drawZone(i, t);

  /* 라이벌 위험 구역 */
  for (let i = 0; i < RIVAL_CAMPS.length; i++) drawRivalZone(i, t);

  drawFootprints();

  /* 줍는 돈 */
  for (let i = 0; i < pickups.length; i++) drawPickup(pickups[i], t);

  /* 라이벌 드롭 */
  for (let i = 0; i < drops.length; i++) drawDrop(drops[i], t);

  /* 선착순 현금 / VIP */
  for (let i = 0; i < racePickups.length; i++) drawRacePickup(racePickups[i], t);

  /* 건물(뒤) */
  for (let i = 0; i < BUILDINGS.length; i++) {
    const b = BUILDINGS[i];
    if (b.y + b.h <= P.y) drawBuilding(i, t);
  }

  /* 엔티티 정렬 */
  focusRival = nearestRival(P.x, P.y, 420);
  const ents = [];
  for (let i = 0; i < cops.length; i++) ents.push({ y: cops[i].y, kind: 'cop', ref: cops[i] });
  for (let i = 0; i < vips.length; i++) ents.push({ y: vips[i].y, kind: 'vip', ref: vips[i] });
  for (let i = 0; i < npcs.length; i++) ents.push({ y: npcs[i].y, kind: 'rival', ref: npcs[i] });
  for (let i = 0; i < allies.length; i++) ents.push({ y: allies[i].y, kind: 'ally', ref: allies[i] });
  for (const rp of remotePlayers.values()) ents.push({ y: rp.y, kind: 'remote', ref: rp });
  ents.push({ y: P.y, kind: 'player', ref: null });
  ents.sort((a, b) => a.y - b.y);
  for (let i = 0; i < ents.length; i++) {
    const e = ents[i];
    if (e.kind === 'cop') drawCop(e.ref, t);
    else if (e.kind === 'vip') drawVip(e.ref, t);
    else if (e.kind === 'rival') drawRival(e.ref, t);
    else if (e.kind === 'ally') drawAlly(e.ref, t);
    else if (e.kind === 'remote') drawRemotePlayer(t, e.ref);
    else drawPlayer(t);
  }

  /* 건물(앞) */
  for (let i = 0; i < BUILDINGS.length; i++) {
    const b = BUILDINGS[i];
    if (b.y + b.h > P.y) drawBuilding(i, t);
  }

  /* 총알 궤적 */
  drawBullets(t);

  drawParticles(t);
  drawFloats();
  drawGuide(t);

  /* --- 화면 공간 효과 --- */
  ctx.setTransform(dpr, 0, 0, dpr, 0, 0);

  /* 비 */
  ctx.save();
  ctx.strokeStyle = 'rgba(180,210,240,.10)';
  ctx.lineWidth = 1;
  for (let i = 0; i < 46; i++) {
    const rx = ((i * 137 + t * 46) % (vw + 120)) - 60;
    const ry = ((i * 271 + t * 320) % (vh + 120)) - 60;
    ctx.beginPath();
    ctx.moveTo(rx, ry);
    ctx.lineTo(rx - 3, ry + 15);
    ctx.stroke();
  }
  ctx.restore();

  /* 수배 경고 비네트 */
  const wl = wantedLevel();
  if (wl >= 2) {
    const a = .05 + (wl - 1) * .04 + Math.sin(t * 6) * .015;
    const g = ctx.createRadialGradient(vw / 2, vh / 2, Math.min(vw, vh) * .34, vw / 2, vh / 2, Math.max(vw, vh) * .7);
    g.addColorStop(0, 'rgba(255,0,0,0)');
    g.addColorStop(1, 'rgba(255,30,30,' + a.toFixed(3) + ')');
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, vw, vh);
  }

  /* 피버 틴트 */
  if (feverOn()) {
    ctx.fillStyle = 'rgba(255,180,80,.045)';
    ctx.fillRect(0, 0, vw, vh);
  }

  /* 피격 틴트 */
  if (hitFlash > 0) {
    const g = ctx.createRadialGradient(vw / 2, vh / 2, Math.min(vw, vh) * .42, vw / 2, vh / 2, Math.max(vw, vh) * .8);
    g.addColorStop(0, 'rgba(190,10,10,0)');
    g.addColorStop(1, 'rgba(190,10,10,' + (hitFlash * .55).toFixed(3) + ')');
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, vw, vh);
    ctx.fillStyle = 'rgba(150,0,0,' + (hitFlash * .03).toFixed(3) + ')';
    ctx.fillRect(0, 0, vw, vh);
  }

  /* 병원 후송 연출 */
  if (P.downT > 0) {
    const k = clamp(1 - P.downT / RESPAWN_TIME, 0, 1);
    ctx.fillStyle = 'rgba(24,0,2,' + (.3 + k * .35).toFixed(3) + ')';
    ctx.fillRect(0, 0, vw, vh);
    const g2 = ctx.createRadialGradient(vw / 2, vh / 2, 10, vw / 2, vh / 2, Math.max(vw, vh) * .55);
    g2.addColorStop(0, 'rgba(120,0,0,.12)');
    g2.addColorStop(1, 'rgba(40,0,0,.72)');
    ctx.fillStyle = g2;
    ctx.fillRect(0, 0, vw, vh);
    ctx.save();
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillStyle = 'rgba(255,120,110,' + (.55 + k * .45).toFixed(2) + ')';
    ctx.font = '800 10px Pretendard, sans-serif';
    ctx.fillText('AMBULANCE', vw / 2, vh / 2 - 46);
    ctx.fillStyle = '#FFEDE6';
    ctx.font = '800 24px "Noto Serif KR", Pretendard, serif';
    ctx.fillText('병원 후송 중', vw / 2, vh / 2 - 14);
    ctx.fillStyle = 'rgba(255,210,200,.7)';
    ctx.font = '600 11px Pretendard, sans-serif';
    ctx.fillText('골목 시작점에서 다시 일어납니다', vw / 2, vh / 2 + 18);
    ctx.restore();
  }

  /* 플래시 */
  if (flash > 0) {
    ctx.fillStyle = 'rgba(255,235,200,' + (flash * .45).toFixed(3) + ')';
    ctx.fillRect(0, 0, vw, vh);
  }
}

/* ==========================================================================
   13. HUD / UI
   ========================================================================== */
let sheetOpen = null;
let modalOpen = false;

function updateHUD() {
  const r = rankObj();
  el.cash.textContent = fmt(S.cash);
  el.cps.textContent = fmt(cpsNow()) + '/초';
  el.hudRankName.textContent = r.name;
  el.hudSig.textContent = r.sig;

  const fv = feverOn();
  if (fv) {
    const left = Math.max(0, (S.feverUntil - Date.now()) / 1000);
    el.feverBar.style.width = (left / (FEVER_MS / 1000) * 100).toFixed(1) + '%';
    el.feverTxt.textContent = 'FEVER ' + Math.ceil(left) + 's';
  } else {
    el.feverBar.style.width = S.fever.toFixed(1) + '%';
    el.feverTxt.textContent = Math.round(S.fever) + '%';
  }

  const wl = wantedLevel();
  el.heatBar.style.width = S.heat.toFixed(1) + '%';
  el.heatTxt.textContent = '수배 ' + wl;
  el.heatBar.parentNode.classList.toggle('hot', wl >= 2);

  /* 대시 쿨다운 */
  const cd = Math.max(0, Math.min(1, P.dashCd / DASH_CD));
  if (el.dashFill) el.dashFill.style.height = ((1 - cd) * 100).toFixed(1) + '%';

  el.btnDash.style.opacity = cd > 0 ? (0.55 + (1 - cd) * 0.45).toFixed(2) : '1';

  /* 체력 */
  const hp = clamp(P.hp / P.hpMax, 0, 1);
  if (el.hpBar) el.hpBar.style.width = (hp * 100).toFixed(1) + '%';
  if (el.hpTxt) el.hpTxt.textContent = 'HP ' + Math.ceil(P.hp) + '/' + P.hpMax;
  if (el.hpMeter) el.hpMeter.classList.toggle('low', hp <= .3);

  /* 탄창 */
  if (el.fireAmmo) el.fireAmmo.textContent = P.downT > 0 ? 'DOWN' : (P.reloadT > 0 ? '장전…' : String(P.ammo));
  if (el.btnFire) {
    el.btnFire.classList.toggle('reloading', P.reloadT > 0);
    el.btnFire.classList.toggle('empty', P.ammo <= 0 && P.reloadT <= 0);
    el.btnFire.classList.toggle('down', P.downT > 0);
  }

  /* 조직원 수 뱃지 */
  if (el.crewTabBadge) {
    const n = crewCount();
    if (el.crewTabBadge.textContent !== String(n)) el.crewTabBadge.textContent = n;
    el.crewTabBadge.hidden = n === 0;
  }
}

function updateDistrict() {
  let kr = '', en = '';
  for (let i = 0; i < DISTRICTS.length; i++) {
    const d = DISTRICTS[i];
    if (P.x >= d.x && P.x <= d.x + d.w && P.y >= d.y && P.y <= d.y + d.h) { kr = d.kr; en = d.en; break; }
  }
  if (!kr) {
    if (P.y > 600 && P.y < 800) { kr = '대로'; en = 'MAIN STREET'; }
    else if (P.y > 1440 && P.y < 1560) { kr = '부두 도로'; en = 'PIER ROAD'; }
    else { kr = '거리'; en = 'THE STREETS'; }
  }
  el.districtTag.innerHTML = '<span>' + en + '</span><b>' + kr + '</b>';
}

function nearestBuilding() {
  let best = null, bd = 1e9;
  for (let i = 0; i < BUILDINGS.length; i++) {
    const b = BUILDINGS[i];
    const d = Math.hypot(P.x - b.dx, P.y - b.dy);
    if (d < 132 && d < bd) { bd = d; best = i; }
  }
  return best;
}

function nearestCop() {
  let best = null, bd = 1e9;
  for (let i = 0; i < cops.length; i++) {
    const c = cops[i];
    const d = Math.hypot(P.x - c.x, P.y - c.y);
    if (d < 160 && d < bd) { bd = d; best = c; }
  }
  return best;
}

function bribeCost() { return Math.max(500, Math.min(Math.floor(S.cash * 0.18), Math.floor(cpsIdle() * 45))); }

function updateInteract() {
  const cop = wantedLevel() > 0 ? nearestCop() : null;
  const bi = nearestBuilding();
  const btn = el.btnInteract;

  if (cop) {
    btn.classList.add('on');
    el.itIco.textContent = '⚖';
    el.itLabel.textContent = '매수';
    el.itValue.textContent = fmt(bribeCost());
    btn.dataset.mode = 'cop';
  } else if (bi != null) {
    const b = BUILDINGS[bi];
    const owned = S.biz[bi] > 0;
    btn.classList.add('on');
    el.itIco.textContent = owned ? '✦' : '🔑';
    el.itLabel.textContent = owned ? '강화' : '인수';
    el.itValue.textContent = fmt(costFor(bi, 1));
    btn.dataset.mode = 'biz';
    btn.dataset.i = bi;
  } else {
    btn.classList.remove('on');
    el.itIco.textContent = '✦';
    el.itLabel.textContent = '강화';
    el.itValue.textContent = '';
    btn.dataset.mode = '';
    btn.dataset.i = '';
  }

  /* 컨텍스트 프롬프트 */
  let txt = '', alarm = false;
  if (cop) {
    txt = '경찰이 접근 중 · <b>매수 ' + fmt(bribeCost()) + '</b> 또는 대시로 따돌리기';
    alarm = true;
  } else if (bi != null) {
    const b = BUILDINGS[bi];
    if (S.biz[bi] > 0) txt = '<b>' + b.name + '</b> · 자동 수금 중';
    else txt = '<b>' + b.name + '</b> · 인수 ' + fmt(b.cost) + ' 필요';
  } else if (vips.length) {
    let near = null;
    for (let i = 0; i < vips.length; i++) if (Math.hypot(P.x - vips[i].x, P.y - vips[i].y) < 260) near = vips[i];
    if (near) txt = '반짝이는 <b>VIP 손님</b> · 다가가면 즉시 거래';
  }
  if (!txt && wantedLevel() > 0) { txt = '수배 ' + wantedLevel() + '단계 · 경찰이 순찰 중'; alarm = wantedLevel() >= 2; }
  if (!txt && S.biz[0] === 0 && S.intro) txt = '골목 <b>오락실</b>로 걸어가 인수하세요';

  if (txt) {
    el.ctxPrompt.innerHTML = txt;
    el.ctxPrompt.classList.add('on');
    el.ctxPrompt.classList.toggle('alarm', alarm);
  } else {
    el.ctxPrompt.classList.remove('on');
  }
}

function interact() {
  if (modalOpen) return;
  const mode = el.btnInteract.dataset.mode;
  if (mode === 'cop') { bribe(); return; }
  if (mode === 'biz') {
    const i = Number(el.btnInteract.dataset.i);
    if (S.biz[i] === 0) {
      const cost = costFor(i, 1);
      if (S.cash < cost) { toast('자금이 부족합니다', fmt(cost) + ' 필요', 'bad'); return; }
      buyBiz(i, 1, true);
    } else {
      buyBiz(i, 1, true);
    }
  }
}

function bribe() {
  const cost = bribeCost();
  if (S.cash < cost) { toast('자금이 부족합니다', '매수 ' + fmt(cost) + ' 필요', 'bad'); return; }
  payCash(cost);
  S.heat = 0;
  for (let i = 0; i < cops.length; i++) spawnSpark(cops[i].x, cops[i].y, '#8fb8ff', 8);
  cops.length = 0;
  cam.shake = .3;
  toast('뒷거래 성사', fmt(cost) + ' · 경찰이 사라졌습니다', 'gold', 2400);
  spawnSpark(P.x, P.y - 10, '#ffd166', 12);
}

/* ==========================================================================
   14. 사업장 / 명함 UI
   ========================================================================== */
let buyMode = 1;

function buildBizRows() {
  el.bizList.innerHTML = BUILDINGS.map((b, i) =>
    '<div class="biz" data-i="' + i + '">' +
      '<div class="biz-ico">' + String(i + 1).padStart(2, '0') + '</div>' +
      '<div class="biz-main">' +
        '<div class="biz-top"><span class="biz-name">' + b.name + '</span><span class="biz-lv zero">Lv.0</span></div>' +
        '<div class="biz-desc">' + b.desc + '</div>' +
        '<div class="biz-rate"><span class="rate"><b class="r-cps">₩0</b>/초</span><span class="ms"></span><span class="vault"></span></div>' +
      '</div>' +
      '<div class="biz-act">' +
        '<button class="biz-go" data-go="' + i + '" type="button">이동</button>' +
        '<button class="buy" data-buybiz="' + i + '" type="button"><small>구매</small><b>₩0</b></button>' +
      '</div>' +
    '</div>'
  ).join('');
}

function updateBizRows() {
  const rows = el.bizList.children;
  let owned = 0;
  for (let i = 0; i < rows.length; i++) {
    const row = rows[i];
    const lv = S.biz[i];
    if (lv > 0) owned++;
    const lvEl = row.querySelector('.biz-lv');
    lvEl.textContent = 'Lv.' + lv.toLocaleString('ko-KR');
    lvEl.classList.toggle('zero', lv === 0);

    row.querySelector('.r-cps').textContent = fmt(bizCps(i));
    const ms = row.querySelector('.ms');
    const next = (Math.floor(lv / MS_STEP) + 1) * MS_STEP;
    if (lv > 0 && lv % MS_STEP === 0) {
      ms.textContent = '확장 ×' + bizMilestone(lv);
      ms.classList.add('hot');
    } else {
      ms.textContent = lv >= MS_STEP ? '×' + bizMilestone(lv) + ' · ' + (next - lv) + 'Lv' : '확장까지 ' + (next - lv) + 'Lv';
      ms.classList.remove('hot');
    }

    const v = S.vault[i];
    row.querySelector('.vault').textContent = lv > 0 ? '수금 ' + fmt(v) : '미인수';

    const count = buyMode === 'max' ? maxAffordable(i) : buyMode;
    const cost = costFor(i, count);
    const btn = row.querySelector('.buy');
    const key = buyMode + ':' + count + ':' + Math.floor(cost);
    if (btn.dataset.k !== key) {
      btn.dataset.k = key;
      if (count <= 0) btn.innerHTML = '<small>' + (buyMode === 'max' ? 'MAX' : '구매') + '</small><b>자금 부족</b>';
      else btn.innerHTML = '<small>' + (buyMode === 'max' ? 'MAX ×' + count : '×' + count) + '</small><b>' + fmt(cost) + '</b>';
    }
    btn.disabled = count <= 0 || cost > S.cash;
    row.classList.toggle('owned', lv > 0);
    row.classList.toggle('afford', count > 0 && cost <= S.cash);
  }
  el.bizTotalCps.textContent = fmt(cpsIdle());
  el.tapLv.textContent = S.tapLv;
  el.tapUpCost.textContent = fmt(tapUpCost());
  el.tapUpBtn.disabled = S.cash < tapUpCost();
  el.bizList.dataset.owned = String(owned);
}

function crewStatLine(roleId, lv) {
  const st = crewStats(roleId, lv);
  if (roleId === 'shooter') return '공격 ' + st.dmg.toFixed(1) + ' · 연사 ' + (1 / st.cd).toFixed(1) + '/초 · 사거리 ' + Math.round(st.range);
  if (roleId === 'collector') return '수금 +' + Math.round(st.bonus * 100) + '% · 이동 ' + Math.round(st.spd);
  return '회복 ' + st.heal.toFixed(1) + '/초 · 수배 감소 ×' + st.heat.toFixed(1) + ' · 견제 사격';
}

function crewMemberHTML(role, i) {
  const lv = crewLv(role.id, i);
  const cost = crewUpCost(role.id, i);
  const maxed = cost < 0;
  return '<div class="cr-member">' +
    '<span class="cm-badge">' + String(i + 1).padStart(2, '0') + '</span>' +
    '<div class="cm-info">' +
      '<b>' + role.name + ' ' + String(i + 1).padStart(2, '0') + ' <i>Lv.' + lv + '</i></b>' +
      '<span>' + crewStatLine(role.id, lv) + '</span>' +
    '</div>' +
    '<button class="cm-up" data-crewup="' + role.id + '" data-i="' + i + '" type="button"' +
      (maxed || S.cash < cost ? ' disabled' : '') + '>' +
      '<span>' + (maxed ? '최고' : '강화') + '</span>' +
      '<b>' + (maxed ? 'Lv.' + CREW_MAX_LV : fmt(cost)) + '</b>' +
    '</button>' +
  '</div>';
}

function crewCardHTML(role) {
  const arr = S.crew[role.id] || [];
  const full = arr.length >= role.max;
  const cost = crewHireCost(role.id);
  const members = arr.map((_, i) => crewMemberHTML(role, i)).join('');
  const foot = full
    ? '<div class="cr-hire maxed">최대 ' + role.max + '명 영입 완료</div>'
    : '<button class="cr-hire" data-crewhire="' + role.id + '" type="button"' + (S.cash < cost ? ' disabled' : '') + '>' +
        '<span>' + role.ico + '</span>' + role.name + ' 영입 <b>' + fmt(cost) + '</b>' +
      '</button>';
  return '<div class="crew-card' + (arr.length ? ' has' : '') + '">' +
    '<div class="cr-head">' +
      '<span class="cr-ico" aria-hidden="true">' + role.ico + '</span>' +
      '<div class="cr-title"><b>' + role.name + '</b><span>' + role.tag + ' · 최대 ' + role.max + '명</span></div>' +
      '<span class="cr-count">' + arr.length + '/' + role.max + '</span>' +
    '</div>' +
    '<p class="cr-desc">' + role.desc + '</p>' +
    (members ? '<div class="cr-members">' + members + '</div>' : '') +
    foot +
  '</div>';
}

function updateCrewSheet() {
  if (!el.crewList) return;
  el.crewList.innerHTML = CREW_ROLES.map(crewCardHTML).join('');
  let lvSum = 0;
  for (let r = 0; r < CREW_ROLES.length; r++) {
    const arr = S.crew[CREW_ROLES[r].id] || [];
    for (let i = 0; i < arr.length; i++) lvSum += crewLv(CREW_ROLES[r].id, i);
  }
  if (el.crewTeamCount) el.crewTeamCount.textContent = crewCount();
  if (el.crewLvTotal) el.crewLvTotal.textContent = 'Lv.' + lvSum;
  if (el.crewEarned) el.crewEarned.textContent = fmt(S.crewEarned || 0);
}

function crewFlavor(roleId) {
  if (roleId === 'shooter') return '보스 뒤를 지키며 라이벌을 함께 쏩니다';
  if (roleId === 'collector') return '사업장을 돌며 금고를 비워 옵니다';
  return '체력을 회복시키고 수배 감소를 앞당깁니다';
}

function hireCrew(roleId) {
  const role = crewRole(roleId);
  const cost = crewHireCost(roleId);
  if (cost < 0) {
    toast('이미 최대 인원입니다', role.name + '은(는) ' + role.max + '명까지 영입됩니다', 'bad');
    return;
  }
  if (S.cash < cost) {
    toast('자금이 부족합니다', fmt(cost) + ' 필요', 'bad');
    return;
  }
  S.cash -= cost;
  S.crew[roleId].push(1);
  syncCrew(false);
  toast(role.name + ' 영입 완료', crewFlavor(roleId), 'gold', 2800);
  addFloat(P.x, P.y - 64, '+ ' + role.name, role.color, 15, -30);
  spawnSpark(P.x, P.y - 12, role.color, 18);
  sfxPickup();
  updateCrewSheet();
  updateHUD();
  saveNow(true);
}

function upgradeCrew(roleId, i) {
  const role = crewRole(roleId);
  const lv = crewLv(roleId, i);
  const cost = crewUpCost(roleId, i);
  if (cost < 0) {
    toast('최고 레벨입니다', role.name + ' Lv.' + CREW_MAX_LV + ' · 더 강해질 수 없습니다', 'bad');
    return;
  }
  if (S.cash < cost) {
    toast('자금이 부족합니다', '강화 ' + fmt(cost) + ' 필요', 'bad');
    return;
  }
  S.cash -= cost;
  S.crew[roleId][i] = lv + 1;
  const next = lv + 1;
  toast(role.name + ' ' + String(i + 1).padStart(2, '0') + ' Lv.' + next, crewStatLine(roleId, next), 'gold', 2400);
  spawnSpark(P.x, P.y - 12, role.color, 12);
  sfxPickup();
  updateCrewSheet();
  updateHUD();
  saveNow(true);
}

function buyBiz(i, count, quick) {
  if (count <= 0) {
    if (quick) toast('자금이 부족합니다', '사업장 구매 불가', 'bad');
    return false;
  }
  const cost = costFor(i, count);
  if (cost > S.cash) {
    if (quick) toast('자금이 부족합니다', fmt(cost) + ' 필요', 'bad');
    return false;
  }
  const before = S.biz[i];
  S.cash -= cost;
  S.biz[i] = before + count;
  const msBefore = Math.floor(before / MS_STEP);
  const msAfter = Math.floor(S.biz[i] / MS_STEP);
  const b = BUILDINGS[i];

  if (msAfter > msBefore) {
    toast('「' + b.name + '」 확장 보너스 ×' + bizMilestone(S.biz[i]), '이 사업장 수익이 두 배가 됩니다', 'gold', 2800);
    spawnSpark(b.dx, b.dy, b.neon, 18);
  } else if (before === 0) {
    toast('「' + b.name + '」 인수 완료', '이제 이 건물에서 수금됩니다', 'gold', 2600);
    flash = .5;
    spawnMoneyBurst(b.dx, b.dy - 10, 10);
    addHeat(3);
  } else {
    toast('「' + b.name + '」 Lv.' + S.biz[i].toLocaleString('ko-KR'), fmt(bizCps(i) * rankMult() * prestigeMult()) + '/초', null, 1600);
  }
  updateBizRows();
  updateHUD();
  saveNow(true);
  return true;
}

function goTo(i) {
  const b = BUILDINGS[i];
  P.x = b.dx;
  P.y = Math.min(WORLD.h - 30, b.dy + 58);
  P.dirX = 0; P.dirY = -1;
  computeCamera(true);
  setTab('map');
  flash = .35;
  toast(b.name, '도착했습니다', null, 1400);
}

function setTab(name) {
  document.querySelectorAll('.tab').forEach(t => {
    const on = t.dataset.tab === name;
    t.classList.toggle('on', on);
    t.setAttribute('aria-selected', on ? 'true' : 'false');
  });
  if (name === 'biz') openSheet('biz');
  else if (name === 'crew') openSheet('crew');
  else if (name === 'card') openSheet('card');
  else closeSheets();
}

function openSheet(name) {
  sheetOpen = name;
  firing = false;
  el['sheet-' + name].classList.add('on');
  el['sheet-' + name].setAttribute('aria-hidden', 'false');
  pauseUI = true;
  if (name === 'biz') updateBizRows();
  if (name === 'crew') updateCrewSheet();
  if (name === 'card') updateCard();
}

function closeSheets() {
  sheetOpen = null;
  ['biz', 'crew', 'card'].forEach(n => {
    el['sheet-' + n].classList.remove('on');
    el['sheet-' + n].setAttribute('aria-hidden', 'true');
  });
  pauseUI = false;
}

function updateCard() {
  const r = rankObj();
  el.cpSig.textContent = r.sig;
  el.cpRank.textContent = r.name;
  el.cpAssets.textContent = fmt(S.lifetime);
  el.cpCps.textContent = fmt(cpsIdle());
  el.cpCities.textContent = S.cities + '곳';
  el.cpName.textContent = bossName();
  el.cpWm.textContent = r.sig;
  let owned = 0;
  for (let i = 0; i < BUILDINGS.length; i++) if (S.biz[i] > 0) owned++;
  el.msBiz.textContent = owned + '곳';
  el.msCities.textContent = S.cities + '곳';
  el.msWanted.textContent = wantedLevel() + '단계';
  el.wantedChip.innerHTML = '수배 <b>' + wantedLevel() + '</b>단계';
  updatePrestigeUI();
  updateArmory();
}

function updateArmory() {
  const g = gunDef();
  const next = GUNS[S.gunLv + 1] || null;
  if (el.gunName) el.gunName.textContent = g.name;
  if (el.gunStat) el.gunStat.textContent = '공격력 ' + g.dmg + (g.pellets > 1 ? ' × ' + g.pellets + '발' : '') + ' · 탄창 ' + g.ammo + '발 · 연사 ' + (1 / g.cd).toFixed(1) + '/초';
  if (el.killCount) el.killCount.textContent = S.kills + '명';
  if (el.gunUpCost) el.gunUpCost.textContent = next ? fmtExact(next.cost) : '최종 등급';
  if (el.gunUpBtn) {
    el.gunUpBtn.disabled = !next || S.cash < next.cost;
    el.gunUpBtn.classList.toggle('maxed', !next);
    const nm = el.gunUpBtn.querySelector('[data-gun-next]');
    if (nm) nm.textContent = next ? next.name : '모든 화기 해금 완료';
  }
  if (el.armoryChip) el.armoryChip.textContent = g.name;
}

function updatePrestigeUI() {
  el.cityCount.textContent = S.cities;
  el.permMult.textContent = '×' + prestigeMult().toFixed(2);
  el.pzGain.textContent = '+' + Math.round(PRESTIGE_BONUS * 100) + '%';
  const p = Math.min(1, S.runEarned / PRESTIGE_REQ);
  el.pzBar.style.width = (p * 100).toFixed(1) + '%';
  el.pzNeed.textContent = '이번 도시 누적 ' + fmt(S.runEarned) + ' / 필요 ' + fmt(PRESTIGE_REQ);
  const ready = S.runEarned >= PRESTIGE_REQ;
  el.prestigeBtn.disabled = !ready;
  el.prestigeBtn.textContent = ready ? '새 도시로 확장하기' : '확장까지 ' + fmt(PRESTIGE_REQ - S.runEarned);
}

function bossName() {
  const n = (S.name || '').trim();
  return n || '익명의 보스';
}

/* ==========================================================================
   15. 모달
   ========================================================================== */
function openModal(html, opts) {
  opts = opts || {};
  firing = false;
  el.modalRoot.innerHTML = '<div class="modal-back"></div><div class="sheet-modal">' + html + '</div>';
  el.modalRoot.classList.add('open');
  modalOpen = true;
  pauseUI = true;
  if (opts.backClosable !== false) {
    el.modalRoot.querySelector('.modal-back').addEventListener('click', () => {
      if (opts.onBack) opts.onBack(); else closeModal();
    });
  }
  return el.modalRoot.querySelector('.sheet-modal');
}

function closeModal() {
  el.modalRoot.classList.remove('open');
  el.modalRoot.innerHTML = '';
  modalOpen = false;
  pauseUI = !!sheetOpen;
}

function showRankUp() {
  const idx = rankIndex();
  const r = RANKS[idx];
  const nx = RANKS[idx + 1];
  const sheet = openModal(
    '<span class="kicker">PROMOTION</span>' +
    '<div class="sig">' + r.sig + '</div>' +
    '<h2>' + r.name + '</h2>' +
    '<p class="body">조직이 커졌습니다. 이제 모두가 보스님의 이름을 압니다.<br><span style="color:#E8C87E">' + r.en + '</span></p>' +
    '<div class="rankup-list">' +
      '<div><span>등급 보정 배율</span><b>×' + r.mult.toFixed(2) + '</b></div>' +
      '<div><span>누적 총 자산</span><b>' + fmt(S.lifetime) + '</b></div>' +
      '<div><span>' + (nx ? '다음 등급' : '현재 상태') + '</span><b>' + (nx ? nx.name : '최고 등급') + '</b></div>' +
    '</div>' +
    '<div class="actions"><button class="btn gold" id="rankOk" type="button">계속</button></div>',
    { backClosable: true }
  );
  sheet.querySelector('#rankOk').addEventListener('click', closeModal);
  spawnSpark(P.x, P.y, '#ffd166', 30);
  flash = .7;
}

function showOffline(gain, away) {
  const capped = Math.min(away, OFFLINE_CAP);
  const sheet = openModal(
    '<span class="kicker">NIGHT SHIFT</span>' +
    '<h2>자리를 비운 사이 조직이 돌아갔습니다</h2>' +
    '<p class="body">' + duration(capped) + ' 동안 초당 ' + fmt(S.savedCps) + '로 움직인 조직이 수익을 챙겨왔습니다.' + (away > OFFLINE_CAP ? '<br><span style="color:#8A655C">(최대 8시간까지만 정산됩니다)</span>' : '') + '</p>' +
    '<div class="sig" style="font-size:34px">+' + fmtNoWon(gain) + '</div>' +
    '<div class="stats">' +
      '<div><span>보유 자금</span><b>' + fmt(S.cash) + '</b></div>' +
      '<div><span>비운 시간</span><b>' + duration(away) + '</b></div>' +
    '</div>' +
    '<div class="actions"><button class="btn gold" id="offOk" type="button">수금하기</button></div>'
  );
  sheet.querySelector('#offOk').addEventListener('click', () => {
    addCash(gain);
    saveNow(true);
    updateHUD();
    closeModal();
    toast('오프라인 수익 ' + fmt(gain) + ' 수금', '조직이 밤새 일했습니다', 'gold');
  });
}

function showIntro() {
  const sheet = openModal(
    '<span class="kicker">WELCOME, BOSS</span>' +
    '<div class="sig">♠</div>' +
    '<h2>이 도시는 직접 걸어야<br>내 것이 됩니다</h2>' +
    '<p class="body">가상 조이스틱으로 보스를 조종해 뒷골목을 누비세요. 건물 앞 빛나는 자리에 서면 금고가 열리고, 돈이 보스에게 빨려 들어옵니다.</p>' +
    '<div class="intro-grid">' +
      '<div><i>◀</i><div><b>왼쪽 조이스틱</b><span>터치 드래그로 360도 이동 · PC는 WASD / 방향키</span></div></div>' +
      '<div><i>🔫</i><div><b>오른쪽 FIRE</b><span>바라보는 쪽으로 사격, 누르고 있으면 연사 · PC는 Space / F / 마우스 클릭</span></div></div>' +
      '<div><i>»</i><div><b>DASH</b><span>순간 돌진. 경찰이나 라이벌 총알을 따돌릴 때 · PC는 Shift</span></div></div>' +
      '<div><i>☠</i><div><b>레드 스컬 사냥</b><span>골목·부두 창고·카지노 뒤편에서 라이벌을 제압하고 현금을 뺏으세요</span></div></div>' +
      '<div><i>✦</i><div><b>건물 앞에서 인수 · 강화</b><span>빛나는 자리에 걸어가면 자동 수금, ✦ 버튼은 인수·강화</span></div></div>' +
      '<div><i>♣</i><div><b>조직원 영입</b><span>하단 조직원 탭에서 행동대원·수금원·해결사를 고용해 함께 싸우세요</span></div></div>' +
    '</div>' +
    '<p class="body" style="margin-top:12px;font-size:10.5px;color:#6F6555">진행 상황은 이 기기에만 자동 저장됩니다.</p>' +
    '<div class="actions"><button class="btn gold" id="introOk" type="button">출근하기</button></div>',
    { backClosable: false }
  );
  sheet.querySelector('#introOk').addEventListener('click', () => {
    S.intro = true;
    saveNow(true);
    closeModal();
    setTimeout(() => toast('왼쪽 조이스틱으로 골목을 걸어보세요', '오락실이 5시 방향에 있습니다', null, 3200), 400);
    setTimeout(() => toast('건물 앞 빛나는 자리에서 자동 수금', '✦ 버튼으로 바로 인수할 수 있습니다', null, 3400), 4200);
  });
}

/* ==========================================================================
   16. 명함 PNG
   ========================================================================== */
function tracked(ctx2, text, x, y, spacing, align) {
  ctx2.save();
  ctx2.textAlign = 'left';
  const chars = Array.from(text);
  const widths = chars.map(c => ctx2.measureText(c).width);
  let total = 0;
  for (let i = 0; i < widths.length; i++) total += widths[i];
  total += spacing * Math.max(0, chars.length - 1);
  let cx = x;
  if (align === 'center') cx = x - total / 2;
  else if (align === 'right') cx = x - total;
  for (let i = 0; i < chars.length; i++) {
    ctx2.fillText(chars[i], cx, y);
    cx += widths[i] + spacing;
  }
  ctx2.restore();
  return total;
}

function makeCardBlob() {
  return new Promise((resolve, reject) => {
    (async () => {
      try {
        if (document.fonts && document.fonts.load) {
          try {
            await Promise.all([
              document.fonts.load('800 60px Pretendard'),
              document.fonts.load('700 60px "Noto Serif KR"'),
              document.fonts.load('400 30px Pretendard')
            ]);
          } catch (e) {}
        }
        const W = 1080, H = 1350;
        const c = document.createElement('canvas');
        c.width = W; c.height = H;
        const g = c.getContext('2d');
        const r = rankObj();

        const bgg = g.createLinearGradient(0, 0, 0, H);
        bgg.addColorStop(0, '#150F08');
        bgg.addColorStop(.45, '#0C0906');
        bgg.addColorStop(1, '#080604');
        g.fillStyle = bgg; g.fillRect(0, 0, W, H);

        const glow = g.createRadialGradient(W / 2, 250, 40, W / 2, 250, 760);
        glow.addColorStop(0, 'rgba(232,200,126,.20)');
        glow.addColorStop(.55, 'rgba(232,200,126,.05)');
        glow.addColorStop(1, 'rgba(232,200,126,0)');
        g.fillStyle = glow; g.fillRect(0, 0, W, H);

        const red = g.createRadialGradient(W, H, 60, W, H, 700);
        red.addColorStop(0, 'rgba(192,57,43,.22)');
        red.addColorStop(1, 'rgba(192,57,43,0)');
        g.fillStyle = red; g.fillRect(0, 0, W, H);

        for (let i = 0; i < 2400; i++) {
          g.fillStyle = 'rgba(255,240,210,' + (Math.random() * 0.045).toFixed(3) + ')';
          g.fillRect(Math.random() * W, Math.random() * H, 2, 2);
        }

        g.strokeStyle = 'rgba(232,200,126,.55)'; g.lineWidth = 2;
        g.strokeRect(44, 44, W - 88, H - 88);
        g.strokeStyle = 'rgba(232,200,126,.18)'; g.lineWidth = 1;
        g.strokeRect(58, 58, W - 116, H - 116);
        g.strokeStyle = 'rgba(232,200,126,.8)'; g.lineWidth = 3;
        function corner(x, y, dx, dy) {
          g.beginPath(); g.moveTo(x, y + dy * 40); g.lineTo(x, y); g.lineTo(x + dx * 40, y); g.stroke();
        }
        corner(44, 44, 1, 1); corner(W - 44, 44, -1, 1);
        corner(44, H - 44, 1, -1); corner(W - 44, H - 44, -1, -1);

        g.textBaseline = 'alphabetic';
        g.fillStyle = '#E8C87E';
        g.font = '700 34px "Noto Serif KR", Georgia, serif';
        tracked(g, 'BLACK SYNDICATE', W / 2, 132, 12, 'center');
        g.fillStyle = 'rgba(163,152,127,.85)';
        g.font = '800 15px Pretendard, sans-serif';
        tracked(g, 'BOSS CARD  ·  SIAN STUDIO', W / 2, 172, 6, 'center');

        const cx = W / 2, cy = 350, rad = 112;
        const eg = g.createRadialGradient(cx, cy - 40, 10, cx, cy, rad);
        eg.addColorStop(0, '#2C1F0D'); eg.addColorStop(1, '#0A0805');
        g.beginPath(); g.arc(cx, cy, rad, 0, TAU);
        g.fillStyle = eg; g.fill();
        g.lineWidth = 2.5; g.strokeStyle = 'rgba(232,200,126,.75)'; g.stroke();
        g.beginPath(); g.arc(cx, cy, rad - 12, 0, TAU);
        g.lineWidth = 1; g.strokeStyle = 'rgba(232,200,126,.28)'; g.stroke();
        g.fillStyle = '#F6E3B4';
        g.font = '76px Georgia, "Noto Serif KR", serif';
        g.textAlign = 'center';
        g.fillText(r.sig, cx, cy + 28);
        g.textAlign = 'left';

        g.fillStyle = '#F6E3B4';
        g.font = '700 66px "Noto Serif KR", Pretendard, serif';
        g.textAlign = 'center';
        g.fillText(r.name, W / 2, 560);
        g.textAlign = 'left';
        g.fillStyle = 'rgba(200,178,138,.8)';
        g.font = '800 19px Pretendard, sans-serif';
        tracked(g, r.en, W / 2, 604, 5, 'center');

        g.strokeStyle = 'rgba(232,200,126,.4)'; g.lineWidth = 1;
        g.beginPath(); g.moveTo(W / 2 - 230, 648); g.lineTo(W / 2 - 28, 648); g.stroke();
        g.beginPath(); g.moveTo(W / 2 + 28, 648); g.lineTo(W / 2 + 230, 648); g.stroke();
        g.save(); g.translate(W / 2, 648); g.rotate(Math.PI / 4);
        g.fillStyle = '#C9A25C'; g.fillRect(-7, -7, 14, 14); g.restore();

        const stats = [
          { label: '총 자산', value: fmt(S.lifetime) },
          { label: '초당 수익', value: fmt(cpsIdle()) },
          { label: '보유 도시', value: S.cities + '곳' }
        ];
        const xs = [W / 2 - 300, W / 2, W / 2 + 300];
        stats.forEach((st, i) => {
          g.textAlign = 'center';
          g.fillStyle = 'rgba(163,152,127,.9)';
          g.font = '800 17px Pretendard, sans-serif';
          tracked(g, st.label, xs[i], 726, 3, 'center');
          g.fillStyle = '#F4ECDD';
          g.font = '800 38px Pretendard, "Apple SD Gothic Neo", sans-serif';
          g.fillText(st.value, xs[i], 782);
          g.textAlign = 'left';
        });

        g.textAlign = 'center';
        g.fillStyle = 'rgba(163,152,127,.85)';
        g.font = '800 16px Pretendard, sans-serif';
        tracked(g, 'BOSS', W / 2, 916, 8, 'center');
        g.fillStyle = '#F6E3B4';
        g.font = '700 58px "Noto Serif KR", Pretendard, serif';
        g.fillText(bossName(), W / 2, 986);
        g.fillStyle = 'rgba(200,178,138,.55)';
        g.font = '400 24px "Noto Serif KR", serif';
        g.fillText('“이 도시의 밤은 내가 관리한다.”', W / 2, 1062);
        g.textAlign = 'left';

        g.strokeStyle = 'rgba(232,200,126,.22)';
        g.beginPath(); g.moveTo(90, 1180); g.lineTo(W - 90, 1180); g.stroke();
        g.textAlign = 'center';
        g.fillStyle = 'rgba(232,200,126,.85)';
        g.font = '700 22px Pretendard, sans-serif';
        tracked(g, 'wjdtldks2007-art.github.io/boss-tycoon', W / 2, 1234, 1.2, 'center');
        g.fillStyle = 'rgba(120,110,92,.9)';
        g.font = '400 17px Pretendard, sans-serif';
        g.fillText('2D 탑다운 액션 경영 · SIAN STUDIO', W / 2, 1270);
        g.textAlign = 'left';

        c.toBlob(b => { if (b) resolve(b); else reject(new Error('blob failed')); }, 'image/png');
      } catch (e) { reject(e); }
    })();
  });
}

/* ==========================================================================
   17. 저장 / 이벤트 바인딩 / 부트
   ========================================================================== */
function saveNow(silent) {
  try {
    S.lastSeen = Date.now();
    S.savedCps = cpsIdle();
    S.px = P.x; S.py = P.y;
    localStorage.setItem(SAVE_KEY, JSON.stringify(S));
    if (!silent) {
      const d = new Date();
      el.saveState.innerHTML = '<i></i>자동 저장됨 · ' +
        String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0');
    }
  } catch (e) {
    el.saveState.innerHTML = '<i style="background:#E05A46"></i>저장 공간을 쓸 수 없습니다';
  }
}

function bindUI() {
  bindStick();
  document.addEventListener('pointerdown', () => { gestureSeen = true; }, true);

  if (el.mpBtn) el.mpBtn.addEventListener('click', () => { if (modalOpen) return; mpOpenDialog(); });
  mpBindPanel();

  el.btnInteract.addEventListener('click', interact);
  el.btnDash.addEventListener('click', tryDash);
  el.btnDash.addEventListener('pointerdown', (e) => { e.preventDefault(); tryDash(); });

  /* 발사 버튼 (모바일) */
  if (el.btnFire) {
    el.btnFire.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      gestureSeen = true;
      sfxBoot();
      firing = true;
      tryFire();
      try { el.btnFire.setPointerCapture(e.pointerId); } catch (err) {}
    });
    ['pointerup', 'pointercancel', 'pointerleave', 'lostpointercapture'].forEach(ev => {
      el.btnFire.addEventListener(ev, () => { firing = false; });
    });
  }
  window.addEventListener('blur', () => { firing = false; });

  /* 마우스 조준 + 발사 */
  cv.addEventListener('mousemove', (e) => {
    mouseX = cam.x + e.clientX / zoom;
    mouseY = cam.y + e.clientY / zoom;
    if (mouseAimT > 0) mouseAimT = 1.4;
  });
  cv.addEventListener('mousedown', (e) => {
    if (e.button !== 0) return;
    gestureSeen = true;
    sfxBoot();
    mouseX = cam.x + e.clientX / zoom;
    mouseY = cam.y + e.clientY / zoom;
    mouseAimT = 1.6;
    firing = true;
    tryFire();
  });
  window.addEventListener('mouseup', (e) => { if (e.button === 0) firing = false; });

  /* 무기 업그레이드 */
  if (el.gunUpBtn) {
    el.gunUpBtn.addEventListener('click', () => {
      const next = GUNS[S.gunLv + 1];
      if (!next) return;
      if (S.cash < next.cost) { toast('자금이 부족합니다', fmtExact(next.cost) + ' 필요', 'bad'); return; }
      S.cash -= next.cost;
      S.gunLv++;
      P.ammo = next.ammo;
      P.reloadT = 0;
      sfxReload();
      toast('무기 교체 · ' + next.name, '공격력 ' + next.dmg + (next.pellets > 1 ? ' × ' + next.pellets : '') + ' · 탄창 ' + next.ammo + '발', 'gold', 2800);
      updateArmory();
      updateHUD();
      saveNow(true);
    });
  }

  document.querySelectorAll('.tab').forEach(tab => {
    tab.addEventListener('click', () => setTab(tab.dataset.tab));
  });

  document.querySelectorAll('.bm').forEach(btn => {
    btn.addEventListener('click', () => {
      document.querySelectorAll('.bm').forEach(b => b.classList.remove('on'));
      btn.classList.add('on');
      buyMode = btn.dataset.buy === 'max' ? 'max' : Number(btn.dataset.buy);
      updateBizRows();
    });
  });

  el.bizList.addEventListener('click', (e) => {
    const go = e.target.closest('[data-go]');
    if (go) { goTo(Number(go.dataset.go)); return; }
    const buy = e.target.closest('[data-buybiz]');
    if (buy) {
      const i = Number(buy.dataset.buybiz);
      const count = buyMode === 'max' ? maxAffordable(i) : buyMode;
      if (count <= 0) { toast('자금이 부족합니다', '이 사업장을 살 수 없습니다', 'bad'); return; }
      buyBiz(i, count);
    }
  });

  if (el.crewList) {
    el.crewList.addEventListener('click', (e) => {
      const hire = e.target.closest('[data-crewhire]');
      if (hire) { hireCrew(hire.dataset.crewhire); return; }
      const up = e.target.closest('[data-crewup]');
      if (up) upgradeCrew(up.dataset.crewup, Number(up.dataset.i));
    });
  }

  el.tapUpBtn.addEventListener('click', () => {
    const cost = tapUpCost();
    if (S.cash < cost) { toast('자금이 부족합니다', fmt(cost) + ' 필요', 'bad'); return; }
    S.cash -= cost;
    S.tapLv++;
    toast('수완 Lv.' + S.tapLv, '수금·줍기 금액 +' + Math.round((collectBonus() - 1) * 100) + '%', 'gold', 2000);
    updateBizRows();
    saveNow(true);
  });

  el.bossName.value = S.name;
  el.bossName.addEventListener('input', () => {
    S.name = el.bossName.value.slice(0, 12);
    el.cpName.textContent = bossName();
    saveNow(true);
  });

  el.saveCard.addEventListener('click', async () => {
    try {
      toast('명함을 만드는 중…', '잠시만 기다려 주세요', null, 1200);
      const blob = await makeCardBlob();
      const url = URL.createObjectURL(blob);
      const ua = navigator.userAgent;
      const isIOS = /iPhone|iPad|iPod/.test(ua);
      const sheet = openModal(
        '<span class="kicker">BOSS CARD</span>' +
        '<h2>명함이 완성됐습니다</h2>' +
        '<p class="body">' + (isIOS ? '이미지를 <b>길게 눌러 사진에 저장</b>하거나, 버튼으로 내려받으세요.' : '버튼으로 PNG를 내려받아 자랑하세요.') + '</p>' +
        '<div class="card-shot"><img src="' + url + '" alt="보스 명함 이미지"></div>' +
        '<div class="actions">' +
          '<a class="btn gold" download="BLACK-SYNDICATE-보스명함.png" href="' + url + '">PNG 내려받기</a>' +
          '<button class="btn ghost" id="cardClose" type="button">닫기</button>' +
        '</div>'
      );
      sheet.querySelector('#cardClose').addEventListener('click', () => { URL.revokeObjectURL(url); closeModal(); });
    } catch (err) {
      toast('명함 생성에 실패했습니다', '잠시 후 다시 시도해 주세요', 'bad');
    }
  });

  el.shareLink.addEventListener('click', async () => {
    const r = rankObj();
    const url = location.origin + location.pathname;
    const text = '🕶️ 내 보스 등급은 「' + r.name + '」\n총 자산 ' + fmt(S.lifetime) + ' · 초당 수익 ' + fmt(cpsIdle()) + ' · 보유 도시 ' + S.cities + '\n뒷골목에서 나를 이길 사람?';
    try {
      if (navigator.share) {
        await navigator.share({ title: 'BLACK SYNDICATE', text: text, url: url });
        return;
      }
      await navigator.clipboard.writeText(text + '\n' + url);
      toast('자랑 문구를 복사했습니다', '친구에게 붙여넣기 하세요', 'gold');
    } catch (e) {
      if (e && e.name === 'AbortError') return;
      fallbackCopy(text + '\n' + url);
    }
  });

  el.prestigeBtn.addEventListener('click', () => {
    if (S.runEarned < PRESTIGE_REQ) return;
    const before = prestigeMult();
    const after = 1 + PRESTIGE_BONUS * (S.cities + 1);
    const sheet = openModal(
      '<span class="kicker">LAUNDERING</span>' +
      '<h2>새 도시로 확장</h2>' +
      '<p class="body">이번 도시의 장부를 모두 태우고 새 도시로 넘어갑니다.<br>현금·사업장·수완은 초기화되지만, <b>영구 수익 배율</b>이 계속 남습니다.</p>' +
      '<div class="stats">' +
        '<div><span>영구 수익 배율</span><b>×' + before.toFixed(2) + ' → ×' + after.toFixed(2) + '</b></div>' +
        '<div><span>보유 도시</span><b>' + S.cities + ' → ' + (S.cities + 1) + '</b></div>' +
        '<div><span>사라지는 자금</span><b>' + fmt(S.cash) + '</b></div>' +
        '<div><span>유지되는 기록</span><b>' + fmt(S.lifetime) + '</b></div>' +
      '</div>' +
      '<p class="body" style="margin-top:12px;color:#8A655C">등급·총 자산·보스 명함은 그대로 유지됩니다.</p>' +
      '<div class="actions"><button class="btn ghost" id="pzCancel" type="button">취소</button><button class="btn crimson" id="pzOk" type="button">확장하기</button></div>'
    );
    sheet.querySelector('#pzCancel').addEventListener('click', closeModal);
    sheet.querySelector('#pzOk').addEventListener('click', () => {
      doPrestige();
      closeModal();
      toast('새 도시로 확장했습니다', '영구 수익 ×' + prestigeMult().toFixed(2) + ' · 도시 ' + S.cities + '곳', 'gold', 3000);
    });
  });

  el.resetBtn.addEventListener('click', () => {
    const sheet = openModal(
      '<span class="kicker">RESET</span>' +
      '<h2>기록을 모두 지울까요?</h2>' +
      '<p class="body">현금·사업장·등급·도시까지 전부 사라집니다. 이 작업은 되돌릴 수 없습니다.</p>' +
      '<div class="actions"><button class="btn ghost" id="rsCancel" type="button">취소</button><button class="btn crimson" id="rsOk" type="button">모두 지우기</button></div>'
    );
    sheet.querySelector('#rsCancel').addEventListener('click', closeModal);
    sheet.querySelector('#rsOk').addEventListener('click', () => {
      try { localStorage.removeItem(SAVE_KEY); } catch (e) {}
      const d = defaultState();
      Object.keys(d).forEach(k => { S[k] = d[k]; });
      lastRank = 0;
      P.x = S.px; P.y = S.py;
      el.bossName.value = S.name;
      cops.length = 0; pickups.length = 0; vips.length = 0; parts.length = 0; floats.length = 0;
      bullets.length = 0; drops.length = 0;
      allies.length = 0;
      P.hp = P.hpMax; P.ammo = gunDef().ammo; P.reloadT = 0; P.downT = 0; P.invT = 0; P.hurtT = 99;
      firing = false;
      initRivals();
      syncCrew(true);
      closeModal();
      closeSheets();
      computeCamera(true);
      updateHUD(); updateBizRows(); updateCard();
      toast('기록을 지웠습니다', '뒷골목에서 다시 시작합니다');
      setTimeout(showIntro, 600);
    });
  });

  window.addEventListener('keydown', keyDown);
  window.addEventListener('keyup', keyUp);
  window.addEventListener('resize', resize);
  if (window.visualViewport) window.visualViewport.addEventListener('resize', resize);

  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') {
      const away = (Date.now() - (S.lastSeen || Date.now())) / 1000;
      if (away > 180 && cpsIdle() > 0) {
        const capped = Math.min(away, OFFLINE_CAP);
        const gain = Math.floor(cpsIdle() * capped * OFFLINE_RATE);
        if (gain > 0) {
          addCash(gain);
          updateHUD();
          toast('자리를 비운 ' + duration(capped) + ' 동안 ' + fmt(gain) + ' 수금', '조직이 알아서 일했습니다', 'gold');
        }
      }
      computeCamera(true);
      saveNow(true);
    } else {
      saveNow(true);
    }
  });
  window.addEventListener('pagehide', () => saveNow(true));
  window.addEventListener('beforeunload', () => saveNow(true));
}

function doPrestige() {
  S.cities += 1;
  S.cash = START_CASH;
  S.tapLv = 0;
  S.biz = BUILDINGS.map(() => 0);
  S.vault = BUILDINGS.map(() => 0);
  S.runEarned = 0;
  S.fever = 0;
  S.feverUntil = 0;
  S.heat = 0;
  S.buffs = [];
  cops.length = 0; pickups.length = 0; vips.length = 0;
  P.x = BUILDINGS[0].dx; P.y = BUILDINGS[0].dy + 60;
  syncCrew(true);
  computeCamera(true);
  saveNow(true);
  updateHUD(); updateBizRows(); updateCard(); updateCrewSheet();
}

/* ==========================================================================
   18. 멀티플레이 (공개 WSS 릴레이 · 서버 없음)
   - WebRTC/PeerJS 대신 표준 TLS WebSocket(443 포트) 공개 릴레이 두 곳을 동시에 씁니다.
     · wss://relay.open-rooms.dev  (Cloudflare Durable Object)
     · wss://router.metapage.io    (단일 프로세스 라우터)
   - 같은 채널 이름에 들어온 사람끼리만 메시지가 오가고, 두 릴레이 중 하나만 열려도
     연결됩니다. 443 포트라 카톡 인앱 브라우저·LTE/5G·학교/회사 와이파이에서도 동작합니다.
   - 호스트가 방을 만들면 시그널링 대기 없이 바로 코드가 뜨고, 게스트는 채널을 먼저
     구독한 뒤 입장 요청을 되풀이하므로 호스트가 늦게 돌아와도 자동으로 들어갑니다.
   - 앱을 잠깐 벗어났다 돌아오면(visibilitychange/focus/online) 스스로 다시 붙습니다.
   ========================================================================== */
const MP_CHARS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const MP_MAX_PLAYERS = 5;
const MP_STEP_MS = 66;
const MP_REMOTE_TIMEOUT = 7000;
const MP_OPEN_TIMEOUT = 16000;
const MP_JOIN_WAIT = 75000;
const MP_STORE_KEY = 'bsx.room.v1';

const MP_RELAYS = [
  { id: 'or', name: 'open-rooms', wrap: true, url: function (ch) { return 'wss://relay.open-rooms.dev/rooms/' + ch; } },
  { id: 'mp', name: 'metapage', wrap: false, url: function (ch) { return 'wss://router.metapage.io/' + ch; } }
];

const remotePlayers = new Map();
const racePickups = [];

const MP = {
  role: null,          // 'host' | 'guest' | null
  code: '',
  id: '',
  state: 'idle',       // idle | connecting | live | error
  errTitle: '',
  errBody: '',
  rtt: 0,
  pendingRoom: '',
  lastUi: 0,
  pingAt: 0,
  nextRace: 0,
  joinCode: '',
  retry: null,
  seq: 0,
  conns: new Map(),    // host: pid -> { name, ri, life, cps, x, y, ... last }
  relays: new Map(),   // relay id -> { def, ws, ok, tries, timer }
  seen: new Map(),     // 중복 메시지 제거
  joinAt: 0,
  hostAt: 0,
  watchTimer: 0,
  hiTimer: 0,
  quiet: false
};

/* 초대 링크(?room=코드)로 들어온 경우 자동 참가 준비 */
try {
  const q = new URLSearchParams(location.search);
  const rm = (q.get('room') || '').toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 6);
  if (rm.length >= 4) MP.pendingRoom = rm;
} catch (e) {}

/* 테스트 모드(?test=1): 콘솔 오류 수집 */
window.__BS_ERRS = [];
try {
  if (/(^|[?&])test=1(&|$)/.test(location.search)) {
    window.addEventListener('error', function (e) { window.__BS_ERRS.push(String((e && e.message) || 'error')); });
    window.addEventListener('unhandledrejection', function (e) { window.__BS_ERRS.push('rejection: ' + String((e && e.reason && e.reason.message) || '')); });
  }
} catch (e) {}

/* --- 작은 도우미 --- */
function fallbackCopy(text) {
  try {
    const ta = document.createElement('textarea');
    ta.value = text;
    ta.setAttribute('readonly', '');
    ta.style.cssText = 'position:fixed;left:-9999px;top:0;opacity:0';
    document.body.appendChild(ta);
    ta.select();
    const ok = document.execCommand && document.execCommand('copy');
    document.body.removeChild(ta);
    return !!ok;
  } catch (e) { return false; }
}

function mpRand(n) {
  let s = '';
  for (let i = 0; i < n; i++) s += MP_CHARS[Math.floor(Math.random() * MP_CHARS.length)];
  return s;
}

function mpNewCode() {
  return mpRand(4);
}

function mpName() {
  const n = (S.name || '').trim();
  return (n || '익명의 보스').slice(0, 12);
}

function mpInviteURL() {
  const base = location.origin + location.pathname;
  return base + '?room=' + MP.code;
}

function mpPlayerCount() {
  return 1 + (MP.role === 'host' ? MP.conns.size : remotePlayers.size);
}

/* 방 코드 -> 릴레이 채널 이름. 코드만으로는 채널을 바로 알 수 없게 해시를 붙입니다. */
function mpChannel(code) {
  const c = String(code || '').toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 6);
  let h = 0x811c9dc5;
  for (let i = 0; i < c.length; i++) { h ^= c.charCodeAt(i); h = Math.imul(h, 0x01000193) >>> 0; }
  return 'bsx9-' + c.toLowerCase() + '-' + h.toString(36).slice(0, 6);
}

function mpSlug() {
  return 'bsx' + String(MP.id || 'p').toLowerCase().replace(/[^a-z0-9]/g, '') + mpRand(4).toLowerCase();
}

/* 방 코드 기억 (앱을 벗어났다 돌아와도 같은 방으로) */
function mpStoreRoom(role, code) {
  try { localStorage.setItem(MP_STORE_KEY, JSON.stringify({ r: role, c: code, t: Date.now() })); } catch (e) {}
}
function mpReadRoom() {
  try {
    const raw = localStorage.getItem(MP_STORE_KEY);
    if (!raw) return null;
    const o = JSON.parse(raw);
    if (!o || !o.c || !o.r) return null;
    if (Date.now() - (+o.t || 0) > 3 * 3600 * 1000) return null;
    return o;
  } catch (e) { return null; }
}
function mpClearRoom() {
  try { localStorage.removeItem(MP_STORE_KEY); } catch (e) {}
}

/* --- 내 상태 --- */
function mpSelfRecord() {
  return {
    id: MP.id || 'me',
    name: mpName(),
    ri: rankIndex(),
    life: Math.floor(S.lifetime),
    cps: Math.floor(cpsIdle()),
    x: Math.round(P.x),
    y: Math.round(P.y),
    dx: +P.dirX.toFixed(2),
    dy: +P.dirY.toFixed(2),
    walk: +(P.walk % 6.283).toFixed(2),
    mov: P.moving ? 1 : 0,
    dash: P.dashT > 0 ? 1 : 0,
    ping: Math.round(MP.rtt || 0)
  };
}

/* ==========================================================================
   18-1. 릴레이 연결 (WebSocket 전송 계층)
   ========================================================================== */
function mpRelayOpen(def) {
  if (MP.relays.has(def.id)) return;
  const rec = { id: def.id, def: def, ws: null, ok: false, tries: 0, timer: 0 };
  MP.relays.set(def.id, rec);
  mpRelaySocket(rec);
}

function mpRelaySocket(rec) {
  if (MP.state === 'idle' || MP.state === 'error') return;
  if (!MP.role && MP.state !== 'connecting') return;
  if (rec.ws) return;
  let ws = null;
  try { ws = new WebSocket(rec.def.url(mpChannel(MP.code))); }
  catch (e) { mpRelayRetry(rec); return; }
  rec.ws = ws;
  let settled = false;
  const guard = setTimeout(function () {
    if (!settled && rec.ws === ws && !rec.ok) { try { ws.close(); } catch (e) {} }
  }, MP_OPEN_TIMEOUT);
  ws.onopen = function () {
    settled = true;
    clearTimeout(guard);
    if (rec.ws !== ws) { try { ws.close(); } catch (e) {} return; }
    rec.ok = true;
    rec.tries = 0;
    if (rec.def.wrap) {
      try { ws.send(JSON.stringify({ type: 'hello', slug: mpSlug() })); } catch (e) {}
    }
    mpOnRelayUp();
  };
  ws.onmessage = function (ev) { mpRelayIn(rec.def, ev && ev.data); };
  ws.onerror = function () {};
  ws.onclose = function () {
    settled = true;
    clearTimeout(guard);
    if (rec.ws === ws) rec.ws = null;
    rec.ok = false;
    mpRelayRetry(rec);
  };
}

function mpRelayRetry(rec) {
  if (MP.state === 'idle' || MP.state === 'error') return;
  if (!MP.role && MP.state !== 'connecting') return;
  if (rec.timer) clearTimeout(rec.timer);
  rec.tries = Math.min(20, rec.tries + 1);
  const wait = rec.tries <= 1 ? 500 : Math.min(8000, 600 * rec.tries);
  rec.timer = setTimeout(function () { rec.timer = 0; mpRelaySocket(rec); }, wait);
}

function mpNetUp() {
  let n = 0;
  for (const rec of MP.relays.values()) if (rec.ok) n++;
  return n;
}

function mpOnRelayUp() {
  if (!mpNetUp()) return;
  if (MP.state === 'connecting' && MP.retry === mpHost) { mpHostGoLive(MP.quiet); return; }
  if (MP.state === 'connecting') mpGuestHi();
}

function mpNetOpen() {
  for (let i = 0; i < MP_RELAYS.length; i++) mpRelayOpen(MP_RELAYS[i]);
  if (!MP.watchTimer) MP.watchTimer = setInterval(mpNetWatch, 1000);
}

function mpNetClose() {
  if (MP.watchTimer) { clearInterval(MP.watchTimer); MP.watchTimer = 0; }
  if (MP.hiTimer) { clearInterval(MP.hiTimer); MP.hiTimer = 0; }
  for (const rec of MP.relays.values()) {
    if (rec.timer) { clearTimeout(rec.timer); rec.timer = 0; }
    const ws = rec.ws;
    rec.ws = null;
    rec.ok = false;
    if (ws) { try { ws.close(); } catch (e) {} }
  }
  MP.relays.clear();
  MP.seen.clear();
}

function mpNetWatch() {
  if (MP.state === 'idle' || MP.state === 'error') { mpNetClose(); return; }
  const now = Date.now();
  /* 죽은 릴레이 다시 붙이기 */
  for (const rec of MP.relays.values()) if (!rec.ok && !rec.ws && !rec.timer) mpRelayRetry(rec);
  /* 호스트: 아무 릴레이도 안 열리면 안내 */
  if (MP.state === 'connecting' && MP.retry === mpHost && !mpNetUp() && now - MP.hostAt > MP_OPEN_TIMEOUT) {
    mpFail('방을 열지 못했습니다', '실시간 연결이 막혀 있습니다. 네트워크를 확인하고 다시 시도해 주세요.');
    return;
  }
  /* 게스트: 호스트 응답 대기 안내 + 제한 시간 */
  if (MP.state === 'connecting' && MP.retry !== mpHost) {
    const waitEl = document.getElementById('mpWaitNote');
    if (waitEl) {
      const sec = Math.max(0, Math.round((now - MP.joinAt) / 1000));
      const relays = mpNetUp();
      waitEl.textContent = relays
        ? '호스트 응답을 기다리는 중… ' + sec + '초 · 호스트가 방을 열면 자동으로 들어갑니다'
        : '실시간 연결을 준비하는 중… ' + sec + '초';
    }
    if (now - MP.joinAt > MP_JOIN_WAIT) {
      mpFail('방에 들어가지 못했습니다', '호스트가 방을 열지 않았거나 코드가 다릅니다. 코드를 확인하고 다시 시도해 주세요.');
      return;
    }
  }
  /* 호스트: 응답이 끊긴 친구 정리 */
  if (MP.role === 'host') {
    for (const [pid, rec] of MP.conns) {
      if (now - (rec.last || 0) > MP_REMOTE_TIMEOUT) {
        MP.conns.delete(pid);
        remotePlayers.delete(pid);
        mpRefreshUI();
        toast(rec.name + ' 님 연결이 끊겼습니다', '방은 계속 열려 있습니다', null, 2400);
      }
    }
  }
}

/* ==========================================================================
   18-2. 메시지 보내기 / 받기
   ========================================================================== */
function mpPub(msg) {
  if (!MP.role && MP.state !== 'connecting') return;
  if (!msg || typeof msg !== 'object') return;
  msg.f = MP.id;
  msg.n = ++MP.seq;
  const raw = JSON.stringify(msg);
  const mid = 'm' + MP.id + '-' + MP.seq + '-' + mpRand(3).toLowerCase();
  for (const rec of MP.relays.values()) {
    if (!rec.ok || !rec.ws || rec.ws.readyState !== 1) continue;
    try {
      if (rec.def.wrap) {
        rec.ws.send(JSON.stringify({ v: 1, id: mid, kind: 'message', to: '*', encrypted: false, payload: raw }));
      } else {
        rec.ws.send(raw);
      }
    } catch (e) {}
  }
}

function mpPubTo(pid, msg) {
  if (!pid) return;
  msg.to = pid;
  mpPub(msg);
}

function mpRelayIn(def, data) {
  if (typeof data !== 'string' || !data) return;
  let obj = null;
  try { obj = JSON.parse(data); } catch (e) { return; }
  if (!obj || typeof obj !== 'object') return;
  if (def.wrap) {
    if (obj.kind !== 'message') return;
    if (typeof obj.payload !== 'string') return;
    try { obj = JSON.parse(obj.payload); } catch (e) { return; }
    if (!obj || typeof obj !== 'object') return;
  }
  if (!obj.t) return;
  if (obj.f === MP.id) return;
  if (obj.n != null) {
    const key = obj.f + ':' + obj.n;
    if (MP.seen.has(key)) return;
    MP.seen.set(key, 1);
    if (MP.seen.size > 800) {
      let drop = 300;
      for (const k of MP.seen.keys()) { MP.seen.delete(k); if (--drop <= 0) break; }
    }
  }
  if (obj.to && obj.to !== MP.id) return;
  mpHandleMsg(obj);
}

function mpHandleMsg(msg) {
  if (!msg || typeof msg !== 'object' || !msg.t) return;
  const from = String(msg.f || '');
  const isHostMsg = from === 'h';
  switch (msg.t) {
    case 'hi':
      if (MP.role === 'host' && from) mpHostHello(from, msg);
      break;
    case 'welcome':
      if (MP.role !== 'guest' && MP.state === 'connecting' && msg.to === MP.id) mpGuestWelcome(msg);
      break;
    case 's':
      if (isHostMsg) { if (MP.role === 'guest') mpApplyStates(msg.ps); }
      else if (MP.role === 'host') mpHostGuestState(from, msg.p);
      break;
    case 'pg':
      if (msg.ts != null && from) mpPubTo(from, { t: 'po', ts: msg.ts });
      break;
    case 'po': {
      const rtt = Math.max(1, Math.round(performance.now() - (+msg.ts || performance.now())));
      if (MP.role === 'host') {
        const rec = MP.conns.get(from);
        if (rec) rec.ping = rtt;
      } else if (isHostMsg) {
        MP.rtt = rtt;
      }
      break;
    }
    case 'claim':
      if (MP.role === 'host' && msg.id) mpHostClaim(String(msg.id), mpGuestName(from), from);
      break;
    case 'shoot':
      if (typeof msg.a === 'number') mpRemoteShot(msg);
      break;
    case 'nhit':
      if (MP.role === 'host' && !isHostMsg) mpHostNpcHit(msg, from);
      else if (isHostMsg && MP.role !== 'host') mpRemoteNpcHit(msg);
      break;
    case 'race':
      if (isHostMsg && MP.role !== 'host') mpAddRace(msg.p);
      break;
    case 'raceEnd':
      if (isHostMsg) mpEndRace(String(msg.id || ''), String(msg.by || ''));
      break;
    case 'ns':
      if (isHostMsg && MP.role !== 'host') applyNpcSnapshot(msg.ns);
      break;
    case 'nshot':
      if (isHostMsg && MP.role !== 'host') mpRemoteNpcShot(msg);
      break;
    case 'drops':
      if (isHostMsg && MP.role !== 'host' && Array.isArray(msg.ds)) for (let i = 0; i < msg.ds.length; i++) addDrop(msg.ds[i]);
      break;
    case 'full':
      if (msg.to === MP.id) mpFail('방이 가득 찼습니다', '이 방은 ' + MP_MAX_PLAYERS + '명까지 들어갈 수 있습니다. 친구에게 새 방을 부탁하세요.');
      break;
    case 'bye':
      if (MP.role === 'host' && from) mpHostGuestLeft(from);
      else if (MP.role === 'guest' && isHostMsg) mpGuestLost('호스트가 방을 닫았습니다');
      break;
  }
}

/* --- 방 만들기 --- */
function mpHost(reuseCode) {
  if (MP.role) return;
  MP.state = 'connecting';
  MP.errTitle = '';
  MP.errBody = '';
  MP.joinCode = '';
  MP.retry = mpHost;
  MP.quiet = !!reuseCode;
  MP.code = reuseCode ? String(reuseCode).toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 6) : mpNewCode();
  MP.id = 'h';
  MP.seq = 0;
  MP.rtt = 0;
  MP.conns.clear();
  remotePlayers.clear();
  racePickups.length = 0;
  MP.nextRace = Date.now() + 6000;
  MP.hostAt = Date.now();
  mpNetOpen();
  mpRenderDialog();
}

function mpHostGoLive(quiet) {
  if (MP.role === 'host') return;
  MP.role = 'host';
  MP.state = 'live';
  MP.nextRace = Math.max(MP.nextRace, Date.now() + 6000);
  if (!quiet) mpStoreRoom('host', MP.code);
  mpRenderDialog();
  mpShowPanel(true);
  mpRefreshUI();
  if (!quiet) toast('방이 열렸습니다 · 코드 ' + MP.code, '친구에게 초대 링크를 보내세요', 'gold', 3400);
}

/* --- 방 들어가기 --- */
function mpJoin(codeRaw) {
  if (MP.role) return;
  const code = String(codeRaw || '').toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 6);
  if (code.length < 4) {
    mpFail('코드가 짧습니다', '친구에게 받은 4자리 코드를 입력해 주세요.');
    return;
  }
  if (MP.state === 'connecting' && MP.joinCode === code) return;
  MP.state = 'connecting';
  MP.errTitle = '';
  MP.errBody = '';
  MP.code = code;
  MP.joinCode = code;
  MP.id = 'g' + mpRand(5).toLowerCase();
  MP.seq = 0;
  MP.rtt = 0;
  MP.joinAt = Date.now();
  MP.quiet = false;
  MP.retry = function () { mpJoin(code); };
  remotePlayers.clear();
  racePickups.length = 0;
  mpNetOpen();
  if (MP.hiTimer) clearInterval(MP.hiTimer);
  MP.hiTimer = setInterval(mpGuestHi, 800);
  mpGuestHi();
  mpRenderDialog();
}

function mpGuestHi() {
  if (MP.state !== 'connecting' && MP.role !== 'guest') return;
  if (!mpNetUp()) return;
  mpPub({ t: 'hi', name: mpName(), ri: rankIndex(), x: Math.round(P.x), y: Math.round(P.y) });
}

function mpGuestWelcome(msg) {
  if (MP.joinTimer) { clearTimeout(MP.joinTimer); MP.joinTimer = 0; }
  if (MP.hiTimer) { clearInterval(MP.hiTimer); MP.hiTimer = 0; }
  MP.role = 'guest';
  MP.state = 'live';
  if (msg.code) MP.code = String(msg.code).toUpperCase().slice(0, 6);
  if (msg.id) MP.id = String(msg.id);
  MP.rtt = 0;
  mpStoreRoom('guest', MP.code);
  if (msg.hostRec) mpApplyStates([msg.hostRec]);
  if (msg.npcs) applyNpcSnapshot(msg.npcs);
  if (Array.isArray(msg.races)) for (let i = 0; i < msg.races.length; i++) mpAddRace(msg.races[i]);
  mpRenderDialog();
  mpShowPanel(true);
  mpRefreshUI();
  try {
    const u = new URL(location.href);
    u.searchParams.set('room', MP.code);
    history.replaceState(null, '', u.pathname + u.search);
  } catch (e) {}
  toast('친구 방에 접속했습니다', '코드 ' + MP.code + ' · 함께 뛰고 순위를 겨뤄보세요', 'gold', 3200);
  setTimeout(function () { if (modalOpen && el.modalRoot.querySelector('.sheet-modal.mp-modal')) closeModal(); }, 1400);
}

/* --- 호스트 쪽 접속자 처리 --- */
function mpGuestName(pid) {
  const rec = MP.conns.get(pid);
  return rec ? rec.name : '친구';
}

function mpHostHello(pid, msg) {
  let rec = MP.conns.get(pid);
  if (!rec) {
    if (MP.conns.size >= MP_MAX_PLAYERS - 1) {
      mpPubTo(pid, { t: 'full' });
      return;
    }
    rec = {
      id: pid,
      name: String(msg.name || '친구').slice(0, 12) || '친구',
      ri: clamp(Math.floor(+msg.ri || 0), 0, RANKS.length - 1),
      life: 0, cps: 0,
      x: clamp(+msg.x || P.x, 0, WORLD.w),
      y: clamp(+msg.y || P.y, 0, WORLD.h),
      dx: 0, dy: 1, walk: 0, mov: 0, dash: 0, ping: 0,
      last: Date.now()
    };
    MP.conns.set(pid, rec);
    toast(rec.name + ' 님이 들어왔습니다', '같은 지도에서 함께 뛰고 있습니다', 'gold', 3000);
  } else {
    if (msg.name) rec.name = String(msg.name).slice(0, 12) || rec.name;
    if (msg.ri != null) rec.ri = clamp(Math.floor(+msg.ri || 0), 0, RANKS.length - 1);
  }
  rec.last = Date.now();
  mpPubTo(pid, {
    t: 'welcome',
    id: pid,
    code: MP.code,
    hostRec: mpSelfRecord(),
    npcs: npcSnapshot(),
    races: racePickups.filter(function (r) { return !r.taken; }).map(function (r) {
      return { id: r.id, x: r.x, y: r.y, val: r.val, vip: r.vip ? 1 : 0, life: Math.max(2, r.life - r.t) };
    })
  });
  mpRefreshUI();
}

function mpSanitizePlayer(p) {
  return {
    name: String(p.name || '친구').slice(0, 12) || '친구',
    ri: clamp(Math.floor(+p.ri || 0), 0, RANKS.length - 1),
    life: Math.max(0, +p.life || 0),
    cps: Math.max(0, +p.cps || 0),
    x: clamp(+p.x || 0, 0, WORLD.w),
    y: clamp(+p.y || 0, 0, WORLD.h),
    dx: clamp(+p.dx || 0, -1, 1),
    dy: clamp(+p.dy || 1, -1, 1),
    walk: Math.max(0, +p.walk || 0),
    mov: p.mov ? 1 : 0,
    dash: p.dash ? 1 : 0
  };
}

function mpHostGuestState(pid, p) {
  if (!p || typeof p !== 'object') return;
  let rec = MP.conns.get(pid);
  if (!rec) {
    /* 앱을 벗어났다 돌아온 친구가 다시 알려오는 경우 */
    mpHostHello(pid, { name: p.name, ri: p.ri, x: p.x, y: p.y });
    rec = MP.conns.get(pid);
    if (!rec) return;
  }
  Object.assign(rec, mpSanitizePlayer(p));
  rec.last = Date.now();
  if (p.ping != null) rec.ping = Math.max(0, Math.round(+p.ping || 0));
  /* 호스트 화면에도 친구 캐릭터를 그리기 위해 미러링 */
  mpApplyStates([{
    id: rec.id, name: rec.name, ri: rec.ri, life: rec.life, cps: rec.cps,
    x: rec.x, y: rec.y, dx: rec.dx, dy: rec.dy, walk: rec.walk, mov: rec.mov, dash: rec.dash, ping: rec.ping
  }]);
}

function mpHostGuestLeft(pid) {
  const rec = MP.conns.get(pid);
  if (!rec) return;
  MP.conns.delete(pid);
  remotePlayers.delete(pid);
  mpRefreshUI();
  toast(rec.name + ' 님이 나갔습니다', '방은 계속 열려 있습니다', null, 2400);
}

function mpRemoteShot(msg) {
  const g = GUNS.filter(function (x) { return x.id === msg.g; })[0] || GUNS[0];
  const a = +msg.a || 0;
  spawnBullet(+msg.x || 0, +msg.y || 0, a, g.spd, 0, 'g', g.color, 2);
  muzzleFx((+msg.x || 0) + Math.cos(a) * 20, (+msg.y || 0) - 15 + Math.sin(a) * 14, a, g.color, 16);
}

function mpRemoteNpcHit(msg) {
  const n = npcById(String(msg.id || ''));
  const dmg = Math.round(+msg.dmg || 0);
  const hx = msg.x != null ? +msg.x : (n ? n.x : P.x);
  const hy = msg.y != null ? +msg.y : (n ? n.y : P.y);
  addFloat(hx, hy - 52, '-' + dmg, '#FF8A72', 15);
  if (n) { n.hurtT = .2; n.flash = 1; }
}

function mpRemoteNpcShot(msg) {
  const n = npcById(String(msg.id || ''));
  if (!n || n.st === 2 || P.downT > 0) return;
  const a = Math.atan2(P.y - n.y, P.x - n.x) + rand(-.11, .11);
  n.ang = a;
  n.muzzleT = .1;
  spawnBullet(n.x + Math.cos(a) * 15, n.y + Math.sin(a) * 15, a, 560, n.tier ? 9 : 5, 'n', '#FF6B4A', 2);
  muzzleFx(n.x + Math.cos(a) * 18, n.y - 15 + Math.sin(a) * 15, a, '#FF8A5C', 14);
  if (npcSfxT <= 0 && dist2(P.x, P.y, n.x, n.y) < 720 * 720) { npcSfxT = .09; sfxNpcShot(); }
}

function mpHostNpcHit(msg, from) {
  const n = npcById(String(msg.id || ''));
  if (!n || n.st === 2) return;
  const dmg = clamp(Math.round(+msg.dmg || 0), 1, 200);
  hostApplyNpcHit(n, dmg);
  mpPub({ t: 'nhit', id: n.id, dmg: dmg, x: Math.round(n.x), y: Math.round(n.y), by: mpGuestName(from) });
}

/* --- 나가기 --- */
function mpLeave(quiet) {
  const wasLive = !!MP.role;
  MP.quiet = true;
  if (MP.role) mpPub({ t: 'bye' });
  mpNetClose();
  MP.role = null;
  MP.state = 'idle';
  MP.code = '';
  MP.id = '';
  MP.joinCode = '';
  MP.conns.clear();
  remotePlayers.clear();
  racePickups.length = 0;
  MP.nextRace = 0;
  mpClearRoom();
  try {
    const u = new URL(location.href);
    if (u.searchParams.has('room')) {
      u.searchParams.delete('room');
      history.replaceState(null, '', u.pathname + (u.search ? u.search : ''));
    }
  } catch (e) {}
  mpShowPanel(false);
  mpRenderDialog();
  mpRefreshUI();
  if (!quiet && wasLive) toast('방에서 나왔습니다', '혼자 플레이로 계속됩니다');
}

function mpGuestLost(msg) {
  const was = MP.role === 'guest';
  mpNetClose();
  MP.role = null;
  MP.state = 'idle';
  MP.code = '';
  MP.id = '';
  remotePlayers.clear();
  racePickups.length = 0;
  mpClearRoom();
  mpShowPanel(false);
  mpRefreshUI();
  if (was) toast('친구 연결이 끊겼습니다', (msg || '') + ' · 혼자 플레이로 계속됩니다', 'bad', 3600);
}

function mpFail(title, body) {
  const wasLive = MP.state === 'live';
  MP.state = 'error';
  MP.errTitle = title || '연결하지 못했습니다';
  MP.errBody = body || '';
  if (MP.hiTimer) { clearInterval(MP.hiTimer); MP.hiTimer = 0; }
  if (!wasLive) {
    MP.role = null;
    MP.code = '';
    MP.id = '';
    MP.conns.clear();
    remotePlayers.clear();
    racePickups.length = 0;
    mpClearRoom();
  }
  mpShowPanel(false);
  mpRenderDialog();
  mpRefreshUI();
}

/* 앱을 벗어났다 돌아왔을 때 / 네트워크가 돌아왔을 때 다시 붙기 */
function mpResume() {
  if (!MP.role) return;
  if (!MP.relays.size) {
    mpNetOpen();
    if (MP.role === 'host') mpHostBroadcastState(); else mpGuestHi();
    return;
  }
  let alive = 0;
  for (const rec of MP.relays.values()) {
    if (rec.ok && rec.ws) alive++;
    else if (!rec.ws) mpRelaySocket(rec);
  }
  MP.pingAt = 0;
  if (MP.role === 'host') {
    mpHostBroadcastState();
  } else {
    mpGuestHi();
    mpGuestSendState();
  }
  if (!alive) mpNetWatch();
}

function mpApplyStates(ps) {
  if (!Array.isArray(ps)) return;
  const now = Date.now();
  for (let i = 0; i < ps.length; i++) {
    const p = ps[i];
    if (!p || typeof p.id !== 'string') continue;
    if (p.id === MP.id) continue;
    const isNew = !remotePlayers.has(p.id);
    const rp = isNew
      ? { id: p.id, x: +p.x || 0, y: +p.y || 0, tx: +p.x || 0, ty: +p.y || 0, walk: 0, dirX: 0, dirY: 1, at: now, fxAt: 0 }
      : remotePlayers.get(p.id);
    rp.name = String(p.name || '친구').slice(0, 12) || '친구';
    rp.ri = clamp(Math.floor(+p.ri || 0), 0, RANKS.length - 1);
    rp.life = Math.max(0, +p.life || 0);
    rp.cps = Math.max(0, +p.cps || 0);
    rp.tx = clamp(+p.x || 0, 0, WORLD.w);
    rp.ty = clamp(+p.y || 0, 0, WORLD.h);
    if (isNew || Math.hypot(rp.tx - rp.x, rp.ty - rp.y) > 520) { rp.x = rp.tx; rp.y = rp.ty; }
    rp.dirX = clamp(+p.dx || 0, -1, 1);
    rp.dirY = clamp(+p.dy || 1, -1, 1);
    rp.moving = !!p.mov;
    rp.dash = !!p.dash;
    rp.ping = Math.max(0, Math.round(+p.ping || 0));
    if (p.id === 'h') rp.ping = MP.rtt;
    rp.at = now;
    remotePlayers.set(p.id, rp);
  }
}

/* --- 주기 전송 --- */
function mpSend(msg) {
  if (!MP.role) return;
  mpPub(msg);
}

/* --- 라이벌 조직 동기화 (호스트 권한) --- */
function npcSnapshot() {
  const out = [];
  for (let i = 0; i < npcs.length; i++) {
    const n = npcs[i];
    out.push([n.id, Math.round(n.x), Math.round(n.y), +(n.ang || 0).toFixed(2), n.st, Math.max(0, Math.round(n.hp)), n.tier, n.moving ? 1 : 0]);
  }
  return out;
}

function applyNpcSnapshot(rows) {
  if (!Array.isArray(rows)) return;
  const seen = {};
  for (let i = 0; i < rows.length; i++) {
    const r = rows[i];
    if (!Array.isArray(r) || r.length < 6) continue;
    const id = String(r[0]);
    seen[id] = 1;
    let n = npcById(id);
    if (!n) {
      const ci = clamp(parseInt(String(id).charAt(1), 10) || 0, 0, RIVAL_CAMPS.length - 1);
      n = makeRival(RIVAL_CAMPS[ci], ci, 0, r[6] ? 1 : 0);
      n.id = id;
      npcs.push(n);
    }
    n.tx = clamp(+r[1] || 0, 0, WORLD.w);
    n.ty = clamp(+r[2] || 0, 0, WORLD.h);
    n.ang = +r[3] || 0;
    n.st = r[4] | 0;
    n.hp = Math.max(0, +r[5] || 0);
    n.tier = r[6] | 0;
    n.name = n.tier ? '행동대장' : '라이벌 조직원';
    n.r = n.tier ? 17 : NPC_R;
    n.hpMax = n.tier ? NPC_HP_BOSS : NPC_HP;
    n.moving = !!r[7];
    if (!n.hx) { n.hx = n.tx; n.hy = n.ty; }
    if (n.st === 2 && !n.deadT) n.deadT = 0.001;
    if (n.st !== 2) n.deadT = 0;
    if (Math.hypot(n.tx - n.x, n.ty - n.y) > 320) { n.x = n.tx; n.y = n.ty; }
  }
  for (let i = npcs.length - 1; i >= 0; i--) {
    if (!seen[npcs[i].id]) npcs.splice(i, 1);
  }
}

function hostApplyNpcHit(n, dmg) {
  if (!n || n.st === 2) return;
  n.hp -= dmg;
  n.hurtT = .2;
  n.flash = 1;
  n.alert = 1;
  addFloat(n.x, n.y - 52, '-' + Math.round(dmg), '#FF8A72', 15);
  spawnSpark(n.x, n.y - 14, '#FF7A5C', 6);
  sfxHit();
  if (n.hp <= 0) killRival(n);
}

function mpHostBroadcastState() {
  if (MP.role !== 'host') return;
  const self = mpSelfRecord();
  self.host = 1;
  const ps = [self];
  for (const rec of MP.conns.values()) {
    ps.push({
      id: rec.id, name: rec.name, ri: rec.ri, life: Math.floor(rec.life || 0), cps: Math.floor(rec.cps || 0),
      x: Math.round(rec.x || 0), y: Math.round(rec.y || 0), dx: rec.dx, dy: rec.dy,
      walk: rec.walk, mov: rec.mov, dash: rec.dash, ping: rec.ping || 0, host: 0
    });
  }
  mpPub({ t: 's', ps: ps, H: 1 });
}

function mpGuestSendState() {
  if (MP.role !== 'guest') return;
  mpPub({ t: 's', p: mpSelfRecord() });
}

function mpNetTick() {
  if (!MP.role || MP.state !== 'live') return;
  const now = performance.now();
  if (now - MP.pingAt > 2000) {
    MP.pingAt = now;
    mpPub({ t: 'pg', ts: Math.round(now) });
  }
  if (MP.role === 'host') {
    mpHostBroadcastState();
    mpRaceTick();
    if (MP.conns.size && now - (MP.npcAt || 0) > 100) {
      MP.npcAt = now;
      mpPub({ t: 'ns', ns: npcSnapshot() });
    }
  } else {
    mpGuestSendState();
    /* 살아 있음을 5초마다 알려 호스트가 나를 다시 등록하게 */
    if (now - (MP.hiAt || 0) > 5000) { MP.hiAt = now; mpGuestHi(); }
  }
  const t = Date.now();
  for (const [id, rp] of remotePlayers) if (t - rp.at > MP_REMOTE_TIMEOUT) remotePlayers.delete(id);
  if (t - MP.lastUi > 350) { MP.lastUi = t; mpRefreshUI(); }
}

/* ==========================================================================
   18-3. 선착순 현금 / VIP 경쟁
   ========================================================================== */
function mpRaceTick() {
  if (MP.role !== 'host' || MP.state !== 'live') return;
  if (!MP.conns.size || pauseUI || modalOpen) return;
  if (racePickups.length >= 2) return;
  const now = Date.now();
  if (!MP.nextRace) MP.nextRace = now + 5000;
  if (now < MP.nextRace) return;
  MP.nextRace = now + rand(7500, 11500);

  const spot = SPAWNS[Math.floor(Math.random() * SPAWNS.length)];
  let maxCps = cpsIdle();
  for (const r of MP.conns.values()) maxCps = Math.max(maxCps, r.cps || 0);
  const vip = Math.random() < 0.28;
  const val = Math.round(Math.max(vip ? 1500 : 400, maxCps * (vip ? 26 : 9)) * rand(.85, 1.25));
  const p = {
    id: 'r' + now.toString(36) + Math.floor(Math.random() * 1296).toString(36),
    x: clamp(Math.round(spot.x + rand(-30, 30)), 30, WORLD.w - 30),
    y: clamp(Math.round(spot.y + rand(-24, 24)), 30, WORLD.h - 30),
    val: val, vip: vip ? 1 : 0, life: 22
  };
  mpAddRace(p);
  mpSend({ t: 'race', p: p });
  toast(vip ? 'VIP 손님 등장' : '길거리 현금 등장', '친구보다 먼저 달려가 챙기세요!', 'gold', 2400);
}

function mpAddRace(p) {
  if (!p || !p.id) return;
  if (racePickups.some(function (r) { return r.id === p.id; })) return;
  racePickups.push({
    id: String(p.id), x: clamp(+p.x || 0, 0, WORLD.w), y: clamp(+p.y || 0, 0, WORLD.h),
    val: Math.max(1, +p.val || 300), vip: !!p.vip, life: Math.max(6, +p.life || 20),
    t: 0, taken: false, by: '', takenAt: 0
  });
}

function mpCollectRace(p) {
  if (!p || p.taken) return;
  p.taken = true;
  p.takenAt = Date.now();
  p.by = mpName();
  const gain = p.val * collectBonus() * (feverOn() ? 2 : 1);
  addCash(gain);
  addFever(p.vip ? 22 : 7);
  addHeat(p.vip ? 3 : 0.6);
  addFloat(p.x, p.y - 26, (p.vip ? 'VIP 선착순 +' : '선착순 +') + fmt(gain), p.vip ? '#FFE9B0' : '#F6E3B4', 15);
  spawnSpark(p.x, p.y, '#ffd166', p.vip ? 16 : 10);
  if (navigator.vibrate) { try { navigator.vibrate(12); } catch (e) {} }
  if (MP.role === 'host') {
    mpSend({ t: 'raceEnd', id: p.id, by: mpName() });
  } else {
    mpSend({ t: 'claim', id: p.id });
  }
  toast(p.vip ? 'VIP를 먼저 챙겼습니다' : '현금을 먼저 챙겼습니다', '+' + fmt(gain) + ' · 친구보다 빨랐습니다', 'gold', 2200);
}

function mpHostClaim(id, byName) {
  const p = racePickups.find(function (r) { return r.id === id; });
  const by = p && p.taken ? (p.by || byName) : byName;
  if (p && !p.taken) { p.taken = true; p.takenAt = Date.now(); p.by = byName; }
  mpSend({ t: 'raceEnd', id: id, by: by });
}

function mpEndRace(id, byName) {
  const p = racePickups.find(function (r) { return r.id === id; });
  if (!p) return;
  if (!p.taken) { p.taken = true; p.takenAt = Date.now(); p.by = byName || ''; }
  if (byName && byName !== mpName() && p.x && inViewPad(p.x, p.y, 260)) {
    addFloat(p.x, p.y - 30, byName + ' 님이 먼저!', '#FF9C86', 12);
  }
}

function drawRacePickup(p, t) {
  const fading = p.taken ? Math.max(0, 1 - (Date.now() - p.takenAt) / 1000) : 1;
  if (fading <= 0) return;
  if (!inViewPad(p.x, p.y, 70)) return;
  const bob = Math.sin(t * 3 + p.x * .05) * 3;
  const x = p.x, y = p.y + bob;
  ctx.save();
  ctx.globalAlpha = fading;

  if (p.vip) {
    const beam = ctx.createLinearGradient(0, y - 170, 0, y);
    beam.addColorStop(0, 'rgba(255,209,102,0)');
    beam.addColorStop(.55, 'rgba(255,209,102,.08)');
    beam.addColorStop(1, 'rgba(255,209,102,.24)');
    ctx.fillStyle = beam;
    ctx.fillRect(x - 14, y - 170, 28, 170);
  } else {
    ctx.strokeStyle = 'rgba(120,230,255,.28)';
    ctx.lineWidth = 1.4;
    ctx.beginPath(); ctx.ellipse(x, y + 10, 24 + Math.sin(t * 3) * 3, 10, 0, 0, TAU); ctx.stroke();
  }

  const pulse = .55 + Math.sin(t * 4.2) * .35;
  ctx.globalAlpha = fading * (p.vip ? .55 : .4) + pulse * .12;
  ctx.drawImage(spr.glowGold, x - 40, y - 44, 80, 80);
  ctx.globalAlpha = fading;

  ctx.translate(x, y);
  ctx.rotate(Math.sin(t * 1.6 + p.x) * .1);
  ctx.drawImage(p.vip ? spr.chip : spr.cash, -20, -20, 40, 40);
  ctx.restore();

  /* 선착순 라벨 */
  const label = (p.vip ? 'VIP 선착순 ' : '선착순 ') + fmt(p.val);
  ctx.save();
  ctx.globalAlpha = fading;
  ctx.font = '800 11px Pretendard, "Apple SD Gothic Neo", sans-serif';
  const w = ctx.measureText(label).width + 18;
  const ly = p.y + 26 + bob;
  ctx.fillStyle = p.vip ? 'rgba(38,20,6,.9)' : 'rgba(8,14,20,.86)';
  rrect(ctx, x - w / 2, ly - 10, w, 20, 10);
  ctx.fill();
  ctx.strokeStyle = p.vip ? 'rgba(255,209,102,.65)' : 'rgba(120,230,255,.5)';
  ctx.lineWidth = 1;
  ctx.stroke();
  ctx.fillStyle = p.vip ? '#FFE9B0' : '#BDEFFF';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(label, x, ly + .5);
  ctx.restore();
}

/* ==========================================================================
   18-4. 원격 캐릭터 / 이름표 / 근접 이펙트
   ========================================================================== */
function mpUpdateNet(dt) {
  const k = 1 - Math.exp(-dt * 14);
  for (const rp of remotePlayers.values()) {
    rp.x += (rp.tx - rp.x) * k;
    rp.y += (rp.ty - rp.y) * k;
    if (rp.moving) rp.walk += dt * 11;
  }
}

function drawNamePlate(x, y, name, ri) {
  const r = RANKS[clamp(ri | 0, 0, RANKS.length - 1)];
  const nm = String(name || '친구').slice(0, 12);
  ctx.save();
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.font = '800 11px Pretendard, "Apple SD Gothic Neo", sans-serif';
  const nw = ctx.measureText(nm).width;
  const w = Math.max(58, nw + 30);
  const top = y - 74;
  ctx.fillStyle = 'rgba(8,6,10,.8)';
  rrect(ctx, x - w / 2, top, w, 19, 9.5);
  ctx.fill();
  ctx.strokeStyle = 'rgba(232,200,126,.42)';
  ctx.lineWidth = 1;
  ctx.stroke();

  ctx.fillStyle = '#E8C87E';
  ctx.font = '11px "Noto Serif KR", Georgia, serif';
  ctx.fillText(r.sig, x - w / 2 + 11, top + 10);
  ctx.fillStyle = '#F4ECDD';
  ctx.font = '800 11px Pretendard, "Apple SD Gothic Neo", sans-serif';
  ctx.fillText(nm, x + 6, top + 10.5);

  ctx.font = '700 8.5px Pretendard, "Apple SD Gothic Neo", sans-serif';
  ctx.fillStyle = 'rgba(210,190,152,.82)';
  ctx.fillText(r.name, x, top + 26);
  ctx.restore();
}

function drawRemotePlayer(t, rp) {
  if (!inViewPad(rp.x, rp.y, 90)) return;
  if (rp.dash) {
    ctx.save();
    ctx.globalAlpha = .3;
    ctx.fillStyle = '#8FE3FF';
    ctx.beginPath();
    ctx.ellipse(rp.x - rp.dirX * 14, rp.y - rp.dirY * 14 - 12, 7, 15, 0, 0, TAU);
    ctx.fill();
    ctx.restore();
  }
  drawBoss(t, {
    x: rp.x, y: rp.y, dirX: rp.dirX, dirY: rp.dirY,
    walk: rp.walk, moving: rp.moving, dashT: rp.dash ? 1 : 0
  }, rp.ri, { name: rp.name });
}

function mpProximity() {
  const now = Date.now();
  for (const rp of remotePlayers.values()) {
    const d = Math.hypot(P.x - rp.x, P.y - rp.y);
    if (d > 64) continue;
    if (now - (rp.fxAt || 0) < 7000) continue;
    rp.fxAt = now;
    const hi = Math.random() < .6;
    addFloat((P.x + rp.x) / 2, Math.min(P.y, rp.y) - 56,
      hi ? '✋ 하이파이브!' : '₩1,000 슬쩍!',
      hi ? '#A9EBFF' : '#FFE6A8', 12, -20);
    spawnSpark((P.x + rp.x) / 2, (P.y + rp.y) / 2, hi ? '#8fe3ff' : '#ffd166', 8);
  }
}

/* ==========================================================================
   18-5. UI — 상단 버튼 / 룸 랭킹 패널 / 설정 모달
   ========================================================================== */
function mpShowPanel(on) {
  const p = $('mpPanel');
  if (!p) return;
  p.classList.toggle('on', !!on);
  p.setAttribute('aria-hidden', on ? 'false' : 'true');
}

function mpListHTML() {
  const rows = [];
  const mePing = MP.role === 'guest' ? MP.rtt : 0;
  rows.push({ id: 'me', name: mpName(), life: Math.floor(S.lifetime), cps: Math.floor(cpsIdle()), ri: rankIndex(), ping: mePing, me: true });
  if (MP.role === 'host') {
    for (const rec of MP.conns.values()) {
      rows.push({ id: rec.id, name: rec.name, life: Math.floor(rec.life || 0), cps: Math.floor(rec.cps || 0), ri: rec.ri || 0, ping: rec.ping || 0, me: false });
    }
  } else {
    for (const rp of remotePlayers.values()) {
      rows.push({ id: rp.id, name: rp.name, life: Math.floor(rp.life || 0), cps: Math.floor(rp.cps || 0), ri: rp.ri || 0, ping: rp.ping || 0, me: false });
    }
  }
  rows.sort(function (a, b) { return b.life - a.life; });
  let html = '';
  for (let i = 0; i < rows.length; i++) {
    const r = rows[i];
    const crown = i === 0 ? '👑' : String(i + 1);
    html += '<div class="mp-row' + (r.me ? ' me' : '') + '">' +
      '<span class="mp-rk">' + crown + '</span>' +
      '<div class="mp-rm"><b>' + mpEsc(r.name) + (r.me ? ' <i>나</i>' : '') + '</b>' +
      '<span>' + fmt(r.life) + ' · ' + fmt(r.cps) + '/초' + (r.ping ? ' · ' + r.ping + 'ms' : '') + '</span></div>' +
      '</div>';
  }
  return html;
}

function mpEsc(s) {
  return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) {
    return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
  });
}

function mpRefreshUI() {
  const live = MP.state === 'live' && !!MP.role;
  if (el.mpBtn) {
    el.mpBtn.classList.toggle('on', live);
    const b = el.mpBtn.querySelector('b');
    if (b) b.textContent = live ? String(mpPlayerCount()) : '친구';
  }
  if (el.mpDot) el.mpDot.classList.toggle('on', live);
  const panel = $('mpPanel');
  if (panel) {
    panel.classList.toggle('live', live);
    if (el.mpPanelCode) el.mpPanelCode.textContent = MP.code || '----';
    if (el.mpPanelCount) el.mpPanelCount.textContent = live ? (mpPlayerCount() + '/' + MP_MAX_PLAYERS) : '';
    if (live && el.mpPanelList) el.mpPanelList.innerHTML = mpListHTML();
  }
  const roomList = $('mpRoomList');
  if (roomList) roomList.innerHTML = mpListHTML();
  const roomCount = $('mpRoomCount');
  if (roomCount) roomCount.textContent = mpPlayerCount() + '/' + MP_MAX_PLAYERS;
}

function mpIdleHTML() {
  return '<span class="kicker">MULTIPLAYER · 실시간 룸</span>' +
    '<h2>친구와 같은 뒷골목에서</h2>' +
    '<p class="body">방을 만들면 <b>초대 링크</b>가 생깁니다. 카톡으로 보내면 친구가 같은 지도로 들어와 함께 뛰고, <b>실시간 자산 순위</b>와 <b>선착순 현금</b>을 겨룹니다.</p>' +
    '<label class="name-field mp-namefield"><span>내 보스 닉네임</span>' +
      '<input id="mpNameInput" type="text" maxlength="12" autocomplete="off" placeholder="보스 이름" value="' + mpEsc(S.name || '') + '">' +
    '</label>' +
    '<div class="mp-make"><button class="btn gold" id="mpMakeBtn" type="button">🌐 방 만들기</button></div>' +
    '<div class="mp-or"><i>또는 친구 초대 코드</i></div>' +
    '<div class="mp-joinrow">' +
      '<input id="mpCodeInput" type="text" maxlength="6" inputmode="text" autocapitalize="characters" autocomplete="off" placeholder="4자리 코드">' +
      '<button class="btn ghost" id="mpJoinBtn" type="button">참가</button>' +
    '</div>' +
    '<p class="note">설치 없이 443 포트 보안 연결로 이어집니다. 카톡 인앱 브라우저·LTE에서도 됩니다. 연결이 막히면 혼자 플레이로 그대로 이어집니다.</p>';
}

function mpConnectingHTML() {
  const host = MP.retry === mpHost;
  return '<span class="kicker">MULTIPLAYER</span>' +
    '<h2>' + (host ? '방을 여는 중…' : '친구 방에 들어가는 중…') + '</h2>' +
    '<p class="body">' + (host
      ? '실시간 연결을 열고 있습니다. 곷 번호가 나타납니다.'
      : '친구 코드 <b>' + mpEsc(MP.joinCode || MP.code) + '</b> 방에 연결하고 있습니다.') + '</p>' +
    '<div class="mp-spin"><i></i></div>' +
    '<p class="note" id="mpWaitNote">' + (host ? '보통 1~3초 안에 끝납니다.' : '호스트 응답을 기다리는 중… 호스트가 방을 열면 자동으로 들어갑니다') + '</p>' +
    '<div class="actions"><button class="btn ghost" id="mpCancelBtn" type="button">취소</button></div>';
}

function mpErrorHTML() {
  return '<span class="kicker">MULTIPLAYER</span>' +
    '<h2>' + mpEsc(MP.errTitle) + '</h2>' +
    '<p class="body">' + mpEsc(MP.errBody) + '</p>' +
    '<div class="actions">' +
      '<button class="btn ghost" id="mpSoloBtn" type="button">혼자 하기</button>' +
      '<button class="btn gold" id="mpRetryBtn" type="button">다시 시도</button>' +
    '</div>' +
    '<p class="note">혼자 플레이에서는 모든 기능이 그대로 동작합니다.</p>';
}

function mpRoomHTML() {
  const host = MP.role === 'host';
  return '<span class="kicker">ROOM · 실시간 대전</span>' +
    '<h2>' + (host ? '친구를 기다리는 중' : '친구 방에 접속했습니다') + '</h2>' +
    '<p class="body">' + (host
      ? '아래 초대 링크를 카톡으로 보내면 친구가 이 방으로 들어옵니다.'
      : '같은 지도에서 함께 뛰고 있습니다. 방을 나가도 혼자 플레이는 그대로 이어집니다.') + '</p>' +
    '<div class="mp-codebox"><b>' + mpEsc(MP.code) + '</b><span>방 코드</span></div>' +
    '<label class="name-field mp-namefield"><span>내 보스 닉네임</span>' +
      '<input id="mpNameInput" type="text" maxlength="12" autocomplete="off" value="' + mpEsc(S.name || '') + '">' +
    '</label>' +
    (host
      ? '<div class="mp-share">' +
          '<button class="btn gold" id="mpCopyBtn" type="button">초대 링크 복사</button>' +
          '<button class="btn ghost" id="mpShareBtn" type="button">카톡으로 보내기</button>' +
        '</div>'
      : '') +
    '<div class="mp-roomlist">' +
      '<div class="mp-rl-head"><span>접속 중</span><b id="mpRoomCount">' + mpPlayerCount() + '/' + MP_MAX_PLAYERS + '</b></div>' +
      '<div id="mpRoomList">' + mpListHTML() + '</div>' +
    '</div>' +
    '<div class="mp-hint">길거리에 뜨는 <b>선착순 현금 · VIP</b>를 친구보다 먼저 챙기고, 오른쪽 순위표에서 자산 1위를 노리세요.</div>' +
    '<div class="actions">' +
      '<button class="btn ghost" id="mpDialogClose" type="button">닫기</button>' +
      '<button class="btn crimson" id="mpLeaveBtn" type="button">방 나가기</button>' +
    '</div>';
}

function mpDialogHTML() {
  if (MP.state === 'error') return mpErrorHTML();
  if (MP.state === 'connecting') return mpConnectingHTML();
  if (MP.state === 'live' && MP.role) return mpRoomHTML();
  return mpIdleHTML();
}

function mpRenderDialog() {
  if (!modalOpen) { MP.dialogOpen = false; return; }
  const sheet = el.modalRoot.querySelector('.sheet-modal.mp-modal');
  if (!sheet) { MP.dialogOpen = false; return; }
  sheet.innerHTML = mpDialogHTML();
  mpBindDialog(sheet);
}

function mpBindDialog(sheet) {
  const makeBtn = sheet.querySelector('#mpMakeBtn');
  if (makeBtn) makeBtn.addEventListener('click', () => {
    const inp = sheet.querySelector('#mpNameInput');
    if (inp) mpSetName(inp.value);
    mpHost();
  });

  const joinBtn = sheet.querySelector('#mpJoinBtn');
  const codeInput = sheet.querySelector('#mpCodeInput');
  const doJoin = () => mpJoin(codeInput ? codeInput.value : '');
  if (joinBtn) joinBtn.addEventListener('click', doJoin);
  if (codeInput) {
    codeInput.addEventListener('keydown', (e) => { if (e.key === 'Enter') { e.preventDefault(); doJoin(); } });
    codeInput.addEventListener('input', () => {
      codeInput.value = codeInput.value.toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 6);
    });
  }

  const nameInput = sheet.querySelector('#mpNameInput');
  if (nameInput) {
    nameInput.addEventListener('change', () => mpSetName(nameInput.value));
    nameInput.addEventListener('blur', () => mpSetName(nameInput.value));
  }

  const cancelBtn = sheet.querySelector('#mpCancelBtn');
  if (cancelBtn) cancelBtn.addEventListener('click', () => {
    MP.state = 'idle';
    MP.role = null;
    MP.code = '';
    MP.joinCode = '';
    MP.conns.clear();
    MP.netUp = 0;
    mpNetClose();
    mpRenderDialog();
  });

  const retryBtn = sheet.querySelector('#mpRetryBtn');
  if (retryBtn) retryBtn.addEventListener('click', () => {
    const fn = MP.retry;
    MP.state = 'idle';
    if (fn) fn(); else { MP.state = 'idle'; mpRenderDialog(); }
  });

  const soloBtn = sheet.querySelector('#mpSoloBtn');
  if (soloBtn) soloBtn.addEventListener('click', () => { MP.state = 'idle'; closeModal(); });

  const copyBtn = sheet.querySelector('#mpCopyBtn');
  if (copyBtn) copyBtn.addEventListener('click', mpCopyInvite);

  const shareBtn = sheet.querySelector('#mpShareBtn');
  if (shareBtn) shareBtn.addEventListener('click', mpShareInvite);

  const leaveBtn = sheet.querySelector('#mpLeaveBtn');
  if (leaveBtn) leaveBtn.addEventListener('click', () => { mpLeave(false); closeModal(); });

  const closeBtn = sheet.querySelector('#mpDialogClose');
  if (closeBtn) closeBtn.addEventListener('click', closeModal);
}

function mpSetName(v) {
  const name = String(v || '').trim().slice(0, 12);
  if (!name) return;
  S.name = name;
  const bn = $('bossName');
  if (bn) bn.value = name;
  const cp = $('cpName');
  if (cp) cp.textContent = name;
  saveNow(true);
  if (MP.role) mpSend({ t: 'hi', name: mpName(), ri: rankIndex() });
}

function mpOpenDialog() {
  if (modalOpen) return;
  MP.dialogOpen = true;
  const sheet = openModal(mpDialogHTML());
  sheet.classList.add('mp-modal');
  mpBindDialog(sheet);
  mpRefreshUI();
}

async function mpCopyInvite() {
  if (!MP.code) return;
  const url = mpInviteURL();
  const text = '🕶️ BLACK SYNDICATE에서 한판 어때?\n같은 뒷골목에서 같이 뛰고 자산 순위 겨루자\n' + url;
  let ok = false;
  try {
    if (navigator.clipboard && navigator.clipboard.writeText) {
      await navigator.clipboard.writeText(url);
      ok = true;
    }
  } catch (e) { ok = false; }
  if (!ok) ok = fallbackCopy(url);
  toast(ok ? '초대 링크를 복사했습니다' : '초대 링크', ok ? '카톡에 붙여넣어 보내세요' : url, ok ? 'gold' : null, ok ? 3000 : 6000);
  if (!ok && navigator.share) {
    try { await navigator.share({ title: 'BLACK SYNDICATE', text: text, url: url }); } catch (e) {}
  }
}

async function mpShareInvite() {
  if (!MP.code) return;
  const url = mpInviteURL();
  const text = '🕶️ BLACK SYNDICATE에서 한판 어때?\n같은 뒷골목에서 같이 뛰고 자산 순위 겨루자\n' + url;
  if (navigator.share) {
    try { await navigator.share({ title: 'BLACK SYNDICATE', text: '같은 뒷골목에서 같이 뛰고 자산 순위 겨루자', url: url }); return; }
    catch (e) { if (e && e.name === 'AbortError') return; }
  }
  await mpCopyInvite();
}

function mpBindPanel() {
  const toggle = $('mpPanelToggle');
  if (toggle) toggle.addEventListener('click', () => {
    const p = $('mpPanel');
    if (p) p.classList.toggle('min');
  });
  const inv = $('mpPanelInvite');
  if (inv) inv.addEventListener('click', mpCopyInvite);
  const room = $('mpPanelRoom');
  if (room) room.addEventListener('click', mpOpenDialog);
}

/* --- 메인 루프 --- */
let lastFrame = 0;
function loop(now) {
  if (!lastFrame) lastFrame = now;
  const dt = Math.min(0.05, Math.max(0.001, (now - lastFrame) / 1000));
  lastFrame = now;
  try {
    update(dt, now / 1000);
    render(now);
  } catch (err) {
    console.error(err);
    if (window.__BS_ERRS) window.__BS_ERRS.push('loop: ' + String((err && err.message) || err));
  }
  requestAnimationFrame(loop);
}

function boot() {
  buildSolids();
  buildBackground();
  buildSprites();
  resize();
  bindUI();
  buildBizRows();

  /* 오프라인 금고 적립 */
  if (AWAY_AT_BOOT > 60) {
    for (let i = 0; i < BUILDINGS.length; i++) {
      if (S.biz[i] > 0) {
        const cap = bizCps(i) * VAULT_CAP;
        S.vault[i] = Math.min(cap, S.vault[i] + bizCps(i) * VAULT_RATE * AWAY_AT_BOOT);
      }
    }
  }
  const pendingGain = (S.intro && AWAY_AT_BOOT > 180 && S.savedCps > 0)
    ? Math.floor(S.savedCps * Math.min(AWAY_AT_BOOT, OFFLINE_CAP) * OFFLINE_RATE)
    : 0;

  P.x = S.px; P.y = S.py;
  P.ammo = gunDef().ammo;
  P.hp = P.hpMax;
  initRivals();
  syncCrew(true);
  computeCamera(true);
  updateHUD();
  updateBizRows();
  updateCard();
  updateDistrict();
  updateArmory();
  updateCrewSheet();

  el.saveState.innerHTML = '<i></i>자동 저장 켜짐';
  el.loading.classList.add('done');

  requestAnimationFrame(loop);
  setInterval(() => saveNow(true), 6000);
  setInterval(() => { if (!feverOn()) updateHUD(); }, 600);
  setInterval(mpNetTick, MP_STEP_MS);

  if (MP.pendingRoom) {
    setTimeout(() => {
      if (modalOpen) return;
      mpOpenDialog();
      mpJoin(MP.pendingRoom);
    }, 500);
  } else if (!S.intro) {
    setTimeout(showIntro, 420);
  } else if (pendingGain > 0) {
    setTimeout(() => showOffline(pendingGain, AWAY_AT_BOOT), 420);
  } else {
    setTimeout(() => { if (!modalOpen) toast('다시 오셨군요, 보스님', '도시는 그대로입니다', null, 2000); }, 600);
  }

  /* 방을 만들다 앱을 벗어났던 경우: 같은 방 코드로 조용히 다시 엽니다 */
  if (!MP.pendingRoom) {
    const saved = mpReadRoom();
    if (saved && saved.r === 'host') {
      setTimeout(function () {
        if (MP.role || MP.state !== 'idle') return;
        MP.quiet = true;
        mpHost(saved.c);
      }, 1200);
    }
  }

  /* 앱 전환·잠금·네트워크 복귀 시 자동 재접속 */
  document.addEventListener('visibilitychange', function () { if (!document.hidden) mpResume(); });
  window.addEventListener('focus', function () { mpResume(); });
  window.addEventListener('online', function () { mpResume(); });
  window.addEventListener('pageshow', function (e) { if (e && e.persisted) mpResume(); });

  /* 테스트/디버그 훅 */
  window.__BS = {
    S: S, P: P, cam: cam, buildings: BUILDINGS, vips: vips, cops: cops, pickups: pickups,
    npcs: npcs, bullets: bullets, drops: drops, camps: RIVAL_CAMPS, guns: GUNS, sfx: SFX,
    player: () => ({ x: P.x, y: P.y, camX: cam.x, camY: cam.y, zoom: zoom, hp: P.hp, ammo: P.ammo, down: P.downT, gun: gunDef().id }),
    collect: collectVault,
    goTo: goTo,
    addCash: addCash,
    buy: buyBiz,
    wanted: wantedLevel,
    spawnVip: spawnVip,
    spawnPickup: spawnPickup,
    combat: {
      fire: () => { firing = true; tryFire(); firing = false; return bullets.length; },
      hold: (on) => { firing = !!on; },
      aim: (x, y) => { mouseX = x; mouseY = y; mouseAimT = 1.6; },
      reload: startReload,
      hitAll: (dmg) => { for (const n of npcs.slice()) if (n.st !== 2) hitRival(n, dmg || 50, 0, true); },
      nearest: (d) => { const n = nearestRival(P.x, P.y, d || 600); return n ? { id: n.id, x: Math.round(n.x), y: Math.round(n.y), hp: n.hp, st: n.st } : null; },
      state: () => npcs.map(n => ({ id: n.id, x: Math.round(n.x), y: Math.round(n.y), hp: Math.round(n.hp), st: n.st, tier: n.tier })),
      drops: () => drops.map(d => ({ x: Math.round(d.x), y: Math.round(d.y), val: d.val, kind: d.kind })),
      bulletCount: () => bullets.length,
      damage: (d) => damagePlayer(d || 20, P.x, P.y),
      warp: (x, y) => { P.x = x; P.y = y; computeCamera(true); },
      respawn: respawnPlayer,
      gunLv: () => S.gunLv
    },
    ready: true,
    crew: {
      allies: allies,
      count: crewCount,
      hire: hireCrew,
      up: upgradeCrew,
      stats: crewStats,
      list: () => allies.map(a => ({ role: a.role, idx: a.idx, lv: crewLv(a.role, a.idx), x: Math.round(a.x), y: Math.round(a.y), target: a.target })),
      snap: () => syncCrew(true),
      earn: () => S.crewEarned || 0
    },
    mp: {
      state: () => MP.state,
      role: () => MP.role,
      code: () => MP.code,
      room: () => MP.code,
      host: mpHost,
      join: mpJoin,
      leave: mpLeave,
      resume: mpResume,
      channel: () => mpChannel(MP.code),
      relays: () => Array.from(MP.relays.values()).map(r => ({ id: r.id, ok: !!r.ok, ws: !!r.ws, tries: r.tries })),
      conns: () => Array.from(MP.conns.values()).map(r => ({ id: r.id, name: r.name, x: Math.round(r.x), y: Math.round(r.y), ri: r.ri, ping: r.ping, last: r.last })),
      send: mpPub,
      remote: () => Array.from(remotePlayers.values()).map(r => ({ id: r.id, name: r.name, x: Math.round(r.x), y: Math.round(r.y), ri: r.ri, ping: r.ping })),
      count: () => remotePlayers.size,
      race: () => racePickups.map(r => ({ id: r.id, x: r.x, y: r.y, val: r.val, taken: r.taken })),
      fake: (id, name, x, y, ri) => { mpApplyStates([{ id: id || 'fake1', name: name || '테스트', ri: ri == null ? 2 : ri, life: 120000, cps: 3400, x: x == null ? P.x + 60 : x, y: y == null ? P.y : y, dx: 1, dy: 0, walk: 0, mov: 1, ping: 24 }]); return remotePlayers.size; },
      open: mpOpenDialog,
      rtt: () => MP.rtt
    },
    errs: window.__BS_ERRS || []
  };
  if (/(^|[?&])test=1(&|$)/.test(location.search)) {
    window.__BS._t = { mpHandleMsg: mpHandleMsg, mpGuestWelcome: mpGuestWelcome, mpHostHello: mpHostHello, mpApplyStates: mpApplyStates, mpAddRace: mpAddRace, mpRaceTick: mpRaceTick, mpCollectRace: mpCollectRace, mpChannel: mpChannel, MP: MP, remotePlayers: remotePlayers, racePickups: racePickups };
  }
}

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', boot);
} else {
  boot();
}
