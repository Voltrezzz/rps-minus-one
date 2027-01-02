# MINUS ONE feature inventory

## Shared C++ foundation

Verified on `main` at `4e97653` and `engine-foundation` at `d887211`. The legacy root `main.cpp` is a separate streak-based prototype.

| Feature | Implementation | Verification |
|---|---|---|
| Gesture model | Scoped enums and HandPair struct | Rule tests |
| Dual-hand rules | Independent selections and explicit withdrawal | Rule tests |
| Winner determination | Deterministic RPS outcome function | All 9 final comparisons |
| Match state machine | Selecting, Withdrawing, RoundResolved, MatchComplete | Match-state tests |
| Commit/reveal | Public pair view gated until both submissions; no pending withdrawal view | Match-state tests |
| First to five scoring | Winner gains one point, draws unchanged | Match-state tests |
| Round history | Vector of completed records and score snapshots | Match-state tests |
| Random timeout fallback | Caller-invoked, seedable valid selection/withdrawal | Match-state tests |
| Opponent policy | Interface for replaceable opponent strategies | Controller tests with observing policy |
| Random AI baseline | Uniform gesture and hand choices with explicit seed | 6,000 sampled gestures and 3,000 withdrawals |
| Single-player loop | Controller plus playable CLI harness | Scripted full match and invalid input smoke tests |

## Browser branch only

| Feature | Implementation | Phase 0 verification |
|---|---|---|
| Local browser integration | Node HTTP server and native C++ child process | Handler and real socket tests passed |
| Timed decisions | Server-owned 10/5-second deadlines, queue and revisions | Default deadlines observed, shortened timeout and competing action tests passed |
| Playable encounter | Menu, paired buttons, lock, withdrawal, score, manual next, replay | Chromium round at two viewport sizes and API match to completion |
| Room and hands | Canvas 2D perspective drawing with procedural animation | Source review and browser smoke including reduced motion |

## Godot host — Phase 1

| Feature | Implementation | Verification |
|---|---|---|
| Optional native build | CMake, pinned godot-cpp, Godot 4.7 descriptor | Linux Debug and Release loaded in a headless editor |
| Independent encounters | RefCounted session owns policy, controller and fallback RNG | Restart, independent sessions and destruction checks |
| Public state | Fresh snapshots, gated pairs and results, generation and revision tokens | 138 direct C++ states matched on both builds and the browser bridge |
| Input validation | Reject invalid types, ranges, phases and old tokens | Negative tests and no state changes on rejection |

## Desktop prototype — Phases 2 and 3

| Feature | Implementation | Verification |
|---|---|---|
| Three match modes | C++ targets 5, 3 or unlimited, cumulative counters and at most 128 recent records for endless | All 324 pair/withdrawal combinations in four orders, both winners, 12,000 endless rounds |
| Desktop timing | Monotonic clock, random fallback, two reveal stages and automatic progression | Fake-clock tests and full real-time Godot match |
| Input | Mouse or keyboard, private draft, skip, pause on focus loss, resume, finish endless, confirm discard, replay | Scene tests exercise the actual controls |
| Seated encounter | Enclosed 3D room, limited mouse look, breathing, four animated placards and static masked figure | Render probes at 16∶9 and 4∶3 |
| Lighting and feedback | Worn wood and concrete, pendant shadows, table clock, mechanical-style scoreboard, two temporary graphics presets | [Play guide](docs/PROTOTYPE.md) and [measurements](PROGRESS.md) |

## Proposed only

Final character art, spatial sound, a longer cinematic introduction and additional accessibility settings are planned in [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md). Multiplayer is deferred.

## Phase 4 · Roulette encounter

- **Default desktop mode** — each side has one hidden live position in six. Every third consecutive draw removes a blank where available, blanks use one chamber, and impact ends the run. The three classic modes remain available.
- **Hands and props** — four skinned hands use rock, paper, scissors, neutral and grip poses. Both props animate at setup. Only the losing side raises its prop. Drag the room with either mouse button to look around.
- **HUD** — circular gesture icons with keyboard labels and round hit areas. Roulette replaces the points board with two cylinder icons, numeric counters and segmented bars. The death sequence includes a red lens effect, disorientation, fade, horror lettering and replay/menu controls.
- **Preferences** — music, effects, Low/High graphics, reduced motion and best rounds won per completed roulette run persist locally. The soundtrack and four cues are original. The profile contains no opponent learning data.

## Phase 5 · Adaptive opponent

- Choose Easy, Medium, Hard or Expert before starting any desktop mode. Easy plays uniformly. Medium uses frequencies. Hard learns conditional patterns. Expert adds a defensive mixed strategy. The default is Medium.
- Completed runs update one local profile. It keeps lifetime counts and 256 recent observations, with separate treatment of automatic choices. Discard drops the run. Reset preserves the roulette high score and preferences.
- Press **A** after a game for gesture totals, the most repeated ordered pair, hands played, actual forecast hits and attempts, first and last pair forecasts, and AI round wins before and during this run.
- [Reproducible benchmark](docs/BENCHMARKS.md) covers six scripted play styles, cold and warm profiles and separate first-to-five trials. Results describe scripted play only.

## Phase 6 · Sound, opening and reactions

- The lamp warms up as the camera rises. In roulette both players set their revolvers. The opponent lifts both relaxed hands before the first decision. Space or Enter skips the sequence. Escape returns to the menu. Reduced Motion uses a fixed camera and a simple fade.
- The lamp, pipes, chair, opponent, props, fingers, table and mechanical counter have spatial sources. Room sound and music fall away during reveals. Pause freezes the sound cues. Music and effects have separate volume and mute controls.
- The opponent can tilt their head, lean in and comment briefly on repeated manual choices after resolution. Subtitles default on. Press **C** in Settings to toggle them. The cues never reflect a hidden decision.
- The selection prompt shows the missing hand or both selected gestures. The physical timer has an additional text countdown during the last three seconds. The live interface remains separate from the end-of-match report.

## Browser performance and Normal mode

- Normal (1 or R) uses roulette. Classic (4), Quick (2) and Endless (3) remain available.
- After the optional opening the timer waits for a click, Space or Enter. The book beside Settings opens the field manual. K toggles permanent intro skip in Settings.
- Hands and sleeves stay hidden during selection. Lock sends the pair early. At expiry each missing gesture is randomized separately.
- The masked opponent wears a painted X. The opening uses staged rope and injection props, two voiced lines and an eyelid transition. The defeat screen uses a spaced serif title. Both grips follow their handles.
- Browser Auto resolution and fixed 3D scales preserve the HUD. Static room details share meshes and settled fingers stop updating.

## Roulette reversal

The player can click a pulsing ring or press F during their own 2.5-second turn. A live reversal unlocks The Way Out and a blank triggers retaliation. An ordinary blank on the player adds heartbeat audio and a short motion effect. Reduced Motion keeps the time indicator while disabling waves and jolts. The white mask has a single black X. The revised rig includes shoulder pivots, moving elbows and separate finger closing speeds.

## Illustrated guide and hospital scene

H shows four illustrated rules using the same hand symbols as the controls. Normal mode opens with footsteps and dragging over black. A blank plays a distinct mechanical click before the heartbeat. Both ordinary and redirected fatal player losses lead to a skippable stretcher scene. The opening and ending share the saved skip preference.

### Playing one hand
After reveal, tap the circular gesture with the up arrow or press A for left and D for right. In Normal mode each group of three consecutive draws triggers a three-second notice and updates both chamber counters. The live round always stays in the cylinder. Look down by dragging to see the chair and torso restraint. The redirected hit has its own seated recoil, while the ward scene shows a kidney with moving drops.

### Private multiplayer prototype
The Godot client supports named two-seat lobbies, room codes, a numbered roster, and host-only rules and start in a compact left-aligned lobby. Both transports support Normal, Classic, Quick and Shared. In Shared, X fires at the losing seat using one persistent cylinder. Normal retains player redirects and the split prize. Both clients see a timed introduction from their seat and share the same prize outcome. Browser rooms use WebRTC with an optional dedicated WebSocket host described in [the multiplayer guide](docs/MULTIPLAYER.md).

Browser lobbies now expire unfinished connections, check for stale guest tabs on rejoin and time out when the host does not answer. Rejoining is limited to the lobby.
