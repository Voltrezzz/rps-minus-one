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

## Development order
1. Rules and match state.
2. Random baseline opponent and playable test harness.
3. Match format, timing, persistence and adaptive opponent design.
4. Browser integration and performance-aware 3D presentation.
5. Online multiplayer using authoritative game state.
6. Benchmarking, quality and deployment.
