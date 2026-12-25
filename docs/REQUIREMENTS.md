# Product requirements - initial specification

## Confirmed
- A browser-based game, beginning with single player against AI and adding human-versus-human multiplayer later.
- Main menu offers single player and eventually multiplayer.
- Both players choose Rock, Paper or Scissors for each of two hands. Duplicate gestures are permitted.
- There is a 10-second selection timer. Choices are committed independently; both pairs are revealed only when both players have committed.
- Players then independently withdraw one hand, with a 5-second withdrawal timer. Neither withdrawal may be revealed before both are committed.
- A timed-out player receives a random valid choice for their pending action.
- The surviving gestures decide the round using standard rock-paper-scissors rules.
- A win awards the winner one point. A draw adds no points; play continues.
- First player to five points wins the match.
- The single-player AI remembers behavior across sessions on the same device, without login in the initial release.
- Intended presentation: a first-person 3D table scene, facing an opponent; three options per hand, two distinct countdown phases, and a visible scoreboard. Visual direction: an original cinematic dark room, realistic table, tense lighting and a seated humanoid silhouette with visible hands.
- End-of-match screen includes results, player behavior analysis, play again, and main menu.
- Optimize loading genuinely; a short cutscene may bridge load times if necessary but must not replace performance improvements.

## Open design decisions
- Animation timings and transitions.
- Camera details, asset selection, accessibility, and responsive controls.
- Storage schema and retention/reset controls for the local player profile.
- Browser/native C++ integration architecture and multiplayer transport.
- Analytics metrics, difficulty levels and adaptive learning strategies.

## Engineering acceptance criteria for the core
- All nine possible final gesture comparisons are deterministic.
- Both hands are independently selected and the remaining hand is correct.
- Out-of-phase or repeated actions are rejected.
- Hidden choices cannot be obtained through the public match interface.
- A completed round is recorded once; the score is updated once.
- Draws preserve scores and the game continues until one player earns five points.
- A random fallback can resolve a pending action without overriding a committed choice.

The original CLI still uses legacy win-streak scoring; the new engine implements the confirmed rules separately.

