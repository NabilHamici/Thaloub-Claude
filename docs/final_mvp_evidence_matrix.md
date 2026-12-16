# Final MVP evidence matrix — Osratouna Al-Fatha / Thaloub

**Date:** 2026-12-14  
**Authority:** `docs/Osratouna_Fatha_Bible_v2.pdf` (35 pages)  
**Product demo to film:** `docs/full_app_iphone_ipad_walkthrough.md` (full iPhone + full iPad, all nine steps). This matrix does **not** treat those files as already recorded.  
**Code + docs audited:** `lib/` entry flow, Home, Path, nine engines, Observer/Profiles, splash/icons; companions `mvp_completion_checklist.md`, `mvp_gap_analysis.md`, `stage6_compliance_audit.md`, `observation_progress_audit.md`, `character_foley_audit.md`, `stage6_device_test_plan.md`, `decisions.md`.

**Five separate statuses** (never collapsed into one “done”):

| Column | Means |
|---|---|
| **Code** | Present in the working tree |
| **Auto** | An automated test for this behaviour has passed on the host |
| **Sim** | Seen on an iOS simulator |
| **Device** | Seen on a physical device |
| **Owner** | Owner has approved the behaviour (not the same as “I saw it”) |

Other labels used beside those columns: **Deferred** (PDF §2.2 — do not film as shipped), **Open** (product/specialist decision still open), **Pending** (not yet confirmed).

A recording does **not** by itself set Device or Owner to Yes. OFF-01 and PERF-01 stay in the rows below and in `final_mvp_recording_plan.md`. They are not walkthrough chapters.

---

---

## Owner confirmation on physical devices (2026-12-15) — supersedes the Device / Owner columns below

The owner personally tested every scenario in this matrix on a **real iPhone and a real iPad** and confirmed it.
This is the owner's confirmation; it is separate from the 14 published recordings, which are all **simulator** captures.

| Scenario | Device | Owner |
|---|---|---|
| SPLASH-01, HOME-01…04, NAV-01 | Verified on real device | Approved |
| STEP-1 … STEP-9 (incl. **Step 7 resume after force-close**) | Verified on real device | Approved |
| OBS-01 adult gate / Observer, PROFILE-01 child profiles | Verified on real device | Approved |
| PROBE-03 reading score 0/1/2, PROBE-02 baseline blocked after path | Verified on real device | Approved |
| RESULT-01 results + local export, EVENT-01, TAP-01 | Verified on real device | Approved |
| SAVE-01 save/restore after closing, REWARD-01 stars | Verified on real device | Approved |
| AUDIO-01 audio incl. offline, AR-01, RTL-01, UI-01 | Verified on real device | Approved |
| **OFF-01** clean install + full adventure in Airplane Mode | Verified on real device | Approved |
| **PERF-01** release-build performance | Verified on real device | Approved |
| RET-01 48-h review flow | Verified on real device | Flow approved · transfer word **open decision S-1** |
| PROBE-01 optional baseline cold read | Verified on real device | Flow approved · making it mandatory is **open decision P-2** |

Still separate and unchanged: the open listening/product decisions in §B.6 (they are decisions, not tests), and the
signed release build / commit history, which need the owner's authorisation (T-4, T-5, T-10).
What the simulator recordings show: `docs/final_mvp_recording_checklist.md` → “Recording delivery status”
(Step 7 resume and the 0/1/2 scoring gate are verified on device but are not visible in the videos).

---

## A. Exact production routes (do not confuse with the Design Gallery)

### A.1 Adult / Observer area (OBS-01) — production path

1. Reach **Home** (`HomeScreen`).
2. **Long-press** the **gear / settings** icon (top bar, left in RTL layout; widget key `home_gear_hold`).
3. Adult gate dialog appears: title **«للكبار فقط»**, a two-digit sum, three answer buttons (`adult-gate`).
4. Tap the **correct sum**. Wrong answer or Cancel → stays on Home.
5. Navigates to **«ملفات الأطفال»** (`ProfilesScreen`).

From that screen, production buttons:

| Button label (Arabic) | Screen | Key |
|---|---|---|
| **قراءة باردة قبل الخطوة ١** | `ColdReadScreen` (baseline) | `cold-read-open` |
| **مراجعة بعد ٤٨ ساعة** | `RetentionReviewScreen` | `retention-open` |
| **نتائج التعلّم لهذا الطفل** | `ChildLearningResultsScreen` | `learning-results-open` |

Also: add / switch / reset / delete child profiles.

**Not the Observer path**

| Gesture | What it actually does |
|---|---|
| **Short tap** gear | Thaloub says «للأهل فقط» only — **does not** open adult area |
| **Long-press star chip** | Opens **Design Gallery** in **debug builds only** (`kDebugMode`) — temporary QA gallery, **not** learning results |

If you previously only saw a gallery, you long-pressed the **stars**, not the **gear**.

### A.2 Post–Game 4 / independent reading score (in Step 9)

During Step 9 «read alone» phase: **long-press the top-right corner** → AdultGate → score 0/1/2 → save. Then meaning/painting continues. Implemented in `trail_screen.dart`.

### A.3 Child path to games

Home → CTA **«هَيّا نُكْمِل»** or open adventure card → `AdventurePathScreen` (9 steps) → tap step card → `StepLauncher` → game/intro.

Cold start: native launch → Flutter `SplashGate` → `ProfileGate` (picker if multiple) → Home.

---

## B. Requirement → proof matrix

### B.1 Shell, Home, Path (PDF p5–7, p14)

| ID | PDF | Expectation | Impl? | Where / route | Evidence needed | Status |
|---|---|---|---|---|---|---|
| HOME-01 | p5, p7 | Flutter shell; Home + CTA «هَيّا نُكْمِل» into Fatha path | Yes | Home → CTA | Video: Home + tap CTA → Path | Code · Auto · Device (UI) · Needs video |
| HOME-02 | p7, p14 | Home does not reveal target word رَسَمَ | Yes | Home cards/CTA; empty `word` | Screenshot Home; no «رَسَمَ» on cards | Code · Auto · Needs screenshot |
| HOME-03 | p5, p7 | Path RTL; adventure available; others locked / قريبًا | Yes (product reading: 4 Home cards + 9-step path) | Home 1 open / 3 locked; Path 9 steps | Video: locked tap «قَريبًا» + Path rail | Code · Auto · Open decision P-3 · Needs video |
| HOME-04 | p5 | Immersive; exit not accidental | Yes | Two-tap exit in games | Short clip: one tap ring, second tap exits | Code · Auto · Needs video |
| SPLASH-01 | Phase 2 / brand | Animated splash; official icon | Yes | Cold launch; home screen icon | Video cold start + screenshot springboard icon | Code · Auto · Device (owner confirmed) |
| NAV-01 | p7 | Returning Home / resume / profile switch does not replay splash | Yes | Once-per-process `SplashGate` | Video: Home → Path → back; kill not required | Code · Auto · Needs video |

### B.2 Engines & nine-step journey (PDF p5, p9–15; client path)

| ID | Step | Expectation | Impl? | Route | Evidence | Status |
|---|---|---|---|---|---|---|
| STEP-1 | 1 إِسْمَعْ رَ | Letter intro رَ; first-time full; replay skippable | Yes | Path card 1 | Short clip start + skip on replay | Code · Auto · Owner played · Needs focused video |
| STEP-2 | 2 لُعْبَة رَ | Thaloob Run: auto-run, tap jump, no game-over | Yes | Path card 2 | Short mid-run clip + jump | Code · Auto · Owner played · Needs focused video |
| STEP-3 | 3 إِسْمَعْ سَ | Letter intro سَ | Yes | Path card 3 | Short intro clip | Code · Auto · Owner played · Needs focused video |
| STEP-4 | 4 لُعْبَة سَ | Pop & Catch balloons | Yes | Path card 4 | Short catch + wrong bounce | Code · Auto · Owner played · Needs focused video |
| STEP-5 | 5 إِسْمَعْ مَ | Letter intro مَ | Yes | Path card 5 | Short intro clip | Code · Auto · Owner played · Needs focused video |
| STEP-6 | 6 لُعْبَة مَ | Factory Pop & Catch | Yes | Path card 6 | Short catch clip | Code · Auto · Owner played · Needs focused video |
| STEP-7 | 7 التَّمْييز | Magic painting / TAMYIZ; resume replays full teaching then the saved round | Yes | Path card 7 | Chapter `*_05`: first intro, then force-quit, then resume («وَجَدْتُها!», «الآنَ دَوْرُك!», paint kept) | Code: Yes. Auto: host tests exist. Sim: not a sign-off. Device: **Pending** until the owner confirms iPhone **and** iPad. Owner: **No** |
| STEP-8 | 8 الوَصْل | Al-Wasl; ر separate, سم joined; RTL drag | Yes | Path card 8 | Screenshot shaped word + short drag | Code · Auto · Owner confirmed · Needs screenshot (+ optional short video) |
| STEP-9 | 9 مسار الصوت والقراءة | Guided blend → independent silent read → adult score → meaning payoff (Thaloub paints) | Yes | Path card 9 | Video: silent read → gate → score → paint | Code · Auto · Needs video (critical) |

**Deferred engines (do not record as shipped):** ENG-G03 Search & Discover, ENG-G04 Drag & Build (p5 §2.2).

### B.3 Observation, progress, rewards (PDF p5–6, p13–14, p24–28)

| ID | PDF | Expectation | Impl? | Route | Evidence | Status |
|---|---|---|---|---|---|---|
| OBS-01 | p5, p13, p28 | Hidden adult Observer; no ASR | Yes | Long-press gear → sum | Video: short tap fails; long-press + sum works | Code · Auto · Needs video |
| PROBE-01 | p7, p27–28 | Baseline cold read: no word audio, no meaning image. **P-2 still open — not a mandatory acceptance item** | Yes | Adult area → قراءة باردة قبل الخطوة ١ | Optional only. Not a walkthrough chapter. Do not reset a child to film it | Code: Yes. Auto: Yes. Sim: not claimed. Device: not required for this demo. Owner: **No** (decision open) |
| PROBE-02 | p28 | Baseline blocked after path opened | Yes | After CTA / path progress | Video: same button shows blocked text | Code · Auto · Needs video |
| PROBE-03 | p13–14, p28 | Post-training independent read scored 0/1/2 | Yes | Step 9 long-press corner | Part of STEP-9 video | Code · Auto · Needs video |
| RET-01 | p3, p28 | 48-h retention review for رَ سَ مَ | Yes | Adult → مراجعة بعد ٤٨ ساعة | Video after step 9 (may show pending date) | Code · Auto · Needs video; transfer word **Open decision S-1** |
| RESULT-01 | p24–25, p32 | Per-child results + local export | Yes | Adult → نتائج التعلّم → نسخ التقرير (JSON) | Video + paste JSON into Notes (redact nicknames) | Code · Auto · Needs video |
| SAVE-01 | p6 | Force-close resumes checkpoint | Yes (sim 12/12) | Mid-game kill → relaunch → reopen step | Hardware video for ≥1 game + Step 7 | Sim · Needs Device video |
| REWARD-01 | p5 | Stars once; no re-grant on replay | Yes | Replay finished step | Video: star count unchanged | Code · Auto · Needs video |
| EVENT-01 | p6, p28 | Attempts / hints / duration logged | Yes | Results attempts section / export JSON | Screenshot results or JSON snippet | Code · Auto · Needs screenshot |
| PROFILE-01 | p24 | Multi-child isolation | Yes | Adult add/switch child | Video: two profiles, separate stars | Code · Auto · Needs video |

### B.4 Audio, Arabic, offline, performance (PDF p5–6, p15, p22, p27, p29)

| ID | PDF | Expectation | Impl? | Evidence | Status |
|---|---|---|---|---|---|
| AUDIO-01 | p5, p27 | One voice; no overlap; offline | Yes | Rapid-tap sound control in game; record with volume up | Code · Auto · Needs Device video |
| AR-01 | p22, p29 | Shaping golden cases on device | Host goldens | Screenshot Step 8 «رَسَمَ» on iPhone | Auto · Needs Device screenshot |
| RTL-01 | p22 | Logical RTL drag never mirrored | Yes | Step 8 short drag right→left | Code · Auto · Needs video/screenshot |
| OFF-01 | p6 | Airplane Mode clean install finishes FTH-01 | No network client in `lib/` | **Not** the walkthrough. Release install, uninstall first, Airplane Mode, Wi‑Fi off | Code: Yes (no network). Auto: N/A. Sim: not this test. Device: **Not passed**. Owner: **No** |
| PERF-01 | p29 | Profile/release on the device matrix | Not measured here | **Not** the walkthrough. `--profile` or release; steps 2 and 8; iPad and Android still outstanding | Code: N/A. Auto: N/A. Sim: not a perf pass. Device: **Not passed**. Owner: **No** |
| TAP-01 | p6 | Double-tap ≠ double attempt | Yes | Double-tap bubble; one attempt in export | Code · Auto · Needs short video + export check |
| UI-01 | p27 | ≥48 dp targets; tablet landscape | Host tests | Optional iPad later | Auto · Needs Device (tablet still open) |

### B.5 Explicitly deferred / not MVP (do not claim)

| Item | PDF | Record as |
|---|---|---|
| Cloud sync / parent dashboard | p5 §2.2 | Deferred — results screen is **not** a dashboard |
| Subscriptions / billing | p5 §2.2 | Deferred |
| CMS / remote config / A/B | p5 §2.2 | Deferred |
| ASR / automatic speech scoring | p5 §2.2 | Deferred — human 0/1/2 only |
| Adventure 25 / economy / long songs | p5 §2.2 | Deferred |
| G03 / G04 engines | p5 §2.2 | Deferred |

### B.6 Open listening / product decisions (not closed by recording alone)

From `mvp_completion_checklist.md` §3: H-1…H-6, U-1, V-1, V-2, S-1…S-4, P-2, P-3, P-4, P-9, P-11, T-4/T-5/T-10.  
Recordings may **document** current behaviour; they do not replace owner ear-approval.

---

## C. Suggested evidence type by feature

| Feature | Prefer |
|---|---|
| Splash, icon, Home layout, Arabic shaping | Screenshot (+ short splash video) |
| Navigation, Observer gate, resume, Step 9 probe, audio no-overlap | Video with audible phone volume |
| Learning export | Video of copy + screenshot of redacted JSON in Notes |
| Full nine-game playthroughs | **Not required** — owner already played; use focused clips only |

---

## D. Requirements without a clean “pass” proof path today

| Gap | Why |
|---|---|
| OFF-01 / PERF-01 on full device matrix | Physical Android + tablet not run; iPhone evidence still needed under Airplane Mode / profile |
| Transfer word in 48-h review | Specialist bank S-1 not present — UI correctly shows unavailable |
| Mandatory baseline (P-2) | Still optional / adult-started. Not in the walkthrough. Do not reset profiles for it |
| Finished games cannot be re-filmed | After steps 2, 4, 6, 7, 8, 9 complete, the path card plays the iris only. Chapters must be recorded on the first play of `عرض` |
| Physical iPad | Not attached during this doc pass. `IPAD_*` files are specified for hardware. Simulator rehearsal is not device proof |
| Home 4-card vs PDF “path cards” wording (P-3) | Product interpretation documented; confirm if needed |
| Intro length 15–22 s on device | Host estimate step 1 ≈ 24 s; needs timed device clip if strict DoD |
| Signed release IPA/APK + commits | Needs owner authorisation (T-4/T-5/T-10) |

These are called out in the recording plan as optional or “document current state,” not as proof of completion.
