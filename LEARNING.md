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

## 12. Phase 0 — Finding the real boundary
The browser branch adds a C++ process, a Node server and a Canvas renderer without changing the tested C++ rules. Both builds of the development CLI and the browser bridge produced the same score after every round of a seeded match. That gives a future Godot adapter a concrete comparison. An even stronger check compares the visible fields **before** each reveal, since a correct final score can coexist with a leaked decision.

## 13. Two meanings of time
The moment both pairs commit, the engine can accept a withdrawal. A player may still be watching hands turn over. Separate the rule phase from the input window so animation never consumes the player's five seconds. A timer callback belongs to the revision that scheduled it. Otherwise a late selection timeout could accidentally withdraw a hand.

Try tracing a lock action and a timeout arriving together at exactly 10,000 ms. With expiry first, which revision may submit a pair? Which fields may the renderer see? Turn those predictions into fake-clock assertions in Phase 2.

## 14. Measuring a learning opponent
An opponent can win a round without correctly predicting a withdrawal. If both human hands are paper, withdrawal side cannot change the survivor. Record predictions before reveal, score them against actual human choices, and report win rate separately. Exclude forced random choices when measuring player tendencies.

## 15. Phase 1 — Why the session owns three objects

`SinglePlayer` stores an `OpponentPolicy&`. A reference borrows an existing object and cannot keep it alive. In [Encounter](native/godot/session.hpp), declaring the opponent before the controller ensures the controller is destroyed first. Keeping the fallback generator separate means a timeout does not shift the policy's next random draw. Grouping all three in one owned encounter lets reset discard them together.

## 16. Why two counters protect one match

Suppose a selection timer was scheduled for generation 1, revision 0. Locking a pair advances revision to 1. A delayed timer still carrying revision 0 must be rejected, otherwise it could accidentally withdraw a hand. After reset and a new start the new revision is also 0, but the generation has changed. This is why both fields travel with each command.

## 17. Test the boundary from both sides

The native reference and the GDScript driver use the same core through different entry points. Matching snapshots detect conversion mistakes such as swapping hands, exposing a pending withdrawal or displaying a previous result. The original independent truth table still matters because two paths through the same broken scoring function could agree.

**Try it** — in [the GDScript tests](tests/godot/session_test.gd), capture a reset command before a round advances. Predict what happens when you send it after advancing, then add a rejection check and rerun `ctest --test-dir build/godot -R godot_session -V`. Which counter rejected it?

## 18. Let the clock advance one stage at a time

The presentation can stall while the GPU compiles a shader. Suppose the first poll after locking arrives eight seconds late. A loop that catches up every expired deadline would consume the player's entire withdrawal window. [TimedSession](src/timed_session.cpp) advances at most one stage per poll and starts the next window at the observation time. Expiry wins ties. A pause stores milliseconds remaining. Resume computes a new deadline and invalidates old commands.

**Exercise** — add a [fake-clock test](tests/timed_session_test.cpp) that pauses one millisecond before a deadline and resumes an hour later. Predict the revision, remaining time and public fields before you run it.

## 19. Count completed rounds separately from retained records

Endless play stores a chronological vector of the last 128 records for the policy. Erasing the oldest moves at most 127 records per round and preserves the existing vector interface. With a much larger window, a ring buffer would make insertion constant time at the cost of indexing and adapter changes. The 64-bit total stays accurate after eviction. Draws equal completed rounds minus both scores. Both totals and scores refer to the same displayed round during final reveal.

## 20. Frame the decision first

The camera keeps a 59° vertical field of view at 16∶9. In a narrow window the vertical field expands until the same horizontal span fits. The table remains aligned to the centred control area. A colour pass grades the 3D image before Godot draws the text layer, so film grain cannot reduce control contrast.

**Exercise** — run the [render probe](tests/godot/render_probe.gd) on a physical GPU. Compare three runs of each preset, alternating their order. Change just the shadow atlas size and compare the median and 95th percentile. A frame interval includes more than drawing time, and a software driver's GPU timer measures software work. Keep these measurements distinct.

## 21. One hidden position per cylinder

Five blank positions are interchangeable. A single uniform draw from 1 through 6 therefore describes the entire order. [TimedSession](src/timed_session.cpp) stores two private live positions and two spent counts. After a round loss only the losing side advances. Sampling a fresh one-in-six chance on every loss would allow a seventh attempt. With the fixed position, after two observed blanks four positions remain and exactly one is live. The HUD receives only unspent counts and the current actor.

**Exercise** — extend [the fake-clock tests](tests/timed_session_test.cpp) with an alternating win/loss sequence. Check that a draw and a pause between two turns preserve both counters. Which event makes the outcome public?

## 22. Rigging when all the joints are siblings

The WebXR mesh has skin weights, but each tracking joint is a root. [The pose code](game/hand.gd) walks from knuckle to fingertip, rotates around each rest pivot and accumulates that transform for its descendants. This carries the tip through every bend. Left and right models have different bone ordering, so names identify joints. The presentation can change curl and spread without changing the rule engine. Try changing only the index spread in the scissors pose, then check both hands in the same frame.

## 23. Test the imported game assets

One import produced a 40-second stream that decoded correctly but stopped after one pass. The WAV importer's loop selection and the runtime enum use different numbering. [The scene test](tests/godot/play_test.gd) now checks the imported loop mode explicitly and decodes the first 8,192 stereo frames of each sound. This catches missing or silent imports. Listening on real hardware is still necessary to evaluate the mix.

## 24. Observe only after resolution

Trace a round through [SinglePlayer](src/single_player.cpp) and [AdaptiveOpponent](src/adaptive.cpp). The policy commits to a pair from past evidence. At withdrawal it may use the two revealed pairs. Only the completed record reaches `observe`. Each human decision has its own timeout flag. An automatic pair followed by a manual withdrawal teaches a side preference without teaching a fake pair preference. The outcome still counts. The tests change the hidden move while holding the seed and public history fixed and compare the AI choice.

## 25. Back off when evidence is thin

Encode a pair as `3 * left + right`. There are nine ordered cells, including doubles. Adding one to each pair count gives a uniform estimate before the first round. For withdrawals, adding two examples on each side means one left withdrawal yields 3/5, still far from certainty. Medium estimates the likely survivor from these frequencies. With probability p of withdrawing left, each pair contributes p to its right gesture and 1−p to its left, weighted by that pair's probability.

Hard and Expert mix in observations from the last 16 rounds and similar contexts from a bounded 256-round deque. Contexts include prior outcomes, previous pairs, two-step sequences and the opponent's previous reveal. A session boundary prevents a false sequence between matches. The update `(k * prior + count) / (k + total)` gives a context total of two and k of eight only 20% influence. Features can overlap, so treat these as heuristic estimates. The most expensive decision evaluates nine possible AI pairs against nine possible human pairs. A direct scan costs at most 81 × 256 sample visits for those withdrawal estimates. The bound keeps that work independent of playtime.

## 26. Making a defensive choice

In [the payoff calculation](src/adaptive.cpp), rows are AI withdrawals and columns are human withdrawals. Each cell scores the surviving gestures as +1, 0 or −1 from the AI perspective. If the AI withdraws left with probability x, each column is a line in x. Maximizing the lower line gives the best protection against either reply. Check x of zero and one and the crossing if it lies between them. Parallel lines need no division.

Hard picks the best response to the predicted side. Expert mixes the defensive solution toward that response by `0.85 * abs(2p - 1)`, where p is the estimated chance of withdrawing left. Expert ranks opening pairs by 65% predicted payoff and 35% worst reply, averaged over possible opposing pairs. Hard and Expert sample close scores using softmax. All adaptive levels explore on 8% of pair choices and mix in 6% uniform withdrawals. Forecast ties draw from a separate stream so reporting accuracy cannot change play. None of this guarantees wins. Compare the conditional script in [the measured results](docs/BENCHMARKS.md).

## 27. A small experiment for the owner

Try changing the context strength of 8 in `predictPairs` to 16. Before running, predict the effect on the first eight turns after the switching script changes. Keep the original baseline, add a count for those eight forecasts, and compare both versions on the same new seeds. Check uniform play too. A gain on one pattern can cost accuracy elsewhere. Keep the published CSV unchanged as a reference.

## 28. Synchronize presentation with public events

The opening runs before the native session exists. Starting and skipping the introduction call the same start path, so neither can use up selection time. Afterward the presentation reads elapsed phase time from `durationMs − remainingMs`. Keeping a second gameplay countdown in the renderer would drift if a frame stalled or the game paused.

[Soundscape](game/soundscape.gd) stores a short ordered list of cue offsets and a cursor. Each new public phase replaces that list. Advancing across two offsets in a slow frame plays each once. A pause holds both cursor and playback. A skip clears pending cues and stops the setup sounds. A fresh command cannot accidentally inherit a delayed effect from a previous round.

## 29. Separate an observation from a claim

[Reactions](game/reactions.gd) uses two small streak counters. A successful native command marks the corresponding decision as manual. Only at resolution can it contribute to a streak. A fallback resets that streak independently, and a repeated snapshot cannot count twice. This lets the opponent remark on the same two gestures appearing three times without inferring motives. The cooldown is five rounds. The counter history is local to the run and never feeds back into the strategy.

Try adding a rule for alternating left and right withdrawals over six manual observations. First write tests for five observations, an intervening timeout, a duplicate result and replay. Decide what a true statement would be when one or more rounds have identical gestures in both hands.

## 30. Measure what you can hear

A mono source attached to a point in the room gives Godot enough information to place the sound relative to the listener. The score remains stereo. Short sounds use independent voices so a tap cannot cut off the chair or counter. The [capture check](docs/GODOT.md#stereo-capture-check) compares the RMS amplitude in each channel. After the first pass, zero volume still left a tiny residual signal because −80 dB is finite. Pausing the loops and stopping muted one-shots eliminated that signal. Digital silence can be verified from samples. Comfort and loudness still need human listening.

## Private drafts and frame budgets

A draft is a reversible local choice. Store it beside the authoritative deadline so a slow frame cannot delete an earlier choice. Publish a pair only after lock or expiry. With both gestures chosen, count the selection as manual even if the timer submits it. Exclude partially random pairs from learning.

Batch rigid details by shared material and pivot. A cylinder that spins needs its own pivot. A sleeve that moves relative to the table needs one too. Measure frame time as well as draw calls because pixel shading and shadows can still dominate. Auto uses separate thresholds to avoid repeatedly switching scale around a single frame rate.

Exercise for a future change: plot the 3.2-second frame samples on your PC. Try changing the recovery threshold in balance_resolution and compare the frequency of scale changes during the same sequence.

## Separating shooter, victim and round result

A redirected shot breaks the old assumption that the shooter always loses. Keep the gesture result immutable for AI learning. Record the target choice in the timed session and expose a victim only at fatal impact. A useful test pairs two sessions with identical seeds and redirects one at the last valid millisecond. The live or blank result should match in both runs even though the winners differ.

For the opponent’s arm, the upper and lower arm lengths define two spheres around the shoulder and grip. Their intersection gives possible elbow positions. An outward bend direction chooses one. Table clearance and reach limits make this an approximation. Test the entire reach, especially where the hand passes below the tabletop.

## Wrist alignment in close-up

Use a shoulder-relative elbow pole to select a bend direction when the actor turns. Orient the palm with the forearm and a lateral reference, then subtract the scaled palm offset from the tool center to recover the wrist. This avoids rotating the wrist independently of the arm. Compare successive quaternion angles and the distance between the palm and syringe at fixed time steps. A small angle change indicates continuity but cannot rule out every mesh intersection, so inspect rendered frames too.

### Removing a blank fairly
The engine stores the number spent and the original live position, both private. With four blanks and the live round third in line, two blanks precede it. A uniform blank removal therefore has a 2/4 chance of bringing it one position closer. Increment the spent count, then offset the live index by one only if the removed blank followed it. A separate seeded generator keeps timeouts independent. The UI consumes only removal flags and public counts. Keeping the existing withdrawal command also preserves older AI history. Playing left means withdrawing right.

### Authority in a two-player match
Seat ownership comes from the server's connection-to-room mapping. The host can select rules before a match, but both players have the same authority over their own moves once it begins. TimedSession advances when the underlying Match changes phase, which happens only after both commitments. Sending snapshots only after phase transitions keeps private gestures out of the other browser. Periodic snapshots correct the display clock without changing the deadline.

### Private browser rooms
A signaling service helps the two browsers find each other. After setup the WebRTC data channel carries match commands and snapshots. This keeps GitHub Pages static. The host browser runs the native engine in WebAssembly and receives the guest's choices, so friends must trust the host. Both web and dedicated sessions use the same room service. The guest adapter reverses seat order to present the local player first.

### Browser room admission
PeerJS signals an incoming offer before a usable WebRTC channel exists. A channel opening only tells us that bytes can flow. Godot must still process the join request and send a lobby. Keeping those events separate lets silent offers expire without claiming a seat and gives the guest a deadline even when the host stops rendering. The bridge tests use a simulated clock so timeout and retry races are reproducible.

### Shared chamber and mirrored aiming
A seat and a cylinder are separate identifiers. In Normal the losing seat selects a cylinder. In Shared both seats map to index zero for spending, availability and the draw penalty. Only one cylinder is processed per penalty. The public shooter field continues to identify the seat at risk. The client uses the mode to choose the visible weapon. Test this by alternating losers and forcing three draws before the first shot.

The model barrel points down local negative Z and sits 8 cm above the grip. Align the bore with a target first, then subtract the rotated offset to place the grip. Transform the target into the standing character's coordinates before posing their hand. The presentation tests measure alignment from the muzzle in both local views.
