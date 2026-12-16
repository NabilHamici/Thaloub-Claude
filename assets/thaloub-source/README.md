# Thaloub performance rig

Open `dist/thaloub-studio.html` in a browser. Rebuild after edits with `python3 build.py`.

| File | Role |
|---|---|
| src/art-front.js, src/art-side.js | Character artwork (path data from the supplied HTML) |
| src/rig.js | Channel values -> SVG: torso/tail bend, flexible limbs, face rig, mouth |
| src/actor.js | Springs, jump weight, secondary motion, idle life, walk/run, performance runner |
| src/acts.js | All performances (edit this to direct him) |
| src/fx.js, src/app.js, src/page.html | Demo only: effects, bubbles, controls |
| src/original-core.js, src/original.js | Demo only: the original rig for comparison |

## Using it in a product
Load art-front, art-side, rig, actor, acts (and fx if you want the effects), then:

    const actor = new Actor({ front: new FoxView('front', svgGroup), side: new FoxView('side', svgGroup) }, null);
    actor.play('hello');
    // each frame: actor.update(seconds)

## Adding a performance
    wink: { label: 'Wink', note: '...', *run(a) {
      a.set(a.face('happy', { headR: 8, openR: 0 })); yield .6;
      a.pose({ openR: 1 }); yield .5;
    } }
`set` replaces the pose, `pose` merges into it, `yield` waits in seconds, `jump(h)` leaves the ground,
`layer(fn)` adds oscillation, `hand(side, x, y)` places a paw.

## Phase 2: locomotion
- `src/loco.js` is one continuous controller: speed with limited, smoothed acceleration; cadence, stride, foot lift, bob, lean, arm swing, ears and tail all follow speed, so walk and run are the two ends of one range.
- Feet are planted by construction (anchored in world space during stance), so they cannot slide. Measured stance drift while walking: 0.03 px per frame; it only appears on purpose during a skid.
- Styles: walk, run, skip, sneak, trudge. Jumps: hop, big, star, startle, front flip, running leap, each with anticipation, take-off, rise/apex/fall poses, landing and recovery. A moving jump keeps its momentum and resumes the gait.
- Studio: Locomotion and Jumping sections, drive mode (arrows/A-D, Shift, Space, on-screen pad), frame step, motion read-out, showreel entries, and a comparison with the original rig (front view only, no gait, so it glides and hops).

## Phase 3: Link-style run and jump
- Run: low duty factor (real flight between strides), heel kicks up behind then the knee drives through high and the foot strikes heel first (keyframed swing path); body bob added after the springs so it lands on the beat (lowest at mid-stance, highest in flight); forward lean 21°; compact bent-elbow arm pump that stays at chest height.
- Jump: drive-mode jumps are queued: standing he crouches first, running he pushes off the next planted foot. Running leap: lead knee tucked, trail leg kicked back, arms in opposition, lead leg reaches for the ground, lands straight back into stride on that foot. Air pose mirrors to whichever foot pushed off.
- Only the plain walk/run styles get the new run (skip, sneak and trudge are unchanged). Previous versions: backup/loco.before.js, backup/actor.before.js.

## Run scene
`dist/thaloub-run.html`: Thaloub alone in a side-scrolling meadow (src/scene.html + src/scene.js, built by build.py). Camera follows him, parallax background, logs and rocks he auto-jumps, footprints at every foot plant, distance posts every 5 m, ¼× / ½× speed, pause and frame step. Keys: arrows or A/D (Shift to run), Space to jump; tap the meadow to jump.

## Phase 4: run matched to the Link run-cycle reference
- Cadence lowered to about 1.8 strides a second for a bouncier, punchier run; bigger body bob; lean reduced to 13° (more upright, like the reference).
- Heel kick exaggerated: the boot flicks up behind almost to the seat, then the knee punches forward and the foot drops under the body.
- Arm pump widened: fists punch forward to chest height with the forearm nearly level, the back arm swings well behind the hip.
- New channels shL / shR (rig.js, actor.js): while running in side view the near shoulder slides to mid-body so the near arm can swing fully; it eases back when he stops. Previous rig: backup/rig.before.js.
