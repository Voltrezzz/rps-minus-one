# Progress

## Current checkpoint - Single-player baseline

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

### Next action
Build a browser vertical slice using the verified engine, two-phase countdowns, scoreboard and clear controls. Keep the initial scene simple until the gameplay flow is verified.
