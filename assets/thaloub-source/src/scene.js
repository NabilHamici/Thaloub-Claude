/* ===== Run scene: Thaloub in a side-scrolling meadow. Only locomotion and jumping, a following camera, parallax,
   obstacles to clear and footprints at every plant, so the run and the jump can be studied on their own. ===== */
const $ = s => document.querySelector(s);
const svg = $('#scene'), GROUND = 960, VBW = 2000, VBH = 1150, VB0 = 130, BOT = VB0 + VBH;
const fx = new FX($('#fx'));
const actor = new Actor({ front: new FoxView('front', $('#actorG')), side: new FoxView('side', $('#actorG')) }, fx, { homeX: 0, ground: GROUND });
actor.shadow = $('#shadow'); $('#shadow').setAttribute('cy', GROUND + 2);
const lo = actor.loco;

/* ---------- parallax layers: each is a tile drawn twice and slid by camX * factor ---------- */
const R = mulberry(31), rr = (a, b) => a + (b - a) * R();
function layer(id, P, f, parent, draw) {
  const g = el('g', {}, parent), t = el('g', { id }, g); draw(t, P);
  el('use', { href: '#' + id, x: P }, g); el('use', { href: '#' + id, x: 2 * P }, g);
  return { g, P, f };
}
const L = $('#layers'), F = $('#front');
const hillPath = (P, base, amp, n, seed) => { const r = mulberry(seed); let d = `M0 ${base}`; const k = P / n; for (let i = 0; i < n; i++) { const x = i * k, h = amp * (.55 + .45 * r()); d += ` C${x + k * .3} ${base - h} ${x + k * .7} ${base - h} ${x + k} ${base}`; } return d + ` V1300 H0Z`; };
const LAYERS = [
  layer('Lmount', 2400, .12, L, (t, P) => { el('path', { d: hillPath(P, 640, 330, 5, 3), fill: '#b9dbf3' }, t); el('path', { d: hillPath(P, 700, 200, 7, 4), fill: '#a3cde9' }, t); }),
  layer('Lhill', 2200, .3, L, (t, P) => { el('path', { d: hillPath(P, 780, 170, 5, 7), fill: '#8fd08a' }, t); }),
  layer('Ltree', 2000, .55, L, (t, P) => {
    el('path', { d: hillPath(P, 860, 70, 6, 9), fill: '#6fbf6c' }, t);
    for (let x = 60; x < P; x += rr(160, 300)) { const h = rr(150, 260), w = h * .5; el('rect', { x: x - 9, y: 860 - h * .4, width: 18, height: h * .4 + 10, rx: 6, fill: '#7a5236' }, t);
      el('ellipse', { cx: x, cy: 860 - h * .62, rx: w * .62, ry: h * .42, fill: '#3f9a5a' }, t); el('ellipse', { cx: x - w * .16, cy: 860 - h * .72, rx: w * .34, ry: h * .24, fill: '#55b06c' }, t); }
  }),
  layer('Lground', 2000, 1, L, (t, P) => {
    el('rect', { x: 0, y: GROUND - 18, width: P + 2, height: 2400, fill: 'url(#dirt)' }, t);
    el('rect', { x: 0, y: GROUND - 26, width: P + 2, height: 30, fill: '#62b84a' }, t);
    el('path', { d: Array.from({ length: 80 }, (_, i) => `M${i * 25} ${GROUND - 24}q6 -16 11 0`).join(''), fill: '#7dcc5c' }, t);
    for (let i = 0; i < 26; i++) { const x = rr(0, P), y = rr(GROUND + 30, GROUND + 170); el('ellipse', { cx: x, cy: y, rx: rr(10, 26), ry: rr(5, 10), fill: '#8a5a32', opacity: .55 }, t); }
    for (let x = 0; x < P; x += 100) el('rect', { x, y: GROUND + 8, width: 46, height: 5, rx: 2.5, fill: '#b07a46' }, t);
  }),
  layer('Lfore', 1800, 1.35, F, (t, P) => {
    for (let x = 40; x < P; x += rr(120, 260)) { const s = rr(.8, 1.4); el('path', { d: `M${x} ${BOT}c-6-60-30-90-40-110c24 18 34 40 40 70c4-44 10-70 22-96c-4 34-6 64-2 100c10-30 24-48 40-60c-14 26-22 56-24 96Z`, fill: '#2f8a45', transform: `translate(${x} ${BOT}) scale(${n2(s)}) translate(${-x} ${-BOT})` }, t); }
  })
];

/* ---------- camera ---------- */
let camX = 0, vis = { x0: 0, w: VBW };
/* the view always shows at least 1300 px of meadow and puts the ground at 74% of the screen height, on any screen shape */
let bottom = BOT;
function measure() {
  const r = svg.getBoundingClientRect(), a = (r.width / r.height) || 1.7, w = clamp(1150 * a, 1300, 2600), h = w / a, y0 = GROUND - h * .74;
  svg.setAttribute('viewBox', `0 ${n2(y0)} ${n2(w)} ${n2(h)}`); vis = { w, x0: 0 }; bottom = y0 + h;
  $('#front').setAttribute('transform', `translate(0 ${n2(bottom - BOT)})`);
}
addEventListener('resize', measure); measure();
function camera(dt) {
  const ahead = clamp(lo.v / 440, -1, 1) * vis.w * .14, k = 1 - Math.exp(-dt * 3.2);
  camX += (actor.x + ahead - camX) * k;
  const tx = vis.x0 + vis.w * .5 - camX;
  $('#world').setAttribute('transform', `translate(${n2(tx)} 0)`);
  for (const l of LAYERS) { const o = ((camX * l.f) % l.P + l.P) % l.P; l.g.setAttribute('transform', `translate(${n2(-o)} 0)`); }
}

/* ---------- world props: distance posts and obstacles, generated on demand from their index ---------- */
const props = new Map(), PROPS = $('#props');
const hash = k => { let a = (k * 2654435761) >>> 0; return mulberry(a)(); };
function obstacleAt(k) { if (k === 0) return null; return { x: k * 1300 + (hash(k) - .5) * 500, type: hash(k + 999) < .55 ? 'log' : 'rock' }; }
function drawProp(key, p) {
  const g = el('g', {}, PROPS);
  if (p.type === 'post') { el('rect', { x: p.x - 7, y: GROUND - 120, width: 14, height: 124, rx: 4, fill: '#8a5a32' }, g); el('rect', { x: p.x - 38, y: GROUND - 150, width: 76, height: 42, rx: 9, fill: '#fff6dc', stroke: '#8a5a32', 'stroke-width': 5 }, g);
    const t = el('text', { x: p.x, y: GROUND - 120, 'text-anchor': 'middle', 'font-size': 26, 'font-weight': 800, fill: '#5b3a1f', 'font-family': 'Cairo,system-ui,sans-serif' }, g); t.textContent = p.label; }
  else if (p.type === 'log') { el('rect', { x: p.x - 70, y: GROUND - 66, width: 140, height: 66, rx: 33, fill: '#8a5a32' }, g); el('ellipse', { cx: p.x + 70 - 33 + 33, cy: GROUND - 33, rx: 26, ry: 33, fill: '#d9a66b' }, g); el('ellipse', { cx: p.x + 70, cy: GROUND - 33, rx: 13, ry: 18, fill: 'none', stroke: '#a8743f', 'stroke-width': 4 }, g); el('path', { d: `M${p.x - 50} ${GROUND - 46}h60M${p.x - 40} ${GROUND - 24}h70`, stroke: '#6d4426', 'stroke-width': 5, 'stroke-linecap': 'round' }, g); }
  else { el('path', { d: `M${p.x - 80} ${GROUND + 4}C${p.x - 80} ${GROUND - 50} ${p.x - 40} ${GROUND - 78} ${p.x} ${GROUND - 76}C${p.x + 46} ${GROUND - 74} ${p.x + 78} ${GROUND - 40} ${p.x + 76} ${GROUND + 4}Z`, fill: '#9aa3b5' }, g); el('path', { d: `M${p.x - 40} ${GROUND - 60}C${p.x - 14} ${GROUND - 74} ${p.x + 20} ${GROUND - 72} ${p.x + 40} ${GROUND - 54}`, stroke: '#c6cddb', 'stroke-width': 10, fill: 'none', 'stroke-linecap': 'round' }, g); }
  props.set(key, { g, ...p });
}
function syncProps() {
  const a = camX - VBW, b = camX + VBW;
  for (let k = Math.max(1, Math.floor(a / 500)); k <= Math.ceil(b / 500); k++) if (!props.has('p' + k)) drawProp('p' + k, { type: 'post', x: k * 500, label: k * 5 + ' m' });
  for (let k = Math.floor(a / 1300) - 1; k <= Math.ceil(b / 1300) + 1; k++) { const o = obstacleAt(k); if (o && !props.has('o' + k) && o.x > a && o.x < b) drawProp('o' + k, o); }
  for (const [key, p] of props) if (p.x < a - 400 || p.x > b + 400) { p.g.remove(); props.delete(key); }
}

/* ---------- footprints: one mark per plant, at the planted foot's world position ---------- */
const MARKS = $('#marks'), marks = [], was = { L: true, R: true }; let prints = true;
function footprints(dt) {
  for (const k of ['L', 'R']) {
    const f = lo.f[k], planted = lo.on && f.st && !actor.airborne && lo.w > .5;
    if (planted && !was[k] && prints && actor.view === 'side') {
      const x = f.ax + (VIEW.side.leg[k].a[0] - VIEW.side.fx + 5) * actor.U * actor.dir;
      const m = el('ellipse', { cx: n2(x), cy: GROUND + 6, rx: 26, ry: 8, fill: k === 'L' ? '#3b2412' : '#5a3418', opacity: .7 }, MARKS); marks.push({ m, t: 0 });
    }
    was[k] = planted;
  }
  for (const q of marks) { q.t += dt; q.m.setAttribute('opacity', n2(.7 * (1 - smooth(3, 5, q.t)))); }
  while (marks.length && (marks[0].t > 5 || marks.length > 40)) marks.shift().m.remove();
}

/* ---------- control: buttons set a standing command, held keys override it ---------- */
let gait = 'run', dirCmd = 1, auto = true, rate = 1, paused = false, started = false, t0 = 0;
const keys = { l: 0, r: 0, run: 0 };
const press = (sel, on) => document.querySelectorAll(sel).forEach(b => b.setAttribute('aria-pressed', String(on(b))));
$('#bar').addEventListener('click', e => {
  const b = e.target.closest('button'); if (!b) return;
  if (b.dataset.g) { gait = b.dataset.g; started = true; press('[data-g]', x => x === b); }
  if (b.dataset.r) { rate = +b.dataset.r; press('[data-r]', x => x === b); }
});
$('#turn').onclick = () => { dirCmd = -dirCmd; started = true; };
$('#jump').onclick = () => jump();
$('#auto').onclick = () => { auto = !auto; $('#auto').setAttribute('aria-pressed', String(auto)); };
$('#prints').onclick = () => { prints = !prints; $('#prints').setAttribute('aria-pressed', String(prints)); };
$('#pause').onclick = () => { paused = !paused; $('#pause').textContent = paused ? 'Play' : 'Pause'; };
$('#step').onclick = () => { if (!paused) $('#pause').click(); advance(1 / 60); };
svg.addEventListener('pointerdown', () => jump());
const KEYMAP = { ArrowLeft: 'l', a: 'l', A: 'l', ArrowRight: 'r', d: 'r', D: 'r', Shift: 'run' };
addEventListener('keydown', e => { if (e.key in KEYMAP) { keys[KEYMAP[e.key]] = 1; e.preventDefault(); started = true; } if (e.key === ' ' && !e.repeat) { e.preventDefault(); jump(); } });
addEventListener('keyup', e => { if (e.key in KEYMAP) keys[KEYMAP[e.key]] = 0; });
function jump() {
  if (paused) $('#pause').click();
  if (actor.view !== 'side') { actor.turn('side', dirCmd); }
  started = true; quickJump(actor, Math.abs(lo.v) > 300 ? 'runleap' : 'hop');
}
function steer() {
  if (!started) { if (actor.t - t0 > .9) started = true; else return; }
  const kd = keys.r - keys.l;
  if (kd) { lo.drive(kd, keys.run ? 'run' : 'walk'); dirCmd = kd; return; }
  if (gait === 'stop') lo.stop(); else lo.drive(dirCmd, gait);
  /* auto-jump: take off so the apex of the jump sits over the obstacle */
  if (auto && lo.on && !actor.airborne && !lo.jq && Math.abs(lo.v) > 120) {
    const s = Math.abs(lo.v), dv = Math.sign(lo.v), lead = s > 300 ? s * .36 + 40 : s * .42 + 60;
    for (const p of props.values()) if (p.type !== 'post' && !p.done) { const d = (p.x - actor.x) * dv; if (d > 0 && d < lead) { p.done = true; quickJump(actor, s > 300 ? 'runleap' : 'hop'); break; } }
  }
  for (const p of props.values()) if (p.done && Math.abs(p.x - actor.x) > 600) p.done = false;
}

/* ---------- loop ---------- */
const hud = $('#hud');
function advance(dt) { steer(); actor.update(dt); fx.update(dt); camera(dt); syncProps(); footprints(dt); }
let prev = null, fr = 0;
function loop(now) {
  const dt = prev === null ? 0 : Math.min(.05, (now - prev) / 1000); prev = now;
  if (!paused) advance(dt * rate);
  if (++fr % 4 === 0) { const f = lo.f; hud.textContent = `${lo.state.padEnd(12)} ${String(Math.round(Math.abs(lo.v))).padStart(3)} px/s  ${(actor.x / 100).toFixed(1)} m\nL ${f.L.st && lo.on ? 'planted' : 'swing  '}  R ${f.R.st && lo.on ? 'planted' : 'swing  '}  ${rate === 1 ? '' : rate + '×'}${paused ? ' paused' : ''}`; }
  requestAnimationFrame(loop);
}
actor.update(STEP * 1.5); camX = actor.x; t0 = actor.t; camera(0); syncProps(); requestAnimationFrame(loop);
window.thaloubRun = { actor, advance, pause: v => { paused = v; }, jump };
