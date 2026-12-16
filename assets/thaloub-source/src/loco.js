/* ===== Locomotion =====
   One continuous controller instead of separate walk / run / jump clips.
   - Speed is a physical quantity (px/s) with limited, smoothed acceleration, so starting, accelerating, braking and
     skidding are the same system seen at different speeds.
   - Everything about the gait is a function of speed: cadence, stride, foot lift, bob, lean, arm swing, ears, tail.
     Walk and run are the two ends of that range, so blending between them has no seam.
   - Feet are stepped, not animated: a planted foot is anchored to a world position and cannot slide; a swinging foot
     flies to a landing spot predicted from the current speed.
   - Jumps are a pipeline (anticipation, take-off, rise / apex / fall poses, impact, recovery) that keeps horizontal
     momentum and hands control back to the gait when he lands. */
const VWALK = 206, VRUN = 440;
const STY = {
  walk:   { vmax: 206, acc: 640, dec: 780, cad: 1,   lift: 1,   bob: 1,   crouch: 0, lean: 0, arm: 1,   hop: 0,   head: 0,  face: 'happy' },
  run:    { vmax: 440, acc: 800, dec: 1000, cad: 1,  lift: 1,   bob: 1,   crouch: 0, lean: 0, arm: 1,   hop: 0,   head: 0,  face: 'excited' },
  skip:   { vmax: 250, acc: 700, dec: 800, cad: .88, lift: 1.5, bob: 1.5, crouch: 0, lean: -1, arm: 1.6, hop: 4.4, head: -3, face: 'joy' },
  sneak:  { vmax: 100, acc: 420, dec: 600, cad: .95, lift: 1.7, bob: .5,  crouch: 7, lean: 9, arm: 0,   hop: 0,   head: -4, face: 'curious' },
  trudge: { vmax: 118, acc: 300, dec: 520, cad: .8,  lift: .45, bob: .5,  crouch: 3, lean: 6, arm: .3,  hop: 0,   head: 11, face: 'sad' }
};
const cadence = s => s <= VWALK ? .85 + .6 * (s / VWALK) : lerp(1.45, 2.3, clamp((s - VWALK) / (VRUN - VWALK), 0, 1.35));
const FEET = { L: 0, R: .5 };
/* smooth curve through keyframes [q, x, y, rot] (Catmull-Rom tangents, non-uniform spacing) */
function keyed(K, q) {
  let i = 0; while (i < K.length - 2 && q > K[i + 1][0]) i++;
  const a = K[i], b = K[i + 1], h = b[0] - a[0], t = clamp((q - a[0]) / h), p = K[i - 1], n = K[i + 2];
  const t2 = t * t, t3 = t2 * t, h00 = 2 * t3 - 3 * t2 + 1, h10 = t3 - 2 * t2 + t, h01 = -2 * t3 + 3 * t2, h11 = t3 - t2, out = [];
  for (let j = 1; j < 4; j++) {
    const ma = p ? (b[j] - p[j]) / (b[0] - p[0]) : (b[j] - a[j]) / h, mb = n ? (n[j] - a[j]) / (n[0] - a[0]) : (b[j] - a[j]) / h;
    out.push(h00 * a[j] + h10 * h * ma + h01 * b[j] + h11 * h * mb);
  }
  return out;
}

class Loco {
  constructor(a) {
    this.a = a; this.v = 0; this.vT = 0; this.acc = 0; this.on = false; this.settling = false; this.w = 0; this.ph = 0; this.goal = null; this.arrived = true;
    this.style = 'walk'; this.hold = 0; this.disabled = false; this.skid = 0; this.peak = 0; this.dustT = 0; this.decOverride = 0;
    this.f = { L: { x: 0, y: 0, r: 0, st: true, ax: 0, sx: 0 }, R: { x: 0, y: 0, r: 0, st: true, ax: 0, sx: 0 } };
    this.arm = {}; this.r = 0; this.state = 'Idle'; this.reach = 0;
  }
  setStyle(n) { if (STY[n]) this.style = n; }
  /* a foot is planted and the body is over or just past it: the moment to push off */
  pushReady() {
    if (!this.on) { this.lead = 'L'; return true; } const d = this.duty || .5;
    for (const k of ['L', 'R']) { const p = (this.ph + FEET[k]) % 1; if (p < d && p / d > .3 && p / d < .85) { this.lead = k === 'L' ? 'R' : 'L'; return true; } }
    return false;
  }
  /* queued jump: crouch into it (standing) or wait for the push-off foot (moving), then launch */
  jumpTick(T, dt) {
    const q = this.jq; if (!q) return; const a = this.a;
    if (a.airborne) { this.jq = null; return; }
    q.t += dt; const k = smooth(0, q.max, q.t);
    if (q.moving) { T.hipY += 4 * k; T.squash -= .06 * k; T.lean += 4 * k; }
    else { T.hipY += 11 * k; T.squash -= .13 * k; T.lean += 8 * k; T.bend += 4 * k; T.armLU = lerp(T.armLU, -34, k); T.armLL = lerp(T.armLL, -16, k); T.armRU = lerp(T.armRU, 34, k); T.armRL = lerp(T.armRL, 16, k); T.headY += 3 * k; }
    if (q.t >= q.max || (q.moving && q.t > .02 && this.pushReady())) { this.jq = null; launchJump(a, q); }
  }
  /* ---- commands ---- */
  drive(dir, gait) { if (gait) this.setStyle(gait); this.goal = null; this.vT = dir * STY[this.style].vmax; }
  stop() { this.goal = null; this.vT = 0; }
  coast(dec) { this.goal = null; this.vT = 0; this.disabled = true; this.decOverride = dec; }
  release() { this.disabled = false; this.decOverride = 0; }
  *halt() { this.stop(); while (this.a.airborne || this.on || Math.abs(this.v) > 1 || this.hold > 0) yield .03; }
  *moveTo(x, gait = 'walk', o = {}) {
    const a = this.a; this.release();
    if (Math.abs(x - a.x) < 6 && !o.pass) return;
    this.setStyle(gait); const dir = Math.sign(x - a.x) || 1;
    if (!(a.view === 'side' && this.on && Math.abs(this.v) > 30) && (a.view !== 'side' || a.dir !== dir)) { a.turn('side', dir); yield .1; }
    this.goal = { x, pass: !!o.pass, vmax: STY[gait].vmax, dir }; this.arrived = false;
    yield () => this.arrived;
  }
  /* ---- gait life cycle ---- */
  begin() {
    const a = this.a, J = a.J, U = a.U; this.on = true; this.settling = false;
    for (const k of ['L', 'R']) { const f = this.f[k]; f.x = J['foot' + k + 'X']; f.y = J['foot' + k + 'Y']; f.r = J['foot' + k + 'R']; f.st = true; f.ax = a.x + f.x * U * a.dir; f.sx = f.x; }
    const d = .62; this.ph = Math.abs(this.v) > 160 ? (this.lead === 'R' ? .515 : .015) : (d - .52 + 1) % 1; /* landing at speed: the lead foot strikes first */
    if (Math.abs(this.v) < 25) { a.kick('squash', -1.1); a.kick('hipY', 55); a.kick('lean', -48); a.kick('headY', 26); a.kick('earBendL', 110); a.kick('earBendR', 110); a.kick('tailCurl', 90); }
  }
  end() {
    const a = this.a; this.on = false; this.settling = false; const k = clamp(this.peak / VRUN, 0, 1.2);
    a.kick('squash', -.9 - 1.1 * k); a.kick('hipY', 30 + 60 * k); a.kick('headY', 18 + 30 * k); a.kick('earBendL', 140 + 160 * k); a.kick('earBendR', 140 + 160 * k);
    a.kick('tailCurl', -90 - 150 * k); a.kick('tail', 40 * k); this.peak = 0;
  }
  touch(s) { const a = this.a; if (a.fx && s > 280) a.fx.dust(a.x - a.dir * 20, a.ground, .2 + (s - 280) / 500); }

  /* ---- per tick: motion, then gait, then targets (springs follow) ---- */
  update(T, dt) {
    const a = this.a, U = a.U, st = STY[this.style];
    let vT = this.vT, dec = this.decOverride || st.dec;
    if (this.hold > 0) { this.hold -= dt; vT = 0; }
    if (this.goal) {
      const g = this.goal, d = g.x - a.x, ad = Math.abs(d), sg = Math.sign(d) || 1;
      if (g.pass) {
        if ((a.x - g.x) * g.dir >= 0) { this.goal = null; this.arrived = true; vT = g.dir * g.vmax; this.vT = vT; }
        else vT = g.dir * g.vmax;
      } else if (ad < 2 && Math.abs(this.v) < 40) { this.goal = null; this.arrived = true; vT = 0; this.vT = 0; }
      else vT = this.v * sg < -20 ? 0 : sg * Math.min(g.vmax, Math.sqrt(2 * .68 * dec * ad), ad * 5);
    }
    if (a.view !== 'side' && vT !== 0 && !a.airborne && this.hold <= 0 && !this.disabled) { a.turn('side', Math.sign(vT)); this.hold = .1; vT = 0; }
    const braking = Math.abs(vT) < Math.abs(this.v) || this.v * vT < 0;
    let lim = braking ? dec : st.acc; if (a.airborne) lim *= .3;
    const diff = vT - this.v, want = clamp(diff / .12, -lim, lim);
    this.acc += (want - this.acc) * (1 - Math.exp(-dt * 12));
    const v0 = this.v; this.v += this.acc * dt; if ((vT - this.v) * (vT - v0) < 0) { this.v = vT; this.acc *= .5; }
    if (this.vT === 0 && !this.goal && Math.abs(this.v) < 1.5) { this.v = 0; this.acc = 0; }
    a.x += this.v * dt;
    const s = Math.abs(this.v); if (s > this.peak) this.peak = s;
    if (s > 6 && a.view === 'side' && Math.sign(this.v) !== a.dir && !a.airborne) a.flipDir(Math.sign(this.v));

    /* gait state */
    const wantOn = !this.disabled && !a.airborne && (this.vT !== 0 || this.goal || s > 2);
    if (a.airborne || this.disabled) { this.on = false; this.settling = false; }
    else if (wantOn && !this.on) this.begin();
    else if (!wantOn && this.on) this.settling = true;
    if (this.on && this.settling && Math.abs(this.f.L.x) < 1.6 && Math.abs(this.f.R.x) < 1.6 && this.f.L.st && this.f.R.st) this.end();
    this.w += ((this.on ? 1 : 0) - this.w) * (1 - Math.exp(-dt * (this.on ? 14 : 9)));
    if (!this.on && this.w < .002) this.w = 0;
    this.state = a.airborne ? 'Airborne' : this.disabled ? 'Free' : !this.on ? 'Idle' : this.settling ? 'Settling' : this.skid > .35 ? 'Skid' : this.acc > 160 ? (s < 120 ? 'Starting' : 'Accelerating') : this.acc < -160 ? 'Braking' : this.r > .5 ? 'Run' : 'Walk';
    if (this.on) this.gait(T, dt, s, st);
    this.jumpTick(T, dt);
    if (!this.on) { this.skid = 0; if (this.bob) for (const k in this.bob) this.bob[k] *= Math.exp(-dt * 10); }
    if (this.disabled && !a.airborne && s > 120 && a.fx) { this.dustT -= dt; if (this.dustT <= 0) { this.dustT = .06; a.fx.dust(a.x, a.ground, .3 + s / 700); } }
    /* arms and feet are written after the springs; remember what they should be */
  }
  gait(T, dt, s, st) {
    const a = this.a, U = a.U, dir = a.dir, acc = this.acc;
    const r = smooth(.88 * VWALK, .86 * VRUN, s); this.r = r;
    /* rk: how much of the Link-style run is mixed in; only the plain walk / run styles get it */
    const rk = (this.style === 'run' || this.style === 'walk') ? r : 0; this.rk = rk;
    /* Link's run is slower and bouncier than a sprint: about 1.8 strides a second with long, punchy steps */
    let c = lerp(cadence(s), lerp(1.45, 1.8, clamp((s - VWALK) / (VRUN - VWALK), 0, 1.2)), rk) * st.cad; if (this.settling) c = Math.max(c, 1.7);
    const d = lerp(.62, lerp(.4, .34, rk), r); this.duty = d; this.ph = (this.ph + c * dt) % 1;
    const tr = s * d / (c * U), xt = tr * lerp(.5, lerp(.64, .6, rk), r), lift = (2.5 + 5.5 * smooth(0, VWALK, s)) * (1 + r) * st.lift, RL = 33 * st.lift;
    /* skid: braking hard at speed throws the feet forward and the weight back */
    const sk = clamp((-acc - 520) / 520) * smooth(140, 330, s); this.skid += (sk - this.skid) * (1 - Math.exp(-dt * 16));
    for (const k of ['L', 'R']) {
      const f = this.f[k], p = (this.ph + FEET[k]) % 1;
      if (p < d) {
        if (!f.st) { f.st = true; f.ax = a.x + f.x * U * dir; this.touch(s); }
        f.x = (f.ax - a.x) / (U * dir);
        if (f.x < -17) { f.x = -17; f.ax = a.x - 17 * U * dir; }
        const u = p / d, th = lerp(-8, 0, smooth(0, .3, u)) + 24 * smooth(.62, 1, u);
        f.r = th; f.y = -12 * Math.sin(Math.max(0, th) * RAD);
      } else {
        if (f.st) { f.st = false; f.sx = f.x; }
        const q = (p - d) / (1 - d), e = q * q * (3 - 2 * q);
        f.x = lerp(f.sx, xt, e); f.y = -lift * Math.sin(Math.PI * Math.pow(q, .8));
        f.r = 24 * (1 - smooth(0, .5, q)) - 14 * smooth(.55, 1, q) + r * 26 * Math.sin(Math.PI * clamp(q * 1.6, 0, 1)) * (1 - q);
        if (rk > 0) {
          /* athletic swing: heel kicks up behind, knee drives through high, foot reaches forward and strikes heel first */
          /* from the reference: the boot flicks up behind until it is almost level (heel to seat), then the knee punches
             forward and up, and the foot drops under the body rather than reaching far out */
          const K = [[0, f.sx, 0, 30], [.24, f.sx - 9, -RL * .9, 104], [.4, lerp(f.sx, xt, .12) - 9, -RL, 100], [.64, lerp(f.sx, xt, .62) + 6, -RL * .72, 16], [.85, xt + 2, -RL * .26, -10], [1, xt, 0, -6]];
          const [kx, ky, kr] = keyed(K, q);
          f.x = lerp(f.x, kx, rk); f.y = lerp(f.y, ky, rk); f.r = lerp(f.r, kr, rk);
        }
      }
    }
    const kk = this.skid;
    this.dustT -= dt; if (kk > .3 && this.dustT <= 0 && a.fx) { this.dustT = .07; a.fx.dust(a.x + a.dir * 16, a.ground, .3 + kk * .5); }
    /* body */
    const sc = smooth(0, 50, s), c4 = Math.cos(4 * Math.PI * (this.ph - lerp(.31, .45, r))), c2 = Math.cos(2 * Math.PI * this.ph), s2 = Math.sin(2 * Math.PI * this.ph);
    const A = lerp(1.4, lerp(3.4, 4.6, rk), r) * st.bob * sc, off = lerp(1.4, 3.8, r) * sc;
    const hop = st.hop ? -st.hop * Math.abs(Math.sin(2 * Math.PI * (this.ph - .1))) * sc : 0;
    const lean = lerp(2.5, lerp(15, 13, rk), r) * sc + st.lean * (.3 + .7 * sc) + clamp(acc * .0055, -14, 16) - kk * 22;
    const bend = lean * .3 + s2 * (1 + 2.2 * r) * sc * st.bob;
    const mix = (k, v) => { T[k] = lerp(T[k], v, this.w); };
    /* the stride bob is faster than the hip spring can follow, so for the athletic run it is added after the springs
       (in direct) and lands exactly on the beat: lowest at mid-stance, highest in the flight between strides */
    const bobY = -A * c4, bobS = c4 * (.015 + lerp(.03, .045, rk) * r) * sc * st.bob;
    this.bob = { hipY: bobY * rk * this.w, squash: bobS * rk * this.w };
    mix('hipY', off + st.crouch * (.4 + .6 * sc) + bobY * (1 - rk) + hop + kk * 6); mix('squash', bobS * (1 - rk) - kk * .05);
    mix('lean', lean); mix('bend', bend); mix('shR', 14 * rk * sc); /* near shoulder moves to mid-body so the near arm can really swing */
    mix('headR', -(lean + bend) * .78 + st.head + Math.sin(4 * Math.PI * this.ph - .9) * (1 + 1.4 * r) * sc);
    mix('headY', .6 * c4 * sc * st.bob); mix('pitch', r * -.15 + (st.head > 5 ? .5 : 0)); mix('yaw', 0);
    mix('lookX', .3 + .5 * r); mix('lookY', st.head > 5 ? .6 : 0);
    const eb = (3 + 15 * smooth(0, VRUN, s)) * (1 - .6 * clamp(-acc / 900, 0, 1));
    mix('earL', -eb); mix('earR', eb);
    mix('tail', -(4 + 14 * r) + clamp(-acc * .012, -12, 22) + kk * 20); mix('tailCurl', Math.sin(2 * Math.PI * this.ph - 1) * (4 + 10 * r) * sc);
    const face = FACE[st.face]; if (face && !a.faceLayer && !this.noFace) for (const k in face) mix(k, face[k]);
    if (st.face === 'excited' && !this.noFace) mix('jaw', lerp(.35 + .25 * Math.sin(2 * Math.PI * this.ph * 2), .32 + .08 * c4, rk));
    /* arms: opposite to the leg on the same side, forearm lagging the upper arm */
    const As = lerp(24, 52, r) * st.arm * sc, b0 = 8 + 20 * r + (this.style === 'skip' ? 30 : 0), el = lerp(12, 75, r) + (this.style === 'skip' ? 30 : 0);
    let fuL, flL, fuR, flR;
    if (this.style === 'sneak') { fuL = 38 + c2 * 3; flL = 118; fuR = 34 - c2 * 3; flR = 112; }
    else {
      fuL = b0 - As * c2; flL = fuL + el + As * .5 * Math.cos(2 * Math.PI * (this.ph - .07)) * -1 + As * .3;
      fuR = b0 + As * c2; flR = fuR + el - As * .5 * Math.cos(2 * Math.PI * (this.ph - .07)) * -1 + As * .3;
    }
    if (rk > 0) {
      /* Link-style pump: compact arc from the shoulder, elbows bent, forearm trailing slightly; the forward paw stops at
         chest height instead of swinging up over the face */
      const cA = Math.cos(2 * Math.PI * (this.ph - .03)), cF = Math.cos(2 * Math.PI * (this.ph - .09)), k = rk * sc;
      /* from the reference: fists punch forward to chest height with the forearm nearly level, the back arm swings well
         behind the hip with the elbow still bent */
      const uL = 4 - 64 * cA, lL = uL + 52 + 16 * cF, uR = 4 + 64 * cA, lR = uR + 52 - 16 * cF;
      fuL = lerp(fuL, uL, k); flL = lerp(flL, lL, k); fuR = lerp(fuR, uR, k); flR = lerp(flR, lR, k);
    }
    fuL += kk * 70; fuR += kk * 70; flL += kk * 50; flR += kk * 50;
    this.arm = { armLU: fuL, armLL: flL, armRU: -fuR, armRL: -flR, armLH: -As * .25 * c2, armRH: As * .25 * c2, armLS: 0, armRS: 0 };
    this.feet = { footLX: this.f.L.x, footLY: this.f.L.y, footLR: this.f.L.r, footRX: this.f.R.x, footRY: this.f.R.y, footRR: this.f.R.r };
    if (kk > .05) for (const k of ['L', 'R']) { this.feet['foot' + k + 'X'] = lerp(this.feet['foot' + k + 'X'], 10 + (k === 'R' ? -4 : 0), kk); this.feet['foot' + k + 'Y'] = lerp(this.feet['foot' + k + 'Y'], 0, kk); this.feet['foot' + k + 'R'] = lerp(this.feet['foot' + k + 'R'], -16, kk); }
  }
  /* after the springs: planted feet and swinging arms are written directly, and the springs are re-seeded from them
     so that handing control back (take-off, stopping) never pops */
  direct(J, air) {
    if (this.bob) for (const k in this.bob) J[k] += this.bob[k];
    if (air || this.w <= 0 || !this.feet) return;
    const a = this.a, w = this.w;
    for (const o of [this.feet, this.arm]) for (const k in o) { J[k] = lerp(J[k], o[k], w); a.ch[k].x = J[k]; a.ch[k].v = 0; }
  }
}

/* ---- scripts call this; same name and meaning as before ---- */
function* walkTo(a, x, style = 'walk', o = {}) {
  if (Math.abs(x - a.x) < 8 && !o.pass) return;
  a.loco.noFace = !!o.keepFace; yield* a.loco.moveTo(x, style, o);
  if (o.pass) return;
  yield () => !a.loco.on; if (!o.keepSide) { a.turn('front'); yield .18; }
}

/* ===== Jumping ===== */
const armsF = (u, l = u) => ({ armLU: u, armLL: l, armRU: u, armRL: l });
const armsS = (u, l = u, u2 = u, l2 = l) => ({ armLU: u, armLL: l, armRU: -u2, armRL: -l2 });
const legsF = (out, up, rot = 0) => ({ footLX: out, footRX: -out, footLY: up, footRY: up, footLR: rot, footRR: -rot });
const legsS = (fx, fy, fr, bx, by, br) => ({ footLX: fx, footLY: fy, footLR: fr, footRX: bx, footRY: by, footRR: br });
/* each style: gravity (up / down), hang time at the apex, and pose sets for the front and side views */
const JUMPS = {
  hop: { label: 'Happy hop', view: 'front', h: 22, gUp: 600, gDown: 850, hang: 40, tAnt: .17, tLand: .22, face: 'joy', landK: 1,
    F: { crouch: { ...FACE.determined, squash: -.1, hipY: 9, headY: 2, tail: -14, ...armsF(6, -10) },
      rise: { squash: .07, hipY: -2, headR: -4, tail: 20, tailCurl: 20, ...armsF(122, 165), ...legsF(3, -5, 8) },
      apex: { squash: .02, headR: 4, tail: 10, ...armsF(100, 120), ...legsF(6, -13, 0) },
      fall: { squash: .04, headR: 0, tail: 26, tailCurl: -10, ...armsF(62, 84), ...legsF(3, -3, -8) },
      land: { squash: -.13, hipY: 11, headY: 3, ...armsF(38, 30), ...legsF(0, 0, 0) } },
    S: { crouch: { ...FACE.determined, squash: -.1, hipY: 9, lean: 9, bend: 4, ...armsS(-30, -20) },
      rise: { squash: .07, lean: 4, ...armsS(125, 158), ...legsS(7, -4, 12, -9, -10, 22) },
      apex: { squash: .02, lean: 2, ...armsS(85, 100), ...legsS(7, -13, 8, -2, -12, 12) },
      fall: { squash: .04, lean: 2, ...armsS(55, 70), ...legsS(8, -3, -8, -4, -4, -4) },
      land: { squash: -.13, hipY: 11, lean: 8, ...armsS(10, 0) } } },
  big: { label: 'Big jump', view: 'front', h: 36, gUp: 650, gDown: 950, hang: 45, tAnt: .3, tLand: .42, face: 'excited', landK: 1.4,
    F: { crouch: { ...FACE.determined, squash: -.17, hipY: 15, headY: 4, bend: 0, tail: -22, earL: 22, earR: 22, ...armsF(-4, -26) },
      rise: { squash: .12, hipY: -3, headR: -6, tail: 30, tailCurl: 30, ...armsF(172, 182), ...legsF(2, -7, 14) },
      apex: { squash: .04, tail: 18, tailCurl: 24, ...armsF(150, 168), ...legsF(8, -16, 0) },
      fall: { squash: .08, tail: 34, tailCurl: -14, earL: -16, earR: -16, ...armsF(108, 125), ...legsF(4, -2, -10) },
      land: { squash: -.2, hipY: 15, headY: 5, ...armsF(28, 10) } },
    S: { crouch: { ...FACE.determined, squash: -.17, hipY: 15, lean: 13, bend: 6, ...armsS(-42, -30) },
      rise: { squash: .12, lean: 6, ...armsS(170, 180), ...legsS(7, -5, 14, -11, -12, 26) },
      apex: { squash: .04, ...armsS(140, 160), ...legsS(8, -16, 8, -3, -15, 12) },
      fall: { squash: .08, lean: 3, ...armsS(100, 120), ...legsS(9, -3, -10, -5, -5, -4) },
      land: { squash: -.2, hipY: 15, lean: 12, ...armsS(14, 0) } } },
  star: { label: 'Star jump', view: 'front', h: 30, gUp: 600, gDown: 850, hang: 45, tAnt: .2, tLand: .3, face: 'joy', landK: 1.1,
    F: { crouch: { ...FACE.excited, squash: -.12, hipY: 10, headY: 2, ...armsF(0, -14) },
      rise: { squash: .08, hipY: -2, headR: -5, tail: 28, ...armsF(150, 168), ...legsF(10, -5, 10) },
      apex: { squash: .03, headR: 5, tail: 20, tailCurl: 26, ...armsF(128, 138), ...legsF(14, -9, 14) },
      fall: { squash: .05, tail: 30, ...armsF(122, 135), ...legsF(13, -6, 10) },
      land: { squash: -.15, hipY: 12, ...armsF(60, 40) } },
    S: { crouch: { ...FACE.excited, squash: -.12, hipY: 10, lean: 8, ...armsS(-20, -14) },
      rise: { squash: .08, lean: 3, ...armsS(150, 168, 130, 150), ...legsS(10, -5, 10, -12, -9, 20) },
      apex: { squash: .03, ...armsS(130, 140, 120, 130), ...legsS(12, -9, 10, -12, -9, 12) },
      fall: { squash: .05, ...armsS(120, 130, 110, 120), ...legsS(11, -6, 8, -9, -6, 8) },
      land: { squash: -.15, hipY: 12, lean: 6, ...armsS(30, 20) } } },
  scared: { label: 'Startled jump', view: 'front', h: 20, gUp: 850, gDown: 700, hang: 30, tAnt: .04, tLand: .5, face: 'surprised', landK: 1.2,
    F: { crouch: { ...FACE.surprised, squash: -.05, hipY: 4, ...armsF(30, 90) },
      rise: { squash: .1, hipY: -3, headR: -9, tail: 40, tailCurl: 26, fluff: .35, earL: -12, earR: -12, ...armsF(142, 100), ...legsF(5, -9, 18) },
      apex: { squash: .02, headR: -4, tail: 34, fluff: .35, ...armsF(128, 92), ...legsF(7, -15, 0) },
      fall: { squash: .03, tail: 36, fluff: .3, ...armsF(122, 88), ...legsF(5, -9, -4) },
      land: { squash: -.12, hipY: 12, headY: 2, headR: 8, fluff: .3, ...armsF(86, 52) } },
    S: { crouch: { ...FACE.surprised, squash: -.05, hipY: 4, lean: -6, ...armsS(30, 90) },
      rise: { squash: .1, lean: -6, ...armsS(132, 100), ...legsS(5, -10, 18, -8, -11, 22) },
      apex: { squash: .02, lean: -8, ...armsS(120, 92), ...legsS(6, -15, 6, -4, -14, 6) },
      fall: { squash: .03, lean: -4, ...armsS(112, 88), ...legsS(7, -9, 0, -3, -8, 0) },
      land: { squash: -.12, hipY: 12, lean: 4, ...armsS(80, 50) } } },
  flip: { label: 'Front flip', view: 'side', h: 58, gUp: 650, gDown: 800, hang: 20, tAnt: .26, tLand: .4, face: 'joy', flip: 1, landK: 1.3,
    F: null,
    S: { crouch: { ...FACE.determined, squash: -.17, hipY: 15, lean: 14, bend: 6, tail: -18, ...armsS(-48, -34) },
      rise: { squash: .1, lean: 6, tail: 14, ...armsS(165, 175), ...legsS(7, -5, 14, -11, -12, 26) },
      apex: { squash: -.08, lean: 6, bend: 12, tail: 20, ...armsS(55, 150), ...legsS(11, -17, 0, 9, -17, 0) },
      fall: { squash: -.04, lean: 4, bend: 8, ...armsS(60, 150), ...legsS(10, -15, 0, 8, -15, 0) },
      land: { squash: -.2, hipY: 15, lean: 10, ...armsS(120, 100, 40, 20) } } },
  /* Link-style running jump: push off a planted foot, lead knee tucked high, trail leg kicked back, arms in opposition,
     then the lead leg reaches for the ground and he lands straight back into stride */
  runleap: { label: 'Running leap', view: 'side', h: 30, gUp: 820, gDown: 1100, hang: 70, tAnt: .1, tLand: .12, face: 'excited', landK: .9,
    F: null,
    S: { crouch: { squash: -.08, hipY: 7, lean: 14, ...armsS(-30, -10) },
      rise: { squash: .08, lean: 17, bend: 3, headR: -4, tail: -16, tailCurl: -24, earL: -10, earR: -10, ...armsS(-44, -14, 104, 150), ...legsS(14, -20, -6, -18, -10, 58) },
      apex: { squash: .03, lean: 13, bend: 1, tail: -8, tailCurl: -8, ...armsS(-26, 10, 88, 136), ...legsS(16, -18, -12, -17, -20, 86) },
      fall: { squash: .05, lean: 10, headR: 3, tail: 6, tailCurl: 16, earL: -18, earR: -18, ...armsS(20, 58, 64, 108), ...legsS(15, -5, -14, -6, -14, 46) },
      land: { squash: -.1, hipY: 8, lean: 14, ...armsS(40, 40) } } }
};
/* the pose for the current moment of a jump: blend rise / apex / fall by vertical velocity */
function airPose(a, T) {
  const st = a.airStyle, P = st[a.airView === 'side' ? 'S' : 'F'] || st.S, u = clamp(a.vy / a.vy0, -1.3, 1);
  const wr = smooth(.1, .62, u), wf = smooth(.1, .62, -u), wa = Math.max(0, 1 - wr - wf);
  const keys = new Set([...Object.keys(P.rise), ...Object.keys(P.apex), ...Object.keys(P.fall)]);
  const v = {}; for (const k of keys) { const b = T[k] ?? CH[k][0]; v[k] = wr * (P.rise[k] ?? b) + wa * (P.apex[k] ?? b) + wf * (P.fall[k] ?? b); }
  /* poses are authored with the L leg leading; pushing off the other foot mirrors legs and arms */
  if (a.airView === 'side' && a.loco.lead === 'R') for (const k of Object.keys(v)) {
    const m = /^(foot|arm)([LR])(.*)$/.exec(k); if (!m) continue; const o = m[1] + (m[2] === 'L' ? 'R' : 'L') + m[3];
    if (!(o in v)) continue; if (m[2] === 'R') continue; const x = v[k], y = v[o];
    if (m[1] === 'arm') { v[k] = -y; v[o] = -x; } else { v[k] = y; v[o] = x; }
  }
  Object.assign(T, v);
  if (a.flip) { const k = clamp(a.airT / (a.airTotal * .92)); a.spin = a.flip * 360 * k * k * (3 - 2 * k); }
}
function* leap(a, o = {}) {
  const st = JUMPS[o.style || 'hop'], lo = a.loco, moving = !a.airborne && Math.abs(lo.v) > 70 && lo.on;
  let view = moving ? 'side' : (o.view || st.view); if (!st.F) view = 'side'; lo.lead = 'L';
  if (!moving) { if (view === 'side' && a.view !== 'side') { a.turn('side', o.dir || 1); yield .16; } else if (view === 'front' && a.view !== 'front') { yield* lo.halt(); a.turn('front'); yield .16; } }
  const P = st[view === 'side' ? 'S' : 'F'];
  if (!moving) { a.set({ ...P.crouch }, 1.35); yield st.tAnt; }
  else { let tw = 0; yield () => (tw += STEP) > .16 || lo.pushReady(); a.kick('squash', -1.2); a.kick('hipY', 50); a.kick('lean', 24); yield .035; }
  a.set({ ...FACE[st.face] }, 1);
  a.kick('squash', 2.4); a.kick('headY', -45); a.kick('earBendL', -260); a.kick('earBendR', -260); a.kick('tailCurl', 160);
  a.jump(st.h * (o.hs || 1), { gUp: st.gUp, gDown: st.gDown, hang: st.hang, style: st, view, flip: (st.flip || 0) * (a.dir || 1) });
  if (a.fx && !moving) a.fx.dust(a.x, a.ground, .35);
  yield .08; yield () => !a.airborne;
  a.airStyle = null; a.spin = 0;
  if (moving || (lo.vT !== 0 || lo.goal)) { a.set({}); return; }
  a.set({ ...P.land }, 1.5); yield st.tLand; a.set({ ...FACE.happy }, 1); yield .22;
}

/* usable horizontal range on the current stage, so demos fit phones and desktops */
const stageSpan = a => [150 + (a.edge || 0), 860 - (a.edge || 0)];

/* jump for drive mode: same styles and physics as the scripted jumps. Standing, he dips first; running, he takes off
   from whichever foot is planted next (never mid-swing), so the push always comes from the ground */
function quickJump(a, name = 'hop') {
  const lo = a.loco; if (a.airborne || lo.jq) return;
  const moving = lo.on && Math.abs(lo.v) > 70;
  lo.lead = 'L'; lo.jq = { name, moving, t: 0, max: moving ? .16 : .1 };
  if (!moving) a.set({ ...FACE.determined }, 1.3);
}
function launchJump(a, q) {
  const st = JUMPS[q.name], view = 'side';
  a.set({ ...FACE[st.face] }, 1);
  a.kick('squash', 2.4); a.kick('headY', -45); a.kick('earBendL', -260); a.kick('earBendR', -260); a.kick('tailCurl', 160);
  a.jump(st.h * (q.moving ? .9 : 1), { gUp: st.gUp, gDown: st.gDown, hang: st.hang, style: st, view, flip: (st.flip || 0) * (a.dir || 1) });
  if (a.fx) a.fx.dust(a.x - a.dir * 8, a.ground, q.moving ? .3 : .35);
}
