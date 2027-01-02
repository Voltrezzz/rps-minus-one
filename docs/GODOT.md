# MINUS ONE — native session

The [Linux prototype](PROTOTYPE.md) uses the native C++ encounter both in the editor and in the standalone build. The CLI is still available for [engine playtests](PLAYTEST.md).

## Build and test

Use a single-configuration generator such as Unix Makefiles or Ninja. The example below targets Linux x86-64. Tested with CMake 3.31.6, GCC 14.2, Python 3.12 and the single-precision Godot 4.7.2 editor. The optional extension requires CMake 3.24+, a C++17 compiler, Python 3 for binding generation, and Godot 4.7 for the tests. CMake looks for `godot4` or `godot`. Override with `-DGODOT_EXECUTABLE=/absolute/path/to/godot` if needed.

In the prepared cloud workspace, enable CMake with `export PATH="/workspace/.minusone-tools/bin:$PATH"`. From the repository root run

```sh
cmake -S . -B build/godot -DMINUSONE_BUILD_GODOT=ON -DCMAKE_BUILD_TYPE=Debug
cmake --build build/godot --parallel 4
ctest --test-dir build/godot --no-tests=error -V
```

For the release binding, use a separate directory and configuration.

```sh
cmake -S . -B build/godot-release -DMINUSONE_BUILD_GODOT=ON -DCMAKE_BUILD_TYPE=Release
cmake --build build/godot-release --parallel 4
ctest --test-dir build/godot-release --no-tests=error -V
```

On first configuration with the option enabled, CMake downloads the pinned [godot-cpp 10.0.1-stable](https://github.com/godotengine/godot-cpp/tree/7d69bf214ce5f4bd2a75ce9047f606bdd536e679) source archive over HTTPS and checks its SHA-256. To configure offline, pass `-DFETCHCONTENT_SOURCE_DIR_GODOT_CPP=/absolute/path/to/verified/godot-cpp` with the same revision already extracted. A local override bypasses the download and its archive check, so verify the source first. The API target is 4.7. The small [binding profile](../native/godot/build_profile.json) includes RefCounted and dependencies required by the bindings themselves. No network service, Node process or external model is used at runtime.

Build Debug before opening [game/project.godot](../game/project.godot) in the editor. CMake writes libraries under ignored `game/bin/`. The [descriptor](../game/minusone.gdextension) selects a binary by platform, architecture and template. Close Godot before relinking because the descriptor disables hot reload. Windows x86-64 paths are configured but untested.

### Headless first import

On this Linux host, running `--import` immediately on a newly discovered extension sometimes aborted during Godot 4.7.2 editor shutdown. The test harness opens a clean project in the headless editor for 180 frames capped at 30 FPS before invoking the normal import. It checks both exits and reports failures. For manual headless setup use

```sh
godot --headless --path game --editor --max-fps 30 --quit-after 180
godot --headless --path game --import
```

The test runs with a temporary project, the actual compiled library and isolated XDG directories. Release testing selects the release entry in a temporary descriptor because the editor requests debug libraries. This checks loading and gameplay in the editor. Export and clean-machine installation are separate release gates.

### Core and browser regression checks

The normal build keeps the engine's C++14 baseline and needs no Godot tools. Use a fresh build directory with the extension option left off.

```sh
cmake -S . -B build/core -DCMAKE_BUILD_TYPE=Debug -DCMAKE_CXX_STANDARD=14
cmake --build build/core --parallel 4
ctest --test-dir build/core --no-tests=error --output-on-failure
./build/core/minusone_cli --seed 42
```

Run `./tests/check_browser_compat.sh` separately on Linux with Git, tar and Node 18+ available. If the pinned commit is absent, run `git fetch --no-tags origin refs/heads/engine-foundation` first. The script extracts only the old bridge and web files, builds them against today's engine and headers, runs both Node suites, and checks the bridge against the same direct C++ transcript as Godot. It needs loopback socket access. It never switches branches or merges code.

## Run, measure and export

After importing and building Debug, run `godot --path game` from the repository root. The CTest integration includes a short scene exercise. For an additional real-time test, use the following command. The full test lets both decisions time out, then plays until a quick match ends and checks replay.

```sh
godot --headless --path game --script "$PWD/tests/godot/play_test.gd" -- --full
```

The render probe needs a display and a real graphics driver or Mesa under Xvfb. It records the menu, selection, withdrawal and result, checks that the four wrists, hidden points board and visible clock are in view and prints JSON. Inspect the images for occlusion, contrast and label size. Specify the absolute output folder, quality and maximum sample count after `--`.

```sh
godot --audio-driver Dummy --path game --resolution 1280x720 \
  --script "$PWD/tests/godot/render_probe.gd" -- "$PWD/build/high" high 40
godot --audio-driver Dummy --path game --resolution 1024x768 \
  --script "$PWD/tests/godot/render_probe.gd" -- "$PWD/build/low" low 40
```

Install the matching official 4.7.2 stable Linux release export template and build the Release library. Keep the Debug library installed for editor discovery. In the prepared workspace, the template is under `build/user/data/godot/export_templates`. Set `XDG_DATA_HOME="$PWD/build/user/data"` in the export environment to use that copy.

```sh
mkdir -p build/standalone
godot --headless --path game --export-release "Linux Prototype"
cp -r docs/licenses build/standalone/
cp docs/PROTOTYPE.md build/standalone/README.md
./build/standalone/MinusOne.x86_64
```

Package the directory as a unit. Verify the .pck, release .so, executable, guide and notices are present. Launch the extracted copy away from the project. The Windows library paths are preliminary and no Windows export preset is included.

## Player API

[main.gd](../game/main.gd) owns one `MinusOneEncounter`. Its `start` accepts `mode` equal to `roulette`, `standard`, `quick` or `endless`. Use the generation and revision from the latest displayed snapshot. During selection send `draft` with `hand` and `gesture` on each pick. This updates the timed session privately without advancing the public revision. Lock early with `select` or let expiry use both drafts and randomize any missing slots. The UI sends `withdraw` for the side opposite the selected hand. Additional actions are `pause`, `resume`, `finish` (paused endless only) and `reset` (paused or complete only). Player commands cannot seed the game, expire timers or skip rounds.

The adapter polls a steady clock before commands and snapshots. [TimedSession](../src/timed_session.cpp) handles the sequence below. Durations describe the interval until timeout or automatic progression. Valid player input can end a decision window early.

| Stage | Duration | What changes |
|---|---|---|
| selecting | 10 s | Draft is private until lock or fallback |
| revealing | 650 ms | Pairs become public, both withdrawals remain hidden |
| withdrawing | 5 s | Accept one human withdrawal |
| final_reveal | 650 ms | Both withdrawals and survivors become public, hold displayed score |
| resolved | 1,650 ms (3,000 ms on a third roulette draw) | Update score and completed count, then aim, complete or transition |
| aim | 2,500 ms | The player may send `redirect` only on their own turn. Waiting consumes a chamber at expiry |
| redirect | 1,000 ms | Commit the target change and then consume the same player chamber |
| retaliate | 2,300 ms | A redirected blank triggers the separate concealed weapon. Both cylinders remain unchanged during retaliation |
| blank | 1,450 ms | Lower the prop, then transition |
| impact | 2,400 ms | Conclude the run after the impact and fade |
| transition | 450 ms | Begin next round with a fresh draft |
| complete | Until input | Replay or return to menu |

The top level adds `paused`, `remainingMs` and `durationMs`. The state adds `mode`, `target` and nullable `winner`. Zero target means either roulette or endless. Use mode to distinguish them. Roulette includes `chambers` in player/opponent order and `shooter` equal to −1 for neither, 0 for player and 1 for opponent. The `redirected` flag records the player's decision. The `victim` field stays −1 until a fatal impact, then identifies the defeated participant. The winner therefore need not be the player who won the last gesture round. The HUD displays drafts. The room hides the player’s hands and shows neutral opponent hands until the public reveal. `overlay.gd` emits actions, `room.gd` drives the camera and props, and `chamber.gd` builds the enclosure. The room drives the skinned hands, sleeves, character reactions and props. No scene script receives a live slot.

## Adaptive opponent and storage

The player scene sends an optional string field `difficulty` with `start`. Valid values are `easy`, `medium`, `hard` and `expert`. The UI defaults to Medium. Omitting the field in an older native request selects Easy. The difficulty stays fixed during the encounter. Malformed choices are rejected. The CLI and parity session still use RandomOpponent.

`MinusOneEncounter` owns a prior profile and gives its policy a working copy. Session counters are independent. An idle `report()` returns the prior history. A completed run also has current counters and first and last eligible pair forecasts. During play both `report()` and `memory_text()` return empty values. The adapter accepts `restore_memory(text)` and `forget()` only while idle. Reset after completion promotes the working copy once. A paused discard leaves the prior intact.

[behavior.cpp](../src/behavior.cpp) encodes a bounded ASCII file starting with `MINUSONE 1 1` and a decimal FNV-1a checksum for accidental damage. The two integers version the file and model separately. Lifetime counts precede up to 256 rows containing human pair and withdrawal, opponent pair, result and a session boundary. A −1 marks a human decision supplied by the timeout fallback. No drafts, live slots, clocks or seeds are persisted. Files are local and unencrypted.

[memory_store.gd](../game/memory_store.gd) reads at most 16 KiB per candidate, preferring `user://opponent.mem`, then `.bak`, then `.tmp`. It verifies a staged backup and new data before renaming on the same filesystem. The first backup duplicates the first save. Later backups normally contain the previous profile, so recovery can lose the most recent session. Incompatible, oversized or unreadable files block writes. A storage failure leaves the in-process history available. Reset removes all copies after confirmation. The original preferences and high score live separately in `table-v1.cfg`.

The integration suite tests reset, discard, settings, post-match reporting, fresh native instances, damaged saves, interrupted writes, newer versions, unwritable paths and active-game privacy. To capture Settings and the report using a graphical display, run

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --audio-driver Dummy --path game --resolution 1280x720 \
  --script "$PWD/tests/godot/memory_test.gd" -- "$PWD/build/memory-captures"
```

See [benchmark methodology and results](BENCHMARKS.md) for the separate Release simulation target.

### Full roulette and persistence check

Use isolated data for playtests because the settings and record persist. Run from the checkout after import.

```sh
XDG_DATA_HOME="$PWD/build/roulette-test" godot --headless --path game \
  --script "$PWD/tests/godot/roulette_test.gd"
```

The test drives real timers through a complete run, checks both counters and the losing side, pauses at each consequence, reopens the profile and verifies fresh cylinders after replay. Draws make the length variable. The shorter CTest exercises the controls, privacy, hand rigs, audio decoding, loop flag and preferences. Ordinary headless runs skip live playback. Verify the mix separately with a sound device.

## Parity harness contract

Create one `MinusOneSession` per encounter on the main thread. The session owns the opponent, fallback random stream and controller. The controller borrows the opponent. C++ destroys members in reverse declaration order, so the opponent remains alive until the controller is gone. The session never passes Godot input or mutable match references to a policy.

```gdscript
var session = MinusOneSession.new()
var before = session.snapshot()
var status = session.execute({
    "action": "start", "seed": 42,
    "generation": before.generation, "revision": before.revision
})
if status == "ok":
    print(session.snapshot().state.phase) # selecting
```

Every command takes the **generation and revision captured when that action was prepared**. Refreshing an old click with a newer token would defeat stale-input protection. Start and reset increment generation and set revision to zero. Each accepted round action increments revision once. Rejecting a malformed, stale or out-of-phase request leaves the state unchanged. A native exception invalidates the session and returns `engine_error`.

| Action | Extra fields | Acceptance |
|---|---|---|
| start | seed, integer from 0 through 4294967295 | Idle only |
| select | left and right, each rock, paper or scissors | Selecting, including duplicate gestures |
| withdraw | hand, left or right | Withdrawing, discards that side |
| timeout | None | Pending human decision only |
| next | None | Resolved nonterminal round only |
| reset | None | Any live or completed encounter |

The low-level test driver controls seed, timeout and next. The timed player API above owns these responsibilities in the playable scene.

`snapshot()` returns fresh values. Its state is null when idle. Otherwise it contains phase, score, round, roundsPlayed, draws, pairs and result. Pairs are null before both commitments. The first pair belongs to the human, the second to the AI. Each pair is ordered left, right. The result is null until both withdrawals commit. Only then are outcome, withdrawn sides and survivors present. Presentation must use the authoritative values.

## How to read a failure

[reference.cpp](../tests/godot/reference.cpp) calls SinglePlayer directly and emits expected states from the live engine. [session_test.gd](../tests/godot/session_test.gd) sends the same commands through the registered class. [check_session.py](../tests/godot/check_session.py) compares each response, including nulls and generation changes, and prints the first differing command. This catches adapter drift. The original truth-table tests independently check the shared rules.

The runner also deletes the **temporary** library copy and demands a specific missing-class failure. A missing DLL or broken registration cannot silently pass by executing zero tests. Seeded comparisons run on the same toolchain because standard library distributions can differ across platforms.

## Stereo capture check

The headless suites decode the 22 active streams and exercise the scheduler without a physical audio backend. For a separate check of the **actual mix**, use a display or private Xvfb with Godot's Movie Maker. The movie driver advances the mixer even with Dummy selected. From the repository root run

```sh
mkdir -p build/mix
godot --path game --audio-driver Dummy --fixed-fps 30 \
  --write-movie "$PWD/build/mix/probe.png" \
  --script "$PWD/tests/godot/audio_probe.gd"
python3 tests/godot/check_mix.py build/mix/probe.wav
```

The script records a dedicated camera, the same room sound sources and a series of test events. The Python check reads 32-bit stereo PCM. It measures room ambience, left and right taps, a muted point, the score alone and a pause. The intended channel must exceed the opposite one by at least 10% in RMS amplitude. The muted and paused windows must contain digital zeros. Clipped samples fail the check. This verifies routing and silence. Listening tests on speakers and headphones are still needed for the final balance.

[Presentation tests](../tests/godot/presentation_test.gd) run within CTest and require no screen. They cover natural opening, cancellation, focus, reduced motion, neutral hand poses, cue order, stale observations, subtitle cooldown and the last-three-second warning. The playable scene also checks the skip path. The graphical memory probe captures an evidence-based line and the report for a three-round sequence. Use isolated XDG data for every manual or scripted test that runs the player scene.

Run the unseeded integration test with an isolated profile to check an actual roulette turn and the final state.

```sh
XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game --script "$PWD/tests/godot/redirect_test.gd"
```

The native timed-session suite compares redirected and ordinary runs with identical seeds. It covers both alternatives regardless of the result of the unseeded run.

### Cinematic timing

The 3.8-second black lead-in uses negative story time. The room renders behind the closed-eye shader and prepares the hidden ward, keeping the original injection timeline intact. This runs after browser initialization. It cannot replace downloading and compiling the engine. Space remains active during the blackout.

The native encounter reaches complete and saves a result before the 10.85-second ending. Only a roulette loss can start the ward. The camera, character and sound positions move together to a second set. The native timer is idle. Focus loss holds the sound and picture. Skip restores the original transforms and opens the normal result controls. The presentation suite samples syringe contact and rotation at 60 Hz.
