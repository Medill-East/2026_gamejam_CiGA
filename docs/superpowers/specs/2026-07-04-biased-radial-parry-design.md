# Biased - Radial Parry Design

Date: 2026-07-04
Target: CiGA Game Jam 2026, Godot 4.x, Web export

## Intent

Build a short, playable 2D game about anchoring effect without presenting it like a psychology lesson. The player should experience bias as a change in action conditions: when a certain kind of external force hits them repeatedly, the whole system becomes easier to misread in that direction.

The player-facing fantasy is abstract: a life passing through voices and pressures from different directions. The real design target is meta-cognitive bias. The game should leave the player with the feeling: "I was not just reacting to attacks. I was being shaped by the kinds of attacks I failed to answer."

Design north star: bias should distort the player's perceived center and timing, not merely lower stats. If a mechanic only makes failure more punishing without changing how the player reads the world, it should be cut or treated as feedback, not theme.

Second north star: meaning must be delivered as hand-feel before it is delivered as information. Whole-self drift should feel physically irritating, and self-centering should feel like a small release. Text, color, sound, and the result screen should name an experience the player's hands already had, not carry the theme by themselves.

## Core Metaphor

The center is the player's self. Attacks arrive from four fixed directions, each representing a kind of outside pressure:

- Up: discipline, authority, elders, standards.
- Down: responsibility, burden, care, obligation.
- Left: caution, overthinking, avoidance.
- Right: impulse, action, risk, temptation.

The player is not trying to reject all pressure. A successful parry means hearing the pressure, identifying where it comes from, and not letting it move the player's center of judgment.

The raw directions are input geometry, not the player-facing narrative label. In the interface and feedback, show social meanings such as "规训 / 权威", "责任 / 牵挂", "审慎 / 退缩", and "冲动 / 机会" instead of reducing the system to "上 / 下 / 左 / 右".

## Core Gameplay

The game is a radial parry rhythm/action game.

Attacks spawn from up, down, left, or right and move toward the screen center along fixed cross-shaped paths. Around the player is a parry ring. The player must press the matching direction while the attack is inside the ring. If the attack enters the core, it hits the player.

The attack geometry never rotates or becomes diagonal. Bias is shown by moving the player's parry ring and changing timing conditions, not by making incoming paths spatially confusing.

Input:

- Arrow keys or WASD: parry matching direction.
- Space hold: self-centering action.

Parry outcomes:

- Whiff: pressing too early, pressing the wrong direction, or pressing outside the active window locks input for 0.18s and applies a short visible hard-stun. This prevents four-key sweeping and makes reckless reaction a real cost. Four-key sweep must never be an optimal strategy.
- Normal parry: blocks the attack and grants Self Meter.
- Perfect parry: blocks the attack, grants more Self Meter, and improves the global parameter linked to that direction.
- Hit: applies hit stun and worsens the global parameter linked to that direction.
- Rejected warm voice: if the player reflexively parries a rare warm non-attack voice, it disappears, costs Self Meter, briefly locks input, and applies the same short wrong-input hard-stun.

After any hit, the player receives 0.65s of invulnerability. During invulnerability, incoming attacks can remain visible but cannot hit. This prevents stun chains and keeps the run readable.

There is a Game Over state if the self is dragged too far in one direction. The warning should appear before failure, and the failure should say which direction took the player away from center. This is not a health bar death; it is losing the center completely.

## Warm Voices

From the youth/midlife stage onward, a small number of incoming objects are not attacks. They use the same radial grammar but should be allowed into the core. If accepted, they restore Self Meter, reduce self drift, and repair the strongest damaged parameter by one level.

This is the meta-anchoring check. By that point, the game has trained the player that incoming things should be parried. Warm voices test whether the player can notice when that learned reflex has become another anchor.

Warm voice examples:

- "可以慢一点。"
- "我在。"
- "不用证明。"
- "先回来。"

Warm voices should look and sound softer than attacks and clearly avoid the hostile visual language of pressure attacks. They should be readable enough that a player can learn "this one might be received, not parried" from visual and audio cues, but not so separate that they feel like an unrelated pickup item.

## Bias Drift And Global Parameters

Each direction first affects drift: when an attack hits, the player's whole self is pulled toward the source direction. The visible core, parry ring, incoming-hit check, warm-voice acceptance check, and self-centering target must all use the same shifted self position. If the player is hit from the left, the self drifts left; if hit from above, it drifts upward. The true center remains visible as a reference, but the player is no longer there. Future attacks from that side enter the player's shifted ring and shifted core at distorted times, so the player's learned timing reference becomes biased.

Implementation invariant: there must not be a hidden "screen-center core" after drift. Any model method that asks "is this attack on the ring?" or "has this attack reached the player?" must compute distance from the shifted self center, not from `Vector2.ZERO` or the screen center.

Self-centering exists to repair this drift. Without drift, centering has no mechanical reason to exist.

Each direction also controls one global gameplay parameter. Direction effects persist across future attacks, so the player is gradually reshaped by past hits and recoveries.

| Direction | Meaning | On Hit | On Perfect Parry |
| --- | --- | --- | --- |
| Up | Discipline | Increase global hit stun duration | Decrease global hit stun duration |
| Down | Responsibility | Decrease self-centering step distance | Increase self-centering step distance |
| Left | Caution | Narrow the parry ring window | Widen the parry ring window |
| Right | Impulse | Increase apparent attack speed | Decrease apparent attack speed |

Recommended discrete levels:

- Hit stun duration: 0.10s, 0.20s, 0.35s, 0.50s.
- Centering step multiplier: 100%, 80%, 60%, 40%.
- Parry ring width multiplier: 100%, 85%, 70%, 55%.
- Apparent attack speed multiplier: 100%, 115%, 130%, 150%.

Each hit on a direction increases its parameter level by 1, capped at level 3. Childhood and adolescence hits have anchoring weight: they add 2 levels instead of 1. This gives early information a privileged role and makes the anchoring theme mechanically explicit.

Each perfect parry on that direction decreases its parameter level by 1, capped at level 0. Perfect parries can repair early damage, but early damage is heavier and therefore harder to undo.

Normal parries should not change these parameter levels. This keeps the distinction clear: normal parry survives the moment; perfect parry repairs the long-term bias.

The Right direction changes apparent attack speed: the visual/audio telegraph and movement presentation speed up, but the run's underlying attack schedule should stay deterministic where possible. This preserves the idea that the river did not fully change; the player's perception and timing relation changed.

## Self Meter And Centering

Successful parries fill Self Meter. Space hold spends Self Meter to perform self-centering.

While self-centering:

- The parry ring rotates or spirals back toward the player/self center.
- The background and incoming voices become blurred and muffled.
- The player cannot parry during the centering action.
- The action is not invulnerability; it is a deliberate pause to recalibrate.

Self-centering moves the self and ring together toward the true center using the current centering step multiplier. If the Down parameter is damaged, centering takes longer and costs more meter.

The emotional reading should be: "I need to be responsible for myself before I answer everyone else."

## Life Progression

The game is one continuous run, not four separate levels. Life stages change perception and available attack directions over time.

1. Childhood
   - Only Up attacks appear.
   - Vision is true near-darkness, not an eyelid slit, not a theatrical mask, and not merely a dark background behind normal UI. The player should feel that they cannot see yet.
   - Attacks are huge, blurry directional light masses in the darkness. They become easier to place only as they approach the body.
   - Voices are mostly unintelligible sounds; visible text should be garbled marks rather than readable Chinese words.
   - The player learns that attacks can be sensed by direction and timing before they can be understood.
   - Because only Up exists, the player can follow the pressure without understanding it. This doubles as the tutorial and makes early discipline feel natural rather than explained.
   - Childhood still uses strong early anchoring for long-term parameters, but its drift failure threshold is more forgiving so the player sees warning and bias before losing the run.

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
- Rare warm voices may appear and should be allowed in, forcing the player to question the "parry everything" habit.

Runtime target: 4-6 minutes total. Each stage should last roughly 60-90 seconds, with the exact duration tuned for web playtesting.

## Narrative Treatment

Avoid explicit psychology terminology during play. Do not explain "anchoring effect", "bias", "heuristic", or "cognitive distortion" in the main game.

Use short Chinese voice/text fragments as atmospheric anchors:

- Childhood: garbled visible fragments such as "░░░", "▒▒▒", "≋≋≋", "⌁⌁⌁"; sound should be muffled, murmuring, and hard to parse.
- Adolescence: short discipline, obedience, school, comparison, and caution fragments.
- Youth/Midlife: clearer social, work, relationship, responsibility, risk, and opportunity fragments.
- Old Age: semantic fragments fade back toward broken phrases and sound.

These lines should feel like life pressure, not tutorial text. A voice should appear near the side it comes from, not as a universal subtitle at the top of the screen.

End reveal:

- Show a simple timeline of the run.
- Show how each direction's parameter changed over time.
- Show how many warm voices were accepted versus reflexively rejected.
- Show an objective attack timeline compared with the player's distorted ring/parameter timeline.
- Final line: "声音变了。中心记得。"

## Visual Design

The screen is centered around a glowing core/player and a circular parry ring.

Stable readability rules:

- Attacks always move on a fixed cross: top, bottom, left, right.
- The player/core and parry ring drift together; attack geometry stays fixed.
- Raw axes should remain legible as controls and geometry, but they should not be the main narrative labels.
- Ring width visually matches the current parry window.
- Apparent attack speed changes must be visually legible.
- Current drift direction must be visible at a glance. The whole self should physically sit off-center, not only show a tiny status icon.
- If drift is close to failure, a directional warning should appear near that side.
- Pressure attacks and warm voices must have visibly different silhouettes: pressure is solid/hostile and red, warm is softer, hollow, and pink.

Stage visual progression:

- Childhood: true near-darkness, huge blurred directional light blobs, minimal UI, unreadable glyphs. Do not draw eyelid-slit occlusion.
- Adolescence: clearer edges, stronger color coding.
- Youth/Midlife: crisp ring, clean timing feedback, strongest sense of agency.
- Old Age: darkening vignette, softened edges, sounds more important again.

Color semantics:

- Pressure attacks that should be parried use one action color: red.
- Warm voices that should be received use one action color: pink.
- Direction colors are secondary UI/semantic accents only. They may be used for lane labels, history charts, or directional warning text, but they must not make attack bodies look like four unrelated object types.
- The player must be able to identify "parry this" versus "receive this" by color and silhouette before reading text.

Direction accent colors:

- Up: cool blue-gray.
- Down: muted green.
- Left: violet.
- Right: warm orange.
- Self/center: warm pale gold.

## Audio Design

Audio is important because early and late stages reduce visual certainty.

Each direction should have a distinct sound identity, even when text is unreadable:

- Up: low authoritative tone or downward strike.
- Down: heavy grounded pulse.
- Left: soft delayed tick or hesitant echo.
- Right: sharp quick strike.

The same directional sound may become language-like in adolescence/youth and return to more abstract sound in old age.

Perfect parry should have a clean resolving sound. Hit should produce a directional distortion plus parameter feedback.

The MVP can use procedural tones instead of recorded assets, but it must not be silent. Childhood sounds should be muffled and low, so the stage feels like hearing through a covered ear. Incoming cues should grow louder and slightly higher as they approach, giving a simple Doppler-like sense of nearness.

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

- Attack: direction, distance_to_center, speed, state, kind (`pressure` or `warm`).
- Parameter state: up_level, down_level, left_level, right_level.
- Player state: self_meter, self/ring drift offset, centering_active, current_stage, invulnerable_timer, whiff_lock_timer, game_over, failure_direction.
- Run stats: hits/parries/perfects by direction, warm accepted/rejected counts, parameter history snapshots.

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
- The player can feel that repeated hits pull the whole self off-center and change later reads.
- Self-centering is readable and meaningful.
- Warm voices make "parry everything" fail as a universal rule without feeling like a cheap trick.
- Childhood should feel truly dark, blurred, and muffled; the words should not read like ordinary subtitles.
- Childhood should not look like an eyelid slit, narrow viewport, or normal scene hidden by a simple theatrical mask.
- Childhood should warn and remain playable through several low-information misses before it can Game Over.
- Voice/text fragments should appear from their direction of origin.
- Pressure attacks must read as red. Warm voices must read as pink. Direction accent colors must not compete with this action-category language.
- Each direction needs a distinct visual and audio identity, and its visible label should preserve social meaning rather than only saying "up/down/left/right".
- If drift becomes extreme, the player receives a clear warning and then Game Over if they do not recover.
- The life progression changes perception without breaking input clarity.
- The final result screen makes the player reflect on how past hits changed later difficulty.
- The Godot Web export runs in a browser.

Greybox stripped-text test: remove voice lines, social labels, and the result explanation. After two minutes, a fresh player should still describe the experience as something like "the game keeps pushing my center off and I have to get it back." If they only say "it is a parry game where mistakes make the controls worse," the theme is still relying too much on text.

## Risk Controls

- First hour must validate Godot Web export in browser. If web export fails, pivot to desktop build plus recording rather than discovering export risk at the end.
- If the four global parameters feel too complex, keep ring drift plus Left/Right timing effects for the first playable build, then add Up and Down.
- If Space centering is hard to balance, make it a simple hold-to-center action with fixed meter cost.
- If life-stage visual effects hurt readability, reduce them to vignette, blur, and ring/attack scale changes.
- If voice/text content is too costly, use short text flashes and directional tones first.
- If players do not notice parameter changes, exaggerate values rather than adding more explanation.
- If warm voices feel arbitrary, reduce their frequency and make their accepted/rejected consequences clearer before adding explanatory text.

## Implementation Defaults

Use these defaults unless playtesting shows a clear problem:

- Title: `Biased`.
- Controls: support both arrow keys and WASD for direction parry.
- Self Meter: 5 segments.
- Normal parry: +1 Self segment.
- Perfect parry: +2 Self segments and improve that direction's parameter by one level.
- Space hold: consumes Self continuously while moving the ring toward center.
- Whiff lock: 0.18s.
- Hit invulnerability: 0.65s.
- Game Over: if drift exceeds the failure threshold, stop the run and show which direction took the player away from center.
- Warm voices: appear rarely from youth/midlife onward; accepting one restores Self and repairs drift, parrying one rejects it and costs Self.
- End reveal: short text plus a simple parameter timeline showing how hits and perfect parries changed the run.

## Stretch Ideas

Only consider these after the MVP is playable in browser:

- Directional "submission" at max parameter level: if one direction reaches level 3 and stays there, some attacks from that direction may be auto-accepted without granting Self until the player perfect-parries or centers enough to break out.
