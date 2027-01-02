# MINUS ONE · Linux playtest

Extract the entire archive. From the extracted folder run `./MinusOne.x86_64`. Keep the executable, .pck, .so and licenses together. This prototype needs a Linux x86-64 graphical desktop with OpenGL 3.3 or later. The Godot runtime is included. Play is offline.

## Russian roulette

Choose **Normal / Roulette** with **1** or **R**. This mode includes simulated self-directed gunfire, a brief blood overlay and a disorienting camera effect. Enable Reduced Motion in Settings to disable the impact tilt and camera sway. You can also play three classic modes without gunplay.

Both participants set their own revolver. Each cylinder starts with one live round and five blanks in a hidden order. After a decisive round the loser takes a turn. On your turn, click the pulsing circle or press **F** within 2.5 seconds to turn on the opponent. The same chamber is used either way.

- Wait and survive a blank to continue. You hear your heartbeat and feel a brief jolt. Reduced Motion removes the jolt and Effects controls the heartbeat.
- Redirect a live round to unlock **The Way Out**. Redirect a blank and the opponent draws a concealed weapon from under the table, ending your run.
- If neither player redirects, a live round ends the run and a blank spends one chamber. Every third consecutive draw removes a blank from each cylinder that still has one. A win or loss clears the streak. Neither revolver resets until a new game.

The two icons and bars show unspent chambers, including the single live round. After two blanks the display reads 4 / 6 with one live round left. The main menu records the most rounds you won in a completed roulette run, even if you died at the end. Six is the maximum. Discarding a run leaves the record alone.

## The opening

In Normal the screen stays black for 3.8 seconds while footsteps approach and dragging begins. You wake up during a restraint and injection scene. After the blackout, the masked opponent explains the stakes. Press **Space** to skip or enable **Skip Cutscene** in Settings. At the table, open the book with **H** to read the rules. Click the room or press Enter when ready. Only then does the ten-second timer begin. Press **Esc** during the opening to back out. The introduction freezes when focus is lost and continues when you return. Reduced Motion keeps the view stationary and replaces the eyelid movement with a fade.

The lamp, distant pipes, opponent and table each have their own sound source. Music controls the score. Effects controls both room sounds and movement. Either slider goes down to silence. All decisions remain playable with both muted.

## After a loss

A fatal roulette loss leads to a short first-person hospital scene with implied organ removal, a blade and blood effects. Space or Enter skips to results. Skip Cutscene in Settings bypasses both the opening and the hospital scene. The setting does not skip decisions or change their outcome.

## Your first round

Press **Q** for rock in your left hand and **P** for scissors in your right. Press **Space** to lock. Once the opponent reveals both hands, press **A** to play your left hand (rock). A win counts toward your run total. The next round starts automatically if both participants survive.

The two circles you select control your own left and right hands. The opponent faces you. Their revealed gestures are listed in screen order. The clock shows seconds and tenths. Your hands stay hidden until reveal. At ten seconds the game keeps your latest picks and fills only empty slots at random. After the reveal, tap the circle for the hand you want to play. After five seconds the game chooses randomly.

The prompt between the two sets of circles shows which hand still needs a gesture. After both picks it shows your pair in left-to-right order. If you look away from the table timer, the last three seconds also appear above the controls.

## What it remembers

Press **S** at the main menu, then **D** to cycle opponents. Medium is the default. Easy plays randomly. Medium learns which hands you favor. Hard looks for sequences and changes after wins or losses. Expert weighs those habits against the risk of a different reply. You can change difficulty between games. All four levels contribute to one local history. Easy ignores that history when playing.

The opponent sometimes comments on a streak after the result. These short lines appear as text only. They count consecutive manual choices in this run. Turning off subtitles hides the lines and keeps the physical reactions.

For a quick experiment, choose Hard, start endless with **3**, and repeat the same two gestures and hand choice for a few rounds. Pause with **Esc** and press **F** to finish. Press **A** to inspect the forecasts. Try again with a different pattern. The report shows how often the AI guessed both gestures in order and how often it guessed which hand you played. A dash means there were no eligible forecasts. Even a correct prediction can lead to a draw or a loss.

## Controls

Click the on-screen controls or use the keys below.

| Action | Keys |
|---|---|
| Normal roulette | 1 or R or choose with ↑ ↓ and Enter |
| Classic, quick, endless | 4, 2, 3 or ↑ ↓ and Enter |
| Skip opening or return to menu | Space or Enter to skip, Esc to return |
| Left hand · rock, paper, scissors | Q, W, E |
| Right hand · rock, paper, scissors | I, O, P |
| Lock both, including doubles | Space or Enter |
| Play left or right | A or D, also ← or → |
| Look around, release to recenter | Click and drag the room with either mouse button |
| Turn on opponent during your roulette turn | F or click the pulse |
| Pause or resume | Esc |
| End an endless run with a summary | F while paused |
| Discard current match | X while paused, then Y to confirm or Esc to cancel |
| Replay or return to menu after play | Enter or Esc |
| Match report after play | A to open, Esc to return |
| Opponent level | D in main menu settings |
| Erase opponent memory | X in main menu settings, then Y to confirm or Esc to cancel |
| Rules | H in menu, at the ready screen or while paused |
| Skip cutscene by default | K in settings |
| 3D resolution | V in settings cycles Auto, 100%, 80%, 65% on High. Low uses 65%. |
| Settings | S in menu, at the ready screen or while paused, Esc to return |
| Music and effects levels | ← → for music, ↓ ↑ for effects, or click − and + |
| High or Low graphics | F2 in settings, menu or pause |
| Reduced Motion | M in settings |
| Opponent subtitles | C in settings |
| Quit | Esc in main menu |

Standard ends at five points and quick at three. Endless has no target or declared winner. Losing focus pauses an active match. Resume manually. Closing the window during a match opens the discard prompt. Discard returns to the menu.

## Local data and scope

The game keeps the record and settings in Godot's local user data folder under `MINUS ONE/table-v1.cfg`. There is no account or cloud save. Live matches are temporary.

The separate `opponent.mem` file stores cumulative counts and the last 256 rounds across modes. Completed matches and manually finished endless runs contribute. Discarding drops that run's learning. Random timeout decisions do not count as your habits. Automatic recovery tries the previous backup and a temporary copy if the main file is damaged. A warning in Settings indicates if memory cannot be saved. Erasing memory removes those copies and keeps your settings and roulette record.

The animated hands use licensed WebXR meshes and the masked figure is an original work in progress. The archive includes font, hand model and software notices in the licenses folder.
