/* ===== Thaloub rig: turns a flat set of channel values into SVG. No timing or behaviour in here. =====
   Same artwork and joint positions as the original; what changed is HOW it deforms:
   torso and tail bend along their length, arms and legs are single flexible curves with planted feet,
   the head is skinned into the neck, and the face has real lids, pupils, brows and an opening mouth. */
const RAD = Math.PI / 180;
const clamp = (v, a = 0, b = 1) => v < a ? a : v > b ? b : v;
const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const lerp = (a, b, t) => a + (b - a) * t;
const rot = (x, y, cx, cy, deg) => { const c = Math.cos(deg * RAD), s = Math.sin(deg * RAD), dx = x - cx, dy = y - cy; return [cx + dx * c - dy * s, cy + dx * s + dy * c]; };
const n2 = v => Math.round(v * 100) / 100;

/* Joint data. L = the limb on screen-right in the rest pose (same naming as the original). */
const VIEW = {
  front: {
    fx: 94, fy: 150, cx: 93, neck: [94.5, 48], earL: [104, 14], earR: [78.5, 20], tailRoot: [78, 101], mc: 96.5,
    spine: [[79, 101.5], [62, 105.5], [41, 103], [22, 89], [10, 67], [5.5, 37]],
    arm: { L: { s: [111, 48.5], e: [121, 66], w: [130, 81] }, R: { s: [75.5, 49], e: [65.5, 66], w: [55, 82] } },
    leg: { L: { h: [99.1, 104.8], a: [99.5, 146.5], bow: 1 }, R: { h: [89.1, 104.8], a: [89, 146.5], bow: -1 } },
    lip: [[87.3, 35.9], [89.6, 40], [94, 42.4], [99, 43.4], [104.2, 42.2]], mouthSpan: [85.5, 107],
    eye: { R: { cx: 82.9, cy: 23.7, w: 6.9, h: 6.9, in: 1 }, L: { cx: 107.3, cy: 23.7, w: 6.8, h: 6.9, in: -1 } },
    brow: { R: [84.5, 12.6], L: [106.2, 13] }
  },
  side: {
    fx: 108, fy: 150, cx: 101.5, neck: [105, 49], earL: [111.5, 14], earR: [91, 19], tailRoot: [83, 102], mc: 118,
    spine: [[83, 102.5], [64, 107], [42, 104.5], [22, 90.5], [10, 68.5], [5.5, 38.5]],
    arm: { L: { s: [116.3, 51], e: [123.2, 69.5], w: [130.5, 88] }, R: { s: [85, 52], e: [76, 68.5], w: [67.5, 86] } },
    leg: { L: { h: [106, 105.6], a: [106.4, 147.5], bow: 1 }, R: { h: [98.2, 105.6], a: [98.2, 148.5], bow: 1 } },
    lip: [[108.6, 36.9], [110.6, 40.8], [115.4, 44], [119.8, 45.3], [123.5, 45.6]], mouthSpan: [107, 127],
    eye: { R: { cx: 105.3, cy: 25.4, w: 6.8, h: 7.2, in: 1 }, L: { cx: 124, cy: 25, w: 4.4, h: 5.6, in: -1 } },
    brow: { R: [106.5, 14.6], L: [123.8, 15.2] }
  }
};
for (const v of Object.values(VIEW)) for (const a of Object.values(v.arm)) {
  a.l1 = Math.hypot(a.e[0] - a.s[0], a.e[1] - a.s[1]); a.l2 = Math.hypot(a.w[0] - a.e[0], a.w[1] - a.e[1]);
  a.rest = Math.atan2(a.w[1] - a.e[1], a.w[0] - a.e[0]) / RAD;
}
/* arm angle convention: 0 = hanging, 90 = straight out, 180 = up. sg = +1 for L, -1 for R */
const toScreen = (sg, a) => sg > 0 ? 90 - a : 90 + a;
function armIK(view, side, tx, ty) {
  const A = VIEW[view].arm[side], sg = side === 'L' ? 1 : -1, [sx, sy] = A.s;
  const dx = tx - sx, dy = ty - sy, d = clamp(Math.hypot(dx, dy), Math.abs(A.l1 - A.l2) + .5, A.l1 + A.l2 - .05);
  const a0 = Math.atan2(dy, dx), bend = Math.acos(clamp((A.l1 * A.l1 + d * d - A.l2 * A.l2) / (2 * A.l1 * d), -1, 1));
  let best;
  for (const k of [1, -1]) { const u = a0 + k * bend, ex = sx + A.l1 * Math.cos(u), ey = sy + A.l1 * Math.sin(u), score = ey * 1 + sg * ex * .45; if (!best || score > best.score) best = { score, u, ex, ey }; }
  const wx = sx + Math.cos(a0) * d, wy = sy + Math.sin(a0) * d;
  const wrap = s => { let a = sg > 0 ? 90 - s : s - 90; while (a > 240) a -= 360; while (a <= -120) a += 360; return a; };
  return { u: wrap(best.u / RAD), l: wrap(Math.atan2(wy - best.ey, wx - best.ex) / RAD) };
}

/* ---- path warping ---- */
function parse(d) { const out = []; d.replace(/([MCLZ])([^MCLZ]*)/g, (_, c, r) => { out.push([c, (r.match(/-?\d*\.?\d+/g) || []).map(Number)]); }); return out; }
function write(cmds, fn) {
  let s = '';
  for (const [c, v] of cmds) { s += c; for (let i = 0; i < v.length; i += 2) { const p = fn(v[i], v[i + 1], i, c); s += n2(p[0]) + ' ' + n2(p[1]) + ' '; } }
  return s;
}

const NS = 'http://www.w3.org/2000/svg';
const el = (tag, attrs = {}, parent) => { const e = document.createElementNS(NS, tag); for (const k in attrs) e.setAttribute(k, attrs[k]); if (parent) parent.appendChild(e); return e; };
let UID = 0;

class FoxView {
  constructor(name, parent) {
    const D = this.D = VIEW[name], A = this.A = ART[name]; this.name = name;
    const uid = this.uid = 'fx' + (++UID);
    const root = this.root = el('g', { class: 'view' }, parent);
    const defs = el('defs', {}, root);
    const g = n => el('g', { 'data-part': n }, root);
    const paths = (list, host) => list.map(e => ({ cmds: parse(e[0]), node: el('path', { d: e[0], fill: e[1], 'fill-rule': 'evenodd', stroke: e[2] || 'none', 'stroke-width': e[3] || 0 }, host) }));
    const limb = host => ({
      line: el('path', { fill: 'none', stroke: '#d23834', 'stroke-width': 5.9, 'stroke-linecap': 'butt' }, host),
      fill: el('path', { fill: 'none', stroke: '#ff6844', 'stroke-width': 4.95, 'stroke-linecap': 'round' }, host)
    });
    const arm = side => { const host = g('arm' + side); const o = { host, ...limb(host) }; o.hand = el('g', {}, host); paths(A['hand' + side] || [], o.hand); return o; };

    this.tailG = g('tail'); this.tail = paths(A.tail, this.tailG);
    this.armL = arm('L');
    this.body = paths(A.body, g('body'));
    /* the original body outline closes with a dome hidden under the head: drop that stroke so it can never peek out */
    const bodyCmds = this.body[0].cmds; this.body[0].node.setAttribute('stroke', 'none');
    this.bodyLine = { cmds: bodyCmds.slice(0, -2), node: el('path', { fill: 'none', stroke: '#d23834', 'stroke-width': .85 }, this.body[0].node.parentNode) };
    this.legs = {};
    for (const s of ['R', 'L']) { const host = g('leg' + s); const o = { ...limb(host) }; o.foot = el('g', {}, host); paths(A['foot' + s], o.foot); this.legs[s] = o; }
    this.ears = { L: paths(A.earL, g('earL')), R: paths(A.earR, g('earR')) };
    const headG = g('head'); this.head = paths([A.headFill, A.headLine], headG);
    this.face = g('face');
    this.cheek = {};
    for (const s of ['R', 'L']) {
      const c = el('g', {}, this.face); paths(A['cheek' + s], c);
      const bb = bounds(A['cheek' + s][0][0]);
      const blush = el('ellipse', { cx: (bb[0] + bb[2]) / 2, cy: (bb[1] + bb[3]) / 2, rx: (bb[2] - bb[0]) * .52, ry: 3.1, fill: '#ff3f6c', opacity: 0 }, c);
      this.cheek[s] = { g: c, blush };
    }
    this.brow = {}; for (const s of ['R', 'L']) { const b = el('g', {}, this.face); paths([A['brow' + s]], b); this.brow[s] = b; }
    this.eye = {};
    for (const s of ['R', 'L']) {
      const E = A['eye' + s], G = D.eye[s], host = el('g', {}, this.face);
      paths([E.socket, E.rim, E.white], host);
      const clip = (id, d) => { const c = el('clipPath', { id }, defs); el('path', { d }, c); return `url(#${id})`; };
      const inner = el('g', { 'clip-path': clip(uid + 'w' + s, E.white[0]) }, host);
      const ell = (q, f) => el('ellipse', { cx: q[0], cy: q[1], rx: q[2], ry: q[3] || q[2], fill: f }, inner);
      const o = { host, iris: ell(E.iris, '#6d2c31'), pupil: ell(E.pupil, '#2b2225'), glint: ell(E.glint, '#fff'), glint2: ell([E.iris[0] - E.iris[2] * .45, E.iris[1] + E.iris[3] * .45, E.glint[2] * .45], '#fff'), E };
      const lids = el('g', { 'clip-path': clip(uid + 'r' + s, E.socket[0]) }, host);
      o.upper = el('path', { fill: '#f55e3c', stroke: '#2b2225', 'stroke-width': 1.1 }, lids);
      o.lower = el('path', { fill: '#f55e3c', stroke: '#8d2c27', 'stroke-width': .9 }, lids);
      o.shut = el('g', { opacity: 0 }, host);
      el('path', { d: E.socket[0], fill: '#f55e3c' }, o.shut);
      o.arc = el('path', { fill: 'none', stroke: '#2b2225', 'stroke-width': 1.7, 'stroke-linecap': 'round' }, o.shut);
      this.eye[s] = o;
    }
    const mouthG = this.mouthG = el('g', {}, this.face), M = A.mouth;
    const sub = () => el('g', {}, mouthG);
    this.m = { ring: paths([M.ring], sub()), top: paths(M.top, sub()), muzzle: paths(M.muzzle, sub()) };
    const inG = sub();
    const mc = el('clipPath', { id: uid + 'm' }, defs); this.mouthClip = el('path', {}, mc);
    this.inside = el('path', { fill: '#6d1f2a', stroke: '#8d2c27', 'stroke-width': .7, 'stroke-linejoin': 'round' }, inG);
    this.tongue = el('ellipse', { fill: '#ff6f72', 'clip-path': `url(#${uid}m)` }, inG);
    this.teethG = sub(); this.m.teeth = paths(M.teeth, this.teethG);
    this.m.lip = paths(M.lip, sub());
    this.whisk = { R: sub(), L: sub() }; paths(M.whiskR, this.whisk.R); paths(M.whiskL, this.whisk.L);
    if (M.line) paths(M.line, sub());
    this.noseG = sub(); paths(M.nose, this.noseG);
    this.armR = arm('R');
    /* paint brush prop, held by the L paw */
    const w = D.arm.L.w; this.brush = el('g', { opacity: 0 }, this.armL.hand);
    el('path', { d: `M${w[0] + 3} ${w[1]} l10 16`, stroke: '#9A6A32', 'stroke-width': 2.6, 'stroke-linecap': 'round' }, this.brush);
    el('path', { d: `M${w[0] + 12} ${w[1] + 14} q4 1 5 6 q-6 1 -8 -3z`, fill: '#FF5B9A' }, this.brush);

    /* tail skin weights, computed once: arclength position and nearest spine point of every control point */
    const sp = D.spine, len = [0]; for (let i = 1; i < sp.length; i++) len[i] = len[i - 1] + Math.hypot(sp[i][0] - sp[i - 1][0], sp[i][1] - sp[i - 1][1]);
    const total = len[len.length - 1];
    const at = s => { let i = 1; while (i < sp.length - 1 && len[i] < s * total) i++; const t = clamp((s * total - len[i - 1]) / (len[i] - len[i - 1])); return [lerp(sp[i - 1][0], sp[i][0], t), lerp(sp[i - 1][1], sp[i][1], t)]; };
    this.joints = [0, .24, .48, .72].map(at); this.jointS = [0, .24, .48, .72];
    const samples = Array.from({ length: 81 }, (_, i) => ({ s: i / 80, p: at(i / 80) }));
    for (const part of this.tail) part.w = part.cmds.map(([, v]) => { const r = []; for (let i = 0; i < v.length; i += 2) { let b, bd = 1e9; for (const q of samples) { const d = (v[i] - q.p[0]) ** 2 + (v[i + 1] - q.p[1]) ** 2; if (d < bd) { bd = d; b = q; } } r.push(b); } return r; });
    this.front = { L: false, R: true };
  }

  /* torso deformation shared by body, neck, shoulders, hips and tail root */
  torso(J) {
    const D = this.D, cx = D.cx, P = 104;
    return (x, y) => {
      const bump = Math.max(0, 1 - ((y - 78) / 30) ** 2);
      x = cx + (x - cx) * (1 + J.breath * .05 * bump) * (1 - J.squash * .65);
      y = P + (y - P) * (1 + J.squash);
      const h = clamp((P - y) / 60, 0, 1.4);
      const p = rot(x, y, cx, P, J.lean + J.bend * h);
      return [p[0] + J.hipX, p[1] + J.hipY];
    };
  }

  draw(J) {
    const D = this.D, T = this.torso(J);
    /* body */
    for (const p of this.body) p.node.setAttribute('d', write(p.cmds, (x, y) => T(y < 47 ? D.cx + (x - D.cx) * .9 : x, y)));
    this.bodyLine.node.setAttribute('d', write(this.bodyLine.cmds, T));

    /* head transform */
    const N = D.neck, N2 = T(N[0], N[1]), torsoA = J.lean + J.bend * clamp((104 - N[1]) / 60, 0, 1.4);
    const ha = torsoA + J.headR, hsx = 1 - J.headQ * .6, hsy = 1 + J.headQ;
    const ox = N2[0] + J.headX, oy = N2[1] + J.headY, c = Math.cos(ha * RAD), s = Math.sin(ha * RAD);
    const H = (x, y) => { const dx = (x - N[0]) * hsx, dy = (y - N[1]) * hsy; return [ox + dx * c - dy * s, oy + dx * s + dy * c]; };
    const hm = [c * hsx, s * hsx, -s * hsy, c * hsy]; const o0 = H(0, 0);
    const headMat = `matrix(${hm[0]} ${hm[1]} ${hm[2]} ${hm[3]} ${o0[0]} ${o0[1]})`;
    this.H = H;
    const yaw = J.yaw, pit = J.pitch;
    for (const p of this.head) p.node.setAttribute('d', write(p.cmds, (x, y) => {
      const w = smooth(34, 50, y), top = 1 - smooth(8, 46, y);
      const a = H(x + yaw * 1.1 * (1 - w), y + pit * .9 * (1 - w) + pit * top * .4), b = T(x, y);
      return [lerp(a[0], b[0], w), lerp(a[1], b[1], w)];
    }));
    this.face.setAttribute('transform', headMat);
    const shift = (kx, ky) => `translate(${n2(yaw * kx)} ${n2(pit * ky)})`;

    /* ears: rotate at the base and bend toward the tip */
    for (const k of ['L', 'R']) {
      const sg = k === 'L' ? 1 : -1, P = D['ear' + k], r = J['ear' + k] * sg, b = J['earBend' + k] * sg, perk = J['perk' + k];
      for (const part of this.ears[k]) part.node.setAttribute('d', write(part.cmds, (x, y) => {
        const t = clamp(Math.hypot(x - P[0], y - P[1]) / 17);
        const q = rot(P[0] + (x - P[0]) * (1 + perk * .12 * t), P[1] + (y - P[1]) * (1 + perk * .2 * t), P[0], P[1], r + b * t * t);
        return H(q[0] - yaw * 2.2, q[1] - pit * 1.2);
      }));
    }

    /* cheeks and brows */
    for (const k of ['R', 'L']) {
      const q = this.cheek[k]; q.g.setAttribute('transform', shift(2.6, 2) + ` translate(0 ${n2(-J.happy * 1.1 - Math.max(0, J.smile) * .5)})`);
      q.blush.setAttribute('opacity', n2(clamp(J.blush) * .55));
      const b = D.brow[k], sg = k === 'L' ? 1 : -1;
      this.brow[k].setAttribute('transform', `${shift(3.2, 2.4)} translate(0 ${n2(J['browY' + k])}) rotate(${n2(sg * J['browA' + k])} ${b[0]} ${b[1]})`);
    }

    /* eyes */
    for (const k of ['R', 'L']) {
      const e = this.eye[k], G = D.eye[k], E = e.E, sg = G.in;
      const sc = J.eyeScale;
      e.host.setAttribute('transform', `${shift(3, 2.3)} translate(${G.cx} ${G.cy}) scale(${n2(sc)}) translate(${-G.cx} ${-G.cy})`);
      const lx = clamp(J.lookX + J.cross * sg, -1.25, 1.25) * G.w * .27, ly = clamp(J.lookY, -1.2, 1.2) * G.h * .24;
      const pk = J.pupil;
      const put = (n, q, mx, k2) => { n.setAttribute('cx', n2(q[0] + lx * mx)); n.setAttribute('cy', n2(q[1] + ly * mx)); n.setAttribute('rx', n2(q[2] * k2)); n.setAttribute('ry', n2((q[3] || q[2]) * k2)); };
      put(e.iris, E.iris, 1, lerp(1, pk, .6)); put(e.pupil, E.pupil, 1, pk); put(e.glint, E.glint, .65, 1 + J.spark * .25);
      e.glint2.setAttribute('cx', n2(E.iris[0] - E.iris[2] * .42 + lx)); e.glint2.setAttribute('cy', n2(E.iris[1] + E.iris[3] * .42 + ly)); e.glint2.setAttribute('opacity', n2(clamp(J.spark)));
      const open = clamp(J['open' + k], 0, 1.15), hap = clamp(J.happy), top = G.cy - G.h, bot = G.cy + G.h, x0 = G.cx - G.w - 4, x1 = G.cx + G.w + 4;
      const lidY = top - 5.5 + (1 - open) * (G.h * 2 + 5.5), tilt = J.lidTilt * 3.2 * sg;
      e.upper.setAttribute('d', `M${x0} ${top - 12}L${x1} ${top - 12}L${x1} ${n2(lidY + tilt)}Q${G.cx} ${n2(lidY + 3)} ${x0} ${n2(lidY - tilt)}Z`);
      e.upper.style.display = open > .97 && Math.abs(J.lidTilt) < .05 ? 'none' : '';
      const low = bot + 5 - hap * (G.h * .95 + 4.5);
      e.lower.setAttribute('d', `M${x0} ${bot + 12}L${x0} ${n2(low + 2.5)}Q${G.cx} ${n2(low - 4)} ${x1} ${n2(low + 2.5)}L${x1} ${bot + 12}Z`);
      e.lower.style.display = hap < .03 ? 'none' : '';
      const shut = 1 - smooth(.07, .2, open);
      e.shut.setAttribute('opacity', n2(shut));
      const bend = lerp(3.6, -5.2, smooth(.25, .7, hap)), my = G.cy + 1.2 - bend * .25;
      e.arc.setAttribute('d', `M${n2(G.cx - G.w * .78)} ${n2(my)}Q${G.cx} ${n2(my + bend)} ${n2(G.cx + G.w * .78)} ${n2(my)}`);
    }

    /* mouth */
    this.mouthG.setAttribute('transform', shift(4, 2.8));
    const jaw = clamp(J.jaw, -1, 1.15), smile = clamp(J.smile, -1.2, 1.2), pk = clamp(J.pucker, -.4, 1), mc = D.mc, [m0, m1] = D.mouthSpan, lip = D.lip;
    const lipY = x => { if (x <= lip[0][0]) return lip[0][1]; for (let i = 1; i < lip.length; i++) if (x <= lip[i][0]) return lerp(lip[i - 1][1], lip[i][1], (x - lip[i - 1][0]) / (lip[i][0] - lip[i - 1][0])); return lip[lip.length - 1][1]; };
    const prof = x => Math.pow(Math.max(0, Math.sin(Math.PI * clamp((x - m0) / (m1 - m0)))), .75);
    const drop = jaw > 0 ? jaw * 9.5 : jaw * 3.6;
    const shape = (x, y, chin) => {
      if (chin) y += smooth(-.6, 2.6, y - lipY(x)) * drop * prof(x);
      const u = clamp((x - mc) / 12, -1.2, 1.2), k = smooth(29, 37, y);
      y -= smile * 3.4 * (u * u - .3) * k * (smile < 0 ? 1.35 : .8);
      x = mc + (x - mc) * (1 - .3 * pk * k);
      return [x, y];
    };
    for (const [list, chin] of [[this.m.ring, 1], [this.m.muzzle, 1], [this.m.top, 0], [this.m.teeth, 0], [this.m.lip, 0]]) for (const p of list) p.node.setAttribute('d', write(p.cmds, (x, y) => shape(x, y, chin)));
    this.teethG.setAttribute('opacity', n2(clamp(1 + jaw * 1.5)));
    if (jaw > .04) {
      const up = lip.map(p => shape(p[0], p[1], 0)), dn = lip.map(p => shape(p[0], p[1] + jaw * 9.5 * prof(p[0]) * .93, 0)).reverse();
      const curve = (pts, first) => { let d = (first ? 'M' : 'L') + pts[0].map(n2).join(' '); for (let i = 1; i < pts.length - 1; i++) d += `Q${n2(pts[i][0])} ${n2(pts[i][1])} ${n2((pts[i][0] + pts[i + 1][0]) / 2)} ${n2((pts[i][1] + pts[i + 1][1]) / 2)}`; return d + 'L' + pts[pts.length - 1].map(n2).join(' '); };
      const d = curve(up, true) + curve(dn, false) + 'Z';
      this.inside.setAttribute('d', d); this.mouthClip.setAttribute('d', d); this.inside.style.display = this.tongue.style.display = '';
      const mid = shape(lip[2][0] + 1.5, lip[2][1] + jaw * 9.5 * .95, 0);
      this.tongue.setAttribute('cx', n2(mid[0])); this.tongue.setAttribute('cy', n2(mid[1] + 1.2)); this.tongue.setAttribute('rx', n2(6.4 * (1 - .25 * pk))); this.tongue.setAttribute('ry', n2(.8 + jaw * 3.2));
    } else this.inside.style.display = this.tongue.style.display = 'none';
    for (const k of ['R', 'L']) { const sg = k === 'L' ? 1 : -1; this.whisk[k].setAttribute('transform', `rotate(${n2(-sg * (J.whisk + smile * 2.5))} ${mc + sg * 10} 34)`); }
    this.noseG.setAttribute('transform', `translate(0 ${n2(-J.nose * 1.6)}) translate(${mc + 6} 33) scale(${n2(1 + J.nose * .07)}) translate(${-mc - 6} -33)`);

    /* tail: four-joint bend, then attach to the torso */
    const R = D.tailRoot, R2 = T(R[0], R[1]), bendA = [J.tail, J.tailCurl * .8 + J.tailW1, J.tailCurl + J.tailW2, J.tailCurl * 1.2 + J.tailW3];
    for (const part of this.tail) part.node.setAttribute('d', write2(part, (x, y, q) => {
      const f = 1 + J.fluff * Math.sin(Math.PI * clamp(q.s * .9 + .08));
      x = q.p[0] + (x - q.p[0]) * f; y = q.p[1] + (y - q.p[1]) * f;
      for (let j = 3; j >= 0; j--) { const w = j ? smooth(this.jointS[j] - .16, this.jointS[j] + .16, q.s) : smooth(0, .16, q.s); if (w > 0) [x, y] = rot(x, y, this.joints[j][0], this.joints[j][1], bendA[j] * w); }
      const p = rot(x, y, R[0], R[1], J.lean); return [p[0] + R2[0] - R[0], p[1] + R2[1] - R[1]];
    }));

    /* arms: one flexible curve from shoulder to wrist */
    this.hands = {};
    for (const k of ['L', 'R']) {
      const A = D.arm[k], o = this['arm' + k], sg = k === 'L' ? 1 : -1;
      const S = T(A.s[0] + (J['sh' + k] || 0), A.s[1]), u = (toScreen(sg, J['arm' + k + 'U']) + torsoA) * RAD, l = (toScreen(sg, J['arm' + k + 'L']) + torsoA) * RAD, st = 1 + J['arm' + k + 'S'];
      const E = [S[0] + Math.cos(u) * A.l1 * st, S[1] + Math.sin(u) * A.l1 * st], W = [E[0] + Math.cos(l) * A.l2 * st, E[1] + Math.sin(l) * A.l2 * st];
      const C = [E[0] + (E[0] - (S[0] + W[0]) / 2) * .72, E[1] + (E[1] - (S[1] + W[1]) / 2) * .72];
      curveLimb(o, S, C, W, .2);
      const ang = l / RAD - A.rest + J['arm' + k + 'H'] * sg;
      o.hand.setAttribute('transform', `translate(${n2(W[0])} ${n2(W[1])}) rotate(${n2(ang)}) scale(${n2(1 + J.paw * .18)}) translate(${-A.w[0]} ${-A.w[1]})`);
      this.hands[k] = [W[0] + Math.cos(l) * 8, W[1] + Math.sin(l) * 8];
      const front = J['front' + k] > .5;
      if (front !== this.front[k]) { this.front[k] = front; if (front) this.root.appendChild(o.host); else if (k === 'L') this.root.insertBefore(o.host, this.body[0].node.parentNode); else this.root.insertBefore(o.host, this.body[0].node.parentNode); }
    }
    this.brush.setAttribute('opacity', n2(clamp(J.brush)));

    /* legs: hips follow the torso, ankles follow their own targets, knees bow to absorb the difference */
    for (const k of ['L', 'R']) {
      const G = D.leg[k], o = this.legs[k], h = T(G.h[0], G.h[1]);
      let ax = G.a[0] + J['foot' + k + 'X'], ay = G.a[1] + J['foot' + k + 'Y'];
      (this.ank || (this.ank = {}))[k] = [ax, ay];
      const L = G.a[1] - G.h[1] + .5; let dx = ax - h[0], dy = ay - h[1], d = Math.hypot(dx, dy) || 1;
      if (d > L * 1.06) { ax = h[0] + dx / d * L * 1.06; ay = h[1] + dy / d * L * 1.06; dx = ax - h[0]; dy = ay - h[1]; d = L * 1.06; }
      const bow = Math.min(15, Math.sqrt(Math.max(0, L - d - .7) * L / 2) * .85) * G.bow;
      let nx = dy / d, ny = -dx / d; /* normal pointing +x for a downward leg */
      const C = [(h[0] + ax) / 2 + nx * bow * 1.55, (h[1] + ay) / 2 + ny * bow * 1.55];
      curveLimb(o, h, C, [ax, ay - .4], .1);
      o.foot.setAttribute('transform', `translate(${n2(ax)} ${n2(ay)}) rotate(${n2(J['foot' + k + 'R'])}) translate(${-G.a[0]} ${-G.a[1]})`);
    }
    this.T = T;
  }
}
function write2(part, fn) { let s = ''; part.cmds.forEach(([c, v], ci) => { s += c; for (let i = 0; i < v.length; i += 2) { const p = fn(v[i], v[i + 1], part.w[ci][i / 2]); s += n2(p[0]) + ' ' + n2(p[1]) + ' '; } }); return s; }
function curveLimb(o, S, C, W, t) {
  o.fill.setAttribute('d', `M${n2(S[0])} ${n2(S[1])}Q${n2(C[0])} ${n2(C[1])} ${n2(W[0])} ${n2(W[1])}`);
  const a = [lerp(S[0], C[0], t), lerp(S[1], C[1], t)], b = [lerp(C[0], W[0], t), lerp(C[1], W[1], t)];
  o.line.setAttribute('d', `M${n2(lerp(a[0], b[0], t))} ${n2(lerp(a[1], b[1], t))}Q${n2(b[0])} ${n2(b[1])} ${n2(W[0])} ${n2(W[1])}`);
}
function bounds(d) { let a = 1e9, b = 1e9, c = -1e9, e = -1e9; for (const [, v] of parse(d)) for (let i = 0; i < v.length; i += 2) { a = Math.min(a, v[i]); c = Math.max(c, v[i]); b = Math.min(b, v[i + 1]); e = Math.max(e, v[i + 1]); } return [a, b, c, e]; }
