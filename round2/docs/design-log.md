# Round2 — Design & Decision Log

**Purpose.** Living decision/trajectory record for round2 (the racing submission). Same discipline as
round1's log. The vision lives in [`north-star.md`](north-star.md); this file tracks *how the build
evolves and why*. When direction changes, **add a Trajectory entry — don't rewrite history.**

**Maintainers.** **Codex appends here as it builds** (per the Working agreement in north-star.md).
Claude owns the verified tree-state line. 无涘 = director.

---

## Where we are now (living handoff state)

- **Status:** first complete vertical slice implemented and first feel-repair pass applied. It has
  weighted steering with lateral momentum, staged road presentation (plain wilderness → fork noise →
  stadium/final track), speed ramp, continuous North Star brightening, crash/restart, finish state,
  white-screen ending text, generated engine/rumble/crowd audio, and Web export.
- **Tree state (2026-07-05):** **GREEN — Codex self-test PASS, pending Claude verification**
  (`round2/tests/run_checks.sh`, windowed `round2/tests/capture_smoke.gd`,
  `round2/tests/run_export_check.sh`, and `git diff --check` pass for this batch).
- **Verification backbone:** `round2/tests/run_checks.sh` covers model + parse safety;
  `round2/tests/run_export_check.sh` proves Web artifacts; `round2/tests/capture_smoke.gd` writes
  lightweight evidence PNGs for start / growth forks / final race / ending.

## Open threads

- **Confirmed mechanics:** steer-by-the-star as the anchor is implemented. Shadow = ghost-replay of
  the player's own earlier line remains a cuttable stretch item and is not in this slice.
- **Needs human feel-check:** whether the new weighted steering feels like a car rather than a
  sprite sliding sideways, whether the fork noise is readable without becoming unfair, whether engine
  audio is audible enough in Web, and whether the North Star reads as destination anchor during play.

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

### 2. Feel-repair pass — 2026-07-05
Driven by 无涘's critique that the car still felt like lateral translation, the camera moved the wrong
way, the road did not evolve, and the build was missing sound. Replaced direct `car_x += input` with
weighted lateral velocity and release momentum, added model tests for steering weight / camera
distance / road complexity, changed the camera presentation so later stages move into a closer hood
view instead of losing the car, added growth-stage side-road/fork noise and stadium/final track
dressing, and added generated engine rumble / crowd / warning audio. Evidence now includes:
`round2/builds/visual_evidence/02_growth_forks.png`,
`round2/builds/visual_evidence/03_final_race.png`,
`round2/builds/visual_evidence/04_ending_text.png`.

<!-- Codex: append entry 1, 2, ... below as you deliver batches. Keep entries distilled. -->
