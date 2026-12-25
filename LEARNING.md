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
