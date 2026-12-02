/* ==========================================================================
   전설의 코딱지 키우기 & 날리기  (Booger Launcher)
   SIAN STUDIO · 06 · 정시안
   순수 바닐라 JS / Canvas 2D / WebAudio / WebSocket 릴레이
   ========================================================================== */
(function () {
'use strict';

/* ==========================================================================
   0. 작은 도우미
   ========================================================================== */
const TAU = Math.PI * 2;
const $ = function (s) { return document.querySelector(s); };
const $$ = function (s) { return Array.prototype.slice.call(document.querySelectorAll(s)); };
const clamp = function (v, a, b) { return v < a ? a : v > b ? b : v; };
const lerp = function (a, b, t) { return a + (b - a) * t; };
const rand = function (a, b) { return a + Math.random() * (b - a); };
const randi = function (a, b) { return Math.floor(rand(a, b + 1)); };
const pick = function (arr) { return arr[Math.floor(Math.random() * arr.length)]; };
const ease = {
  out: function (t) { return 1 - Math.pow(1 - t, 3); },
  inOut: function (t) { return t < .5 ? 2 * t * t : 1 - Math.pow(-2 * t + 2, 2) / 2; }
};
function fmtNum(n) {
  n = Math.floor(n || 0);
  return n.toString().replace(/\B(?=(\d{3})+(?!\d))/g, ',');
}
function hexA(hex, a) {
  const h = hex.replace('#', '');
  const n = parseInt(h.length === 3 ? h.split('').map(function (c) { return c + c; }).join('') : h, 16);
  return 'rgba(' + ((n >> 16) & 255) + ',' + ((n >> 8) & 255) + ',' + (n & 255) + ',' + a + ')';
}
function mulberry32(a) {
  return function () {
    a |= 0; a = a + 0x6D2B79F5 | 0;
    let t = Math.imul(a ^ a >>> 15, 1 | a);
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
    return ((t ^ t >>> 14) >>> 0) / 4294967296;
  };
}

/* ==========================================================================
   1. 코딱지 캐릭터 (스킨) · 진화 단계
   ========================================================================== */
const SKINS = [
  {
    id: 'sian', name: '전설의 시안딱지', owner: '정시안', tag: 'SIAN',
    price: 0, unlockBest: 0,
    hi: '#FFF4C0', c1: '#FFD65C', c2: '#B77E19',
    aura: '#FFD65C',
    desc: '황금빛 오라를 두른 주인공. 모든 능력치를 고르게 +8% 올려준다.',
    quote: '“코딱지계의 전설, 바로 나.”',
    bonus: { power: 1.08, bounce: 1.08, aero: 1.08, boost: 0 }
  },
  {
    id: 'seonwoo', name: '선우 돌딱지', owner: '권선우', tag: 'ROCK',
    price: 500, unlockBest: 250,
    hi: '#EDE8DC', c1: '#C3BCAA', c2: '#6D675A',
    aura: '#D8D2C0',
    desc: '단단하고 묵직한 돌덩이. 바닥에 닿으면 튕기는 탄성이 +35% 폭발한다.',
    quote: '“한 번 굳으면 안 부서진다.”',
    bonus: { bounce: 1.35 }
  },
  {
    id: 'donghun', name: '동훈 끈적이', owner: '강동훈', tag: 'SLIME',
    price: 900, unlockBest: 800,
    hi: '#D6FF8E', c1: '#8FCF3E', c2: '#2F5316',
    aura: '#9BE03E',
    desc: '점액질 200%. 주변 먼지·꽃가루를 끌어당기는 흡수 반경이 2배다.',
    quote: '“끈적함이 곧 실력이다.”',
    bonus: { absorb: 2.0 }
  },
  {
    id: 'chacha', name: '차차 젤리딱지', owner: '차차', tag: 'JELLY',
    price: 1500, unlockBest: 1500,
    hi: '#FFE3F0', c1: '#FFA8C9', c2: '#C05483',
    aura: '#FFA8C9',
    desc: '탱글탱글 핑크빛 젤리. 공중 부스터를 한 번 더 쓸 수 있다.',
    quote: '“말랑말랑, 한 번 더!”',
    bonus: { boost: 1, bounce: 1.05 }
  },
  {
    id: 'wonwoo', name: '원우 미사일딱지', owner: '장원우', tag: 'MISSILE',
    price: 2500, unlockBest: 2500,
    hi: '#E6FAFF', c1: '#9BD9F7', c2: '#2A6E9E',
    aura: '#8FD8FF',
    desc: '날렵한 유선형. 공기저항 -25%, 발사 속도 +10%로 최고 속도를 뽑는다.',
    quote: '“직진만이 답이다.”',
    bonus: { aero: 1.25, power: 1.10 }
  }
];
const SKIN_MAP = {};
SKINS.forEach(function (s) { SKIN_MAP[s.id] = s; });
function SKIN(id) { return SKIN_MAP[id] || SKINS[0]; }

const STAGES = [
  { n: '촉촉 말랑 콧물딱지', d: '이제 막 파낸 촉촉한 기본형', c: '#9BE03E' },
  { n: '찐득찐득 찹쌀딱지', d: '먼지를 흡수해 끈적해졌다', c: '#8FD44A' },
  { n: '단단 묵직 돌딱지', d: '딱딱해져 바운스가 살아났다', c: '#C2C89A' },
  { n: '와사비 불코딱지', d: '콧구멍이 얼얼하다 · 추진력 상승', c: '#C9E24A' },
  { n: '황금 전설딱지', d: '빛난다 · 콧물머니 보너스', c: '#FFD35C' },
  { n: '다이아 핵딱지', d: '성층권 돌파각 · 우주까지 간다', c: '#B9F2FF' }
];
const STAGE_CUTS = [0.14, 0.32, 0.52, 0.72, 0.90];

/* ==========================================================================
   2. 저장
   ========================================================================== */
const SAVE_KEY = 'booger.save.v1';
const DEF_SAVE = {
  v: 1, coins: 0, best: 0, plays: 0, total: 0, bestStage: 0,
  up: { power: 0, bounce: 0, aero: 0, boost: 0 },
  skin: 'sian', unlocked: ['sian'], name: '정시안', sound: true,
  seen: false
};
let S = JSON.parse(JSON.stringify(DEF_SAVE));
function loadSave() {
  try {
    const raw = localStorage.getItem(SAVE_KEY);
    if (!raw) return;
    const o = JSON.parse(raw);
    if (!o || typeof o !== 'object') return;
    S = Object.assign(JSON.parse(JSON.stringify(DEF_SAVE)), o);
    S.up = Object.assign({ power: 0, bounce: 0, aero: 0, boost: 0 }, o.up || {});
    if (!Array.isArray(S.unlocked) || !S.unlocked.length) S.unlocked = ['sian'];
    if (!SKIN_MAP[S.skin] || S.unlocked.indexOf(S.skin) < 0) S.skin = 'sian';
    S.coins = Math.max(0, Math.floor(+S.coins || 0));
    S.best = Math.max(0, Math.floor(+S.best || 0));
    S.plays = Math.max(0, Math.floor(+S.plays || 0));
    S.total = Math.max(0, Math.floor(+S.total || 0));
    Object.keys(S.up).forEach(function (k) {
      const u = UP_MAP[k];
      S.up[k] = u ? clamp(Math.floor(+S.up[k] || 0), 0, u.max) : 0;
    });
    if (typeof S.name !== 'string' || !S.name.trim()) S.name = '정시안';
  } catch (e) { }
}
let saveT = 0;
function saveNow() {
  try { localStorage.setItem(SAVE_KEY, JSON.stringify(S)); } catch (e) { }
  saveT = 0;
}
function saveSoon() {
  if (saveT) return;
  saveT = setTimeout(saveNow, 400);
}

/* ==========================================================================
   3. 강화 항목
   ========================================================================== */
const UPS = [
  {
    id: 'power', ico: '💨', name: '콧바람 파워', base: 120, max: 12,
    desc: '초기 발사 속도가 레벨당 +3.5%',
    fmt: function (lv) { return '+' + (lv * 3.5).toFixed(1) + '%'; }
  },
  {
    id: 'bounce', ico: '🟢', name: '탄성 · 바운스', base: 140, max: 12,
    desc: '바닥에 튕길 때 반발력 +3%',
    fmt: function (lv) { return '+' + Math.round(lv * 3) + '%'; }
  },
  {
    id: 'aero', ico: '🪶', name: '공기역학', base: 160, max: 12,
    desc: '공기저항 레벨당 -4.5%',
    fmt: function (lv) { return lv === 0 ? '기본' : '-' + (100 - Math.pow(0.955, lv) * 100).toFixed(0) + '%'; }
  },
  {
    id: 'boost', ico: '💥', name: '부스터 충전', base: 260, max: 9,
    desc: '3레벨마다 공중 부스터 +1',
    fmt: function (lv) { return '+' + Math.floor(lv / 3) + '회'; }
  }
];
const UP_MAP = {};
UPS.forEach(function (u) { UP_MAP[u.id] = u; });
function upCost(u, lv) {
  return Math.round(u.base * Math.pow(1.55, lv) / 10) * 10;
}
function stats() {
  const sk = SKIN(S.skin).bonus || {};
  return {
    launch: (1 + 0.035 * S.up.power) * (sk.power || 1),
    bounce: clamp((0.44 + 0.030 * S.up.bounce) * (sk.bounce || 1), 0, 0.95),
    dragK: 0.000042 * Math.pow(0.955, S.up.aero) / (sk.aero || 1),
    boosters: 1 + Math.floor(S.up.boost / 3) + (sk.boost || 0),
    absorb: sk.absorb || 1
  };
}

/* ==========================================================================
   4. 사운드 (WebAudio 합성)
   ========================================================================== */
const AU = { ctx: null, master: null, noiseBuf: null };
function audioInit() {
  if (AU.ctx) return;
  const C = window.AudioContext || window.webkitAudioContext;
  if (!C) return;
  try {
    AU.ctx = new C();
    AU.master = AU.ctx.createGain();
    AU.master.gain.value = S.sound ? 0.26 : 0;
    AU.master.connect(AU.ctx.destination);
    const len = Math.floor(AU.ctx.sampleRate * 1.2);
    const buf = AU.ctx.createBuffer(1, len, AU.ctx.sampleRate);
    const d = buf.getChannelData(0);
    for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
    AU.noiseBuf = buf;
  } catch (e) { AU.ctx = null; }
}
function audioResume() {
  audioInit();
  if (AU.ctx && AU.ctx.state === 'suspended') AU.ctx.resume().catch(function () { });
}
function nowT() { return AU.ctx ? AU.ctx.currentTime : 0; }
function tone(o) {
  if (!AU.ctx || !S.sound) return;
  const t0 = nowT() + (o.delay || 0);
  const osc = AU.ctx.createOscillator();
  const g = AU.ctx.createGain();
  osc.type = o.type || 'sine';
  osc.frequency.setValueAtTime(o.f, t0);
  if (o.f2) {
    if (o.exp === false) osc.frequency.linearRampToValueAtTime(o.f2, t0 + o.dur);
    else osc.frequency.exponentialRampToValueAtTime(Math.max(20, o.f2), t0 + o.dur);
  }
  g.gain.setValueAtTime(0, t0);
  g.gain.linearRampToValueAtTime(o.vol == null ? 0.3 : o.vol, t0 + Math.min(0.02, o.dur * 0.3));
  g.gain.exponentialRampToValueAtTime(0.0001, t0 + o.dur);
  osc.connect(g); g.connect(AU.master);
  osc.start(t0); osc.stop(t0 + o.dur + 0.03);
}
function noise(o) {
  if (!AU.ctx || !S.sound || !AU.noiseBuf) return;
  const t0 = nowT() + (o.delay || 0);
  const src = AU.ctx.createBufferSource();
  src.buffer = AU.noiseBuf;
  src.loop = true;
  const f = AU.ctx.createBiquadFilter();
  f.type = o.type || 'bandpass';
  f.frequency.setValueAtTime(o.f || 700, t0);
  if (o.f2) f.frequency.exponentialRampToValueAtTime(Math.max(40, o.f2), t0 + o.dur);
  f.Q.value = o.q == null ? 1 : o.q;
  const g = AU.ctx.createGain();
  g.gain.setValueAtTime(0, t0);
  g.gain.linearRampToValueAtTime(o.vol == null ? 0.2 : o.vol, t0 + Math.min(0.02, o.dur * 0.4));
  g.gain.exponentialRampToValueAtTime(0.0001, t0 + o.dur);
  src.connect(f); f.connect(g); g.connect(AU.master);
  src.start(t0); src.stop(t0 + o.dur + 0.05);
}
const SFX = {
  squelch: function (p) {
    const v = p == null ? 1 : p;
    noise({ dur: 0.16, f: 420 + Math.random() * 320, f2: 820, q: 2.2, vol: 0.10 * v });
    tone({ f: 190 + Math.random() * 90, f2: 120, dur: 0.13, type: 'sine', vol: 0.10 * v });
  },
  absorb: function () {
    tone({ f: 520, f2: 940, dur: 0.09, type: 'triangle', vol: 0.10 });
    noise({ dur: 0.07, f: 1400, f2: 2400, q: 3, vol: 0.05 });
  },
  grow: function () {
    tone({ f: 330, f2: 520, dur: 0.22, type: 'triangle', vol: 0.14 });
    tone({ f: 495, f2: 780, dur: 0.24, type: 'sine', vol: 0.09, delay: 0.05 });
  },
  evolve: function () {
    [523, 659, 784, 1046].forEach(function (f, i) {
      tone({ f: f, dur: 0.22, type: 'triangle', vol: 0.12, delay: i * 0.07 });
    });
  },
  pop: function (p) {
    noise({ dur: 0.18, f: 900, f2: 180, q: 1.1, vol: 0.22 });
    tone({ f: 620 * (p || 1), f2: 120, dur: 0.22, type: 'sine', vol: 0.22 });
  },
  boing: function (v) {
    const k = clamp(v || 1, 0.4, 2.2);
    tone({ f: 180 / k, f2: 520 / k, dur: 0.16, type: 'sine', vol: 0.16 });
    tone({ f: 90 / k, f2: 190 / k, dur: 0.2, type: 'triangle', vol: 0.1 });
  },
  boost: function () {
    noise({ dur: 0.42, f: 260, f2: 90, q: 0.8, vol: 0.26 });
    tone({ f: 130, f2: 62, dur: 0.4, type: 'sawtooth', vol: 0.16 });
    tone({ f: 420, f2: 160, dur: 0.3, type: 'square', vol: 0.05 });
  },
  hit: function (kind) {
    if (kind === 'tramp') {
      tone({ f: 150, f2: 720, dur: 0.3, type: 'sine', vol: 0.2 });
      tone({ f: 300, f2: 1200, dur: 0.26, type: 'triangle', vol: 0.1 });
    } else if (kind === 'plane') {
      noise({ dur: 0.55, f: 500, f2: 1600, q: 0.7, vol: 0.16 });
      tone({ f: 220, f2: 880, dur: 0.5, type: 'sawtooth', vol: 0.08 });
    } else if (kind === 'firework') {
      noise({ dur: 0.5, f: 900, f2: 120, q: 0.6, vol: 0.3 });
      tone({ f: 90, f2: 40, dur: 0.5, type: 'square', vol: 0.12 });
    } else if (kind === 'bird') {
      tone({ f: 980, f2: 1500, dur: 0.1, type: 'sine', vol: 0.1 });
      tone({ f: 760, f2: 1200, dur: 0.1, type: 'sine', vol: 0.09, delay: 0.08 });
    } else {
      tone({ f: 340, f2: 140, dur: 0.2, type: 'triangle', vol: 0.16 });
    }
  },
  coin: function () {
    tone({ f: 1046, dur: 0.08, type: 'square', vol: 0.09 });
    tone({ f: 1568, dur: 0.14, type: 'square', vol: 0.08, delay: 0.07 });
  },
  click: function () {
    tone({ f: 640, f2: 820, dur: 0.06, type: 'triangle', vol: 0.08 });
  },
  fail: function () {
    tone({ f: 260, f2: 120, dur: 0.4, type: 'sawtooth', vol: 0.12 });
  },
  fanfare: function () {
    [523, 659, 784, 1046, 1318].forEach(function (f, i) {
      tone({ f: f, dur: 0.3, type: 'triangle', vol: 0.12, delay: i * 0.09 });
    });
  },
  count: function () {
    tone({ f: 880, f2: 1120, dur: 0.07, type: 'square', vol: 0.05 });
  }
};

/* ==========================================================================
   5. 캔버스
   ========================================================================== */
const cv = $('#game');
const ctx = cv.getContext('2d');
let W = 0, H = 0, DPR = 1, SC = 1;
function resize() {
  const r = cv.getBoundingClientRect();
  W = Math.max(320, r.width);
  H = Math.max(360, r.height);
  DPR = Math.min(window.devicePixelRatio || 1, 2.5);
  cv.width = Math.round(W * DPR);
  cv.height = Math.round(H * DPR);
  ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
  SC = clamp(Math.min(W, H) / 720, 0.62, 1.18);
  if (MODE === 'roll') clampRollIn();
}
window.addEventListener('resize', resize);
window.addEventListener('orientationchange', function () { setTimeout(resize, 120); });

/* ==========================================================================
   6. 그리기 기본기
   ========================================================================== */
function roundRect(c, x, y, w, h, r) {
  const rr = Math.min(r, Math.abs(w) / 2, Math.abs(h) / 2);
  c.beginPath();
  c.moveTo(x + rr, y);
  c.arcTo(x + w, y, x + w, y + h, rr);
  c.arcTo(x + w, y + h, x, y + h, rr);
  c.arcTo(x, y + h, x, y, rr);
  c.arcTo(x, y, x + w, y, rr);
  c.closePath();
}
function blobPath(c, r, wob, seed) {
  const N = 26, pts = [];
  for (let i = 0; i < N; i++) {
    const a = i / N * TAU;
    const k = 1 + Math.sin(a * 3 + seed) * wob + Math.sin(a * 5 - seed * 1.6) * wob * 0.55;
    pts.push([Math.cos(a) * r * k, Math.sin(a) * r * k * 0.94]);
  }
  c.beginPath();
  c.moveTo((pts[0][0] + pts[N - 1][0]) / 2, (pts[0][1] + pts[N - 1][1]) / 2);
  for (let i = 0; i < N; i++) {
    const p = pts[i], n = pts[(i + 1) % N];
    c.quadraticCurveTo(p[0], p[1], (p[0] + n[0]) / 2, (p[1] + n[1]) / 2);
  }
  c.closePath();
}

/* 코딱지 몸통 ------------------------------------------------------------- */
function drawBoogerBody(c, r, skinId, stage, t, seed) {
  const sk = SKIN(skinId);
  c.save();
  const g = c.createRadialGradient(-r * 0.38, -r * 0.46, r * 0.08, 0, 0, r * 1.18);
  g.addColorStop(0, sk.hi);
  g.addColorStop(0.42, sk.c1);
  g.addColorStop(1, sk.c2);
  blobPath(c, r, 0.032, t * 0.9 + (seed || 0));
  c.fillStyle = g;
  c.fill();

  /* 아래쪽 그림자 */
  const g2 = c.createLinearGradient(0, r * 0.1, 0, r);
  g2.addColorStop(0, 'rgba(0,0,0,0)');
  g2.addColorStop(1, 'rgba(0,0,0,.30)');
  c.fillStyle = g2;
  c.fill();

  /* 테두리 하이라이트 */
  c.lineWidth = Math.max(1.4, r * 0.045);
  c.strokeStyle = 'rgba(255,255,255,.30)';
  c.stroke();
  c.lineWidth = Math.max(0.8, r * 0.022);
  c.strokeStyle = hexA(sk.c2, 0.65);
  c.stroke();

  /* 젤리 광택 */
  c.save();
  blobPath(c, r, 0.032, t * 0.9 + (seed || 0));
  c.clip();
  const hl = c.createRadialGradient(-r * 0.42, -r * 0.5, 0, -r * 0.38, -r * 0.45, r * 0.75);
  hl.addColorStop(0, 'rgba(255,255,255,.72)');
  hl.addColorStop(1, 'rgba(255,255,255,0)');
  c.fillStyle = hl;
  c.beginPath(); c.ellipse(-r * 0.34, -r * 0.42, r * 0.36, r * 0.24, -0.5, 0, TAU); c.fill();

  /* 몸속 기포 */
  const rr = mulberry32(Math.floor((seed || 0) * 977) + 13);
  c.fillStyle = 'rgba(255,255,255,.16)';
  for (let i = 0; i < 5; i++) {
    const a = rr() * TAU, d = rr() * r * 0.72;
    const br = r * (0.04 + rr() * 0.09);
    c.beginPath(); c.arc(Math.cos(a) * d + r * 0.06, Math.sin(a) * d + r * 0.12, br, 0, TAU); c.fill();
  }
  c.restore();

  /* 스킨 질감 */
  if (skinId === 'seonwoo') {
    c.save();
    blobPath(c, r, 0.032, t * 0.9 + (seed || 0)); c.clip();
    /* 돌 결정면 */
    const facets = [[-0.7, -0.5, 0.1, -0.85, 0.55, -0.3], [-0.8, 0.1, -0.2, -0.35, 0.3, 0.55], [0.15, 0.5, 0.6, 0.15, 0.85, 0.6]];
    facets.forEach(function (f, i) {
      c.fillStyle = i % 2 ? 'rgba(255,255,255,.10)' : 'rgba(70,64,52,.13)';
      c.beginPath();
      c.moveTo(f[0] * r, f[1] * r); c.lineTo(f[2] * r, f[3] * r); c.lineTo(f[4] * r, f[5] * r);
      c.closePath(); c.fill();
      c.strokeStyle = 'rgba(80,74,62,.22)'; c.lineWidth = Math.max(1, r * 0.018); c.stroke();
    });
    c.strokeStyle = 'rgba(60,55,45,.45)'; c.lineWidth = Math.max(1, r * 0.035); c.lineCap = 'round';
    const cr = mulberry32(71);
    for (let i = 0; i < 4; i++) {
      const x0 = (cr() - 0.5) * r * 1.5, y0 = (cr() - 0.5) * r * 1.4;
      c.beginPath(); c.moveTo(x0, y0);
      c.lineTo(x0 + (cr() - 0.5) * r * 0.5, y0 + cr() * r * 0.4);
      c.lineTo(x0 + (cr() - 0.3) * r * 0.7, y0 + cr() * r * 0.6);
      c.stroke();
    }
    c.restore();
  } else if (skinId === 'donghun') {
    /* 아래로 흐르는 점액 */
    c.fillStyle = hexA(sk.c1, 0.85);
    for (let i = -1; i <= 1; i++) {
      const dx = i * r * 0.42;
      const dh = r * (0.35 + (i === 0 ? 0.22 : 0.06));
      c.beginPath();
      c.moveTo(dx - r * 0.11, r * 0.72);
      c.quadraticCurveTo(dx - r * 0.13, r * 0.72 + dh, dx, r * 0.72 + dh);
      c.quadraticCurveTo(dx + r * 0.13, r * 0.72 + dh, dx + r * 0.11, r * 0.72);
      c.fill();
      c.beginPath(); c.arc(dx, r * 0.72 + dh, r * 0.075, 0, TAU); c.fill();
    }
  } else if (skinId === 'wonwoo') {
    /* 유선형 꼬리 + 속도선 */
    c.fillStyle = hexA(sk.c1, 0.9);
    c.beginPath();
    c.moveTo(-r * 0.85, -r * 0.1);
    c.quadraticCurveTo(-r * 1.5, 0, -r * 0.85, r * 0.28);
    c.closePath(); c.fill();
    c.strokeStyle = 'rgba(255,255,255,.45)';
    c.lineWidth = Math.max(1, r * 0.03);
    for (let i = 0; i < 3; i++) {
      c.beginPath();
      c.moveTo(-r * (0.2 + i * 0.26), -r * 0.55 + i * r * 0.12);
      c.lineTo(-r * (0.5 + i * 0.26), -r * 0.55 + i * r * 0.12);
      c.stroke();
    }
  } else if (skinId === 'chacha') {
    c.fillStyle = 'rgba(255,255,255,.5)';
    for (let i = 0; i < 3; i++) {
      const a = t * 0.6 + i * 2.1;
      const d = r * 0.82;
      c.beginPath();
      c.arc(Math.cos(a) * d, Math.sin(a) * d * 0.85, r * 0.05, 0, TAU);
      c.fill();
    }
  }

  /* 진화 단계 장식 */
  if (stage >= 4) {
    c.globalAlpha = 0.55;
    c.fillStyle = '#FFF0A8';
    for (let i = 0; i < 4; i++) {
      const a = t * 1.1 + i * 1.57;
      const d = r * 1.05;
      const sx = Math.cos(a) * d, sy = Math.sin(a) * d * 0.9;
      c.beginPath();
      c.moveTo(sx, sy - r * 0.09);
      c.lineTo(sx + r * 0.04, sy);
      c.lineTo(sx, sy + r * 0.09);
      c.lineTo(sx - r * 0.04, sy);
      c.closePath(); c.fill();
    }
    c.globalAlpha = 1;
  }
  if (stage >= 5) {
    c.strokeStyle = 'rgba(185,242,255,.6)';
    c.lineWidth = Math.max(1, r * 0.03);
    c.beginPath(); c.arc(0, 0, r * 1.13, 0, TAU); c.stroke();
  }
  c.restore();
}

/* 표정 ------------------------------------------------------------------- */
function drawEyes(c, r, opt) {
  const blink = opt.blink || 0;
  const lx = -r * 0.34, rx = r * 0.30, ey = -r * 0.14;
  const er = r * 0.19;
  const style = opt.style || 'cute';
  c.save();
  if (style === 'angry') {
    c.fillStyle = '#FFFDF2';
    c.beginPath(); c.ellipse(lx, ey, er * 1.02, er * (1 - blink), 0, 0, TAU); c.fill();
    c.beginPath(); c.ellipse(rx, ey, er * 1.02, er * (1 - blink), 0, 0, TAU); c.fill();
    c.fillStyle = '#1C2414';
    c.beginPath(); c.arc(lx + er * 0.18, ey + er * 0.06, er * 0.52, 0, TAU); c.fill();
    c.beginPath(); c.arc(rx + er * 0.18, ey + er * 0.06, er * 0.52, 0, TAU); c.fill();
    c.strokeStyle = '#20281A'; c.lineWidth = r * 0.07; c.lineCap = 'round';
    c.beginPath(); c.moveTo(lx - er, ey - er * 1.05); c.lineTo(lx + er * 0.85, ey - er * 1.55); c.stroke();
    c.beginPath(); c.moveTo(rx + er, ey - er * 1.05); c.lineTo(rx - er * 0.85, ey - er * 1.55); c.stroke();
  } else if (style === 'sleepy') {
    c.fillStyle = '#F6FFE0';
    c.beginPath(); c.ellipse(lx, ey, er, er * (1 - blink), 0, 0, TAU); c.fill();
    c.beginPath(); c.ellipse(rx, ey, er, er * (1 - blink), 0, 0, TAU); c.fill();
    c.fillStyle = '#1B2A12';
    c.beginPath(); c.arc(lx, ey + er * 0.1, er * 0.5, 0, TAU); c.fill();
    c.beginPath(); c.arc(rx, ey + er * 0.1, er * 0.5, 0, TAU); c.fill();
    c.strokeStyle = 'rgba(30,45,20,.6)'; c.lineWidth = r * 0.05;
    c.beginPath(); c.moveTo(lx - er, ey - er * 0.55); c.lineTo(lx + er, ey - er * 0.55); c.stroke();
    c.beginPath(); c.moveTo(rx - er, ey - er * 0.55); c.lineTo(rx + er, ey - er * 0.55); c.stroke();
  } else if (style === 'focus') {
    c.fillStyle = '#FFFFFF';
    c.beginPath(); c.ellipse(lx, ey, er * 1.06, er * 0.92 * (1 - blink), 0, 0, TAU); c.fill();
    c.beginPath(); c.ellipse(rx, ey, er * 1.06, er * 0.92 * (1 - blink), 0, 0, TAU); c.fill();
    c.fillStyle = '#122C40';
    c.beginPath(); c.arc(lx + er * 0.3, ey, er * 0.48, 0, TAU); c.fill();
    c.beginPath(); c.arc(rx + er * 0.3, ey, er * 0.48, 0, TAU); c.fill();
    c.strokeStyle = '#16374F'; c.lineWidth = r * 0.055; c.lineCap = 'round';
    c.beginPath(); c.moveTo(lx - er * 0.9, ey - er * 1.25); c.lineTo(lx + er * 0.9, ey - er * 1.0); c.stroke();
    c.beginPath(); c.moveTo(rx - er * 0.9, ey - er * 1.0); c.lineTo(rx + er * 0.9, ey - er * 1.25); c.stroke();
  } else {
    /* cute */
    c.fillStyle = '#FFFFFF';
    c.beginPath(); c.ellipse(lx, ey, er, er * 1.1 * (1 - blink), 0, 0, TAU); c.fill();
    c.beginPath(); c.ellipse(rx, ey, er, er * 1.1 * (1 - blink), 0, 0, TAU); c.fill();
    c.fillStyle = '#1B2A12';
    c.beginPath(); c.arc(lx + r * 0.02, ey + r * 0.015, er * 0.56, 0, TAU); c.fill();
    c.beginPath(); c.arc(rx + r * 0.02, ey + r * 0.015, er * 0.56, 0, TAU); c.fill();
    c.fillStyle = '#FFFFFF';
    c.beginPath(); c.arc(lx - er * 0.2, ey - er * 0.35, er * 0.22, 0, TAU); c.fill();
    c.beginPath(); c.arc(rx - er * 0.2, ey - er * 0.35, er * 0.22, 0, TAU); c.fill();
    c.beginPath(); c.arc(lx + er * 0.3, ey + er * 0.4, er * 0.1, 0, TAU); c.fill();
    c.beginPath(); c.arc(rx + er * 0.3, ey + er * 0.4, er * 0.1, 0, TAU); c.fill();
  }
  c.restore();
}
function drawMouth(c, r, style, t) {
  c.save();
  const my = r * 0.32;
  if (style === 'angry') {
    c.fillStyle = '#3A2118';
    roundRect(c, -r * 0.34, my - r * 0.06, r * 0.66, r * 0.28, r * 0.05); c.fill();
    c.fillStyle = '#FFFDF0';
    roundRect(c, -r * 0.30, my - r * 0.04, r * 0.58, r * 0.11, r * 0.02); c.fill();
  } else if (style === 'sleepy') {
    c.strokeStyle = '#2A1B12'; c.lineWidth = r * 0.055; c.lineCap = 'round';
    c.beginPath(); c.moveTo(-r * 0.2, my); c.quadraticCurveTo(0, my + r * 0.14, r * 0.22, my); c.stroke();
    c.fillStyle = '#FF8FA6';
    c.beginPath(); c.ellipse(r * 0.05, my + r * 0.2, r * 0.13, r * 0.09, 0.1, 0, TAU); c.fill();
  } else if (style === 'focus') {
    c.strokeStyle = '#173445'; c.lineWidth = r * 0.06; c.lineCap = 'round';
    c.beginPath(); c.moveTo(-r * 0.24, my + r * 0.02); c.quadraticCurveTo(0, my + r * 0.16, r * 0.28, my - r * 0.02); c.stroke();
  } else if (style === 'smile') {
    c.strokeStyle = '#24330F'; c.lineWidth = r * 0.06; c.lineCap = 'round';
    c.beginPath(); c.moveTo(-r * 0.26, my - r * 0.02); c.quadraticCurveTo(0, my + r * 0.22, r * 0.28, my - r * 0.02); c.stroke();
  } else {
    c.fillStyle = '#33200F';
    c.beginPath();
    c.moveTo(-r * 0.26, my - r * 0.03);
    c.quadraticCurveTo(0, my + r * 0.34, r * 0.28, my - r * 0.03);
    c.quadraticCurveTo(0, my + r * 0.04, -r * 0.26, my - r * 0.03);
    c.closePath(); c.fill();
    c.fillStyle = '#FF8FA6';
    c.beginPath();
    c.moveTo(-r * 0.12, my + r * 0.09);
    c.quadraticCurveTo(0, my + r * 0.26, r * 0.13, my + r * 0.08);
    c.closePath(); c.fill();
  }
  c.restore();
}
function drawBoogerFace(c, r, skinId, t, opt) {
  opt = opt || {};
  const sk = SKIN(skinId);
  c.save();
  const wob = opt.wob == null ? 0.04 : opt.wob;
  blobPath(c, r * 0.99, wob, t);
  c.restore();

  if (skinId === 'sian') {
    /* 왕관 */
    c.save();
    c.fillStyle = '#FFE27A';
    c.strokeStyle = '#B27C12';
    c.lineWidth = r * 0.028;
    c.beginPath();
    c.moveTo(-r * 0.38, -r * 0.78);
    c.lineTo(-r * 0.30, -r * 1.14);
    c.lineTo(-r * 0.10, -r * 0.92);
    c.lineTo(0.02 * r, -r * 1.24);
    c.lineTo(r * 0.24, -r * 0.9);
    c.lineTo(r * 0.38, -r * 1.1);
    c.lineTo(r * 0.4, -r * 0.74);
    c.closePath(); c.fill(); c.stroke();
    c.fillStyle = '#FF6B8A';
    c.beginPath(); c.arc(0.02 * r, -r * 0.92, r * 0.05, 0, TAU); c.fill();
    c.restore();
  }
  if (skinId === 'chacha') {
    c.save();
    c.fillStyle = 'rgba(255,120,170,.35)';
    c.beginPath(); c.ellipse(-r * 0.52, r * 0.14, r * 0.15, r * 0.09, 0, 0, TAU); c.fill();
    c.beginPath(); c.ellipse(r * 0.5, r * 0.14, r * 0.15, r * 0.09, 0, 0, TAU); c.fill();
    c.restore();
  }
  if (skinId === 'wonwoo') {
    /* 헬멧 밴드 */
    c.save();
    c.strokeStyle = 'rgba(255,255,255,.55)';
    c.lineWidth = r * 0.075;
    c.beginPath(); c.arc(0, -r * 0.02, r * 0.88, -0.35, Math.PI + 0.35); c.stroke();
    c.restore();
  }

  drawEyes(c, r, {
    style: skinId === 'seonwoo' ? 'angry' : skinId === 'donghun' ? 'sleepy' : skinId === 'wonwoo' ? 'focus' : skinId === 'sian' ? 'smile' : 'cute',
    blink: opt.blink || 0
  });
  drawMouth(c, r, skinId === 'seonwoo' ? 'angry' : skinId === 'donghun' ? 'sleepy' : skinId === 'wonwoo' ? 'focus' : skinId === 'sian' ? 'smile' : 'cute', t);

  if (skinId === 'sian' && opt.shine !== false) {
    c.save();
    c.globalAlpha = 0.65 + Math.sin(t * 2) * 0.2;
    c.fillStyle = '#FFF6C4';
    [[-0.72, -0.42], [0.68, -0.55], [0.55, 0.62]].forEach(function (p) {
      const x = p[0] * r, y = p[1] * r, s = r * 0.1;
      c.beginPath();
      c.moveTo(x, y - s); c.lineTo(x + s * 0.4, y - s * 0.3); c.lineTo(x + s, y);
      c.lineTo(x + s * 0.4, y + s * 0.3); c.lineTo(x, y + s);
      c.lineTo(x - s * 0.4, y + s * 0.3); c.lineTo(x - s, y);
      c.lineTo(x - s * 0.4, y - s * 0.3);
      c.closePath(); c.fill();
    });
    c.restore();
  }
  if (skinId === 'chacha') {
    c.save();
    c.globalAlpha = 0.55;
    c.fillStyle = '#FFFFFF';
    const a = t * 1.4;
    c.beginPath();
    c.arc(Math.cos(a) * r * 0.95, Math.sin(a) * r * 0.85, r * 0.055, 0, TAU);
    c.fill();
    c.restore();
  }
}

/* 미리보기용 (DOM 카드) --------------------------------------------------- */
function paintSkinPreview(el, skinId, t) {
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  const w = el.clientWidth || 82, h = el.clientHeight || 66;
  if (el.width !== Math.round(w * dpr) || el.height !== Math.round(h * dpr)) {
    el.width = Math.round(w * dpr); el.height = Math.round(h * dpr);
  }
  const c = el.getContext('2d');
  c.setTransform(dpr, 0, 0, dpr, 0, 0);
  c.clearRect(0, 0, w, h);
  const r = Math.min(w, h) * 0.34;
  const sk = SKIN(skinId);
  const gl = c.createRadialGradient(w / 2, h / 2, 2, w / 2, h / 2, w * 0.55);
  gl.addColorStop(0, hexA(sk.aura, 0.22));
  gl.addColorStop(1, 'rgba(0,0,0,0)');
  c.fillStyle = gl;
  c.fillRect(0, 0, w, h);
  c.save();
  c.translate(w / 2, h / 2 + r * 0.08);
  drawBoogerBody(c, r, skinId, 0, t || 0.6, 3.1);
  drawBoogerFace(c, r, skinId, t || 0.6, {});
  c.restore();
}

/* 나뭇가지 · 손가락 ------------------------------------------------------ */
function drawFinger(c, x, y, angle, press) {
  c.save();
  c.translate(x, y);
  c.rotate(angle);
  const w = 46 * SC, h = 96 * SC;
  const g = c.createLinearGradient(-w / 2, 0, w / 2, 0);
  g.addColorStop(0, '#F7D3B4');
  g.addColorStop(0.45, '#FFE0C4');
  g.addColorStop(1, '#DDA985');
  c.fillStyle = g;
  roundRect(c, -w / 2, -h, w, h + 30, w / 2);
  c.fill();
  c.strokeStyle = 'rgba(150,90,60,.35)';
  c.lineWidth = 1.2; c.stroke();
  /* 손톱 */
  const ng = c.createLinearGradient(-w * 0.2, -h + 6, w * 0.2, -h + 34);
  ng.addColorStop(0, '#FFF6EE');
  ng.addColorStop(1, '#F0C9B0');
  c.fillStyle = ng;
  roundRect(c, -w * 0.22, -h + 7 * SC, w * 0.44, 26 * SC, w * 0.2);
  c.fill();
  /* 누름 그림자 */
  c.fillStyle = 'rgba(120,60,40,' + (0.12 + press * 0.12) + ')';
  c.beginPath(); c.ellipse(0, -2, w * 0.34, 10 * SC, 0, 0, TAU); c.fill();
  c.restore();
}

/* ==========================================================================
   7. 화면 상태
   ========================================================================== */
let MODE = 'title';
let LASTT = 0;

/* ==========================================================================
   8. 1단계 · 콧구멍 속 굴려 키우기
   ========================================================================== */
const R = {
  t: 0, grow: 0, x: 0, y: 0, vx: 0, vy: 0, rot: 0, rotV: 0,
  sq: 0, stage: 0, maxed: false, maxT: 0, spawnT: 0,
  parts: [], floats: [], hairs: [], trail: [], shine: 0,
  grab: null, finger: { on: false, x: 0, y: 0, a: 0, press: 0 },
  rubT: 0, sfxT: 0, hintShown: false
};

function rollTopAt(x) {
  const k = clamp(x / W, 0, 1);
  return H * 0.225 - Math.sin(k * Math.PI) * H * 0.028;
}
function rollBotAt(x) {
  const k = clamp(x / W, 0, 1);
  return H * 0.905 + Math.sin(k * Math.PI) * H * 0.016;
}
function boogerR() {
  return (24 + 62 * Math.pow(R.grow, 0.72)) * SC;
}
function clampRollIn() {
  const r = boogerR();
  R.x = clamp(R.x, W * 0.055 + r, W * 0.945 - r);
  R.y = clamp(R.y, rollTopAt(R.x) + r, rollBotAt(R.x) - r);
}

function makeHairs(n) {
  const arr = [];
  for (let i = 0; i < n; i++) {
    arr.push({
      x: W * (0.08 + 0.84 * (i + 0.5) / n) + rand(-12, 12),
      len: rand(30, 84) * SC,
      phase: rand(0, TAU),
      w: rand(1.1, 2.2) * SC,
      used: 0
    });
  }
  return arr;
}
function hairTip(h, t) {
  const sway = Math.sin(t * 1.4 + h.phase) * 10 * SC;
  return { x: h.x + sway * 0.7, y: rollTopAt(h.x) + h.len + sway * 0.25 };
}

function startRoll() {
  audioResume();
  closeAllSheets();
  MODE = 'roll';
  F.ended = false;
  R.t = 0; R.grow = 0.045; R.vx = 0; R.vy = 0; R.rot = 0; R.rotV = 0; R.sq = 0;
  R.stage = 0; R.maxed = false; R.maxT = 0; R.spawnT = 0.1;
  R.parts = []; R.floats = []; R.trail = []; R.shine = 0;
  R.x = W * 0.5; R.y = H * 0.58;
  R.hairs = makeHairs(W < 500 ? 9 : 13);
  R.grab = null; R.finger.on = false;
  R.hintShown = false; R.rubT = 0;
  for (let i = 0; i < 16; i++) spawnParticle(true);
  setModeUI('roll');
  updateRollHUD(true);
  SFX.pop(0.6);
}

const PART_TYPES = [
  { t: 'dust', w: 44, r: [2.2, 4.4], gain: 0.0085, c: '#B9A88E' },
  { t: 'pollen', w: 24, r: [2.6, 5.2], gain: 0.011, c: '#FFE36B' },
  { t: 'lint', w: 18, r: [4.5, 7.5], gain: 0.016, c: '#D8C7E8' },
  { t: 'snot', w: 14, r: [6, 10], gain: 0.022, c: '#A8E24E' }
];
function spawnParticle(initial) {
  if (R.parts.length > 78) return;
  let total = 0; PART_TYPES.forEach(function (p) { total += p.w; });
  let v = Math.random() * total, def = PART_TYPES[0];
  for (let i = 0; i < PART_TYPES.length; i++) { v -= PART_TYPES[i].w; if (v <= 0) { def = PART_TYPES[i]; break; } }
  const r = rand(def.r[0], def.r[1]) * SC;
  let x, y;
  if (initial) { x = rand(W * 0.1, W * 0.9); y = rand(rollTopAt(x) + 20, rollBotAt(x) - 20); }
  else {
    /* 벽 쪽에서 태어나 안쪽으로 흘러 들어온다 */
    const roll = Math.random();
    x = rand(W * 0.08, W * 0.92);
    if (roll < 0.28) y = rollTopAt(x) + rand(6, 34) * SC;
    else if (roll < 0.56) y = rollBotAt(x) - rand(6, 34) * SC;
    else y = rand(rollTopAt(x) + 40 * SC, rollBotAt(x) - 40 * SC);
  }
  R.parts.push({
    type: def.t, r: r, x: x, y: y,
    vx: rand(-22, 22) * SC, vy: rand(-8, 26) * SC,
    rot: rand(0, TAU), vr: rand(-1.2, 1.2),
    gain: def.gain * (0.85 + Math.random() * 0.35),
    c: def.c, born: R.t
  });
}

function addMote(x, y, vx, vy, color, r, life) {
  R.parts.push({
    type: 'mote', r: r, x: x, y: y, vx: vx, vy: vy,
    rot: rand(0, TAU), vr: rand(-3, 3), gain: 0, c: color, born: R.t, life: life || 0.6
  });
}
function addFloat(x, y, txt, c, size) {
  R.floats.push({ x: x, y: y, txt: txt, c: c || '#DCFF8A', t: 0, life: 0.9, size: size || 12 });
  if (R.floats.length > 24) R.floats.shift();
}

function updateRoll(dt) {
  R.t += dt;
  const st = stats();
  const r = boogerR();

  /* --- 파티클 생성 --- */
  R.spawnT -= dt;
  if (R.spawnT <= 0) {
    R.spawnT = 0.22 + Math.random() * 0.18;
    spawnParticle(false);
  }

  /* --- 잡고 굴리기 --- */
  if (R.grab) {
    const g = R.grab;
    const tx = clamp(R.finger.x - g.ox, W * 0.055 + r, W * 0.945 - r);
    const ty = clamp(R.finger.y - g.oy, rollTopAt(tx) + r, rollBotAt(tx) - r);
    const nx = lerp(R.x, tx, clamp(dt * 18, 0, 0.9));
    const ny = lerp(R.y, ty, clamp(dt * 18, 0, 0.9));
    R.vx = (nx - R.x) / Math.max(dt, 0.001);
    R.vy = (ny - R.y) / Math.max(dt, 0.001);
    R.vx = clamp(R.vx, -1800, 1800); R.vy = clamp(R.vy, -1800, 1800);
    R.x = nx; R.y = ny;
    R.rotV = clamp(R.vx * 0.012, -7, 7);
    R.sq = clamp(R.sq + Math.abs(R.vx) * dt * 0.0009, 0, 0.22);
    R.rubT += dt;
    if (R.rubT > 0.19) {
      R.rubT = 0;
      spawnParticle(false);
      if (Math.random() < 0.5) {
        addMote(R.x + rand(-r, r), R.y + rand(-r, r), rand(-60, 60), rand(-60, 20), 'rgba(210,240,170,.8)', rand(1.4, 3) * SC, 0.5);
      }
    }
  } else {
    /* --- 물리 --- */
    R.vy += 1350 * dt;
    R.vx *= Math.exp(-2.2 * dt);
    R.vy *= Math.exp(-0.9 * dt);
    R.x += R.vx * dt;
    R.y += R.vy * dt;
  }

  const top = rollTopAt(R.x), bot = rollBotAt(R.x);
  const left = W * 0.055, right = W * 0.945;
  if (R.x < left + r) { R.x = left + r; if (R.vx < 0) R.vx = -R.vx * 0.55; R.sq = Math.max(R.sq, 0.12); }
  if (R.x > right - r) { R.x = right - r; if (R.vx > 0) R.vx = -R.vx * 0.55; R.sq = Math.max(R.sq, 0.12); }
  if (R.y < top + r) { R.y = top + r; if (R.vy < 0) { R.vy = -R.vy * 0.5; R.sq = Math.max(R.sq, 0.16); } }
  if (R.y > bot - r) {
    R.y = bot - r;
    if (R.vy > 60) {
      R.sq = Math.max(R.sq, clamp(R.vy / 3600, 0.06, 0.3));
      if (R.vy > 420 && R.sfxT <= 0) { SFX.boing(R.vy / 500); R.sfxT = 0.12; }
      R.vy = -R.vy * 0.42;
    } else R.vy = 0;
    R.vx *= Math.exp(-3.2 * dt);
  }
  R.sfxT -= dt;

  /* --- 스쿼시/회전 --- */
  R.sq += (0 - R.sq) * clamp(dt * 9, 0, 1);
  R.rot += R.rotV * dt;
  R.rotV *= Math.exp(-2.6 * dt);

  /* --- 파티클 --- */
  const absorbR = st.absorb;
  const pullRange = (150 + 90 * Math.min(1, Math.hypot(R.vx, R.vy) / 800)) * SC * (absorbR > 1 ? 1.35 : 1);
  for (let i = R.parts.length - 1; i >= 0; i--) {
    const p = R.parts[i];
    if (p.born > 0 && p.life && R.t - p.born > p.life) { R.parts.splice(i, 1); continue; }
    p.x += p.vx * dt; p.y += p.vy * dt;
    p.rot += p.vr * dt;
    p.vx *= Math.exp(-0.55 * dt); p.vy *= Math.exp(-0.45 * dt);
    if (p.type === 'mote'){ continue; }
    p.vy += Math.sin(R.t * 1.3 + p.rot) * 9 * SC * dt;
    p.vy -= 3 * SC * dt;
    if (p.y < top + p.r) { p.y = top + p.r; p.vy = Math.abs(p.vy) * 0.5; }
    if (p.y > bot - p.r) { p.y = bot - p.r; p.vy = -Math.abs(p.vy) * 0.4; }
    if (p.x < left) { p.x = left; p.vx = Math.abs(p.vx); }
    if (p.x > right) { p.x = right; p.vx = -Math.abs(p.vx); }
    const dx = R.x - p.x, dy = R.y - p.y;
    const d = Math.hypot(dx, dy) || 1;
    if (d < pullRange) {
      const f = (1 - d / pullRange) * 320 * absorbR;
      p.vx += dx / d * f * dt;
      p.vy += dy / d * f * dt;
    }
    if (d < r + p.r * 0.9) {
      /* 흡수 */
      const gain = p.gain * (0.8 + Math.random() * 0.4) * (absorbR > 1 ? 1.12 : 1);
      R.grow = Math.min(1, R.grow + gain);
      addFloat(p.x, p.y - 6, '+', p.type === 'snot' ? '#A8E24E' : '#E9FFB4', 11);
      for (let k = 0; k < 3; k++) {
        addMote(p.x, p.y, rand(-70, 70), rand(-80, 20), hexA(p.c, .9), rand(1.2, 2.7) * SC, 0.4);
      }
      R.parts.splice(i, 1);
      if (Math.random() < 0.6) SFX.absorb();
      continue;
    }
  }

  /* --- 콧털 흡수 --- */
  for (let i = 0; i < R.hairs.length; i++) {
    const h = R.hairs[i];
    if (h.used > 0) { h.used -= dt; continue; }
    const tip = hairTip(h, R.t);
    if (Math.hypot(tip.x - R.x, tip.y - R.y) < r + 16 * SC) {
      h.used = 4.5;
      R.grow = Math.min(1, R.grow + 0.055);
      addFloat(tip.x, tip.y, '콧털 +5%', '#DCFF8A', 13);
      SFX.grow();
      for (let k = 0; k < 8; k++) addMote(tip.x, tip.y, rand(-140, 140), rand(-140, 60), 'rgba(60,30,20,.9)', rand(1.5, 3) * SC, 0.6);
    }
  }

  /* --- 진화 --- */
  while (R.stage < 5 && R.grow >= STAGE_CUTS[R.stage]) {
    R.stage++;
    const s = STAGES[R.stage];
    R.shine = 1;
    SFX.evolve();
    toast(s.n + ' 진화!', s.d, '✨', 3000, 'gold');
    for (let k = 0; k < 22; k++) addMote(R.x, R.y, rand(-220, 220), rand(-260, 40), hexA(s.c, .9), rand(1.6, 4) * SC, 0.9);
    addFloat(R.x, R.y - r - 16, 'EVOLVE!', '#FFE97A', 16);
    if (navigator.vibrate) { try { navigator.vibrate(30); } catch (e) { } }
  }
  if (R.shine > 0) R.shine = Math.max(0, R.shine - dt * 1.6);

  /* --- 최대치 --- */
  if (R.grow >= 1) {
    R.grow = 1;
    if (!R.maxed) { R.maxed = true; R.maxT = 0; SFX.fanfare(); toast('코딱지 MAX!', '곧 발사됩니다', '💥', 1600, 'gold'); }
    R.maxT += dt;
    if (R.maxT > 1.25) fireNow();
  }

  /* --- 트레일 & 플로팅 --- */
  if (Math.hypot(R.vx, R.vy) > 120) {
    R.trail.push({ x: R.x, y: R.y, r: r, a: 0.5 });
    if (R.trail.length > 26) R.trail.shift();
  }
  for (let i = R.trail.length - 1; i >= 0; i--) {
    R.trail[i].a -= dt * 2.2;
    if (R.trail[i].a <= 0) R.trail.splice(i, 1);
  }
  for (let i = R.floats.length - 1; i >= 0; i--) {
    const f = R.floats[i]; f.t += dt; f.y -= 34 * dt;
    if (f.t > f.life) R.floats.splice(i, 1);
  }

  updateRollHUD(false);
}

let lastHud = 0;
function updateRollHUD(force) {
  const now = performance.now();
  if (!force && now - lastHud < 70) return;
  lastHud = now;
  const grow = clamp(R.grow, 0, 1);
  const mm = 4 + 96 * Math.pow(grow, 0.75);
  const g = 0.9 + 360 * Math.pow(grow, 1.7);
  const bar = $('#growBar');
  if (bar) bar.style.width = (grow * 100).toFixed(1) + '%';
  const size = $('#growSize'); if (size) size.textContent = '지름 ' + mm.toFixed(1) + 'mm';
  const wt = $('#growWeight'); if (wt) wt.textContent = g < 10 ? g.toFixed(1) + 'g' : Math.round(g) + 'g';
  const pc = $('#growPct'); if (pc) pc.textContent = Math.round(grow * 100) + '%';
  const chip = $('#stageChip'); if (chip) chip.textContent = (R.stage + 1) + '단계 · ' + STAGES[R.stage].n;
  const fp = $('#firePow');
  if (fp) fp.textContent = '파워 ' + Math.round((0.42 + 0.58 * grow) * 100) + '%';
  const fb = $('#fireBtn');
  if (fb) {
    fb.classList.toggle('ready', grow > 0.35);
    fb.classList.toggle('max', grow >= 1);
    const t = fb.querySelector('.fb-txt');
    if (t) t.textContent = grow >= 1 ? 'MAX 발사!' : grow > 0.55 ? '발사!' : '발사 준비!';
  }
}

function fireNow() {
  if (MODE !== 'roll') return;
  audioResume();
  SFX.pop(0.7 + R.grow);
  if (navigator.vibrate) { try { navigator.vibrate(40); } catch (e) { } }
  startFly(R.grow, R.stage);
}

/* ------------------------------ 굴리기 렌더 ------------------------------ */
function drawNostrilBase(c, t, hairs) {
  /* 깊은 콧구멍 터널 */
  const bg = c.createLinearGradient(0, 0, 0, H);
  bg.addColorStop(0, '#B26371');
  bg.addColorStop(0.14, '#833749');
  bg.addColorStop(0.42, '#43141F');
  bg.addColorStop(0.72, '#4A1623');
  bg.addColorStop(1, '#93485A');
  c.fillStyle = bg;
  c.fillRect(0, 0, W, H);

  const dark = c.createRadialGradient(W * 0.5, H * 0.56, H * 0.02, W * 0.5, H * 0.56, Math.max(W, H) * 0.66);
  dark.addColorStop(0, 'rgba(6,1,4,.62)');
  dark.addColorStop(0.5, 'rgba(18,4,9,.22)');
  dark.addColorStop(1, 'rgba(0,0,0,0)');
  c.fillStyle = dark; c.fillRect(0, 0, W, H);

  /* 점막 주름 */
  c.save();
  c.lineCap = 'round';
  for (let i = 0; i < 9; i++) {
    const yy = H * (0.30 + i * 0.072);
    c.strokeStyle = i % 2 ? 'rgba(255,170,175,.05)' : 'rgba(40,5,12,.14)';
    c.lineWidth = 5 + (i % 3) * 3;
    c.beginPath();
    c.moveTo(-20, yy + 14);
    c.bezierCurveTo(W * 0.28, yy - 24, W * 0.7, yy + 26, W + 20, yy - 8);
    c.stroke();
  }
  c.restore();

  /* 위쪽 살 */
  const topEdge = function (x) { return rollTopAt(x); };
  const tg = c.createLinearGradient(0, 0, 0, H * 0.34);
  tg.addColorStop(0, '#F6C3C4');
  tg.addColorStop(0.3, '#DB8C97');
  tg.addColorStop(0.7, '#AE5162');
  tg.addColorStop(1, '#8B3445');
  c.beginPath();
  c.moveTo(-2, -2);
  c.lineTo(W + 2, -2);
  c.lineTo(W + 2, topEdge(W));
  for (let x = W; x >= 0; x -= 10) c.lineTo(x, topEdge(x));
  c.closePath();
  c.fillStyle = tg; c.fill();

  /* 윗벽 조직 결 */
  c.save();
  c.beginPath();
  c.moveTo(-2, -2); c.lineTo(W + 2, -2); c.lineTo(W + 2, topEdge(W));
  for (let x = W; x >= 0; x -= 10) c.lineTo(x, topEdge(x));
  c.closePath(); c.clip();
  const ve = mulberry32(8081);
  for (let i = 0; i < 26; i++) {
    const x = ve() * W, y = ve() * H * 0.25;
    c.fillStyle = ve() > 0.5 ? 'rgba(255,220,218,.10)' : 'rgba(120,40,55,.14)';
    c.beginPath(); c.ellipse(x, y, 18 + ve() * 50, 8 + ve() * 18, ve() * 3, 0, TAU); c.fill();
  }
  c.restore();

  /* 윗벽 림 (젖은 점막) */
  c.save();
  c.beginPath();
  for (let x = 0; x <= W; x += 8) { if (x === 0) c.moveTo(x, topEdge(x)); else c.lineTo(x, topEdge(x)); }
  c.strokeStyle = 'rgba(255,235,232,.55)'; c.lineWidth = 3; c.stroke();
  c.strokeStyle = 'rgba(255,190,195,.22)'; c.lineWidth = 9; c.stroke();
  c.strokeStyle = 'rgba(60,10,20,.45)'; c.lineWidth = 14; c.stroke();
  c.restore();

  /* 아래쪽 살 */
  const botEdge = function (x) { return rollBotAt(x); };
  const bg2 = c.createLinearGradient(0, H * 0.74, 0, H);
  bg2.addColorStop(0, '#7E2C3E');
  bg2.addColorStop(0.28, '#AC5264');
  bg2.addColorStop(0.62, '#D48C96');
  bg2.addColorStop(1, '#F0C0BE');
  c.beginPath();
  c.moveTo(-2, H + 2);
  c.lineTo(W + 2, H + 2);
  c.lineTo(W + 2, botEdge(W));
  for (let x = W; x >= 0; x -= 10) c.lineTo(x, botEdge(x));
  c.closePath();
  c.fillStyle = bg2; c.fill();
  c.save();
  c.beginPath();
  for (let x = 0; x <= W; x += 8) { if (x === 0) c.moveTo(x, botEdge(x)); else c.lineTo(x, botEdge(x)); }
  c.strokeStyle = 'rgba(255,215,210,.5)'; c.lineWidth = 2.5; c.stroke();
  c.strokeStyle = 'rgba(70,15,25,.4)'; c.lineWidth = 12; c.stroke();
  c.restore();

  /* 안쪽 그늘 */
  const topShadow = c.createLinearGradient(0, topEdge(W / 2), 0, topEdge(W / 2) + H * 0.16);
  topShadow.addColorStop(0, 'rgba(20,2,7,.55)');
  topShadow.addColorStop(1, 'rgba(20,2,7,0)');
  c.fillStyle = topShadow;
  c.fillRect(0, topEdge(W / 2), W, H * 0.16);
  const botShadow = c.createLinearGradient(0, botEdge(W / 2), 0, botEdge(W / 2) - H * 0.12);
  botShadow.addColorStop(0, 'rgba(20,2,7,.45)');
  botShadow.addColorStop(1, 'rgba(20,2,7,0)');
  c.fillStyle = botShadow;
  c.fillRect(0, botEdge(W / 2) - H * 0.12, W, H * 0.12);

  /* 점막 줄기 */
  c.save();
  c.lineCap = 'round';
  for (let i = 0; i < 3; i++) {
    const x = W * (0.24 + i * 0.27);
    const y0 = topEdge(x) + 2;
    const len = (44 + i * 26) * SC;
    const sway = Math.sin(t * 0.9 + i * 2.1) * 7;
    c.strokeStyle = 'rgba(255,225,220,.20)';
    c.lineWidth = 4 - i * 0.7;
    c.beginPath();
    c.moveTo(x, y0);
    c.quadraticCurveTo(x + sway, y0 + len * 0.6, x + sway * 1.6, y0 + len);
    c.stroke();
    c.fillStyle = 'rgba(255,235,230,.30)';
    c.beginPath(); c.arc(x + sway * 1.6, y0 + len, 3.4 - i * 0.5, 0, TAU); c.fill();
  }
  c.restore();

  /* 콧털 */
  c.save();
  c.lineCap = 'round';
  for (let i = 0; i < hairs.length; i++) {
    const h = hairs[i];
    if (h.used > 0) continue;
    const tip = hairTip(h, t);
    const baseY = topEdge(h.x);
    c.strokeStyle = 'rgba(30,15,10,.92)';
    c.lineWidth = h.w;
    c.beginPath();
    c.moveTo(h.x, baseY + 2);
    c.quadraticCurveTo(h.x + Math.sin(t * 1.1 + h.phase) * 9, baseY + h.len * 0.55, tip.x, tip.y);
    c.stroke();
    c.fillStyle = 'rgba(46,25,16,.95)';
    c.beginPath(); c.arc(tip.x, tip.y, h.w * 1.6, 0, TAU); c.fill();
  }
  c.restore();

  /* 조명 */
  const lamp = c.createRadialGradient(W * 0.5, -H * 0.08, 10, W * 0.5, H * 0.16, H * 0.95);
  lamp.addColorStop(0, 'rgba(255,245,235,.22)');
  lamp.addColorStop(0.5, 'rgba(255,220,220,.05)');
  lamp.addColorStop(1, 'rgba(0,0,0,0)');
  c.fillStyle = lamp; c.fillRect(0, 0, W, H);

  /* 가장자리 어둡게 */
  const vg = c.createLinearGradient(0, 0, W, 0);
  vg.addColorStop(0, 'rgba(20,2,8,.42)');
  vg.addColorStop(0.16, 'rgba(20,2,8,0)');
  vg.addColorStop(0.84, 'rgba(20,2,8,0)');
  vg.addColorStop(1, 'rgba(20,2,8,.42)');
  c.fillStyle = vg; c.fillRect(0, 0, W, H);
}

function drawParticle(c, p, t) {
  if (p.type === 'mote') {
    c.globalAlpha = clamp(1 - (t - p.born) / (p.life || .6), 0, 1) * 0.9;
    c.fillStyle = p.c;
    c.beginPath(); c.arc(p.x, p.y, p.r, 0, TAU); c.fill();
    c.globalAlpha = 1;
    return;
  }
  c.save();
  c.translate(p.x, p.y);
  c.rotate(p.rot);
  if (p.type === 'dust') {
    c.fillStyle = 'rgba(214,199,175,.95)';
    c.beginPath();
    for (let i = 0; i < 5; i++) {
      const a = i / 5 * TAU;
      const rr = p.r * (0.68 + (i % 2) * 0.42);
      c.lineTo(Math.cos(a) * rr, Math.sin(a) * rr);
    }
    c.closePath(); c.fill();
    c.fillStyle = 'rgba(255,255,255,.35)';
    c.beginPath(); c.arc(-p.r * .2, -p.r * .2, p.r * .28, 0, TAU); c.fill();
  } else if (p.type === 'pollen') {
    c.fillStyle = '#FFE36B';
    c.beginPath(); c.arc(0, 0, p.r, 0, TAU); c.fill();
    c.strokeStyle = 'rgba(226,182,40,.75)'; c.lineWidth = 1.4;
    for (let i = 0; i < 6; i++) {
      const a = i / 6 * TAU;
      c.beginPath(); c.moveTo(Math.cos(a) * p.r, Math.sin(a) * p.r);
      c.lineTo(Math.cos(a) * p.r * 1.55, Math.sin(a) * p.r * 1.55); c.stroke();
    }
  } else if (p.type === 'lint') {
    c.fillStyle = 'rgba(222,210,236,.92)';
    c.beginPath();
    for (let i = 0; i < 7; i++) {
      const a = i / 7 * TAU;
      const rr = p.r * (0.75 + Math.sin(i * 2.7) * 0.3);
      c.lineTo(Math.cos(a) * rr, Math.sin(a) * rr);
    }
    c.closePath(); c.fill();
    c.strokeStyle = 'rgba(255,255,255,.4)'; c.lineWidth = 1; c.stroke();
  } else {
    const g = c.createRadialGradient(-p.r * .3, -p.r * .35, 1, 0, 0, p.r);
    g.addColorStop(0, '#D8FF9A'); g.addColorStop(.6, '#A8E24E'); g.addColorStop(1, '#5E9B22');
    c.fillStyle = g;
    c.beginPath(); c.ellipse(0, 0, p.r, p.r * 0.88, 0, 0, TAU); c.fill();
    c.fillStyle = 'rgba(20,40,10,.75)';
    c.beginPath(); c.arc(-p.r * .18, 0, p.r * .22, 0, TAU); c.fill();
    c.beginPath(); c.arc(p.r * .3, 0, p.r * .22, 0, TAU); c.fill();
  }
  c.restore();
}

function drawRollScene(t) {
  const c = ctx;
  c.save();
  drawNostrilBase(c, t, R.hairs);

  /* 손가락 자국 (촉촉한 자국) */
  for (let i = 0; i < R.trail.length; i++) {
    const p = R.trail[i];
    c.globalAlpha = p.a * 0.16;
    c.fillStyle = '#B7F06A';
    c.beginPath(); c.arc(p.x, p.y, p.r * 0.62, 0, TAU); c.fill();
  }
  c.globalAlpha = 1;

  /* 파티클 */
  for (let i = 0; i < R.parts.length; i++) drawParticle(c, R.parts[i], R.t);

  const r = boogerR();

  /* 바닥 그림자 */
  const botY = rollBotAt(R.x);
  const sh = clamp(1 - (botY - R.y) / (H * 0.55), 0.12, 1);
  c.globalAlpha = 0.32 * sh;
  c.fillStyle = '#2A0810';
  c.beginPath(); c.ellipse(R.x, botY - r * 0.12, r * (1.05 + sh * 0.2), r * 0.3, 0, 0, TAU); c.fill();
  c.globalAlpha = 1;

  /* 몸통 + 표정 */
  c.save();
  c.translate(R.x, R.y + Math.sin(t * 2.2) * 1.2);
  c.rotate(clamp(R.rot, -0.5, 0.5) * 0.5);
  const sq = R.sq || 0;
  c.scale(1 + sq * 0.55, 1 - sq * 0.45);
  /* 오라 */
  if (R.shine > 0 || R.stage >= 4) {
    const ag = c.createRadialGradient(0, 0, r * 0.6, 0, 0, r * (1.5 + R.shine * 0.4));
    ag.addColorStop(0, hexA(STAGES[R.stage].c, 0.28));
    ag.addColorStop(1, 'rgba(0,0,0,0)');
    c.fillStyle = ag;
    c.beginPath(); c.arc(0, 0, r * 1.8, 0, TAU); c.fill();
  }
  drawBoogerBody(c, r, S.skin, R.stage, t, 1.7);
  drawBoogerFace(c, r, S.skin, t, { wob: 0.045, blink: (Math.sin(t * 1.3) > 0.992 ? 1 : 0) });
  c.restore();

  /* 손가락 */
  if (R.finger.on) {
    drawFinger(c, R.finger.x, R.finger.y, R.finger.a, R.finger.press);
  }

  /* 플로팅 텍스트 */
  c.save();
  c.textAlign = 'center';
  for (let i = 0; i < R.floats.length; i++) {
    const f = R.floats[i];
    const k = f.t / f.life;
    c.globalAlpha = clamp(1 - k, 0, 1);
    c.font = '800 ' + f.size + 'px Pretendard, sans-serif';
    c.lineWidth = 3; c.strokeStyle = 'rgba(10,20,6,.55)';
    c.strokeText(f.txt, f.x, f.y);
    c.fillStyle = f.c; c.fillText(f.txt, f.x, f.y);
  }
  c.globalAlpha = 1;
  c.restore();

  /* 가장자리 어둡게 */
  const vg = c.createRadialGradient(W / 2, H / 2, Math.min(W, H) * 0.32, W / 2, H / 2, Math.max(W, H) * 0.72);
  vg.addColorStop(0, 'rgba(0,0,0,0)');
  vg.addColorStop(1, 'rgba(8,2,6,.72)');
  c.fillStyle = vg; c.fillRect(0, 0, W, H);
  c.restore();
}

/* 타이틀 배경 (어트랙트) */
const TITLE_HAIRS = [];
function drawTitleScene(t) {
  const c = ctx;
  if (!TITLE_HAIRS.length) TITLE_HAIRS.push.apply(TITLE_HAIRS, makeHairs(W < 500 ? 8 : 12));
  c.save();
  drawNostrilBase(c, t, TITLE_HAIRS);

  const sk = SKIN(S.skin);

  /* 부유 먼지 */
  for (let i = 0; i < 26; i++) {
    const a = t * 0.22 + i * 2.1;
    const x = W * 0.5 + Math.cos(a * 1.13 + i) * W * 0.44;
    const y = H * 0.55 + Math.sin(a * 0.83 + i * 1.7) * H * 0.34;
    c.globalAlpha = 0.10 + (Math.sin(a * 2 + i) + 1) * 0.07;
    c.fillStyle = i % 4 === 0 ? '#FFE36B' : '#E6D8C4';
    c.beginPath(); c.arc(x, y, 1.5 + (i % 4) * 0.8, 0, TAU); c.fill();
  }
  c.globalAlpha = 1;

  /* 가운데 은은한 빛 */
  const gl = c.createRadialGradient(W * 0.5, H * 0.42, 10, W * 0.5, H * 0.42, Math.min(W, H) * 0.55);
  gl.addColorStop(0, hexA(sk.aura, 0.14));
  gl.addColorStop(1, 'rgba(0,0,0,0)');
  c.fillStyle = gl;
  c.fillRect(0, 0, W, H);

  /* 작은 코딱지 방울 몇 개 */
  const bubbles = [
    { x: 0.12, y: 0.34, r: 0.026, sp: 0.7 },
    { x: 0.86, y: 0.28, r: 0.020, sp: 0.9 },
    { x: 0.78, y: 0.62, r: 0.032, sp: 0.55 },
    { x: 0.18, y: 0.70, r: 0.022, sp: 0.8 }
  ];
  bubbles.forEach(function (b, i) {
    const x = W * b.x + Math.sin(t * b.sp + i) * 14;
    const y = H * b.y + Math.cos(t * b.sp * 1.3 + i) * 12;
    const r = Math.min(W, H) * b.r;
    c.save();
    c.globalAlpha = 0.85;
    c.translate(x, y);
    drawBoogerBody(c, r, SKINS[i % SKINS.length].id, 0, t, i * 2.2);
    c.restore();
  });

  const vg = c.createRadialGradient(W / 2, H / 2, Math.min(W, H) * 0.3, W / 2, H / 2, Math.max(W, H) * 0.72);
  vg.addColorStop(0, 'rgba(0,0,0,0)');
  vg.addColorStop(1, 'rgba(6,2,8,.78)');
  c.fillStyle = vg; c.fillRect(0, 0, W, H);
  c.restore();
}

/* ==========================================================================
   9. 2단계 · 콧구멍 밖으로 튕겨 날리기
   ========================================================================== */
const GRAV = 1250;
const M_PER_PX = 0.5;
const ZONES = [
  { m: 0, n: '콧구멍' },
  { m: 120, n: '내 방' },
  { m: 400, n: '골목길' },
  { m: 800, n: '도시 상공' },
  { m: 1600, n: '빌딩숲' },
  { m: 2500, n: '구름 위' },
  { m: 3600, n: '성층권' },
  { m: 4800, n: '우주' }
];
const GRADES = [
  { min: 4500, g: 'SSS', n: '은하계 코딱지' },
  { min: 3200, g: 'SS', n: '성층권 돌파' },
  { min: 2000, g: 'S', n: '구름 관통' },
  { min: 1200, g: 'A', n: '빌딩숲 정복' },
  { min: 700, g: 'B', n: '도시 탈출' },
  { min: 350, g: 'C', n: '골목 끝' },
  { min: 150, g: 'D', n: '창문 밖' },
  { min: 0, g: 'E', n: '방 안' }
];
const ZONE_LINE = [
  '이불 속에서 멈췄습니다. 다시 도전!',
  '창문은 넘었다. 근데 골목이 끝이 아니다.',
  '골목까지 날았다. 동네 애들이 다 봤다.',
  '도시 상공 진입. 비둘기들이 피했다.',
  '빌딩숲 관통. 항공관제실에서 전화 왔다.',
  '구름 위. 이제 하늘은 네 것이다.',
  '성층권 돌파. 오존층이 아파한다.',
  '우주 도달. 외계인도 코를 만졌다.'
];

const F = {
  phase: 'aim', t: 0, x: 0, y: -150, vx: 0, vy: 0, r: 40, rot: 0,
  dist: 0, maxX: 0, maxAlt: 0, boostsLeft: 0, boostsMax: 0, boostsUsed: 0,
  trail: [], objects: [], hits: 0, stopT: 0, ended: false, shake: 0,
  grow: 0.5, stage: 0, zone: -1, flash: 0, sq: 0, launchT: 0,
  aim: { on: false, sx: 0, sy: 0, x: 0, y: 0, power: 0, angle: -0.85 },
  cam: { x: 0, y: 0, s: 1.02, tx: 0, ty: 0, ts: 1.02 },
  dust: [], result: null, speedTrail: 0
};

function buildObjects() {
  F.objects = [];
  const rnd = mulberry32(7001 + (S.plays * 977) % 60013 + randi(0, 400));
  let x = 780;
  let i = 0;
  while (x < 13200) {
    const roll = rnd();
    let type = 'cloud';
    let y = 0, r = 40;
    if (roll < 0.10) { type = 'tramp'; }
    else if (roll < 0.30) { type = 'bird'; }
    else if (roll < 0.42) { type = 'pole'; }
    else if (roll < 0.56) { type = 'plane'; }
    else if (roll < 0.70) { type = 'firework'; }
    else { type = 'cloud'; }

    if (type === 'tramp') { y = -16; r = 52; }
    else if (type === 'pole') { y = -150; r = 34; }
    else if (type === 'bird') { y = -260 - rnd() * 900; r = 26; }
    else if (type === 'plane') { y = -760 - rnd() * 900; r = 62; }
    else if (type === 'firework') { y = -320 - rnd() * 1000; r = 24; }
    else { y = -520 - rnd() * 1500; r = 70 + rnd() * 60; }

    F.objects.push({
      type: type, x: x, y: y, r: r, done: false, pop: 0,
      ph: rnd() * TAU, amp: 20 + rnd() * 40, spd: 0.6 + rnd() * 0.7,
      seed: Math.floor(rnd() * 9999)
    });
    x += 300 + rnd() * 240;
    i++;
  }
  /* 첫 트램펄린은 1,200m 지점에 고정 */
  let hasTramp = false;
  for (let k = 0; k < F.objects.length; k++) if (F.objects[k].type === 'tramp') hasTramp = true;
  if (!hasTramp) F.objects.push({ type: 'tramp', x: 2400, y: -16, r: 52, done: false, pop: 0, ph: 0, amp: 0, spd: 1 });
}

function startFly(grow, stage) {
  MODE = 'fly';
  F.phase = 'aim';
  F.t = 0; F.ended = false;
  F.grow = clamp(grow, 0.12, 1);
  F.stage = clamp(stage || 0, 0, 5);
  F.r = (26 + 58 * F.grow) * SC;
  F.x = 0; F.y = -(150 + F.r * 0.5);
  F.vx = 0; F.vy = 0; F.dist = 0; F.maxX = 0; F.maxAlt = 0;
  const st = stats();
  F.boostsMax = st.boosters; F.boostsLeft = st.boosters; F.boostsUsed = 0;
  F.hits = 0; F.trail = []; F.dust = []; F.stopT = 0; F.zone = -1;
  F.flash = 0; F.shake = 0; F.sq = 0; F.launchT = 0; F.rot = 0;
  F.aim = { on: false, sx: 0, sy: 0, x: 0, y: 0, power: 0, angle: -0.85 };
  buildObjects();
  F.cam.x = 20; F.cam.y = -H * 0.20; F.cam.s = 0.90;
  setModeUI('fly');
  const tw = $('#toastWrap'); if (tw) tw.innerHTML = '';
  updateBoostPips();
  const hint = $('#flyHint');
  if (hint) { hint.textContent = '뒤로 당겼다 놓으면 발사!'; hint.classList.remove('hide'); }
  const aim = $('#aimBar'); if (aim) aim.classList.remove('on');
  toast('발사 각도를 잡아요', '코딱지에서 뒤로 당겨 새총처럼!', '🎯', 2400);
}

function updateBoostPips() {
  const box = $('#boostPips');
  if (!box) return;
  let html = '';
  for (let i = 0; i < F.boostsMax; i++) html += '<i class="' + (i < F.boostsLeft ? 'on' : '') + '"></i>';
  box.innerHTML = html;
}

function aimVector() {
  const a = F.aim;
  const dx = a.x - a.sx, dy = a.y - a.sy;
  const len = Math.hypot(dx, dy);
  const power = clamp(len / (Math.min(W, H) * 0.42), 0, 1);
  let ang = Math.atan2(-dy, -dx);
  if (ang > -0.12) ang = -0.12;
  if (ang < -1.45) ang = -1.45;
  return { power: power, angle: ang, len: len };
}

function launch() {
  const v = aimVector();
  const st = stats();
  const power = v.power;
  const speed = (520 + 800 * power) * st.launch * (0.60 + 0.70 * F.grow);
  F.vx = Math.cos(v.angle) * speed;
  F.vy = Math.sin(v.angle) * speed;
  F.phase = 'fly';
  F.launchT = 0;
  F.shake = Math.min(16, 6 + power * 10);
  SFX.pop(0.7 + power * 0.8);
  if (navigator.vibrate) { try { navigator.vibrate([20, 30, 20]); } catch (e) { } }
  for (let i = 0; i < 26; i++) {
    F.dust.push({
      x: F.x, y: F.y, vx: F.vx * 0.1 + rand(-180, 180), vy: F.vy * 0.1 + rand(-180, 120),
      r: rand(1.5, 4) * SC, life: rand(0.4, 0.9), t: 0, c: 'rgba(190,240,120,.8)'
    });
  }
  const hint = $('#flyHint');
  if (hint) { hint.textContent = '화면을 탭하면 공중 부스터!'; hint.classList.remove('hide'); setTimeout(function () { if (hint) hint.classList.add('hide'); }, 2600); }
  const aim = $('#aimBar'); if (aim) aim.classList.remove('on');
}

function boost() {
  if (F.phase !== 'fly' || F.boostsLeft <= 0 || F.ended) return;
  F.boostsLeft--;
  F.boostsUsed++;
  F.vx += 340;
  F.vy -= 760;
  F.flash = 1;
  F.shake = Math.max(F.shake, 6);
  SFX.boost();
  if (navigator.vibrate) { try { navigator.vibrate(25); } catch (e) { } }
  updateBoostPips();
  const sx = W2S(F.x, F.y);
  for (let i = 0; i < 20; i++) {
    F.dust.push({
      x: F.x + rand(-20, 20), y: F.y + rand(-20, 20),
      vx: -F.vx * 0.2 + rand(-160, 60), vy: -F.vy * 0.2 + rand(-60, 200),
      r: rand(2, 5) * SC, life: rand(0.3, 0.7), t: 0, c: 'rgba(180,255,120,.85)'
    });
  }
  addFlyText(sx.x, sx.y - 40, '부스터!', '#C9FF7A');
}

function addFlyText(x, y, txt, col) {
  F.dust.push({ x: 0, y: 0, vx: 0, vy: 0, r: 0, life: 1, t: 0, c: col, txt: txt, sx: x, sy: y });
}

function objHit(o) {
  o.done = true;
  o.pop = 1;
  F.hits++;
  F.shake = Math.max(F.shake, 7);
  const sx = W2S(o.x, o.y);
  let label = '';
  if (o.type === 'tramp') {
    const sp = Math.max(-F.vy, 620) * 1.05;
    F.vy = -Math.min(1150, sp);
    F.vx += 50;
    label = '트램펄린!!';
    SFX.hit('tramp');
  } else if (o.type === 'bird') {
    F.vx += 80; F.vy -= 300;
    label = '새한테 맞음';
    SFX.hit('bird');
  } else if (o.type === 'pole') {
    F.vx += 130; F.vy = Math.min(F.vy, -420);
    label = '전봇대 강타';
    SFX.hit('pole');
  } else if (o.type === 'plane') {
    F.vx += 380; F.vy = Math.min(F.vy, -620);
    label = '비행기 기류!';
    SFX.hit('plane');
  } else if (o.type === 'firework') {
    F.vx += 300; F.vy -= 900;
    label = '폭죽 폭발!';
    SFX.hit('firework');
  }
  addFlyText(sx.x, sx.y - 30, label, '#FFE97A');
  const col = o.type === 'firework' ? 'rgba(255,200,90,.95)' : o.type === 'plane' ? 'rgba(200,235,255,.9)' : 'rgba(200,255,140,.9)';
  for (let i = 0; i < 18; i++) {
    F.dust.push({
      x: o.x + rand(-10, 10), y: o.y + rand(-10, 10),
      vx: rand(-260, 260), vy: rand(-260, 160),
      r: rand(1.6, 4.5) * SC, life: rand(0.35, 0.8), t: 0, c: col
    });
  }
  if (navigator.vibrate) { try { navigator.vibrate(18); } catch (e) { } }
}

function updateFly(dt) {
  F.t += dt;
  if (F.phase === 'aim') {
    if (F.aim.on) {
      const v = aimVector();
      F.aim.power = v.power;
      F.aim.angle = v.angle;
      const bar = $('#aimFill');
      if (bar) bar.style.width = (v.power * 100).toFixed(0) + '%';
    }
    F.cam.s = lerp(F.cam.s, 0.90, dt * 4);
    F.cam.x = lerp(F.cam.x, 20, dt * 4);
    F.cam.y = lerp(F.cam.y, -H * 0.20, dt * 4);
    return;
  }
  if (F.phase === 'fly') {
    /* 시간 연출: 정점 근처 살짝 슬로우 */
    let k = 1;
    if (Math.abs(F.vy) < 190 && -F.y > 420) k = 0.82;
    const d = dt * k;
    F.launchT += dt;
    const sp = Math.hypot(F.vx, F.vy);
    const dragA = stats().dragK * sp * sp;
    if (sp > 0.01) {
      F.vx -= (F.vx / sp) * dragA * d;
      F.vy -= (F.vy / sp) * dragA * d;
    }
    F.vy += GRAV * d;
    F.x += F.vx * d;
    F.y += F.vy * d;
    F.rot = Math.atan2(F.vy, F.vx) * 0.22;
    F.sq = clamp(sp / 9000, 0, 0.16);

    /* 바닥 */
    if (F.y > -F.r) {
      F.y = -F.r;
      if (F.vy > 90) {
        const rest = stats().bounce;
        F.vy = -F.vy * rest;
        F.vx *= 0.84;
        F.shake = Math.max(F.shake, clamp(F.vy / -260, 2, 9));
        SFX.boing(clamp(-F.vy / 600, 0.5, 2));
        if (navigator.vibrate) { try { navigator.vibrate(14); } catch (e) { } }
        for (let i = 0; i < 7; i++) {
          F.dust.push({
            x: F.x + rand(-F.r, F.r), y: -2, vx: rand(-90, 90), vy: rand(-160, -20),
            r: rand(1.5, 3.4) * SC, life: rand(0.3, 0.6), t: 0, c: 'rgba(210,240,180,.6)'
          });
        }
      } else {
        F.vy = 0;
        F.vx *= Math.exp(-1.7 * dt);
      }
    }

    /* 오브젝트 충돌 */
    for (let i = 0; i < F.objects.length; i++) {
      const o = F.objects[i];
      if (o.done || o.type === 'cloud') continue;
      if (Math.abs(o.x - F.x) > 260) continue;
      let ox = o.x;
      if (o.type === 'bird') ox += Math.sin(F.t * o.spd + o.ph) * o.amp;
      const dx = F.x - ox, dy = F.y - o.y;
      const rr = (o.type === 'pole' ? 26 : o.r) + F.r * 0.86;
      if (dx * dx + dy * dy < rr * rr) objHit(o);
    }

    /* 비거리 */
    if (F.x > F.maxX) F.maxX = F.x;
    if (-F.y > F.maxAlt) F.maxAlt = -F.y;
    F.dist = Math.max(0, F.maxX * M_PER_PX);
    const zi = zoneIndex(F.dist);
    if (zi !== F.zone) {
      if (F.zone >= 0) {
        toast(ZONES[zi].n + ' 진입!', Math.round(F.dist) + 'm 돌파', '📍', 1500);
        SFX.coin();
      }
      F.zone = zi;
      const zt = $('#zoneTag'); if (zt) zt.textContent = ZONES[zi].n;
    }

    /* 정지 판정 */
    const grounded = F.y > -F.r - 3;
    if (grounded) {
      F.vx *= Math.exp(-2.6 * dt);
      if (Math.abs(F.vx) < 80) F.vx *= Math.exp(-4 * dt);
    }
    if ((grounded && Math.abs(F.vx) < 65 && Math.abs(F.vy) < 140) || F.t > 15) {
      F.stopT += dt;
    } else F.stopT = Math.max(0, F.stopT - dt * 0.4);
    if (F.stopT > 0.7 || F.x > 13600) {
      endFlight();
      return;
    }

    /* 트레일 */
    F.speedTrail += dt;
    if (F.speedTrail > 0.035) {
      F.speedTrail = 0;
      F.trail.push({ x: F.x, y: F.y, r: F.r });
      if (F.trail.length > 90) F.trail.shift();
    }
  }

  /* 먼지 */
  for (let i = F.dust.length - 1; i >= 0; i--) {
    const p = F.dust[i];
    p.t += dt;
    if (p.txt) { p.sy -= 40 * dt; if (p.t > p.life) F.dust.splice(i, 1); continue; }
    p.x += p.vx * dt; p.y += p.vy * dt;
    p.vy += 500 * dt;
    if (p.t > p.life) F.dust.splice(i, 1);
  }
  if (F.flash > 0) F.flash = Math.max(0, F.flash - dt * 2.4);
  if (F.shake > 0) F.shake = Math.max(0, F.shake - dt * 26);

  /* 카메라 */
  const alt = Math.max(0, -F.y);
  let ts = clamp(1.02 - alt / 6000, 0.46, 1.02);
  ts *= clamp(1 - F.dist / 120000, 0.9, 1);
  const look = clamp(F.vx * 0.17, -80, 260);
  const tx = F.x + look;
  const ty = F.y - 40;
  const rate = F.phase === 'end' ? 1.2 : 4.6;
  F.cam.x = lerp(F.cam.x, tx, clamp(dt * rate, 0, 1));
  F.cam.y = lerp(F.cam.y, ty, clamp(dt * rate, 0, 1));
  F.cam.s = lerp(F.cam.s, ts, clamp(dt * 2.4, 0, 1));

  updateFlyHUD();
}

let lastFlyHud = 0;
function updateFlyHUD() {
  const now = performance.now();
  if (now - lastFlyHud < 60) return;
  lastFlyHud = now;
  const d = Math.floor(F.dist);
  const dn = $('#distNum'); if (dn) dn.textContent = fmtNum(d);
  const an = $('#altNum'); if (an) an.textContent = '고도 ' + fmtNum(Math.floor(F.maxAlt * M_PER_PX)) + 'm';
}

function zoneIndex(m) {
  let z = 0;
  for (let i = 0; i < ZONES.length; i++) if (m >= ZONES[i].m) z = i;
  return z;
}
function gradeOf(m) {
  for (let i = 0; i < GRADES.length; i++) if (m >= GRADES[i].min) return GRADES[i];
  return GRADES[GRADES.length - 1];
}

function endFlight() {
  if (F.ended) return;
  F.ended = true;
  F.phase = 'end';
  MODE = 'result';
  const dist = Math.floor(F.maxX * M_PER_PX);
  const zone = zoneIndex(dist);
  const grade = gradeOf(dist);
  const newBest = dist > S.best;
  const stageMul = 1 + F.stage * 0.06;
  const coins = Math.round((Math.pow(dist, 0.9) * 0.9 + F.hits * 18 + 40) * stageMul);

  S.plays++;
  S.total += dist;
  if (newBest) S.best = dist;
  if (F.stage > S.bestStage) S.bestStage = F.stage;
  S.coins += coins;
  saveNow();
  updateCoins(true);

  const unlocked = checkUnlocks(false);
  F.result = {
    dist: dist, zone: zone, grade: grade, coins: coins, newBest: newBest,
    stage: F.stage, boosts: F.boostsUsed, unlocked: unlocked
  };
  const tw = $('#toastWrap'); if (tw) tw.innerHTML = '';
  setModeUI('result');
  showResult(F.result);
  if (unlocked.length) {
    setTimeout(function () {
      unlocked.forEach(function (sk, i) {
        setTimeout(function () { toast(sk.name + ' 무료 해금!', '최고 ' + fmtNum(sk.unlockBest) + 'm 달성 보상', '🔓', 2600, 'gold'); }, i * 700);
      });
    }, 1800);
  }
  if (newBest) SFX.fanfare(); else if (dist > 700) SFX.evolve(); else SFX.coin();
  mpSendThrow(dist, grade.g, F.stage);
  paintSkinPreviews();
}

/* ------------------------------ 날리기 렌더 ------------------------------ */
function W2S(x, y) {
  return {
    x: (x - F.cam.x) * F.cam.s + W * 0.42,
    y: (y - F.cam.y) * F.cam.s + H * 0.58
  };
}

function skyColors(alt) {
  const stops = [
    [0, '#111A36', '#2A2C55', '#0B0D1A'],
    [500, '#0F1838', '#2B335F', '#0A0E1E'],
    [1400, '#0B1234', '#274A78', '#0A1530'],
    [2600, '#05081F', '#124066', '#040A1C'],
    [4200, '#01030C', '#0A1430', '#010208']
  ];
  let i = 0;
  while (i < stops.length - 2 && alt > stops[i + 1][0]) i++;
  const a = stops[i], b = stops[i + 1];
  const t = clamp((alt - a[0]) / (b[0] - a[0]), 0, 1);
  return [mixHex(a[1], b[1], t), mixHex(a[2], b[2], t), mixHex(a[3], b[3], t)];
}
function mixHex(a, b, t) {
  const pa = parseInt(a.slice(1), 16), pb = parseInt(b.slice(1), 16);
  const r = Math.round(lerp((pa >> 16) & 255, (pb >> 16) & 255, t));
  const g = Math.round(lerp((pa >> 8) & 255, (pb >> 8) & 255, t));
  const bl = Math.round(lerp(pa & 255, pb & 255, t));
  return 'rgb(' + r + ',' + g + ',' + bl + ')';
}

function drawSky(c) {
  const alt = Math.max(0, -F.y);
  const col = skyColors(alt);
  const g = c.createLinearGradient(0, 0, 0, H);
  g.addColorStop(0, col[0]);
  g.addColorStop(0.55, col[1]);
  g.addColorStop(1, col[2]);
  c.fillStyle = g;
  c.fillRect(0, 0, W, H);

  /* 별 */
  const starA = clamp((alt - 900) / 1800, 0, 1);
  if (starA > 0.02) {
    c.save();
    const rnd = mulberry32(4242);
    for (let i = 0; i < 90; i++) {
      const x = rnd() * W;
      const y = rnd() * H * 0.9;
      const tw = 0.4 + 0.6 * Math.abs(Math.sin(F.t * 0.7 + i));
      c.globalAlpha = starA * tw * (0.3 + rnd() * 0.7);
      c.fillStyle = i % 7 === 0 ? '#FFE6A8' : '#E8F2FF';
      const s = rnd() * 1.7 + 0.4;
      c.beginPath(); c.arc(x, y, s, 0, TAU); c.fill();
    }
    c.globalAlpha = 1;
    c.restore();
  }

  /* 달 */
  const moonA = clamp(1 - alt / 3400, 0, 1);
  if (moonA > 0.02) {
    const mx = W * 0.79, my = H * 0.15;
    const halo = c.createRadialGradient(mx, my, 2, mx, my, 230);
    halo.addColorStop(0, 'rgba(255,248,220,' + (0.55 * moonA) + ')');
    halo.addColorStop(0.18, 'rgba(255,242,205,' + (0.26 * moonA) + ')');
    halo.addColorStop(0.5, 'rgba(200,220,255,' + (0.07 * moonA) + ')');
    halo.addColorStop(1, 'rgba(200,220,255,0)');
    c.fillStyle = halo;
    c.beginPath(); c.arc(mx, my, 190, 0, TAU); c.fill();
    const disc = c.createRadialGradient(mx - 14, my - 14, 3, mx, my, 46);
    disc.addColorStop(0, 'rgba(255,255,247,' + moonA + ')');
    disc.addColorStop(0.7, 'rgba(250,246,224,' + moonA + ')');
    disc.addColorStop(1, 'rgba(236,228,196,' + (0.96 * moonA) + ')');
    c.fillStyle = disc;
    c.beginPath(); c.arc(mx, my, 44, 0, TAU); c.fill();
    c.fillStyle = 'rgba(214,202,166,' + (0.24 * moonA) + ')';
    c.beginPath(); c.arc(mx - 12, my - 6, 7, 0, TAU); c.fill();
    c.beginPath(); c.arc(mx + 12, my + 10, 10, 0, TAU); c.fill();
    c.beginPath(); c.arc(mx + 4, my - 18, 5, 0, TAU); c.fill();
  }

  /* 대기권 경계 띠 */
  const atmA = clamp((alt - 2600) / 1800, 0, 1);
  if (atmA > 0.01) {
    const ag = c.createLinearGradient(0, H * 0.42, 0, H);
    ag.addColorStop(0, 'rgba(80,170,255,0)');
    ag.addColorStop(0.35, 'rgba(70,150,255,' + (0.18 * atmA) + ')');
    ag.addColorStop(1, 'rgba(20,60,160,0)');
    c.fillStyle = ag; c.fillRect(0, 0, W, H);
    /* 지구의 둥근 끝 */
    const R = Math.max(W, H) * 2.2;
    const cy = H * 1.02 + (1 - atmA) * H * 0.5;
    const eg = c.createRadialGradient(W * 0.5, cy - R * 0.9, R * 0.6, W * 0.5, cy, R);
    eg.addColorStop(0, 'rgba(40,110,190,' + (0.20 * atmA) + ')');
    eg.addColorStop(0.7, 'rgba(28,70,150,' + (0.34 * atmA) + ')');
    eg.addColorStop(1, 'rgba(8,20,60,' + (0.5 * atmA) + ')');
    c.fillStyle = eg;
    c.beginPath(); c.arc(W * 0.5, cy, R, 0, TAU); c.fill();
    c.strokeStyle = 'rgba(120,210,255,' + (0.45 * atmA) + ')';
    c.lineWidth = 2;
    c.beginPath(); c.arc(W * 0.5, cy, R, 0, TAU); c.stroke();
  }

  /* 우주 행성 */
  const spA = clamp((alt - 3000) / 2200, 0, 1);
  if (spA > 0.02) {
    c.save();
    c.globalAlpha = spA;
    const px = W * 0.18, py = H * 0.24, pr = 26;
    const pg = c.createRadialGradient(px - 8, py - 8, 2, px, py, pr);
    pg.addColorStop(0, '#C9A8FF');
    pg.addColorStop(0.7, '#7B5BFF');
    pg.addColorStop(1, '#3A2380');
    c.fillStyle = pg;
    c.beginPath(); c.arc(px, py, pr, 0, TAU); c.fill();
    c.strokeStyle = 'rgba(220,200,255,.55)';
    c.lineWidth = 3;
    c.beginPath(); c.ellipse(px, py, pr * 1.8, pr * 0.5, -0.5, 0, TAU); c.stroke();
    c.restore();
  }
}

function drawSkyline(c, par, base, color, alpha, minH, maxH, seed) {
  if (alpha <= 0.01) return;
  const s = F.cam.s;
  const off = -F.cam.x * par * s + W * 0.42;
  const unit = 92 * s;
  const startI = Math.floor((-off) / unit) - 1;
  const endI = Math.ceil((W - off) / unit) + 1;
  const rnd = mulberry32(seed);
  c.save();
  c.globalAlpha = alpha;
  for (let i = startI; i <= endI; i++) {
    const hh = (minH + rnd() * (maxH - minH)) * s;
    const bw = Math.max(3, unit * (0.62 + rnd() * 0.3));
    const x = off + i * unit;
    const bgd = c.createLinearGradient(x, base - hh, x, base);
    bgd.addColorStop(0, color);
    bgd.addColorStop(1, '#07090F');
    c.fillStyle = bgd;
    c.fillRect(x, base - hh, bw, hh);
    c.fillStyle = 'rgba(180,210,255,.10)';
    c.fillRect(x, base - hh, bw, Math.max(1, 1.6 * s));
    const cols = Math.max(2, Math.floor(bw / (13 * s)));
    const rows = Math.max(2, Math.floor(hh / (17 * s)));
    for (let k = 0; k < cols; k++) {
      for (let j = 0; j < rows; j++) {
        if (rnd() > 0.62) {
          c.fillStyle = rnd() > 0.25 ? 'rgba(255,214,130,.42)' : 'rgba(160,220,255,.35)';
          c.fillRect(x + 5 * s + k * 13 * s, base - hh + 12 * s + j * 17 * s, 4.6 * s, 6 * s);
        }
      }
    }
  }
  c.restore();
}

function drawGround(c) {
  const p = W2S(0, 0);
  if (p.y > H + 200) return;
  const s = F.cam.s;
  const g = c.createLinearGradient(0, p.y, 0, p.y + 240 * s);
  g.addColorStop(0, '#22301E');
  g.addColorStop(0.25, '#131C11');
  g.addColorStop(1, '#080D07');
  c.fillStyle = g;
  c.fillRect(0, p.y, W, Math.max(0, H - p.y) + 10);
  c.strokeStyle = 'rgba(190,255,150,.45)';
  c.lineWidth = Math.max(1, 2 * s);
  c.beginPath(); c.moveTo(0, p.y); c.lineTo(W, p.y); c.stroke();
  c.strokeStyle = 'rgba(255,255,255,.10)';
  c.lineWidth = Math.max(1, 2 * s);
  c.setLineDash([26 * s, 22 * s]);
  c.lineDashOffset = -((F.cam.x * s) % (48 * s));
  c.beginPath(); c.moveTo(0, p.y + 46 * s); c.lineTo(W, p.y + 46 * s); c.stroke();
  c.setLineDash([]);

  /* 거리 표지판 500m 마다 */
  const stepPx = 500 / M_PER_PX;
  const first = Math.floor((F.cam.x - W / s) / stepPx) - 1;
  const last = Math.ceil((F.cam.x + W / s) / stepPx) + 1;
  c.save();
  c.textAlign = 'center';
  for (let i = first; i <= last; i++) {
    if (i <= 0) continue;
    const x = i * stepPx;
    const sp = W2S(x, 0);
    if (sp.x < -60 || sp.x > W + 60) continue;
    const hh = 46 * s;
    c.strokeStyle = 'rgba(180,210,160,.4)';
    c.lineWidth = Math.max(1, 2 * s);
    c.beginPath(); c.moveTo(sp.x, sp.y); c.lineTo(sp.x, sp.y - hh); c.stroke();
    c.fillStyle = 'rgba(20,34,18,.85)';
    roundRect(c, sp.x - 34 * s, sp.y - hh - 20 * s, 68 * s, 22 * s, 5 * s);
    c.fill();
    c.strokeStyle = 'rgba(180,230,140,.45)'; c.stroke();
    c.fillStyle = 'rgba(200,240,170,.9)';
    c.font = '800 ' + Math.max(7, 11 * s) + 'px Pretendard, sans-serif';
    c.fillText((i * 500) + 'm', sp.x, sp.y - hh - 5 * s);
  }
  c.restore();
}

function drawRoom(c, alpha) {
  if (alpha == null) alpha = 1;
  if (alpha <= 0.01) return;
  const s = F.cam.s;
  const P = function (x, y) { return W2S(x, y); };
  c.save();
  c.globalAlpha = alpha;

  /* 벽 */
  const wg = c.createLinearGradient(0, 0, 0, H);
  wg.addColorStop(0, '#241419');
  wg.addColorStop(0.55, '#3A2229');
  wg.addColorStop(1, '#1E1015');
  c.fillStyle = wg; c.fillRect(0, 0, W, H);

  const g0 = P(0, 0);

  /* 벽지 줄무늬 */
  c.save();
  c.beginPath(); c.rect(0, 0, W, g0.y); c.clip();
  c.strokeStyle = 'rgba(255,190,180,.028)';
  c.lineWidth = Math.max(2, 9 * s);
  const off = ((-F.cam.x * s) % (52 * s));
  for (let i = -2; i < W / (52 * s) + 3; i++) {
    const x = off + i * 52 * s;
    c.beginPath(); c.moveTo(x, 0); c.lineTo(x, g0.y); c.stroke();
  }
  c.fillStyle = 'rgba(255,220,190,.035)';
  for (let i = 0; i < 9; i++) {
    const y = ((i * 74 * s) - (F.cam.y * s * 0.2)) % (H + 200);
    c.fillRect(0, y, W, 2);
  }
  c.restore();

  /* 마룻바닥 */
  const fg = c.createLinearGradient(0, g0.y, 0, g0.y + 200 * s);
  fg.addColorStop(0, '#553528');
  fg.addColorStop(0.35, '#36221B');
  fg.addColorStop(1, '#170D0B');
  c.fillStyle = fg;
  c.fillRect(0, g0.y, W, Math.max(0, H - g0.y) + 4);
  c.strokeStyle = 'rgba(255,205,150,.22)';
  c.lineWidth = Math.max(1, 2 * s);
  c.beginPath(); c.moveTo(0, g0.y); c.lineTo(W, g0.y); c.stroke();
  c.strokeStyle = 'rgba(0,0,0,.22)';
  for (let i = 1; i < 6; i++) {
    const yy = g0.y + i * 30 * s;
    if (yy > H) break;
    c.beginPath(); c.moveTo(0, yy); c.lineTo(W, yy); c.stroke();
  }

  /* 창문 */
  const wA = P(40, -420), wB = P(245, -20);
  const wx0 = wA.x, wy0 = wA.y, wx1 = wB.x, wy1 = wB.y;
  const ww = wx1 - wx0, wh = wy1 - wy0;
  if (ww > 10 && wh > 10) {
    c.save();
    /* 창밖 */
    c.beginPath(); c.rect(wx0, wy0, ww, wh); c.clip();
    const ng = c.createLinearGradient(0, wy0, 0, wy1);
    ng.addColorStop(0, '#0A1230');
    ng.addColorStop(0.55, '#1A2C58');
    ng.addColorStop(1, '#4A4668');
    c.fillStyle = ng; c.fillRect(wx0, wy0, ww, wh);
    /* 달 */
    const mx = wx0 + ww * 0.62, my = wy0 + wh * 0.28, mr = Math.min(ww, wh) * 0.11;
    const halo = c.createRadialGradient(mx, my, 1, mx, my, mr * 5);
    halo.addColorStop(0, 'rgba(255,248,220,.55)');
    halo.addColorStop(0.25, 'rgba(255,244,205,.16)');
    halo.addColorStop(1, 'rgba(255,244,205,0)');
    c.fillStyle = halo;
    c.beginPath(); c.arc(mx, my, mr * 5, 0, TAU); c.fill();
    c.fillStyle = '#FFF8DE';
    c.beginPath(); c.arc(mx, my, mr, 0, TAU); c.fill();
    /* 창밖 빌딩 */
    const cr = mulberry32(55);
    c.fillStyle = 'rgba(6,9,20,.9)';
    for (let i = 0; i < 10; i++) {
      const bw = ww * (0.05 + cr() * 0.1);
      const bh = wh * (0.1 + cr() * 0.4);
      c.fillRect(wx0 + i * ww * 0.11, wy1 - bh, bw, bh);
    }
    c.fillStyle = 'rgba(255,220,150,.55)';
    for (let i = 0; i < 22; i++) {
      c.fillRect(wx0 + cr() * ww, wy0 + wh * 0.45 + cr() * wh * 0.5, 1.8 * s, 2.6 * s);
    }
    c.restore();
    /* 창틀 */
    c.strokeStyle = 'rgba(244,232,216,.9)';
    c.lineWidth = Math.max(3, 9 * s);
    c.strokeRect(wx0, wy0, ww, wh);
    c.lineWidth = Math.max(1.4, 3.5 * s);
    c.beginPath();
    c.moveTo(wx0 + ww * 0.5, wy0); c.lineTo(wx0 + ww * 0.5, wy1);
    c.moveTo(wx0, wy0 + wh * 0.58); c.lineTo(wx1, wy0 + wh * 0.58);
    c.stroke();
    /* 창턱 */
    c.fillStyle = 'rgba(244,232,216,.95)';
    c.fillRect(wx0 - 7 * s, wy1, ww + 14 * s, 6 * s);
    c.fillStyle = 'rgba(0,0,0,.18)';
    c.fillRect(wx0 - 7 * s, wy1 + 6 * s, ww + 14 * s, 4 * s);
    /* 커튼 */
    c.fillStyle = 'rgba(104,40,56,.95)';
    c.beginPath();
    c.moveTo(wx0 - 4 * s, wy0 - 12 * s);
    c.quadraticCurveTo(wx0 + 18 * s, (wy0 + wy1) / 2, wx0 - 2 * s, wy1);
    c.lineTo(wx0 - 30 * s, wy1);
    c.lineTo(wx0 - 30 * s, wy0 - 12 * s);
    c.closePath(); c.fill();
    c.fillStyle = 'rgba(120,52,68,.85)';
    c.beginPath();
    c.moveTo(wx1 + 2 * s, wy0 - 12 * s);
    c.quadraticCurveTo(wx1 - 16 * s, (wy0 + wy1) / 2, wx1 + 4 * s, wy1);
    c.lineTo(wx1 + 26 * s, wy1);
    c.lineTo(wx1 + 26 * s, wy0 - 12 * s);
    c.closePath(); c.fill();
    /* 커튼 봉 */
    c.strokeStyle = 'rgba(210,190,160,.5)';
    c.lineWidth = Math.max(1.5, 3 * s);
    c.beginPath(); c.moveTo(wx0 - 36 * s, wy0 - 16 * s); c.lineTo(wx1 + 32 * s, wy0 - 16 * s); c.stroke();
  }

  /* 협탁 + 스탠드 */
  const txA = P(-300, 0), txB = P(-110, 0);
  const tTop = P(0, -150).y;
  c.fillStyle = '#4A2E22';
  roundRect(c, txA.x, tTop, txB.x - txA.x, g0.y - tTop + 4 * s, 8 * s); c.fill();
  c.fillStyle = '#5E3A2A';
  roundRect(c, txA.x - 5 * s, tTop - 8 * s, txB.x - txA.x + 10 * s, 12 * s, 5 * s); c.fill();
  c.strokeStyle = 'rgba(0,0,0,.25)';
  c.lineWidth = 2 * s;
  c.beginPath();
  c.moveTo((txA.x + txB.x) / 2, tTop + 16 * s); c.lineTo((txA.x + txB.x) / 2, g0.y - 8 * s);
  c.stroke();
  /* 스탠드 */
  const lx = (txA.x + txB.x) / 2, ly = tTop - 10 * s;
  c.fillStyle = '#8A6A3A';
  c.fillRect(lx - 4 * s, ly - 52 * s, 8 * s, 52 * s);
  c.beginPath(); c.ellipse(lx, ly - 2 * s, 16 * s, 8 * s, 0, 0, TAU); c.fill();
  const lampGlow = c.createRadialGradient(lx, ly - 70 * s, 2, lx, ly - 70 * s, 90 * s);
  lampGlow.addColorStop(0, 'rgba(255,214,140,.55)');
  lampGlow.addColorStop(0.3, 'rgba(255,190,110,.18)');
  lampGlow.addColorStop(1, 'rgba(255,190,110,0)');
  c.fillStyle = lampGlow;
  c.beginPath(); c.arc(lx, ly - 70 * s, 90 * s, 0, TAU); c.fill();
  c.fillStyle = '#FFE2A8';
  c.beginPath();
  c.moveTo(lx - 26 * s, ly - 52 * s);
  c.lineTo(lx - 17 * s, ly - 84 * s);
  c.lineTo(lx + 17 * s, ly - 84 * s);
  c.lineTo(lx + 26 * s, ly - 52 * s);
  c.closePath(); c.fill();
  c.fillStyle = 'rgba(255,255,255,.35)';
  c.beginPath(); c.ellipse(lx, ly - 52 * s, 26 * s, 4 * s, 0, 0, TAU); c.fill();

  /* 따뜻한 조명 */
  const lg = c.createRadialGradient(W * 0.55, H * 0.18, 10, W * 0.55, H * 0.5, Math.max(W, H) * 0.75);
  lg.addColorStop(0, 'rgba(255,190,140,.10)');
  lg.addColorStop(1, 'rgba(0,0,0,0)');
  c.fillStyle = lg; c.fillRect(0, 0, W, H);

  c.restore();
}

function zz(o) { return 0.72; }
function drawObject(c, o) {
  const p = W2S(o.x + (o.type === 'bird' ? Math.sin(F.t * o.spd + o.ph) * o.amp : 0), o.y);
  const s = F.cam.s;
  if (p.x < -200 || p.x > W + 200) return;
  if (o.pop > 0) o.pop = Math.max(0, o.pop - 0.03);
  c.save();
  if (o.done) c.globalAlpha = 0.25;
  c.translate(p.x, p.y);
  const sc = s * (1 + o.pop * 0.35);
  c.scale(sc, sc);

  if (o.type === 'cloud') {
    const rr = o.r;
    const ca = (o.done ? 0.12 : 0.30);
    [[-rr * .6, 0, rr * .58], [0, -rr * .18, rr * zz(o)], [rr * .62, 0.02, rr * .54], [-rr * .1, rr * .12, rr * .64]].forEach(function (q) {
      softPuff(c, q[0], q[1], q[2], ca);
    });
  } else if (o.type === 'bird') {
    const flap = Math.sin(F.t * 8 + o.ph) * 10;
    c.strokeStyle = '#1B2430';
    c.fillStyle = '#232D3A';
    c.lineWidth = 3.4;
    c.beginPath(); c.ellipse(0, 0, 15, 9, 0, 0, TAU); c.fill();
    c.beginPath(); c.moveTo(-4, -2); c.quadraticCurveTo(-16, -16 - flap, -30, -6 - flap); c.stroke();
    c.beginPath(); c.moveTo(4, -2); c.quadraticCurveTo(16, -16 - flap, 30, -6 - flap); c.stroke();
    c.fillStyle = '#FFD35C';
    c.beginPath(); c.moveTo(14, -1); c.lineTo(23, 2); c.lineTo(14, 5); c.closePath(); c.fill();
    c.fillStyle = '#fff'; c.beginPath(); c.arc(8, -3, 2.4, 0, TAU); c.fill();
    c.fillStyle = '#0B1119'; c.beginPath(); c.arc(8.6, -3, 1.1, 0, TAU); c.fill();
  } else if (o.type === 'pole') {
    c.fillStyle = 'rgba(40,34,28,.95)';
    roundRect(c, -5, -190, 10, 200, 4); c.fill();
    c.strokeStyle = 'rgba(90,80,60,.9)'; c.lineWidth = 3;
    c.beginPath(); c.moveTo(-26, -160); c.lineTo(26, -160); c.moveTo(-20, -120); c.lineTo(20, -120); c.stroke();
    c.strokeStyle = 'rgba(120,150,120,.4)'; c.lineWidth = 1.6;
    c.beginPath(); c.moveTo(-60, -164); c.quadraticCurveTo(0, -150, 60, -164); c.stroke();
  } else if (o.type === 'tramp') {
    c.fillStyle = '#2A3D22';
    roundRect(c, -46, -12, 92, 14, 6); c.fill();
    c.strokeStyle = 'rgba(190,240,120,.7)'; c.lineWidth = 3;
    c.beginPath(); c.moveTo(-40, -10); c.lineTo(40, -10); c.stroke();
    c.strokeStyle = 'rgba(160,220,110,.5)'; c.lineWidth = 2;
    for (let i = -3; i <= 3; i++) {
      c.beginPath(); c.moveTo(i * 11, -10); c.lineTo(i * 11, -2); c.stroke();
    }
    c.fillStyle = 'rgba(200,255,140,.22)';
    c.beginPath(); c.ellipse(0, -12, 52, 8, 0, 0, TAU); c.fill();
  } else if (o.type === 'plane') {
    c.save();
    c.rotate(-0.05);
    c.fillStyle = '#DDE8F2';
    roundRect(c, -46, -9, 92, 18, 9); c.fill();
    c.fillStyle = '#B7C7D8';
    c.beginPath(); c.moveTo(-4, 0); c.lineTo(34, 26); c.lineTo(46, 24); c.lineTo(10, 0); c.closePath(); c.fill();
    c.fillStyle = '#9FB2C6';
    c.beginPath(); c.moveTo(-30, 0); c.lineTo(-48, -22); c.lineTo(-36, -22); c.lineTo(-8, 0); c.closePath(); c.fill();
    c.fillStyle = '#7ECBFF';
    for (let i = -1; i <= 1; i++) { c.beginPath(); c.arc(i * 12, -2, 2.4, 0, TAU); c.fill(); }
    c.fillStyle = 'rgba(255,80,80,.9)';
    c.beginPath(); c.arc(46, 0, 3, 0, TAU); c.fill();
    c.restore();
  } else if (o.type === 'firework') {
    c.save();
    c.rotate(-0.3 + Math.sin(F.t * 2 + o.ph) * 0.1);
    c.fillStyle = '#C23B4A';
    c.beginPath(); c.moveTo(0, -22); c.quadraticCurveTo(13, 0, 0, 24); c.quadraticCurveTo(-13, 0, 0, -22); c.fill();
    c.fillStyle = '#F2D06A';
    c.beginPath(); c.arc(0, -24, 4.5, 0, TAU); c.fill();
    c.strokeStyle = 'rgba(255,220,120,.7)'; c.lineWidth = 2;
    c.beginPath(); c.arc(0, -24, 9 + Math.sin(F.t * 9) * 2, 0, TAU); c.stroke();
    c.restore();
  }
  c.restore();

  if (o.pop > 0) {
    c.save();
    c.globalAlpha = o.pop * 0.6;
    c.strokeStyle = '#FFF3B0';
    c.lineWidth = 3 * s;
    c.beginPath(); c.arc(p.x, p.y, (1 - o.pop) * 90 * s + 10, 0, TAU); c.stroke();
    c.restore();
  }
}

function softPuff(c, x, y, r, a) {
  const g = c.createRadialGradient(x, y, r * 0.12, x, y, r);
  g.addColorStop(0, 'rgba(222,240,255,' + a + ')');
  g.addColorStop(0.55, 'rgba(206,228,255,' + (a * 0.62) + ')');
  g.addColorStop(1, 'rgba(196,218,255,0)');
  c.fillStyle = g;
  c.beginPath(); c.arc(x, y, r, 0, TAU); c.fill();
}

function drawCloudLayer(c) {
  const alt = Math.max(0, -F.y);
  const a = clamp((alt - 350) / 800, 0, 1) * clamp(1 - (alt - 3300) / 1500, 0, 1);
  if (a <= 0.01) return;
  const s = F.cam.s;
  const cell = 460;
  const i0 = Math.floor((F.cam.x - W * 0.8 / s) / cell) - 1;
  const i1 = Math.ceil((F.cam.x + W * 0.8 / s) / cell) + 1;
  c.save();
  for (let i = i0; i <= i1; i++) {
    for (let j = 0; j < 6; j++) {
      let h = (i * 374761393 + j * 668265263) >>> 0;
      h = (h ^ (h >> 13)) * 1274126177 >>> 0;
      const r1 = ((h & 0xffff) / 65535);
      const r2 = (((h >> 8) & 0xffff) / 65535);
      const wx = i * cell + r1 * cell;
      const wy = -900 - j * 620 - r2 * 380;
      const p = W2S(wx, wy);
      if (p.x < -240 || p.x > W + 240 || p.y < -160 || p.y > H + 160) continue;
      const r = (44 + r1 * 66) * s * (0.75 + j * 0.09);
      const pa = a * (0.16 + r2 * 0.14);
      const puffs = [[-r * .62, r * .1, r * .58], [0, -r * .26, r * .74], [r * .6, r * .08, r * .56], [0, r * .14, r * .62]];
      for (let k = 0; k < puffs.length; k++) softPuff(c, p.x + puffs[k][0], p.y + puffs[k][1], puffs[k][2], pa);
    }
  }
  c.restore();
}

function drawFlyScene(c, t) {
  c.save();
  const sh = F.shake;
  if (sh > 0.4) c.translate(rand(-sh, sh), rand(-sh, sh));

  drawSky(c);

  const alt = Math.max(0, -F.y);
  const cityA = clamp(1 - (alt - 500) / 1600, 0, 1);
  const roomA = clamp(1 - (F.dist - 30) / 150, 0, 1);
  const groundP = W2S(0, 0);
  const base = Math.min(H + 30, groundP.y);

  if (roomA > 0.01) drawRoom(c, roomA);

  const outA = 1 - roomA;
  if (cityA > 0.02 && outA > 0.02) {
    const hg = c.createRadialGradient(W * 0.5, base, 10, W * 0.5, base, Math.max(W, H) * 0.9);
    hg.addColorStop(0, 'rgba(255,150,90,' + (0.22 * cityA * outA) + ')');
    hg.addColorStop(0.45, 'rgba(180,90,140,' + (0.09 * cityA * outA) + ')');
    hg.addColorStop(1, 'rgba(0,0,0,0)');
    c.fillStyle = hg;
    c.fillRect(0, 0, W, H);
    drawSkyline(c, 0.22, base, '#1A2340', cityA * 0.8 * outA, 120, 310, 91);
    drawSkyline(c, 0.42, base, '#0E1426', cityA * outA, 90, 230, 37);
  }

  if (groundP.y < H + 40 && outA > 0.02) {
    c.save(); c.globalAlpha = clamp(1 - (alt - 900) / 900, 0, 1) * outA; drawGround(c); c.restore();
  }

  for (let i = 0; i < F.objects.length; i++) {
    if (F.objects[i].type !== 'cloud') continue;
    drawObject(c, F.objects[i]);
  }
  drawCloudLayer(c);

  drawGhostPaths(c);

  for (let i = 0; i < F.objects.length; i++) {
    if (F.objects[i].type === 'cloud') continue;
    drawObject(c, F.objects[i]);
  }

  if (F.trail.length > 1) {
    c.save();
    c.lineCap = 'round';
    c.lineJoin = 'round';
    c.beginPath();
    for (let i = 0; i < F.trail.length; i++) {
      const q = W2S(F.trail[i].x, F.trail[i].y);
      if (i === 0) c.moveTo(q.x, q.y); else c.lineTo(q.x, q.y);
    }
    c.strokeStyle = 'rgba(170,235,105,.15)';
    c.lineWidth = Math.max(2, F.r * 0.62 * F.cam.s);
    c.stroke();
    c.strokeStyle = 'rgba(215,255,160,.30)';
    c.lineWidth = Math.max(1, F.r * 0.24 * F.cam.s);
    c.stroke();
    c.restore();
  }

  for (let i = 0; i < F.dust.length; i++) {
    const p = F.dust[i];
    if (p.txt) continue;
    const pp = W2S(p.x, p.y);
    c.globalAlpha = clamp(1 - p.t / p.life, 0, 1);
    c.fillStyle = p.c;
    c.beginPath(); c.arc(pp.x, pp.y, Math.max(0.5, p.r * F.cam.s), 0, TAU); c.fill();
  }
  c.globalAlpha = 1;

  if (F.phase === 'aim') drawAim(c);
  else drawFlyingBooger(c, t);

  if (F.flash > 0) {
    const bp = W2S(F.x, F.y);
    c.save();
    c.globalAlpha = F.flash * 0.55;
    c.strokeStyle = '#C9FF7A'; c.lineWidth = 4;
    c.beginPath(); c.arc(bp.x, bp.y, (1 - F.flash) * 130 * F.cam.s + 20, 0, TAU); c.stroke();
    c.restore();
  }

  c.save();
  c.textAlign = 'center';
  for (let i = 0; i < F.dust.length; i++) {
    const p = F.dust[i];
    if (!p.txt) continue;
    c.globalAlpha = clamp(1 - p.t / p.life, 0, 1);
    c.font = '800 14px Pretendard, sans-serif';
    c.lineWidth = 3.5; c.strokeStyle = 'rgba(6,14,8,.7)';
    c.strokeText(p.txt, p.sx, p.sy);
    c.fillStyle = p.c; c.fillText(p.txt, p.sx, p.sy);
  }
  c.globalAlpha = 1;
  c.restore();

  const sp = Math.hypot(F.vx, F.vy);
  if (F.phase === 'fly' && sp > 1300) {
    c.save();
    const ang = Math.atan2(F.vy, F.vx);
    c.strokeStyle = 'rgba(255,255,255,.10)';
    c.lineWidth = 1.6;
    const n = Math.min(10, Math.floor(sp / 260));
    for (let i = 0; i < n; i++) {
      const x = (i * 149 + (F.t * 260) % 149) % W;
      const y = (i * 227) % H;
      const cx = x - Math.cos(ang) * 34, cy = y - Math.sin(ang) * 34;
      c.beginPath(); c.moveTo(x, y); c.lineTo(cx, cy); c.stroke();
    }
    c.restore();
  }

  const vg = c.createRadialGradient(W / 2, H / 2, Math.min(W, H) * 0.4, W / 2, H / 2, Math.max(W, H) * 0.78);
  vg.addColorStop(0, 'rgba(0,0,0,0)');
  vg.addColorStop(1, 'rgba(2,6,10,.55)');
  c.fillStyle = vg; c.fillRect(0, 0, W, H);
  c.restore();
}

function drawFlyingBooger(c, t) {
  const p = W2S(F.x, F.y);
  const r = Math.max(6, F.r * F.cam.s);
  c.save();
  c.translate(p.x, p.y);
  c.rotate(clamp(F.rot, -0.6, 0.6));
  c.scale(1 + F.sq, 1 - F.sq * 0.7);

  if (F.stage >= 3 || S.skin === 'wonwoo' || Math.hypot(F.vx, F.vy) > 1500) {
    const ang = Math.atan2(F.vy, F.vx);
    c.save();
    c.rotate(ang);
    for (let i = 0; i < 4; i++) {
      const d = r * (0.8 + i * 0.35);
      const w = r * (0.55 - i * 0.09);
      c.globalAlpha = 0.5 - i * 0.1;
      const fg = c.createLinearGradient(-d, 0, -d - r * 0.8, 0);
      fg.addColorStop(0, '#FFF3A8');
      fg.addColorStop(1, 'rgba(255,120,40,0)');
      c.fillStyle = fg;
      c.beginPath();
      c.moveTo(-d, -w); c.quadraticCurveTo(-d - r * 0.9, 0, -d, w); c.closePath(); c.fill();
    }
    c.restore();
  }

  drawBoogerBody(c, r, S.skin, F.stage, t, 4.4);
  drawBoogerFace(c, r, S.skin, t, { wob: 0.05, blink: (Math.sin(t * 1.7) > 0.985 ? 1 : 0) });
  c.restore();
}

function drawAim(c) {
  const p = W2S(F.x, F.y);
  const r = Math.max(8, F.r * F.cam.s);
  const a = F.aim;
  const pullX = a.on ? a.x : p.x + Math.cos(-0.85) * -60;
  const pullY = a.on ? a.y : p.y + Math.sin(-0.85) * -60;

  if (a.on) {
    c.save();
    c.strokeStyle = 'rgba(255,190,190,.6)';
    c.lineWidth = 5;
    c.lineCap = 'round';
    c.beginPath();
    c.moveTo(p.x - r * 0.35, p.y - r * 0.9);
    c.quadraticCurveTo((p.x + pullX) / 2, (p.y + pullY) / 2 + 10, pullX, pullY);
    c.stroke();
    c.beginPath();
    c.moveTo(p.x + r * 0.35, p.y - r * 0.9);
    c.quadraticCurveTo((p.x + pullX) / 2, (p.y + pullY) / 2 + 10, pullX, pullY);
    c.stroke();
    c.fillStyle = 'rgba(255,220,210,.9)';
    c.beginPath(); c.arc(pullX, pullY, 7, 0, TAU); c.fill();
    c.restore();
  }

  if (a.on && a.power > 0.05) {
    const speed = (720 + 1180 * a.power) * stats().launch * (0.60 + 0.70 * F.grow);
    let vx = Math.cos(a.angle) * speed, vy = Math.sin(a.angle) * speed;
    let x = F.x, y = F.y;
    c.save();
    for (let i = 0; i < 90; i++) {
      const st = 0.045;
      const sp = Math.hypot(vx, vy);
      const drag = stats().dragK * sp * sp;
      if (sp > 0.01) { vx -= vx / sp * drag * st; vy -= vy / sp * drag * st; }
      vy += GRAV * st;
      x += vx * st; y += vy * st;
      if (y > -F.r) break;
      if (i % 3 === 0) {
        const q = W2S(x, y);
        c.globalAlpha = 0.55 * (1 - i / 90);
        c.fillStyle = '#DCFF8A';
        c.beginPath(); c.arc(q.x, q.y, Math.max(1.4, 3.4 * F.cam.s), 0, TAU); c.fill();
      }
    }
    c.restore();
  }

  c.save();
  c.translate(p.x, p.y);
  const bob = Math.sin(F.t * 3) * 0.03;
  c.scale(1 + bob, 1 - bob);
  drawBoogerBody(c, r, S.skin, F.stage, F.t, 4.4);
  drawBoogerFace(c, r, S.skin, F.t, { wob: 0.05, blink: (Math.sin(F.t * 1.9) > 0.98 ? 1 : 0) });
  c.restore();

  if (!a.on) {
    c.save();
    c.globalAlpha = 0.6 + Math.sin(F.t * 3) * 0.25;
    c.fillStyle = '#DCFF8A';
    c.font = '800 12px Pretendard, sans-serif';
    c.textAlign = 'center';
    c.fillText('↓ 뒤로 당겨서 발사', p.x, p.y - r - 22);
    c.restore();
  }
}

function drawGhostPaths(c) {
  if (!MP.role) return;
  MP.players.forEach(function (pl) {
    if (!pl.path || pl.path.length < 2 || pl.id === MP.id) return;
    c.save();
    c.strokeStyle = hexA(SKIN(pl.skin).aura, 0.45);
    c.lineWidth = 2 * F.cam.s;
    c.setLineDash([7 * F.cam.s, 7 * F.cam.s]);
    c.beginPath();
    for (let i = 0; i < pl.path.length; i++) {
      const q = W2S(pl.path[i][0] / M_PER_PX, -pl.path[i][1] / M_PER_PX);
      if (i === 0) c.moveTo(q.x, q.y); else c.lineTo(q.x, q.y);
    }
    c.stroke();
    c.setLineDash([]);
    const last = pl.path[pl.path.length - 1];
    const q = W2S(last[0] / M_PER_PX, -last[1] / M_PER_PX);
    c.fillStyle = hexA(SKIN(pl.skin).aura, 0.95);
    c.beginPath(); c.arc(q.x, q.y, 5 * F.cam.s, 0, TAU); c.fill();
    c.font = '800 10px Pretendard, sans-serif';
    c.textAlign = 'center';
    c.fillStyle = 'rgba(255,255,255,.85)';
    c.fillText(pl.name + ' ' + Math.round(pl.best) + 'm', q.x, q.y - 10);
    c.restore();
  });
}

/* ==========================================================================
   10. UI · 화면 전환 · 토스트
   ========================================================================== */
const EFF = {
  sian: '모든 능력 +8%',
  seonwoo: '바운스 탄성 +35%',
  donghun: '먼지 흡수 반경 2배',
  chacha: '공중 부스터 +1',
  wonwoo: '공기저항 -25% · 발사 +10%'
};
const FACE = { sian: '👑', seonwoo: '🪨', donghun: '🟢', chacha: '🍑', wonwoo: '🚀' };

function esc(s) {
  return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) {
    return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
  });
}

let toastSeq = 0;
function toast(title, sub, icon, ms, cls) {
  const wrap = $('#toastWrap');
  if (!wrap) return;
  if (wrap.children.length > 2) wrap.removeChild(wrap.firstChild);
  const d = document.createElement('div');
  d.className = 'toast' + (cls ? ' ' + cls : '');
  d.innerHTML = '<span class="ti" aria-hidden="true">' + (icon || '🦠') + '</span>' +
    '<span class="tt"><b>' + esc(title) + '</b>' + (sub ? '<small>' + esc(sub) + '</small>' : '') + '</span>';
  wrap.appendChild(d);
  const life = ms || 2600;
  const id = ++toastSeq;
  setTimeout(function () {
    if (!d.parentNode) return;
    d.classList.add('out');
    setTimeout(function () { if (d.parentNode) d.parentNode.removeChild(d); }, 300);
  }, life);
}

function updateCoins(bump) {
  const cn = $('#coinNum');
  if (cn) cn.textContent = fmtNum(S.coins);
  const lc = $('#labCoins');
  if (lc) lc.textContent = fmtNum(S.coins);
  if (bump) {
    const pill = document.querySelector('.coinpill');
    if (pill) { pill.classList.remove('bump'); void pill.offsetWidth; pill.classList.add('bump'); }
  }
}

function setModeUI(mode) {
  const app = $('#app');
  app.className = 'mode-' + mode;
  const isTitle = mode === 'title';
  const isResult = mode === 'result';
  const tc = $('#titleScene');
  if (tc) { tc.classList.toggle('on', isTitle); tc.setAttribute('aria-hidden', isTitle ? 'false' : 'true'); }
  const rc = $('#resultScene');
  if (rc) { rc.classList.toggle('on', isResult); rc.setAttribute('aria-hidden', isResult ? 'false' : 'true'); }
  const rh = $('#rollHud'); if (rh) rh.setAttribute('aria-hidden', mode === 'roll' ? 'false' : 'true');
  const fh = $('#flyHud'); if (fh) fh.setAttribute('aria-hidden', mode === 'fly' ? 'false' : 'true');
  const strip = $('#mpStrip');
  if (strip) strip.classList.toggle('on', !!MP.role && (mode === 'fly' || mode === 'result' || mode === 'roll'));
  const tb = $('#topbar'); if (tb) tb.style.opacity = '1';
}

/* ------------------------------- 타이틀 -------------------------------- */
function renderTitle() {
  const best = $('#bestNum'); if (best) best.innerHTML = fmtNum(S.best) + '<i>m</i>';
  const bg = $('#bestGrade'); if (bg) bg.textContent = S.best > 0 ? gradeOf(S.best).g : '—';
  const pn = $('#playNum'); if (pn) pn.innerHTML = fmtNum(S.plays) + '<i>회</i>';
  updateCoins();
  renderSkinRail();
}

function renderSkinRail() {
  const rail = $('#skinRail');
  if (!rail) return;
  rail.innerHTML = '';
  SKINS.forEach(function (sk) {
    const locked = S.unlocked.indexOf(sk.id) < 0;
    const on = S.skin === sk.id;
    const b = document.createElement('button');
    b.type = 'button';
    b.className = 'skin' + (on ? ' on' : '') + (locked ? ' locked' : '');
    b.setAttribute('role', 'option');
    b.setAttribute('aria-selected', on ? 'true' : 'false');
    b.setAttribute('aria-label', sk.name + ' · ' + EFF[sk.id] + (locked ? ' · 잠김' : ''));
    b.innerHTML = '<canvas aria-hidden="true"></canvas><b>' + esc(sk.name) + '</b><i>' + esc(sk.owner) + '</i><em>' + esc(EFF[sk.id]) + '</em>' +
      (locked ? '<span class="lock">🔒 ' + (sk.price ? fmtNum(sk.price) : '무료') + '</span>' : '');
    b.addEventListener('click', function () { onSkinClick(sk.id); });
    rail.appendChild(b);
  });
  requestAnimationFrame(paintSkinPreviews);
}

function paintSkinPreviews() {
  const rail = $('#skinRail');
  if (!rail) return;
  const cs = rail.querySelectorAll('canvas');
  for (let i = 0; i < cs.length && i < SKINS.length; i++) {
    paintSkinPreview(cs[i], SKINS[i].id, 0.8 + i * 0.4);
  }
  const dex = $('#dexList');
  if (dex) {
    const dc = dex.querySelectorAll('canvas');
    for (let i = 0; i < dc.length && i < SKINS.length; i++) paintSkinPreview(dc[i], SKINS[i].id, 1.2 + i * 0.3);
  }
}

function onSkinClick(id) {
  audioResume();
  const sk = SKIN(id);
  if (S.unlocked.indexOf(id) < 0) {
    SFX.click();
    toast(sk.name + ' 는 아직 잠겨 있어요', '연구소 도감에서 해금할 수 있습니다', '🔒', 2600);
    openLab('dex');
    return;
  }
  if (S.skin === id) { SFX.click(); return; }
  S.skin = id;
  saveNow();
  SFX.evolve();
  renderSkinRail();
  toast(sk.name + ' 장착!', EFF[id], '✨', 2200, 'gold');
}

/* ------------------------------- 결과 ---------------------------------- */
function animateNumber(el, from, to, ms) {
  if (!el) return;
  const t0 = performance.now();
  let lastV = -1;
  (function step(t) {
    const k = clamp((t - t0) / ms, 0, 1);
    const e = 1 - Math.pow(1 - k, 3);
    const v = Math.round(lerp(from, to, e));
    el.textContent = fmtNum(v);
    if (v !== lastV) { lastV = v; if (k < 1) SFX.count(); }
    if (k < 1) requestAnimationFrame(step);
    else el.textContent = fmtNum(to);
  })(t0);
}

function showResult(r) {
  const g = $('#resGrade');
  if (g) { g.textContent = r.grade.g; g.className = 'grade ' + r.grade.g; }
  const nm = $('#resName'); if (nm) nm.textContent = STAGES[r.stage].n;
  const ln = $('#resLine'); if (ln) ln.textContent = ZONE_LINE[r.zone];
  const z = $('#resZone'); if (z) z.textContent = ZONES[r.zone].n;
  const bo = $('#resBoost'); if (bo) bo.textContent = r.boosts + '회';
  const co = $('#resCoin'); if (co) co.textContent = '+' + fmtNum(r.coins);
  const be = $('#resBest'); if (be) be.textContent = fmtNum(S.best) + 'm';
  const km = $('#resKm');
  if (km) km.textContent = r.dist >= 1000 ? '≈ ' + (r.dist / 1000).toFixed(2) + 'km' : '';
  const nr = $('#newRecord'); if (nr) nr.hidden = !r.newBest;
  animateNumber($('#resDist'), 0, r.dist, 1100);
  renderRoomRank();
  const rr = $('#roomRank');
  if (rr) rr.hidden = !MP.role;
  const again = $('#againBtn');
  if (again) again.focus({ preventScroll: true });
}

function renderRoomRank() {
  const list = $('#roomRankList');
  if (!list) return;
  const rank = mpRanking();
  list.innerHTML = rank.slice(0, 6).map(function (p, i) {
    const medal = i === 0 ? '👑' : (i + 1) + '';
    return '<li class="' + (p.me ? 'me' : '') + '"><span class="rk">' + medal + '</span><b>' + esc(p.name) + '</b><span style="margin-left:auto;font-variant-numeric:tabular-nums;font-weight:800;color:var(--lime)">' + fmtNum(p.best) + 'm</span></li>';
  }).join('');
}

/* ------------------------------- 연구소 -------------------------------- */
function openLab(tab) {
  audioResume();
  renderLab();
  const sheet = $('#labSheet');
  if (sheet) { sheet.classList.add('open'); sheet.setAttribute('aria-hidden', 'false'); }
  setLabTab(tab || 'up');
  SFX.click();
}
function closeLab() {
  const sheet = $('#labSheet');
  if (sheet) { sheet.classList.remove('open'); sheet.setAttribute('aria-hidden', 'true'); }
}
function setLabTab(tab) {
  $$('.tabs .tab').forEach(function (b) { b.classList.toggle('on', b.getAttribute('data-tab') === tab); b.setAttribute('aria-selected', b.getAttribute('data-tab') === tab ? 'true' : 'false'); });
  const up = $('#paneUp'); if (up) up.classList.toggle('on', tab === 'up');
  const dx = $('#paneDex'); if (dx) dx.classList.toggle('on', tab === 'dex');
  if (tab === 'dex') requestAnimationFrame(paintSkinPreviews);
}

function renderLab() {
  updateCoins();
  const list = $('#upList');
  if (list) {
    list.innerHTML = UPS.map(function (u) {
      const lv = S.up[u.id] || 0;
      const maxed = lv >= u.max;
      const cost = upCost(u, lv);
      let pips = '';
      for (let i = 0; i < u.max; i++) pips += '<i class="' + (i < lv ? 'on' : '') + '"></i>';
      return '<div class="up">' +
        '<div class="up-ico" aria-hidden="true">' + u.ico + '</div>' +
        '<div class="up-main"><div class="up-top"><b>' + u.name + '</b><em>' + u.fmt(lv) + '</em></div>' +
        '<div class="up-desc">' + u.desc + '</div><div class="pips">' + pips + '</div></div>' +
        '<button class="upbuy' + (maxed ? ' max' : '') + '" type="button" data-up="' + u.id + '" ' + (maxed ? 'disabled' : '') + '>' +
        (maxed ? 'MAX<small>완료</small>' : fmtNum(cost) + '<small>🫧 구매</small>') + '</button></div>';
    }).join('');
    Array.prototype.forEach.call(list.querySelectorAll('.upbuy'), function (b) {
      b.addEventListener('click', function () { buyUp(b.getAttribute('data-up')); });
    });
  }
  const st = $('#stTotal'); if (st) st.textContent = fmtNum(S.total) + 'm';
  const sb = $('#stBest'); if (sb) sb.textContent = fmtNum(S.best) + 'm';
  const ss = $('#stStage'); if (ss) ss.textContent = (S.bestStage + 1) + '단계';

  const dex = $('#dexList');
  if (dex) {
    dex.innerHTML = SKINS.map(function (sk) {
      const owned = S.unlocked.indexOf(sk.id) >= 0;
      const on = S.skin === sk.id;
      let btn;
      if (on) btn = '<button class="dexbtn equip" type="button" disabled>장착중</button>';
      else if (owned) btn = '<button class="dexbtn equip" type="button" data-equip="' + sk.id + '">장착</button>';
      else btn = '<button class="dexbtn" type="button" data-buy-skin="' + sk.id + '" ' + (S.coins >= sk.price ? '' : 'disabled') + '>' + fmtNum(sk.price) + '<small>🫧 해금</small></button>';
      return '<div class="dex' + (on ? ' on' : '') + (owned ? '' : ' locked') + '">' +
        '<canvas aria-hidden="true"></canvas>' +
        '<div class="dex-main"><div class="dn"><b>' + esc(sk.name) + '</b><i>' + esc(sk.owner) + '</i></div>' +
        '<div class="dd">' + esc(sk.desc) + '</div>' +
        '<div class="dq">' + (owned ? '✔ 보유 중 · ' : '🔒 최고 ' + fmtNum(sk.unlockBest) + 'm 달성 시 무료 · ') + esc(EFF[sk.id]) + '</div></div>' +
        btn + '</div>';
    }).join('');
    Array.prototype.forEach.call(dex.querySelectorAll('[data-equip]'), function (b) {
      b.addEventListener('click', function () { onSkinClick(b.getAttribute('data-equip')); renderLab(); });
    });
    Array.prototype.forEach.call(dex.querySelectorAll('[data-buy-skin]'), function (b) {
      b.addEventListener('click', function () { unlockSkin(b.getAttribute('data-buy-skin')); });
    });
    requestAnimationFrame(paintSkinPreviews);
  }
}

function buyUp(id) {
  const u = UP_MAP[id];
  if (!u) return;
  const lv = S.up[id] || 0;
  if (lv >= u.max) return;
  const cost = upCost(u, lv);
  if (S.coins < cost) {
    SFX.fail();
    toast('콧물머니가 부족합니다', '한 번 더 날려서 모아 오세요', '🫧', 2200, 'bad');
    return;
  }
  S.coins -= cost;
  S.up[id] = lv + 1;
  saveNow();
  SFX.coin();
  updateCoins(true);
  renderLab();
  toast(u.name + ' Lv.' + (lv + 1), u.fmt(lv + 1) + ' 달성', '🧪', 2000);
}

function unlockSkin(id) {
  const sk = SKIN(id);
  if (S.unlocked.indexOf(id) >= 0) { onSkinClick(id); return; }
  if (S.coins < sk.price) {
    SFX.fail();
    toast('콧물머니가 부족합니다', fmtNum(sk.price - S.coins) + '냥 더 필요해요', '🫧', 2400, 'bad');
    return;
  }
  S.coins -= sk.price;
  S.unlocked.push(id);
  S.skin = id;
  saveNow();
  SFX.fanfare();
  updateCoins(true);
  renderLab();
  renderSkinRail();
  toast(sk.name + ' 해금 완료!', '바로 장착했습니다 · ' + EFF[id], '🔓', 3200, 'gold');
}

function checkUnlocks(show) {
  const out = [];
  SKINS.forEach(function (sk) {
    if (sk.unlockBest > 0 && S.best >= sk.unlockBest && S.unlocked.indexOf(sk.id) < 0) {
      S.unlocked.push(sk.id);
      out.push(sk);
      if (show) toast(sk.name + ' 무료 해금!', '최고 ' + fmtNum(sk.unlockBest) + 'm 달성 보상', '🔓', 3400, 'gold');
    }
  });
  if (out.length) { saveNow(); renderSkinRail(); renderLab(); }
  return out;
}

/* ==========================================================================
   11. 인증서 (1080px Canvas)
   ========================================================================== */
function openCert() {
  audioResume();
  renderCert();
  const m = $('#certModal');
  if (m) { m.classList.add('on'); m.setAttribute('aria-hidden', 'false'); }
  SFX.evolve();
}
function closeCert() {
  const m = $('#certModal');
  if (m) { m.classList.remove('on'); m.setAttribute('aria-hidden', 'true'); }
}

function renderCert() {
  const cvs = $('#certCanvas');
  if (!cvs) return;
  const c = cvs.getContext('2d');
  const w = 1080, h = 1350;
  const r = F.result || { dist: S.best, grade: gradeOf(S.best), zone: zoneIndex(S.best), stage: S.bestStage, boosts: 0 };
  const skin = SKIN(S.skin);
  const draw = function () {
    c.setTransform(1, 0, 0, 1, 0, 0);
    c.clearRect(0, 0, w, h);

    /* 배경 */
    const bg = c.createLinearGradient(0, 0, w * 0.3, h);
    bg.addColorStop(0, '#091A11');
    bg.addColorStop(0.5, '#0B2116');
    bg.addColorStop(1, '#050D09');
    c.fillStyle = bg; c.fillRect(0, 0, w, h);

    const glow = c.createRadialGradient(w * 0.5, 250, 20, w * 0.5, 500, 780);
    glow.addColorStop(0, hexA(skin.aura, 0.24));
    glow.addColorStop(0.5, hexA(skin.aura, 0.07));
    glow.addColorStop(1, 'rgba(0,0,0,0)');
    c.fillStyle = glow; c.fillRect(0, 0, w, h);

    /* 도트 패턴 */
    c.fillStyle = 'rgba(190,255,160,.055)';
    for (let y = 60; y < h; y += 34) {
      for (let x = 60 + ((y / 34) % 2) * 17; x < w; x += 34) {
        c.beginPath(); c.arc(x, y, 1.6, 0, TAU); c.fill();
      }
    }

    /* 테두리 */
    c.strokeStyle = 'rgba(166,226,46,.45)'; c.lineWidth = 3;
    roundRect(c, 42, 42, w - 84, h - 84, 26); c.stroke();
    c.strokeStyle = 'rgba(166,226,46,.16)'; c.lineWidth = 1.5;
    roundRect(c, 56, 56, w - 112, h - 112, 20); c.stroke();

    /* 모서리 장식 */
    c.strokeStyle = 'rgba(220,255,138,.75)'; c.lineWidth = 4;
    [[78, 78, 1, 1], [w - 78, 78, -1, 1], [78, h - 78, 1, -1], [w - 78, h - 78, -1, -1]].forEach(function (q) {
      c.beginPath();
      c.moveTo(q[0], q[1] + q[3] * 42); c.lineTo(q[0], q[1]); c.lineTo(q[0] + q[2] * 42, q[1]);
      c.stroke();
    });

    c.textAlign = 'center';
    /* 브랜드 */
    c.fillStyle = '#9FBF9C';
    c.font = '800 20px Pretendard, sans-serif';
    c.fillText('S I A N   S T U D I O   ·   0 6', w / 2, 122);

    /* 제목 */
    c.fillStyle = '#F3FFE4';
    c.font = '800 70px Pretendard, sans-serif';
    c.fillText('코딱지 비거리 인증서', w / 2, 205);
    c.fillStyle = '#7FA07C';
    c.font = '800 18px Pretendard, sans-serif';
    c.fillText('B O O G E R   F L I G H T   C E R T I F I C A T E', w / 2, 240);

    /* 구분선 */
    const lgr = c.createLinearGradient(150, 0, w - 150, 0);
    lgr.addColorStop(0, 'rgba(166,226,46,0)');
    lgr.addColorStop(0.5, 'rgba(166,226,46,.75)');
    lgr.addColorStop(1, 'rgba(166,226,46,0)');
    c.strokeStyle = lgr; c.lineWidth = 2;
    c.beginPath(); c.moveTo(150, 275); c.lineTo(w - 150, 275); c.stroke();

    /* 거리 */
    c.fillStyle = '#8FB08B';
    c.font = '800 17px Pretendard, sans-serif';
    c.fillText('F I N A L   D I S T A N C E', w / 2, 330);

    const distTxt = fmtNum(r.dist);
    c.font = '800 168px Pretendard, sans-serif';
    const dw = c.measureText(distTxt).width;
    const mw = 52;
    const startX = w / 2 - (dw + mw) / 2;
    c.save();
    c.shadowColor = 'rgba(190,255,110,.45)';
    c.shadowBlur = 36;
    c.fillStyle = '#FFFFFF';
    c.textAlign = 'left';
    c.fillText(distTxt, startX, 480);
    c.restore();
    c.fillStyle = '#A6E22E';
    c.font = '800 46px Pretendard, sans-serif';
    c.textAlign = 'left';
    c.fillText('m', startX + dw + 10, 478);
    c.textAlign = 'center';

    /* 등급 + 지대 */
    const gradeCol = r.grade.g === 'SSS' ? '#C9A8FF' : r.grade.g === 'SS' ? '#7DF9C1' : r.grade.g === 'S' ? '#FFD55C' : '#B7EF4A';
    c.fillStyle = hexA(gradeCol, 0.13);
    roundRect(c, w / 2 - 210, 515, 420, 54, 27); c.fill();
    c.strokeStyle = hexA(gradeCol, 0.5); c.lineWidth = 2; c.stroke();
    c.fillStyle = gradeCol;
    c.font = '800 30px Pretendard, sans-serif';
    c.fillText('등급 ' + r.grade.g + '  ·  ' + ZONES[r.zone].n + ' 도달', w / 2, 552);

    /* 코딱지 */
    c.save();
    c.translate(w / 2, 740);
    const rr2 = 118;
    const ag = c.createRadialGradient(0, 0, rr2 * 0.5, 0, 0, rr2 * 2);
    ag.addColorStop(0, hexA(skin.aura, 0.3));
    ag.addColorStop(1, 'rgba(0,0,0,0)');
    c.fillStyle = ag;
    c.beginPath(); c.arc(0, 0, rr2 * 2, 0, TAU); c.fill();
    c.fillStyle = 'rgba(0,0,0,.3)';
    c.beginPath(); c.ellipse(0, rr2 * 1.05, rr2 * 0.95, rr2 * 0.22, 0, 0, TAU); c.fill();
    drawBoogerBody(c, rr2, S.skin, r.stage, 0.9, 2.6);
    drawBoogerFace(c, rr2, S.skin, 0.9, { wob: 0.04, shine: true });
    c.restore();

    /* 인증 문구 */
    c.fillStyle = '#D6EBC9';
    c.font = '700 27px Pretendard, sans-serif';
    c.fillText('위 코딱지는 「' + S.name + '」 님의 「' + skin.name + '」으로서', w / 2, 950);
    c.fillText('콧구멍을 탈출해 ' + ZONES[r.zone].n + ' ' + fmtNum(r.dist) + 'm 지점까지 비행하였음을 인증합니다.', w / 2, 992);

    /* 스탯 박스 */
    const boxes = [
      ['최종 진화', STAGES[r.stage].n],
      ['공중 부스터', r.boosts + '회'],
      ['최고 기록', fmtNum(S.best) + 'm']
    ];
    const bw = 268, bgap = 20;
    boxes.forEach(function (b, i) {
      const x = w / 2 - (bw * 3 + bgap * 2) / 2 + i * (bw + bgap);
      c.fillStyle = 'rgba(255,255,255,.045)';
      roundRect(c, x, 1035, bw, 86, 14); c.fill();
      c.strokeStyle = 'rgba(190,255,160,.14)'; c.lineWidth = 1.5; c.stroke();
      c.fillStyle = '#7F9C7C';
      c.font = '800 14px Pretendard, sans-serif';
      c.fillText(b[0], x + bw / 2, 1066);
      c.fillStyle = '#EAF7DF';
      c.font = '800 22px Pretendard, sans-serif';
      c.fillText(b[1], x + bw / 2, 1100);
    });

    /* 한마디 */
    const quote = {
      SSS: '“이 코딱지는 은하계에서 온 것으로 추정됩니다.”',
      SS: '“성층권까지 올라간 코딱지는 이제 전설이다.”',
      S: '“구름이 코딱지에 구멍 났습니다.”',
      A: '“빌딩숲을 가로지른 자, 그 이름 코딱지.”',
      B: '“도시는 좁았다. 다음엔 하늘이다.”',
      C: '“골목 끝까지 날아간 코딱지를 기억하라.”',
      D: '“창문 밖은 성공이다. 내일은 더 멀리.”',
      E: '“방 안이지만, 방 안에서 제일 멀리 갔다.”'
    }[r.grade.g] || '“코딱지의 꿈은 끝나지 않는다.”';
    c.fillStyle = hexA(skin.aura, 0.09);
    roundRect(c, 130, 1160, w - 260, 74, 16); c.fill();
    c.fillStyle = '#CFE6C2';
    c.font = '700 22px Pretendard, sans-serif';
    c.fillText(quote, w / 2, 1206);

    /* 날짜 · 직인 */
    const d = new Date();
    const ds = d.getFullYear() + '. ' + (d.getMonth() + 1) + '. ' + d.getDate() + '.';
    c.textAlign = 'left';
    c.fillStyle = '#9EB79A';
    c.font = '700 19px Pretendard, sans-serif';
    c.fillText('발급일  ' + ds + (MP.role ? '   ·   ROOM ' + MP.code : ''), 130, 1272);
    c.textAlign = 'center';

    c.save();
    c.translate(w - 190, 1252);
    c.rotate(-0.12);
    c.strokeStyle = 'rgba(255,120,120,.75)';
    c.lineWidth = 3;
    c.beginPath(); c.arc(0, 0, 44, 0, TAU); c.stroke();
    c.beginPath(); c.arc(0, 0, 36, 0, TAU); c.stroke();
    c.fillStyle = 'rgba(255,120,120,.85)';
    c.font = '800 22px Pretendard, sans-serif';
    c.fillText('코딱지', 0, 3);
    c.font = '800 10px Pretendard, sans-serif';
    c.fillText('SIAN STUDIO', 0, 22);
    c.restore();

    c.fillStyle = '#5B7359';
    c.font = '700 15px Pretendard, sans-serif';
    c.fillText('wjdtldks2007-art.github.io/booger-launcher', w / 2, 1288);
  };
  if (document.fonts && document.fonts.ready) {
    document.fonts.ready.then(draw).catch(draw);
  } else draw();
}

function certBlob(cb) {
  const cvs = $('#certCanvas');
  if (!cvs) { cb(null); return; }
  if (cvs.toBlob) cvs.toBlob(function (b) { cb(b); }, 'image/png');
  else {
    const url = cvs.toDataURL('image/png');
    cb({ url: url });
  }
}
function saveCert() {
  const r = F.result || { dist: S.best };
  certBlob(function (b) {
    if (!b) return;
    const url = b.url || URL.createObjectURL(b);
    const a = document.createElement('a');
    a.href = url;
    a.download = 'booger-' + Math.round(r.dist) + 'm.png';
    document.body.appendChild(a);
    a.click();
    setTimeout(function () { document.body.removeChild(a); if (!b.url) URL.revokeObjectURL(url); }, 1200);
    SFX.coin();
    toast('인증서 저장 완료', '단톡방에 올려서 자랑하세요', '📜', 2600);
  });
}
function shareCert() {
  const r = F.result || { dist: S.best };
  certBlob(function (b) {
    if (!b) return;
    try {
      const file = new File([b], 'booger-' + Math.round(r.dist) + 'm.png', { type: 'image/png' });
      if (navigator.canShare && navigator.canShare({ files: [file] })) {
        navigator.share({ files: [file], title: '코딱지 비거리 인증서', text: '내 코딱지가 ' + fmtNum(r.dist) + 'm 날아갔다 🦠' }).catch(function () { });
      } else {
        saveCert();
        toast('공유를 지원하지 않아 저장했습니다', '이미지를 직접 올려 주세요', '📥', 2600);
      }
    } catch (e) { saveCert(); }
  });
}

/* ==========================================================================
   12. 멀티플레이 (공개 WSS 릴레이)
   ========================================================================== */
const MP_CHARS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const MP_RELAYS = [
  { id: 'or', wrap: true, url: function (ch) { return 'wss://relay.open-rooms.dev/rooms/' + ch; } },
  { id: 'mp', wrap: false, url: function (ch) { return 'wss://router.metapage.io/' + ch; } }
];
const MP = {
  role: null, code: '', id: '', state: 'idle', err: '',
  relays: new Map(), seen: new Map(), seq: 0,
  players: new Map(), lastBeats: 0, hiTimer: 0, watchTimer: 0,
  joinAt: 0, hostAt: 0, joinCode: '', want: false
};

function mpRand(n) {
  let s = '';
  for (let i = 0; i < n; i++) s += MP_CHARS[Math.floor(Math.random() * MP_CHARS.length)];
  return s;
}
function mpChannel(code) {
  const c = String(code || '').toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 6);
  let h = 0x811c9dc5;
  for (let i = 0; i < c.length; i++) { h ^= c.charCodeAt(i); h = Math.imul(h, 0x01000193) >>> 0; }
  return 'bgr7-' + c.toLowerCase() + '-' + h.toString(36).slice(0, 6);
}
function mpInviteURL() {
  return location.origin + location.pathname + '?room=' + MP.code;
}

function mpRelayOpen(def) {
  if (MP.relays.has(def.id)) return;
  const rec = { id: def.id, def: def, ws: null, ok: false, tries: 0, timer: 0 };
  MP.relays.set(def.id, rec);
  mpRelaySocket(rec);
}
function mpRelaySocket(rec) {
  if (!MP.role) return;
  if (rec.ws) return;
  let ws;
  try { ws = new WebSocket(rec.def.url(mpChannel(MP.code))); } catch (e) { mpRelayRetry(rec); return; }
  rec.ws = ws;
  const guard = setTimeout(function () { if (rec.ws === ws && !rec.ok) { try { ws.close(); } catch (e) { } } }, 16000);
  ws.onopen = function () {
    clearTimeout(guard);
    if (rec.ws !== ws) { try { ws.close(); } catch (e) { } return; }
    rec.ok = true; rec.tries = 0;
    if (rec.def.wrap) { try { ws.send(JSON.stringify({ type: 'hello', slug: 'bgr' + mpRand(6).toLowerCase() })); } catch (e) { } }
    if (MP.role === 'guest' && MP.state === 'connecting') mpHi();
    if (MP.role === 'host') { MP.state = 'live'; mpRender(); }
  };
  ws.onmessage = function (ev) { mpRelayIn(rec.def, ev && ev.data); };
  ws.onerror = function () { };
  ws.onclose = function () {
    clearTimeout(guard);
    if (rec.ws === ws) rec.ws = null;
    rec.ok = false;
    mpRelayRetry(rec);
  };
}
function mpRelayRetry(rec) {
  if (!MP.role) return;
  if (rec.timer) clearTimeout(rec.timer);
  rec.tries = Math.min(20, rec.tries + 1);
  const wait = rec.tries <= 1 ? 600 : Math.min(8000, 600 * rec.tries);
  rec.timer = setTimeout(function () { rec.timer = 0; mpRelaySocket(rec); }, wait);
}
function mpNetOpen() {
  MP_RELAYS.forEach(mpRelayOpen);
  if (!MP.watchTimer) MP.watchTimer = setInterval(mpWatch, 1000);
}
function mpNetClose() {
  if (MP.watchTimer) { clearInterval(MP.watchTimer); MP.watchTimer = 0; }
  if (MP.hiTimer) { clearInterval(MP.hiTimer); MP.hiTimer = 0; }
  MP.relays.forEach(function (rec) {
    if (rec.timer) clearTimeout(rec.timer);
    const ws = rec.ws; rec.ws = null; rec.ok = false;
    if (ws) { try { ws.close(); } catch (e) { } }
  });
  MP.relays.clear();
  MP.seen.clear();
}
function mpWatch() {
  if (!MP.role) { mpNetClose(); return; }
  const now = Date.now();
  MP.relays.forEach(function (rec) { if (!rec.ok && !rec.ws && !rec.timer) mpRelayRetry(rec); });
  if (MP.state === 'live') {
    if (now - MP.lastBeats > 2600) { MP.lastBeats = now; mpBeat(); }
    /* 12초 넘게 소식 없는 친구 정리 */
    let changed = false;
    MP.players.forEach(function (p, id) {
      if (now - p.last > 14000) { MP.players.delete(id); changed = true; }
    });
    if (changed) mpRefresh();
  }
  if (MP.role === 'guest' && MP.state === 'connecting' && now - MP.joinAt > 45000) {
    MP.state = 'live';
    mpRender();
    toast('릴레이 연결만 확인했습니다', '친구가 방을 열었는지는 코드로 확인하세요', '🌐', 3000);
  }
}
function mpPub(msg) {
  if (!MP.role) return;
  msg.f = MP.id;
  msg.n = ++MP.seq;
  const raw = JSON.stringify(msg);
  MP.relays.forEach(function (rec) {
    if (!rec.ok || !rec.ws || rec.ws.readyState !== 1) return;
    try {
      if (rec.def.wrap) rec.ws.send(JSON.stringify({ v: 1, id: 'm' + MP.id + MP.seq + mpRand(3), kind: 'message', to: '*', encrypted: false, payload: raw }));
      else rec.ws.send(raw);
    } catch (e) { }
  });
}
function mpRelayIn(def, data) {
  if (typeof data !== 'string' || !data) return;
  let obj;
  try { obj = JSON.parse(data); } catch (e) { return; }
  if (!obj || typeof obj !== 'object') return;
  if (def.wrap) {
    if (obj.kind !== 'message' || typeof obj.payload !== 'string') return;
    try { obj = JSON.parse(obj.payload); } catch (e) { return; }
  }
  if (!obj || typeof obj !== 'object' || !obj.t) return;
  if (obj.f === MP.id) return;
  if (obj.n != null) {
    const key = obj.f + ':' + obj.n;
    if (MP.seen.has(key)) return;
    MP.seen.set(key, 1);
    if (MP.seen.size > 700) { let k = 200; MP.seen.forEach(function (v, kk) { if (k-- > 0) MP.seen.delete(kk); }); }
  }
  if (obj.to && obj.to !== MP.id && obj.to !== 'h') return;
  mpHandle(obj);
}
function mpHandle(msg) {
  const from = String(msg.f || '');
  if (!from) return;
  if (msg.t === 'hi') {
    if (MP.role === 'host') {
      mpPub({ t: 'welcome', to: from, code: MP.code, roster: mpRoster() });
    }
    return;
  }
  if (msg.t === 'welcome' && MP.role === 'guest' && MP.state === 'connecting') {
    MP.state = 'live';
    if (msg.code) MP.code = String(msg.code).toUpperCase().slice(0, 6);
    if (Array.isArray(msg.roster)) msg.roster.forEach(mpMergePlayer);
    mpRender(); mpRefresh();
    toast('친구 방에 접속!', '코드 ' + MP.code + ' · 서로의 비거리가 보입니다', '🌐', 3000, 'gold');
    return;
  }
  if (msg.t === 'p') {
    mpMergePlayer({ id: from, name: msg.name, best: msg.best, skin: msg.skin, stage: msg.stage, path: msg.path, last: Date.now() });
    return;
  }
  if (msg.t === 'd') {
    const prev = MP.players.get(from);
    const rec = {
      id: from, name: String(msg.name || (prev && prev.name) || '친구'),
      best: Math.max(0, +msg.d || 0), skin: msg.skin || (prev && prev.skin) || 'sian',
      stage: msg.st || 0, path: Array.isArray(msg.path) ? msg.path : null, last: Date.now()
    };
    if (!prev || rec.best >= prev.best) MP.players.set(from, rec);
    else { prev.last = Date.now(); }
    mpRefresh();
    if (MP.state === 'live') {
      toast(rec.name + ' 님이 코딱지를 날렸다!', fmtNum(rec.best) + 'm · ' + (msg.g || ''), '💥', 2600);
      SFX.hit('bird');
    }
    return;
  }
  if (msg.t === 'bye') {
    if (MP.players.has(from)) { MP.players.delete(from); mpRefresh(); }
  }
}
function mpMergePlayer(p) {
  if (!p || !p.id || p.id === MP.id) return;
  const prev = MP.players.get(p.id) || {};
  const next = {
    id: p.id,
    name: String(p.name || prev.name || '친구').slice(0, 10) || '친구',
    best: Math.max(prev.best || 0, Math.max(0, +p.best || 0)),
    skin: SKIN_MAP[p.skin] ? p.skin : (prev.skin || 'sian'),
    stage: clamp(Math.floor(+p.stage || prev.stage || 0), 0, 5),
    path: Array.isArray(p.path) && p.path.length ? p.path : (prev.path || null),
    last: Date.now()
  };
  MP.players.set(p.id, next);
  mpRefresh();
}
function mpRoster() {
  const arr = [{ id: MP.id, name: S.name, best: S.best, skin: S.skin, stage: S.bestStage }];
  MP.players.forEach(function (p) { arr.push({ id: p.id, name: p.name, best: p.best, skin: p.skin, stage: p.stage }); });
  return arr;
}
function mpRanking() {
  const arr = [{ id: 'me', name: S.name || '나', best: S.best || 0, skin: S.skin, me: true }];
  MP.players.forEach(function (p) {
    arr.push({ id: p.id, name: p.name, best: p.best, skin: p.skin, me: false });
  });
  arr.sort(function (a, b) { return b.best - a.best; });
  return arr;
}
function mpBeat() {
  mpPub({
    t: 'p', name: S.name, best: S.best, skin: S.skin, stage: S.bestStage,
    path: (F.result && F.result.path) || null
  });
}
function mpHi() {
  if (MP.role !== 'guest') return;
  mpPub({ t: 'hi', name: S.name });
}
function mpSendThrow(dist, grade, stage) {
  if (!MP.role) return;
  const path = [];
  if (F.trail.length) {
    const step = Math.max(1, Math.floor(F.trail.length / 24));
    for (let i = 0; i < F.trail.length; i += step) {
      path.push([Math.round(F.trail[i].x * M_PER_PX), Math.round(-F.trail[i].y * M_PER_PX)]);
    }
    path.push([Math.round(F.maxX * M_PER_PX), 0]);
  }
  if (F.result) F.result.path = path;
  mpPub({ t: 'd', d: dist, g: grade, st: stage, path: path, name: S.name, skin: S.skin });
  mpBeat();
}

function mpStartHost() {
  audioResume();
  MP.id = 'h';
  MP.role = 'host';
  MP.code = mpRand(4);
  MP.state = 'connecting';
  MP.players.clear();
  MP.seq = 0;
  MP.lastBeats = 0;
  mpNetOpen();
  mpRender();
  mpRefresh();
  toast('방을 열었습니다 · ' + MP.code, '친구에게 초대 링크를 보내세요', '🌐', 3400, 'gold');
  SFX.evolve();
  setTimeout(function () { if (MP.role === 'host' && MP.state === 'connecting') { MP.state = 'live'; mpRender(); } }, 1500);
}
function mpStartJoin(codeRaw) {
  audioResume();
  const code = String(codeRaw || '').toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 6);
  if (code.length < 4) { toast('코드가 짧아요', '4자리 코드를 입력해 주세요', '⌨️', 2000, 'bad'); return; }
  MP.id = 'g' + mpRand(5).toLowerCase();
  MP.role = 'guest';
  MP.code = code;
  MP.joinCode = code;
  MP.state = 'connecting';
  MP.seq = 0;
  MP.players.clear();
  MP.joinAt = Date.now();
  MP.lastBeats = 0;
  mpNetOpen();
  if (MP.hiTimer) clearInterval(MP.hiTimer);
  MP.hiTimer = setInterval(mpHi, 1000);
  mpHi();
  mpRender();
  mpRefresh();
}
function mpLeave(quiet) {
  if (MP.role) mpPub({ t: 'bye' });
  mpNetClose();
  MP.role = null; MP.code = ''; MP.id = ''; MP.state = 'idle';
  MP.players.clear(); MP.joinCode = '';
  mpRender();
  mpRefresh();
  if (!quiet) toast('방에서 나왔습니다', '혼자서도 계속 날릴 수 있어요', '🚪', 2200);
}

function mpRender() {
  const body = $('#mpBody'), live = $('#mpLive'), wait = $('#mpWait');
  const note = $('#mpNote');
  if (!body) return;
  const connecting = MP.state === 'connecting' && MP.role;
  body.hidden = !!MP.role;
  live.hidden = !MP.role;
  wait.hidden = !connecting;
  if (note) note.hidden = connecting;
  if (MP.role) {
    const cb = $('#mpCodeBig'); if (cb) cb.textContent = MP.code;
    const link = $('#mpLink'); if (link) link.value = mpInviteURL();
  }
  if (connecting) {
    const wt = $('#mpWaitTitle');
    if (wt) wt.textContent = MP.role === 'host' ? '방을 여는 중…' : '방에 들어가는 중…';
    const wn = $('#mpWaitNote');
    if (wn) wn.textContent = MP.role === 'host' ? '실시간 연결을 준비하고 있습니다' : '호스트 응답을 기다리는 중 · 잠시만요';
  }
  const dot = $('#mpDot');
  if (dot) dot.parentNode.classList.toggle('live', !!MP.role);
  mpRefresh();
}

function mpRefresh() {
  const btn = $('#mpBtn');
  if (btn) btn.classList.toggle('live', !!MP.role);
  const strip = $('#mpStrip');
  if (strip) strip.classList.toggle('on', !!MP.role && (MODE === 'fly' || MODE === 'roll' || MODE === 'result'));
  const sc = $('#stripCode'); if (sc) sc.textContent = MP.code || '----';

  const track = $('#stripTrack');
  if (track) {
    Array.prototype.forEach.call(track.querySelectorAll('.strip-dot'), function (n) { n.remove(); });
    const me = track.querySelector('.strip-me');
    const myBest = Math.max(S.best, F.result ? F.result.dist : 0);
    if (me) {
      me.style.left = clamp(myBest / 6000 * 100, 2, 98) + '%';
      me.textContent = '나 ' + fmtNum(myBest) + 'm';
    }
    let ni = 0;
    MP.players.forEach(function (p) {
      const d = document.createElement('span');
      d.className = 'strip-dot';
      d.style.left = clamp(p.best / 6000 * 100, 2, 98) + '%';
      d.style.bottom = (ni % 2 ? 11 : 3) + 'px';
      d.textContent = p.name.slice(0, 4) + ' ' + Math.round(p.best) + 'm';
      track.appendChild(d);
      ni++;
    });
  }
  const ranks = $('#stripRanks');
  if (ranks) {
    const rk = mpRanking();
    ranks.innerHTML = rk.slice(0, 4).map(function (p, i) {
      return '<span>' + (i === 0 ? '👑' : '·') + ' ' + esc(p.name) + ' <b>' + fmtNum(p.best) + 'm</b></span>';
    }).join('');
  }
  const pl = $('#mpPlayers');
  if (pl) {
    const rk = mpRanking();
    pl.innerHTML = rk.map(function (p, i) {
      return '<li class="' + (p.me ? 'me' : '') + '"><span class="rk">' + (i + 1) + '</span><b>' + esc(p.name) + '</b><em>' + fmtNum(p.best) + 'm</em></li>';
    }).join('');
  }
  renderRoomRank();
}

function openMp() {
  const m = $('#mpModal');
  if (!m) return;
  m.classList.add('on');
  m.setAttribute('aria-hidden', 'false');
  const ni = $('#mpName');
  if (ni) ni.value = S.name;
  mpRender();
  if (!MP.role) { const ci = $('#mpCodeInput'); if (ci) ci.value = ''; }
}
function closeMp() {
  const m = $('#mpModal');
  if (m) { m.classList.remove('on'); m.setAttribute('aria-hidden', 'true'); }
}

/* ==========================================================================
   13. 입력
   ========================================================================== */
const PTR = { id: null, down: false, moved: 0, t0: 0, x: 0, y: 0, mode: '' };
function evPos(e) {
  const r = cv.getBoundingClientRect();
  return { x: e.clientX - r.left, y: e.clientY - r.top };
}
function onDown(e) {
  if (e.button != null && e.button > 0) return;
  audioResume();
  const p = evPos(e);
  cv.classList.add('grabbing');
  try { cv.setPointerCapture(e.pointerId); } catch (err) { }
  PTR.id = e.pointerId; PTR.down = true; PTR.moved = 0; PTR.t0 = performance.now();
  PTR.x = p.x; PTR.y = p.y; PTR.mode = MODE;

  if (MODE === 'roll') {
    const r = boogerR();
    const d = Math.hypot(p.x - R.x, p.y - R.y);
    if (true) {
      const off = Math.min(1, (r * 1.15) / Math.max(1, d));
      R.grab = { ox: (p.x - R.x) * off, oy: (p.y - R.y) * off };
      R.finger.on = true; R.finger.press = 1;
      R.finger.x = p.x; R.finger.y = p.y;
      const rh = $('#rollHint'); if (rh) rh.style.opacity = '0';
      SFX.squelch(0.7);
    }
    e.preventDefault();
    return;
  }
  if (MODE === 'fly' && F.phase === 'aim') {
    F.aim.on = true;
    F.aim.sx = p.x; F.aim.sy = p.y;
    F.aim.x = p.x; F.aim.y = p.y;
    const ab = $('#aimBar'); if (ab) ab.classList.add('on');
    e.preventDefault();
    return;
  }
  e.preventDefault();
}
function onMove(e) {
  if (!PTR.down || e.pointerId !== PTR.id) return;
  const p = evPos(e);
  PTR.moved += Math.hypot(p.x - PTR.x, p.y - PTR.y);
  PTR.x = p.x; PTR.y = p.y;
  if (MODE === 'roll') {
    R.finger.x = p.x; R.finger.y = p.y;
    R.finger.a = Math.atan2(R.y - p.y, R.x - p.x) + Math.PI / 2;
    if (R.grab) e.preventDefault();
  } else if (MODE === 'fly' && F.phase === 'aim' && F.aim.on) {
    F.aim.x = p.x; F.aim.y = p.y;
    e.preventDefault();
  }
}
function onUp(e) {
  if (e.pointerId !== PTR.id) return;
  cv.classList.remove('grabbing');
  const dur = performance.now() - PTR.t0;
  PTR.down = false; PTR.id = null;
  if (MODE === 'roll') {
    if (R.grab) {
      R.grab = null;
      R.finger.on = false; R.finger.press = 0;
      SFX.squelch(1);
    }
    return;
  }
  if (MODE === 'fly' && F.phase === 'aim') {
    if (F.aim.on) {
      const v = aimVector();
      F.aim.on = false;
      const ab = $('#aimBar'); if (ab) ab.classList.remove('on');
      if (v.power > 0.07) launch();
    }
    return;
  }
  if (MODE === 'fly' && F.phase === 'fly' && dur < 320 && PTR.moved < 16) boost();
}
function onCancel() {
  PTR.down = false; PTR.id = null;
  R.grab = null; R.finger.on = false;
  F.aim.on = false;
  const ab = $('#aimBar'); if (ab) ab.classList.remove('on');
  cv.classList.remove('grabbing');
}
cv.addEventListener('pointerdown', onDown, { passive: false });
cv.addEventListener('pointermove', onMove, { passive: false });
cv.addEventListener('pointerup', onUp);
cv.addEventListener('pointercancel', onCancel);
cv.addEventListener('contextmenu', function (e) { e.preventDefault(); });

document.addEventListener('keydown', function (e) {
  if (e.repeat) return;
  if (e.code === 'Space') {
    if (MODE === 'roll') { e.preventDefault(); fireNow(); }
    else if (MODE === 'fly' && F.phase === 'fly') { e.preventDefault(); boost(); }
    else if (MODE === 'title') { e.preventDefault(); startRoll(); }
  }
  if (e.code === 'Escape') {
    closeLab(); closeMp(); closeCert();
  }
});

/* ==========================================================================
   14. 버튼 연결
   ========================================================================== */
function bindUI() {
  const on = function (sel, ev, fn) { const n = $(sel); if (n) n.addEventListener(ev, fn); };

  on('#startBtn', 'click', function () { SFX.click(); startRoll(); });
  on('#againBtn', 'click', function () { SFX.click(); startRoll(); });
  on('#fireBtn', 'click', function () { fireNow(); });
  on('#labBtn', 'click', function () { openLab('up'); });
  on('#labBtn2', 'click', function () { openLab('up'); });
  on('#openDexTop', 'click', function () { openLab('dex'); });
  on('#labClose', 'click', function () { closeLab(); SFX.click(); });
  on('#homeBtn', 'click', function () { goTitle(); SFX.click(); });
  on('#flyBack', 'click', function () {
    if (MODE === 'fly' || MODE === 'result') { goTitle(); SFX.click(); }
  });
  on('#certBtn', 'click', function () { openCert(); });
  on('#certClose', 'click', function () { closeCert(); });
  on('#certSave', 'click', function () { saveCert(); });
  on('#certShare', 'click', function () { shareCert(); });
  on('#mpBtn', 'click', function () { openMp(); SFX.click(); });
  on('#mpTitleBtn', 'click', function () { openMp(); SFX.click(); });
  on('#mpResultBtn', 'click', function () { openMp(); SFX.click(); });
  on('#mpClose', 'click', function () { closeMp(); });
  on('#mpHostBtn', 'click', function () { saveName(); mpStartHost(); });
  on('#mpJoinBtn', 'click', function () {
    saveName();
    const ci = $('#mpCodeInput');
    mpStartJoin(ci ? ci.value : '');
  });
  on('#mpCodeInput', 'input', function (e) {
    e.target.value = e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 4);
  });
  on('#mpCopyBtn', 'click', function () { copyLink(); });
  on('#mpLeaveBtn', 'click', function () { mpLeave(); });
  on('#mpCancelBtn', 'click', function () { mpLeave(true); });
  on('#mpName', 'input', function (e) { /* 저장은 시작 시 */ });
  on('#soundBtn', 'click', toggleSound);
  on('#resetBtn', 'click', resetSave);
  on('#howBtn', 'click', showHow);
  on('#mpCodeInput', 'keydown', function (e) { if (e.key === 'Enter') { saveName(); mpStartJoin(e.target.value); } });

  $$('.tabs .tab').forEach(function (b) {
    b.addEventListener('click', function () { setLabTab(b.getAttribute('data-tab')); SFX.click(); });
  });

  document.addEventListener('visibilitychange', function () {
    if (!document.hidden && MP.role) {
      MP.relays.forEach(function (rec) { if (!rec.ws) mpRelaySocket(rec); });
      mpBeat();
    }
  });
  window.addEventListener('online', function () { if (MP.role) { MP.relays.forEach(function (rec) { if (!rec.ws) mpRelaySocket(rec); }); mpBeat(); } });
}

function saveName() {
  const ni = $('#mpName');
  if (!ni) return;
  let v = String(ni.value || '').trim().slice(0, 10);
  if (!v) v = '정시안';
  if (v !== S.name) { S.name = v; saveNow(); }
  renderRoomRank();
}

function copyLink() {
  const url = mpInviteURL();
  const done = function () { toast('초대 링크 복사 완료', '단톡방에 붙여넣으세요', '🔗', 2400); SFX.coin(); };
  if (navigator.clipboard && navigator.clipboard.writeText) {
    navigator.clipboard.writeText(url).then(done).catch(function () { fallbackCopy(url); });
  } else {
    fallbackCopy(url);
  }
}
function fallbackCopy(text) {
  try {
    const ta = document.createElement('textarea');
    ta.value = text; ta.setAttribute('readonly', '');
    ta.style.cssText = 'position:fixed;left:-9999px;top:0;opacity:0';
    document.body.appendChild(ta); ta.select();
    const ok = document.execCommand && document.execCommand('copy');
    document.body.removeChild(ta);
    if (ok) toast('초대 링크 복사 완료', '단톡방에 붙여넣으세요', '🔗', 2400);
    else toast('링크를 직접 복사해 주세요', text, '🔗', 4000);
  } catch (e) { toast('링크를 직접 복사해 주세요', text, '🔗', 4000); }
}

function toggleSound() {
  S.sound = !S.sound;
  saveNow();
  if (AU.master) AU.master.gain.value = S.sound ? 0.26 : 0;
  const b = $('#soundBtn');
  if (b) { b.textContent = S.sound ? '🔊' : '🔇'; b.classList.toggle('off', !S.sound); b.setAttribute('aria-pressed', S.sound ? 'true' : 'false'); b.setAttribute('aria-label', S.sound ? '소리 끄기' : '소리 켜기'); }
  if (S.sound) SFX.click();
}
function syncSoundBtn() {
  const b = $('#soundBtn');
  if (!b) return;
  b.textContent = S.sound ? '🔊' : '🔇';
  b.classList.toggle('off', !S.sound);
  b.setAttribute('aria-pressed', S.sound ? 'true' : 'false');
}

function resetSave() {
  if (!window.confirm('모든 기록과 콧물머니, 강화가 초기화됩니다. 계속할까요?')) return;
  S = JSON.parse(JSON.stringify(DEF_SAVE));
  saveNow();
  renderLab(); renderTitle(); updateCoins();
  toast('기록을 초기화했습니다', '새 코딱지로 다시 시작!', '🧹', 2400);
}

function showHow() {
  toast('1. 코딱지를 잡고 문질러 굴리기', '2. 먼지 먹여 크게 → 3. 뒤로 당겨 발사!', '❓', 5200);
  SFX.click();
}

function goTitle() {
  MODE = 'title';
  setModeUI('title');
  renderTitle();
  requestAnimationFrame(paintSkinPreviews);
}

function closeAllSheets() {
  closeLab(); closeMp(); closeCert();
}

/* ==========================================================================
   15. 시작 · 루프
   ========================================================================== */
let lastTs = 0;
function loop(ts) {
  requestAnimationFrame(loop);
  if (!lastTs) lastTs = ts;
  let dt = (ts - lastTs) / 1000;
  lastTs = ts;
  if (!isFinite(dt) || dt <= 0) dt = 0.016;
  dt = Math.min(dt, 0.05);
  const t = ts / 1000;

  if (MODE === 'roll') {
    updateRoll(dt);
    drawRollScene(t);
  } else if (MODE === 'fly' || MODE === 'result') {
    updateFly(dt);
    drawFlyScene(ctx, t);
  } else if (MODE === 'title') {
    drawTitleScene(t);
  }
}

function init() {
  loadSave();
  resize();
  syncSoundBtn();
  updateCoins();
  renderTitle();
  bindUI();
  setModeUI('title');

  /* ?room= 초대 링크 자동 참가 */
  let invite = '';
  try {
    const q = new URLSearchParams(location.search);
    invite = (q.get('room') || '').toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 4);
  } catch (e) { }
  if (invite.length === 4) {
    setTimeout(function () {
      openMp();
      const ci = $('#mpCodeInput'); if (ci) ci.value = invite;
      toast('초대 링크로 들어왔습니다', '참가 버튼을 누르면 방에 들어갑니다', '🌐', 3600);
    }, 700);
  }

  requestAnimationFrame(loop);
  setTimeout(function () {
    const ld = $('#loading');
    if (ld) ld.classList.add('done');
    requestAnimationFrame(paintSkinPreviews);
  }, 420);
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(function () { requestAnimationFrame(paintSkinPreviews); });

  /* 자동 저장 */
  setInterval(function () { if (saveT) { clearTimeout(saveT); saveNow(); } }, 15000);
  window.addEventListener('pagehide', function () { saveNow(); if (MP.role) { try { mpPub({ t: 'bye' }); } catch (e) { } } });
}

/* 테스트/디버그용 읽기 전용 핸들 */
window.__BG = {
  save: function () { return JSON.parse(JSON.stringify(S)); },
  mode: function () { return MODE; },
  roll: function () { return { grow: R.grow, stage: R.stage, x: R.x, y: R.y, r: boogerR(), parts: R.parts.length }; },
  fly: function () { return { phase: F.phase, dist: F.dist, maxX: F.maxX, alt: F.maxAlt, x: F.x, y: F.y, vx: F.vx, vy: F.vy, r: F.r, boosts: F.boostsLeft, hits: F.hits, ended: F.ended }; },
  result: function () { return F.result; },
  mp: function () { return { role: MP.role, state: MP.state, code: MP.code, players: mpRanking() }; },
  stats: stats,
  grant: function (n) { S.coins += n; saveNow(); updateCoins(true); renderLab(); },
  win: function () { if (MODE === 'fly' || MODE === 'result') { F.maxX = Math.max(F.maxX, 9000); endFlight(); } },
  mpScore: function (d) { S.best = Math.max(S.best, d); mpSendThrow(d, 'A', 2); return mpRanking(); },
  rollSet: function (g) { R.grow = g; R.stage = 0; for (let i = 0; i < STAGE_CUTS.length; i++) if (g >= STAGE_CUTS[i]) R.stage = i + 1; return { g: R.grow, stage: R.stage }; },
  jump: function (d, alt) { F.phase = 'fly'; F.ended = false; F.x = d / M_PER_PX; F.y = -alt / M_PER_PX; F.maxX = F.x; F.maxAlt = Math.max(F.maxAlt, -F.y); F.cam.x = F.x; F.cam.y = F.y - 40; }
};

if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
else init();

})();

