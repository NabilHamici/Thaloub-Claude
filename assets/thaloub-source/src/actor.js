/* ===== Thaloub actor: springs, weight, secondary motion, idle life and the performance runner. =====
   Fixed 120 Hz step + seeded random = the same inputs always give the same animation. */
const STEP = 1 / 120;
/* channel: [rest value, spring frequency Hz, damping ratio]. Different speeds per body part create overlap for free:
   eyes lead, head follows, torso and arms next, tail and ears settle last. */
const CH = {
  hipX: [0, 2.2, .75], hipY: [0, 3.2, .52], lean: [0, 2.1, .68], bend: [0, 1.9, .55], squash: [0, 4, .38], breath: [0, 3, 1],
  headR: [0, 2.7, .6], headX: [0, 3, .65], headY: [0, 3.4, .55], headQ: [0, 4.5, .4], yaw: [0, 3.6, .78], pitch: [0, 3.6, .75],
  earL: [0, 3.6, .36], earR: [0, 3.9, .34], earBendL: [0, 3, .28], earBendR: [0, 3.2, .28], perkL: [0, 4, .5], perkR: [0, 4, .5],
  tail: [0, 1.7, .5], tailCurl: [0, 1.35, .4], fluff: [0, 3, .45], tailW1: [0, 6, 1], tailW2: [0, 6, 1], tailW3: [0, 6, 1],
  armLU: [22, 2.7, .62], armLL: [18, 2.9, .52], armLH: [0, 3.6, .38], armLS: [0, 4, .5],
  shL: [0, 4, .8], shR: [0, 4, .8], armRU: [22, 2.55, .62], armRL: [18, 2.75, .52], armRH: [0, 3.4, .38], armRS: [0, 4, .5], paw: [0, 4, .5],
  footLX: [0, 5, .8], footLY: [0, 5, .75], footLR: [0, 5, .7], footRX: [0, 5, .8], footRY: [0, 5, .75], footRR: [0, 5, .7],
  openL: [1, 9, .85], openR: [1, 9, .85], happy: [0, 6, .8], lidTilt: [0, 5, .8], eyeScale: [1, 5, .45], pupil: [1, 5, .55], spark: [0, 4, .8],
  lookX: [0, 9, .82], lookY: [0, 9, .82], cross: [0, 4, .7],
  browYL: [0, 5, .5], browYR: [0, 5, .5], browAL: [0, 5, .6], browAR: [0, 5, .6],
  jaw: [0, 9, .72], smile: [.15, 5, .7], pucker: [0, 6, .6], blush: [0, 3, 1], nose: [0, 8, .5], whisk: [0, 5, .3],
  frontL: [0, 12, 1], frontR: [1, 12, 1], brush: [0, 6, 1]
};
/* named expressions: reused by performances, and layerable from the UI */
const FACE = {
  neutral: {},
  happy: { smile: .8, happy: .22, browYL: -.8, browYR: -.8, spark: .5 },
  joy: { smile: 1, happy: .85, openL: .0, openR: .0, jaw: .75, browYL: -2, browYR: -2, blush: .7 },
  excited: { smile: .9, jaw: .55, eyeScale: 1.09, pupil: 1.18, spark: 1, browYL: -2.4, browYR: -2.4, perkL: .8, perkR: .8 },
  curious: { browYL: -2.6, browYR: .4, browAL: -4, openR: .86, pupil: 1.12, spark: .6, smile: .3, perkL: 1, earR: 12, perkR: -.1 },
  surprised: { eyeScale: 1.17, pupil: .68, browYL: -3.2, browYR: -3.2, jaw: .62, pucker: .75, smile: -.1, perkL: 1, perkR: 1, earL: -8, earR: -8 },
  thinking: { openL: .8, openR: .72, browYL: -2, browYR: .8, browAR: 7, smile: -.15, pucker: .55, jaw: -.7, lookX: -.8, lookY: -.9 },
  proud: { happy: .65, openL: .62, openR: .62, smile: 1, browYL: -1.6, browYR: -1.6, jaw: -.15 },
  shy: { openL: .7, openR: .7, smile: .35, blush: 1, jaw: -.55, browAL: 9, browAR: 9, pupil: 1.12, earL: 22, earR: 22 },
  sad: { openL: .68, openR: .68, browAL: 17, browAR: 17, browYL: .5, browYR: .5, smile: -1, jaw: -.75, lidTilt: -.55, earL: 38, earR: 34, pupil: 1.2, spark: .8 },
  determined: { browAL: -13, browAR: -13, browYL: 1.4, browYR: 1.4, lidTilt: .6, openL: .84, openR: .84, smile: .55, jaw: -.2 },
  sleepy: { openL: .34, openR: .3, browYL: .8, browYR: 1, smile: 0, jaw: -.65, earL: 24, earR: 26, lidTilt: -.2 },
  silly: { openL: 0, openR: 1, happy: .1, smile: 1, jaw: .8, browYL: .5, browYR: -2.8 }
};

class Actor {
  constructor(views, fx, opts = {}) {
    this.views = views; this.fx = fx;
    this.homeX = opts.homeX ?? 560; this.ground = opts.ground ?? 628; this.U = opts.U ?? 3.1;
    this.seed = 7; this.reset();
  }
  reset() {
    this.t = 0; this.acc = 0; this.x = this.homeX; this.view = 'front'; this.dir = 1; this.air = 0; this.vy = 0; this.airborne = false; this.turnT = 0;
    this.ch = {}; for (const k in CH) this.ch[k] = { x: CH[k][0], v: 0 };
    this.target = {}; this.act = {}; this.faceLayer = null; this.speed = 1; this.layers = []; this.script = null; this.wait = 0;
    this.mood = 'idle'; this.name = 'idle'; this.rand = mulberry(this.seed); this.gaze = null; this.look = null; this.lookT = 0;
    this.life = { blink: 1.6, blinkT: -1, dbl: false, sacc: 1, sx: 0, sy: 0, ear: 2.5, earT: -1, earSide: 'L', fidget: 5, calm: 1 };
    this.phys = { hy: null, hvy: 0, ha: 0, tx: this.x, tvx: 0 };
    this.loco = new Loco(this); this.spin = 0; this.airStyle = null; this.aim = null; this.tailPh = 0; if (this.cleanup) this.cleanup(); this.cleanup = null; this.J = {}; for (const k in CH) this.J[k] = CH[k][0];
  }
  /* ---- performance API ---- */
  pose(p, speed = 1) { Object.assign(this.act, p); this.speed = speed; }
  set(p, speed = 1) { this.act = Object.assign({}, p); this.speed = speed; }
  face(name, extra) { return Object.assign({}, FACE[name], extra); }
  layer(fn) { this.dropLayers(); this.layers.push({ fn, t0: this.t, env: 0, on: true }); }
  dropLayers() { for (const l of this.layers) l.on = false; }
  hand(side, x, y, wrist = 0, onHead = false) {
    if (onHead) { const N = VIEW[this.view].neck, a = this.act.headR || 0; [x, y] = rot(x, y, N[0], N[1], a); x += this.act.headX || 0; y += this.act.headY || 0; }
    /* (x, y) is where the middle of the paw should land; solve for the wrist behind it */
    const sg = side === 'L' ? 1 : -1; let r = armIK(this.view, side, x, y), wx = x, wy = y;
    for (let i = 0; i < 12; i++) { const a = toScreen(sg, r.l) * RAD; wx = lerp(wx, x - Math.cos(a) * 8, .5); wy = lerp(wy, y - Math.sin(a) * 8, .5); r = armIK(this.view, side, wx, wy); }
    return { ['arm' + side + 'U']: r.u, ['arm' + side + 'L']: r.l, ['arm' + side + 'H']: wrist };
  }
  kick(ch, v) { this.ch[ch].v += v; }
  /* h = height in px. o: gUp / gDown gravity, hang = speed band around the apex where gravity eases (apex float), style/view = air poses, flip = turns */
  jump(h, o = {}) {
    if (this.airborne) return;
    this.airborne = true; this.gUp = o.gUp || 520; this.gDown = o.gDown || this.gUp; this.hang = o.hang || 0;
    this.vy = this.vy0 = Math.sqrt(2 * this.gUp * h); this.airStyle = o.style || null; this.airView = o.view || this.view; this.flip = o.flip || 0; this.airT = 0; this.spin = 0;
    let y = 0, v = this.vy, t = 0; while (t < 4) { const g = v > 0 ? this.gUp : this.gDown; v -= g * (this.hang && Math.abs(v) < this.hang ? .55 : 1) * STEP; y += v * STEP; t += STEP; if (y <= 0 && v < 0) break; }
    this.airTotal = t;
  }
  flipDir(d) { this.dir = d; this.turnT = .16; this.kick('squash', -.35); this.kick('tailCurl', -90); this.kick('earBendL', 90); this.kick('earBendR', 90); }
  /* stage pixel position of a point given in head coordinates */
  headPoint(x, y) { const v = this.views[this.view], p = v.H ? v.H(x, y) : [x, y]; return this.toStage(p[0], p[1]); }
  toStage(x, y) { const D = VIEW[this.view]; return [this.x + (x - D.fx) * this.U * this.dir, this.ground - this.air * this.U + (y - D.fy) * this.U]; }
  fromStage(px, py) { const D = VIEW[this.view]; return [(px - this.x) / (this.U * this.dir) + D.fx, (py - this.ground + this.air * this.U) / this.U + D.fy]; }
  /* let go of an aimed arm without a snap: hand the current angles back to the springs */
  release() { if (!this.aim) return; for (const k of ['U', 'L', 'S', 'H']) { const n = 'arm' + this.aim.side + k; this.ch[n].x = this.J[n]; this.ch[n].v = 0; } this.aim = null; }
  turn(view, dir = 1) {
    if (this.view === view && this.dir === (view === 'front' ? 1 : dir)) return false;
    this.view = view; this.dir = view === 'front' ? 1 : dir; this.turnT = .22; this.kick('squash', -.55); this.kick('earBendL', 160); this.kick('earBendR', 160); this.kick('tailCurl', -120);
    return true;
  }
  play(name, arg) {
    const P = PERF[name]; if (!P) return;
    if (P.mood) this.mood = name;
    if (this.cleanup) { this.cleanup(); this.cleanup = null; }
    this.release();
    this.name = name; this.act = {}; this.speed = 1; this.dropLayers(); this.look = null; this.loco.noFace = false;
    this.life.calm = P.calm ?? .35;
    const self = this;
    this.script = (function* () {
      self.loco.release(); yield* self.loco.halt();
      if (!P.side && self.view !== 'front') { self.turn('front'); yield .12; }
      if (!P.anywhere && Math.abs(self.x - self.homeX) > 24) yield* walkTo(self, self.homeX, 'walk');
      self.life.calm = P.calm ?? .35;
      yield* P.run(self, arg);
      if (!P.mood) { self.name = self.mood; self.act = {}; self.speed = 1; self.dropLayers(); const M = PERF[self.mood]; self.life.calm = M.calm ?? .35; yield* M.run(self); }
    })();
    this.wait = 0;
  }
  update(dt) { this.acc += Math.min(dt, .1); let n = 0; while (this.acc >= STEP) { this.acc -= STEP; this.tick(); n++; } if (n) this.render(); }
  tick() {
    const dt = STEP; this.t += dt;
    /* run the script */
    if (this.script) {
      if (typeof this.wait === 'function') { if (this.wait()) this.wait = 0; }
      else this.wait -= dt;
      let guard = 0;
      while (this.script && typeof this.wait === 'number' && this.wait <= 0 && guard++ < 20) {
        const r = this.script.next(); if (r.done) { this.script = null; break; }
        this.wait = r.value ?? 0; if (typeof this.wait === 'number' && this.wait <= 0) this.wait = dt / 2;
      }
    }
    /* targets: rest <- performance <- chosen face */
    const T = this.target; for (const k in CH) T[k] = CH[k][0];
    Object.assign(T, this.act); if (this.faceLayer) Object.assign(T, FACE[this.faceLayer]);
    if (this.view === 'side') { T.lookX = T.lookX || .25; }
    this.idleLife(T, dt);
    this.loco.update(T, dt);
    /* weight in the air */
    if (this.airborne) {
      this.airT += dt;
      const g = this.vy > 0 ? this.gUp : this.gDown, ge = this.hang && Math.abs(this.vy) < this.hang ? g * .55 : g;
      this.vy -= ge * dt; this.air += this.vy * dt;
      const sp = this.vy;
      if (this.airStyle) airPose(this, T);
      else {
        T.squash += clamp(Math.abs(sp) / 190, 0, 1) * .13;
        T.footLY = (T.footLY || 0) - clamp(this.air / 18) * 9; T.footRY = (T.footRY || 0) - clamp(this.air / 18) * 5;
        T.footLR += clamp(sp / 130, -1, 1) * -14; T.footRR += clamp(sp / 130, -1, 1) * 14;
      }
      if (this.air <= 0 && this.vy < 0) {
        const mv = clamp(Math.abs(this.loco.v) / 300), hit = clamp(-this.vy / 190, 0, 1.2) * (this.airStyle ? .7 * this.airStyle.landK : 1) * (1 - .4 * mv);
        this.air = 0; this.vy = 0; this.airborne = false; this.spin = 0; this.airStyle = null;
        this.kick('squash', -3.6 * hit); this.kick('hipY', 190 * hit); this.kick('headY', 75 * hit); this.kick('earBendL', 420 * hit); this.kick('earBendR', 420 * hit);
        this.kick('tailCurl', -150 * hit); this.kick('armLU', -170 * hit); this.kick('armRU', -170 * hit);
        if (this.fx && hit > .35) this.fx.dust(this.x, this.ground, hit);
      }
    }
    /* springs */
    for (const k in CH) {
      const [, f, z] = CH[k], c = this.ch[k], isFace = /open|look|jaw|brow|smile|happy/.test(k);
      const w = 2 * Math.PI * f * (isFace ? Math.max(1, this.speed) : this.speed);
      const ww = Math.min(w, 75);
      c.v += (ww * ww * (T[k] - c.x) - 2 * z * ww * c.v) * dt; c.x += c.v * dt;
    }
    const J = this.J; for (const k in CH) J[k] = this.ch[k].x;
    /* locomotion writes on top of the springs, so planted feet never lag behind the floor */
    this.loco.direct(J, this.airborne);
    /* additive performance layers (waves, laughs, talking) fade in and out so nothing ever pops */
    for (const l of this.layers) { l.env = clamp(l.env + (l.on ? dt / .16 : -dt / .2)); const add = l.fn(this.t - l.t0, this); for (const k in add) J[k] += add[k] * l.env; }
    this.layers = this.layers.filter(l => l.on || l.env > 0);
    if (this.aim) this.aimArm(J, dt);
    /* secondary motion: ears and tail react to how the head and hips actually move */
    const headY = -this.air + J.hipY + J.headY, headA = J.headR + J.lean + J.bend, P = this.phys;
    if (P.hy !== null) {
      const vy = (headY - P.hy) / dt, ay = clamp((vy - P.hvy) / dt, -2500, 2500), va = clamp((headA - P.ha) / dt, -260, 260), vx = clamp((this.x - P.tx) / dt / this.U * this.dir, -90, 90);
      this.ch.earBendL.v += (-ay * .16 - va * .9) * dt * 9; this.ch.earBendR.v += (-ay * .16 + va * .9) * dt * 9;
      this.ch.tailCurl.v += (vy * .55 + vx * .35 - va * .25) * dt * 9; this.ch.tail.v += (vy * .22) * dt * 9;
      P.hvy = vy;
    }
    P.hy = headY; P.ha = headA; P.tx = this.x;
    /* the tail is never fully still: a slow travelling wave, faster when he is pleased */
    const joy = clamp(J.smile) * .5 + clamp(J.spark) * .5;
    this.tailPh = (this.tailPh || 0) + dt * (1.5 + joy * 1.6);
    const amp = 2.2 + joy * 1.8;
    J.tailW1 += Math.sin(this.tailPh) * amp * .55; J.tailW2 += Math.sin(this.tailPh - .9) * amp; J.tailW3 += Math.sin(this.tailPh - 1.8) * amp * 1.35;
    if (this.turnT > 0) this.turnT -= dt;
  }
  /* point one paw at a stage position, measured from where the shoulder really is this frame */
  aimArm(J, dt) {
    const q = this.aim, side = q.side, sg = side === 'L' ? 1 : -1, D = VIEW.front, A = D.arm[side];
    q.w = clamp((q.w || 0) + dt / .22); const w = q.w * q.w * (3 - 2 * q.w);
    const S = this.views.front.torso(J)(A.s[0], A.s[1]), [tx, ty] = this.fromStage(q.x, q.y);
    const dx = tx - S[0], dy = ty - S[1], d = Math.hypot(dx, dy), need = d - 8, full = A.l1 + A.l2;
    const bend = Math.acos(clamp(need / full, 0, 1)) / RAD, dir = Math.atan2(dy, dx) / RAD - J.lean - J.bend * clamp((104 - A.s[1]) / 60, 0, 1.4);
    let a = sg > 0 ? 90 - dir : dir - 90; while (a > 240) a -= 360; while (a <= -120) a += 360;
    J['arm' + side + 'U'] = lerp(J['arm' + side + 'U'], a - bend, w); J['arm' + side + 'L'] = lerp(J['arm' + side + 'L'], a + bend, w);
    J['arm' + side + 'S'] = lerp(J['arm' + side + 'S'], clamp(need / full - 1, 0, .38), w); J['arm' + side + 'H'] *= 1 - w;
    q.gap = Math.max(0, need - full * (1 + J['arm' + side + 'S']));
  }
  idleLife(T, dt) {
    const L = this.life, R = this.rand, asleep = this.name === 'sleep';
    const br = Math.sin(this.t * (asleep ? 1.45 : 2.15));
    T.breath += br * (asleep ? 1.15 : .6); T.hipY += br * (asleep ? .8 : .35); T.headY += Math.sin(this.t * (asleep ? 1.45 : 2.15) - .7) * (asleep ? 1 : .45);
    T.armLU += br * 1.3; T.armRU += br * 1.3;
    /* blinking, with the odd double blink */
    L.blink -= dt;
    if (L.blink <= 0) { L.blinkT = 0; if (L.dbl) { L.dbl = false; L.blink = 1.8 + R() * 3.4; } else if (R() < .22) { L.dbl = true; L.blink = .26; } else L.blink = 1.8 + R() * 3.4; }
    if (L.blinkT >= 0) { L.blinkT += dt; if (L.blinkT < .085) { T.openL = Math.min(T.openL, 0); T.openR = Math.min(T.openR, 0); T.browYL += .6; T.browYR += .6; } else L.blinkT = -1; }
    /* small eye darts */
    L.sacc -= dt; if (L.sacc <= 0) { L.sacc = .7 + R() * 1.9; const still = R() < .4; L.sx = still ? 0 : (R() - .5) * .7; L.sy = still ? 0 : (R() - .5) * .45; }
    if (!asleep) { T.lookX += L.sx * L.calm; T.lookY += L.sy * L.calm; }
    /* ear flicks */
    L.ear -= dt; if (L.ear <= 0) { L.ear = 2.2 + R() * 4; L.earSide = R() < .5 ? 'L' : 'R'; this.kick('ear' + L.earSide, (asleep ? 140 : 260)); this.kick('earBend' + L.earSide, -180); }
    /* attention: a scripted look target wins, otherwise follow the child's pointer while calm */
    let g = this.look ? this.look() : null, w = 1;
    if (!g && this.gaze && this.t - this.lookT < 2.6 && L.calm > .6) { g = this.gaze; w = .85; }
    if (g && this.view === 'front' && !asleep) {
      const [x, y] = this.fromStage(g[0], g[1]), dx = clamp((x - 95) / 55, -1, 1), dy = clamp((y - 26) / 45, -1, 1);
      T.lookX = dx * w; T.lookY = dy * w; T.yaw += dx * .85 * w; T.pitch += dy * .7 * w; T.headR += dx * 4.5 * w; T.bend += dx * 2.5 * w;
    }
  }
  render() {
    const v = this.views[this.view], J = this.J;
    for (const k in this.views) this.views[k].root.style.display = k === this.view ? '' : 'none';
    v.draw(J);
    const D = VIEW[this.view], tk = this.turnT > 0 ? 1 - Math.sin(Math.PI * clamp(this.turnT / .22)) * .22 : 1;
    v.root.setAttribute('transform', `translate(${n2(this.x)} ${n2(this.ground - this.air * this.U)})${this.spin ? ` translate(0 ${n2(-55 * this.U)}) rotate(${n2(this.spin)}) translate(0 ${n2(55 * this.U)})` : ''} scale(${n2(this.U * this.dir * tk)} ${this.U}) translate(${-D.fx} ${-D.fy})`);
    if (this.shadow) { const k = clamp(1 - this.air / 70, .35, 1); this.shadow.setAttribute('cx', n2(this.x - 6 * this.dir)); this.shadow.setAttribute('rx', n2(112 * k)); this.shadow.setAttribute('ry', n2(15 * k)); this.shadow.setAttribute('opacity', n2(.38 * k)); }
  }
}
function mulberry(a) { return () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }
