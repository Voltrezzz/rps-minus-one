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
| Random timeout fallback | Caller-invoked, seedable random selection from valid gestures/hands | Match-state tests |

No 3D interface, countdown scheduling, persistence, adaptive learning, online multiplayer or performance benchmark exists yet. The original CLI remains unchanged and is not connected to the new engine.
