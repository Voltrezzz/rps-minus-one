# MINUS ONE — implementation plan and audit

*Two hands. One choice. It remembers.*

**Status — Phase 6 Linux playtest.** The Phase 0 audit below describes the two original revisions. See [progress and measurements](PROGRESS.md), [controls](docs/PROTOTYPE.md) and [build and test instructions](docs/GODOT.md). Owner visual review of the hands and opponent is pending.

## Phase 6 · Presentation

The opening is a one-shot timeline outside the native match. The lamp powers up, the camera settles, and both hands lift before decisions start. Skipping clears pending cues. The room and props use positional audio. Selection, resolution, pause and timeout feedback follow the same public snapshots as the gameplay controls. Short text reactions require repeated manual choices in the current run. A last-three-second text warning stays visible when looking away from the timer.

Review [presentation architecture](LEARNING.md#28-synchronize-presentation-with-public-events), [stereo verification](docs/GODOT.md#stereo-capture-check) and [assets](ASSETS.md). Headphone balance, hardware performance and final character production remain open.

## Phase 5 · Adaptive AI and memory

The C++ strategy interface now observes one public record per resolved round. The standalone host chooses an opponent before play and keeps a working copy of the previous profile. The HUD can read a report only after the match. See [policy design and exercises](LEARNING.md#24-observe-only-after-resolution), [measurements](docs/BENCHMARKS.md) and [file and API contracts](docs/GODOT.md#adaptive-opponent-and-storage).

The existing CLI, parity adapter and separate browser remain on their original baseline. No changes to roulette odds, hand deadlines, gesture comparisons or draw rules were needed for adaptation.

## Phase 4 scope amendment

The owner added Russian roulette, animated hands and props, circular controls, impact and defeat feedback, a persistent best run, music, drag look and audio/graphics settings to Phase 4. This supersedes the earlier restriction on changing the match end condition for this desktop mode only. The original three formats, CLIs and browser remain available.

1. Start with a skippable setup animation, then sample one private position per participant in the native session. The usual two choices, reveal windows, timeout rules and evaluation remain intact. The RPS point total counts rounds won. Only a live result ends roulette.
2. The new path is ROUND_RESOLUTION → AIM → BLANK → ROUND_TRANSITION or AIM → IMPACT → MATCH_COMPLETE. Draws skip AIM. A fresh run resets both cylinders. A pause freezes the current stage. The first-person scene reads the losing side and unspent counts. It never sees the live positions.
3. The four WebXR hand instances receive only the local draft and public poses. Wrist and sleeve positions connect them to the table and seated figure. Both revolver props are original stage geometry. The visual spin is independent of the outcome.
4. The best score is the maximum number of player round wins in any completed roulette run. This choice caps the record at six. The versioned settings file also stores volume, quality and motion preferences. Future adaptive profiles stay separate.
5. Review fist closure, wrist alignment, grip contact, reveal readability and motion comfort from the seated camera. The licensed models and procedural opponent still need visual sign-off. Verify on hardware before deciding final shadows and character budgets.

## Phases 2 and 3

1. The native desktop encounter adds clock and input stages around the existing controller. The player sees three modes, drafts, simultaneous reveals, delayed score updates, automatic rounds and a pause menu. Fake-time tests cover deadline races. A real-time scene test completes a match, including both timeout paths.
2. The Godot scene uses a seated perspective, a shadow-casting lamp, original surface maps, physical clock and scoreboard. Four withdrawal markers establish sightlines. The static masked fitting model and leather glove shapes have no strategy input. The visual check uses a software OpenGL driver. Hardware qualification remains open.
3. Four marked cards established pose locations before the rigged hands were integrated. Legacy screenshots remain useful framing references.

## Phase 1 results

The Godot host now creates a native `MinusOneSession` and exercises the unchanged engine through GDScript. Core-only CTest passed 3/3. Debug and Release passed 4/4 each in the headless editor. Each replay matched 138 public snapshots across three complete games. The separate browser compatibility script passed both Node tests and the same native state comparisons.

The launch procedure includes an editor discovery pass because a direct first import sometimes aborted at shutdown. The release library was loaded via a test-only descriptor adjustment. At this checkpoint there was no playable scene or tested export.

## Architecture decision

Keep the tested C++ rules, match, controller and random policy. Add one optional Godot 4 GDExtension that calls the controller in process. Give GDScript responsibility for scene choreography and input. Keep deadlines, information release and scoring under C++ control on desktop. Preserve the local browser game as its own target with its existing Node clock.

**Why this fits the evidence.** The two published branches already run the same core. The browser demonstrates exactly what a second presentation layer needs from it. The largest risks are losing the browser branch during integration, starting a timer while the hands are unreadable, and underestimating the work to produce believable hands and an opponent. No 3D production assets were found.

**Phase 1 approval covered only** a reversible build option, a thin native adapter and headless parity tests for the existing random first-to-five game. No new rules, art, adaptive policy, persistence, browser merge or multiplayer in Phase 1. See [phase gates](#delivery-and-acceptance-gates) and [decisions](#owner-decisions).

## Phase 0 — what was audited

The clean local branch `work` started at the same commit as remote `main`. I inspected the tracked trees, their history and the advertised remote branches, tags and pull request heads. The browser exists on a second branch. I fetched its objects and tested an archive in a temporary directory without switching branches, merging, or changing either remote ref.

| Revision | Contents and relationship |
|---|---|
| [main · 4e97653](https://github.com/Voltrezzz/rps-minus-one/tree/4e976531b2908fc9dec3d885a03577eb662b1463) | 23 tracked files. Merge of the engine foundation through `54f229a`. The root README still describes the legacy streak game. |
| [engine-foundation · d887211](https://github.com/Voltrezzz/rps-minus-one/tree/d887211b75e60b105b24268869b331159d79c218) | 35 tracked files. After the shared `54f229a`, `89f9c0a` added the browser bridge and `d887211` added the room. Compared with main, 12 files added and 5 changed. Existing native sources and tests are identical. |

These were the only advertised branches. No tags or later pull request head supplied another game. This audit cannot establish what exists in unpublished copies. Prior browser-first documents are historical design input. The current standalone brief sets the direction.

### Complete source map and reuse decisions

| Location | Findings | Disposition |
|---|---|---|
| `.gitignore`, `CMakeLists.txt`, `Play-Prototype.cmd` | Ignores root build, objects and executables. CMake 3.16 minimum, C++14 library, CLI and three CTest programs. Windows launcher invokes MinGW directly. No dependency manager or CI workflow. | Keep default build and launcher. Add isolated native target and CI later. |
| `main.cpp`, `README.md` | Legacy standalone program chooses a hand to **keep**, uses global random state, resets the streak on a loss. Outside CMake. | Preserve separately. Never use as the new scoring reference. Distinguish launch paths in future README work. |
| [game_rules.hpp](src/game_rules.hpp) | Typed gestures, hands, ordered pairs and outcomes. Pure survivor and RPS comparisons. Duplicates legal. | Reuse intact. |
| [match.hpp](src/match.hpp), [match.cpp](src/match.cpp) | Four phases, two fixed player slots, private commitments, public pair gate, one history record and score update upon second withdrawal. Timeout fallback requires a caller and generator. Fixed winning score of five. | Retain authority. Later parameterize match end and separate total rounds from retained history. |
| [opponent.hpp](src/opponent.hpp), [opponent.cpp](src/opponent.cpp) | Strategy interface and one production policy, `RandomOpponent`. Seeded uniform draws for each hand and withdrawal. No model updates. | Reuse as Easy and a control for simulations. Extend through policies. |
| [single_player.hpp](src/single_player.hpp), [single_player.cpp](src/single_player.cpp) | Noncopyable controller borrows a policy. Constructor and next round commit the AI pair. Human selection or its timeout triggers AI withdrawal using revealed pairs before the human can withdraw. | Reuse the ordering. Own policy and controller together. Never give the AI a session, input device or view reference. |
| [cli.cpp](src/cli.cpp) | Validates text and seed, displays public information, advances rounds in a blocking input loop. No countdown. | Keep for rapid debugging and parity. |
| [game_rules_test.cpp](tests/game_rules_test.cpp), [match_test.cpp](tests/match_test.cpp), [opponent_test.cpp](tests/opponent_test.cpp) | Independent outcome table, both withdrawal directions, state checks, observing test policy and seeded sanity checks. | Keep as a regression suite. Extend beyond sample paths. |
| `AGENTS.md`, `FEATURES.md`, `LEARNING.md`, `PROGRESS.md`, `docs/{DESIGN,PLAYTEST,REQUIREMENTS}.md` | Engineering conventions, feature and learning records, playtest and earlier product requirements. | Preserve history. Track the active scope here and asset provenance in [ASSETS.md](ASSETS.md). |

The following paths are relative to the [browser revision](https://github.com/Voltrezzz/rps-minus-one/tree/d887211b75e60b105b24268869b331159d79c218). Its five modified files are CMakeLists, README, FEATURES, LEARNING and PROGRESS.

| Browser-only files | Responsibility and reuse |
|---|---|
| `Play-Web.cmd`, `docs/WEB-PROTOTYPE.md`, [src/bridge.cpp](https://github.com/Voltrezzz/rps-minus-one/blob/d887211b75e60b105b24268869b331159d79c218/src/bridge.cpp) | Windows launch, local-only guide and persistent C++ executable. Text commands in, one JSON response per line out. Reuse the public fields and ownership pattern. Leave serialization in this target. |
| [web/engine.mjs](https://github.com/Voltrezzz/rps-minus-one/blob/d887211b75e60b105b24268869b331159d79c218/web/engine.mjs), [session.mjs](https://github.com/Voltrezzz/rps-minus-one/blob/d887211b75e60b105b24268869b331159d79c218/web/session.mjs), [server.mjs](https://github.com/Voltrezzz/rps-minus-one/blob/d887211b75e60b105b24268869b331159d79c218/web/server.mjs) | Node built-ins spawn one child, allow one pending command, serialize actions and timer events, validate revisions and expose a loopback HTTP service with one shared match. No npm packages. Reuse behavior as a timing reference. |
| `web/public/index.html`, `style.css`, [app.js](https://github.com/Voltrezzz/rps-minus-one/blob/d887211b75e60b105b24268869b331159d79c218/web/public/app.js) | DOM buttons, local draft picks, lock, withdraw, polling at roughly 250 ms intervals, score, manual Next round, replay and menu on completion. Retain browser controls. Build native input and minimal prompts separately. |
| [web/public/room.js](https://github.com/Voltrezzz/rps-minus-one/blob/d887211b75e60b105b24268869b331159d79c218/web/public/room.js) | Canvas **2D** projects points and draws a cached table, pendant, strips for a hooded figure, stroked fingers, dust, pointer parallax and a 360 ms withdrawal with reduced-motion handling. Useful staging reference only. |
| `web/session.test.mjs`, `web/server.test.mjs` | Native child plus socket-free HTTP handler and actual loopback requests respectively. Run separately from CTest. |

**Missing in both trees.** No Godot project, GDExtension, WebGL renderer, reusable skeletal rig, authored media, audio engine, circular selector, automatic browser round advance, quick/endless modes, difficulty settings, discard confirmation, detailed analysis or saved profile. Browser process lifetime and `Match::history()` provide volatile state only. No profile or save migration source was found.

### Existing dependency and privacy boundaries

```text
Browser drafts → HTTP → Node GameSession (clock, queue, revision)
                      → EngineClient → stdin/stdout → C++ bridge ─┐
Development CLI ──────────────────────────────────────────────────┘
                                      ↓
                                 SinglePlayer → Match → pure rules
                                      ↓
                                OpponentPolicy → RandomOpponent
```

The browser polls `/api/state`, starts via `/api/start` and submits revisioned `/api/action` requests. Node uses monotonic deadlines of 10,000 and 5,000 ms. Expiry precedes action validation. An unlocked draft never reaches C++, so selection timeout randomizes **both** hands. The bridge publishes null pairs until both commit and null result until both withdrawals. The AI gets completed history for selection and additionally both public pairs for withdrawal. No evidence of pending human inputs reaching the policy was found.

## Phase 0 verification

Linux x86-64, GCC 14.2, CMake/CTest 3.31.6, Debug, C++14 without compiler extensions, `-Wall -Wextra -Wpedantic`, Node 24.22.3. Two clean builds outside the working checkout. No dependency or project changes required.

| Check | Observed result |
|---|---|
| CTest on main and browser revision | **3/3 passed per revision**, no skips. Same three programs on both. 27 rules checks, 83 match checks, 9,025 opponent/controller checks per run. Many assertions repeat seeded draws. |
| Seed 64 sanity sample | 6,000 gestures yielded 1,959 rock, 2,008 paper, 2,033 scissors. 1,501 left withdrawals in 3,000. This measures sampling only. |
| CLI and bridge smoke | Both development CLIs rejected seed −1 and malformed gesture/withdrawal input. Seed 42, rock/rock then withdraw left each round, gave identical score sequences across both CLIs and the bridge. Human lost 1–5 in 11 rounds with five draws. Legacy CLI separately compiled, played a round and quit. |
| Browser Node suites | **1/1 handler and 1/1 real HTTP passed** with the real native process. Shortened deadlines of 1,200/500 ms, two competing withdrawals, stale and invalid input, timeout without polling, restart, 11-round seeded finish, return to menu. |
| Default deadlines | Extra loopback check with no player actions saw 10,000 ms selection, then 5,000 ms withdrawal with hidden result, then one resolved record. A new start during the resolved state reset the match. |
| Headless Chromium 156 | A second page initially inherited the first match and could not find the menu. Repeated with a separate server per viewport. 1366×768 and 390×844 with reduced motion on the latter passed selection lock, reveal, left withdrawal, Paper vs Paper draw at 0–0, manual next and reload into round two. No page errors on those runs. |

To repeat the **repository suites**, use a fresh source directory for each revision. For the browser, fetch and archive the audited commit as described below. The Node tests expect the executable under that archive's `build/`. Use a single-configuration generator on Linux.

```sh
# From the checkout, with CMake, CTest, g++ and Node on PATH
set -eu
audit=$(mktemp -d)
git fetch --no-tags --no-write-fetch-head origin refs/heads/engine-foundation
for rev in 4e976531b2908fc9dec3d885a03577eb662b1463 d887211b75e60b105b24268869b331159d79c218
do
  dir="$audit/$rev"
  mkdir "$dir"
  git archive "$rev" > "$audit/$rev.tar"
  tar -xf "$audit/$rev.tar" -C "$dir"
  cmake -S "$dir" -B "$dir/build" -DBUILD_TESTING=ON -DCMAKE_BUILD_TYPE=Debug \
    -DCMAKE_CXX_STANDARD=14 -DCMAKE_CXX_EXTENSIONS=OFF -DCMAKE_CXX_FLAGS="-Wall -Wextra -Wpedantic"
  cmake --build "$dir/build" --parallel 4
  ctest --test-dir "$dir/build" -V --no-tests=error
  if test -d "$dir/web"; then
    (cd "$dir" && node --test web/session.test.mjs && node --test web/server.test.mjs)
  fi
done
```

The CLI, real-duration and viewport checks above were additional one-off probes. No physical phone, Windows launch, native Godot game, adaptive benchmarks, rendering performance, export or production art was verified.

## Godot integration assessment

**Selected combination** — the installed single-precision Godot 4.7.2 stable (`ed1daf0bf`), [godot-cpp 10.0.1-stable](https://github.com/godotengine/godot-cpp/tree/7d69bf214ce5f4bd2a75ce9047f606bdd536e679) targeting API 4.7. The native CMake target now pins this revision. The bindings now have independent version numbers.

| Read-only feasibility check | Result and implication |
|---|---|
| `godot --headless --dump-extension-api` in a scratch directory | Succeeded. Confirmed single precision, `RefCounted`, `Node`, `Time`, `FileAccess` and `DirAccess`. |
| `godot --headless --validate-extension-api <file>` against upstream [4.7 API](https://github.com/godotengine/godot-cpp/blob/10.0.1-stable/gdextension/extension_api-4-7.json) | Exit 0. The same check against the [4.5 snapshot](https://github.com/godotengine/godot-cpp/blob/godot-4.5-stable/gdextension/extension_api.json) exited 1 with API differences including Object and FileAccess. That broad comparison does not establish binary failure for a particular adapter. |
| [Binding CMake options](https://github.com/godotengine/godot-cpp/blob/10.0.1-stable/cmake/godotcpp.cmake) | C++17, `godot::cpp` alias, explicit API/precision, debug and release templates. At audit time there were no bindings or export templates. Extension loading was verified in Phase 1. |

### Phase 1 boundary

1. **Build isolation.** Leave default engine, CLI and tests usable with C++14 and no Godot download. Opt in with `MINUSONE_BUILD_GODOT` and a local pinned godot-cpp source path. Use Python for binding generation, CMake for compilation, `GODOTCPP_API_VERSION=4.7`, single precision and matched template variants. Set position-independent code on the core when linked into the shared library. Use C++17 only where required. Keep compatible runtime, STL ABI and compiler flags across linked objects.
2. **Additive layout.** Put registration and conversions under `native/godot/`, project and descriptor under `game/`, generated binaries under ignored `game/bin/`. Register a `RefCounted` session at scene initialization through an exported C entry point. Match the descriptor's entry symbol, minimum API, platform, architecture and debug/release paths. No engine fork, Node process, HTTP, filesystem or internet dependency for the encounter.
3. **Ownership.** One native object per encounter owns the policy, separate fallback generator and controller. Construct policy first, destroy controller first, invalidate callbacks on restart. No raw pointers, vector references, mutable core objects or C++ exceptions may cross into scripts. Reject invalid Variant types, negative or out-of-range values and stale commands before casting. The current typed core trusts enum values. Use explicit errors with unchanged state on rejection.
4. **Small interface.** For headless parity exercise start, submit pair, withdraw, timeout, advance and reset via a test driver. Project a copied public snapshot containing generation, revision, phase, round, score, completed count, nullable pairs and nullable result. Keep seeds and forced timeout/advance out of the eventual player API. Add display timing and mode metadata with the Phase 2 coordinator. Convert on change, avoid copying full history each frame.
5. **Proof before presentation.** Import in a clean, headless Godot project, instantiate from GDScript, drive identical command sequences against native and direct C++, and compare every public field. Check rejection, hidden fields, timeout, restart, destruction and a full seeded game. Include a missing-library negative check. Fail on registration/load errors or zero tests. Verify an extension-disabled clean build still passes.

**Alternatives.** A subprocess using the existing text bridge is useful as a diagnostic oracle if binding work stalls. Shipping it adds process lifecycle, serialization and packaging problems. A pure GDScript rules port would duplicate tested behavior. A custom engine module would require rebuilding Godot. Keep the existing browser path independent of desktop exports. Revisit a web export only as a separate project if platform requirements change.

## Preserving the browser and controlling migration risk

Keep the browser ref unchanged. Test the pinned archive as a baseline. A green result on that archive alone says nothing about compatibility with **future** core changes. In Phase 1 also build the archived bridge against the candidate core in temporary CI staging and run both Node suites there. Compare seeded public transcripts. Before changing shared interfaces in Phase 2, review an additive integration of the browser-specific files and CMake target into a development branch. Preserve browser docs and reconcile overlapping root docs explicitly. If integration is deferred, keep the staged compatibility job. Never overwrite the checkout with a branch archive.

| Risk or debt | Mitigation and failure test |
|---|---|
| Web UI hardcodes 5 in copy and winner checks. Bridge and CLI use history length for counts. | Keep first-to-five defaults, wire field names and manual web Next. Introduce cumulative totals before retention limits. Supply explicit mode, target and winner if web modes expand. Test a game longer than the retained window. |
| Node has one shared process. Start can reset a running session without checking revision. The page ignores lower revisions after a server restart. | Keep loopback-only, single-session scope. Test restart and stale callbacks. Native sessions get a generation as well as a revision. A browser fix would be separate work. |
| Core enters Withdrawing immediately. A second timeout call can act on the **next** phase. | Tag input and timers with generation and revision. Expire once, then reject the old input. Fake-clock test at deadline −1 ms, equality and +1 ms, including simultaneous clicks. |
| `SinglePlayer` borrows its policy and commits choices synchronously. Animations might reveal them early. | Use an owning session, copy only permitted fields, and test identical public snapshots and neutral animation inputs across different hidden choices. Never tie hesitation to a pending choice. |
| Unbounded history, full-history scans and platform-specific distributions | Add bounded recent records and streaming aggregates for endless. Keep total counters separately. Pin RNG protocol for cross-platform replays or store the sampled actions. Same seed alone only proves reproducibility on a compatible implementation. |
| Native binary mismatch or missing release library | Test clean imports and exports per OS, architecture and precision. Keep default build free of Godot. Roll back by disabling the optional target or reverting the isolated change. |
| No production art provenance or measured hardware budget | Review rights and test a rig at camera distance before committing to full animation. Establish a measured baseline with placeholders and budget shadows, skinning, transparencies and fill rate separately. |

## Standalone design after the integration gate

### Control flow and timing

Keep the four `Match` phases. Add a small desktop C++ coordinator around `SinglePlayer` with an injected monotonic clock and one serialized command path. Godot's scene director displays this state through a snapshot and ordered, revisioned events. It owns menu navigation, animation, input mapping and sound. It cannot calculate a winner or award points.

| Experience state | Authority, permitted action and exit |
|---|---|
| MAIN_MENU → INTRO → MATCH_INITIALIZATION | Choose settings, play or skip the introduction, then create one session. Ignore duplicate start or skip. No running selection clock yet. |
| HAND_SELECTION | Core Selecting. Player privately drafts two gestures and locks once. AI already committed. Allow repeats. Give the player 10 full seconds. On expiry the existing fallback submits a random valid pair. |
| HAND_REVEAL | Both pairs public. Core already Withdrawing with AI withdrawal hidden. Block human withdrawal during a short fixed reveal. Present both pairs together. |
| WITHDRAWAL | Open input when the reveal is readable. Start a fresh 5 seconds. Withdraw left or right once, or randomly withdraw on expiry. |
| FINAL_REVEAL → ROUND_RESOLUTION | Core has already resolved exactly once. Show the two withdrawals, then present surviving gestures, result and the recorded score. Hold scoreboard and outcome sounds until resolution. |
| ROUND_TRANSITION | Only from RoundResolved. Automatically call next round once after the result hold, clear drafts and reopen selection. No confirmation. |
| MATCH_COMPLETE | From a terminal score, live roulette result or explicitly finishing a paused endless session. Show result, optional analysis, replay or menu. No next-round callback. |
| PAUSED | Preserve prior state and remaining duration, block actions, suspend presentation and invalidate old timer callbacks. Resume once with a rebased deadline. |
| EXIT | Confirm discard on an active encounter, cancel queued work and release the session. Return to menu or quit. Canceling returns to the paused state. |

Process expiry before accepting an action at or past its deadline. Read the same clock for display and enforcement. Keep logical transitions independent of animation frame count. Give reveal and result events bounded durations. If a frame stalls, snap to a readable pose before enabling the next timed input and grant its full window. Reduced motion skips movement without reducing decision time. Use a generation for resets and revision for transitions, including pause. Ignore stale signals even if the new round has the same phase name.

Use a typed match format with targets 5 by default, 3 for quick, and no winning threshold for endless. Keep the existing scoring rule for all modes. In endless, stop by explicit exit and summarize completed rounds without inventing a winner. The prototype pauses on focus loss and requires explicit resume or confirmed discard. Multiplayer remains out of scope.

### Adaptive policies, evidence and memory

Keep `OpponentPolicy` as the decision boundary. Use a separate observer that consumes each **completed** round once, before the next pair is chosen. Record whether a decision came from a timeout in session metadata. Exclude automatic choices from human-choice training and accuracy denominators. No raw mouse movement, drafts, pending withdrawal, private seeds or live input timing enter the model. Use independent seeded streams for policy, fallback and cosmetic variation.

| Level | Implemented method and test |
|---|---|
| Easy | Existing uniform random policy. Retain seed and distribution tests. |
| Medium | Count gestures, ordered pairs and withdrawal sides. Estimate a category probability as `(count + α) / (total + Kα)` for K choices and positive α. Uniform priors avoid certainty from one example. Favor counters to likely survivors with some exploration. Test empty history and repeated gestures. |
| Hard | Condition on recent sequences, previous outcome, repeated pairs and response to the AI's revealed pair. Blend context estimates with simpler frequencies using `n / (n + k)` as the weight of n observations for positive k. Compare recency-weighted and lifetime estimates. Test sparse contexts and players who switch behavior. |
| Expert | Build a 2×2 payoff matrix for the four withdrawal combinations using the existing survivor and outcome functions, with AI win/draw/loss valued +1/0/−1. Maximize the worst expected payoff over the two opposing columns by checking mixture endpoints and their crossing when valid. Blend this defensive strategy with a bounded best response to learned tendencies. Evaluate the nine ordered starting pairs over a smoothed opponent pair distribution. Test duplicate hands, equal columns, ties, predictable players and abrupt changes. |

The matrix describes a single revealed round. It does not prove optimal play for the entire match. Use controlled seeded exploration and choose hyperparameters on separate simulations from the final evaluation.

**Local profile v1.** The Godot storage adapter saves aggregate counts and the most recent 256 public observations. Gesture totals are derived from ordered pairs. Applicable decisions that time out are marked missing. The model learns within a run. Completed matches and explicitly finished endless runs with observations contribute to the cross-mode profile. Abandoning a run drops its changes. Profile validation covers the format and model version, bounds, checksum and agreement between the counters and the sample window. Recovery checks the previous backup and the temporary file. Unsupported versions disable saving until resolved or explicitly erased.

**Evaluation.** The seeded benchmark compares six scripts, cold and warm starts, ordered-pair and withdrawal accuracy, round outcomes, win-rate variation and first-to-five results. The optional end screen shows the most repeated pair, gesture and withdrawal counts, forecast changes and AI wins before and during this run. Human difficulty tuning is still open. Expert sometimes gives up opportunities to protect against a worse reply.

### Art, sound and accessibility direction

Start with one room and a fixed seated sightline. The test composition is four readable hands over worn boards, a mechanical score display just beyond them and an opponent whose eyes sit near the lamp's falloff. Use repaired fittings, uneven concrete, worn contact patches and small dust motes to suggest repeated use. One practical overhead light, material roughness and normal variation, contact cues and soft shadows should separate fingers from the table. No painted light cone. Test low settings first. Reserve ambient occlusion, sparse volumetrics and cinematic depth of field for supported renderers, keep focus sharp during decisions, and grade exposure and grain conservatively.

Use connected skinned forearms with articulated thumbs and natural finger lengths, hand-authored gesture poses and controlled blends. Verify left and right **from each character's perspective**. Test wrist continuity, collisions, table contact and all four hand placements. The original seated character needs a face partly obscured by light, a supported posture, eye/head tracking, breath and occasional shifts. Neutral idle motions never depend on the pending strategy. Use reactions only after public events.

Spatialize lamp hum, distant room tone, breath, chair and fabric movement. Time finger motion, table contact and mechanical score sounds to public events. Let the room fall quiet before some reveals. Use only original or cleared tension music, with separate volume controls. The skippable opening moves from partial darkness to the table and raised hands. Keep the timer on the table, provide readable prompts and accessible fallback text, and keep analysis out of live play.

## Delivery and acceptance gates

Phases 1–3 have Linux prototype evidence. The remaining rows describe future work. Verify and record results before moving to the next row. Keep changes reviewable and preserve an independently runnable core throughout.

| Phase | Deliverable | Evidence required to advance |
|---|---|---|
| 1 — Integration | Optional native target, registration, session adapter and headless runner | Approved and verified on Linux. Clean core-only build, extension load and teardown, seeded public-state parity, invalid input, hidden choices, timeout and browser compatibility tests pass. |
| 2 — Playable prototype | Offline placeholder table and hands, keyboard/mouse, coordinator, 10/5 timers, automatic rounds, pause/exit, three modes | Exercise all 9 × 9 × 2 × 2 = 324 ordered pair/withdrawal cases against an independent oracle, both commitment orders, duplicate and stale events, exact deadlines, draws, both winners, repeated restarts and a long bounded-memory endless run. Complete a playable offline match. |
| 3 — Room and camera | Enclosure, worn surfaces, physical lamp, timer, score mechanism, restrained seated look and breathing | Review captures at multiple aspect ratios and quality levels. Hands, score and timer remain legible. Measure baseline CPU/GPU frame times and memory. |
| 4 — Characters | Licensed skinned hands, animated forearms, masked opponent, roulette and settings as amended above | Verify gesture recognition, withdrawal side, table contact, clipping, joint deformation and absence of tells in motion. Require provenance and owner visual review. Placeholders cannot clear this gate. |
| 5 — Adaptation | Four policies, local memory, reset, simulation runner and analysis data | Deterministic replays, observer-isolation tests, save/recovery suite and a reproducible benchmark report. Demonstrate learning on held-out predictable opponents and report failures honestly. |
| 6 — Presentation | Skippable intro, spatial sound, silence, contextual lines, minimal interface and optional analysis | Test skip/replay, reduced motion, subtitles, muted play, audio synchronization and displayed metrics against recorded events. Full input windows preserved. |
| 7 — Performance and access | Low/Medium/High, resolution scale, shadow and post controls, optional fog, FPS limits, volume, reduced flashes, camera motion/shake controls and remapping | Profile actual integrated graphics and a higher tier. Record OS, GPU, resolution, renderer, frame-time percentiles, load times and memory over repeated matches. Proposed Low target is 720p at 30 FPS, subject to hardware agreement. Verify settings persist and controls remain readable. |
| 8 — Release | Platform-specific exports and native binaries, license notices, installation and support guide | On each agreed clean target run offline without a dev toolchain. Verify debug/release packaging, fresh profile, update, reset, full games, regression matrix and browser baseline. Document known limitations and rollback package. |

## Owner decisions

- **Phase 1** — approved. The first load test used Linux x86-64. Windows x86-64 remains a valuable second check. Neither is a release commitment.
- **Phases 2–3** — requested together. Kept the browser on its own branch with the archived compatibility test. The prototype distinguishes finishing an endless run from discarding it. Review these defaults in play.
- **Before production work** — choose target hardware, supported release platforms and budget for rigged art and sound. Review a real hand pose in the seated camera first.
- **Phase 5** — review the shared profile and completed-run retention defaults. A useful owner contribution is to adjust the smoothing weight and compare a short repetitive sequence with one that changes midway.

**Current boundary** — Phase 6 is ready for playtesting. Phase 7 focuses on profiling, graphics controls, accessibility and modest hardware. Keep CPU rendering measurements separate from physical GPU results.

## Phase 7 browser iteration

Normal uses the existing native roulette mode. Preserve the classic rules under a separate menu entry. Route draft updates through the timed session, then verify expiry, privacy and a complete run. Keep the opening, manual and click gate outside native time. Verify each grip at intermediate and raised poses. Profile static batching and resolution separately from the lossless web transfer change.

Remaining release checks include measurements on integrated graphics, cold and cached Pages timing across browsers, voice and animation review, and the wider accessibility pass. Do not infer a release frame rate from CPU rendering.

## Normal mode extension

The requested reversal uses the existing aim window. Keep the two new timed stages in C++, show the remaining window in the HUD and use the existing story and audio layers for consequences. Verify identical chamber order for both choices. Continue reviewing shoulder and finger continuity at slow frame rates and from off-center views.

## Accessibility and loss sequence

Replace the manual text block with four illustrated actions. Build the ward during the black intro where possible. Reuse the existing actor and rig in a separate set, gate the ending on native roulette loss and share skip preferences. Maintain a visible distinction between browser startup and the in-game prelude. Verify wrist continuity, audio order, result preservation and skipped cutscenes.

### Roulette revision
Apply draw penalties once on entry to resolution in Normal mode. Share the published removal flags with the HUD and audio. Leave the original match and AI withdrawal contracts intact. Stage the redirected hit separately from the ordinary ending. Check seat framing, mask impact and ward props in the renderer and exercise the exported web controls over HTTP.

### Private online rooms
Use a separately hosted headless Godot process for room state and game timing. Bind each connection to a seat and reuse the C++ Match and TimedSession for both players. Keep the two POVs in the existing Godot scene and synchronize the intro before starting the first decision clock. Verify host permissions, hidden decisions, both redirect outcomes, and the browser WebSocket connection before enabling the public release.

### Browser-hosted multiplayer
Use PeerJS signaling and one reliable WebRTC data channel for private games on Pages. Reuse the same Godot room service and C++ match engine as the dedicated server. Verify the exported client with two browser contexts, including mode selection, hidden choices and scoring. Keep the dedicated transport available through the server URL setting.

### Optional shared chamber
Keep the mode selection in private lobbies and resolve all shots in TimedSession. Verify alternating losers, triple draws, both possible victims, rejection of redirects, one counter, and mirrored muzzle alignment. Retain independent cylinders and redirects in Normal.
