# Implemented features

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
| Web bridge | Persistent native C++ process and JSON state | Native command smoke test |
| Local API | Node server and serialized request handler | Socket-free request-handler test |
| Countdown | Server-owned monotonic deadlines and timeout scheduling | Automated shortened-deadline test |
| Duplicate/stale action guard | State revision and serialized command queue | Concurrent and expired action tests |
| Browser controls | Menu, selecting and withdrawal controls, scoreboard/results | Syntax and static asset checks; rendered interaction unverified |

As of the browser checkpoint, 3D graphics, adaptive learning, persistent profile and online multiplayer remain planned. Actual HTTP socket and browser interaction still require a local playtest.



