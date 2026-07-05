# Round2 — Design & Decision Log

**Purpose.** Living decision/trajectory record for round2 (the racing submission). Same discipline as
round1's log. The vision lives in [`north-star.md`](north-star.md); this file tracks *how the build
evolves and why*. When direction changes, **add a Trajectory entry — don't rewrite history.**

**Maintainers.** **Codex appends here as it builds** (per the Working agreement in north-star.md).
Claude owns the verified tree-state line. 无涘 = director.

---

## Where we are now (living handoff state)

- **Status:** first complete vertical slice implemented. It has a steerable pseudo-3D road, speed
  ramp, crash/restart, continuous North Star brightening, finish state, white-screen ending text, and
  Web export.
- **Tree state (2026-07-05):** **GREEN — Codex self-test PASS, pending Claude verification**
  (`round2/tests/run_checks.sh`, windowed `round2/tests/capture_smoke.gd`,
  `round2/tests/run_export_check.sh`, and `git diff --check` pass for this batch).
- **Verification backbone:** `round2/tests/run_checks.sh` covers model + parse safety;
  `round2/tests/run_export_check.sh` proves Web artifacts; `round2/tests/capture_smoke.gd` writes
  lightweight evidence PNGs for start / final race / ending.

## Open threads

- **Confirmed mechanics:** steer-by-the-star as the anchor is implemented. Shadow = ghost-replay of
  the player's own earlier line remains a cuttable stretch item and is not in this slice.
- **Needs human feel-check:** steering weight, road curvature difficulty, speed sensation, whether
  the North Star reads as destination anchor during play, and whether the white ending lands.

---

## Trajectory

### 0. Vision captured — 2026-07-05
Pivoted from round1 (radial parry) to round2 (pseudo-3D pixel **racing**) as the final submission.
Theme reframed to the word "anchor" = **origin + destination** ("don't forget where you came from or
where you're going"). Full vision and proposed mechanization in [`north-star.md`](north-star.md).
Next deliverable was revised under the 4-hour submission constraint: build a complete vertical slice
first (speed feel + North Star + ending), then add shadow / forks / stage polish only if time remains.

### 1. First playable vertical slice — 2026-07-05
Built the independent Godot Web project and validated export immediately before gameplay polish.
Implemented the minimum complete submission loop: auto-forward steering, pseudo-3D road, continuous
speed ramp, off-track crash + `R` restart, North Star brightening from nearly invisible to dominant,
finish detection, a short flatline tone, and the white-screen final line. Shadow, forks, and richer
environment changes were intentionally cut for the first shippable slice. Evidence PNGs:
`round2/builds/visual_evidence/01_start.png`,
`round2/builds/visual_evidence/02_final_race.png`,
`round2/builds/visual_evidence/03_ending_text.png`.

<!-- Codex: append entry 1, 2, ... below as you deliver batches. Keep entries distilled. -->
