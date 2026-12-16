/* ===== "Original" panel: the client's own rig core (unchanged, included below) driving the same artwork. ===== */
const ORIG_LIMBS = {
  Arm_Left_Upper: ["M123.1349 63.8307L112.4672 46.6242C111.7173 45.4304 110.1417 45.0706 108.9479 45.8204C107.7542 46.5703 107.3943 48.1459 108.1442 49.3396L119.0157 66.4181", "L123.1349 63.8307Z"],
  Arm_Left_Lower: ["M123.1349 63.8307C122.4204 62.6933 120.9191 62.3504 119.7816 63.0649C118.6441 63.7793 118.3012 65.2807 119.0157 66.4181L129.8873 83.4966C130.5664 84.5778 131.9935 84.9037 133.0746 84.2246C134.1558 83.5455 134.4818 82.1184 133.8026 81.0373L123.1349 63.8307Z"],
  Arm_Right_Upper: ["M73.0786 46.6505L62.0278 64.024M76.6784 50.5181L66.1246 66.6652", "M73.0786 46.6505C73.0786 46.6505 78.3465 47.2974 76.6784 50.5181L66.1246 66.6652L62.0278 64.024L73.0786 46.6505Z"],
  Arm_Right_Lower: ["M66.1246 66.6652C66.854 65.5339 66.5281 64.0256 65.3968 63.2962C64.2655 62.5669 62.7572 62.8927 62.0278 64.024L51.3259 80.8491C50.6335 81.9231 50.9429 83.355 52.0169 84.0475C53.0909 84.7399 54.5229 84.4305 55.2153 83.3565L66.1246 66.6652Z"],
  Leg_Right_Lower: ["M91.7625 125.795C91.7625 124.2922 90.5442 123.0739 89.0414 123.0739C87.5386 123.0739 86.3203 124.2922 86.3203 125.795C86.0244 135.8325 85.7262 145.9035 85.6988 146.6675C85.6435 148.2206 91.2458 147.7491 91.662 147.3329C92.0782 146.9168 91.9947 145.8351 91.9947 145.8351C91.9947 145.8351 91.8427 135.8461 91.7625 125.795Z"],
  Leg_Right_Upper: ["M86.9098 105.755C86.8382 108.1938 86.5801 116.9815 86.3203 125.795M91.7625 125.795C91.695 117.338 91.6783 108.837 91.8456 106.205", "M91.878 105.7933C92.3055 101.5186 87.1588 103.1884 86.9293 105.0918C86.9293 105.0918 86.9225 105.3245 86.9098 105.755C86.8382 108.1938 86.5801 116.9815 86.3203 125.795L91.7625 125.795C91.695 117.338 91.6783 108.837 91.8456 106.205C91.8557 106.0459 91.8665 105.9082 91.878 105.7933Z"],
  Leg_Left_Lower: ["M96.717 125.795C96.717 124.3963 97.8508 123.2625 99.2495 123.2625C100.6482 123.2625 101.782 124.3963 101.782 125.795C102.1556 135.8931 102.5309 146.044 102.5581 146.8096C102.6134 148.3627 97.6517 147.7491 97.2355 147.3329C96.8193 146.9168 96.9028 145.8351 96.9028 145.8351C96.9028 145.8351 96.8397 135.8461 96.717 125.795Z"],
  Leg_Left_Upper: ["M101.0382 105.695C101.1263 108.0744 101.4535 116.9143 101.782 125.795M96.717 125.795C96.613 117.2726 96.4662 108.7055 96.2789 106.145", "M96.2492 105.7933C95.8217 101.5186 100.7851 103.1704 101.0151 105.0732C101.0151 105.0732 101.0232 105.2909 101.0382 105.695C101.1263 108.0744 101.4535 116.9143 101.782 125.795L96.717 125.795C96.613 117.2726 96.4662 108.7055 96.2789 106.145C96.2691 106.0111 96.2592 105.8935 96.2492 105.7933Z"]
};
class OriginalFox {
  constructor(parent, x, ground, scale) {
    const A = ART.front, core = ORIG_CORE; this.core = core; this.x = x; this.ground = ground; this.k = scale / core.U;
    this.root = el('g', {}, parent); this.shadow = el('ellipse', { cx: x, cy: ground + 4, rx: 100, ry: 13, fill: '#000', opacity: .35 }, this.root);
    this.view = el('g', {}, this.root); this.parts = {};
    const add = n => this.parts[n] = el('g', {}, this.view);
    const draw = (g, list) => list.forEach(e => el('path', { d: e[0], fill: e[1], 'fill-rule': 'evenodd', stroke: e[2] || 'none', 'stroke-width': e[3] || 0 }, g));
    const limb = n => { const g = add(n), [a, b] = ORIG_LIMBS[n]; if (b && n === 'Arm_Left_Upper') { el('path', { d: a + b, fill: '#ff6844' }, g); el('path', { d: a, fill: 'none', stroke: '#d23834', 'stroke-width': .85 }, g); } else if (b) { el('path', { d: b, fill: '#ff6844' }, g); el('path', { d: a, fill: 'none', stroke: '#d23834', 'stroke-width': .85 }, g); } else el('path', { d: a, fill: '#ff6844', stroke: '#d23834', 'stroke-width': .85 }, g); };
    draw(add('Tail'), A.tail); limb('Arm_Left_Lower'); limb('Arm_Left_Upper'); draw(add('Arm_Left_Hand'), A.handL); draw(add('Body'), A.body);
    for (const s of ['Right', 'Left']) { limb(`Leg_${s}_Lower`); limb(`Leg_${s}_Upper`); draw(add(`Leg_${s}_Foot`), A['foot' + s[0]]); }
    draw(add('Ear_Left'), A.earL); draw(add('Ear_Right'), A.earR); draw(add('Head'), [A.headFill, A.headLine, ...A.cheekL, ...A.cheekR]);
    const eyes = add('Eyes'); draw(eyes, [A.browR, A.browL]);
    for (const E of [A.eyeR, A.eyeL]) { draw(eyes, [E.socket, E.rim, E.white]); [['iris', '#6d2c31'], ['pupil', '#2b2225'], ['glint', '#fff']].forEach(([n, f]) => { const q = E[n]; el('ellipse', { cx: q[0], cy: q[1], rx: q[2], ry: q[3] || q[2], fill: f }, eyes); }); }
    const M = A.mouth; draw(add('Mouth'), [M.ring, ...M.top, ...M.muzzle, ...M.teeth, ...M.lip, ...M.whiskR, ...M.whiskL, ...M.nose]);
    limb('Arm_Right_Lower'); limb('Arm_Right_Upper'); draw(add('Arm_Right_Hand'), A.handR);
    const br = add('Brush'); el('path', { d: 'M133 81L143 97', stroke: '#9A6A32', 'stroke-width': 2.6, 'stroke-linecap': 'round' }, br); el('path', { d: 'M142 95q4 1 5 6q-6 1-8-3z', fill: '#FF5B9A' }, br);
    this.play('idle');
  }
  /* path: [[x, holdSeconds], ...]. The original rig has no gait, so travel is a glide at its own preview speed (.52 px/ms, eased). */
  play(pose, path) {
    if (!this.J) { this.J = this.core.base(); this.t = 0; } this.pose = pose; this.since = 0;
    this.home = this.home ?? this.x; this.x = this.home; this.segs = null;
    if (path) { let t = 0, x = this.home; this.segs = path.map(([px, hold = 0]) => { const d = Math.abs(px - x) / 520, s = { t0: t, d, x0: x, x1: px }; t += d + hold; x = px; return s; }); }
  }
  update(dt) {
    const C = this.core, J = this.J; this.t += dt; this.since += dt;
    if (this.segs) { let x = this.home; for (const g of this.segs) { if (this.since >= g.t0) { const k = clamp((this.since - g.t0) / (g.d || 1)); x = lerp(g.x0, g.x1, k * k * (3 - 2 * k)); } } this.x = x; }
    const S = C.S0(); S.X = this.x; S.Y = this.ground;
    let pose = this.pose;
    /* same hop timing and durations as the original preview app */
    if (pose === 'cheer' || pose === 'jumpUp') { const h = pose === 'cheer' ? 110 : 190, count = pose === 'cheer' ? 3 : 1, up = .3 + h * .0004, one = .15 + up + .33 + .34, n = Math.floor(this.since / one), s = this.since - n * one;
      if (n >= count) pose = 'idle'; else if (s < .15) { const e = s / .15; S.asy = 1 - .2 * e; S.asx = 1 + .12 * e; S.tuck = .7 * e; pose = 'idle'; } else if (s < .15 + up) { const k = (s - .15) / up; S.jy = h * (1 - (1 - k) ** 3); S.asy = .8 + .34 * k; S.asx = 1.12 - .2 * k; S.tuck = .7 + .1 * k; } else if (s < .48 + up) { const k = (s - .15 - up) / .33; S.jy = h * (1 - k * k); S.asy = 1.14 - .04 * k; S.tuck = .8 * (1 - k); } else { const k = (s - .48 - up) / .34, d = Math.exp(-6 * k) * Math.cos(k * 15); S.asy = 1 - .2 * d; S.asx = 1 + .12 * d; pose = 'idle'; } }
    if (pose === 'giggle' && this.since > 1) pose = 'idle';
    if (pose === 'wave' && this.since > 3.2) pose = 'idle';
    const T = C.base(); C.POSE[pose](this.t, T, S); const bt = (this.t * 1000 % 3800) / 1000; T.blink = Math.max(T.blink, bt < .16 ? Math.sin(bt / .16 * Math.PI) : 0);
    C.blend(J, T, 1 - Math.exp(-dt * 18));
    C.render('front', J, S, (v, n, m) => { const g = n === '__view' ? this.view : this.parts[n]; if (!g) return; if (n === '__view') { const k = this.k; g.setAttribute('transform', `translate(${S.X} ${S.Y}) scale(${k}) translate(${-S.X} ${-S.Y}) matrix(${m.a} ${m.b} ${m.c} ${m.d} ${m.e} ${m.f})`); } else { g.setAttribute('transform', `matrix(${m.a} ${m.b} ${m.c} ${m.d} ${m.e} ${m.f})`); if (n === 'Brush') g.style.opacity = J.brush; } });
    this.shadow.setAttribute('cx', this.x); this.shadow.setAttribute('rx', Math.max(45, 100 * (1 - S.jy / 420)));
  }
}
