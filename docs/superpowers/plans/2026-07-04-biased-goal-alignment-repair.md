# Biased Goal Alignment Repair Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Do not add new design ideas until every P0 checkbox passes. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Repair the current Godot MVP so it strictly matches the anchoring-effect design: the player's whole self is pulled off center, wrong reactions are punished, childhood is true darkness, and action categories are visually unambiguous.

**Architecture:** Keep gameplay truth in `scripts/gameplay_model.gd` and validate it with `tests/test_gameplay_model.gd`. Keep visual/audio expression in `scripts/main.gd`, then verify with a running Godot window or browser build because childhood darkness, color semantics, and directional text cannot be trusted from code inspection alone.

**Tech Stack:** Godot 4.x, GDScript, headless Godot script tests, visual/browser playtest.

---

## Autonomous Execution Contract (Read First)

This plan runs unattended overnight. The executor has no eyes or ears, and Godot returns exit code 0 even when a script fails to compile. Follow these rules or the run will report false success.

1. **Never trust Godot's exit code. Verify through `tests/run_checks.sh`.** That runner fails on parse/load errors and on a missing success sentinel, not only on assertion failures. A raw `--script` or `--quit-after` command exiting 0 proves nothing (a parse error also exits 0). The raw commands quoted in the tasks below are illustrative; decide pass/fail only from `run_checks.sh`.

2. **First action, before any edit: commit the current red baseline.** The failing tests are uncommitted. Run `git add -A && git commit -m "WIP: red baseline before goal repair"`. This makes the red-to-green story reproducible and prevents any reset from silently losing the tests.

3. **P0 is two different kinds of claim. Do not conflate them.**
   - **Auto-verifiable P0**: model logic (single shifted center, no-sweep hard-stun, game-over/warning, warm-voice) via `tests/run_checks.sh`; childhood darkness and red/pink action colors via `tests/capture_visuals.gd` (pixel assertions); web export via `tests/run_export_check.sh`. Goal MUST drive all three to PASS and MUST add a headless test for each model claim. These are the only items goal may check off on its own.
   - **Human-judgment P0** (eyelid-vs-true-darkness shape, childhood HUD suppression, directional voice placement / no label overlap, audio identity, "shifted-center feel"): even windowed capture cannot judge these. For each, goal must (a) make the change, (b) leave the PNG/build as evidence, and (c) STOP and report "implemented, needs human review". Goal must NEVER check these off as verified.

4. **Honesty rule.** If anything is blocked (missing template, harness won't render, ambiguous diff), stop and report it. "Model tests green; visuals implemented but need your eyes" is the expected good outcome — a fabricated all-green is a failure.

5. **Definition of a good morning result:** `run_checks.sh` prints `OVERALL: PASS`; `capture_visuals.gd`'s three `VISUAL_CHECK` lines all print `PASS`; `run_export_check.sh` prints `OVERALL: PASS`; every auto-verifiable model P0 has a headless test; commit history shows one commit per task; and a short final report lists exactly which human-judgment items (eyelid shape, HUD suppression, voice placement, audio, feel) are implemented-but-unverified.

## Current Problems To Fix First

These are not optional polish issues. They are failures against the goal.

1. **Shifted self is not the only gameplay center.** Parry-ring accuracy already considers `ring_drift_offset`, but attack hit and warm-voice acceptance still use `attack.distance <= CORE_RADIUS`. That leaves a hidden screen-center core after the player has drifted.
2. **Wrong input is not punished enough.** A whiff only sets `whiff_lock_timer`; the player can still feel like they are sweeping directions with little cost. Wrong direction, early input, and rejecting a warm voice need a visible short hard-stun.
3. **Childhood currently reads as an eyelid/mask effect.** The design now requires true near-darkness: the player cannot see normal world geometry, only faint directional light and muffled/garbled cues.
4. **Color semantics are overloaded.** Pressure attacks use direction colors, while warm voices use a soft gold. The player should see action category first: red means parry, pink means receive. Direction colors are secondary accents only.
5. **The plan document is stale.** `docs/superpowers/plans/2026-07-04-biased-godot-mvp.md` is a build-from-zero MVP plan and says "no game over" in self-review. This repair plan supersedes it for all future goal execution.
6. **Visual requirements are under-tested.** The implementation must include a manual screenshot/playtest checklist, because darkness, color separation, text position, and audio cues are player-facing feel requirements.

## P0 Acceptance Criteria

The goal is not complete until all P0 criteria pass.

- [ ] **Single shifted center** `[AUTO — run_checks.sh]`: core draw position, parry ring, parry accuracy, pressure hit detection, warm acceptance, drift warning, and self-centering all use the same shifted self center.
- [ ] **No sweep exploit** `[AUTO — run_checks.sh]`: pressing a wrong direction, pressing too early, pressing outside the active window, or parrying a warm voice causes both input lock and short hard-stun.
- [ ] **Childhood darkness** `[AUTO(dark) + HUMAN(shape+HUD)]`: stage 0 is near-black — `capture_visuals.gd` asserts `avg_luminance < 0.12`. It must NOT use eyelid-slit occlusion, and the HUD (title, parameter panel, self meter, stage label, control hint) must be hidden or nearly invisible. The current build FAILS this: it shows an eyelid slit with the full HUD on top. Eyelid-vs-darkness and HUD suppression are judged from the PNG.
- [ ] **Color action contract** `[AUTO — capture_visuals.gd]`: pressure attack bodies render red and warm voice bodies render pink; the harness samples both pixels and both must print `PASS`. Direction colors are only accents for lanes, labels, warnings, charts, or parameter rows.
- [ ] **Directional voice placement** `[HUMAN]`: voice/glyph text appears near the side it comes from and must not overlap the lane label on that side — the current build collides the "冲动 / 机会" label with the Right voice line. Childhood text remains unreadable.
- [ ] **Drift warning and Game Over** `[AUTO(model) + HUMAN(visual)]`: warning/game-over model logic is tested in `run_checks.sh`; the on-screen warning position and Game Over text are judged by eye.
- [ ] **Audio present** `[HUMAN]`: pressure cues, warm cues, parry, perfect, hit, whiff, rejected warm voice, centering/game-over feedback are audible in local play.
- [ ] **No new design sprawl:** do not add new phases, enemies, UI panels, or mechanics until the P0 criteria above are verified.

## File Responsibilities

- Modify `tests/test_gameplay_model.gd`: add or keep headless tests for shifted-core hit detection and wrong-input hard-stun.
- Modify `scripts/gameplay_model.gd`: make shifted self the only gameplay center; add wrong-input hard-stun; keep Game Over and warm-voice rules deterministic.
- Modify `scripts/main.gd`: fix childhood darkness, action-category colors, directional voice rendering, visible warnings, and audio feedback.
- Reference `docs/superpowers/specs/2026-07-04-biased-radial-parry-design.md`: the source design spec after this repair plan.
- Do not edit `docs/brainstormingprocess.md` unless the user explicitly asks; it is a conversation archive.

## Task 1: Lock Gameplay-Center Bugs With Tests

**Files:**
- Modify: `tests/test_gameplay_model.gd`

- [ ] **Step 1: Keep or add the whiff hard-stun test**

Ensure this test exists:

```gdscript
func _test_whiff_locks_input_and_applies_stun() -> void:
	var model = GameplayModel.new()

	var result = model.attempt_parry(GameplayModel.DIR_LEFT)

	_expect_equal(result.kind, "whiff", "wrong or early input without active target should whiff")
	_expect_approx(model.whiff_lock_timer, GameplayModel.WHIFF_LOCK_DURATION, 0.001, "whiff should lock input")
	_expect_approx(model.hit_stun_timer, GameplayModel.WHIFF_STUN_DURATION, 0.001, "whiff should create a readable hard punish")
```

- [ ] **Step 2: Keep or add the shifted warm-voice acceptance test**

Ensure this test exists:

```gdscript
func _test_warm_voice_uses_shifted_core_for_acceptance() -> void:
	var model = GameplayModel.new()
	model.ring_drift_offset = Vector2.RIGHT * 80.0
	model.spawn_attack(GameplayModel.DIR_RIGHT, 80.0 + GameplayModel.CORE_RADIUS - 1.0, GameplayModel.ATTACK_WARM)

	model.tick(0.01, false)

	_expect_equal(model.last_event.kind, "warm", "warm voices should enter the shifted self/core, not the original center")
	_expect_equal(model.attacks.size(), 0, "accepted warm voice should be removed at shifted core")
```

- [ ] **Step 3: Keep or add the shifted pressure-hit test**

Ensure this test exists:

```gdscript
func _test_shifted_core_receives_hits_at_shifted_position() -> void:
	var model = GameplayModel.new()
	model.set_stage_index(2)
	model.ring_drift_offset = Vector2.RIGHT * 80.0
	model.spawn_attack(GameplayModel.DIR_RIGHT, 80.0 + GameplayModel.CORE_RADIUS - 1.0)

	model.tick(0.01, false)

	_expect_equal(model.last_event.kind, "hit", "pressure attacks should hit the shifted self/core, not the original center")
	_expect_equal(model.stats.hits[GameplayModel.DIR_RIGHT], 1, "shifted core hit should count as a Right hit")
	_expect_equal(model.attacks.size(), 0, "attack should be removed after hitting shifted core")
```

- [ ] **Step 4: Run the tests and confirm the current failure**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --script tests/test_gameplay_model.gd
```

Expected before implementation: failure mentioning missing `WHIFF_STUN_DURATION` or shifted-core events not triggering.

## Task 2: Make Shifted Self The Only Gameplay Center

**Files:**
- Modify: `scripts/gameplay_model.gd`

- [ ] **Step 1: Add helper methods for attack position and shifted-core distance**

Add these helpers near `_ring_accuracy`:

```gdscript
func _attack_position(attack: Dictionary) -> Vector2:
	var direction := String(attack["direction"])
	return DIRECTION_VECTORS[direction] * float(attack["distance"])


func _attack_core_distance(attack: Dictionary) -> float:
	return _attack_position(attack).distance_to(ring_drift_offset)
```

- [ ] **Step 2: Update `_update_attacks` to use shifted-core distance**

Replace the core check with:

```gdscript
if _attack_core_distance(attack) <= CORE_RADIUS:
	if attack.get("kind", ATTACK_PRESSURE) == ATTACK_WARM:
		_accept_warm_voice()
	elif invulnerable_timer <= 0.0:
		apply_hit(attack["direction"])
		if completed:
			return
	attacks.remove_at(index)
```

- [ ] **Step 3: Update `_ring_accuracy` to use the same helper**

Replace its body with:

```gdscript
func _ring_accuracy(attack: Dictionary) -> float:
	return absf(_attack_core_distance(attack) - RING_RADIUS)
```

- [ ] **Step 4: Run shifted-center tests**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --script tests/test_gameplay_model.gd
```

Expected after Task 2 plus Task 3: all model tests pass. If Task 3 is not done yet, only `WHIFF_STUN_DURATION` should remain failing.

## Task 3: Add Wrong-Input Hard-Stun

**Files:**
- Modify: `scripts/gameplay_model.gd`

- [ ] **Step 1: Add the whiff-stun constant**

Add near `WHIFF_LOCK_DURATION`:

```gdscript
const WHIFF_STUN_DURATION := 0.24
```

- [ ] **Step 2: Add one helper for wrong-input punishment**

Add near `attempt_parry`:

```gdscript
func _apply_wrong_input_punish() -> void:
	whiff_lock_timer = WHIFF_LOCK_DURATION
	hit_stun_timer = maxf(hit_stun_timer, WHIFF_STUN_DURATION)
```

- [ ] **Step 3: Use the helper on whiff**

Replace the no-target branch in `attempt_parry` with:

```gdscript
if target_index == -1:
	_apply_wrong_input_punish()
	stats["whiffs"] += 1
	return _set_event({"kind": "whiff", "direction": direction})
```

- [ ] **Step 4: Use the helper on rejected warm voice**

In the warm-rejection branch of `attempt_parry`, replace ONLY the line `whiff_lock_timer = WHIFF_LOCK_DURATION` with `_apply_wrong_input_punish()`. Keep the existing `self_meter` penalty and `stats["warm_rejected"] += 1` — do not delete the rest of the branch. The result must be:

```gdscript
if attack.get("kind", ATTACK_PRESSURE) == ATTACK_WARM:
	attacks.remove_at(target_index)
	self_meter = maxf(0.0, self_meter - 1.0)
	stats["warm_rejected"] += 1
	_apply_wrong_input_punish()
	return _set_event({"kind": "rejected", "direction": direction})
```

- [ ] **Step 5: Run model tests**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --script tests/test_gameplay_model.gd
```

Expected: all gameplay model tests pass.

## Task 4: Fix Childhood Darkness And Action Colors

**Files:**
- Modify: `scripts/main.gd`

- [ ] **Step 1: Define action-category colors**

At the top of `scripts/main.gd`, use explicit pressure and warm colors:

```gdscript
const PRESSURE_COLOR := Color(0.96, 0.12, 0.10)
const WARM_COLOR := Color(1.0, 0.38, 0.74)
const WARM_INNER_COLOR := Color(1.0, 0.78, 0.90)
```

Keep `DIRECTION_COLORS`, but use them only for lane accents, labels, warnings, charts, and parameter rows.

- [ ] **Step 2: Render pressure attacks as red and warm voices as pink**

In `_draw_attacks`, choose:

```gdscript
var action_color: Color = WARM_COLOR if is_warm else PRESSURE_COLOR
```

Use `action_color` for the attack body and voice text. Do not use `DIRECTION_COLORS[direction]` for pressure attack bodies.

- [ ] **Step 3: Replace eyelid occlusion with true darkness**

Stop calling `_draw_childhood_eyelids`. Replace it with `_draw_childhood_darkness`.

```gdscript
func _draw_stage_foreground(size: Vector2, center: Vector2) -> void:
	if _model.stage_index == 0:
		_draw_childhood_darkness(size, center)
	elif _model.stage_index == 3:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.12), true)
	if _model.centering_active:
		_draw_centering_veil(size, center)
```

The childhood darkness function must draw near-black over the whole screen and then reintroduce only faint directional glow from active attacks:

```gdscript
func _draw_childhood_darkness(size: Vector2, center: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.84), true)
	for attack in _model.attacks:
		var direction := String(attack["direction"])
		var vector: Vector2 = _model.direction_vector(direction)
		var approach := _model.get_approach_intensity(float(attack["distance"]))
		var is_warm := String(attack.get("kind", GameplayModel.ATTACK_PRESSURE)) == GameplayModel.ATTACK_WARM
		var color := WARM_COLOR if is_warm else PRESSURE_COLOR
		var glow_center := center + vector * (220.0 - approach * 80.0)
		var glow_radius := lerpf(260.0, 130.0, approach)
		var glow_alpha := lerpf(0.035, 0.18, approach)
		draw_circle(glow_center, glow_radius, Color(color.r, color.g, color.b, glow_alpha))
	draw_circle(center + _model.ring_drift_offset, 46.0, Color(CORE_COLOR.r, CORE_COLOR.g, CORE_COLOR.b, 0.10))
```

- [ ] **Step 4: Keep childhood voice text unreadable**

Childhood text may flicker near the source direction, but it must remain garbled. It must not become normal subtitles.

- [ ] **Step 5: Suppress the HUD in childhood**

Stage 0 must feel like "you cannot see yet", so the HUD must not sit crisply on top of the darkness. In `_draw_hud` (and any always-on panel draw), when `_model.stage_index == 0` skip or heavily fade the title, stage label, run-progress bar, `自我`/Self meter, and the four-row parameter panel. The control hint may still show briefly; everything else should be hidden or at very low alpha. Confirm from `01_childhood_darkness.png` that the panel and meter are gone.

- [ ] **Step 6: Prevent voice/label overlap**

In non-childhood stages the incoming voice line must not collide with the lane's direction label. For `DIR_LEFT`/`DIR_RIGHT`, offset the voice text drawn in `_draw_attack_voice` far enough that it never overprints the `_stage_direction_label` text at `_voice_anchor`. Confirm from `02_youth_pressure_color.png` that "冲动 / 机会" and the Right voice line are readable separately.

- [ ] **Step 7: Run startup check**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --quit-after 5
```

Expected: no parse errors. (Per the Contract, judge parse safety via `tests/run_checks.sh`, which greps for the error strings this raw command hides behind exit code 0.)

## Task 5: Visual And Audio Verification

**Files:**
- Modify as needed: `scripts/main.gd`
- Modify as needed: `scripts/gameplay_model.gd`

- [ ] **Step 1: Run local game**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA
```

Expected: a playable window opens.

- [ ] **Step 2: Verify childhood by sight and sound**

Manual checks:

- Stage 0 is near-black, not a slit or mask.
- Only faint directional glow indicates incoming pressure.
- Childhood visible text is garbled, not readable Chinese.
- Childhood audio is muffled and grows louder/higher as attacks approach.

- [ ] **Step 3: Verify color contract**

Manual checks:

- Pressure bodies are red in all stages.
- Warm bodies are pink and have a softer/hollow silhouette.
- Up/Down/Left/Right accent colors do not compete with the red/pink action categories.

- [ ] **Step 4: Verify shifted center feel**

Manual checks:

- After repeated hits, the visible core and ring are dragged together.
- Incoming attacks hit or are received at the shifted self, not at screen center.
- Space centering visibly moves the whole self back toward true center.

- [ ] **Step 5: Verify wrong-input punishment**

Manual checks:

- Pressing random directions with no active target shows whiff feedback and a short hard-stun.
- Rapid four-key sweeping fails to play better than intentional timing.
- Parrying a pink warm voice produces rejected feedback and a short hard-stun.

- [ ] **Step 6: Verify Game Over**

Manual checks:

- When drift approaches threshold, the warning appears near the dragged side.
- When drift exceeds threshold, the run stops and says which social pressure took the center.

## Task 5.5: Capture Visual Evidence (validated harness)

**Files:**
- Use as-is: `tests/capture_visuals.gd` (already written and validated)

- [ ] **Step 1: Run the visual harness (windowed, NOT headless)**

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --script tests/capture_visuals.gd --quit-after 60
```

This drives Main into childhood, youth-pressure, and warm-voice states, writes PNGs to `builds/visual_evidence/`, and auto-asserts childhood near-darkness (`avg_luminance < 0.12`).

- [ ] **Step 2: Treat the output honestly**

- The harness prints three auto-verifiable `VISUAL_CHECK` lines that must all print `PASS` (exit code is non-zero while any fails): childhood `avg_luminance < 0.12`; pressure body red (`r>0.55 g<0.32 b<0.32`); warm body pink (`r>0.5 b>0.45 b>g`).
- Still human-judged from the PNGs (the harness cannot decide these): eyelid-vs-true-darkness shape, childhood HUD suppression, and voice/label placement. Goal must leave the PNGs and must NOT self-certify them.
- Baseline before repair (validated on this machine): darkness PASS but eyelid slit + full HUD still present; pressure samples `r=0.96 g=0.56 b=0.26` (orange) FAIL; warm samples `r=0.84 g=0.78 b=0.55` (gold) FAIL. After Tasks 2-4 both color checks must flip to PASS; then stop for human confirmation of the shape/placement items.

## Task 6: Web Export Smoke Test

**Files:**
- Modify as needed: `export_presets.cfg`

- [ ] **Step 1: Run local checks before export**

```bash
tests/run_checks.sh
```

Decide pass/fail from `OVERALL: PASS`, not from the exit code of any single raw command.

- [ ] **Step 2: Export the web build (robust, does not trust exit code)**

```bash
tests/run_export_check.sh
```

It re-exports the `Web` preset, scans output for failure strings, and proves `builds/web/index.wasm` (~37MB) plus the shell files landed. If it prints a `FAIL` about a missing export template, stop and report that web export is blocked by local Godot setup — do not claim completion.

- [ ] **Step 3: Browser smoke test**

Open the exported build in a local static server and verify:

- It loads in browser.
- Audio starts after first interaction.
- Keyboard input works.
- Stage 0 is near-black.
- Red/pink distinction is visible.

## Final Verification Before Marking Goal Complete

Run all robust gates (decide from their PASS lines, never from a raw exit code):

```bash
git diff --check
tests/run_checks.sh                                                                                          # model logic + parse safety
/Applications/Godot.app/Contents/MacOS/Godot --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --script tests/capture_visuals.gd --quit-after 60   # darkness + red + pink
tests/run_export_check.sh                                                                                    # web export artifacts
```

The goal can be marked complete ONLY when: `run_checks.sh` prints `OVERALL: PASS`; the three `VISUAL_CHECK` lines all print `PASS`; `run_export_check.sh` prints `OVERALL: PASS`; and the final report lists which human-judgment items (eyelid shape, HUD suppression, voice placement, audio, feel) are implemented-but-unverified, with the evidence PNGs attached. A fabricated all-green over unverified visuals is a failure, not a completion.

## Explicit Non-Goals Until P0 Passes

- Do not redesign the title, ending text, or whole narrative structure.
- Do not add new enemy types beyond pressure and warm voice.
- Do not add full voice acting or asset pipelines.
- Do not add a new scoring economy.
- Do not tune difficulty before the shifted-center and wrong-input invariants pass.
