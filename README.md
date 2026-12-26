# MinusOne — Adaptive Game Theory Engine

A strategic, two-hand rock-paper-scissors game. Each player selects two gestures, both reveal their choices, then each independently withdraws one hand. The surviving gestures determine the round. First to five points wins; draws award no points.

The new implementation is being engineered incrementally, with the C++ game logic separate from presentation and opponent policies. The original CLI in main.cpp remains available as a legacy prototype with different win-streak scoring.

## Play the development browser prototype

Requirements: Node.js and a C++14-compatible g++ compiler on PATH. On Windows, run:

    Play-Web.cmd

Wait for the local URL printed in the terminal, then open http://127.0.0.1:8788 in your browser. Press Ctrl+C in the terminal to stop the server. No npm packages or external assets are required.

The browser prototype includes a menu, single player against a random opponent, 10-second gesture selection, 5-second withdrawal, server-triggered random timeout choices, scoreboard, round results and an end-of-match screen. The room uses a custom perspective renderer with animated hands and a hooded opponent.

See [the browser prototype guide](docs/WEB-PROTOTYPE.md), [requirements](docs/REQUIREMENTS.md), [design brief](docs/DESIGN.md) and [progress](PROGRESS.md).

## Run the CLI playtest

    Play-Prototype.cmd

Or pass --seed 42 to repeat an opponent sequence on the same toolchain.

## Tests

After compiling the native bridge, run the socket-free integration test:

    node --test web/session.test.mjs

Run the real HTTP integration test separately in an environment that permits local sockets:

    node --test web/server.test.mjs

CMake definitions exist for the native engine, CLI, bridge and C++ test targets. See [progress](PROGRESS.md) for actually verified behavior and limitations.

