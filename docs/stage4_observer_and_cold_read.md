# Stage 4 — observer and cold read

Audit date: 2026-12-13. Source: `docs/Osratouna_Fatha_Bible_v2.pdf`.
The client placement overrides the PDF's order. The PDF text was extracted
and read for sections 2, 3, 5, 8, 9, 11 and 12.

## Where the PDF puts it

| PDF | What it says |
|---|---|
| p5 §2.1 | Observer Mode, hidden, for an adult to record the child's reading. No ASR. |
| p7 §3.1 | After Games 1–4, then COLD READ, then the meaning picture. |
| p8 | No hint inside a cold probe. |
| p13 | Tracing success is not reading evidence. `observer_open` is a G06 event. Cold read comes before the meaning. |
| p14 | Adult gate at the end of training. No word audio, no meaning image, no automatic phoneme highlight. Scores: independent / assisted / incorrect, plus duration and an optional note. Do not pronounce «رَسَمَ» early if it will be the measurement item. |
| p15 | The attempt log separates training from independent evidence. Meaning audio of «رَسَمَ» comes after measurement. |
| p24–25 | ReadingEvidence fields. `assessment.observerMode` / `coldProbeId` on the adventure. |
| p28 §11.1 | `observer_open`, `observer_score`. |
| p28 §11.2 | Score 2 independent, 1 assisted/partial, 0 incorrect or no read. Assistance is recorded. |
| p28 §11.3 | Transfer probe: a specialist word bank of mastered letters only. The word must not have been shown or heard. Failure on an unknown word is not a decoding failure. Repeat after 48 hours, then a week if possible. |
| p28 §11.4 | Not reading: popping a letter, catching it, dragging after a model, guided tracing, repeating after hearing. |
| p29 OBS-01 | A child must not open Observer Mode with an ordinary tap. |
| p29 PROBE-01 | Cold read has no word audio and no meaning image before it. |
| p5 (out of MVP) | Parent dashboard is not required. |

## What was built

Client rule: the cold read is **before step 1**, separate from the path, adult-controlled. It was not moved to after Game 4.

| Requirement | Implementation | Test |
|---|---|---|
| OBS-01 adult gate | Existing sum gate, then the button on the adult screen | `cold_read_screen_test` |
| Before step 1, not a path card | `FathaIds.observerStep` is not in `steps`. Refused after step 1 is complete | `cold_read_test`, path widget check |
| No teaching, no audio, no meaning picture | Text «رَسَمَ» only. No audio widget, no image | `cold_read_screen_test` |
| Scores 0/1/2, duration, note | `finishColdRead` | `cold_read_test` |
| Score 1 can store assistance; score 2 does not | same | `cold_read_test` |
| Invalid score | 3 throws `InvalidRecordException` | `cold_read_test` |
| One row per child for this probe | existing unique key | `cold_read_test` |
| Child isolation | evidence is per `child_id` | `cold_read_test` |
| Restart | SQLite reopen keeps the row | `cold_read_test` |
| Interrupt | kill before save → `interrupted`, no evidence | `cold_read_test` |
| Leave without save | screen dispose → `abandoned` | screen `dispose` |
| Not inferred from play | gameplay attempt writes no evidence | `cold_read_test`, `session_recorder_test` |
| `observer_open` / `observer_score` | written with the session | `cold_read_test` |
| Same database | no new migration | — |

The item is the PDF's FTH-01 word «رَسَمَ». It is stored as `baseline_cold_read`, because it happens before teaching. It is not labeled `cold_read` (the PDF's post-training probe) and not `transfer`.

## Blocked

1. **Transfer word bank (p28 §11.3).** The PDF requires a specialist list of real words made only from mastered letters, never shown or heard in the session. No such list was approved. None was invented.
2. **PDF order (p7, p14, PROBE-01's place in the journey).** The PDF cold read is after the four games and before the meaning picture. The client forbade that slot. Step 9 can still show the meaning picture without this probe in front of it (#19 stays partial).
3. **48-hour / one-week repeat (p28 §11.3).** Not Stage 4. The kind `retention_48h` exists in the schema and is unused.
4. **Do not pronounce «رَسَمَ» before measurement (p14).** The baseline shows the written word before step 1, which is what the client asked. Spoken «رَسَمَ» inside Step 1 is still VOCAB-01, not changed here.
