# Biased Godot MVP Implementation Plan

> **Superseded for current goal execution:** This was the original build-from-zero MVP plan. For the current repair/alignment goal, use `docs/superpowers/plans/2026-07-04-biased-goal-alignment-repair.md` as the controlling plan.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a playable Godot 4.x MVP of `Biased` following the current design spec: radial parry, bias drift, self-centering, four life stages, and end reveal.

**Architecture:** Keep gameplay rules in a small pure GDScript model that can be tested headlessly. Keep the MVP scene as one `Node2D` that draws attacks, core, ring, HUD, stage text, and ending directly, so the jam build stays easy to iterate.

**Tech Stack:** Godot 4.6.2, GDScript, headless Godot script tests.

---

## File Structure

- Create `project.godot`: Godot project configuration and input actions.
- Create `scenes/Main.tscn`: Main scene with one `Node2D` root using `scripts/main.gd`.
- Create `scripts/gameplay_model.gd`: Testable gameplay state machine.
- Create `scripts/main.gd`: Rendering, input, HUD, stage transitions, and end reveal.
- Create `tests/test_gameplay_model.gd`: Headless behavior tests for the model.

## Task 1: Project Skeleton

**Files:**
- Create: `project.godot`
- Create: `scenes/Main.tscn`
- Create: `scripts/main.gd`

- [ ] **Step 1: Create Godot project config**

Add `project.godot` with `application/run/main_scene="res://scenes/Main.tscn"` and input actions for `parry_up`, `parry_down`, `parry_left`, `parry_right`, and `center_self`.

- [ ] **Step 2: Create the main scene**

Add `scenes/Main.tscn` with root `Node2D` named `Main` and script `res://scripts/main.gd`.

- [ ] **Step 3: Create a minimal main script**

Add `scripts/main.gd` with `_ready`, `_process`, `_unhandled_input`, and `_draw` stubs that draw a core circle and title text.

- [ ] **Step 4: Verify startup**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --quit-after 3
```

Expected: project starts without parse errors.

## Task 2: Gameplay Model Tests

**Files:**
- Create: `tests/test_gameplay_model.gd`
- Create: `scripts/gameplay_model.gd`

- [ ] **Step 1: Write failing tests**

Add tests that require these behaviors:

- Childhood hits add 2 levels to a direction.
- A hit pulls `ring_drift_offset` toward the source direction.
- A whiff locks input for 0.18 seconds.
- A hit grants 0.65 seconds of invulnerability.
- Self-centering moves the ring drift back toward zero.
- Perfect parry reduces the linked direction level.

- [ ] **Step 2: Run tests and watch them fail**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --script tests/test_gameplay_model.gd
```

Expected: failure because `scripts/gameplay_model.gd` is missing or incomplete.

## Task 3: Gameplay Model Implementation

**Files:**
- Modify: `scripts/gameplay_model.gd`
- Modify: `tests/test_gameplay_model.gd`

- [ ] **Step 1: Implement model constants and state**

Implement direction constants, stage definitions, parry window defaults, parameter levels, attack list, timers, ring drift, self meter, and run stats.

- [ ] **Step 2: Implement attack spawning and ticking**

Implement deterministic stage-based spawning, attack movement, stage progression, and run completion after the target duration.

- [ ] **Step 3: Implement parry, whiff, hit, and perfect parry**

Implement active-window checks, wrong/early press whiff lock, normal parry, perfect parry, hit effects, early anchoring weight, ring drift, and invulnerability.

- [ ] **Step 4: Implement self-centering**

Implement meter spending and drift reduction based on the Down parameter.

- [ ] **Step 5: Run tests**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --script tests/test_gameplay_model.gd
```

Expected: all tests pass.

## Task 4: Playable Main Scene

**Files:**
- Modify: `scripts/main.gd`
- Modify: `scenes/Main.tscn`

- [ ] **Step 1: Wire input into the model**

Map arrow keys and WASD to parry directions; map Space to self-centering.

- [ ] **Step 2: Draw core gameplay**

Draw fixed cross lanes, incoming attacks, off-center parry ring, core, self meter, stage label, and direction parameter state.

- [ ] **Step 3: Draw feedback**

Show hit flash, whiff flash, perfect parry flash, current voice fragment, and centering blur/spiral effect using simple primitives and text.

- [ ] **Step 4: Draw end reveal**

After the run completes, show direction stats, final parameter levels, and the final line `声音变了。中心记得。`.

- [ ] **Step 5: Verify startup**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --quit-after 5
```

Expected: project starts without parse errors.

## Task 5: Runtime Verification And Commit

**Files:**
- Modify as needed: `scripts/gameplay_model.gd`
- Modify as needed: `scripts/main.gd`

- [ ] **Step 1: Run headless tests**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --script tests/test_gameplay_model.gd
```

Expected: all tests pass.

- [ ] **Step 2: Run headless startup check**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA --quit-after 5
```

Expected: no parse errors or missing resource errors.

- [ ] **Step 3: Run the game locally for visual inspection**

Run:

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path /Users/haodong/Documents/GitHub/2026_gamejam_CiGA
```

Expected: game window opens to playable radial parry screen.

- [ ] **Step 4: Commit implementation**

Run:

```bash
git add project.godot scenes scripts tests docs/superpowers/plans/2026-07-04-biased-godot-mvp.md
git commit -m "Implement Biased Godot MVP"
```

Expected: implementation commit is created on `codex/biased-godot-mvp`.

## Self-Review

- Spec coverage at the time this plan was written: core parry, four directions, whiff lock, hit i-frame, ring drift, self-centering, stage progression, Chinese fragments, and end reveal were covered. This section is stale for the current goal because Game Over and stricter visual/action-category requirements were added later.
- Known gap: Web export validation depends on installed export templates and will be handled after the local MVP starts.
- Placeholder scan: no `TBD` or `TODO` entries are required to implement the MVP.
