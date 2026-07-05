# Round2 — North Star (vision & build brief)

**What this is.** The single source of intent for round2. Codex builds *against this doc*, not against
the earlier "stay in the center" racing plan. 无涘 = director (owns the vision and every design call).
Claude = review + gate. Codex = implementation (`round2/scripts/`, `round2/scenes/`).

> **📌 Codex — keep the log.** Maintain `round2/docs/design-log.md` as you work, same discipline as
> round1. It already exists with the structure seeded; append a Trajectory entry per delivered batch,
> and keep "Where we are now" current. Do not skip it — the log is how 无涘 / Codex / Claude stay in
> sync without a human relaying messages. Details in "Working agreement" at the bottom.

---

## Theme

The jam theme is the **word "anchor"** — NOT the anchoring-effect cognitive bias (that was round1;
forget it here). round2's anchor is your **origin and destination**:

> 不要忘记你从哪里来，不要忘记你要到哪里去。
> *Don't forget where you came from. Don't forget where you're going.*

Two fixed points — where you started, and the star you head toward — are the anchors you must not lose
as the race accelerates, narrows, and gets loud.

## The arc (无涘's vision — locked intent)

One continuous drive. No menus, minimal UI, retro/pixel, program-generated art & audio.

1. **Wilderness / origin.** You start in an open, ancient, nowhere place. The car is old / broken.
   Slow. Third-person, camera behind the car — you can see yourself and the road behind you.
2. **Effort & growth.** Speed rises and the car improves (earned, by driving well); the camera pulls
   forward and narrows; the road forks into noisy branches. You hold your line through the forks.
3. **Stadium — a *training* race.** You drive into an arena: fences, stands. Stay focused, stay on
   your line. This is not yet the real thing.
4. **The real race / final sprint.** First-person, fast, motion blur, crowd cheering. A **North
   Star** — present but invisibly faint from the very first second — has been brightening the whole
   game; now it is clearly visible, and beside it a **shadow, which is you**. You rush toward the
   light and cross the line together with your shadow.
5. **Ending.** The cheers, held long enough, become your own **heartbeat, accelerating**. Crossing
   the line, the heartbeat turns into a **flatline monitor tone** (the long beep). Then ~5 seconds of
   white background, black text:
   > 不要忘记你从哪里来，不要忘记你要到哪里去。

The "rush toward the light" is deliberately ambiguous — death or transcendence. Keep it ambiguous.

## How the anchor becomes MECHANICAL (confirmed, with 4-hour cuts)

The meaning must be *felt on the wheel*, not only read in the ending text (round1's hard-won lesson:
theme lives in the hands, not the words). Proposed:

- **Steer by the star = the anchor.** The North Star sits on the horizon as your destination. The
  true path is "keep the star ahead of you / on your line." Its brightness rises with progress (≈0 at
  the start → full at the finish); you steer toward it the whole game, even before you can see it.
  Forks, stands, and crowd are distractions pulling your eye off it. Lose the star (drift toward a
  fork / the crowd) → lose your line → off-track → crash.
- **The shadow = a ghost-replay of your own earlier driving.** Record the player's line over the run;
  in the final sprint, play it back as the shadow beside them. Then "the shadow is you" and "crossing
  together" become *literal and felt*: your past self (来时路) and present self arrive together. This
  is the standard time-trial-ghost pattern — cheap and proven.
- Together: **star = where you're going; ghost = where you came from.** Holding both through the noise
  *is* the theme, on the wheel — so the ending line only *names* what the player already did.

**Jam cut rule (2026-07-05, 4 hours left):** North Star + speed feel + final white-text ending are the
core. Shadow/ghost, forks, environment gradients, dynamic blur, and car model polish are all cuttable
in that order. A complete playable vertical slice beats a fuller-but-unfinished greybox.

## Feel first — the one gate before anything else

round2 is now the whole submission, from scratch, and its hardest part — driving **feel** — is
unproven. The first build must become a **full vertical slice**, not only a partial greybox: one road,
steering, speed, North Star, finish, and the white-text ending. Validate web export in the first hour,
then tune feel. If it doesn't feel like a car, simplify the road before adding set dressing.

## Scope guardrails

- Three environments (wilderness → stadium → final race). Pseudo-3D reuses **one** road system; vary
  set dressing only. Don't let art eat the feel-tuning budget.
- Minimal UI. No menus / upgrades. 2–4 minute run.
- Controls: auto-forward; steer only (`A/D` + `←/→`). Off-track → crash → `R` to restart.
- Program-generated or simple-shape art/audio for the first playable.

## Do NOT

- Do NOT build the plain "stay centered" racer without the star-anchor + ghost-shadow — that makes
  the theme a caption on a generic driving game.
- Do NOT front-load set dressing before the driving feels right.
- Do NOT put the meaning only in the ending text.

## Verification backbone (mirror round1)

- Keep gameplay truth in a **testable model** separate from pseudo-3D rendering.
- `round2/tests/run_checks.sh` — headless model tests + parse safety; **does not trust the exit code**
  (Godot returns 0 even on a parse error — grep output for error strings + a success sentinel).
- `round2/tests/capture_visuals.gd` — windowed screenshot harness for wilderness / forks / stadium /
  star-visible / shadow / finish / crash; assert what pixels can prove (e.g. star brightness rising,
  car on the line) and leave *feel* to 无涘.
- `round2/tests/run_export_check.sh` — web export artifacts to `round2/builds/web/`.
- Model tests to include: steering changes lateral offset; off-center raises danger and re-centering
  lowers it; off-track triggers crash and halts normal update; stage progresses by distance
  (wild → stadium → final); speed and star-brightness change **continuously** (no jumps).

## Working agreement (for codex)

- **Maintain `round2/docs/design-log.md` as you go** — same discipline as round1's log:
  - Top "Where we are now" + "Open threads" = **overwrite in place** to match reality.
  - "Trajectory" = **append-only**; one distilled entry per delivered batch (what · why · outcome +
    evidence link). Never rewrite past entries.
  - **Tree state = GREEN only after actually running the four gates** (`run_checks.sh`,
    `capture_visuals.gd`, `run_export_check.sh`, `git diff --check`); if red, write red + what broke.
  - A reversed decision gets a **new** entry explaining why — never silently deleted.
- **Never hand off a red tree.** Claude is the verify-gate before "done" is trusted; the final GREEN
  confirmation on the tree-state line is Claude's.
- Lanes: codex owns `round2/scripts/` + `round2/scenes/`; Claude owns `round2/tests/` + review;
  无涘 = director.
