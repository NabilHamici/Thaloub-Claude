# Thaloub Intro — Creative Animation Redesign

## Overview

Replaces the single-blend exponential pose interpolation with a per-channel spring physics system, idle life behaviors, and a scripted performance engine. All four intro scenes now feature expressive character animation while preserving the exact educational sequence, voice ordering, HTML transitions, and completion behavior.

## Architecture

### New Files

| File | Purpose |
|------|---------|
| `lib/character/thaloob/thaloob_springs.dart` | Per-channel spring physics, secondary motion, idle life |
| `lib/character/thaloob/thaloob_performances.dart` | Performance engine + pre-built scene performances |

### Modified Files

| File | Change |
|------|--------|
| `lib/character/thaloob/thaloob_flame_component.dart` | Spring integration replaces single-blend `_tick()` |
| `lib/character/thaloob/thaloob_rig.dart` | 12 new poses added to `kPoseView` and `applyPose()` |
| `lib/character/thaloob/thaloob.dart` | Barrel exports for new files |
| `lib/engines/clip/ra_clip_game.dart` | Performance triggers wired into all 4 scene phases |

## Character Foundation

### Spring Physics (thaloob_springs.dart)

Each joint channel has independent `[rest, frequency, damping]`:

| Channel Group | Freq (Hz) | Damping | Character |
|--------------|-----------|---------|-----------|
| Body (by, brot, sx, sy) | 3.2 | 0.52 | Firm, responsive |
| Head (hr, hp) | 2.7 | 0.60 | Smooth follow |
| Ears (el, er) | 3.6 | 0.36 | Bouncy, low damp |
| Tail (tt) | 1.7 | 0.50 | Slow, wagging |
| Eyes (ex, ey, blink) | 9.0 | 0.82 | Snappy |
| Mouth (mo, mw) | 9.0 | 0.72 | Crisp speech |

**Spring step**: `v += (w^2 * (target - x) - 2*z*w*v) * dt; x += v * dt`

**Secondary motion**: Ears and tail react to head/hip acceleration via velocity-driven spring kicks.

**Kick impulses**: `kickEars(vel)`, `kickTail(vel)`, `kickBody(vel)`, `kickHead(vel)`, `kickSquash(vel)`, `kickArms(vel)` — add velocity to spring channels for reactive effects.

### Idle Life

- **Breathing**: Sine-wave body expansion at ~0.18 Hz
- **Blinks**: Varied intervals (2–5s) with 15% double-blink probability
- **Eye saccades**: Random gaze shifts every 1.5–4s
- **Ear flicks**: Random spring kicks every 3–7s
- **Seeded PRNG**: Mulberry32 for deterministic behavior

### Performance Engine (thaloob_performances.dart)

`ThaloobPerformance`: Named sequence of `PerfStep(pose, duration, onEnter?)`.
- Supports looping moods and one-shot moments
- `onEnter` callbacks fire spring kicks for reactive effects
- Runner advances through steps, returns current pose for spring targeting
- Starting a new performance cancels the current one

## Scene Performances

### Scene 1 — Entrance & Present

| Phase | Performance | Poses | Notes |
|-------|------------|-------|-------|
| Walk | — | `skipRun` | Joyful skip gait with leg cycling |
| Walk end | `introEntrance()` | skipRun → stumble → surprised → hello | Spring kicks on stumble (ears, tail, squash) |
| Present (VO) | `introPresentLetter()` | talking → point → talking → proud | Looping during voice |
| Pre-wipe | `listeningMood()` | listening with nod kicks | Looping hold |

### Scene 2 — Says Ra

| Phase | Performance | Poses | Notes |
|-------|------------|-------|-------|
| Says (VO) | `talkingMood()` | talking gestures | Looping during explanation |
| Post-voice | `curiousMood()` | curious hold | Looping between pronunciations |
| Each letter | `affirmativeNod()` | excited → nod → proud | One-shot with head/squash kicks |
| Between reps | `curiousMood()` | curious | Looping |
| Pre-wipe | `listeningMood()` | listening | Transition mood |

### Scene 3 — Word Discovery

| Phase | Performance | Poses | Notes |
|-------|------------|-------|-------|
| Enter | `anticipation()` | curious → listening | Looping |
| Voice trigger | `discoveryReaction()` | surprised → excited → point → proud | Spring kicks on surprise |
| Hold | `proudMood()` | proud | Looping after discovery |

### Scene 4 — Your Turn

| Phase | Performance | Poses | Notes |
|-------|------------|-------|-------|
| Turn (VO) | `encouragement()` | talking → listening | Looping |
| Letter pulse | `encourageClap()` | excited → nod → excited | Body kicks |
| Success | `celebration()` | hopLand → hopUp → celebrate → excited | Full physics hop with spring kicks |
| After 1.8s | `goodbyeWave()` | hello → proud | Warm farewell |

## New Poses

12 poses added to `thaloob_rig.dart`:

| Pose | View | Description |
|------|------|-------------|
| `curious` | front | Head tilt, wide eyes, one ear up, lean forward |
| `listening` | front | Lean in, ears forward, subtle nods |
| `talking` | front | Animated speech with mouth oscillation, gestural arms |
| `proud` | front | Chest out, chin up, hands on hips |
| `surprised` | front | Wide eyes, ears up, startled arms |
| `excited` | front | Bouncy, big eyes, mouth open, arms up |
| `celebrate` | front | Victory arms, bouncing, joy expression |
| `hello` | front | Big wave with shoulder-to-paw motion, tail wagging |
| `nod` | front | Affirmative nod with quick pitch |
| `hopUp` | front | Jump launch, stretched |
| `hopLand` | front | Landing squat, compressed |
| `skipRun` | side | Joyful skip gait with leg cycling and arm swings |

## Preserved Behavior

All of the following are unchanged:

- 4 scenes in exact order with same educational purpose
- Voice audio files, playback order, timing, synchronization
- Letter pulse behavior (HTML bump easing)
- HTML colour-band wipe transitions (stinger system)
- Completion/navigation callbacks
- Full-bleed responsive layout
- Phase state machine logic
- Audio-driven scene progression (voiceBusy/voiceDone gating)

## Test Results

All 11 intro-specific tests pass:
- `clip_intro_parity_test.dart` (4 tests) — easing, constants, camera/poses, seek marks
- `intro_scene_sequence_test.dart` (3 tests) — voice order, failed clip recovery, HTML bump/wipe
- `intro_scene4_sequence_test.dart` (4 tests) — scene 4 sequence, exit behavior, failed clip, pulse reuse

Full test suite: 1 pre-existing failure in `adventure_audio_session_test.dart` (unrelated finder issue), all other tests pass.
