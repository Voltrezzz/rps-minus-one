# Learning notebook

## 1. Separation of concerns
The old CLI combined input/output, randomness, rules and score mutation in a single program. The new core can execute without a terminal, webpage, or visual scene. This makes the same rules reusable in both a browser and a server later.

## 2. Enums and structs
Gesture and Hand are scoped enums; HandPair is a simple struct that holds the left and right values. This avoids relying on arbitrary input characters inside the engine.

## 3. Pure functions
determineOutcome accepts two gestures and returns an outcome. It does not print or mutate a score. The same input always produces the same output. This is why an independent truth table is easy to test.

## 4. Finite state machine
Match stores one of four phases: Selecting, Withdrawing, RoundResolved, MatchComplete. A method returns false for actions that are invalid in the current phase. Both players must commit before the game advances.

## 5. Encapsulation and information boundaries
Pending decisions are private members. The public pair view is available only after both pair submissions. Withdrawals appear exclusively in completed round records. This is useful preparation for a future multiplayer authority, but a local engine alone is not a network security boundary.

## 6. STL containers
A fixed-size std::array represents exactly two players or hands. A std::vector stores completed rounds because match length is not fixed when draws are possible. Random generators are supplied to the timeout method rather than using hidden global random state.

## 7. Testing and compatibility
Test cases are written alongside code. The available GCC 6.3 toolchain does not provide standard C++17 optional, so commitment flags are used now. This repository can revisit C++17 when the supported compiler is upgraded.

## 8. Strategy pattern and interfaces
An OpponentPolicy declares what an opponent must do instead of dictating how it thinks. RandomOpponent implements that contract. SinglePlayer depends on the interface. This is an example of polymorphism, and later allows a frequency-based opponent or adaptive policy to be substituted without changing the match rules.

## 9. Dependency injection
Rather than constructing a specific opponent inside SinglePlayer, the caller supplies a policy. This lets production code choose a strategy and tests supply an observing policy that checks when decisions happen and what information the AI receives.

## 10. Reproducibility
A seeded pseudorandom generator can repeat the same sequence on the same implementation. This helps reproduce bugs and compare strategies. The CLI accepts an optional seed; random behavior is not the same as adaptive machine learning.

## 11. Design ownership and vertical slices
The project owner correctly explained separation of concerns and picked the dark-room direction, opponent silhouette, and phase timing. A plain playable prototype lets the designer verify the central game mechanic before investing in 3D animation. Early playtesting is part of engineering and game design, not a replacement for implementation.

## 12. Inter-process communication (IPC) and APIs
A C++ executable and browser cannot directly call one another in this approach. The Node server starts a native child process, sends a command as a line of text and reads a JSON response. The browser communicates through HTTP APIs. This introduces a clear integration boundary rather than duplicating game logic in JavaScript.

## 13. Authoritative state and race conditions
A timer displayed in the browser is presentation; the server controls the true deadline. Simultaneous requests may arrive in a different order. A serialized queue and a revision number ensure that only current actions are accepted, and that a timer cannot overwrite a later phase. This is groundwork for multiplayer, though the local prototype is not a production network security boundary.

## 14. Testing at boundaries
A browser integration includes more than unit tests. The new tests exercise actual C++ process I/O and the HTTP handler using an in-memory request. A real socket test also exists but was blocked by the environment. This is not evidence that the rendered controls are correct; manual browser playtesting is still required.

## 15. Perspective and game state
A point projects to a horizontal offset of focal length times X divided by depth. That is why the same hand looks smaller across the table. The labels use the same projection as the wrists to stay aligned on portrait screens. The renderer only reads revealed pairs and completed results. A dropped animation frame cannot change the score or decide a timeout.
