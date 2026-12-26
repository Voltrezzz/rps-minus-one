# Progress

## Cinematic room
The browser now draws a first-person room, hooded opponent and four articulated hands. The C++ engine and timers are unchanged. The new renderer uses procedural geometry projected onto Canvas 2D. It has a fixed viewpoint with subtle pointer parallax. Lighting is stylized and the table texture is generated locally.

## Verification
- Browser playtest on desktop and 390 x 844 portrait layout. Checked selection, hidden choices, reveal, withdrawal timeout, manual withdrawal, scoring and next round. Paper beat Rock to tie the score at 1-1.
- Fixed drifting labels on phones and folded the opponent arm behind the table on withdrawal.
- The in-memory HTTP handler test passed with the native process, automatic timeouts, scene asset and 11-round match. The prior Node socket test was blocked by local policy. Live browser access worked.
- No performance benchmark or physical phone test yet.

## Next
Playtest gesture readability and timing. Then add the local adaptive profile and compare its predictions with the random baseline.
