# Biased — Design & Decision Log

**Purpose.** The single distilled record of how this game's direction evolved and every round of
feedback that drove it — so decisions don't get silently reversed and any collaborator (无涘 / Codex /
Claude) can see *why*, not just *what*. This is the spine; the raw material lives in the linked
artifacts at the bottom.

**Maintenance protocol.**
- `Where we are now` + `Open threads` are the current snapshot. Update them in place so they always
  describe the real present state.
- `Trajectory` is append-only. Add a new numbered entry for each directional or deliverable batch;
  do not rewrite older entries.
- Decision reversals must leave a trace: add a new timeline entry explaining what flipped and why,
  then update the top snapshot.
- `Tree state` can only say GREEN after the four gates have actually been run:
  `tests/run_checks.sh`, `tests/capture_visuals.gd`, `tests/run_export_check.sh`, `git diff --check`.
  If red, record the failing gate and symptom.
- Final green confirmation belongs to Claude. Codex may write `Codex self-test PASS, pending
  Claude verification`; only after the gate review should this say `Claude-verified`.

Keep entries distilled (what changed · who drove it · why · outcome), not transcripts or diffs.

---

> **PIVOT (2026-07-05):** The final submission is now **round2** — a standalone pseudo-3D pixel
> **racing** game. Theme is the *word* "anchor" (origin + destination: *don't forget where you came
> from or where you're going*), NOT the anchoring-effect bias. round1 (the radial-parry game this log
> covers) is **archived, still green/playable, as a fallback — not deleted.** See entry 12.

## Where we are now (living handoff state)

- **Concept: LOCKED** — a radial parry game about the anchoring effect. See the frozen spec.
- **Tree state (2026-07-05):** **GREEN — Codex self-test PASS, pending Claude verification**
  (`tests/run_checks.sh`, windowed `tests/capture_visuals.gd`, `tests/run_export_check.sh`, and
  `git diff --check` pass for this batch). Current work is committed on
  `codex/biased-godot-mvp`.
- **Collaboration model:** the git repo is the API between Codex and Claude. **Codex** owns
  `scripts/`+`scenes/`. **Claude** owns `tests/` + review + the quality gate. **无涘** = director.
  Rule: **never hand off a red tree**; Claude is the verify-gate before "done" is trusted.
- **Verification backbone:** `tests/run_checks.sh` (model + parse safety, does not trust exit code),
  windowed `tests/capture_visuals.gd` (pixel asserts: darkness / single childhood glow / red /
  pink / no empty-scene cross axes / red pressure-ready heart ring + evidence PNGs),
  `tests/run_export_check.sh` (web export artifacts).
- **Kept decisions:** Game Over **ON** (drift threshold; still routes into the ending reveal) ·
  Chinese voice lines · Web target, single-threaded export.

## Open threads (awaiting build / feel-check)

- **Gradual continuous perception:** implemented as continuous clarity/darkness/vision-radius/audio
  curves: childhood is near-black with a single pressure glow, youth opens up locally, old age
  darkens again. Direction unlocks remain discrete.
- **Age-varying baselines:** implemented as subtle continuous multipliers for stun, centering,
  parry width, and perceived speed. Player hits still drive the four damaged parameters.
- **"Down hit → two-press parry":** kept, but only when responsibility damage reaches level 2+.
  It returns a `burden` event first, then the second response clears the attack. Needs director
  playtest: meaningful "责任变沉", or confusing "I pressed but nothing happened"?
- **Ending life-signal refinements:** the page now reads as a monitor-like heart line, with no
  scatter dots or data-panel frame. It keeps one dominant shaping sentence plus four short concrete
  phrases. High-density ending is covered by `09_life_signal_ending_dense.png`; still needs human
  readability review.
- **Feel, not yet human-verified:** does drift feel "先烦", centering "后爽", 快慢刀 read right, do the
  one-beep parry / flatline / layered murmur fallback land, and does Left hold feel like "思虑"
  rather than a bug. Needs 无涘's playtest on the current GREEN build.
- **Voice asset direction:** macOS `say` is no longer the default asset path. Runtime first looks for
  GPT-SoVITS-generated WAVs under `assets/voices/gptsovits/`; if missing, it uses procedural layered
  murmurs so the game still sounds like a crowd of low voices rather than system narration.

---

## Trajectory (chronological)

### 0. Frame — 2026-07-04
CiGA 2026 allows AI (no ban, no mandatory-disclosure clause found); prudent to disclose AI-assisted
assets in the submission. Goal: a game where the player is **mechanically anchored, not lectured**,
with a meta payload about self-knowledge. *(brainstormingprocess.md §1)*

### 1. Concept divergence → convergence — 2026-07-04
Explored anchor types: number / space / identity / memory / explanation / body. Rejected
auction-appraisal (gameplay too light) and peel-the-onion same-room (level design too hard for one
night). Converged via 小马过河 (others' experience ≠ your world) + 快慢刀 + life stages →
**"same challenge, different perception across a life."** Locked: radial parry; four directions =
social pressure (**Up** authority · **Down** responsibility · **Left** caution · **Right** impulse);
parry at a ring; hits drift you; self-centering; one continuous life run. *(brainstormingprocess.md §2)*

### 2. Spec v1 frozen — 2026-07-04
First written design spec. *(→ spec)*

### 3. Feedback — Claude review #1 (first-principles + adversarial)
- **Path-dependence ≠ anchoring** → add early-hit anchoring weight (first information privileged).
- **Drift was decorative** → restore ring-drift-toward-source and make centering *repair* it (a
  mechanical loop, not a UI icon).
- **No whiff penalty** → four-key sweep exploit → add a whiff lock.
- **Death-spiral family** → i-frames; debated removing Game Over.
- **Theme must be FELT (hands), not explained (words);** cut toward the fused core.

### 4. Spec v2 — Codex incorporated the review
Restored drift-follows, whiff lock, i-frames, early anchoring weight, Chinese lines, web-export risk
control. **Drift caught later:** "no game over" (adopted in v2) was silently reversed to "game over"
when the spec was aligned to the code. Now **consciously owned** — 无涘 confirmed **keep** Game Over. *(→ spec)*

### 5. Feedback — Claude "is the direction right?" + "stop designing, build"
Concept is strong; the real risk is over-designing instead of validating feel. The recurring pattern
was planning, not playtesting. Prescription: greybox the feel; the theme has to live in the hands,
provable by a "strip the words" test.

### 6. Codex built the Godot MVP — commits `650aa3f` … `a5cd92d`

### 7. Feedback — Claude repair-plan review + verification infrastructure
- Caught: **Godot returns exit code 0 on parse errors** → built `run_checks.sh` (parse-error-robust).
- Built + validated `capture_visuals.gd` (pixel asserts for darkness/red/pink) and
  `run_export_check.sh`.
- Hardened the repair plan: Auto-verifiable vs Human-judgment P0 split, an honesty contract,
  commit-the-red-baseline-first.
- Evidence surfaced the real gaps: pressure renders **orange** (needs red), warm renders **gold**
  (needs pink), childhood still uses an **eyelid slit with the full HUD** on top.

### 8. Feedback — 无涘 playtest
- **Drift bug:** the incoming track didn't follow the shifted self, so attacks miss.
- **Rhythm too linear;** no 快慢刀.
- **Childhood murmur** not achieved yet.
- **Perfect-parry sound evokes a hospital heart monitor** → *good* — lean into "recalling a life."
- **Results screen unreadable** (numbers) → make it a **heartbeat / life-signal line** (parry = peak,
  hit = trough).

### 9. Codex implemented — 2026-07-05 (uncommitted)
- **Model GREEN:** drift-follows (`_attack_position` adds drift), 快慢刀 (`tempo` +
  `get_attack_motion_scale`), non-constant spawn interval, `event_timeline`. New tests added + green.
- **main.gd:** childhood murmur, heartbeat perfect-parry, results-as-life-signal.

### 10. Feedback — 无涘 new design asks + Claude review
Gradual perception, age baselines, two-press Down → distilled into the current implementation and
left for human feel-check.

### 11. Codex follow-up — 2026-07-05
- **Whole self shifts:** visual lanes, attacks, voices, core, and model hit/parry math now share the
  shifted self center, so attacks still reach the player after drift.
- **Tempo variation:** spawn intervals vary and each pressure attack carries a steady / slow-fast /
  fast-slow profile.
- **Life perception:** the stage presentation blends continuously instead of jumping at boundaries.
- **Ending:** numeric tables were replaced by a life-signal / heartbeat line: parry and warm events
  rise above baseline; hits, whiffs, rejections, and game over fall below it. Evidence screenshot:
  `builds/visual_evidence/04_life_signal_ending.png`.

### 12. Pivot — round2 racing becomes the submission — 2026-07-05
无涘 pivoted (dream-inspired) to a new standalone pseudo-3D pixel **racing** game as the final jam
submission; **round1 is archived (still green/playable) as a fallback, not deleted.** Reframe: the jam
theme is the *word* "anchor", not the cognitive bias — round2's anchor is your **origin and
destination**: "don't forget where you came from, don't forget where you're going."
Vision: start in the wilderness, unknown origin, a broken car, slow, third-person; through effort the
speed and car improve; hold your line through forks; drive into a stadium (a *training* race), then
the real race. A **North Star** is present but invisibly faint from the very start and brightens
throughout, until at the final sprint it and a **shadow — which is you** — are clearly seen; crossing
the line, you rush toward the light. Ending: cheers → an accelerating heartbeat → a flatline monitor
tone → ~5s white-on-black: "不要忘记你从哪里来，不要忘记你要到哪里去。"
Confirmed mechanics: steer-by-the-star is the *mechanical* anchor; the shadow can be a ghost-replay
of the player's own earlier driving so "the shadow is you / your 来时路" is felt, not just stated.
Under the 4-hour submission constraint, **North Star + speed feel + ending text** are mandatory;
shadow/ghost is explicitly cuttable. **Priority before anything else: prove a full playable vertical
slice and web export early.**

### 12. Claude gate review — 2026-07-05
Claude ran the four gates directly, not from Codex's report: `tests/run_checks.sh`,
`tests/capture_visuals.gd`, `tests/run_export_check.sh`, and `git diff --check` all GREEN.
Screenshots `01_childhood_darkness.png`, `02_youth_pressure_color.png`, `03_warm_voice_color.png`,
and `04_life_signal_ending.png` were visually reviewed. Conclusion: childhood darkness, HUD removal,
red/pink distinction, label placement, and life-signal ending are accepted for the machine gate.
Remaining concerns are design/feel: ending direction attribution is weaker than the old stats,
high-density signal readability is unproven, Down two-press may feel like a bug, and only 无涘 can
judge drift/centering/tempo/audio feel.

### 13. Codex repair batch — 2026-07-05
Driven by 无涘's playtest critique: input mashing still felt possible, sounds were not in one
medical frame, visibility and audio still jumped between life stages, Game Over felt sudden, and the
ending text was too abstract. Changes: UI now ignores parry input during stun/whiff/centering,
whiff punish is longer, all generated SFX moved toward heart monitor / alarm / ventilator motifs,
vision and audio clarity use continuous age curves, a visible life boundary appears before Game
Over, and the ending now says `心跳还在` / `心跳停止` with concrete direction summaries
(`反抗规则 / 被规训压低`, etc.). Evidence screenshots now include four age/local-vision states,
near-boundary Game Over, and dense life-signal ending:
`builds/visual_evidence/04_adolescent_local_vision.png`,
`builds/visual_evidence/07_game_over_boundary.png`,
`builds/visual_evidence/08_life_signal_ending_dense.png`.

### 14. Codex de-abstraction batch — 2026-07-05
Driven by 无涘's critique that the game still felt like a coordinate/rhythm UI with narrative labels:
childhood blur looked like stacked light balls, parry audio had too many states, direction sounds
were abstract, axes made the screen feel diagrammatic, and the ending still read like a chart.
Changes: player-visible feedback collapses to **挡住 / 没挡住**, hidden perfect still repairs internally,
Left/思虑 now requires a short hold, attack drawing uses four semantic forms (rigid gate / burden /
thought thread / impulse dart), the empty scene no longer draws cross axes, childhood pressure is a
single glow, local macOS `say` voice WAV slots were generated under `assets/voices/`, parry is a
single monitor beep, Game Over is a sustained flatline, and the ending is a glow-only ECG line with
concrete shaping phrases. Evidence screenshots:
`builds/visual_evidence/01_childhood_darkness.png`,
`builds/visual_evidence/04_no_axis_empty.png`,
`builds/visual_evidence/06_adult_local_vision.png`,
`builds/visual_evidence/09_life_signal_ending_dense.png`.

### 15. Codex readability + voice-pipeline batch — 2026-07-05
Driven by 无涘's follow-up that the screen no longer made clear **when to press / when not to press**,
and the macOS `say` assets sounded uncanny rather than like voices in a crowd. Changes: the model now
exposes parry-readiness (`early` / `ready` / `late`) for visual/audio cues; when a pressure attack
enters the parry band, the heart ring turns red and pulses as the non-coordinate timing anchor;
missing voice assets no longer try to play system TTS, instead falling back to layered procedural
murmurs; default voice slots moved to `assets/voices/gptsovits/`; old `say` WAVs and generator were
removed; `tools/generate_voice_assets_gptsovits.py` documents the local GPT-SoVITS API handoff.
Evidence screenshot: `builds/visual_evidence/05_pressure_ready_cue.png`.

---

## Linked artifacts

- Raw brainstorm log: [docs/brainstormingprocess.md](brainstormingprocess.md)
- Frozen design spec: [docs/superpowers/specs/2026-07-04-biased-radial-parry-design.md](superpowers/specs/2026-07-04-biased-radial-parry-design.md)
- Current repair plan (supersedes the MVP plan): [docs/superpowers/plans/2026-07-04-biased-goal-alignment-repair.md](superpowers/plans/2026-07-04-biased-goal-alignment-repair.md)
- Verification: `tests/run_checks.sh` · `tests/capture_visuals.gd` · `tests/run_export_check.sh`
