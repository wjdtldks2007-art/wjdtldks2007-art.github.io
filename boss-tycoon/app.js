/* ==========================================================================
   BLACK SYNDICATE — 뒷골목 보스 키우기
   SIAN STUDIO · Web Game 05
   순수 바닐라 JS · localStorage 저장 · 서버 없음
   ========================================================================== */
'use strict';

const SAVE_KEY = 'blackSyndicate.save.v1';
const GROWTH = 1.14;          // 사업장 레벨당 가격 상승
const MS_STEP = 25;           // 25레벨마다 확장 보너스
const TAP_BASE = 100;
const TAP_STEP = 90;
const TAP_UP_COST = 1500;
const TAP_UP_GROWTH = 1.18;
const FEVER_MS = 8000;
const FEVER_PER_TAP = 4.5;
const OFFLINE_CAP = 8 * 3600; // 8시간
const OFFLINE_RATE = 0.55;
const PRESTIGE_REQ = 8000000;
const PRESTIGE_BONUS = 0.35;
const BOOT_TS = Date.now();

const RANKS = [
  { name: '뒷골목 심부름꾼',       en: 'STREET RUNNER',      sig: '♠', at: 0,           mult: 1.00 },
  { name: '구역 행동대장',         en: 'BLOCK CAPTAIN',      sig: '♣', at: 5000,        mult: 1.15 },
  { name: '사설 카지노 오너',      en: 'CASINO OWNER',       sig: '♦', at: 60000,       mult: 1.35 },
  { name: '밤의 대부',             en: 'THE GODFATHER',      sig: '♥', at: 800000,      mult: 1.60 },
  { name: '도시의 황제',           en: 'CITY EMPEROR',       sig: '♛', at: 12000000,    mult: 1.90 },
  { name: '글로벌 신디케이트 회장', en: 'SYNDICATE CHAIRMAN', sig: '♚', at: 200000000,   mult: 2.30 },
  { name: '밤의 전설',             en: 'LEGEND OF THE NIGHT',sig: '★', at: 5000000000,  mult: 3.00 }
];

const BIZ = [
  { name: '심야 불법 오락실',      desc: '동전 하나로 시작하는 밤의 온상',   base: 2.5,    cost: 1000 },
  { name: '비밀 VIP 바',           desc: '뒷문 암호를 아는 손님만',           base: 14,     cost: 7500 },
  { name: '현금 세탁소',           desc: '깨끗한 돈으로 갈아 드립니다',       base: 78,     cost: 52000 },
  { name: '사설 카지노',           desc: '룰렛은 언제나 주인 편',             base: 420,    cost: 380000 },
  { name: '카지노 호텔',           desc: '층마다 다른 이름의 금고',           base: 2400,   cost: 2900000 },
  { name: '해상 밀수 루트',        desc: '새벽 두 시, 부두에서',              base: 14000,  cost: 24000000 },
  { name: '다국적 페이퍼 컴퍼니',  desc: '본사는 아무도 없는 섬',             base: 82000,  cost: 190000000 },
  { name: '달 뒷면 카지노',        desc: '중력도 세금도 없는 테이블',         base: 700000, cost: 420000000 }
];

const EVENTS = [
  {
    id: 'raid', tag: 'POLICE RAID', sig: '⚖', title: '단속반이 골목을 뒤집니다',
    body: '야간 단속이 시작됐습니다. 금고가 열리기 전에 손을 써야 합니다.',
    choices: [
      {
        label: '뒷돈 봉투를 건넨다',
        hint: () => `현금 ${pct(cashPct(0.12))} 소모 · 90초간 수익 +40%`,
        apply() { payPct(0.12); buff(1.4, 90); return { msg: '단속이 조용히 넘어갔습니다 · 90초간 수익 +40%', kind: 'good' }; }
      },
      {
        label: '조직을 잠적시킨다', safe: true,
        hint: () => '45초간 수익 −45% · 현금 손실 없음',
        apply() { buff(0.55, 45); return { msg: '조직이 숨었습니다 · 45초간 수익 −45%', kind: 'bad' }; }
      }
    ],
    auto: 1
  },
  {
    id: 'rival', tag: 'RIVAL ATTACK', sig: '♣', title: '동쪽 구역 라이벌이 금고를 노립니다',
    body: '연락이 왔습니다. 오늘 밤 안으로 결판을 보자고 합니다.',
    choices: [
      {
        label: '조직원을 총동원한다',
        hint: () => `현금 ${pct(cashPct(0.09))} 소모 · 3분간 수익 +35%`,
        apply() { payPct(0.09); buff(1.35, 180); return { msg: '라이벌을 밀어냈습니다 · 3분간 수익 +35%', kind: 'good' }; }
      },
      {
        label: '정면으로 맞불을 놓는다', safe: true,
        hint: () => '60% 확률 격퇴 · 실패 시 현금 6% 손실',
        apply() {
          if (Math.random() < 0.6) { addCash(Math.max(cpsIdle() * 180, S.cash * 0.08)); return { msg: '격퇴 성공! 상대 금고를 털었습니다', kind: 'good' }; }
          payPct(0.06); return { msg: '밀렸습니다 · 현금 6% 손실', kind: 'bad' };
        }
      }
    ],
    auto: 0
  },
  {
    id: 'vip', tag: 'VIP VISIT', sig: '♦', title: '해외 큰손이 VIP 테이블을 찾았습니다',
    body: '이름을 밝히지 않은 손님이 지하 라운지로 내려왔습니다. 판을 키울 기회입니다.',
    choices: [
      {
        label: 'VIP 테이블을 개방한다',
        hint: () => `현금 ${pct(cashPct(0.08))} 소모 · 즉시 5분치 수익`,
        apply() {
          payPct(0.08);
          const gain = Math.max(cpsIdle() * 300, S.cash * 0.10);
          addCash(gain);
          return { msg: `큰손이 떠났습니다 · ${fmt(gain)} 회수`, kind: 'good' };
        }
      },
      {
        label: '평소처럼 응대한다', safe: true,
        hint: () => '즉시 60초치 수익',
        apply() { const g = Math.max(cpsIdle() * 60, S.cash * 0.02); addCash(g); return { msg: `테이블 수익 ${fmt(g)}`, kind: 'good' }; }
      }
    ],
    auto: 0
  },
  {
    id: 'deal', tag: 'BLACK DEAL', sig: '♠', title: '이름 없는 컨테이너가 도착했습니다',
    body: '부두에서 연락이 왔습니다. 서류는 없고, 선금만 먼저 달라고 합니다.',
    choices: [
      {
        label: '컨테이너를 인수한다',
        hint: () => `현금 ${pct(cashPct(0.20))} 소모 · 50% 대박 / 50% 손실`,
        apply() {
          payPct(0.20);
          if (Math.random() < 0.5) { const g = Math.max(cpsIdle() * 600, 5000); addCash(g); return { msg: `대박입니다 · ${fmt(g)} 회수`, kind: 'good' }; }
          return { msg: '빈 컨테이너였습니다 · 선금만 날렸습니다', kind: 'bad' };
        }
      },
      {
        label: '되돌려 보낸다', safe: true,
        hint: () => '현금 2% 위로금',
        apply() { addCash(Math.max(S.cash * 0.02, 300)); return { msg: '깔끔하게 정리했습니다', kind: 'good' }; }
      }
    ],
    auto: 1
  }
];

/* ------------------------------------------------------------------ 상태 */
function defaultState() {
  return {
    v: 1,
    name: '정시안',
    cash: 100,
    tapLv: 0,
    biz: BIZ.map(() => 0),
    lifetime: 100,
    runEarned: 0,
    cities: 0,
    taps: 0,
    fevers: 0,
    combo: 0,
    lastTap: 0,
    fever: 0,
    feverUntil: 0,
    buffs: [],
    intro: false,
    lastSeen: 0,
    savedCps: 0,
    createdAt: Date.now()
  };
}

function num(v, fallback) {
  return (typeof v === 'number' && isFinite(v)) ? v : fallback;
}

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
  out.lifetime = Math.max(100, num(s.lifetime, d.lifetime));
  out.runEarned = Math.max(0, num(s.runEarned, 0));
  out.cities = Math.max(0, Math.floor(num(s.cities, 0)));
  out.taps = Math.max(0, Math.floor(num(s.taps, 0)));
  out.fevers = Math.max(0, Math.floor(num(s.fevers, 0)));
  out.fever = Math.min(100, Math.max(0, num(s.fever, 0)));
  out.feverUntil = num(s.feverUntil, 0);
  out.combo = 0;
  out.lastTap = 0;
  out.biz = BIZ.map((_, i) => Math.max(0, Math.floor(num(s.biz && s.biz[i], 0))));
  out.buffs = Array.isArray(s.buffs)
    ? s.buffs.filter(b => b && typeof b.mult === 'number' && b.until > Date.now()).slice(0, 12)
    : [];
  out.intro = !!s.intro;
  out.lastSeen = num(s.lastSeen, 0);
  out.savedCps = Math.max(0, num(s.savedCps, 0));
  return out;
}

const S = loadState();
const AWAY_AT_BOOT = Math.max(0, (BOOT_TS - (S.lastSeen || BOOT_TS)) / 1000);

/* ---------------------------------------------------------------- 숫자/시간 */
function trimNum(v, d) {
  return v.toFixed(d).replace(/\.0+$/, '').replace(/(\.\d*[1-9])0+$/, '$1');
}

function fmt(n) {
  n = Math.max(0, Number(n) || 0);
  if (n < 1000) return '₩' + Math.floor(n).toLocaleString('ko-KR');
  if (n < 10000) return '₩' + Math.floor(n).toLocaleString('ko-KR');
  const units = [[1e16, '경'], [1e12, '조'], [1e8, '억'], [1e4, '만']];
  for (const [v, label] of units) {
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

function fmtNoWon(n) {
  const s = fmt(n);
  return s.replace(/^₩\u2009?/, '');
}

function fmtExact(n) {
  return '₩\u2009' + Math.floor(Math.max(0, n)).toLocaleString('ko-KR');
}

function pct(n) { return fmtExact(n); }

function pctOfCash(p) { return Math.max(0, Math.floor(S.cash * p)); }
function cashPct(p) { return pctOfCash(p); }

function duration(sec) {
  sec = Math.max(0, Math.floor(sec));
  const h = Math.floor(sec / 3600);
  const m = Math.floor((sec % 3600) / 60);
  if (h > 0) return `${h}시간 ${m}분`;
  if (m > 0) return `${m}분`;
  return `${sec}초`;
}

/* ---------------------------------------------------------------- 계산 */
function bizMilestone(lv) { return Math.pow(2, Math.floor(lv / MS_STEP)); }
function bizCps(i) {
  const lv = S.biz[i];
  if (!lv) return 0;
  return BIZ[i].base * lv * bizMilestone(lv);
}
function cpsBase() {
  let t = 0;
  for (let i = 0; i < BIZ.length; i++) t += bizCps(i);
  return t;
}
function buffMult() {
  let m = 1;
  const now = Date.now();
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
function cpsNow() {
  return cpsBase() * rankMult() * prestigeMult() * buffMult() * (feverOn() ? 2 : 1);
}
function cpsIdle() { return cpsBase() * rankMult() * prestigeMult(); }
function comboMult() { return 1 + Math.min(S.combo, 50) * 0.02; }
function tapValue() {
  return (TAP_BASE + S.tapLv * TAP_STEP) * comboMult() * rankMult() * prestigeMult() * buffMult() * (feverOn() ? 3 : 1);
}
function tapUpCost() { return Math.floor(TAP_UP_COST * Math.pow(TAP_UP_GROWTH, S.tapLv)); }

function costFor(i, count) {
  if (count <= 0) return 0;
  const first = BIZ[i].cost * Math.pow(GROWTH, S.biz[i]);
  return first * (Math.pow(GROWTH, count) - 1) / (GROWTH - 1);
}

function maxAffordable(i) {
  const first = BIZ[i].cost * Math.pow(GROWTH, S.biz[i]);
  if (S.cash < first) return 0;
  let n = Math.floor(Math.log(1 + (S.cash * (GROWTH - 1)) / first) / Math.log(GROWTH));
  n = Math.max(0, Math.min(n, 5000));
  while (n > 0 && costFor(i, n) > S.cash) n--;
  while (n < 5000 && costFor(i, n + 1) <= S.cash) n++;
  return n;
}

/* ---------------------------------------------------------------- DOM */
const $ = (id) => document.getElementById(id);
const el = {
  cash: $('cash'), cps: $('cps'),
  hudSig: $('hudSig'), hudRankName: $('hudRankName'),
  rankSig: $('rankSig'), rankName: $('rankName'), rankBar: $('rankBar'),
  rankNext: $('rankNext'), rankMult: $('rankMult'),
  tapBtn: $('tapBtn'), tapStage: $('tapStage'), floatLayer: $('floatLayer'),
  comboBadge: $('comboBadge'), comboVal: $('comboVal'),
  feverTxt: $('feverTxt'), feverBar: $('feverBar'),
  tapLv: $('tapLv'), tapPower: $('tapPower'), tapUpgrade: $('tapUpgrade'), tapUpgradeCost: $('tapUpgradeCost'),
  bizList: $('bizList'), bizOwned: $('bizOwned'), bizTotalCps: $('bizTotalCps'),
  cpSig: $('cpSig'), cpRank: $('cpRank'), cpAssets: $('cpAssets'), cpCps: $('cpCps'),
  cpCities: $('cpCities'), cpName: $('cpName'), cpWm: $('cpWm'), bossName: $('bossName'),
  cityCount: $('cityCount'), permMult: $('permMult'), pzGain: $('pzGain'),
  pzBar: $('pzBar'), pzNeed: $('pzNeed'), prestigeBtn: $('prestigeBtn'),
  saveCard: $('saveCard'), shareLink: $('shareLink'), resetBtn: $('resetBtn'),
  saveState: $('saveState'), feedList: $('feedList'),
  modalRoot: $('modalRoot'), toastWrap: $('toastWrap')
};

let rankSeen = rankIndex();
let buyMode = 1;
let modalOpen = false;
let pendingRankUp = false;
let introPending = null;
let eventTimer = null;
let eventDeadline = 0;

/* ---------------------------------------------------------------- 저장 */
let saveTick = 0;
function saveNow(silent) {
  try {
    S.lastSeen = Date.now();
    S.savedCps = cpsIdle();
    localStorage.setItem(SAVE_KEY, JSON.stringify(S));
    if (!silent) {
      const d = new Date();
      const hh = String(d.getHours()).padStart(2, '0');
      const mm = String(d.getMinutes()).padStart(2, '0');
      el.saveState.innerHTML = `<i></i>자동 저장됨 · ${hh}:${mm}`;
    }
  } catch (e) {
    el.saveState.innerHTML = '<i style="background:#E05A46"></i>저장 공간을 쓸 수 없습니다';
  }
}

function scheduleSave() {
  if (++saveTick % 25 === 0) saveNow(false); // 약 5초
}

/* ---------------------------------------------------------------- 토스트 */
function toast(msg, opts) {
  opts = opts || {};
  const t = document.createElement('div');
  t.className = 'toast ' + (opts.kind === 'bad' ? 'crimson' : '');
  t.innerHTML = msg + (opts.sub ? `<small>${opts.sub}</small>` : '');
  el.toastWrap.appendChild(t);
  while (el.toastWrap.children.length > 3) el.toastWrap.firstChild.remove();
  setTimeout(() => {
    t.classList.add('out');
    setTimeout(() => t.remove(), 320);
  }, opts.ms || 2600);
}

/* ---------------------------------------------------------------- 모달 */
function buildModal(inner, opts) {
  opts = opts || {};
  const root = el.modalRoot;
  root.innerHTML = `<div class="modal-back"></div><div class="sheet">${inner}</div>`;
  root.classList.add('open');
  document.body.style.overflow = 'hidden';
  modalOpen = true;
  const sheet = root.querySelector('.sheet');
  if (opts.backClosable !== false) {
    root.querySelector('.modal-back').addEventListener('click', () => {
      if (opts.onBack) opts.onBack(); else closeModal();
    });
  }
  return sheet;
}

function closeModal() {
  el.modalRoot.classList.remove('open');
  el.modalRoot.innerHTML = '';
  document.body.style.overflow = '';
  modalOpen = false;
  if (eventTimer) { clearInterval(eventTimer); eventTimer = null; }
  if (pendingRankUp) {
    pendingRankUp = false;
    setTimeout(showRankUp, 380);
  } else if (introPending) {
    const fn = introPending;
    introPending = null;
    setTimeout(fn, 260);
  }
}

/* ---------------------------------------------------------------- 수입 */
function addCash(amount) {
  amount = Math.max(0, amount || 0);
  if (!amount) return;
  S.cash += amount;
  S.runEarned += amount;
  S.lifetime += amount;
}

function payPct(p) {
  const amount = Math.min(S.cash, Math.floor(S.cash * p));
  S.cash -= amount;
  return amount;
}

function buff(mult, seconds) {
  S.buffs.push({ mult: mult, until: Date.now() + seconds * 1000 });
  S.buffs = S.buffs.filter(b => b.until > Date.now()).slice(-12);
}

function startFever() {
  S.feverUntil = Date.now() + FEVER_MS;
  S.fever = 0;
  S.fevers++;
  document.body.classList.add('fever');
  toast('🔥 FEVER TIME', { sub: '8초간 탭 수익 ×3 · 초당 수익 ×2', ms: 2200 });
}

/* ---------------------------------------------------------------- 탭 */
function spawnFloat(clientX, clientY, gain, crit) {
  const r = el.tapStage.getBoundingClientRect();
  const x = (clientX != null ? clientX : r.left + r.width / 2) - r.left;
  const y = (clientY != null ? clientY : r.top + r.height / 2) - r.top;
  const s = document.createElement('span');
  s.className = 'ftxt' + (crit ? ' crit' : '');
  s.textContent = (crit ? 'CRIT +' : '+') + fmtNoWon(gain);
  s.style.left = Math.max(40, Math.min(r.width - 40, x + (Math.random() * 56 - 28))) + 'px';
  s.style.top = (y - 14) + 'px';
  el.floatLayer.appendChild(s);
  setTimeout(() => s.remove(), 1000);
}

function doTap(ev) {
  const now = Date.now();
  if (now - S.lastTap > 1400) S.combo = 0;
  S.combo = Math.min(50, S.combo + 1);
  S.lastTap = now;
  S.taps++;

  const crit = Math.random() < 0.08;
  let gain = tapValue();
  if (crit) gain *= 5;
  addCash(gain);

  if (!feverOn()) {
    S.fever = Math.min(100, S.fever + FEVER_PER_TAP);
    if (S.fever >= 100) startFever();
  }

  spawnFloat(ev.clientX, ev.clientY, gain, crit);
  el.tapBtn.classList.remove('hit');
  void el.tapBtn.offsetWidth;
  el.tapBtn.classList.add('hit');
  if (S.combo >= 3) el.comboBadge.classList.add('show');

  if (navigator.vibrate && crit) { try { navigator.vibrate(12); } catch (e) {} }
  updateGlance();
}

el.tapBtn.addEventListener('pointerdown', (e) => {
  e.preventDefault();
  doTap(e);
});
el.tapBtn.addEventListener('contextmenu', (e) => e.preventDefault());

/* ---------------------------------------------------------------- 사업장 */
function buildBizRows() {
  el.bizList.innerHTML = BIX_HTML();
  function BIX_HTML() {
    return BIZ.map((b, i) => `
      <div class="biz" data-i="${i}">
        <div class="biz-ico">${String(i + 1).padStart(2, '0')}</div>
        <div class="biz-main">
          <div class="biz-top">
            <span class="biz-name">${b.name}</span>
            <span class="biz-lv zero">Lv.0</span>
          </div>
          <div class="biz-desc">${b.desc}</div>
          <div class="biz-rate">
            <span class="rate"><b class="r-cps">₩0</b> /초</span>
            <span class="ms">확장까지 25Lv</span>
          </div>
        </div>
        <button class="buy" type="button"><small>구매</small><b class="r-cost">₩0</b></button>
      </div>`).join('');
  }
}

function updateBiz() {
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
      ms.textContent = `확장 보너스 ×${bizMilestone(lv)}`;
      ms.classList.add('hot');
    } else {
      ms.textContent = lv >= MS_STEP
        ? `×${bizMilestone(lv)} · ${next - lv}Lv 뒤 확장`
        : `확장까지 ${next - lv}Lv`;
      ms.classList.remove('hot');
    }

    const count = buyMode === 'max' ? maxAffordable(i) : buyMode;
    const cost = costFor(i, count);
    const btn = row.querySelector('.buy');
    const key = buyMode + ':' + count + ':' + Math.floor(cost);
    if (btn.dataset.k !== key) {
      btn.dataset.k = key;
      if (count <= 0) {
        btn.innerHTML = `<small>${buyMode === 'max' ? 'MAX' : '구매'}</small><b style="font-size:10px">자금 부족</b>`;
      } else {
        btn.innerHTML = `<small>${buyMode === 'max' ? `MAX ×${count}` : `구매 ×${count}`}</small><b>${fmt(cost)}</b>`;
      }
      btn.title = count > 0 ? `${count}레벨 · ${fmtExact(cost)}` : '자금 부족';
    }
    btn.disabled = count <= 0 || cost > S.cash;

    row.classList.toggle('owned', lv > 0);
    row.classList.toggle('locked', lv === 0 && cost > S.cash * 4);
    row.classList.toggle('afford', count > 0 && cost <= S.cash);
  }
  el.bizOwned.textContent = owned;
  el.bizTotalCps.textContent = fmt(cpsBase() * rankMult() * prestigeMult());
}

function buyBiz(i) {
  const count = buyMode === 'max' ? maxAffordable(i) : buyMode;
  if (count <= 0) return;
  const cost = costFor(i, count);
  if (cost > S.cash) return;
  const before = S.biz[i];
  S.cash -= cost;
  S.biz[i] = before + count;

  const msBefore = Math.floor(before / MS_STEP);
  const msAfter = Math.floor(S.biz[i] / MS_STEP);
  if (msAfter > msBefore) {
    toast(`「${BIZ[i].name}」 확장 보너스 ×${bizMilestone(S.biz[i])}`, { sub: '해당 사업장 수익이 두 배가 됩니다' });
  } else {
    toast(`「${BIZ[i].name}」 Lv.${S.biz[i].toLocaleString('ko-KR')}`, { sub: `${fmt(bizCps(i) * rankMult() * prestigeMult())}/초 생산`, ms: 1500 });
  }
  updateBiz();
  updateGlance();
  saveNow(true);
}

el.bizList.addEventListener('click', (e) => {
  const row = e.target.closest('.biz');
  if (!row) return;
  buyBiz(Number(row.dataset.i));
});

document.querySelectorAll('.bm').forEach(btn => {
  btn.addEventListener('click', () => {
    document.querySelectorAll('.bm').forEach(b => b.classList.remove('on'));
    btn.classList.add('on');
    buyMode = btn.dataset.buy === 'max' ? 'max' : Number(btn.dataset.buy);
    updateBiz();
  });
});

/* ---------------------------------------------------------------- 탭 업그레이드 */
el.tapUpgrade.addEventListener('click', () => {
  const cost = tapUpCost();
  if (S.cash < cost) return;
  S.cash -= cost;
  S.tapLv++;
  toast(`타격력 Lv.${S.tapLv}`, { sub: `탭 1회 ${fmt(TAP_BASE + S.tapLv * TAP_STEP)}`, ms: 1600 });
  updateGlance();
  saveNow(true);
});

/* ---------------------------------------------------------------- 등급 */
function updateRank() {
  const idx = rankIndex();
  const r = RANKS[idx];
  const nx = RANKS[idx + 1];
  el.rankSig.textContent = r.sig;
  el.hudSig.textContent = r.sig;
  el.rankName.textContent = r.name;
  el.hudRankName.textContent = r.name;
  el.rankMult.textContent = '×' + r.mult.toFixed(2);
  el.cpSig.textContent = r.sig;
  el.cpRank.textContent = r.name;

  if (nx) {
    const span = Math.max(1, nx.at - r.at);
    const p = Math.max(0, Math.min(1, (S.lifetime - r.at) / span));
    el.rankBar.style.width = (p * 100).toFixed(1) + '%';
    el.rankNext.textContent = `${nx.name}까지 ${fmt(nx.at - S.lifetime)}`;
  } else {
    el.rankBar.style.width = '100%';
    el.rankNext.textContent = '최고 등급 · 밤의 전설';
  }
}

function checkRank() {
  const idx = rankIndex();
  if (idx > rankSeen) {
    rankSeen = idx;
    onRankUp(idx);
  }
}

function onRankUp(idx) {
  const r = RANKS[idx];
  confetti();
  if (modalOpen) {
    pendingRankUp = true;
    toast(`승격 · ${r.name}`, { sub: '등급 보정 배율이 올랐습니다' });
    return;
  }
  showRankUp();
}

function showRankUp() {
  const idx = rankIndex();
  const r = RANKS[idx];
  const nx = RANKS[idx + 1];
  const sheet = buildModal(`
    <span class="kicker">PROMOTION</span>
    <div class="sig">${r.sig}</div>
    <h2>${r.name}</h2>
    <p class="body">조직이 커졌습니다. 이제 모두가 보스님의 이름을 압니다.<br><span style="color:#E8C87E">${r.en}</span></p>
    <div class="rankup-list">
      <div><span>등급 보정 배율</span><b>×${r.mult.toFixed(2)}</b></div>
      <div><span>누적 총 자산</span><b>${fmt(S.lifetime)}</b></div>
      <div><span>${nx ? '다음 등급' : '현재 상태'}</span><b>${nx ? nx.name : '최고 등급'}</b></div>
    </div>
    <div class="actions"><button class="btn gold" id="rankOk">계속</button></div>
  `, { backClosable: true });
  sheet.querySelector('#rankOk').addEventListener('click', closeModal);
}

function confetti() {
  const wrap = document.createElement('div');
  wrap.className = 'confetti';
  const colors = ['#E8C87E', '#F6E3B4', '#C0392B', '#FFD9A0'];
  for (let i = 0; i < 46; i++) {
    const p = document.createElement('i');
    p.style.left = Math.random() * 100 + 'vw';
    p.style.top = (-10 - Math.random() * 20) + 'vh';
    p.style.background = colors[i % colors.length];
    p.style.animationDuration = (1.1 + Math.random() * 1.1) + 's';
    p.style.animationDelay = (Math.random() * 0.25) + 's';
    p.style.opacity = String(0.4 + Math.random() * 0.6);
    wrap.appendChild(p);
  }
  document.body.appendChild(wrap);
  setTimeout(() => wrap.remove(), 2600);
}

/* ---------------------------------------------------------------- 명함 */
function bossName() {
  const n = (S.name || '').trim();
  return n || '익명의 보스';
}

function updateCardPreview() {
  el.cpAssets.textContent = fmt(S.lifetime);
  el.cpCps.textContent = fmt(cpsIdle());
  el.cpCities.textContent = S.cities + '곳';
  el.cpName.textContent = bossName();
  el.cpWm.textContent = rankObj().sig;
}

el.bossName.value = S.name;
el.bossName.addEventListener('input', () => {
  S.name = el.bossName.value.slice(0, 12);
  el.cpName.textContent = bossName();
  saveNow(true);
});

el.saveCard.addEventListener('click', async () => {
  try {
    toast('명함을 만드는 중…', { ms: 1200 });
    const blob = await makeCardBlob();
    const url = URL.createObjectURL(blob);
    const sheet = buildModal(`
      <span class="kicker">BOSS CARD</span>
      <h2>명함이 완성됐습니다</h2>
      <p class="body">아래 이미지를 <b>길게 눌러 저장</b>하거나, 버튼으로 내려받으세요.</p>
      <div class="card-shot"><img src="${url}" alt="보스 명함 이미지" style="width:100%;border-radius:12px;border:1px solid rgba(232,200,126,.3);margin-top:12px;display:block"></div>
      <div class="actions">
        <a class="btn gold" download="BLACK-SYNDICATE-보스명함.png" href="${url}" style="text-decoration:none">PNG 내려받기</a>
        <button class="btn ghost" id="cardClose">닫기</button>
      </div>
    `, { onBack: closeModal });
    sheet.querySelector('#cardClose').addEventListener('click', () => { URL.revokeObjectURL(url); closeModal(); });
  } catch (err) {
    toast('명함 생성에 실패했습니다', { sub: '잠시 후 다시 시도해 주세요', kind: 'bad' });
  }
});

el.shareLink.addEventListener('click', async () => {
  const r = rankObj();
  const url = location.origin + location.pathname;
  const text = `🕶️ 내 보스 등급은 「${r.name}」\n총 자산 ${fmt(S.lifetime)} · 초당 수익 ${fmt(cpsIdle())} · 보유 도시 ${S.cities}\n뒷골목에서 나를 이길 사람?`;
  try {
    if (navigator.share) {
      await navigator.share({ title: 'BLACK SYNDICATE', text: text, url: url });
      return;
    }
    await navigator.clipboard.writeText(text + '\n' + url);
    toast('자랑 문구를 복사했습니다', { sub: '친구에게 붙여넣기 하세요' });
  } catch (e) {
    if (e && e.name === 'AbortError') return;
    fallbackCopy(text + '\n' + url);
  }
});

function fallbackCopy(text) {
  const ta = document.createElement('textarea');
  ta.value = text;
  ta.style.position = 'fixed';
  ta.style.opacity = '0';
  document.body.appendChild(ta);
  ta.select();
  try { document.execCommand('copy'); toast('자랑 문구를 복사했습니다'); }
  catch (e) { toast('복사에 실패했습니다', { kind: 'bad' }); }
  ta.remove();
}

/* ---------------------------------------------------------------- 카드 캔버스 */
function tracked(ctx, text, x, y, spacing, align) {
  ctx.save();
  ctx.textAlign = 'left';
  const chars = Array.from(text);
  const widths = chars.map(c => ctx.measureText(c).width);
  const total = widths.reduce((a, b) => a + b, 0) + spacing * Math.max(0, chars.length - 1);
  let cx = x;
  if (align === 'center') cx = x - total / 2;
  else if (align === 'right') cx = x - total;
  for (let i = 0; i < chars.length; i++) {
    ctx.fillText(chars[i], cx, y);
    cx += widths[i] + spacing;
  }
  ctx.restore();
  return total;
}

function makeCardBlob() {
  return new Promise(async (resolve, reject) => {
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
      const cv = document.createElement('canvas');
      cv.width = W; cv.height = H;
      const ctx = cv.getContext('2d');
      const r = rankObj();

      // 배경
      const bg = ctx.createLinearGradient(0, 0, 0, H);
      bg.addColorStop(0, '#150F08');
      bg.addColorStop(0.45, '#0C0906');
      bg.addColorStop(1, '#080604');
      ctx.fillStyle = bg;
      ctx.fillRect(0, 0, W, H);

      const glow = ctx.createRadialGradient(W / 2, 250, 40, W / 2, 250, 760);
      glow.addColorStop(0, 'rgba(232,200,126,.20)');
      glow.addColorStop(0.55, 'rgba(232,200,126,.05)');
      glow.addColorStop(1, 'rgba(232,200,126,0)');
      ctx.fillStyle = glow;
      ctx.fillRect(0, 0, W, H);

      const red = ctx.createRadialGradient(W, H, 60, W, H, 700);
      red.addColorStop(0, 'rgba(192,57,43,.22)');
      red.addColorStop(1, 'rgba(192,57,43,0)');
      ctx.fillStyle = red;
      ctx.fillRect(0, 0, W, H);

      // 필름 그레인
      for (let i = 0; i < 2600; i++) {
        const a = Math.random() * 0.045;
        ctx.fillStyle = `rgba(255,240,210,${a})`;
        ctx.fillRect(Math.random() * W, Math.random() * H, 2, 2);
      }

      // 프레임
      ctx.strokeStyle = 'rgba(232,200,126,.55)';
      ctx.lineWidth = 2;
      ctx.strokeRect(44, 44, W - 88, H - 88);
      ctx.strokeStyle = 'rgba(232,200,126,.18)';
      ctx.lineWidth = 1;
      ctx.strokeRect(58, 58, W - 116, H - 116);
      // 모서리 장식
      ctx.strokeStyle = 'rgba(232,200,126,.8)';
      ctx.lineWidth = 3;
      const corner = (x, y, dx, dy) => {
        ctx.beginPath();
        ctx.moveTo(x, y + dy * 40);
        ctx.lineTo(x, y);
        ctx.lineTo(x + dx * 40, y);
        ctx.stroke();
      };
      corner(44, 44, 1, 1); corner(W - 44, 44, -1, 1);
      corner(44, H - 44, 1, -1); corner(W - 44, H - 44, -1, -1);

      // 헤더
      ctx.textBaseline = 'alphabetic';
      ctx.fillStyle = '#E8C87E';
      ctx.font = '700 34px "Noto Serif KR", Georgia, serif';
      tracked(ctx, 'BLACK SYNDICATE', W / 2, 132, 12, 'center');
      ctx.fillStyle = 'rgba(163,152,127,.85)';
      ctx.font = '800 15px Pretendard, sans-serif';
      tracked(ctx, 'BOSS CARD  ·  SIAN STUDIO', W / 2, 172, 6, 'center');

      // 엠블럼
      const cx = W / 2, cy = 350, rad = 112;
      const eg = ctx.createRadialGradient(cx, cy - 40, 10, cx, cy, rad);
      eg.addColorStop(0, '#2C1F0D');
      eg.addColorStop(1, '#0A0805');
      ctx.beginPath(); ctx.arc(cx, cy, rad, 0, Math.PI * 2);
      ctx.fillStyle = eg; ctx.fill();
      ctx.lineWidth = 2.5; ctx.strokeStyle = 'rgba(232,200,126,.75)'; ctx.stroke();
      ctx.beginPath(); ctx.arc(cx, cy, rad - 12, 0, Math.PI * 2);
      ctx.lineWidth = 1; ctx.strokeStyle = 'rgba(232,200,126,.28)'; ctx.stroke();
      ctx.fillStyle = '#F6E3B4';
      ctx.font = '76px Georgia, "Noto Serif KR", serif';
      ctx.textAlign = 'center';
      ctx.fillText(r.sig, cx, cy + 28);
      ctx.textAlign = 'left';

      // 등급명
      ctx.fillStyle = '#F6E3B4';
      ctx.font = '700 66px "Noto Serif KR", Pretendard, serif';
      ctx.textAlign = 'center';
      ctx.fillText(r.name, W / 2, 560);
      ctx.textAlign = 'left';
      ctx.fillStyle = 'rgba(200,178,138,.8)';
      ctx.font = '800 19px Pretendard, sans-serif';
      tracked(ctx, r.en, W / 2, 604, 5, 'center');

      // 구분선
      ctx.strokeStyle = 'rgba(232,200,126,.4)';
      ctx.lineWidth = 1;
      ctx.beginPath(); ctx.moveTo(W / 2 - 230, 648); ctx.lineTo(W / 2 - 28, 648); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(W / 2 + 28, 648); ctx.lineTo(W / 2 + 230, 648); ctx.stroke();
      ctx.save();
      ctx.translate(W / 2, 648); ctx.rotate(Math.PI / 4);
      ctx.fillStyle = '#C9A25C'; ctx.fillRect(-7, -7, 14, 14);
      ctx.restore();

      // 스탯
      const stats = [
        { label: '총 자산', value: fmt(S.lifetime) },
        { label: '초당 수익', value: fmt(cpsIdle()) },
        { label: '보유 도시', value: String(Q(S.cities) + '곳') }
      ];
      const xs = [W / 2 - 300, W / 2, W / 2 + 300];
      stats.forEach((st, i) => {
        ctx.textAlign = 'center';
        ctx.fillStyle = 'rgba(163,152,127,.9)';
        ctx.font = '800 17px Pretendard, sans-serif';
        tracked(ctx, st.label, xs[i], 726, 3, 'center');
        ctx.fillStyle = '#F4ECDD';
        ctx.font = '800 38px Pretendard, "Apple SD Gothic Neo", sans-serif';
        ctx.fillText(st.value, xs[i], 782);
        ctx.textAlign = 'left';
      });

      // 보스 이름
      ctx.textAlign = 'center';
      ctx.fillStyle = 'rgba(163,152,127,.85)';
      ctx.font = '800 16px Pretendard, sans-serif';
      tracked(ctx, 'BOSS', W / 2, 916, 8, 'center');
      ctx.fillStyle = '#F6E3B4';
      ctx.font = '700 58px "Noto Serif KR", Pretendard, serif';
      ctx.fillText(bossName(), W / 2, 986);
      ctx.fillStyle = 'rgba(200,178,138,.55)';
      ctx.font = '400 24px "Noto Serif KR", serif';
      ctx.fillText('“이 도시의 밤은 내가 관리한다.”', W / 2, 1062);
      ctx.textAlign = 'left';

      // 푸터
      ctx.strokeStyle = 'rgba(232,200,126,.22)';
      ctx.beginPath(); ctx.moveTo(90, 1180); ctx.lineTo(W - 90, 1180); ctx.stroke();
      ctx.textAlign = 'center';
      ctx.fillStyle = 'rgba(232,200,126,.85)';
      ctx.font = '700 22px Pretendard, sans-serif';
      tracked(ctx, 'wjdtldks2007-art.github.io/boss-tycoon', W / 2, 1234, 1.2, 'center');
      ctx.fillStyle = 'rgba(120,110,92,.9)';
      ctx.font = '400 17px Pretendard, sans-serif';
      ctx.fillText('무료 방치형 보스 육성 · SIAN STUDIO', W / 2, 1270);
      ctx.textAlign = 'left';

      cv.toBlob(b => {
        if (b) resolve(b); else reject(new Error('blob failed'));
      }, 'image/png');
    } catch (e) {
      reject(e);
    }
  });
}

function Q(n) { return String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ','); }

/* ---------------------------------------------------------------- 프레스티지 */
function updatePrestige() {
  el.cityCount.textContent = S.cities;
  el.permMult.textContent = '×' + prestigeMult().toFixed(2);
  el.pzGain.textContent = '+' + Math.round(PRESTIGE_BONUS * 100) + '%';
  const p = Math.min(1, S.runEarned / PRESTIGE_REQ);
  el.pzBar.style.width = (p * 100).toFixed(1) + '%';
  el.pzNeed.textContent = `이번 도시 누적 ${fmt(S.runEarned)} / 필요 ${fmt(PRESTIGE_REQ)}`;
  const ready = S.runEarned >= PRESTIGE_REQ;
  el.prestigeBtn.disabled = !ready;
  el.prestigeBtn.textContent = ready ? '새 도시로 확장하기' : `확장까지 ${fmt(PRESTIGE_REQ - S.runEarned)}`;
}

el.prestigeBtn.addEventListener('click', () => {
  if (S.runEarned < PRESTIGE_REQ) return;
  const before = prestigeMult();
  const after = 1 + PRESTIGE_BONUS * (S.cities + 1);
  const sheet = buildModal(`
    <span class="kicker">LAUNDERING</span>
    <h2>새 도시로 확장</h2>
    <p class="body">이번 도시의 장부를 모두 태우고 새 도시로 넘어갑니다.<br>현금·사업장·타격력은 초기화되지만, <b>영구 수익 배율</b>이 계속 남습니다.</p>
    <div class="stats">
      <div><span>영구 수익 배율</span><b>×${before.toFixed(2)} → ×${after.toFixed(2)}</b></div>
      <div><span>보유 도시</span><b>${S.cities} → ${S.cities + 1}</b></div>
      <div><span>사라지는 자금</span><b>${fmt(S.cash)}</b></div>
      <div><span>유지되는 기록</span><b>${fmt(S.lifetime)}</b></div>
    </div>
    <p class="body" style="margin-top:12px;color:#8A655C">등급·총 자산·보스 명함은 그대로 유지됩니다.</p>
    <div class="actions">
      <button class="btn ghost" id="pzCancel">취소</button>
      <button class="btn crimson" id="pzOk">확장하기</button>
    </div>
  `);
  sheet.querySelector('#pzCancel').addEventListener('click', closeModal);
  sheet.querySelector('#pzOk').addEventListener('click', () => {
    doPrestige();
    closeModal();
    toast('새 도시로 확장했습니다', { sub: `영구 수익 ×${prestigeMult().toFixed(2)} · 도시 ${S.cities}곳` });
  });
});

function doPrestige() {
  S.cities += 1;
  S.cash = 100;
  S.tapLv = 0;
  S.biz = BIZ.map(() => 0);
  S.runEarned = 0;
  S.combo = 0;
  S.fever = 0;
  S.feverUntil = 0;
  S.buffs = [];
  saveNow(true);
  updateAll();
}

/* ---------------------------------------------------------------- 초기화 */
el.resetBtn.addEventListener('click', () => {
  const sheet = buildModal(`
    <span class="kicker">RESET</span>
    <h2>기록을 모두 지울까요?</h2>
    <p class="body">현금·사업장·등급·도시까지 전부 사라집니다. 이 작업은 되돌릴 수 없습니다.</p>
    <div class="actions">
      <button class="btn ghost" id="rsCancel">취소</button>
      <button class="btn crimson" id="rsOk">모두 지우기</button>
    </div>
  `);
  sheet.querySelector('#rsCancel').addEventListener('click', closeModal);
  sheet.querySelector('#rsOk').addEventListener('click', () => {
    try { localStorage.removeItem(SAVE_KEY); } catch (e) {}
    Object.assign(S, defaultState());
    S.intro = true;
    rankSeen = 0;
    el.bossName.value = S.name;
    closeModal();
    updateAll();
    toast('기록을 지웠습니다', { sub: '뒷골목에서 다시 시작합니다' });
  });
});

/* ---------------------------------------------------------------- 이벤트 */
function pickEvent() {
  const pool = EVENTS.filter(e => !S.lastEvent || S.lastEvent !== e.id);
  const list = pool.length ? pool : EVENTS;
  return list[Math.floor(Math.random() * list.length)];
}

function triggerEvent() {
  if (modalOpen || feverOn() || S.lifetime < 3000) return;
  const ev = pickEvent();
  S.lastEvent = ev.id;

  const sheet = buildModal(`
    <span class="kicker">${ev.tag}</span>
    <div class="sig">${ev.sig}</div>
    <h2>${ev.title}</h2>
    <p class="body">${ev.body}</p>
    <div class="choices" id="evChoices"></div>
    <div class="timer"><i id="evTimerBar" style="width:100%"></i></div>
    <p class="note">시간이 지나면 조직이 알아서 판단합니다</p>
  `, { backClosable: false });

  const box = sheet.querySelector('#evChoices');
  ev.choices.forEach((c, i) => {
    const b = document.createElement('button');
    b.className = 'choice' + (c.safe ? ' safe' : '');
    b.innerHTML = `<b>${c.label}</b><span>${c.hint()}</span>`;
    b.addEventListener('click', () => resolveEvent(ev, i, sheet));
    box.appendChild(b);
  });

  const total = 20;
  eventDeadline = Date.now() + total * 1000;
  const bar = sheet.querySelector('#evTimerBar');
  if (eventTimer) clearInterval(eventTimer);
  eventTimer = setInterval(() => {
    const left = Math.max(0, eventDeadline - Date.now());
    bar.style.width = (left / (total * 1000) * 100).toFixed(1) + '%';
    if (left <= 0) { clearInterval(eventTimer); eventTimer = null; resolveEvent(ev, ev.auto, sheet); }
  }, 250);
}

function resolveEvent(ev, idx, sheet) {
  if (!sheet || !sheet.isConnected) return;
  if (eventTimer) { clearInterval(eventTimer); eventTimer = null; }
  const result = ev.choices[idx].apply();
  updateAll();
  saveNow(true);
  const sheet2 = buildModal(`
    <span class="kicker">${result.kind === 'good' ? 'DEAL CLOSED' : 'TROUBLE'}</span>
    <h2>${result.kind === 'good' ? '일이 풀렸습니다' : '손실이 발생했습니다'}</h2>
    <p class="body">${result.msg}</p>
    <p class="note">현재 보유 자금 <b style="color:#F6E3B4">${fmt(S.cash)}</b></p>
    <div class="actions"><button class="btn gold" id="evOk">계속</button></div>
  `);
  sheet2.querySelector('#evOk').addEventListener('click', closeModal);
  // buildModal이 이전 모달을 교체했으므로 이전 sheet는 이미 분리됨
}

/* ---------------------------------------------------------------- 오프라인 */
function offlineCheck() {
  const away = AWAY_AT_BOOT;
  if (!S.intro || away < 120 || S.savedCps <= 0) return;
  const capped = Math.min(away, OFFLINE_CAP);
  const gain = Math.floor(S.savedCps * capped * OFFLINE_RATE);
  if (gain < 1) return;
  const wasCapped = away > OFFLINE_CAP;

  const sheet = buildModal(`
    <span class="kicker">NIGHT SHIFT</span>
    <h2>자리를 비운 사이 조직이 돌아갔습니다</h2>
    <p class="body">${duration(capped)} 동안 ${fmt(S.savedCps)}/초로 움직인 조직이 수익을 챙겨왔습니다.${wasCapped ? '<br><span style="color:#8A655C">(최대 8시간까지만 정산됩니다)</span>' : ''}</p>
    <div class="sig" style="font-size:34px">+${fmtNoWon(gain)}</div>
    <div class="stats">
      <div><span>보유 자금</span><b>${fmt(S.cash)}</b></div>
      <div><span>비운 시간</span><b>${duration(away)}</b></div>
    </div>
    <div class="actions"><button class="btn gold" id="offOk">수금하기</button></div>
  `);
  sheet.querySelector('#offOk').addEventListener('click', () => {
    addCash(gain);
    saveNow(true);
    updateAll();
    closeModal();
    toast(`오프라인 수익 ${fmt(gain)} 수금`, { sub: '조직이 밤새 일했습니다' });
  });
}

/* ---------------------------------------------------------------- 소개 */
function showIntro() {
  S.intro = true;
  saveNow(true);
  const sheet = buildModal(`
    <span class="kicker">WELCOME, BOSS</span>
    <div class="sig">♠</div>
    <h2>어서 오십시오, 보스님</h2>
    <p class="body">이 도시의 뒷골목은 아직 주인이 없습니다. 세 단계만 기억하십시오.</p>
    <div class="rankup-list">
      <div><span>1 · 금고를 탭해 자금을 모은다</span><b>탭</b></div>
      <div><span>2 · 사업장을 사서 초당 수익을 만든다</span><b>구매</b></div>
      <div><span>3 · 등급을 올려 보스 명함을 자랑한다</span><b>공유</b></div>
    </div>
    <p class="body" style="margin-top:12px">진행 상황은 이 기기에만 자동 저장됩니다. 언제 와도 조직은 돌아가고 있습니다.</p>
    <div class="actions"><button class="btn gold" id="introOk">조직 시작하기</button></div>
  `, { backClosable: false });
  sheet.querySelector('#introOk').addEventListener('click', () => {
    S.intro = true;
    saveNow(true);
    closeModal();
  });
}

/* ---------------------------------------------------------------- 피드 */
const FEED_LINES = [
  (b) => `「${b}」 오늘 매출 <b>${fmt(Math.max(cpsBase() * (20 + Math.random() * 40), 1200))}</b> 정산`,
  () => '조직원들이 조용히 출근했습니다',
  () => '세탁 완료 · 검은 가방 하나가 사라졌습니다',
  () => '순찰차가 골목을 지나갔습니다 · 이상 없음',
  (b) => `「${b}」 VIP 테이블에 이름 없는 손님이 앉았습니다`,
  () => '회계사는 아무것도 보지 못했습니다',
  () => '지하 금고에 새 잠금장치가 설치되었습니다',
  () => '라이벌 조직이 동쪽 구역을 살피고 있습니다',
  () => '오늘 밤, 도시의 전화가 한 통도 오지 않았습니다'
];

function pushFeed() {
  const owned = BIZ.filter((_, i) => S.biz[i] > 0);
  const b = owned.length ? owned[Math.floor(Math.random() * owned.length)].name : BIZ[0].name;
  const line = FEED_LINES[Math.floor(Math.random() * FEED_LINES.length)](b);
  const li = document.createElement('li');
  li.innerHTML = line;
  el.feedList.prepend(li);
  while (el.feedList.children.length > 3) el.feedList.lastChild.remove();
}

/* ---------------------------------------------------------------- UI 갱신 */
function updateGlance() {
  el.cash.textContent = fmt(S.cash);
  el.cps.textContent = fmt(cpsNow()) + '/초';
  el.tapLv.textContent = S.tapLv;
  el.tapPower.textContent = fmt(TAP_BASE + S.tapLv * TAP_STEP) + (S.combo > 2 ? ` ×${comboMult().toFixed(1)}` : '');
  const cost = tapUpCost();
  el.tapUpgradeCost.textContent = fmt(cost);
  el.tapUpgrade.disabled = S.cash < cost;

  el.comboVal.textContent = '×' + comboMult().toFixed(1);
  el.comboBadge.classList.toggle('show', S.combo >= 3);

  if (feverOn()) {
    const left = (S.feverUntil - Date.now()) / 1000;
    el.feverTxt.textContent = 'FEVER ' + Math.ceil(left) + 's';
    el.feverBar.style.width = (left / (FEVER_MS / 1000) * 100).toFixed(1) + '%';
  } else {
    el.feverTxt.textContent = Math.round(S.fever) + '%';
    el.feverBar.style.width = S.fever.toFixed(1) + '%';
  }
}

function updateSlow() {
  updateRank();
  updatePrestige();
  updateCardPreview();
}

function updateAll() {
  updateGlance();
  updateSlow();
  updateBiz();
}

/* ---------------------------------------------------------------- 루프 */
let lastFrame = performance.now();
let uiTick = 0;

function syncHudHeight() {
  const hud = document.getElementById('hud');
  if (hud) document.documentElement.style.setProperty('--hud-h', hud.offsetHeight + 'px');
}

function frame(t) {
  const dt = Math.min(0.25, Math.max(0, (t - lastFrame) / 1000));
  lastFrame = t;

  if (dt > 0) {
    const gain = cpsNow() * dt;
    if (gain > 0) {
      S.cash += gain;
      S.runEarned += gain;
      S.lifetime += gain;
    }
  }

  // 콤보 감쇠
  if (S.combo > 0 && Date.now() - S.lastTap > 1400) {
    S.combo = 0;
    el.comboBadge.classList.remove('show');
  }
  // 피버 종료
  if (S.feverUntil && S.feverUntil <= Date.now()) {
    S.feverUntil = 0;
    document.body.classList.remove('fever');
  }
  // 만료 버프 정리
  if (S.buffs.length && S.buffs.some(b => b.until <= Date.now())) {
    S.buffs = S.buffs.filter(b => b.until > Date.now());
  }

  checkRank();

  // 이벤트 스케줄
  if (!S.nextEvent) S.nextEvent = Date.now() + 65000 + Math.random() * 45000;
  if (Date.now() > S.nextEvent) {
    if (!modalOpen && !feverOn() && S.lifetime > 3000 && document.visibilityState === 'visible') {
      S.nextEvent = Date.now() + 80000 + Math.random() * 60000;
      triggerEvent();
    } else {
      S.nextEvent = Date.now() + 15000;
    }
  }

  uiTick++;
  if (uiTick % 12 === 0) {
    updateGlance();
    updateBiz();
  }
  if (uiTick % 60 === 0) updateSlow();
  if (uiTick % 300 === 0) saveNow(false);

  requestAnimationFrame(frame);
}

/* ---------------------------------------------------------------- 시작 */
function init() {
  // 오프라인 정산은 lastSeen을 덮어쓰기 전에
  const pendingOffline = AWAY_AT_BOOT > 120 && S.savedCps > 0 && S.intro;

  buildBizRows();
  el.bossName.value = S.name;
  if (feverOn()) document.body.classList.add('fever');
  if (S.intro) {
    // 이미 시작한 보스
  } else {
    introPending = () => { if (pendingOffline) offlineCheck(); };
  }

  updateAll();
  saveNow(true);

  if (!S.intro) {
    setTimeout(showIntro, 420);
  } else if (pendingOffline) {
    setTimeout(offlineCheck, 420);
  }

  el.saveState.innerHTML = '<i></i>자동 저장 켜짐';

  // HUD 실제 높이에 맞춰 탭바 위치 보정
  syncHudHeight();
  window.addEventListener('resize', syncHudHeight);

  // 첫 피드
  pushFeed();
  setInterval(pushFeed, 9000 + Math.random() * 4000);
  setInterval(() => { if (S.feverUntil === 0) updateGlance(); }, 500);

  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && modalOpen) closeModal();
  });

  requestAnimationFrame(frame);

  // 탭 전환 (모바일)
  document.querySelectorAll('.tab').forEach(tab => {
    tab.addEventListener('click', () => {
      document.querySelectorAll('.tab').forEach(t => {
        t.classList.remove('on');
        t.setAttribute('aria-selected', 'false');
      });
      tab.classList.add('on');
      tab.setAttribute('aria-selected', 'true');
      const name = tab.dataset.tab;
      document.querySelectorAll('.panel').forEach(p => p.classList.remove('on'));
      const panel = document.getElementById('panel-' + name);
      if (panel) panel.classList.add('on');
      updateAll();
      window.scrollTo({ top: 0, behavior: 'smooth' });
    });
  });

  // 페이지 복귀 시 정산 + 저장
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') {
      const away = (Date.now() - (S.lastSeen || Date.now())) / 1000;
      if (away > 180 && cpsIdle() > 0) {
        const capped = Math.min(away, OFFLINE_CAP);
        const gain = Math.floor(cpsIdle() * capped * OFFLINE_RATE);
        if (gain > 0) {
          addCash(gain);
          updateAll();
          toast(`자리를 비운 ${duration(capped)} 동안 ${fmt(gain)} 수금`, { sub: '조직이 알아서 일했습니다' });
        }
      }
      lastFrame = performance.now();
      saveNow(true);
    } else {
      saveNow(true);
    }
  });
  window.addEventListener('pagehide', () => saveNow(true));
  window.addEventListener('beforeunload', () => saveNow(true));
}

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', init);
} else {
  init();
}
