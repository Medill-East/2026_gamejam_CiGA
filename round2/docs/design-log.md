# Round2 — Design & Decision Log

**Purpose.** Living decision/trajectory record for round2 (the racing submission). Same discipline as
round1's log. The vision lives in [`north-star.md`](north-star.md); this file tracks *how the build
evolves and why*. When direction changes, **add a Trajectory entry — don't rewrite history.**

**Maintainers.** **Codex appends here as it builds** (per the Working agreement in north-star.md).
Claude owns the verified tree-state line. 无涘 = director.

---

## Where we are now (living handoff state)

- **Status:** complete round2 racing vertical slice implemented with an extended ~100s run whose four
  stages each have at least 15s of model-tested breathing room. It now uses
  bicycle-like steering (front wheel angle → vehicle heading → world movement), slower early camera
  angle follow plus lateral camera-position lag / turn-framing so the car visibly presses to one
  side before the chase camera catches up, a larger outlined car with visible
  front/rear, wheels, tire tread, windshield, contact shadow, and tire traces, stronger damping /
  longer wheelbase for less plastic steering, a 7-path world-space road graph with branches /
  crossings / a loop / branch exits that all merge before the stadium, off-road detection against the
  nearest road, fixed world road markings that no longer change with the player's chosen path,
  smoothed visual road curves, reduced near-camera road seams, a continuous camera arc (early
  overhead map view → chase view → near first-person hood view), a tested focus/pressure overlay
  that narrows the late view and strengthens final speed lines, wilderness marks with fading debug
  grid, stadium rails / crowd blocks plus a simple arena gate, continuous North Star brightening,
  origin-shadow replay in the final sprint, crash/restart, finish state, final-stage heartbeat +
  crowd audio swell, white fade, flatline tone, ending text, generated engine/rumble/crowd audio, and
  Web export.
- **Tree state (2026-07-05):** **GREEN — Claude-verified.** Claude took over implementation (codex out
  of quota) and reverted an external-model working-tree mess back to `be65d2a` (stashed, recoverable).
  All four gates re-run and pass: `round2/tests/run_checks.sh`, windowed
  `round2/tests/capture_smoke.gd`, `round2/tests/run_export_check.sh`, `git diff --check`. Web export
  produces a 37MB wasm + shell. Committed as a clean checkpoint.
- **Verification backbone:** `round2/tests/run_checks.sh` covers model + presentation + parse safety;
  `round2/tests/run_export_check.sh` proves Web artifacts; `round2/tests/capture_smoke.gd` writes
  lightweight evidence PNGs for start / turning car / growth forks / final race / ending.

## Open threads

- **Confirmed mechanics:** steer-by-the-star as destination anchor is implemented. Shadow =
  ghost-replay of the player's earlier line is implemented in the final sprint as the origin anchor.
- **Needs human feel-check:** whether the extended ~100s route now has enough pacing without feeling
  overlong, whether the growth road network reads as "many valid routes that converge" instead of
  visual clutter, whether the larger wheel-readable car plus stronger damping / longer wheelbase now
  gives enough tire grip, whether the new lateral camera lag makes steering feel like turning instead
  of translation, whether the focus/pressure overlay makes the camera push-in feel intentional rather
  than only darker, whether field → stadium transition is clear enough in motion, whether final
  heartbeat + crowd swell + white fade lands emotionally, whether engine audio is audible enough in
  Web, and whether star + shadow together read as destination + origin anchors during play.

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

### 3. Car-control and north-star arc repair — 2026-07-05
Driven by 无涘's critique that the vehicle still felt like sideways translation and did not show a
car body, wheels, camera push-in, wilderness roads, stadium, or finish clearly enough. Replaced the
control root with **front wheel steer angle → vehicle heading → lateral motion**, so turning is no
longer a direct `x` translation; added tests for steer angle, retained heading, camera distance, and
stage profiles. Rendering now rotates the car body, draws four wheels and front-wheel turn angle,
pushes the camera into a hood/cockpit view, makes the road yaw relative to the car heading, adds
old wilderness path traces, expands fork noise, and draws a visible finish gate/light. Evidence:
`round2/builds/visual_evidence/02_turning_car.png`,
`round2/builds/visual_evidence/03_growth_forks.png`,
`round2/builds/visual_evidence/04_final_race.png`,
`round2/builds/visual_evidence/05_ending_text.png`.

### 4. Origin-shadow anchor implemented — 2026-07-05
North-star doc says the final sprint should reveal a shadow that is also the player: past self
arriving with present self. Implemented a lightweight replay system in the model: driving records
distance / line / heading samples, and the final sprint exposes a `shadow_state` from the player's
earlier line. Rendering now draws that shadow as a translucent previous car beside the current run,
moving toward the same star and finish. Added model tests proving samples are recorded and the
shadow becomes visible in the final sprint. Evidence remains:
`round2/builds/visual_evidence/04_final_race.png`.

### 5. Steering readability polish — 2026-07-05
After the first car-control repair, the model was correct but the live feel still risked reading as
lateral camera drift. Strengthened the visible steering cues: wheel and body outlines are brighter,
road yaw reacts more strongly to vehicle heading, the hood/cockpit view shows a steering mark, and
the final camera distance moves closer. Evidence screenshot `02_turning_car.png` now shows the car
body and wheels angled against a yawing road rather than a flat horizontal bar.

### 6. Chase-camera turn feel pass — 2026-07-05
Further reduced the "sideways sprite" reading by separating vehicle heading from camera heading.
The car now turns first, while the chase camera catches up with lag; the road uses camera heading
instead of raw vehicle heading, so steering begins as a visible car/body/steering response rather
than immediate screen translation. Added tire traces behind the rear wheels and strengthened the hood
steering mark. Evidence: refreshed `round2/builds/visual_evidence/02_turning_car.png`.

### 7. World-space road-network and camera arc repair — 2026-07-05
Driven by 无涘's critique that the prior pseudo-3D build still felt like a spaceship and that forks
were decorative instead of places to actually drive. Replaced the screen-space road illusion with a
world-space car model and a road graph: the car has `car_pos`, heading, steering angle, speed, and
off-road collision against the nearest path; the growth section now contains multiple drivable roads,
crossings, and a loop path. Rendering projects the same world state through a continuous camera arc:
overhead map-like origin view, then chase view through the branching roads, then near first-person
hood view for the final sprint. Evidence:
`round2/builds/visual_evidence/01_start.png`,
`round2/builds/visual_evidence/03_growth_roads.png`,
`round2/builds/visual_evidence/04_final_race.png`.

### 8. Steering readability and stage dressing pass — 2026-07-05
Driven by the remaining critique that the vehicle still read as a horizontal bar and steering still
risked reading as lateral translation. Kept the world-space model, but slowed early/mid camera
follow so car yaw is visible before the world catches up; enlarged the car, added a dark outline,
windshield, highlighted wheels, front-wheel steer angle, and tire traces. Added wilderness marks so
the origin is not only a grid, and added stadium rails / crowd blocks so the final race reads more
like a track before the white finish. Evidence refreshed:
`round2/builds/visual_evidence/01_start.png`,
`round2/builds/visual_evidence/02_turning_car.png`,
`round2/builds/visual_evidence/03_growth_roads.png`,
`round2/builds/visual_evidence/04_final_race.png`.

### 9. Extended route, fixed road markings, and finish crescendo — 2026-07-05
Driven by 无涘's critique that the road still felt patched together, the run was too short, the
branches did not yet communicate "any road can continue", and the finish needed to fade through
heartbeat / cheering instead of cutting to white. Extended the course to `17000` world units and
added a model test proving normal autopilot lasts at least one minute; expanded the growth road
network to seven physical paths with side branches, outer branches, a loop, an exit, and a common
merge before the stadium; made road markings fixed world geometry instead of changing with the
player's current path; reduced near-camera road seams; slowed acceleration and steering response
while increasing wheelbase / damping for more grounded tire feel; added final-stage heartbeat pulses,
stronger crowd noise, gradual pre-finish white, slower ending text fade, and retained the flatline
tone at completion. Evidence refreshed:
`round2/builds/visual_evidence/02_turning_car.png`,
`round2/builds/visual_evidence/03_growth_roads.png`,
`round2/builds/visual_evidence/04_final_race.png`,
`round2/builds/visual_evidence/05_ending_text.png`.

### 10. Stage pacing and road/vehicle polish — 2026-07-05
Continuation against the north-star goal after the latest GREEN commit: the goal still required the
build to feel less like a lateral token and more like steering a car through a continuous arc. Added
a model test proving each of the four playable stages lasts at least 15 seconds under normal driving,
then extended the route to `21000` world units and moved the final sprint threshold from 78% to 76%
so the last stage has time to breathe. Visual road rendering now uses smoothed Catmull-Rom samples
over the physical road graph, while the underlying collision remains the simple tested polyline
network. The car now has clearer front / rear identity, headlights, taillights, tire tread, contact
shadow, and stronger wheel silhouettes; the early debug-like ground grid fades out more aggressively
so wilderness and stadium dressing carry more of the scene. Evidence refreshed:
`round2/builds/visual_evidence/02_turning_car.png`,
`round2/builds/visual_evidence/03_growth_roads.png`,
`round2/builds/visual_evidence/04_final_race.png`,
`round2/builds/visual_evidence/05_ending_text.png`.

### 11. Lateral chase-camera lag — 2026-07-05
The remaining "it still feels like sliding" root cause was presentation-side: the camera position was
always pinned to the car, so even correct heading / wheel logic kept the car nearly fixed at screen
center. Added a presentation test that fails unless a sustained turn creates measurable horizontal
camera lag and visible screen drift, then introduced `camera_pos` plus `_update_camera(delta)` in the
main scene. The camera now follows angle and lateral position separately, with a turn-framing bias
that leaves the camera slightly behind the steering direction; the car presses to one side before the
chase camera catches up. The smoke capture harness now initializes `camera_pos` and advances
`_update_camera()` so `02_turning_car.png` reflects this live presentation behavior. Evidence:
`round2/builds/visual_evidence/02_turning_car.png`.

### 12. Camera focus and speed-pressure pass — 2026-07-05
Continued against the north-star requirement that the camera should visibly pull forward, narrow, and
focus as the race accelerates. Added presentation tests for `_focus_vignette_alpha()` and
`_speed_pressure_alpha()` so late-game narrowing / pressure cannot silently collapse back to a pure
projection-number change. The main scene now draws a lightweight focus overlay: side vignettes narrow
the late view, final speed lines strengthen with speed and progress, and the stadium transition has a
simple arena gate so the field-to-track change is not only side rails. Evidence refreshed:
`round2/builds/visual_evidence/01_start.png`,
`round2/builds/visual_evidence/04_final_race.png`,
`round2/builds/visual_evidence/05_ending_text.png`.

### 13. Claude takeover — North Star + ending polish — 2026-07-05
Codex ran out of quota; an external model then made an unverifiable mess in the working tree. Claude
(gate role) reverted it by stashing the two dirtied scripts back to `be65d2a`, confirmed the reverted
build still passes all four gates + Web export (the shippable safety net), then — with ~1h to
submission and director discretion ("你随意吧") — made two low-risk, screenshot-verified visual wins:
- **North Star** redrawn from a `⊕` targeting reticle into a warm layered glow + diagonal twinkle + hot
  core that grows with brightness (`_draw_star`), so it reads as a distant light you steer toward.
- **Ending** whiteout warmed from clinical `(1,1,1)` to `(1.0,0.99,0.95)`; fixed `capture_smoke` to
  freeze the ending at `ending_time=4.0` so the payload line renders in evidence — confirmed the
  black-on-warm-white "不要忘记你从哪里来 / 不要忘记你要到哪里去" lands.
Feel / pacing / audio were deliberately NOT touched — they can't be screenshot-verified, and the rule
under deadline was do-not-break-the-shippable-build. Evidence:
`round2/builds/visual_evidence/04_final_race.png`, `round2/builds/visual_evidence/05_ending_text.png`.

<!-- Codex: append entry 1, 2, ... below as you deliver batches. Keep entries distilled. -->
