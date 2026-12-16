/* ===== Demo app: stage, controls, touch, bubbles. ===== */
const $ = s => document.querySelector(s);
const svg = $('#stage'), world = $('#world'), bubbleLayer = $('#bubbles'), fx = new FX($('#fx'));
const actor = new Actor({ front: new FoxView('front', world), side: new FoxView('side', world) }, fx);
actor.shadow = $('#shadow');
const original = new OriginalFox($('#origWorld'), 560, 628, 3.1);

const MOODS = ['idle', 'curious', 'thinking', 'listening', 'talking', 'proud', 'shy', 'sad', 'sleep', 'dance', 'paint'];
const LOCO = ['walk', 'run', 'skip', 'sneak', 'trudge', 'trans'], JUMPLIST = ['hop', 'bigjump', 'star', 'startle', 'flip', 'runleap'];
const MOMENTS = ['enter', 'hello', 'aha', 'surprise', 'giggle', 'celebrate', 'clap', 'yes', 'tryagain', 'peekaboo', 'sneeze', 'butterfly', 'wake', 'trip', 'walk'];
const TOUCH = ['pet', 'boop', 'tickle', 'tailtouch'];
const FACES = ['happy', 'joy', 'excited', 'curious', 'surprised', 'thinking', 'proud', 'shy', 'sad', 'determined', 'sleepy', 'silly'];
const MOODS_X = 0;
/* the original rig is front-view only and has no walk, run or varied jump: it glides and hops, which is exactly the gap Phase 2 closes */
const ORIG_PATH = a => { const [L, R] = stageSpan(actor), H = 560; return {
  walk: ['idle', [[L + 60, .5], [R - 60, .5], [H, .4]]], run: ['idle', [[R - 40, .2], [L + 120, 0], [R - 120, 0], [H, .6]]], skip: ['idle', [[L + 60, .3], [R - 60, .3], [H, .4]]],
  sneak: ['idle', [[L + 100, 1.2], [H, .4]]], trudge: ['idle', [[L + 120, .6], [H, .5]]], trans: ['idle', [[L, .35], [R, .4], [H, .3]]] }[a]; };
const ORIG_JUMP = { hop: 'jumpUp', bigjump: 'jumpUp', star: 'cheer', startle: 'jumpUp', flip: 'jumpUp', runleap: 'jumpUp' };
const TO_ORIGINAL = { idle: 'idle', hello: 'wave', talking: 'talk', thinking: 'hmm', paint: 'paint', giggle: 'giggle', celebrate: 'cheer', aha: 'point', surprise: 'jumpUp' };
const title = s => s[0].toUpperCase() + s.slice(1);

let rate = 1, paused = false, reel = null, last = { name: 'enter' }, comparing = false, shownName = '';
function perform(name, arg, fromReel) {
  if (!fromReel) stopReel();
  if (name !== 'reach') last = { name };
  if (paused) $('#pause').click();
  /* side by side, both rigs start from the same mark at the same moment */
  if (comparing) { fx.clear(); actor.reset(); }
  actor.play(name, arg);
  const op = ORIG_PATH(name);
  if (op) original.play(op[0], op[1]); else original.play(ORIG_JUMP[name] || TO_ORIGINAL[name] || 'idle');
  syncUI(true);
}
function syncUI(force) {
  const n = actor.name; if (!force && n === shownName) return; shownName = n;
  const P = PERF[n]; $('#nowName').textContent = P.label; $('#nowNote').textContent = P.note;
  document.querySelectorAll('[data-perf]').forEach(b => b.setAttribute('aria-pressed', String(b.dataset.perf === n || (b.dataset.perf === actor.mood && n !== actor.mood && PERF[n] === undefined))));
  if (comparing) $('#origNote').textContent = ORIG_PATH(n) ? 'Original rig: no walk cycle, it glides (front view only)' : ORIG_JUMP[n] ? 'Original rig: its single fixed hop' : TO_ORIGINAL[n] ? `Original rig: ${TO_ORIGINAL[n]}` : 'Original rig has no equivalent, showing idle';
}
const buttons = (host, list) => { $(host).innerHTML = list.map(n => `<button type="button" data-perf="${n}" aria-pressed="false">${PERF[n].label}</button>`).join(''); };
buttons('#loco', LOCO); buttons('#jumps', JUMPLIST); buttons('#moods', MOODS); buttons('#moments', MOMENTS); buttons('#touches', TOUCH);
$('#faces').innerHTML = ['none', ...FACES].map(n => `<button type="button" data-face="${n}" aria-pressed="${n === 'none'}">${n === 'none' ? 'Acted' : title(n)}</button>`).join('');
$('#panel').addEventListener('click', e => {
  const b = e.target.closest('button'); if (!b) return;
  if (b.dataset.perf) perform(b.dataset.perf);
  if (b.dataset.face) { actor.faceLayer = b.dataset.face === 'none' ? null : b.dataset.face; document.querySelectorAll('[data-face]').forEach(x => x.setAttribute('aria-pressed', String(x === b))); }
});

/* playback */
$('#speeds').addEventListener('click', e => { const r = +e.target.dataset.rate; if (!r) return; rate = r; document.querySelectorAll('[data-rate]').forEach(x => x.setAttribute('aria-pressed', String(x === e.target))); });
$('#pause').onclick = () => { paused = !paused; $('#pause').textContent = paused ? 'Play' : 'Pause'; };
$('#replay').onclick = () => { if (paused) $('#pause').click(); perform(last.name); };
const REEL = [['enter', 9], ['curious', 5], ['aha', 5], ['butterfly', 14.5], ['talking', 5], ['listening', 4], ['peekaboo', 5.5], ['sneeze', 6.5], ['thinking', 4.5], ['tryagain', 4.5], ['yes', 3.5], ['clap', 4], ['celebrate', 5], ['shy', 4.5], ['dance', 8.5], ['walk', 12.8], ['run', 11], ['skip', 11.5], ['sneak', 11], ['trudge', 10], ['trans', 13.3], ['hop', 4], ['bigjump', 5], ['star', 4.5], ['startle', 4], ['flip', 5.5], ['runleap', 12.3], ['trip', 13], ['wake', 6.5], ['sleep', 8], ['idle', 3]];
function stopReel() { reel = null; $('#reel').textContent = 'Play showreel'; }
$('#reel').onclick = () => { if (reel) return stopReel(); if (paused) $('#pause').click(); reel = { i: -1, left: 0 }; $('#reel').textContent = 'Stop showreel'; };
$('#compare').onclick = () => { comparing = !comparing; $('#compare').setAttribute('aria-pressed', String(comparing)); $('#stages').classList.toggle('two', comparing); perform(last.name); requestAnimationFrame(frameStage); };

/* the stage crops to the character on narrow screens */
function frameStage() {
  for (const s of [svg, $('#origStage')]) {
    const r = s.getBoundingClientRect(); if (!r.width) continue;
    const aspect = r.width / r.height;
    const h = 700, w = clamp(h * aspect, 680, 1000);
    s.setAttribute('viewBox', `${n2(505 - w / 2)} 0 ${n2(w)} ${h}`);
    if (s === svg) actor.edge = (1000 - w) / 2;
  }
}
addEventListener('resize', frameStage); new ResizeObserver(frameStage).observe($('#stages'));

/* letter bubbles */
const LETTERS = [['ر', '#9a6bff'], ['س', '#1fc795'], ['م', '#ff9a2e']], bubbles = [], bubbleRand = mulberry(5);
const reachable = x => { const v = svg.viewBox.baseVal; return clamp(x, v.x + 56, v.x + v.width - 56); };
function spawn(x, y, i = (bubbleRand() * 3) | 0) {
  const raw = x; x = reachable(x);
  const [ch, c] = LETTERS[i], g = el('g', { class: 'bubble', tabindex: 0, role: 'button', 'aria-label': `Pop the letter ${ch}` }, bubbleLayer), inner = el('g', {}, g);
  el('circle', { r: 50, fill: c, 'fill-opacity': .34, stroke: '#fff', 'stroke-opacity': .7, 'stroke-width': 3 }, inner);
  el('ellipse', { cx: -20, cy: -26, rx: 14, ry: 8, transform: 'rotate(-35 -20 -26)', fill: '#fff', opacity: .85 }, inner);
  const t = el('text', { y: 14, 'text-anchor': 'middle', fill: c, stroke: '#fff', 'stroke-width': 7, 'paint-order': 'stroke', 'font-size': 60, 'font-weight': 900 }, inner); t.textContent = ch + 'َ';
  const b = { g, inner, x, y, hx: raw, hy: y, color: c, age: 0, ph: bubbleRand() * 6 }; bubbles.push(b);
  const go = e => { e.preventDefault(); e.stopPropagation(); if (actor.name === 'reach' || b.gone) return; if (paused) $('#pause').click(); perform('reach', b); };
  g.addEventListener('pointerdown', go); g.addEventListener('keydown', e => { if (e.key === 'Enter' || e.key === ' ') go(e); });
  if (bubbles.length > 4) removeBubble(bubbles[0]);
}
function removeBubble(b) { const i = bubbles.indexOf(b); if (i >= 0) bubbles.splice(i, 1); b.gone = true; b.g.remove(); }
actor.pop = b => { if (b.gone) return; fx.spark(b.x, b.y, 16); removeBubble(b); };
function updateBubbles(dt) { for (const b of bubbles) { b.age += dt; if (actor.name !== 'reach') b.x = reachable(b.hx); if (actor.name !== 'reach') b.y = b.hy + Math.sin(b.age * 1.6 + b.ph) * 8; const s = smooth(0, .35, b.age); b.g.setAttribute('transform', `translate(${n2(b.x)} ${n2(b.y)}) scale(${n2(s)})`); } }

/* touching Thaloub */
const toWorld = e => { const p = new DOMPoint(e.clientX, e.clientY).matrixTransform(svg.getScreenCTM().inverse()); return [p.x, p.y]; };
svg.addEventListener('pointermove', e => { actor.gaze = toWorld(e); actor.lookT = actor.t; });
svg.addEventListener('pointerdown', e => {
  const [px, py] = toWorld(e); actor.gaze = [px, py]; actor.lookT = actor.t;
  if (actor.view !== 'front') return;
  const [x, y] = actor.fromStage(px, py), inside = (cx, cy, rx, ry) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1;
  const hit = inside(103, 33, 8, 7) ? 'boop' : inside(95, 25, 27, 27) ? 'pet' : inside(94, 80, 23, 28) ? 'tickle' : inside(35, 80, 36, 34) ? 'tailtouch' : null;
  if (paused) $('#pause').click();
  if (hit) perform(hit); else if (py < 590 && !comparing) spawn(px, py);
});

/* loop */
let prev = null;
function advance(dt) {
  if (reel) { reel.left -= dt; if (reel.left <= 0) { reel.i = (reel.i + 1) % REEL.length; reel.left = REEL[reel.i][1]; perform(REEL[reel.i][0], undefined, true); } }
  driveTick(); actor.update(dt); fx.update(dt); if (++mframe % 3 === 0) $('#motion').textContent = motionText(); updateBubbles(dt); if (comparing) original.update(dt); syncUI();
}
function loop(now) { const dt = prev === null ? 0 : Math.min(.05, (now - prev) / 1000); prev = now; if (!paused) advance(dt * rate); requestAnimationFrame(loop); }
frameStage();
[[205, 190, 0], [855, 230, 1], [865, 430, 2]].forEach(([x, y, i]) => spawn(x, y, i));
perform('enter'); actor.update(STEP * 1.5); requestAnimationFrame(loop);
/* test and integration hooks */
/* frame stepping, motion read-out, drive mode */
$('#step').onclick = () => { if (!paused) $('#pause').click(); advance(1 / 60); };
const keys = { l: 0, r: 0, run: 0 }; let driving = false, mframe = 0;
const driveOn = on => { driving = on; $('#drive').setAttribute('aria-pressed', String(on)); $('#driveHelp').hidden = !on; $('#pad').hidden = !on; if (on) { if (paused) $('#pause').click(); perform('drive'); } };
$('#drive').onclick = () => driveOn(!driving);
const KEYMAP = { ArrowLeft: 'l', a: 'l', A: 'l', ArrowRight: 'r', d: 'r', D: 'r', Shift: 'run' };
addEventListener('keydown', e => { if (!driving) return; if (e.key in KEYMAP) { keys[KEYMAP[e.key]] = 1; e.preventDefault(); } if (e.key === ' ' && !e.repeat) { e.preventDefault(); quickJump(actor, keys.run ? 'runleap' : 'hop'); } });
addEventListener('keyup', e => { if (e.key in KEYMAP) keys[KEYMAP[e.key]] = 0; });
$('#pad').addEventListener('pointerdown', e => { const b = e.target.closest('button'); if (!b) return; const k = b.dataset.k; if (k === 'jump') quickJump(actor, keys.run ? 'runleap' : 'hop'); else if (k === 'run') { keys.run = keys.run ? 0 : 1; b.setAttribute('aria-pressed', String(!!keys.run)); } else keys[k === 'left' ? 'l' : 'r'] = 1; });
addEventListener('pointerup', () => { keys.l = keys.r = 0; });
function driveTick() {
  if (!driving) return; if (actor.name !== 'drive') return driveOn(false);
  const lo = actor.loco, [L, R] = [60 + (actor.edge || 0), 960 - (actor.edge || 0)], dir = keys.r - keys.l;
  if (dir && !((dir < 0 && actor.x < L) || (dir > 0 && actor.x > R))) lo.drive(dir, keys.run ? 'run' : 'walk'); else lo.stop();
}
function motionText() {
  const lo = actor.loco, f = lo.f; if (!lo) return '';
  return `${lo.state.padEnd(12)} v ${String(Math.round(Math.abs(lo.v))).padStart(3)} px/s   L ${f.L.st ? 'planted' : 'swing  '}   R ${f.R.st ? 'planted' : 'swing  '}   run-blend ${lo.r.toFixed(2)}`;
}
window.thaloub = { actor, perform, advance, original, pause: v => { paused = v; }, spawn, bubbles };
