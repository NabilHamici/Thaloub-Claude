# Adult observation and learning-progress audit

Date: 2026-12-14. Spec: `docs/Osratouna_Fatha_Bible_v2.pdf`. Companion:
`docs/stage6_compliance_audit.md`, `docs/stage6_remaining_work.md`.

## Claude session note

The Cursor/Claude tab titled **Thaloub Home and Adventure ui polish**
(`e1584ab7-…`) was **not** working on this audit when it hit the 5-hour
limit. Its last unfinished work was a Home screen redesign and rewriting
`home_screen_test.dart`. That UI polish is **left unfinished** here on
purpose.

Stage 6 session `8eb3ef3c-…` had already implemented baseline cold read,
post-Game-4 independent reading + adult score, retention review, and
mastery rows. This pass verified those pieces and filled the adult
**results review + local JSON export** gap.

## A. Cold-read assessments

| Item | Status |
|---|---|
| Adult-started baseline before the path (`FTH-01-baseline`, kind `baseline_cold_read`) | Present. Optional. Refused after `pathSeen` or path progress > 0. **Not made mandatory.** |
| After Game 4 / before meaning picture (`FTH-01-post-game4`, kind `cold_read`) | Present on step 9 «read alone»; adult scores behind the gate; meaning canvas waits. |
| Independent reading ≠ gameplay | Present. Games write training attempts only; evidence only via adult APIs. |
| Per-child isolation | Present (store + tests). |

Product decision still open (P-2): whether baseline should become mandatory
before the path. Not changed without approval.

## B. Adult-facing learning results

| Item | Status |
|---|---|
| Observer behind adult gate (OBS-01) | Present. |
| Score 0 / 1 / 2 | Present on baseline, post-Game-4, and 48-h review. |
| Review recorded evidence per child | **Added**: `ChildLearningResultsScreen` from the adult area (`learning-results-open`). Lists evidence, attempt count, mastery; path stars. |
| Full parent analytics dashboard | **Out of MVP** (PDF p5 §2.2). Not built. |

## C. Learning-data export

| Item | Status |
|---|---|
| Local evidence / attempts / progress exist in SQLite | Present. |
| File/share export previously | Missing. |
| Smallest MVP-safe addition | **Added**: `LearningExport` builds a per-child JSON packet; adult copies it to the clipboard from the results screen. No cloud, no second DB, no dashboard. |

PDF Cohort 0 asks for usable logs + observation (p32–33). A clipboard JSON
of the same rows the adult already views is enough for research handoff
without a parent dashboard.

## Tests run

- `test/unit/learning_export_test.dart`
- `test/widget/learning_results_screen_test.dart`
- `test/unit/cold_read_test.dart`
- `test/widget/cold_read_screen_test.dart` (updated for Home CTA → step
  launch / `pathSeen`, not `AdventurePathScreen`)
- `test/widget/trail_independent_read_test.dart`
- `test/widget/retention_review_screen_test.dart`

Result: **18 passed, 0 failed**.

## Still needs you / a specialist

- P-2: mandatory baseline?
- S-1 transfer-word bank
- Device matrix and Airplane Mode
- Home UI polish session (separate unfinished Claude task)
