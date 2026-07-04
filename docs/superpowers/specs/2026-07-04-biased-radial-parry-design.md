# Biased - Radial Parry Design

Date: 2026-07-04
Target: CiGA Game Jam 2026, Godot 4.x, Web export

## Intent

Build a short, playable 2D game about anchoring effect without presenting it like a psychology lesson. The player should experience bias as a change in action conditions: when a certain kind of external force hits them repeatedly, the whole system becomes easier to misread in that direction.

The player-facing fantasy is abstract: a life passing through voices and pressures from different directions. The real design target is meta-cognitive bias. The game should leave the player with the feeling: "I was not just reacting to attacks. I was being shaped by the kinds of attacks I failed to answer."

## Core Metaphor

The center is the player's self. Attacks arrive from four fixed directions, each representing a kind of outside pressure:

- Up: discipline, authority, elders, standards.
- Down: responsibility, burden, care, obligation.
- Left: caution, overthinking, avoidance.
- Right: impulse, action, risk, temptation.

The player is not trying to reject all pressure. A successful parry means hearing the pressure, identifying where it comes from, and not letting it push them off center.

## Core Gameplay

The game is a radial parry rhythm/action game.

Attacks spawn from up, down, left, or right and move toward the center along fixed cross-shaped paths. Around the player is a parry ring. The player must press the matching direction while the attack is inside the ring. If the attack enters the core, it hits the player.

Input:

- Arrow keys or WASD: parry matching direction.
- Space hold: self-centering action.

Parry outcomes:

- Miss: no effect if pressed too early or wrong direction.
- Normal parry: blocks the attack and grants Self Meter.
- Perfect parry: blocks the attack, grants more Self Meter, and improves the global parameter linked to that direction.
- Hit: applies hit stun and worsens the global parameter linked to that direction.

## Global Parameters

Each direction controls one global gameplay parameter. Direction effects persist across future attacks, so the player is gradually reshaped by past hits and recoveries.

| Direction | Meaning | On Hit | On Perfect Parry |
| --- | --- | --- | --- |
| Up | Discipline | Increase global hit stun duration | Decrease global hit stun duration |
| Down | Responsibility | Decrease self-centering step distance | Increase self-centering step distance |
| Left | Caution | Narrow the parry ring window | Widen the parry ring window |
| Right | Impulse | Increase global attack speed | Decrease global attack speed |

Recommended discrete levels:

- Hit stun duration: 0.10s, 0.20s, 0.35s, 0.50s.
- Centering step multiplier: 100%, 80%, 60%, 40%.
- Parry ring width multiplier: 100%, 85%, 70%, 55%.
- Attack speed multiplier: 100%, 115%, 130%, 150%.

Each hit on a direction increases its parameter level by 1, capped at level 3. Each perfect parry on that direction decreases its parameter level by 1, capped at level 0.

Normal parries should not change these parameter levels. This keeps the distinction clear: normal parry survives the moment; perfect parry repairs the long-term bias.

## Self Meter And Centering

Successful parries fill Self Meter. Space hold spends Self Meter to perform self-centering.

While self-centering:

- The player rotates or spirals back toward center.
- The background and incoming voices become blurred and muffled.
- The player cannot parry during the centering action.
- The action is not invulnerability; it is a deliberate pause to recalibrate.

Self-centering moves the player toward center using the current centering step multiplier. If the Down parameter is damaged, centering takes longer and costs more meter.

The emotional reading should be: "I need to be responsible for myself before I answer everyone else."

## Life Progression

The game is one continuous run, not four separate levels. Life stages change perception and available attack directions over time.

1. Childhood
   - Only Up attacks appear.
   - Screen starts nearly black.
   - Attacks are large, blurry light masses.
   - Voices are mostly unintelligible sounds.
   - The player learns that attacks can be sensed by direction and timing before they can be understood.

2. Adolescence
   - Left and Right attacks are added.
   - Visual clarity improves.
   - Voices become partially meaningful.
   - Common lines imply caution, obedience, speed, comparison, or opportunity.
   - The player starts forming action habits.

3. Youth and Midlife
   - Down attacks are added.
   - Visual clarity and input responsiveness are at their best.
   - This is the most satisfying combat phase.
   - The player is likely to believe they understand the system.
   - Responsibility pressure appears and makes self-centering harder when mishandled.

4. Old Age
   - All four directions remain active.
   - Vision gradually darkens again.
   - Attack motion can feel slower because the player has experience, but damaged parameters still matter.
   - Voices lose semantic clarity and return toward sound, direction, and rhythm.
   - The final challenge is not speed alone; it is staying centered while every learned bias competes for control.

## Narrative Treatment

Avoid explicit psychology terminology during play. Do not explain "anchoring effect", "bias", "heuristic", or "cognitive distortion" in the main game.

Use short voice/text fragments as atmospheric anchors:

- Up: "You should...", "Listen.", "Be good.", "This is the rule."
- Down: "Take care of this.", "They need you.", "Do not drop it."
- Left: "Think again.", "Wait.", "Are you sure?", "Better not."
- Right: "Now.", "Go.", "Do not miss it.", "Prove it."

These lines should feel like life pressure, not tutorial text.

End reveal:

- Show a simple timeline of the run.
- Show how each direction's parameter changed over time.
- The final line can imply the meta layer without over-explaining: "The voices changed. The center remembered."

## Visual Design

The screen is centered around a glowing core/player and a circular parry ring.

Stable readability rules:

- Attacks always move on a fixed cross: top, bottom, left, right.
- Player drift and visual distortion may show bias, but attack geometry stays fixed.
- Ring width visually matches the current parry window.
- Attack speed changes must be visually legible.

Stage visual progression:

- Childhood: black screen, huge blurred light blobs, minimal UI.
- Adolescence: clearer edges, stronger color coding.
- Youth/Midlife: crisp ring, clean timing feedback, strongest sense of agency.
- Old Age: darkening vignette, softened edges, sounds more important again.

Direction colors:

- Up: cool blue-gray.
- Down: muted green.
- Left: violet.
- Right: warm orange.
- Self/center: warm pale gold.

## Audio Design

Audio is important because early and late stages reduce visual certainty.

Each direction should have a distinct sound identity:

- Up: low authoritative tone or downward strike.
- Down: heavy grounded pulse.
- Left: soft delayed tick or hesitant echo.
- Right: sharp quick strike.

The same directional sound may become language-like in adolescence/youth and return to more abstract sound in old age.

Perfect parry should have a clean resolving sound. Hit should produce a directional distortion plus parameter feedback.

## Technical Scope

Engine: Godot 4.x, GDScript, 2D.

Scene count:

- One main gameplay scene.
- Optional title/results overlay in the same scene.

Core nodes:

- Main scene root.
- Player/core node.
- Parry ring renderer.
- Attack manager.
- Attack instances.
- Game state/life progression controller.
- Parameter state controller.
- UI overlay for Self Meter and current stage.
- Audio manager.

Data model:

- Attack: direction, distance_to_center, speed, state.
- Parameter state: up_level, down_level, left_level, right_level.
- Player state: self_meter, drift_offset, centering_active, current_stage.
- Run stats: hits/parries/perfects by direction, parameter history snapshots.

## Out Of Scope For MVP

- Multiplayer.
- Long narrative branching.
- Full character animation.
- Complex physics collisions.
- Procedural voice generation.
- More than four directions.
- Separate levels for every life stage.
- Large asset pipeline.

## Success Criteria

The MVP is successful if:

- A player can immediately understand that attacks come from four directions and must be parried at the ring.
- The player can feel the consequences of repeated hits from different directions.
- Self-centering is readable and meaningful.
- The life progression changes perception without breaking input clarity.
- The final result screen makes the player reflect on how past hits changed later difficulty.
- The Godot Web export runs in a browser.

## Risk Controls

- If the four global parameters feel too complex, keep only Up, Left, and Right for the first playable build, then add Down.
- If Space centering is hard to balance, make it a simple hold-to-center action with fixed meter cost.
- If life-stage visual effects hurt readability, reduce them to vignette, blur, and ring/attack scale changes.
- If voice/text content is too costly, use short text flashes and directional tones first.

## Implementation Defaults

Use these defaults unless playtesting shows a clear problem:

- Title: `Biased`.
- Controls: support both arrow keys and WASD for direction parry.
- Self Meter: 5 segments.
- Normal parry: +1 Self segment.
- Perfect parry: +2 Self segments and improve that direction's parameter by one level.
- Space hold: consumes Self continuously while moving the player toward center.
- End reveal: short text plus a simple parameter timeline showing how hits and perfect parries changed the run.
