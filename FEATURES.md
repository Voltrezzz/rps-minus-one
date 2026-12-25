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

No actual 3D interface, countdown scheduling, persistent data, adaptive learning, online multiplayer or cross-strategy performance benchmark exists yet. The original CLI remains unchanged; the new development CLI uses the new engine.
