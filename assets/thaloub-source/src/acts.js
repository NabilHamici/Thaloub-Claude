/* ===== Performances. Each is a script: set a pose, wait, set the next. Springs do the in-betweens.
   Pattern used throughout: anticipation -> action -> overshoot/hold -> recovery. */
const sin = Math.sin, abs = Math.abs, PI = Math.PI;
const talkShape = t => { const syl = abs(sin(t * 11.3) * sin(t * 4.1 + 1.2)) + .25 * abs(sin(t * 7.7)); const phrase = smooth(-.55, -.2, sin(t * 1.9) + .35 * sin(t * 3.3)); return clamp(syl * phrase); };
const forever = function* () { for (;;) yield 10; };

const PERF = {
  /* ------------------------------------------------ moods (loop until something else happens) */
  idle: { mood: true, calm: 1, label: 'Idle (alive)', note: 'Breathes, blinks, glances around, follows your pointer, and now and then does something of his own.', *run(a) {
    const bits = [
      function* () { a.set(a.face('curious', { headR: 10, yaw: -.7, lookX: -1, bend: -4 })); yield .9; a.pose({ yaw: .8, lookX: 1, headR: -7, bend: 4 }); yield 1; },
      function* () { a.set({ pitch: -.8, headY: -1.5, headR: -4, openL: .35, openR: .35, smile: .5, jaw: -.4 }); a.layer(t => ({ nose: abs(sin(t * 17)) * 1.1, whisk: sin(t * 17) * 4, headY: -abs(sin(t * 8.5)) * .8 })); yield 1.15; a.dropLayers(); a.set(a.face('happy', { headR: 4 })); yield .5; },
      function* () { a.set({ lean: -4, bend: -7, headR: -11, yaw: -1, lookX: -1.2, lookY: .5, tail: 24, tailCurl: 20, smile: .7 }); yield .5; a.layer(t => ({ tail: sin(t * 8) * 9, tailW3: sin(t * 8 - 1.6) * 14 })); yield 1.1; a.dropLayers(); },
      function* () { a.set(a.face('happy', { hipX: 5, lean: 3, bend: -5, headR: -5, footRY: 0, armRU: 8, armRL: -30 })); yield 1.1; a.pose({ hipX: -4, lean: -2, bend: 5, headR: 6 }); yield 1; }
    ];
    let last = -1;
    for (;;) { a.set({}); a.life.calm = 1; yield 3.2 + a.rand() * 3; let i = (a.rand() * bits.length) | 0; if (i === last) i = (i + 1) % bits.length; last = i; a.life.calm = .2; yield* bits[i](); a.dropLayers(); }
  } },
  curious: { mood: true, label: 'Curious', note: 'His signature: the head tilt, one ear up, one brow up, weight forward.', *run(a) {
    for (;;) {
      a.set(a.face('curious', { headR: 13, bend: 7, lean: 3, headX: 1.5, yaw: .6, lookX: .7, hipY: 2, tail: 10, tailCurl: 24, ...a.hand('L', 122, 62, 15), armRU: 12, armRL: -42 }));
      yield 2.1; a.pose({ headQ: -.06, headY: 1, bend: 11, eyeScale: 1.08 }); yield .35; a.pose({ headR: -12, yaw: -.7, lookX: -.8, bend: -6, lean: -2, browYL: .4, browYR: -2.6, browAL: 0, browAR: -4, earL: 12, earR: -4, perkL: 0, perkR: 1 }); yield 2;
    }
  } },
  thinking: { mood: true, label: 'Thinking', note: 'Paw to chin, eyes up, tail tapping out the thought.', *run(a) {
    for (;;) {
      const base = a.face('thinking', { headR: -9, yaw: -.55, pitch: -.45, bend: -4, hipX: -2, frontL: 1, tail: -6, tailCurl: -12 });
      a.set(base); a.pose(a.hand('L', 100, 54, -10, true)); a.pose(a.hand('R', 99, 66, 0));
      a.layer(t => { const tap = Math.pow(Math.max(0, sin(t * 6)), 3) * (sin(t * 1.1) > 0 ? 1 : 0); return { armLH: tap * 13, tailW3: tap * 11, headY: tap * .4 }; });
      yield 2.6; a.pose({ headR: 8, yaw: .6, lookX: .85, browYL: .8, browYR: -2.2, browAL: 7, browAR: 0 }); a.pose(a.hand('L', 100, 54, -10, true)); yield 2.2;
    }
  } },
  listening: { mood: true, label: 'Listening', note: 'Leans in, ear turned toward you, small encouraging nods.', *run(a) {
    a.set(a.face('happy', { headR: 11, bend: 6, lean: 3, yaw: .45, perkL: 1.2, earL: -10, perkR: .3, browYL: -1.5, browYR: -1.5, pupil: 1.15, jaw: -.45, tailCurl: 12 }));
    a.pose(a.hand('L', 128, 34, -20)); a.pose({ armRU: 10, armRL: -38 });
    for (;;) { yield 1.7; a.kick('headY', 38); a.kick('headQ', -.5); yield .35; a.kick('headY', 30); yield 1.5; a.pose({ headR: 7 }); yield 1.2; a.pose({ headR: 12 }); }
  } },
  talking: { mood: true, label: 'Talking', note: 'Mouth follows a speech rhythm; hands, brows and head stress the important syllables.', *run(a) {
    const gestures = [
      () => ({ ...a.hand('L', 133, 55, -15), armRU: 16, armRL: -25, headR: 5, bend: 3, yaw: .3 }),
      () => ({ ...a.hand('R', 53, 55, -15), ...a.hand('L', 133, 55, -15), headR: -3, bend: -2, yaw: -.2, browYL: -2, browYR: -2 }),
      () => ({ ...a.hand('R', 62, 40, -25), armLU: 15, armLL: 40, headR: -7, bend: -4, yaw: -.45, browYL: -1 }),
      () => ({ ...a.hand('L', 117, 66, 10), ...a.hand('R', 74, 67, 10), headR: 7, bend: 4, happy: .4 })
    ];
    a.set(a.face('happy'));
    a.layer(t => { const m = talkShape(t); return { jaw: m * .72 - .22, pucker: Math.max(0, sin(t * 3.7)) * .35 * m, headY: -m * 1.1, headQ: m * .025, browYL: -m * .9, browYR: -m * .9, armLH: sin(t * 5.2) * 7, armRH: sin(t * 4.4) * 7 }; });
    for (let i = 0;; i++) { a.set(a.face('happy', gestures[i % 4]())); yield 1.25 + a.rand() * .7; }
  } },
  proud: { mood: true, label: 'Proud', note: 'Chest out, paws on hips, chin up, one satisfied tail sweep.', *run(a) {
    a.set({ hipY: 3, squash: -.05, headY: 2 }); yield .22;
    a.set(a.face('proud', { squash: .035, breath: 1.2, bend: -3, headR: -6, pitch: -.75, headY: -1, frontL: 1, tail: 24, tailCurl: 30, footLX: 4, footRX: -4 }));
    a.pose(a.hand('L', 113, 77, 35)); a.pose(a.hand('R', 72, 77, 35));
    for (;;) { yield 2; a.pose({ headR: 7, yaw: .35, openL: 1, openR: .05, happy: .35 }); yield .55; a.pose({ openL: .62, openR: .62, happy: .65 }); yield 1.6; a.pose({ headR: -6, yaw: -.3 }); }
  } },
  shy: { mood: true, label: 'Shy', note: 'Ears back, paws together, a peek upward, then hides his smile.', *run(a) {
    for (;;) {
      a.set(a.face('shy', { headR: 12, pitch: .7, yaw: -.4, bend: -5, hipX: -3, lookX: .6, lookY: .8, tail: -12, tailCurl: 34, frontL: 1, footLX: -3, footLR: -12, footRR: -4 }));
      a.pose(a.hand('L', 98, 70, 20)); a.pose(a.hand('R', 90, 71, 20));
      a.layer(t => ({ hipX: sin(t * 2.2) * 2.6, bend: sin(t * 2.2 - .5) * 3, armLH: sin(t * 7) * 6, armRH: -sin(t * 7) * 6 }));
      yield 2.4; a.pose({ pitch: -.15, lookY: -.55, lookX: .15, openL: 1, openR: 1, headR: 6, spark: 1 }); yield 1.1;
      a.pose({ pitch: .85, openL: 0, openR: 0, happy: 1, headR: 15, blush: 1.2 }); yield .9;
    }
  } },
  sad: { mood: true, label: 'Sad', note: 'Everything drops: ears, brows, tail, spine. A slow sigh, then a hopeful glance.', *run(a) {
    for (;;) {
      a.set(a.face('sad', { hipY: 4, bend: 5, headR: 7, headY: 3.5, pitch: .85, lookY: .8, armLU: 8, armLL: 0, armRU: 8, armRL: 0, tail: -17, tailCurl: -22 }), .6);
      yield 2.4; a.pose({ breath: 2.2, squash: .035, headY: 1, pitch: .4 }, .55); yield .8; a.pose({ breath: -.8, squash: -.04, headY: 5, pitch: 1, openL: .15, openR: .15 }, .5); yield 1.4;
      a.pose({ pitch: -.25, lookY: -.7, openL: .9, openR: .9, spark: 1, headR: -4, headY: 2 }, .6); yield 1.5;
    }
  } },
  sleep: { mood: true, calm: 0, label: 'Sleep', note: 'Drowsy nod, a catch, and finally asleep with slow belly breathing.', *run(a) {
    a.set(a.face('sleepy', { headR: 4 }), .6); yield 1;
    a.set(a.face('sleepy', { headR: 15, pitch: .8, headY: 4, openL: .04, openR: .04, bend: 5 }), .35); yield 1.5;
    a.set(a.face('surprised', { openL: .75, openR: .75, headR: -4, jaw: -.2, eyeScale: 1.02 }), 1.5); yield .5;
    a.set(a.face('sleepy', { headR: 3, openL: .2, openR: .2 }), .6); yield .9;
    a.set(a.face('sleepy', { openL: 0, openR: 0, headR: 17, headY: 4.5, pitch: .65, bend: 7, hipY: 6, smile: .35, jaw: -.45, armLU: 10, armLL: -4, armRU: 10, armRL: -4, tail: -14, tailCurl: 38, earL: 34, earR: 38 }), .42);
    a.layer(t => { const b = sin(t * 1.45); return { jaw: Math.max(0, -b) * .32, pucker: Math.max(0, -b) * .6, headR: b * 1.2 }; });
    for (;;) { yield 1.25; const p = a.headPoint(113, 8); a.fx && a.fx.zzz(p[0], p[1]); }
  } },
  dance: { mood: true, label: 'Dance', note: 'A groove on the beat: hips lead, head and tail answer half a beat later, with a spin of the arms every other bar.', *run(a) {
    const B = PI * 2 * 1.9;
    for (let bar = 0;; bar++) {
      const high = bar % 2;
      a.set(a.face(high ? 'joy' : 'happy', high ? { armLU: 112, armLL: 150, armRU: 112, armRL: 150, openL: 0, openR: 0, jaw: .6 } : { armLU: 62, armLL: 120, armRU: 62, armRL: 120, happy: .6 }));
      a.layer(t => { const s = sin(t * B / 2), c = abs(sin(t * B / 2)), s2 = sin(t * B / 2 - .7);
        return { hipX: s * 8, hipY: 5 - c * 6.5, lean: s * 3, bend: -s2 * 9, headR: sin(t * B / 2 - 1.1) * 11, squash: (c - .5) * .07,
          armLU: s * 28, armLL: s2 * 36, armRU: -s * 28, armRL: -s2 * 36, armLH: sin(t * B) * 16, armRH: -sin(t * B) * 16,
          footLY: -Math.max(0, s) * 8, footRY: -Math.max(0, -s) * 8, footLR: -Math.max(0, s) * 16, footRR: Math.max(0, -s) * 16, tail: s2 * 18, tailCurl: sin(t * B / 2 - 1.4) * 22, yaw: s * .4 }; });
      yield 2.1; const p = a.headPoint(high ? 128 : 58, 6); a.fx && a.fx.note(p[0], p[1]); yield 2.1;
    }
  } },
  paint: { mood: true, label: 'Painting', note: 'Concentrates with the tip of his mouth pursed, leans back to admire.', *run(a) {
    for (;;) {
      a.set(a.face('determined', { brush: 1, headR: 8, yaw: .8, lookX: 1, lookY: -.1, bend: 6, pucker: .5, jaw: -.5, armRU: 14, armRL: -30, tailCurl: 14 }));
      a.pose(a.hand('L', 142, 50, 0));
      a.layer(t => ({ armLU: sin(t * 5.4) * 12, armLL: sin(t * 5.4 - .8) * 22, armLH: sin(t * 5.4 - 1.5) * 18, headR: sin(t * 5.4 - 1) * 1.8, lookY: sin(t * 5.4) * .35 }));
      yield 2.8; a.dropLayers(); a.set(a.face('proud', { brush: 1, lean: -5, bend: -6, headR: -9, yaw: .5, lookX: 1, ...a.hand('L', 135, 70, 0) })); yield 1.6;
    }
  } },

  /* ------------------------------------------------ moments */
  hello: { label: 'Hello!', note: 'Notices you, dips, then pops up into a big wave that runs from shoulder to paw.', *run(a) {
    a.set(a.face('curious', { headR: 8, lookX: 0, lookY: 0 })); yield .35;
    a.set({ hipY: 8, squash: -.09, armLU: -5, armLL: -25, headY: 2, openL: .5, openR: .5, smile: .8 }, 1.3); yield .2;
    a.set(a.face('excited', { hipY: -1, squash: .05, lean: -3, bend: -4, headR: -9, armLU: 118, armLL: 168, armRU: 38, armRL: 12, tail: 18, jaw: .8, openL: 1, openR: 1 }), 1.25); a.kick('headY', -40);
    a.layer(t => ({ armLL: sin(t * 12) * 24, armLH: sin(t * 12 - 1.1) * 28, armLU: sin(t * 12 + .6) * 5, headR: sin(t * 6) * 2.5, bend: sin(t * 6 - .4) * 2, tail: sin(t * 10) * 9 }));
    yield 1.5; a.set(a.face('joy', { headR: 10, bend: 4, armLU: 112, armLL: 155, armRU: 18, armRL: 5 })); yield .9; a.dropLayers(); a.set(a.face('happy', { headR: 3 })); yield .6;
  } },
  aha: { label: 'Idea!', note: 'Ponders, freezes, then the idea hits him from the toes up.', *run(a) {
    a.set(a.face('thinking', { headR: -9, yaw: -.6, bend: -3, frontL: 1 })); a.pose(a.hand('L', 100, 54, -10, true)); yield 1.15;
    a.pose(a.face('surprised', { lookX: 0, lookY: -.2, headR: 0, yaw: 0, jaw: -.6, pucker: .2 }), 1.4); yield .35;
    a.set({ hipY: 9, squash: -.11, headY: 3, openL: .2, openR: .2, smile: .4, armLU: 30, armLL: 90, armRU: 30, armRL: 90, earL: 25, earR: 25 }, 1.3); yield .2;
    const p = a.headPoint(95, -16); a.fx && a.fx.bulb(p[0], p[1] - 22);
    a.set(a.face('excited', { jaw: .95, lookY: -1, pitch: -.6, headR: -5, armLU: 150, armLL: 183, armLH: 0, armRU: 55, armRL: 105, tail: 34, tailCurl: 26, fluff: .12 }), 1.5); a.jump(17); yield .8;
    yield () => !a.airborne;
    a.pose({ lookX: 0, lookY: 0, pitch: 0, headR: 9, smile: 1, jaw: .5, armLU: 128, armLL: 175, fluff: 0 }); yield 1.4;
  } },
  surprise: { label: 'Surprised', note: 'A tiny squint, then a startle that lifts him off the ground, tail fluffed.', *run(a) {
    a.set({ openL: .55, openR: .55, hipY: 5, squash: -.06, headY: 2, lookX: .4 }, 1.4); yield .24;
    a.set(a.face('surprised', { lean: -6, bend: -9, headR: -5, headY: -2, armLU: 105, armLL: 148, armRU: 105, armRL: 148, paw: .7, tail: 38, tailCurl: 10, fluff: .34 }), 1.8); a.jump(14);
    const p = a.headPoint(128, 2); a.fx && a.fx.bang(p[0] + 20, p[1]);
    a.layer(t => ({ headX: sin(t * 55) * 1.1 * Math.max(0, 1 - t / .6), tailW3: sin(t * 48) * 9 * Math.max(0, 1 - t / .8) })); yield 1.25;
    a.set(a.face('curious', { headR: 12, bend: 8, lean: 4, lookX: .8, fluff: .05 }), .8); yield 1; a.set(a.face('joy', { headR: -6, jaw: .5 })); yield .9;
  } },
  giggle: { label: 'Giggle', note: 'Tries to hold it in behind his paws, then it bursts out and doubles him over.', *run(a) {
    a.set({ openL: .6, openR: .6, happy: .6, jaw: -.5, smile: 1, pucker: .3, headR: 6, frontL: 1, blush: .6 }); a.pose(a.hand('L', 103, 56, 10, true)); a.pose(a.hand('R', 89, 57, 10, true)); yield .45;
    a.layer(t => ({ hipY: abs(sin(t * 15)) * 1.8, headY: -abs(sin(t * 15 - .5)) * 1.5, armLU: abs(sin(t * 15)) * 3, armRU: abs(sin(t * 15)) * 3 })); yield .6;
    a.set(a.face('joy', { hipY: 3, lean: -3, bend: -10, headR: -13, pitch: -.5, ...a.hand('L', 116, 74, 30), ...a.hand('R', 74, 74, 30), frontL: 1, tail: 20, blush: 1 }), 1.2);
    a.layer(t => { const k = abs(sin(t * 12.5)); return { hipY: k * 3.4, squash: -k * .055 + .028, headR: sin(t * 6.25) * 4, headY: -k * 2, jaw: k * .35 - .12, armLH: k * 14, armRH: k * 14, tail: sin(t * 12.5) * 13, tailCurl: sin(t * 12.5 - 1) * 14 }; }); yield 1.05;
    a.pose({ bend: 13, lean: 4, headR: 9, pitch: .5, hipY: 7 }); yield 1.05; a.dropLayers();
    a.set(a.face('happy', { headR: 7, blush: .9, openL: .8, openR: .8, jaw: .1 }), .8); yield 1;
  } },
  celebrate: { label: 'Celebrate', note: 'Wind-up, two rising jumps with confetti, and a proud landing pose.', *run(a) {
    for (const [h, f] of [[22, 'excited'], [40, 'joy']]) {
      a.set(a.face('determined', { hipY: 13, squash: -.13, bend: 9, headY: 3, armLU: -8, armLL: -35, armRU: -8, armRL: -35, tail: -14, earL: 20, earR: 20 }), 1.35); yield h > 30 ? .34 : .24;
      a.set(a.face(f, { armLU: 132, armLL: 172, armRU: 132, armRL: 172, paw: .6, headR: h > 30 ? -8 : 7, tail: 32, tailCurl: 22, squash: .03, jaw: .9 }), 1.45); a.jump(h);
      a.fx && a.fx.confetti(a.x - 20, a.ground - 360, h > 30 ? 46 : 20);
      yield .12; yield () => !a.airborne; yield .08;
    }
    a.set(a.face('joy', { bend: -5, lean: -3, headR: -10, armLU: 140, armLL: 165, armRU: 60, armRL: 120, footLX: 5, footRX: -5, hipY: 3, tail: 25 }));
    a.layer(t => ({ armLL: sin(t * 13) * 15, armRL: sin(t * 13 + 1) * 15, tail: sin(t * 11) * 11, hipY: -abs(sin(t * 6.5)) * 2 })); yield 1.5;
  } },
  clap: { label: 'Clap for you', note: 'Applause for the child: paws really meet, with a bounce on each clap.', *run(a) {
    a.set(a.face('excited', { headR: 7, frontL: 1 }));
    for (let i = 0; i < 6; i++) {
      a.set(a.face('excited', { headR: 7, frontL: 1, bend: 2, ...a.hand('L', 118, 55, -25), ...a.hand('R', 68, 55, -25) }), 2.1); yield .17;
      a.set(a.face('joy', { headR: i % 2 ? -7 : 8, frontL: 1, jaw: .55, ...a.hand('L', 95.5, 63, -5), ...a.hand('R', 90.5, 63, -5) }), 2.8); yield .14;
      a.kick('hipY', 45); a.kick('squash', -.7); const p = a.toStage(93, 58); a.fx && a.fx.spark(p[0], p[1], 5); yield .06;
    }
    a.set(a.face('proud', { headR: 9, ...a.hand('L', 100, 62, 0), ...a.hand('R', 86, 62, 0), frontL: 1 })); yield 1;
  } },
  yes: { label: 'Yes!', note: 'Correct answer: a deep, springy nod and a fist pump.', *run(a) {
    a.set(a.face('happy', { headR: 0, armLU: 55, armLL: 150, frontL: 0 })); yield .2;
    for (let i = 0; i < 2; i++) { a.set(a.face('excited', { pitch: -.8, headY: -2.5, headQ: .05, squash: .03, armLU: 105, armLL: 180 }), 1.6); yield .2; a.set(a.face('joy', { pitch: 1, headY: 4, headQ: -.05, hipY: 6, squash: -.05, armLU: 45, armLL: 165, bend: 4 }), 1.8); yield .24; }
    const p = a.headPoint(130, 8); a.fx && a.fx.spark(p[0], p[1], 12);
    a.set(a.face('happy', { openL: 0, openR: 1, headR: 10, jaw: .45, armLU: 85, armLL: 170, smile: 1 })); yield 1.3;
  } },
  tryagain: { label: 'Try again', note: 'Gentle, never disappointed: soft head shake, then an encouraging "you can do it!"', *run(a) {
    a.set(a.face('happy', { browAL: 11, browAR: 11, smile: .35, jaw: -.45, headR: 5, ...a.hand('L', 130, 58, -30), ...a.hand('R', 57, 58, -30) })); yield .3;
    for (const d of [-1, 1, -.7, .5]) { a.pose({ yaw: d * 1.1, headR: d * 7, lookX: -d * .45 }, 1.15); yield .25; }
    a.set(a.face('determined', { hipY: 7, squash: -.06, yaw: 0, headR: 0, armLU: 30, armLL: 100, armRU: 30, armRL: 100 })); yield .35;
    a.set(a.face('excited', { bend: 6, lean: 3, headR: 9, armLU: 78, armLL: 175, armRU: 28, armRL: 5, jaw: .6, smile: 1 }), 1.3); a.kick('headY', -35);
    a.layer(t => ({ armLL: sin(t * 9) * 8 * Math.max(0, 1 - t), headY: -abs(sin(t * 7)) * 1.3 * Math.max(0, 1 - t / 1.2) })); yield .9;
    a.pose({ openR: 0, openL: 1 }); yield .35; a.pose({ openR: 1 }); yield .8;
  } },
  peekaboo: { label: 'Peek-a-boo', note: 'Hides behind his paws, peeks through one side, then BOO!', *run(a) {
    const cover = (extra = {}) => { a.set({ headR: 0, pitch: .2, frontL: 1, jaw: -.6, smile: .7, paw: .85, openL: .1, openR: .1, hipY: 3, tailCurl: 16, ...extra }); a.pose(a.hand('L', 108.5, 25, 6, true)); a.pose(a.hand('R', 81.5, 25, 6, true)); };
    cover(); yield 1.05;
    cover({ headR: 10, bend: 5, openL: 1, lookX: .8, jaw: -.3 }); a.pose(a.hand('L', 127, 33, 25, true)); yield .75;
    cover({ headR: 0 }); yield .55;
    cover({ hipY: 10, squash: -.1, headY: 3 }); yield .35;
    a.set(a.face('excited', { frontL: 1, jaw: 1, hipY: -2, squash: .07, headR: -6, armLU: 100, armLL: 150, armRU: 100, armRL: 150, paw: .8, tail: 30, tailCurl: 20, eyeScale: 1.14 }), 2.1); a.kick('headY', -70); a.jump(9);
    const p = a.headPoint(95, 25); a.fx && a.fx.spark(p[0], p[1] - 40, 18); yield .8;
    a.set(a.face('joy', { headR: 11, bend: 5, armLU: 40, armLL: 70, armRU: 40, armRL: 70 })); a.layer(t => ({ hipY: abs(sin(t * 13)) * 2.4, headY: -abs(sin(t * 13)) * 1.2 })); yield 1.2;
  } },
  sneeze: { label: 'Sneeze', note: 'Ah… aah… AAH… CHOO! The build-up is the joke; ears and tail finish it.', *run(a) {
    a.set({ headR: -2, lookX: .1, lookY: .7, cross: .7, jaw: -.4, browAL: 6, browAR: 6, smile: 0 }); a.layer(t => ({ nose: abs(sin(t * 22)) * 1.2, whisk: sin(t * 22) * 6 })); yield .85; a.dropLayers();
    for (let i = 1; i <= 3; i++) {
      a.set({ openL: .5 - i * .15, openR: .5 - i * .15, browAL: 8 + i * 3, browAR: 8 + i * 3, browYL: -i * .8, browYR: -i * .8, jaw: .2 + i * .22, pucker: .4, smile: -.2, pitch: -.35 - i * .22, headR: -i * 2.5, bend: -i * 4, squash: i * .028, hipY: -i * .5, armLU: 25 + i * 12, armRU: 25 + i * 12, armLL: 30 + i * 18, armRL: 30 + i * 18, fluff: i * .03, earL: -i * 4, earR: -i * 4 }, .85); yield .42;
      if (i < 3) { a.pose({ jaw: -.1, pitch: -.15, bend: -i * 1.5, headR: 0 }); yield .24; }
    }
    yield .25;
    a.set({ openL: 0, openR: 0, browYL: 2, browYR: 2, jaw: .9, pucker: .2, pitch: 1.2, headY: 7, headR: 8, headQ: -.12, bend: 18, lean: 7, hipY: 9, squash: -.13, armLU: -15, armLL: -45, armRU: -15, armRL: -45, tail: 42, tailCurl: -34, fluff: .38, earL: 34, earR: 34 }, 2.7);
    yield .08; const p = a.headPoint(118, 42); a.fx && a.fx.puff(p[0], p[1]); a.kick('earBendL', 500); a.kick('earBendR', 500); yield .65;
    a.set(a.face('surprised', { openL: .75, openR: .55, jaw: -.3, headR: -10, pucker: .2, browYR: .5 }), .75); yield .6; a.layer(t => ({ headR: sin(t * 34) * 4.5 * Math.max(0, 1 - t / .55), yaw: sin(t * 34) * .7 * Math.max(0, 1 - t / .55) })); yield .75;
    a.dropLayers(); a.set(a.face('shy', { headR: 9, openL: 0, openR: 0, happy: .9, smile: .9 })); yield 1.1;
  } },
  butterfly: { label: 'Butterfly friend', note: 'A short story: he tracks a butterfly, holds very still as it lands on his nose, sneezes it off, and waves goodbye.', *run(a) {
    const bf = a.fx ? a.fx.butterfly() : { pos: [0, 0], to() {}, remove() {} };
    a.cleanup = () => bf.remove();
    a.look = () => bf.pos; bf.pos = [a.x + 470, 230]; bf.to(() => [a.x + 190, 250], 1.2);
    a.set({ smile: .2 }); yield .7;
    a.set(a.face('curious', { lean: 2 })); yield .8; bf.to(() => [a.x - 230, 200], 1.5); yield .8; a.pose(a.face('excited', { jaw: .3 })); yield .9;
    bf.to(() => [a.x + 150, 330], 1.1); a.pose({ ...a.hand('L', 142, 55, -10), bend: 8, lean: 4, hipY: 3, jaw: .1 }); yield 1.15;
    bf.to(() => { const p = a.headPoint(104, 31); return p; }, 1.3); a.pose({ armLU: 22, armLL: 18, bend: 0, lean: 0, hipY: 0 }, .7); yield 1.35;
    bf.rest = true; a.look = null;
    a.set(a.face('surprised', { jaw: -.65, pucker: .3, cross: 1, lookX: 0, lookY: .75, eyeScale: 1.1, armLU: 55, armLL: 80, armRU: 55, armRL: 80, squash: .03, tail: 12 }), .7); yield 1.2;
    a.pose({ smile: .8, pupil: 1.25, spark: 1, blush: .6 }); yield .9;
    a.layer(t => ({ nose: abs(sin(t * 20)) * 1.1, whisk: sin(t * 20) * 5 })); a.pose({ smile: -.1, browAL: 12, browAR: 12 }); yield .7;
    a.set({ openL: .25, openR: .25, jaw: .55, pitch: -.75, headR: -6, bend: -11, squash: .07, browAL: 16, browAR: 16, armLU: 60, armLL: 100, armRU: 60, armRL: 100 }, .8); yield .75;
    bf.rest = false; a.dropLayers();
    a.set({ openL: 0, openR: 0, jaw: .85, pitch: 1.1, headY: 6, headQ: -.1, bend: 17, lean: 6, hipY: 8, squash: -.12, tail: 40, tailCurl: -30, fluff: .32, earL: 32, earR: 32, armLU: -12, armLL: -40, armRU: -12, armRL: -40 }, 2.7);
    bf.to(() => [a.x + 235, 150], .65); yield .08; const q = a.headPoint(118, 42); a.fx && a.fx.puff(q[0], q[1]); yield .6;
    a.look = () => bf.pos; a.set(a.face('surprised', { jaw: .1 }), .8); yield .6; a.set(a.face('joy', { headR: 8, jaw: .6 }), 1); yield .7;
    bf.to(() => [a.x + 560, 40], 2.2);
    a.set(a.face('happy', { headR: -8, bend: -3, armLU: 110, armLL: 160, jaw: .35 })); a.layer(t => ({ armLL: sin(t * 8) * 20, armLH: sin(t * 8 - 1) * 24 })); yield 2.1;
    a.look = null; bf.remove(); a.cleanup = null;
  } },
  wake: { label: 'Yawn & stretch', note: 'A huge yawn that stretches the whole spine, a shake, and he is ready.', *run(a) {
    a.set(a.face('sleepy', { headR: 11, openL: .05, openR: .12 }), .6); yield .8;
    a.set(a.face('sleepy', { openL: 0, openR: 0, jaw: 1.1, pucker: .35, smile: 0, browYL: -2.5, browYR: -2.5, pitch: -.8, headR: -9, bend: -9, squash: .12, hipY: -2, armLU: 142, armLL: 170, armRU: 105, armRL: 150, armLS: .12, armRS: .1, paw: .6, footLY: 0, tail: 30, tailCurl: -28, earL: 34, earR: 34 }), .55);
    yield 1.2; a.layer(t => ({ armLU: sin(t * 26) * 2.5, armRU: sin(t * 24) * 2.5, headR: sin(t * 22) * 1.3, tailW3: sin(t * 26) * 6 })); yield .75; a.dropLayers();
    a.set({ hipY: 5, squash: -.07, headR: 6, openL: .15, openR: .15, jaw: -.5, smile: .3, armLU: 12, armLL: 5, armRU: 12, armRL: 5 }, .8); yield .6;
    a.layer(t => { const e = Math.max(0, 1 - t / .8); return { headR: sin(t * 30) * 8 * e, yaw: sin(t * 30) * .8 * e, earBendL: sin(t * 30 - 1) * 22 * e, earBendR: sin(t * 30 - 1) * 22 * e, tail: sin(t * 24) * 12 * e }; }); yield .8;
    a.set(a.face('excited', { headR: -5 }), 1.2); yield 1.1;
  } },
  trip: { label: 'Oops!', note: 'Runs in too eagerly, catches a toe, windmills, belly-slides, and laughs it off.', anywhere: true, *run(a) {
    const [L] = stageSpan(a), lo = a.loco; yield* walkTo(a, Math.max(L, a.homeX - 330), 'run', { keepSide: true, keepFace: true }); yield .25;
    yield* lo.moveTo(a.homeX - 40, 'run', { pass: true }); yield .12;
    lo.coast(900); lo.noFace = true;
    a.set(a.face('surprised', { lean: 27, bend: 12, hipY: 4, headR: -14, footLX: -15, footLY: -3, footRX: -22, footRY: -14, footRR: 35, fluff: .2, tail: 34 }), 1.3); a.jump(8, { gUp: 700, gDown: 950 });
    a.layer(t => ({ armLU: 80 + sin(t * 21) * 75, armLL: 105 + sin(t * 21 - .7) * 85, armRU: 70 + sin(t * 21 + 2.6) * 70, armRL: 95 + sin(t * 21 + 1.9) * 80 })); yield () => !a.airborne; a.dropLayers();
    a.set(a.face('surprised', { lean: 34, bend: 14, hipY: 20, squash: -.1, headR: -16, headY: 8, footLX: -17, footRX: -22, footLR: 40, footRR: 55, armLU: 150, armLL: 170, armRU: -150, armRL: -170, tail: 40, earL: 30, earR: 30 }), 1.4);
    yield () => Math.abs(lo.v) < 6; lo.release(); yield .2;
    a.turn('front'); a.set(a.face('surprised', { hipY: 26, squash: -.12, lean: -4, headR: 13, footLX: 15, footRX: -15, footLR: -20, footRR: 20, openL: 0, openR: 0, armLU: 75, armLL: 60, armRU: 75, armRL: 60, jaw: -.3, earL: 45, earR: 5, tail: -18 }), 1.5);
    a.kick('headY', 80); a.fx && a.fx.dust(a.x, a.ground, 1); yield .55; const p = a.headPoint(95, -6); a.fx && a.fx.dizzy(p[0], p[1]);
    a.pose({ openL: .8, openR: .35, jaw: .15, browYL: -2 }, .8); a.layer(t => { const e = Math.max(0, 1 - t / 1.3); return { headR: sin(t * 9) * 11 * e, yaw: sin(t * 9 + 1.5) * .8 * e, lookX: sin(t * 13) * e, lookY: Math.cos(t * 13) * .8 * e }; }); yield 1.35; a.dropLayers();
    a.set(a.face('joy', { hipY: 22, squash: -.05, footLX: 15, footRX: -15, footLR: -20, footRR: 20, headR: -8, armLU: 55, armLL: 140, jaw: .6 })); a.layer(t => ({ headY: -abs(sin(t * 13)) * 1.8, jaw: abs(sin(t * 13)) * .2 })); yield 1.15; a.dropLayers();
    a.set(a.face('determined', { hipY: 15, squash: -.1, bend: 10 }), 1.2); yield .28; a.set(a.face('happy', { hipY: -2, squash: .05, headR: 5 }), 1.2); yield* leap(a, { style: 'hop' }); yield .2; yield* walkTo(a, a.homeX, 'walk');
  } },
  enter: { label: 'Grand entrance', note: 'Sneaks in on tiptoe, spots you, startles with joy and says hello.', anywhere: true, side: true, *run(a) {
    a.x = -110 + (a.edge || 0); a.view = 'side'; a.dir = 1;
    yield* walkTo(a, a.homeX - 250 + (a.edge || 0) * .5, 'sneak');
    a.set(a.face('curious', { headR: 10, yaw: .8, lookX: 1, bend: 6 })); yield .75;
    yield* leap(a, { style: 'scared' }); yield .25;
    a.set(a.face('excited', { headR: 6 })); yield .35; yield* walkTo(a, a.homeX, 'run');
    a.name = 'hello'; yield* PERF.hello.run(a);
  } },
  /* ------------------------------------------------ locomotion */
  walk: { label: 'Walk', note: 'Weight shifts over the planted foot, hips and shoulders counter-rotate, the head stays level and the tail trails.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    yield* walkTo(a, L + 60, 'walk', { keepSide: true }); yield .5;
    yield* walkTo(a, R - 60, 'walk', { keepSide: true }); yield .5;
    yield* walkTo(a, a.homeX, 'walk'); a.set(a.face('happy', { headR: 6 })); yield .4;
  } },
  run: { label: 'Run', note: 'Leans in, flights between strides, ears streaming back. Reversing at speed digs in and skids.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    yield* walkTo(a, R - 40, 'run', { keepSide: true }); yield .2;
    yield* lo.moveTo(L + 120, 'run', { pass: true });
    yield* lo.moveTo(R - 120, 'run', { pass: true });
    yield* walkTo(a, a.homeX, 'run'); a.set(a.face('joy', { headR: 6 })); yield .6;
  } },
  skip: { label: 'Skip', note: 'A joyful bouncing gait: big arm swings, long hops and a wagging tail.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    yield* walkTo(a, L + 60, 'skip', { keepSide: true }); yield .3;
    yield* walkTo(a, R - 60, 'skip', { keepSide: true }); yield .3;
    yield* walkTo(a, a.homeX, 'skip'); yield .4;
  } },
  sneak: { label: 'Sneak', note: 'Crouched tiptoe with high careful steps, arms tucked and eyes forward.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    yield* walkTo(a, L + 100, 'sneak', { keepSide: true }); yield .6;
    a.set(a.face('curious', { lookX: 1, headR: 8 })); yield .6;
    yield* walkTo(a, a.homeX, 'sneak'); yield .4;
  } },
  trudge: { label: 'Trudge', note: 'A sad, heavy gait: head low, arms limp, short dragging steps.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    yield* walkTo(a, L + 120, 'trudge', { keepSide: true }); yield .6;
    yield* walkTo(a, a.homeX, 'trudge'); yield .5;
  } },
  trans: { label: 'Transitions', note: 'Stand, walk, run, jump on the move, slow down, stop, jump from standing, return to idle. One continuous body.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    const sp = R - L; yield* walkTo(a, L, 'walk', { keepSide: true }); a.turn('side', 1); yield .35;
    lo.drive(1, 'walk'); yield () => a.x > L + .1 * sp; lo.drive(1, 'run'); yield () => a.x > L + .22 * sp;
    yield* leap(a, { style: 'runleap' }); yield* lo.moveTo(R, 'walk'); yield () => !lo.on; yield .45;
    yield* leap(a, { style: 'hop', view: 'side' }); yield .3;
    yield* walkTo(a, a.homeX, 'walk'); yield .3;
  } },
  hop: { label: 'Happy hop', note: 'A quick joyful bounce: crouch, stretch, tuck, soft landing.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    yield* leap(a, { style: 'hop' }); yield .5; yield* leap(a, { style: 'hop', hs: .8 }); yield .3;
  } },
  bigjump: { label: 'Big jump', note: 'A full-power leap with a deep wind-up, apex float and heavy landing.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    yield* leap(a, { style: 'big' }); yield .5; yield* leap(a, { style: 'big', hs: .8 }); yield .3;
  } },
  star: { label: 'Star jump', note: 'Arms and legs fling wide at the top of the jump.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    yield* leap(a, { style: 'star' }); yield .5; yield* leap(a, { style: 'star', hs: .8 }); yield .3;
  } },
  startle: { label: 'Startled jump', note: 'No wind-up: he leaps from a fright, fur on end, then lands trembling.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    yield* leap(a, { style: 'scared' }); yield .5; yield* leap(a, { style: 'scared', hs: .8 }); yield .3;
  } },
  flip: { label: 'Front flip', note: 'Wind-up, launch, one full tuck rotation and a crouched landing.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    yield* leap(a, { style: 'flip', view: 'side', dir: 1 }); yield .45; yield* leap(a, { style: 'flip', view: 'side', dir: 1, hs: .85 }); yield .4; a.turn('front'); yield .3;
  } },
  runleap: { label: 'Running leap', note: 'Takes a run-up, springs off, keeps his momentum and lands back in stride.', anywhere: true, side: true, *run(a) {
    const [L, R] = stageSpan(a), lo = a.loco;
    const sp = R - L; yield* walkTo(a, L, 'walk', { keepSide: true }); a.turn('side', 1); yield .3; lo.drive(1, 'run'); yield () => a.x > L + .25 * sp;
    yield* leap(a, { style: 'runleap' }); yield* lo.moveTo(R - 20, 'run'); yield () => !lo.on; yield .3; yield* walkTo(a, a.homeX, 'walk');
  } },
  drive: { label: 'Drive', note: 'You are steering: walk, run, reverse, stop and jump. Everything blends because it is one continuous gait.', anywhere: true, side: true, *run(a) {
    a.turn('side', a.dir || 1); a.set(a.face('happy'), 1); yield* forever();
  } },
  /* ------------------------------------------------ touch reactions */
  pet: { label: 'Head pat', note: 'Melts into your hand: eyes close, ears flatten, tail swishes.', anywhere: true, *run(a) {
    a.set(a.face('happy', { openL: 0, openR: 0, happy: .9, headR: 9, headY: 3, headQ: -.07, pitch: .35, earL: 32, earR: 32, blush: .8, smile: 1, jaw: -.25, hipY: 3, tail: 15, tailCurl: 28, armLU: 38, armLL: 80, armRU: 38, armRL: 80 }));
    a.layer(t => ({ headR: sin(t * 5) * 5, bend: sin(t * 5 - .6) * 2.5, tail: sin(t * 5 - 1.2) * 11 })); const p = a.headPoint(122, 4); a.fx && a.fx.hearts(p[0], p[1], 4); yield 1.8;
  } },
  boop: { label: 'Nose boop', note: 'Goes cross-eyed at your finger, then wrinkles his nose.', anywhere: true, *run(a) {
    a.set(a.face('surprised', { cross: 1.1, lookY: .8, headR: -3, headY: 1, pitch: -.35, jaw: -.5, pucker: .4, eyeScale: 1.1 }), 1.7); a.kick('headQ', -1.3); a.kick('nose', 14); yield .8;
    a.set(a.face('joy', { headR: 10, jaw: .35, nose: .5, frontL: 1, ...a.hand('L', 101, 56, 10, true), blush: 1 })); a.layer(t => ({ headY: -abs(sin(t * 14)) * 1.2, whisk: sin(t * 20) * 4 })); yield 1.2;
  } },
  tickle: { label: 'Belly tickle', note: 'Squirms away and laughs.', anywhere: true, *run(a) {
    a.set(a.face('joy', { hipX: -5, hipY: 4, bend: -8, headR: -10, frontL: 1, ...a.hand('L', 108, 76, 20), ...a.hand('R', 77, 76, 20), blush: .8 }), 1.4);
    a.layer(t => ({ hipX: sin(t * 17) * 4.5, bend: -sin(t * 17 - .8) * 5, headR: sin(t * 17 - 1.5) * 5, squash: abs(sin(t * 17)) * -.045, footLY: -Math.max(0, sin(t * 17)) * 7, jaw: abs(sin(t * 17)) * .3, tail: sin(t * 17) * 13 })); yield 1.5;
  } },
  tailtouch: { label: 'Tail tap', note: 'Whips round to check who touched his tail, then grins at you.', anywhere: true, *run(a) {
    a.set(a.face('surprised', { tail: 40, tailCurl: 28, fluff: .28, squash: .06, headY: -2 }), 1.8); a.jump(7); yield .4;
    a.set(a.face('curious', { yaw: -1.25, headR: -14, bend: -11, lookX: -1.25, lookY: .6, tail: 26, tailCurl: 18 })); yield 1;
    a.set(a.face('silly', { headR: 8, yaw: 0 }), 1.1); a.layer(t => ({ tail: sin(t * 12) * 12 })); yield 1;
  } },
  /* ------------------------------------------------ reach for a letter bubble */
  reach: { label: 'Pop a letter', note: 'Looks, walks over if needed, crouches, jumps only if he must, and pops it.', anywhere: true, side: true, *run(a, b) {
    if (a.view !== 'front') { a.turn('front'); yield .15; }
    a.look = () => [b.x, b.y];
    a.set(a.face('curious')); yield .35;
    const side = b.x >= a.x - 8 * a.U ? 'L' : 'R', A = VIEW.front.arm[side];
    const goal = clamp(b.x - (A.s[0] - 94) * a.U - (side === 'L' ? 1 : -1) * 66, 190 - (a.edge || 0) * .3, 940 - (a.edge || 0));
    if (Math.abs(goal - a.x) > 60) { a.look = null; yield* walkTo(a, goal, Math.abs(goal - a.x) > 260 ? 'run' : 'walk'); a.look = () => [b.x, b.y]; }
    const ry = a.fromStage(b.x, b.y)[1], reachR = A.l1 + A.l2 + 8;
    const rise = Math.max(0, A.s[1] - reachR * .8 - ry);
    const dirx = side === 'L' ? 1 : -1, aim = () => { a.aim = { side, x: b.x, y: b.y }; };
    const touching = () => a.aim && a.aim.w > .97 && a.aim.gap < 3;
    if (rise > 3) {
      const h = Math.min(rise, 64);
      a.set(a.face('determined', { hipY: 13, squash: -.12, bend: dirx * 3, armLU: -5, armLL: -30, armRU: -5, armRL: -30 }), 1.3); yield .3;
      a.set(a.face('excited', { bend: dirx * 6, tail: 28, armLU: 30, armLL: 50, armRU: 30, armRL: 50, frontL: 1 }), 1.6); aim(); a.jump(h);
      yield () => touching() || (a.vy <= 0 && a.aim.w > .97) || !a.airborne; a.fx && a.pop(b);
      a.pose({ openL: 0, openR: 0, happy: 1, jaw: .8 }); yield .08; a.release(); yield () => !a.airborne;
    } else {
      a.set(a.face('determined', { lean: -dirx * 4, bend: -dirx * 4, ['arm' + side + 'U']: 10, ['arm' + side + 'L']: 60 }), 1.2); yield .24;
      a.set(a.face('excited', { bend: dirx * 8, lean: dirx * 5, hipY: Math.max(0, (ry - 62) * .7), frontL: 1 }), 1.5); aim();
      let wait = 0; yield () => (wait += STEP) > .45 || (wait > .2 && touching()); a.fx && a.pop(b); yield .16; a.release(); a.kick('arm' + side + 'H', -380); yield .12;
    }
    a.look = null; a.set(a.face('joy', { headR: dirx * 9, armLU: 65, armLL: 150, armRU: 65, armRL: 150 })); a.layer(t => ({ hipY: abs(sin(t * 10)) * 2.5, tail: sin(t * 10) * 12 })); yield .9; a.dropLayers();
    if (Math.abs(a.x - a.homeX) > 30) yield* walkTo(a, a.homeX, 'walk');
  } }
};
