# Progress

## Illustrated manual and ward

GitHub confirmed Pages deployment 3298f69. The browser test loaded the compressed build and reached the untimed ready screen. A prior Chromium pass checked the four illustrated steps. A real-time Godot loss after retaliation reached the ward and returned to results. Debug and Release each passed all six suites, including 823 presentation checks. The stereo routing and silence check passed. The camera and grip were checked in rendered samples, with peak adjacent wrist changes of 2.6 degrees during the opening and 3.3 during the opponent lift in a 60 Hz probe. These are continuity checks rather than motion capture. The synthetic dialogue and Foley still need listening on player hardware.

Slow software rendering exposed a longer blackout than intended. Cinematics now use focused monotonic elapsed time and a single 3.8-second footsteps and dragging cue. The browser must still load Godot before the scene can play.

## Roulette reversal

Debug and Release each passed 6/6 CTest suites, including 13,517 timed checks and 87 presentation checks. Seeded comparisons covered both redirected outcomes and deadline equality. Real-time Godot encounters reached both the secret victory and the concealed-weapon loss. The stereo capture passed the routing and silence checks. Chromium loaded the exported WebAssembly through the compressed path and displayed the revised mask, reveal and round result. Branch-specific ending tests ran in Godot. Grip and finger motion remain procedural and need human playtesting.

## Phase 7 browser iteration

- Normal now runs roulette with a six-second restraint sequence and 8.2 seconds of setup and dialogue. Space skips to the untimed table. Settings can persist that skip. Use the field manual before the first click.
- Private native drafts survive selection timeout. Full quick play passed 75 checks, including an unconfirmed pair. A real-time roulette run reached impact after four blanks. The legacy browser bridge still matched 138 native snapshots. Stereo capture passed the directional and silence checks.
- Mesa llvmpipe under Xvfb sampled Low at 1024×768 over 20 selection frames at 12.01 FPS, median 81 ms, p95 119 ms and 146 draw calls. High at 1280×720 over 10 frames measured 4.97 FPS, median 152 ms, p95 456 ms and 201 calls. The earlier samples below used 10 frames each. Low now scales 3D to 65% and disables shadows. These short CPU runs are indicative and do not establish browser FPS or guarantee improvements on any particular computer.
- Chromium on localhost loaded the compressed engine, opened Normal, skipped the story, began play and revealed the chosen pair. The main side module shrank from 44,078,870 bytes to 10,550,947 in transfer before any HTTP server compression. Full website startup includes other downloads and compilation. Retain the fallback module on disk.
- Debug and Release each passed 6/6 tests, including 60 presentation checks. The grip regression verifies both actors at two lift positions with scaled rigs. GitHub confirmed deployment of `7c60706`. The workspace proxy denied direct access to the Pages URL. Chromium tested the same files locally.
- The Web export is published independently of the source branch. Measure on integrated hardware before closing Phase 7. The opponent voice is synthetic and the cutscene and grips use procedural animation.

## Phase 6 presentation

[Play guide](docs/PROTOTYPE.md) · [Audio tests](docs/GODOT.md#stereo-capture-check) · [Engineering notes](LEARNING.md#28-synchronize-presentation-with-public-events)

- The opening lasts 4.65 seconds in roulette and 3.16 seconds in classic modes. The native match starts only when the sequence ends or is skipped. Reduced Motion holds the view fixed. Losing focus freezes the introduction. Space and Enter skip. Esc cancels. Replaying roulette repeats setup.
- Ten new original mono sounds supplement the existing score and prop effects. Nine spatial players handle movement, machinery and room tone. The score and effects sliders work independently. Room tone and music fade down through the reveal and consequence. Pause freezes playback and cue progression.
- The opponent leans and reacts to recorded streaks during resolution. Text-only comments default on. Press C in Settings to hide them. The current run supplies the evidence and automatic decisions break the relevant streak. The player sees their draft and a last-three-second warning while looking around.
- Debug and Release CTest passed 6/6 each. Each binding matched 138 snapshots with 264 adapter checks, 60 scene checks, 42 memory checks and 48 presentation checks. The full quick-match pass ran 68 checks including timeouts. The real-time roulette run reached impact after four blanks and verified fresh cylinders on replay. The graphical reaction and report exercise passed 45 checks. Phase 6 leaves the C++ policies, rules and browser bridge unchanged.
- A four-second Godot stereo mix capture measured left/right RMS of 0.0293/0.0236 for the left tap and 0.0214/0.0266 for the right. Muted and paused windows were digital silence. All 15 audio assets decoded. Headphone balance and physical speakers are unverified.
- Short ten-frame software samples under Xvfb and Mesa llvmpipe measured High 1280×720 at 4.12 FPS, median 236 ms and p95 384 ms, and Low 1024×768 at 7.81 FPS, median 109 ms and p95 274 ms. These CPU results cannot predict hardware GPU performance. Captures covered both layouts, the setup and hand lift, selection, withdrawal and roulette consequence.
- Exported Linux x86-64, extracted and compared the package with the export, launched the extracted binary and exercised settings, skip, both gestures, withdrawal and discard. The packaged settings retained Reduced Motion on and subtitles off. The opening preview uses Godot Movie Maker at 24 FPS and ends before the native decision clock starts. The offline render rate is independent of live gameplay performance.
- Next is Phase 7 profiling and accessibility. The hand grips, masked character and mix still need human review.

## Historical checkpoint — Phase 5 adaptive opponent

[Play guide](docs/PROTOTYPE.md) · [Build and tests](docs/GODOT.md) · [Benchmark results](docs/BENCHMARKS.md) · [Engineering notes](LEARNING.md#24-observe-only-after-resolution)

- Desktop play defaults to Medium. Switch among four levels in main menu Settings. Every mode shares one history. Easy plays randomly while contributing observations. Completing a match or finishing endless with played rounds saves learning. Discard drops it. Confirmed reset preserves the high score and preferences. The report is optional and accessible after completion.
- C++ observes one resolved record per round, excludes automatic choices from the corresponding prediction and habit counts and keeps private drafts and pending withdrawals out of the policy. Adaptive tests cover seed replay, hidden decisions, prediction scoring, 2×2 payoff optimization, smoothing, session boundaries, serialization and invalid files.
- Core CTest passed 5/5 including 17,937 adaptive checks. Godot Debug and Release passed 6/6 each with 264 adapter checks, 138 matching snapshots, 43 playable scene checks, 40 memory checks and the missing-library control. Both browser bridge Node suites passed and 138 snapshots matched. The full quick match passed 49 checks, including timeouts. The real-time roulette test reached impact, completed and verified replay.
- Across 73,728 scripted rounds and 6,144 independent first-to-five trials, Hard predicted the ordered cyclic pair on 95.6% of cold trials and 99.0% with previous observations. Its cold uniform rate was 11.9%. Expert's conservative choices won fewer rounds than Hard against some scripts. Two runs produced identical CSV files. Human playtesting is still needed.
- The 1280×720 Settings and report captures passed the interactive memory test with 42 checks including both image saves. A Low 1024×768 render probe reached the end screen. A short ten-frame sample on Mesa llvmpipe returned 6.42 FPS, median 154.6 ms and p95 229.5 ms. This CPU renderer cannot establish integrated GPU performance. Audio used the dummy driver.
- Verified the Linux x86-64 archive by extracting, comparing and launching the game on a private X11 display. A one-round endless session saved Expert and a profile. The updated package loaded both, showed the previous round in Settings and completed three further rounds. The report separated AI wins in those three rounds from the prior result. Disk totals showed two sessions and four rounds. The archive includes the player guide, notices and benchmark data.
- Phase 6 remains open for cinematic pacing, spatial audio and interface polish. Character art and hand grips still need visual review.

## Historical checkpoint — Phase 4 roulette playtest

[Play guide](docs/PROTOTYPE.md) · [Build and tests](docs/GODOT.md) · [Updated phase scope](IMPLEMENTATION_PLAN.md)

- Roulette is the first desktop menu option. The loser takes the consequence, a blank continues play, and impact decides the winner. The score prop is hidden. Two six-slot icons, remaining counts and bars display the public state. The other three modes still use their original rules.
- Four licensed WebXR hand rigs replace the cards. The scene animates both props, arm movement, head tracking, breathing and the terminal reaction. Click-drag adjusts the view. The impact sequence uses double vision, red droplets, camera roll, a fade and an original title treatment. Reduced Motion suppresses roll and seated camera sway.
- Music, effects, graphics, reduced motion and best rounds won per finished roulette run persist in a local v1 file. The random opponent has no adaptive profile.
- Core CTest passed 4/4, including 12,124 timing checks. The roulette tests exercised every slot on both sides across 128 seeds, draw skips, pause/resume and stale commands. Godot Debug and Release passed 5/5 each with 43 scene checks, 264 adapter checks and 138 matched snapshots per binding. The separate browser bridge passed both Node suites and matched 138 snapshots.
- A timed integration run finished after 13 rounds, three draws and ten pulls. The opponent fired the live sixth chamber, the player retained two chambers, and the best run reloaded as six. Replay began at six each. The scene suite checks five non-silent decoded sounds and forward looping of the 40-second original music. Physical speaker playback is unverified.
- Exported Linux x86-64 with the release library, GLBs, five sound streams, guide and seven notices. Extracted the archive, compared its files with the export folder and launched the executable under X11. Confirmed settings changes, a six-round saved record, both circular selections, reveal, withdrawal, and the animated consequence. No external editor or server was launched by the game.
- Render checks under Xvfb and llvmpipe covered both presets. In short software samples High at 1280×720 returned 3.46 FPS over 18 frames, median 284 ms and p95 573 ms. Low at 1024×768 returned 6.82 FPS over 25 frames, median 151 ms and p95 215 ms. Batching rigid prop parts reduced mean High draw calls from 577 to 393. No hardware GPU or Windows performance claim. The fit of fingers to the grips and the stylized masked opponent need visual review.

## Historical checkpoint — Phase 3 Linux room prototype

Play offline using [these controls](docs/PROTOTYPE.md). See [the build guide](docs/GODOT.md) for CMake, Godot, export and probe commands. The opponent still plays uniformly at random. The static fitting model and four gesture placards reserve space for Phase 4. No articulated hand animation, adaptive memory, sound or production release is included.

### Phase 2 verified before room work

- Added three match modes, a monotonic native coordinator, timed fallback, automatic rounds, pause and confirmed discard. A focus change pauses the match until manual resume. Finishing endless reports completed rounds without declaring a winner. Only the last 128 endless records are retained alongside cumulative counts.
- Core CTest passed 4/4. The four programs reported 27 rule, 112,055 match, 9,025 opponent/controller and 746 timing checks. This includes all 324 gesture and withdrawal combinations with four submission orders, a 12,000-round endless run, exact deadlines and stale commands.
- Both Godot builds passed 5/5 including the first 25 scene checks. The longer real-time scene run passed 31 checks with both timeouts, a 3–1 quick match in eight rounds with four draws, and replay. The first placeholder Linux export launched and accepted lock input.

### Phase 3 verification

- Added an enclosed chamber, original wood and concrete maps, shadow-casting pendant, dust, fog, colour grading, instrument props, a breathing camera and limited mouse look. High uses a 2048 shadow atlas, dust and grain. Low uses a 1024 atlas without dust or grain. Both use the window's native rendering resolution.
- Rebuilt the default C++ core and both GDExtensions. Core CTest passed 4/4. Debug and Release passed 5/5 each. Each binding matched 138 snapshots across three games, passed 264 adapter checks and 29 interactive checks, and detected a deliberately missing library. The longer real-time scene run passed 35 checks, including a seven-round 3–1 win with three draws and replay.
- Inspected gameplay captures at 1280×720 and 1024×768. The camera expands vertically on narrow windows so the four cards, instrument labels and HUD fit. The probe checks card, timer and score centres and captures each decision and resolution.
- Exported the official Linux x86-64 runtime, game pack and native release library, plus the guide and five notices. Extracted the archive and ran it headless and on X11. Keyboard input started Quick, locked rock/paper, withdrew the left hand, and produced paper versus scissors with a 0–1 score. Paused, confirmed discard and quit. This was the build host. Clean-machine and Windows checks are outstanding.
- Built the archived browser bridge against this core again. The two Node suites passed and the bridge matched 138 direct C++ snapshots. The browser branch remains separate.

### Rendering baseline

Godot 4.7.2 Compatibility under Xvfb, Mesa 25.0.7 llvmpipe LLVM 19.1.7, four CPU quota cores, no hardware GPU. One short selection sample per row. The probe stops at 40 frames or early to protect the input window. Times are milliseconds. CPU and driver columns are Godot's last viewport CPU and GPU timer readings. The software driver executes both on the CPU. Memory columns are engine static and estimated video allocations in MiB, not process RSS.

| Preset | Size | Frames | FPS | Median | p95 | CPU | Driver | Static | Video | Mean draws |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| High | 1280×720 | 40 | 9.08 | 100.1 | 212.3 | 79.2 | 87.1 | 48.5 | 56.1 | 181 |
| Low | 1280×720 | 34 | 6.94 | 122.6 | 254.7 | 97.3 | 99.0 | 48.5 | 56.1 | 180 |
| Low | 1024×768 | 40 | 10.51 | 91.3 | 143.8 | 115.6 | 133.2 | 48.5 | 51.2 | 175 |

An earlier 720p High pass with 2× MSAA and anisotropic filtering delivered 3.00 FPS over 12 samples. Removing both improved this run. Low at 75% scale produced 4.76 FPS over 23 samples and softened small labels. Retained native resolution. Variation is large and Low did not consistently beat High. These short software measurements do not establish hardware performance. Test both presets on integrated graphics in Phase 7 before making frame-rate claims.

## Historical checkpoint — Phase 1 integrated on Linux x86-64

The owner approved the next phase after the audit. Added an optional C++17 Godot binding around the existing C++14 engine. The engine, CLIs and browser branch remain unchanged. See [build, test and API notes](docs/GODOT.md).

- Godot 4.7.2 and godot-cpp 10.0.1, API 4.7, single precision. Debug used local verified sources. Release used CMake's checksum-pinned download.
- Core-only Debug passed 3/3 CTest programs without fetching Godot. A CLI round with seed 42 ended in a draw at 0–0.
- Both extension configurations passed 4/4 CTest programs. Each ran 264 GDScript checks, matched 138 direct C++ snapshots and detected a deliberately missing library in a temporary project.
- Seed 42 finished 1–5 in 11 rounds. Mixed timeout traces with seeds 0 and 4294967295 finished 5–3 in 19 and 16 rounds respectively. These are regression cases, not AI benchmarks.
- Browser compatibility passed both Node suites and the same 138 public states with the archived bridge linked against the current core.
- An immediate first Godot import could abort on editor shutdown. The verified headless workflow allows editor discovery before import. Release library verification used an editor with a temporary descriptor. Windows, exported games, real deadlines and playable scenes remain unverified or pending.

## Historical checkpoint — Phase 0 audit

- Audited `main` at `4e97653` and the separate browser prototype on `engine-foundation` at `d887211`. No branch merge or implementation changes.
- Fresh Linux builds on GCC 14.2 and CMake 3.31.6 passed all three CTest programs on each revision. Both Node tests passed, including real loopback HTTP. Both development CLI builds and the native bridge agreed on all 11 seeded round scores.
- Checked the browser's default 10/5-second timeouts and played a round at two headless Chromium viewport sizes. Sessions are shared per local server.
- Godot 4.7.2 validated the 4.7 API snapshot from godot-cpp 10.0.1. The older 4.5 comparison reported differences. Native extension loading remains untested.
- See [the implementation plan](IMPLEMENTATION_PLAN.md) for evidence, risks and gates, and [the asset inventory](ASSETS.md) for production gaps.

## Historical checkpoint — Single-player baseline on main

### Completed
- Original CLI preserved apart from the new engine.
- Confirmed game requirements, first-to-five scoring, draw behavior, 10-second selection / 5-second withdrawal countdown design, randomized timeouts, and local AI memory goal.
- Cinematic original dark-room visual direction, realistic table, seated silhouette and visible hands confirmed.
- Typed gesture rules, match state machine, protected pending decisions, round history and caller-invoked timeout fallback.
- Interchangeable OpponentPolicy interface and seedable RandomOpponent.
- SinglePlayer controller commits the AI pair before the human chooses, then commits AI withdrawal after both pairs become legitimately visible and before the human withdrawal.
- Interactive CLI harness with input validation, quit support, reproducible seed option and full match loop.
- Windows playtest launcher and product/playtest documentation.

### Actual verification
- Local compiler: MinGW GCC 6.3.0, C++14, -Wall, -Wextra and -Wpedantic.
- 27 game-rule checks passed.
- 83 match-state checks passed.
- 9,025 opponent/controller assertions passed, including repeated seeded random checks and visibility/ordering tests.
- Random baseline sample, seed 64: 6,000 gestures (1,959 Rock; 2,008 Paper; 2,033 Scissors); 1,501 left withdrawals in 3,000. A sanity sample, not proof of balance.
- CLI smoke test rejected malformed selection and withdrawal, played one round, then quit cleanly.
- Complete seed-42 scripted CLI match ended after 11 rounds with score 1-5. Invalid seed rejected.
- The original C++17 optional-based build was incompatible with installed GCC; the core uses C++14.
- CMake definition updated but not run locally; CMake is unavailable.

### Pending
- Actual clock scheduling and browser-facing integration.
- Frontend, 3D scene and accessible controls.
- Persistent local profile and adaptive algorithms.
- Analysis screens, fair multiplayer authority, modern compiler/CI and deployment.

### Subsequent work
The planned browser slice was later developed on `engine-foundation`. The historical local toolchain limitations above do not describe the current Linux audit.

### Three-draw rule and seated encounter
Published the web export to gh-pages at 30577cf. GitHub reported a successful Pages deployment. Tested the same export over local HTTP in Chromium, including the compressed module, circular choices and progression to aim. The main source branch was left untouched.

Debug and Release each passed 6/6 CTest suites including 825 presentation checks. The expanded timed test passed 13,913 checks in each configuration, including a last blank in only one cylinder. Full roulette, stereo mix and the older browser bridge (138 matching snapshots) passed. Inspected the lap, knot, mask, alert and ward using staged renderer frames. The first High capture missed aim during a long frame. Sampling earlier in the probe allowed both High and Low to capture aim and blank. Mesa llvmpipe measured 4.98 fps at High 1280×720 over 26 frames and 9.14 fps at Low 1024×768 over 40 frames. These software results cannot estimate performance on a player's GPU. The character props and synthesized approach remain prototype art and sound.

### Private multiplayer prototype
Implemented name entry, room codes, a two-seat lobby, host-only settings and start, and an authoritative WebSocket room server. The client shows a seat-relative introduction with a voiced prize offer and a briefcase payout. The original X figure serves as mediator. The prize is presented in-game. The new timed paths award the whole prize to the surviving player, or a $50,000 split to each player on a successful redirect.

The Debug build passed 6/6 CTest suites and the timed session ran 13,997 checks, including both mediator outcomes for either seat. The two-client Godot test played a complete Classic match. A separate server check rejected a third seat and unauthorized settings, then let another player claim a freed seat. The legacy browser bridge matched 138 snapshots. A web export was built for local testing. Public release still requires an always-on WSS service.

Chromium loaded the compressed web export, submitted a display name, created a room, accepted a second connection, changed the rules, started the synchronized intro, and received the first selection phase with both pairs hidden.

The multiplayer lobby now uses a compact left-aligned panel with a six-character room code, direct host controls for Normal, Classic and Quick, and numbered seats. Name entry stays on the multiplayer menu. The two-client Godot test and the exported Chromium lobby-to-round smoke test passed.

### Browser-hosted rooms
The Pages build bundles PeerJS 1.5.5. The creator runs the shared room service and C++ timed session in WebAssembly. Guests join over WebRTC using the six-character code. The optional headless server uses the same service. The host browser is trusted and must stay open.

The dedicated two-client Classic integration and all six CTest suites passed. A Chromium transport test with local PeerServer and a loopback TCP TURN relay verified two-way packets, third-seat rejection and disconnect notification. The cloud workspace blocks public signaling and direct WebRTC UDP, so the public service requires verification on an external network.

### Browser room join reliability
The host now waits for a valid join before assigning the guest channel. Unanswered offers expire, a lobby retry checks for a stale guest, and active matches stay closed to replacements. The guest waits for lobby confirmation with a deadline. Repeated Join clicks no longer reset an attempt. Pages exports version the bridge scripts to avoid reusing an old connection handler.

Nine Node regression tests and all six CTest suites passed. Separate Chromium contexts using a local PeerServer and TCP TURN relay verified abandoned offers, occupancy, tab closure and rejoin. Two exported game clients joined by lowercase code, changed to Classic and resolved rock against scissors at 1–0. HTTP logs confirmed the compressed engine download. Public PeerJS connectivity across separate networks remains unverified.

### Shared multiplayer mode and mediator
Normal remains the default. The host can choose Shared, with one persistent cylinder, no player weapons or redirect, a single counter, and one blank removed per three draws. The multiplayer introduction is a 2.1-second recovery. Normal gives players 1.6 seconds to redirect, followed by a 420 ms turn and, on a blank, a 530 ms response. X stands beyond the midpoint of the long table edge. His mask, gun, forearms and fall use the same mirrored local seat coordinates.

All six CTest suites and nine browser connection tests passed. The seeded C++ test alternated losers after three draws across 64 seeds. Presentation checks cover both targets from both seats, including muzzle alignment and collapse. Two headless Godot clients completed Classic and Shared via the dedicated server. The Shared run showed matching counts of 6, 5, 4 and 3 before the fatal shot. Reviewed software-rendered views from both seats. No new production character model was added.

Two exported Chromium clients switched from Normal to Shared using a local PeerServer and TCP TURN relay. The compressed engine fetch succeeded. The initial software-rendered run missed the expected guest selection before expiry, then recorded a blank in round three. A repeat at a smaller test viewport resolved rock against scissors as intended and recorded a blank against seat two with five chambers remaining for both seats. Graphics defaults were unchanged. This does not measure real-device network latency.
