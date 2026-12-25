# Design brief - first public prototype

## Product owner's decisions
- Art direction: original cinematic dark room with a realistic table, tense lighting, and a mysterious opponent.
- First 3D opponent: seated humanoid silhouette with visible hands.
- Selection countdown: 10 seconds for both gestures.
- Withdrawal countdown: 5 seconds to discard one hand.
- The scoreboard is visible during gameplay.
- Ties do not award points; first to five points wins.
- The opponent learns across sessions on the same device; this will follow the baseline implementation.

## Experience intent
Tension should come from reading the opponent and committing under time pressure, rather than from visual clutter or unnecessary load screens. Player and opponent choices must be easy to distinguish, and the current stage must always be apparent.

For the first browser prototype, use clear static controls before adding animation. Only add artwork and effects that preserve responsiveness and readability.

## Playtest questions
1. Is choosing a gesture for each hand immediately understandable?
2. Does withdrawing a hand feel different from selecting the final gesture?
3. Are the score and surviving gestures unambiguous?
4. Is 10 seconds comfortable for selection? Is 5 seconds tense but fair?
5. Do animations preserve control responsiveness?
6. Does the eventual adaptive opponent feel fair, and can we explain its strategy?

Record answers after playing the prototype: observation, reproduction steps, impact, and proposed change.
