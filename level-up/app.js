/* ==========================================================================
   REALITY LEVEL UP : STATUS
   모든 기록은 localStorage 에만 저장됩니다. 서버 없음, 비용 0원.
   ========================================================================== */
(function () {
  "use strict";

  /* ---------------------------------------------------------------- utils */
  const $ = (id) => document.getElementById(id);
  const pad = (n) => String(n).padStart(2, "0");
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const escapeHtml = (s) => String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
  const dateKey = (d = new Date()) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const STATS = [
    { k: "STR", n: "체력", c: "#FF7A7A" },
    { k: "INT", n: "지력", c: "#3AE4FF" },
    { k: "WLT", n: "재력", c: "#F5C453" },
    { k: "CHA", n: "매력", c: "#F472B6" },
    { k: "WIL", n: "의지", c: "#A78BFA" },
  ];
  const statOf = (k) => STATS.find((s) => s.k === k) || STATS[0];
  const RANK_COLORS = { E: "#7DD3FC", D: "#3AE4FF", C: "#60A5FA", B: "#A78BFA", A: "#F5C453", S: "#FF5D73" };
  const TITLES = [
    [30, "신화"], [25, "전설"], [20, "초월자"], [16, "그랜드마스터"], [13, "마스터"],
    [12, "에이스"], [11, "베테랑"], [10, "헌터"], [9, "선봉"], [8, "정예"], [7, "돌격자"],
    [6, "승부사"], [5, "챌린저"], [4, "도전자"], [3, "루키"], [2, "추적자"], [1, "각성자"],
  ];
  const CLASS_BY_STAT = { STR: "근력형 헌터", INT: "분석형 헌터", WLT: "자본형 헌터", CHA: "매력형 헌터", WIL: "의지형 헌터" };

  const titleOf = (lv) => (TITLES.find(([min]) => lv >= min) || [1, "각성자"])[1];
  const nextTitle = (lv) => {
    const up = TITLES.filter(([min]) => min > lv).sort((a, b) => a[0] - b[0])[0];
    return up ? { lv: up[0], name: up[1] } : null;
  };
  const expNeed = (lv) => Math.round((100 * Math.pow(1.3, lv - 1)) / 5) * 5;
  const rankOf = (lv) => (lv >= 25 ? "S" : lv >= 20 ? "A" : lv >= 15 ? "B" : lv >= 10 ? "C" : lv >= 5 ? "D" : "E");
  const statGain = (exp) => Math.max(1, Math.round(exp / 15));

  /* ---------------------------------------------------------------- data */
  const KEY = "rlu_state_v1";
  const DEFAULT_QUESTS = [
    { id: "q-water", name: "물 500ml 마시기", kind: "daily", stat: "STR", exp: 15, coin: 3 },
    { id: "q-eng", name: "영어 한 문장 말하기", kind: "daily", stat: "INT", exp: 25, coin: 5 },
    { id: "q-money", name: "알바·수익 활동 1건", kind: "daily", stat: "WLT", exp: 40, coin: 8 },
    { id: "q-walk", name: "20분 걷기·운동", kind: "daily", stat: "STR", exp: 30, coin: 6 },
    { id: "q-delay", name: "오늘 미룬 일 1개 끝내기", kind: "daily", stat: "WIL", exp: 30, coin: 6 },
  ];
  const DEFAULT_REWARDS = [
    { id: "r-coffee", name: "아이스아메리카노 1잔", cost: 30, icon: "☕" },
    { id: "r-youtube", name: "유튜브 30분 자유", cost: 20, icon: "▶" },
    { id: "r-snack", name: "맛있는 간식", cost: 40, icon: "🍫" },
    { id: "r-rest", name: "하루 완전 휴식", cost: 100, icon: "🌙" },
    { id: "r-chicken", name: "치킨 한 마리", cost: 150, icon: "🍗" },
  ];

  function freshState() {
    const today = dateKey();
    return {
      v: 1,
      name: "헌터",
      level: 1,
      exp: 0,
      coins: 0,
      stats: { STR: 10, INT: 10, WLT: 10, CHA: 10, WIL: 10 },
      streak: 1,
      bestStreak: 1,
      lastVisit: today,
      lastDaily: today,
      totalQuests: 0,
      totalExp: 0,
      quests: DEFAULT_QUESTS.map((q) => ({ ...q, done: false, doneDate: null, count: 0, custom: false })),
      rewards: DEFAULT_REWARDS.map((r) => ({ ...r })),
      inventory: [],
    };
  }

  function load() {
    let s = null;
    try { s = JSON.parse(localStorage.getItem(KEY) || "null"); } catch (e) { s = null; }
    if (!s || typeof s !== "object") return freshState();
    const base = freshState();
    const out = Object.assign(base, s);
    out.stats = Object.assign(base.stats, s.stats || {});
    out.quests = Array.isArray(s.quests) ? s.quests.filter((q) => q && q.id && q.name).map((q) => ({
      id: String(q.id), name: String(q.name).slice(0, 40),
      kind: q.kind === "free" ? "free" : "daily",
      stat: statOf(q.stat).k, exp: clamp(Number(q.exp) || 10, 5, 500),
      coin: clamp(Number(q.coin) || 0, 0, 999),
      done: !!q.done, doneDate: q.doneDate || null, count: Number(q.count) || 0, custom: !!q.custom,
    })) : base.quests;
    out.rewards = Array.isArray(s.rewards) ? s.rewards.filter((r) => r && r.name).map((r) => ({
      id: String(r.id || "r" + Math.random().toString(36).slice(2, 8)),
      name: String(r.name).slice(0, 30), cost: clamp(Number(r.cost) || 10, 1, 9999),
      icon: r.icon || "◆",
    })) : base.rewards;
    out.inventory = Array.isArray(s.inventory) ? s.inventory.filter((i) => i && i.name) : [];
    out.level = clamp(Number(out.level) || 1, 1, 999);
    out.coins = Math.max(0, Number(out.coins) || 0);
    out.exp = Math.max(0, Number(out.exp) || 0);
    out.totalExp = Math.max(0, Number(out.totalExp) || 0);
    out.totalQuests = Math.max(0, Number(out.totalQuests) || 0);
    out.streak = Math.max(1, Number(out.streak) || 1);
    out.bestStreak = Math.max(out.streak, Number(out.bestStreak) || 1);
    out.name = String(out.name || "헌터").slice(0, 12) || "헌터";
    return out;
  }

  let state = load();

  let saveTimer = 0;
  function save() {
    clearTimeout(saveTimer);
    saveTimer = setTimeout(() => {
      try { localStorage.setItem(KEY, JSON.stringify(state)); } catch (e) { /* private mode */ }
    }, 120);
  }

  /* ---------------------------------------------------------------- fx */
  const fxCanvas = $("fx");
  const fxc = fxCanvas.getContext("2d");
  let parts = [], fxRaf = 0, dpr = Math.min(window.devicePixelRatio || 1, 2);

  function sizeFx() {
    dpr = Math.min(window.devicePixelRatio || 1, 2);
    fxCanvas.width = Math.floor(innerWidth * dpr);
    fxCanvas.height = Math.floor(innerHeight * dpr);
  }
  sizeFx();
  addEventListener("resize", sizeFx);

  function burst(x, y, opt = {}) {
    if (reduceMotion) return;
    const count = opt.count || 22;
    const colors = opt.colors || ["#3AE4FF", "#8DF3FF", "#F5C453", "#FFFFFF"];
    const power = opt.power || 1;
    for (let i = 0; i < count; i++) {
      const a = Math.random() * Math.PI * 2;
      const sp = (1.4 + Math.random() * 4.6) * power;
      parts.push({
        x: x * dpr, y: y * dpr,
        vx: Math.cos(a) * sp * dpr, vy: Math.sin(a) * sp * dpr - 1.4 * dpr,
        life: 0, max: 42 + Math.random() * 40,
        size: (1 + Math.random() * 2.4) * dpr,
        color: colors[(Math.random() * colors.length) | 0],
        shape: Math.random() < 0.3 ? "spark" : "dot",
        rot: Math.random() * Math.PI,
      });
    }
    if (!fxRaf) fxRaf = requestAnimationFrame(stepFx);
  }

  function stepFx() {
    fxc.clearRect(0, 0, fxCanvas.width, fxCanvas.height);
    const g = 0.075 * dpr;
    parts = parts.filter((p) => p.life < p.max);
    for (const p of parts) {
      p.life++;
      p.x += p.vx; p.y += p.vy;
      p.vy += g; p.vx *= 0.99; p.vy *= 0.99;
      const k = 1 - p.life / p.max;
      fxc.globalAlpha = Math.max(0, k);
      fxc.fillStyle = p.color;
      fxc.shadowBlur = 10 * dpr;
      fxc.shadowColor = p.color;
      if (p.shape === "spark") {
        fxc.save();
        fxc.translate(p.x, p.y);
        fxc.rotate(p.rot + p.life * 0.1);
        fxc.fillRect(-p.size * 2, -p.size * 0.32, p.size * 4, p.size * 0.64);
        fxc.restore();
      } else {
        fxc.beginPath();
        fxc.arc(p.x, p.y, p.size * (0.4 + k * 0.8), 0, Math.PI * 2);
        fxc.fill();
      }
    }
    fxc.globalAlpha = 1;
    fxc.shadowBlur = 0;
    if (parts.length) { fxRaf = requestAnimationFrame(stepFx); }
    else { fxRaf = 0; fxc.clearRect(0, 0, fxCanvas.width, fxCanvas.height); }
  }

  function floatGain(r, lines) {
    if (!r) return;
    const d = document.createElement("div");
    d.className = "float-gain";
    d.style.left = r.left + r.width / 2 + "px";
    d.style.top = r.top + r.height / 2 - 10 + "px";
    d.innerHTML = lines.map((l, i) =>
      `<span style="display:block;text-align:center;color:${i ? "#F5C453" : "#8DF3FF"};font-size:${i ? 11 : 14}px">${l}</span>`
    ).join("");
    document.body.appendChild(d);
    setTimeout(() => d.remove(), 1150);
  }

  let toastTimer = 0;
  function toast(msg) {
    const t = $("toast");
    t.textContent = msg;
    t.classList.add("on");
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => t.classList.remove("on"), 2200);
  }

  /* ---------------------------------------------------------------- hud / status */
  function applyRank() {
    const r = rankOf(state.level);
    document.body.dataset.rank = r;
    $("rankLetter").textContent = r;
  }

  function classOf() {
    const top = STATS.slice().sort((a, b) => (state.stats[b.k] || 0) - (state.stats[a.k] || 0))[0];
    return CLASS_BY_STAT[top.k];
  }

  function animateNum(el, to, dur = 450) {
    const from = Number(String(el.textContent).replace(/[^\d-]/g, "")) || 0;
    if (from === to || reduceMotion) { el.textContent = to; return; }
    const t0 = performance.now();
    (function step(t) {
      const k = Math.min(1, (t - t0) / dur);
      const e = 1 - Math.pow(1 - k, 3);
      el.textContent = Math.round(from + (to - from) * e);
      if (k < 1) requestAnimationFrame(step);
    })(t0);
  }

  function renderHud() {
    animateNum($("hudCoins"), state.coins);
    $("hudStreak").textContent = state.streak;
  }

  function renderStatus() {
    const need = expNeed(state.level);
    $("playerName").textContent = state.name;
    $("playerTitle").textContent = titleOf(state.level);
    $("playerClass").textContent = classOf();
    $("lvNum").textContent = state.level;
    $("expCur").textContent = state.exp;
    $("expNext").textContent = need;
    const ratio = clamp(state.exp / need, 0, 1);
    $("expFill").style.width = (ratio * 100).toFixed(1) + "%";
    $("expBar").classList.toggle("is-hot", ratio >= 0.8);
    $("streakText").textContent = `🔥 ${state.streak}일 연속 출석`;
    const nt = nextTitle(state.level);
    $("nextTitle").innerHTML = nt ? `다음 칭호 <b>Lv.${nt.lv} ${nt.name}</b>` : `최고 칭호 <b>${titleOf(state.level)}</b>`;
    $("recQuests").innerHTML = `${state.totalQuests}<span>회</span>`;
    $("recExp").textContent = state.totalExp.toLocaleString("ko-KR");
    $("recBest").innerHTML = `${state.bestStreak}<span>일</span>`;
    $("shopCoins").textContent = state.coins.toLocaleString("ko-KR");
    applyRank();
  }

  /* ---------------------------------------------------------------- radar */
  const radarSvg = $("radar");
  const R = 82, CX = 120, CY = 118;
  let radarBuilt = false;
  let radarCur = [0, 0, 0, 0, 0];

  function polar(i, r) {
    const a = -Math.PI / 2 + (i * Math.PI * 2) / 5;
    return [CX + Math.cos(a) * r, CY + Math.sin(a) * r];
  }
  const NS = "http://www.w3.org/2000/svg";
  function eln(name, attrs) {
    const e = document.createElementNS(NS, name);
    for (const k in attrs) e.setAttribute(k, attrs[k]);
    return e;
  }

  function buildRadar() {
    if (radarBuilt) return;
    radarBuilt = true;
    for (const f of [0.25, 0.5, 0.75, 1]) {
      const pts = STATS.map((_, i) => polar(i, R * f).map((n) => n.toFixed(1)).join(",")).join(" ");
      radarSvg.appendChild(eln("polygon", { points: pts, class: "rg" }));
    }
    STATS.forEach((s, i) => {
      const [x, y] = polar(i, R);
      radarSvg.appendChild(eln("line", { x1: CX, y1: CY, x2: x.toFixed(1), y2: y.toFixed(1), class: "ax" }));
      const [lx, ly] = polar(i, R + 24);
      const anchor = Math.abs(lx - CX) < 4 ? "middle" : lx > CX ? "start" : "end";
      const t = eln("text", { x: lx.toFixed(1), y: (ly + 3).toFixed(1), class: "lb", "text-anchor": anchor });
      t.textContent = s.k;
      radarSvg.appendChild(t);
    });
    radarSvg.appendChild(eln("polygon", { points: "", class: "poly" }));
    STATS.forEach(() => radarSvg.appendChild(eln("circle", { r: 2.4, class: "pt", cx: CX, cy: CY })));
  }

  function radarTargets() {
    const max = Math.max(30, ...STATS.map((s) => state.stats[s.k] || 0));
    return STATS.map((s) => clamp((state.stats[s.k] || 0) / max, 0.06, 1) * R);
  }

  function drawRadarFrame(vals) {
    const poly = radarSvg.querySelector(".poly");
    if (!poly) return;
    const pts = vals.map((r, i) => polar(i, r).map((n) => n.toFixed(1)).join(",")).join(" ");
    poly.setAttribute("points", pts);
    radarSvg.querySelectorAll(".pt").forEach((c, i) => {
      const [x, y] = polar(i, vals[i]);
      c.setAttribute("cx", x.toFixed(1));
      c.setAttribute("cy", y.toFixed(1));
    });
  }

  function updateRadar(animate = true) {
    buildRadar();
    const target = radarTargets();
    if (!animate || reduceMotion) { radarCur = target.slice(); drawRadarFrame(radarCur); return; }
    const from = radarCur.slice();
    const t0 = performance.now();
    (function step(t) {
      const k = Math.min(1, (t - t0) / 620);
      const e = 1 - Math.pow(1 - k, 3);
      radarCur = target.map((v, i) => from[i] + (v - from[i]) * e);
      drawRadarFrame(radarCur);
      if (k < 1) requestAnimationFrame(step);
    })(t0);
  }

  function renderStats(bumpKey) {
    const list = $("statList");
    if (!list.dataset.built) {
      list.dataset.built = "1";
      STATS.forEach((s) => {
        const li = document.createElement("li");
        li.className = "stat-row";
        li.dataset.k = s.k;
        li.style.setProperty("--c", s.c);
        li.innerHTML = `<span class="stat-k"><b>${s.k}</b><span>${s.n}</span></span>
          <span class="stat-bar"><i></i></span><span class="stat-v">0</span>`;
        list.appendChild(li);
      });
    }
    const max = Math.max(30, ...STATS.map((s) => state.stats[s.k] || 0)) * 1.05;
    list.querySelectorAll(".stat-row").forEach((row) => {
      const k = row.dataset.k;
      const v = state.stats[k] || 0;
      row.querySelector(".stat-v").textContent = v;
      row.querySelector(".stat-bar i").style.width = clamp((v / max) * 100, 3, 100).toFixed(1) + "%";
      if (bumpKey === k) {
        row.classList.remove("bump");
        void row.offsetWidth;
        row.classList.add("bump");
      }
    });
  }

  /* ---------------------------------------------------------------- quests */
  function questRow(q) {
    const li = document.createElement("li");
    li.className = "quest" + (q.done && q.kind === "daily" ? " is-done" : "");
    li.dataset.id = q.id;
    li.style.setProperty("--c", statOf(q.stat).c);

    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "q-check";
    btn.setAttribute("aria-label", q.kind === "daily" && q.done ? "완료한 퀘스트" : `${q.name} 완료 처리`);
    btn.innerHTML = `<span class="cbox"></span><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12.5l5 5L20 6.5"/></svg>`;
    btn.addEventListener("click", () => completeQuest(q.id, btn, li));
    li.appendChild(btn);

    const main = document.createElement("div");
    main.className = "q-main";
    const nm = document.createElement("div");
    nm.className = "q-name";
    nm.textContent = q.name;
    const tags = document.createElement("div");
    tags.className = "q-tags";
    tags.innerHTML =
      `<span class="tag stat" style="--c:${statOf(q.stat).c}">${q.stat} ${statOf(q.stat).n}</span>` +
      `<span class="tag exp">+${q.exp} EXP</span>` +
      `<span class="tag coin">+${q.coin} ◆</span>` +
      (q.kind === "free" && q.count ? `<span class="tag" style="color:#9FE9FF;border-color:rgba(58,228,255,.24);background:rgba(58,228,255,.06)">×${q.count}</span>` : "");
    main.appendChild(nm);
    main.appendChild(tags);
    li.appendChild(main);

    const del = document.createElement("button");
    del.type = "button";
    del.className = "q-del";
    del.setAttribute("aria-label", `${q.name} 삭제`);
    del.textContent = "✕";
    del.addEventListener("click", (e) => { e.stopPropagation(); removeQuest(q.id); });
    li.appendChild(del);
    return li;
  }

  function renderQuests() {
    const daily = state.quests.filter((q) => q.kind === "daily");
    const free = state.quests.filter((q) => q.kind === "free");
    const dl = $("dailyList"), fl = $("freeList");
    dl.innerHTML = ""; fl.innerHTML = "";

    if (daily.length) {
      daily.forEach((q) => dl.appendChild(questRow(q)));
    } else {
      const li = document.createElement("li");
      li.className = "q-empty";
      li.innerHTML = `<b>일일 퀘스트가 없습니다</b>기본 퀘스트를 다시 불러오거나 새로 등록해 보세요.<br /><button class="mini-btn" id="btnRestore">기본 퀘스트 복원</button>`;
      dl.appendChild(li);
      li.querySelector("#btnRestore").addEventListener("click", restoreDefaults);
    }
    if (free.length) {
      free.forEach((q) => fl.appendChild(questRow(q)));
    } else {
      const li = document.createElement("li");
      li.className = "q-empty";
      li.innerHTML = `<b>자유 퀘스트 없음</b>한 번만 하면 되는 일은 자유 퀘스트로 등록하세요.`;
      fl.appendChild(li);
    }

    const done = daily.filter((q) => q.done).length;
    $("dailyCount").innerHTML = `<b>${done}</b> / ${daily.length || 5}`;
    $("questCode").textContent = done === daily.length && daily.length ? "ALL CLEAR" : "DAILY";
  }

  function completeQuest(id, btn, li) {
    const q = state.quests.find((x) => x.id === id);
    if (!q) return;
    if (q.kind === "daily" && q.done) { toast("오늘은 이미 완료한 퀘스트예요"); return; }

    const btnRect = btn ? btn.getBoundingClientRect() : (li ? li.getBoundingClientRect() : null);
    const gain = statGain(q.exp);
    const beforeLv = state.level;
    state.exp += q.exp;
    state.totalExp += q.exp;
    state.coins += q.coin;
    state.totalQuests += 1;
    state.stats[q.stat] = clamp((state.stats[q.stat] || 0) + gain, 0, 9999);
    q.count = (q.count || 0) + 1;
    if (q.kind === "daily") { q.done = true; q.doneDate = dateKey(); }

    // 레벨업 처리
    let bonuses = 0, levels = 0;
    while (state.exp >= expNeed(state.level)) {
      state.exp -= expNeed(state.level);
      state.level += 1;
      levels += 1;
      const bonus = 20 + state.level * 5;
      state.coins += bonus;
      bonuses += bonus;
    }

    save();
    renderHud();
    renderStatus();
    renderStats(q.stat);
    updateRadar(true);
    renderQuests();
    renderShop();

    // 연출
    const row = document.querySelector(`.quest[data-id="${q.id}"]`);
    if (row) { row.classList.add("flash"); setTimeout(() => row.classList.remove("flash"), 700); }
    if (btnRect) {
      burst(btnRect.left + btnRect.width / 2, btnRect.top + btnRect.height / 2, { count: 16, power: 0.8, colors: ["#3AE4FF", "#8DF3FF", "#FFFFFF"] });
    }
    floatGain(btnRect, [`+${q.exp} EXP`, `+${q.coin} ◆ · ${q.stat} +${gain}`]);
    if (navigator.vibrate) { try { navigator.vibrate(12); } catch (e) {} }

    if (levels > 0) {
      setTimeout(() => showLevelUp(state.level, bonuses, beforeLv), 620);
    } else if (state.exp >= expNeed(state.level) * 0.8) {
      toast("EXP 80% 돌파! 레벨업이 코앞이에요");
    }
  }

  function removeQuest(id) {
    const q = state.quests.find((x) => x.id === id);
    if (!q) return;
    ask({
      title: "퀘스트 삭제",
      text: `<b>${escapeHtml(q.name)}</b> 퀘스트를 삭제할까요?`,
      ok: "삭제", danger: true,
    }).then((yes) => {
      if (!yes) return;
      state.quests = state.quests.filter((x) => x.id !== id);
      save(); renderQuests(); toast("퀘스트를 삭제했어요");
    });
  }

  function restoreDefaults() {
    const have = new Set(state.quests.map((q) => q.id));
    DEFAULT_QUESTS.forEach((q) => {
      if (!have.has(q.id)) state.quests.unshift({ ...q, done: false, doneDate: null, count: 0, custom: false });
    });
    save(); renderQuests(); toast("본 퀘스트를 불러왔어요");
  }

  /* ---------------------------------------------------------------- shop */
  function renderShop() {
    const grid = $("rewardGrid");
    grid.innerHTML = "";
    state.rewards.forEach((r) => {
      const li = document.createElement("li");
      li.className = "shop-item";
      li.dataset.id = r.id;
      const icon = document.createElement("div");
      icon.className = "si-icon";
      icon.textContent = r.icon || "◆";
      const name = document.createElement("div");
      name.className = "si-name";
      name.textContent = r.name;
      const buy = document.createElement("button");
      buy.type = "button";
      buy.className = "si-buy";
      buy.innerHTML = `<span>◆ ${r.cost}</span>`;
      buy.disabled = state.coins < r.cost;
      buy.addEventListener("click", () => buyReward(r.id));
      const del = document.createElement("button");
      del.type = "button";
      del.className = "q-del";
      del.setAttribute("aria-label", `${r.name} 보상 삭제`);
      del.textContent = "✕";
      del.addEventListener("click", () => removeReward(r.id));
      li.append(icon, name, buy, del);
      grid.appendChild(li);
    });
    if (!state.rewards.length) {
      const li = document.createElement("li");
      li.className = "q-empty";
      li.style.gridColumn = "1/-1";
      li.innerHTML = `<b>등록된 보상이 없습니다</b>나만의 보상을 추가해 보세요.`;
      grid.appendChild(li);
    }
    $("shopCoins").textContent = state.coins.toLocaleString("ko-KR");
    renderInventory();
  }

  function renderInventory() {
    const list = $("invList");
    list.innerHTML = "";
    if (!state.inventory.length) {
      const li = document.createElement("li");
      li.className = "inv-empty";
      li.textContent = "아직 교환한 보상이 없어요. 퀘스트를 깨서 코인을 모아 보세요.";
      list.appendChild(li);
      return;
    }
    state.inventory.slice().reverse().forEach((it) => {
      const li = document.createElement("li");
      li.className = "inv-item" + (it.used ? " is-used" : "");
      const ic = document.createElement("span");
      ic.className = "ii-icon";
      ic.textContent = it.icon || "◆";
      const main = document.createElement("div");
      main.className = "ii-main";
      const nm = document.createElement("div");
      nm.className = "ii-name";
      nm.textContent = it.name;
      const dt = document.createElement("div");
      dt.className = "ii-date";
      dt.textContent = it.at ? new Date(it.at).toLocaleDateString("ko-KR") : "";
      main.append(nm, dt);
      const b = document.createElement("button");
      b.type = "button";
      b.className = "ii-btn";
      b.textContent = it.used ? "사용 완료" : "사용하기";
      b.disabled = !!it.used;
      b.addEventListener("click", () => useItem(it.id));
      li.append(ic, main, b);
      list.appendChild(li);
    });
  }

  function buyReward(id) {
    const r = state.rewards.find((x) => x.id === id);
    if (!r) return;
    if (state.coins < r.cost) { toast("코인이 부족해요. 퀘스트를 더 깨 볼까요?"); return; }
    ask({
      title: "보상 교환",
      text: `<b>${escapeHtml(r.name)}</b><br><br>◆ <b>${r.cost} 코인</b>을 사용해 교환할까요?`,
      ok: "교환하기", gold: true,
    }).then((yes) => {
      if (!yes) return;
      if (state.coins < r.cost) { toast("코인이 부족해요"); return; }
      state.coins -= r.cost;
      state.inventory.push({
        id: "i" + Date.now().toString(36), name: r.name, icon: r.icon || "◆",
        cost: r.cost, at: Date.now(), used: false,
      });
      save(); renderHud(); renderStatus(); renderShop();
      const card = document.querySelector(`.shop-item[data-id="${r.id}"]`);
      if (card) { card.classList.add("bought"); setTimeout(() => card.classList.remove("bought"), 800); }
      burst(innerWidth / 2, innerHeight * 0.62, { count: 30, power: 1.1, colors: ["#F5C453", "#FFE9A8", "#FFFFFF", "#3AE4FF"] });
      if (navigator.vibrate) { try { navigator.vibrate([10, 30, 10]); } catch (e) {} }
      toast("교환 완료! 아래 보관함에서 사용하세요");
    });
  }

  function useItem(id) {
    const it = state.inventory.find((x) => x.id === id);
    if (!it || it.used) return;
    state.inventory.find((x) => x.id === id).used = true;
    save(); renderInventory();
    burst(innerWidth / 2, innerHeight * 0.55, { count: 18, power: 0.9, colors: ["#3AE4FF", "#F5C453", "#FFFFFF"] });
    toast(`'${it.name}' 사용 완료. 제대로 즐겨요!`);
  }

  function removeReward(id) {
    const r = state.rewards.find((x) => x.id === id);
    if (!r) return;
    ask({ title: "보상 삭제", text: `<b>${escapeHtml(r.name)}</b> 보상을 목록에서 지울까요?`, ok: "삭제", danger: true })
      .then((yes) => {
        if (!yes) return;
        state.rewards = state.rewards.filter((x) => x.id !== id);
        save(); renderShop();
      });
  }

  /* ---------------------------------------------------------------- level up */
  function showLevelUp(level, bonus, fromLevel) {
    const box = $("levelup");
    $("luLv").textContent = level;
    $("luTitleName").textContent = titleOf(level);
    $("luCoin").textContent = "+" + bonus;
    $("luSub").innerHTML = `LV.${fromLevel} → LV.${level}<br />${nextTitle(level) ? `다음 칭호 · Lv.${nextTitle(level).lv} ${nextTitle(level).name}` : "최고 칭호에 도달했습니다."}`;
    box.hidden = false;
    document.body.style.overflow = "hidden";
    if (!reduceMotion) {
      burst(innerWidth / 2, innerHeight * 0.46, { count: 70, power: 2.2, colors: ["#3AE4FF", "#F5C453", "#FFFFFF", "#8DF3FF", "#FFE9A8"] });
      setTimeout(() => burst(innerWidth / 2, innerHeight * 0.46, { count: 45, power: 1.6, colors: ["#F5C453", "#FFFFFF"] }), 220);
      setTimeout(() => burst(innerWidth / 2, innerHeight * 0.46, { count: 30, power: 1.2, colors: ["#3AE4FF", "#FFFFFF"] }), 430);
    }
    $("luOk").focus({ preventScroll: true });
  }

  function closeLevelUp() {
    $("levelup").hidden = true;
    document.body.style.overflow = "";
    renderStatus();
    updateRadar(true);
  }
  $("luOk").addEventListener("click", closeLevelUp);

  /* ---------------------------------------------------------------- sheets */
  const backdrop = $("backdrop");
  let openEl = null;

  function closeSheets() {
    document.querySelectorAll(".sheet.on").forEach((s) => s.classList.remove("on"));
    backdrop.classList.remove("on");
    document.body.style.overflow = "";
    if (openEl) { openEl.setAttribute("aria-hidden", "true"); openEl = null; }
  }

  function openSheet(el) {
    closeSheets();
    openEl = el;
    el.setAttribute("aria-hidden", "false");
    el.classList.add("on");
    backdrop.classList.add("on");
    document.body.style.overflow = "hidden";
    const f = el.querySelector("input");
    if (f) setTimeout(() => f.focus({ preventScroll: true }), 320);
  }

  backdrop.addEventListener("click", closeSheets);
  document.querySelectorAll("[data-close]").forEach((b) => b.addEventListener("click", closeSheets));
  addEventListener("keydown", (e) => {
    if (e.key === "Escape") { closeSheets(); if (!$("levelup").hidden) closeLevelUp(); }
  });

  /* confirm 시트 → Promise */
  let confirmYes = null;
  function ask({ title, text, ok, gold, danger }) {
    $("cfTitle").textContent = title;
    $("cfText").innerHTML = text;
    const btn = $("cfOk");
    btn.textContent = ok || "확인";
    btn.classList.toggle("gold", !!gold);
    btn.style.background = danger ? "linear-gradient(100deg,#B32138,#FF5D73)" : "";
    btn.style.color = danger ? "#fff" : "";
    openSheet($("sheetConfirm"));
    return new Promise((resolve) => {
      confirmYes = (v) => { confirmYes = null; closeSheets(); resolve(v); };
    });
  }
  $("cfOk").addEventListener("click", () => confirmYes && confirmYes(true));
  backdrop.addEventListener("click", () => confirmYes && confirmYes(false));
  document.querySelectorAll("#sheetConfirm [data-close]").forEach((b) => b.addEventListener("click", () => confirmYes && confirmYes(false)));

  /* ---------------------------------------------------------------- forms */
  $("btnName").addEventListener("click", () => {
    $("nameInput").value = state.name;
    openSheet($("sheetName"));
  });
  $("nameForm").addEventListener("submit", (e) => {
    e.preventDefault();
    const v = $("nameInput").value.trim().slice(0, 12);
    state.name = v || "헌터";
    save(); renderStatus(); closeSheets(); toast(`플레이어 이름을 '${state.name}'(으)로 저장했어요`);
  });

  // 퀘스트 종류 / 스탯 선택 세그먼트
  let qKind = "daily", qStat = "STR";
  $("qKindSeg").addEventListener("click", (e) => {
    const b = e.target.closest("button[data-v]");
    if (!b) return;
    qKind = b.dataset.v;
    [...$("qKindSeg").children].forEach((x) => x.classList.toggle("on", x === b));
  });
  $("qStatPick").addEventListener("click", (e) => {
    const b = e.target.closest("button[data-v]");
    if (!b) return;
    qStat = b.dataset.v;
    [...$("qStatPick").children].forEach((x) => x.classList.toggle("on", x === b));
  });
  // EXP ↔ 코인 자동 제안
  $("qExp").addEventListener("input", () => {
    const v = Number($("qExp").value) || 0;
    if (v > 0) $("qCoin").value = Math.max(0, Math.round(v / 5));
  });

  $("btnAddQuest").addEventListener("click", () => {
    $("questForm").reset();
    qKind = "daily"; qStat = "STR";
    $("qExp").value = 25; $("qCoin").value = 5;
    [...$("qKindSeg").children].forEach((x, i) => x.classList.toggle("on", i === 0));
    [...$("qStatPick").children].forEach((x, i) => x.classList.toggle("on", i === 0));
    openSheet($("sheetQuest"));
  });

  $("questForm").addEventListener("submit", (e) => {
    e.preventDefault();
    const name = $("qName").value.trim().slice(0, 40);
    if (!name) return;
    state.quests.push({
      id: "q" + Date.now().toString(36),
      name, kind: qKind, stat: qStat,
      exp: clamp(Number($("qExp").value) || 25, 5, 500),
      coin: clamp(Number($("qCoin").value) || 0, 0, 999),
      done: false, doneDate: null, count: 0, custom: true,
    });
    save(); renderQuests(); closeSheets();
    burst(innerWidth / 2, innerHeight * 0.5, { count: 14, power: 0.8, colors: ["#3AE4FF", "#FFFFFF"] });
    toast("새 퀘스트를 등록했어요");
  });

  $("btnAddReward").addEventListener("click", () => {
    $("rewardForm").reset();
    $("rCost").value = 30;
    openSheet($("sheetReward"));
  });
  $("rewardForm").addEventListener("submit", (e) => {
    e.preventDefault();
    const name = $("rName").value.trim().slice(0, 30);
    if (!name) return;
    state.rewards.push({
      id: "r" + Date.now().toString(36), name,
      cost: clamp(Number($("rCost").value) || 30, 1, 9999), icon: "◆",
    });
    save(); renderShop(); closeSheets(); toast("새 보상을 등록했어요");
  });

  $("btnEdit").addEventListener("click", () => {
    const on = !document.body.classList.contains("editing");
    document.body.classList.toggle("editing", on);
    $("btnEdit").classList.toggle("on", on);
    $("btnEdit").textContent = on ? "완료" : "편집";
    $("btnEdit").setAttribute("aria-pressed", String(on));
    if (on) toast("삭제할 퀘스트·보상의 ✕ 를 눌러 주세요");
  });

  $("btnReset").addEventListener("click", () => {
    ask({
      title: "기록 초기화",
      text: "레벨·EXP·코인·퀘스트·보상 기록이 <b>모두 사라집니다</b>.<br />정말 처음부터 시작할까요?",
      ok: "전부 초기화", danger: true,
    }).then((yes) => {
      if (!yes) return;
      try { localStorage.removeItem(KEY); } catch (e) {}
      state = freshState();
      save();
      renderAll();
      toast("새로운 상태창으로 시작합니다");
    });
  });

  /* ---------------------------------------------------------------- day sync */
  function syncDay() {
    const today = dateKey();
    let reset = false;
    if (state.lastVisit !== today) {
      const y = dateKey(new Date(Date.now() - 86400000));
      state.streak = state.lastVisit === y ? state.streak + 1 : 1;
      state.lastVisit = today;
      state.bestStreak = Math.max(state.bestStreak, state.streak);
    }
    if (state.lastDaily !== today) {
      state.quests.forEach((q) => { if (q.kind === "daily") { q.done = false; q.doneDate = null; } });
      state.lastDaily = today;
      reset = true;
    }
    save();
    if (reset) { renderQuests(); renderStatus(); toast("일일 퀘스트가 갱신되었습니다"); }
  }

  function tickClock() {
    const now = new Date();
    const next = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1, 0, 0, 0);
    const sec = Math.max(0, Math.floor((next - now) / 1000));
    $("resetTimer").textContent = `${pad(Math.floor(sec / 3600))}:${pad(Math.floor((sec % 3600) / 60))}:${pad(sec % 60)}`;
    if (dateKey(now) !== state.lastDaily || dateKey(now) !== state.lastVisit) syncDay();
  }

  /* ---------------------------------------------------------------- share card */
  const CARD_W = 1080, CARD_H = 1440;

  async function ensureFonts() {
    try {
      await Promise.all([
        document.fonts.load('800 56px Pretendard'),
        document.fonts.load('700 32px Pretendard'),
        document.fonts.load('400 24px Pretendard'),
      ]);
      await document.fonts.ready;
    } catch (e) {}
  }

  function loadImg(src) {
    return new Promise((res, rej) => {
      const im = new Image();
      im.onload = () => res(im);
      im.onerror = rej;
      im.src = src;
    });
  }

  function spaced(g, text, x, y, spacing) {
    let cx = x;
    for (const ch of text) {
      g.fillText(ch, cx, y);
      cx += g.measureText(ch).width + spacing;
    }
    return cx - spacing;
  }

  function roundRect(g, x, y, w, h, r) {
    g.beginPath();
    g.moveTo(x + r, y);
    g.arcTo(x + w, y, x + w, y + h, r);
    g.arcTo(x + w, y + h, x, y + h, r);
    g.arcTo(x, y + h, x, y, r);
    g.arcTo(x, y, x + w, y, r);
    g.closePath();
  }

  function radial(g, x, y, r, color, alpha) {
    const rg = g.createRadialGradient(x, y, 0, x, y, r);
    rg.addColorStop(0, color);
    rg.addColorStop(1, "rgba(0,0,0,0)");
    g.save();
    g.globalAlpha = alpha;
    g.fillStyle = rg;
    g.fillRect(x - r, y - r, r * 2, r * 2);
    g.restore();
  }

  function hexPath(g, cx, cy, r) {
    g.beginPath();
    for (let i = 0; i < 6; i++) {
      const a = -Math.PI / 2 + (i * Math.PI) / 3;
      const x = cx + Math.cos(a) * r, y = cy + Math.sin(a) * r;
      i ? g.lineTo(x, y) : g.moveTo(x, y);
    }
    g.closePath();
  }

  const TOP_LINE = {
    STR: "몸이 먼저 움직인 하루. 그게 제일 어려운 일이다.",
    INT: "머리에 한 뼘 더 쌓였다. 오늘의 나는 어제보다 낫다.",
    WLT: "현실의 숫자를 움직였다. 작아도 내가 만든 돈이다.",
    CHA: "사람들 앞에서 한 발 더 나왔다. 그게 매력이다.",
    WIL: "미룬 일을 끝냈다. 의지는 이런 순간에 자란다.",
  };

  async function buildCard() {
    await ensureFonts();
    const c = document.createElement("canvas");
    c.width = CARD_W; c.height = CARD_H;
    const g = c.getContext("2d");
    const rank = rankOf(state.level);
    const rankColor = RANK_COLORS[rank];
    const topStat = STATS.slice().sort((a, b) => (state.stats[b.k] || 0) - (state.stats[a.k] || 0))[0];

    /* 배경 */
    const bg = g.createLinearGradient(0, 0, CARD_W, CARD_H);
    bg.addColorStop(0, "#0A1424");
    bg.addColorStop(0.42, "#060B14");
    bg.addColorStop(1, "#03050A");
    g.fillStyle = bg;
    g.fillRect(0, 0, CARD_W, CARD_H);
    radial(g, 180, 120, 520, "rgba(24,140,190,.55)", 0.55);
    radial(g, 980, 1050, 520, "rgba(190,140,40,.35)", 0.5);
    radial(g, 540, 760, 620, "rgba(20,60,120,.4)", 0.4);

    g.strokeStyle = "rgba(90,190,255,.07)";
    g.lineWidth = 1;
    for (let x = 0; x < CARD_W; x += 48) { g.beginPath(); g.moveTo(x, 0); g.lineTo(x, CARD_H); g.stroke(); }
    for (let y = 0; y < CARD_H; y += 48) { g.beginPath(); g.moveTo(0, y); g.lineTo(CARD_W, y); g.stroke(); }

    /* 프레임 */
    const F = 34;
    const frame = g.createLinearGradient(F, F, CARD_W - F, CARD_H - F);
    frame.addColorStop(0, "rgba(58,228,255,.55)");
    frame.addColorStop(0.5, "rgba(120,200,255,.14)");
    frame.addColorStop(1, "rgba(245,196,83,.45)");
    g.strokeStyle = frame;
    g.lineWidth = 2;
    roundRect(g, F, F, CARD_W - F * 2, CARD_H - F * 2, 26);
    g.stroke();

    // 모서리 브래킷
    g.strokeStyle = "rgba(58,228,255,.85)";
    g.lineWidth = 3;
    const B = 54, L = 26;
    [[F, F, 1, 1], [CARD_W - F, F, -1, 1], [F, CARD_H - F, 1, -1], [CARD_W - F, CARD_H - F, -1, -1]].forEach(([x, y, sx, sy]) => {
      g.beginPath();
      g.moveTo(x + L * sx, y);
      g.lineTo(x, y);
      g.lineTo(x, y + L * sy);
      g.stroke();
    });

    /* 헤더 */
    g.textBaseline = "alphabetic";
    g.font = '500 19px "Pretendard", sans-serif';
    g.fillStyle = "rgba(58,228,255,.9)";
    spaced(g, "SYSTEM // STATUS WINDOW", 72, 96, 4);
    g.textAlign = "right";
    g.fillStyle = "rgba(140,165,195,.75)";
    g.font = '400 18px "Pretendard", sans-serif';
    g.fillText(new Date().toLocaleDateString("ko-KR", { year: "numeric", month: "2-digit", day: "2-digit" }), CARD_W - 72, 96);
    g.textAlign = "left";

    g.strokeStyle = "rgba(120,200,255,.18)";
    g.lineWidth = 1;
    g.beginPath(); g.moveTo(72, 118); g.lineTo(CARD_W - 72, 118); g.stroke();

    /* 브랜드 */
    g.font = '800 44px "Pretendard", sans-serif';
    g.fillStyle = "#F2F8FF";
    const bw = spaced(g, "REALITY LEVEL UP", 72, 186, 3);
    g.fillStyle = "#F5C453";
    g.fillRect(72, 204, Math.min(150, bw), 3);

    /* 초상화 */
    let img = null;
    try { img = await loadImg("img/hero-hunter.jpg"); } catch (e) { img = null; }
    const PX = 72, PY = 236, PW = 400, PH = 500;
    g.save();
    roundRect(g, PX, PY, PW, PH, 20);
    g.clip();
    if (img) {
      const ir = img.width / img.height, tr = PW / PH;
      let sw, sh, sx, sy;
      if (ir > tr) { sh = img.height; sw = sh * tr; sx = (img.width - sw) / 2; sy = 0; }
      else { sw = img.width; sh = sw / tr; sx = 0; sy = 0; }
      g.drawImage(img, sx, sy, sw, sh, PX, PY, PW, PH);
    } else {
      g.fillStyle = "#0B1524"; g.fillRect(PX, PY, PW, PH);
    }
    const fade = g.createLinearGradient(0, PY + PH * 0.55, 0, PY + PH);
    fade.addColorStop(0, "rgba(5,9,16,0)");
    fade.addColorStop(1, "rgba(5,9,16,.92)");
    g.fillStyle = fade;
    g.fillRect(PX, PY, PW, PH);
    g.restore();
    g.strokeStyle = "rgba(58,228,255,.4)";
    g.lineWidth = 2;
    roundRect(g, PX, PY, PW, PH, 20);
    g.stroke();

    // 초상화 하단 캐션 (이름은 오른쪽 큰 이름으로)
    g.save();
    g.font = '700 34px ui-monospace, Menlo, monospace';
    g.fillStyle = "#EAF9FF";
    g.fillText(`LV.${state.level}`, PX + 24, PY + PH - 42);
    g.font = '700 17px "Pretendard", sans-serif';
    g.fillStyle = "rgba(245,196,83,.95)";
    g.fillText(classOf(), PX + 24, PY + PH - 16);
    g.restore();

    /* 등급 배지 */
    const RX = PX + PW - 62, RY = PY + PH - 56, RR = 54;
    g.save();
    hexPath(g, RX, RY, RR);
    g.fillStyle = "rgba(4,8,14,.92)";
    g.fill();
    g.shadowColor = rankColor;
    g.shadowBlur = 26;
    g.strokeStyle = rankColor;
    g.lineWidth = 2.5;
    g.stroke();
    g.shadowBlur = 0;
    g.textAlign = "center";
    g.fillStyle = rank === "A" || rank === "S" ? "#FFF3CE" : "#EAF9FF";
    g.font = '700 46px ui-monospace, Menlo, monospace';
    g.fillText(rank, RX, RY + 12);
    g.font = '500 10px ui-monospace, Menlo, monospace';
    g.fillStyle = "rgba(160,190,220,.9)";
    g.fillText("R A N K", RX, RY + 34);
    g.restore();
    g.textAlign = "left";

    /* 우측 정보 */
    const IX = 520;
    g.font = '800 58px "Pretendard", sans-serif';
    g.fillStyle = "#FFFFFF";
    // 이름이 길면 축소
    let nameSize = 58;
    while (g.measureText(state.name).width > 430 && nameSize > 34) {
      nameSize -= 2;
      g.font = `800 ${nameSize}px "Pretendard", sans-serif`;
    }
    g.fillText(state.name, IX, 300);
    g.font = '700 24px "Pretendard", sans-serif';
    g.fillStyle = "#F5C453";
    g.fillText(titleOf(state.level), IX, 340);
    const titleW = g.measureText(titleOf(state.level)).width;
    g.font = '400 20px "Pretendard", sans-serif';
    g.fillStyle = "rgba(150,175,205,.9)";
    g.fillText("· " + classOf(), IX + titleW + 34, 340);

    g.font = '500 22px ui-monospace, Menlo, monospace';
    g.fillStyle = "rgba(140,165,195,.8)";
    spaced(g, "LEVEL", IX, 412, 5);
    g.font = '700 104px ui-monospace, Menlo, monospace';
    g.fillStyle = "#FFFFFF";
    g.shadowColor = "rgba(58,228,255,.7)";
    g.shadowBlur = 26;
    g.fillText(String(state.level), IX, 500);
    g.shadowBlur = 0;

    // 연속 출석 / 완료 퀘스트
    const chips = [
      { icon: "🔥", label: `연속 ${state.streak}일` },
      { icon: "✓", label: `완료 ${state.totalQuests}회` },
      { icon: "◆", label: `${state.coins} 코인` },
    ];
    let chipX = IX;
    g.font = '700 19px "Pretendard", sans-serif';
    chips.forEach((ch) => {
      const w = g.measureText(`${ch.icon} ${ch.label}`).width + 30;
      roundRect(g, chipX, 534, w, 38, 19);
      g.fillStyle = "rgba(58,228,255,.07)";
      g.fill();
      g.strokeStyle = "rgba(120,200,255,.28)";
      g.lineWidth = 1;
      g.stroke();
      g.fillStyle = "#BFE9FF";
      g.fillText(`${ch.icon} ${ch.label}`, chipX + 15, 560);
      chipX += w + 9;
    });

    // 오늘의 한 줄
    g.font = '400 18px "Pretendard", sans-serif';
    g.fillStyle = "rgba(150,175,205,.85)";
    g.fillText(TOP_LINE[topStat.k], IX, 626, CARD_W - 72 - IX);
    g.fillStyle = "rgba(58,228,255,.5)";
    g.font = '500 13px ui-monospace, Menlo, monospace';
    spaced(g, "STATUS  " + (state.exp >= expNeed(state.level) * 0.8 ? "CRITICAL — LEVEL UP SOON" : "STABLE"), IX, 652, 3);

    /* EXP */
    const need = expNeed(state.level);
    const ratio = clamp(state.exp / need, 0, 1);
    g.font = '500 18px ui-monospace, Menlo, monospace';
    g.fillStyle = "rgba(140,165,195,.85)";
    spaced(g, "EXP", 72, 792, 4);
    g.textAlign = "right";
    g.fillStyle = "#AFEFFF";
    g.font = '700 20px ui-monospace, Menlo, monospace';
    g.fillText(`${state.exp} / ${need}`, CARD_W - 72, 792);
    g.textAlign = "left";

    roundRect(g, 72, 806, CARD_W - 144, 20, 10);
    g.fillStyle = "rgba(255,255,255,.06)";
    g.fill();
    if (ratio > 0.005) {
      const eg = g.createLinearGradient(72, 0, 72 + (CARD_W - 144) * ratio, 0);
      eg.addColorStop(0, "#0E7C9E");
      eg.addColorStop(0.55, "#3AE4FF");
      eg.addColorStop(1, "#F5C453");
      g.save();
      g.shadowColor = "rgba(58,228,255,.85)";
      g.shadowBlur = 20;
      roundRect(g, 72, 806, Math.max(8, (CARD_W - 144) * ratio), 20, 10);
      g.fillStyle = eg;
      g.fill();
      g.restore();
    }
    g.strokeStyle = "rgba(120,200,255,.28)";
    g.lineWidth = 1;
    roundRect(g, 72, 806, CARD_W - 144, 20, 10);
    g.stroke();

    /* 레이더 */
    const cx = 288, cy = 1072, rad = 140;
    const maxStat = Math.max(30, ...STATS.map((s) => state.stats[s.k] || 0));
    const pt = (i, rr) => {
      const a = -Math.PI / 2 + (i * Math.PI * 2) / 5;
      return [cx + Math.cos(a) * rr, cy + Math.sin(a) * rr];
    };
    for (let ring = 1; ring <= 4; ring++) {
      g.beginPath();
      STATS.forEach((_, i) => {
        const [x, y] = pt(i, (rad * ring) / 4);
        i ? g.lineTo(x, y) : g.moveTo(x, y);
      });
      g.closePath();
      g.strokeStyle = ring === 4 ? "rgba(120,200,255,.24)" : "rgba(120,200,255,.12)";
      g.lineWidth = 1;
      g.stroke();
    }
    STATS.forEach((_, i) => {
      const [x, y] = pt(i, rad);
      g.beginPath(); g.moveTo(cx, cy); g.lineTo(x, y);
      g.strokeStyle = "rgba(120,200,255,.12)"; g.stroke();
    });
    // 데이터 폴리곤
    g.beginPath();
    STATS.forEach((s, i) => {
      const [x, y] = pt(i, clamp((state.stats[s.k] || 0) / maxStat, 0.08, 1) * rad);
      i ? g.lineTo(x, y) : g.moveTo(x, y);
    });
    g.closePath();
    const rg2 = g.createRadialGradient(cx, cy, 0, cx, cy, rad);
    rg2.addColorStop(0, "rgba(58,228,255,.5)");
    rg2.addColorStop(1, "rgba(58,228,255,.1)");
    g.fillStyle = rg2;
    g.fill();
    g.strokeStyle = "#3AE4FF";
    g.lineWidth = 2.4;
    g.shadowColor = "rgba(58,228,255,.9)";
    g.shadowBlur = 16;
    g.stroke();
    g.shadowBlur = 0;
    STATS.forEach((s, i) => {
      const [x, y] = pt(i, clamp((state.stats[s.k] || 0) / maxStat, 0.08, 1) * rad);
      g.beginPath(); g.arc(x, y, 4, 0, Math.PI * 2);
      g.fillStyle = "#FFFFFF"; g.fill();
      g.strokeStyle = "#3AE4FF"; g.lineWidth = 2; g.stroke();

      // 라벨
      const [lx, ly] = pt(i, rad + 34);
      g.textAlign = Math.abs(lx - cx) < 6 ? "center" : lx > cx ? "left" : "right";
      g.font = '700 17px ui-monospace, Menlo, monospace';
      g.fillStyle = s.c;
      g.fillText(s.k, lx, ly + 5);
      g.textAlign = "left";
    });

    /* 스탯 리스트 */
    const SX = 590, SW = CARD_W - 72 - SX;
    STATS.forEach((s, i) => {
      const y = 928 + i * 60;
      g.font = '700 22px "Pretendard", sans-serif';
      g.fillStyle = s.c;
      g.fillText(s.k, SX, y);
      const kw = g.measureText(s.k).width;
      g.font = '400 15px "Pretendard", sans-serif';
      g.fillStyle = "rgba(150,175,205,.8)";
      g.fillText(s.n, SX + kw + 9, y);

      g.textAlign = "right";
      g.font = '700 26px ui-monospace, Menlo, monospace';
      g.fillStyle = "#EAF4FF";
      g.fillText(String(state.stats[s.k] || 0), SX + SW, y);
      g.textAlign = "left";

      const bw2 = SW - 96, bx = SX + 48;
      roundRect(g, bx, y + 12, bw2, 8, 4);
      g.fillStyle = "rgba(255,255,255,.07)";
      g.fill();
      const w = Math.max(4, bw2 * clamp((state.stats[s.k] || 0) / maxStat, 0.03, 1));
      roundRect(g, bx, y + 12, w, 8, 4);
      g.fillStyle = s.c;
      g.save();
      g.shadowColor = s.c; g.shadowBlur = 10;
      g.fill();
      g.restore();
    });

    /* 푸터 */
    g.strokeStyle = "rgba(120,200,255,.14)";
    g.lineWidth = 1;
    g.beginPath(); g.moveTo(72, 1330); g.lineTo(CARD_W - 72, 1330); g.stroke();

    g.font = '800 22px "Pretendard", sans-serif';
    g.fillStyle = "rgba(230,242,255,.9)";
    spaced(g, "REALITY LEVEL UP", 72, 1372, 2);
    g.font = '400 15px "Pretendard", sans-serif';
    g.fillStyle = "rgba(140,165,195,.7)";
    g.fillText("현실 레벨업 : STATUS", 72, 1396);

    g.textAlign = "right";
    g.font = '500 15px "Pretendard", sans-serif';
    g.fillStyle = "rgba(245,196,83,.8)";
    g.fillText("SIAN STUDIO", CARD_W - 72, 1372);
    g.fillStyle = "rgba(140,165,195,.65)";
    g.font = '400 14px "Pretendard", sans-serif';
    g.fillText("wjdtldks2007-art.github.io/level-up", CARD_W - 72, 1396);
    g.textAlign = "left";

    return c;
  }

  async function openCard() {
    try {
      const canvas = await buildCard();
      const url = canvas.toDataURL("image/png");
      $("cardPreview").src = url;
      const a = $("cardDownload");
      a.href = url;
      a.download = `REALITY-LEVEL-UP_${state.name}_Lv${state.level}.png`;
      openSheet($("cardSheet"));
      const shareBtn = $("cardShare");
      if (shareBtn) shareBtn.hidden = !navigator.share;
    } catch (e) {
      toast("카드 생성에 실패했어요. 잠시 후 다시 시도해 주세요");
    }
  }

  const cardShare = $("cardShare");
  if (cardShare) {
    cardShare.addEventListener("click", async () => {
      try {
        const canvas = await buildCard();
        const blob = await new Promise((res) => canvas.toBlob(res, "image/png"));
        const file = new File([blob], `REALITY-LEVEL-UP_${state.name}_Lv${state.level}.png`, { type: "image/png" });
        if (navigator.canShare({ files: [file] })) {
          await navigator.share({ files: [file], title: "현실 레벨업 : STATUS", text: `${state.name} · Lv.${state.level} ${titleOf(state.level)}` });
        } else {
          toast("이 브라우저는 공유를 지원하지 않아요. PNG로 저장해 주세요");
        }
      } catch (e) {}
    });
  }

  $("btnShare").addEventListener("click", openCard);

  /* ---------------------------------------------------------------- tabs */
  document.querySelectorAll(".tab").forEach((t) => {
    t.addEventListener("click", () => {
      const target = t.dataset.target;
      if (target === "card") {
        document.querySelector(".card-section").scrollIntoView({ behavior: reduceMotion ? "auto" : "smooth", block: "center" });
        return;
      }
      $(target).scrollIntoView({ behavior: reduceMotion ? "auto" : "smooth", block: "start" });
    });
  });

  const spy = new IntersectionObserver((entries) => {
    entries.forEach((en) => {
      if (!en.isIntersecting) return;
      const id = en.target.id || en.target.dataset.section;
      document.querySelectorAll(".tab").forEach((t) => t.classList.toggle("on", t.dataset.target === id));
    });
  }, { rootMargin: "-45% 0px -45% 0px", threshold: 0 });
  ["status", "quests", "shop"].forEach((id) => spy.observe($(id)));
  const cardSec = document.querySelector(".card-section");
  cardSec.id = "card";
  spy.observe(cardSec);

  /* ---------------------------------------------------------------- boot */
  const bootEl = $("boot"), bootLog = $("bootLog");
  const seen = (() => { try { return sessionStorage.getItem("rlu_boot") === "1"; } catch (e) { return false; } })();

  function finishBoot() {
    bootEl.classList.add("is-out");
    document.body.classList.add("booted");
    try { sessionStorage.setItem("rlu_boot", "1"); } catch (e) {}
    setTimeout(() => { bootEl.style.display = "none"; }, 650);
  }

  function runBoot() {
    if (reduceMotion) { finishBoot(); return; }
    const lines = [
      ["SYSTEM BOOT", "OK"],
      ["PLAYER DATA SYNC", "DONE"],
      ["STATUS WINDOW", "ONLINE"],
    ];
    let i = 0;
    const gap = seen ? 120 : 300;
    const write = () => {
      if (i >= lines.length) { setTimeout(finishBoot, seen ? 180 : 320); return; }
      const [a, b] = lines[i];
      const row = document.createElement("div");
      row.innerHTML = `${a} <span style="opacity:.45">${".".repeat(10)}</span> <b class="${b === "ONLINE" ? "ok" : ""}">${b}</b>`;
      bootLog.appendChild(row);
      i++;
      setTimeout(write, gap);
    };
    write();
    setTimeout(finishBoot, seen ? 900 : 2200);
  }
  bootEl.addEventListener("click", finishBoot);
  setTimeout(() => { if (!document.body.classList.contains("booted")) finishBoot(); }, 4000);

  /* ---------------------------------------------------------------- init */
  function renderAll() {
    renderHud();
    renderStatus();
    renderStats();
    updateRadar(false);
    renderQuests();
    renderShop();
    $("btnEdit").classList.remove("on");
    $("btnEdit").textContent = "편집";
    document.body.classList.remove("editing");
  }

  syncDay();
  renderAll();
  tickClock();
  setInterval(tickClock, 1000);
  document.addEventListener("visibilitychange", () => {
    if (!document.hidden) { syncDay(); tickClock(); renderStatus(); }
  });
  addEventListener("focus", () => tickClock());

  runBoot();

  if ("serviceWorker" in navigator && (location.protocol === "https:" || location.hostname === "localhost" || location.hostname === "127.0.0.1")) {
    addEventListener("load", () => { navigator.serviceWorker.register("./sw.js").catch(() => {}); });
  }

  window.__rlu = {
    get state() { return state; },
    expNeed, titleOf, rankOf, buildCard,
  };
})();
