# Round2 — Design & Decision Log

**Purpose.** Living decision/trajectory record for round2 (the racing submission). Same discipline as
round1's log. The vision lives in [`north-star.md`](north-star.md); this file tracks *how the build
evolves and why*. When direction changes, **add a Trajectory entry — don't rewrite history.**

**Maintainers.** **Codex appends here as it builds** (per the Working agreement in north-star.md).
Claude owns the verified tree-state line. 无涘 = director.

---

## Where we are now (living handoff state)

- **Status:** vision locked (see [`north-star.md`](north-star.md)); **no code yet.** First deliverable
  = a complete 4-hour vertical slice: steerable pseudo-3D road, speed feel, early web export, North
  Star brightening, finish, and the white-text ending.
- **Tree state:** N/A — project not scaffolded yet.
- **Verification backbone (to create):** `round2/tests/run_checks.sh`, `round2/tests/capture_visuals.gd`,
  `round2/tests/run_export_check.sh` — mirror round1's, and keep them parse-error-robust.

## Open threads

- **Confirmed mechanics:** steer-by-the-star as the anchor; shadow = ghost-replay of the player's own
  earlier line, but shadow is cuttable if time is tight.
- **Unproven:** driving feel and web export for the new project. Validate export early, then tune the
  playable vertical slice before adding set dressing.

---

## Trajectory

### 0. Vision captured — 2026-07-05
Pivoted from round1 (radial parry) to round2 (pseudo-3D pixel **racing**) as the final submission.
Theme reframed to the word "anchor" = **origin + destination** ("don't forget where you came from or
where you're going"). Full vision and proposed mechanization in [`north-star.md`](north-star.md).
Next deliverable was revised under the 4-hour submission constraint: build a complete vertical slice
first (speed feel + North Star + ending), then add shadow / forks / stage polish only if time remains.

<!-- Codex: append entry 1, 2, ... below as you deliver batches. Keep entries distilled. -->
