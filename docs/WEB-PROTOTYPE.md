# Browser vertical slice - developer and playtest guide

## Architecture

Browser (HTML/CSS/JS) -> local HTTP server (Node.js) -> persistent native process (C++ engine)

The browser renders the phase, score and revealed gestures. It does not decide the outcome or control authoritative deadlines. Node validates requests, serializes concurrent actions, starts phase deadlines, and commands a local C++ executable using one newline-delimited request and JSON response per action. The C++ engine owns rules, fairness, scoring, and the random opponent.

This is deliberately a local development bridge, not a production deployment or a final hosting decision. It requires a native process and thus cannot be hosted as-is on a static GitHub Pages site. Later we will evaluate WebAssembly for local play versus a hosted authoritative service for multiplayer.

## Play

1. From the repository root, run Play-Web.cmd on Windows. This compiles the bridge and starts the local server using Node.js.
2. Open http://127.0.0.1:8788 in a browser. A single shared match is available per running local server; do not play in multiple tabs.
3. Start Single player and select a gesture for each hand. Lock both before the ten-second countdown ends.
4. Both pairs reveal. Choose which hand to withdraw before the five-second countdown ends.
5. Review the surviving gestures and score. Press Next round, or after first to five, Play again / Main menu.

If a deadline expires before a player commits, the engine selects a valid random action. During selection, uncommitted browser-side picks (including partial selections) are not submitted; both hands are randomly chosen on timeout. Countdown deadlines live on the server and both phases continue even when a browser stops polling.

## Design playtest

- Is the current phase obvious?
- Is it easy to select and lock both hands under ten seconds?
- Is it clear clicking Withdraw discards the selected hand rather than keeps it?
- Is five seconds enough to think after seeing both pairs?
- Can you understand the result without rereading the rules?
- Does the game feel tense, fair and understandable before adding graphics?

## Engineering limitations

- No actual 3D models, animation, sound, adaptive opponent, persistence or multiplayer yet.
- Local-only prototype, single shared match. It is not authenticated and must not be exposed publicly.
- The browser sends revision numbers with actions. An expired or duplicated action cannot overwrite the next game phase.
- API handlers and real C++ process have been tested directly; the environment denied loopback TCP connections during the real HTTP test, so rendered browser interaction and socket transport still need an ordinary local playtest.
