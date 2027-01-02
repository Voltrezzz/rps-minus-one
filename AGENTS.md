# MinusOne - Engineering collaboration

## Approach
Build one verified increment at a time. The project owner defines gameplay and product experience; the assistant implements and reviews code, explaining the concepts and trade-offs to the owner during development. Do not demand the owner independently code an entire subsystem before introducing it.

- Preserve the original CLI until its behavior is intentionally migrated.
- Keep game rules independent of UI, clocks, networking, storage and AI.
- Keep hidden selections private until both players have committed.
- Explain the reason for architectural decisions and new algorithms.
- Test critical logic, report actual results, and never claim unverified functionality.
- Prefer simple interfaces, focused code and measurable improvements.
- Use one primary agent; avoid unnecessary scans and parallel agents.
- Keep progress, learning and feature documentation current.
- Work in small changes on reviewable branches; avoid altering the main branch without review.

## Standalone development order
Follow the verified phase gates in [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).
The Linux prototype includes the Phase 6 presentation and adaptive opponent. Keep the extension opt-in. Run the core and
[headless Godot tests](docs/GODOT.md) for native changes. For changes to shared
behavior also run `tests/check_browser_compat.sh` against the pinned browser bridge.

Run the [scene and render checks](docs/GODOT.md) after presentation changes. Keep roulette positions private to TimedSession. Test fresh and resumed pulls with the fake clock and run the full roulette check with isolated user data. Keep hidden pairs out of hand poses and preserve classic modes. Record model, font and audio rights with the assets. Keep the player on `MinusOneEncounter`. The lower-level `MinusOneSession` is a parity harness.

1. Preserve both CLIs and the separate browser target on `engine-foundation`. Check the current branch before assuming web files are present.
2. Verify optional Godot integration, then a playable offline prototype.
3. Verify room and lighting, then character rigs and animations.
4. Verify adaptive policies and local memory, then sound, introduction and interface.
5. Profile performance, verify accessibility and test packaged releases. Defer multiplayer until single player is stable and polished.

Keep outcomes in C++, expose only public decisions to presentation, and record provenance in [ASSETS.md](ASSETS.md). Update the plan, progress, learning and feature records as each phase is verified.

For adaptive changes, observe only resolved records and preserve per-decision timeout provenance. Use isolated XDG data for Godot tests. Keep memory shared across completed desktop modes, separate from preferences and rollback-safe on discard. Rerun the [seeded benchmark](docs/BENCHMARKS.md) after policy changes and explain shifts in accuracy and results. Do not commit player profiles.

Use the public phase and its elapsed time for sound and motion. Test the opening both skipped and unskipped, including lost focus. Keep subtitle evidence tied to resolved manual actions. For sound changes run the [stereo capture check](docs/GODOT.md#stereo-capture-check) alongside the scene tests. Preserve WAV loop import settings.

Keep selection drafts out of public snapshots and AI observations. Test partial and complete drafts at expiry. The ready screen and its manual must not start a native timer. For web changes test an exported build over HTTP, confirm the compressed fetch path, and distinguish renderer samples from player hardware performance.

For roulette changes, test both redirect paths and timeout at equality. Derive the winner from the native victim field. Keep the concealed prop independent of both chamber counters and respect Reduced Motion.

Keep the illustrated manual synchronized with gameplay icons. For the opening and hospital sequence check audio offsets, skip, focus loss, replay and continuous wrist poses. Keep the native completed result unchanged during cinematic playback.

Test both sides of the play-hand UI against the surviving gesture. Keep removal of blanks in TimedSession and verify repeated triples, interruptions, and cylinders with only a live round.

For multiplayer changes, run the two-client test in both Classic and Shared as described in docs/MULTIPLAYER.md. Verify both local perspectives. Keep the shared live slot private to TimedSession and use public phases to animate the mediator.
