# Progress

## Current checkpoint - Browser vertical slice

### Completed
- Original CLI retained; new engine has independent gesture rules, match state, scores, completed round history and timeout fallback.
- Confirmed first-to-five scoring, draws, 10-second selection, 5-second withdrawal, original dark-room direction and local memory goal.
- Interchangeable strategy interface, fair seeded random opponent, single-player controller and CLI harness.
- Added native C++ bridge with one-line JSON state output. It reveals only completed/legitimate decisions.
- Added local dependency-free Node HTTP server and persistent native-process adapter.
- Server-owned monotonic deadlines with scheduled random fallback; serialized actions and revision checks prevent stale/duplicate decisions.
- Browser menu, two-hand controls, reveal/withdraw phase, scoreboard, round result and match completion flow, responsive styling.
- Development launcher and updated playtest guide.

### Actual verification
- Previous verified native tests: 27 game-rule, 83 match-state and 9,025 opponent/controller assertions passed with GCC 6.3.0/C++14.
- New native bridge compiled with -Wall -Wextra -Wpedantic and its state, start, select, withdraw, next, timeout and reset commands were manually exercised.
- Node syntax checks passed for its server, engine, session and browser JS.
- Socket-free integration test passed using actual native C++ process and actual HTTP request handler with in-memory request/response objects.
- The test verified valid/invalid actions, private selections, duplicate/revision rejection, static-asset routing, origin/content-type checks, two automatic deadlines without polling and a full seeded 11-round match. Test deadlines are deliberately shortened; production defaults are 10s/5s.
- Server startup printed the local URL.
- Real HTTP integration test attempted: localhost TCP connection rejected with EACCES by the execution environment. Actual network transport and browser rendering/interaction remain unverified.
- CMake definitions updated; CMake still unavailable locally.

### Pending
- User playtest of the browser prototype; fix any control or UI issues.
- Original 3D scene and performance-aware animations.
- Adaptive opponent and persistent local profile.
- Analytics, multiplayer authority, CI and deployment.

### Next action
Playtest the browser vertical slice, then implement the original cinematic table environment and responsive game presentation without modifying the C++ core.
