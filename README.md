# MINUS ONE

*Two hands. One choice. It remembers.*

[Play MINUS ONE on GitHub Pages](https://voltrezzz.github.io/rps-minus-one/) · [Web build instructions](docs/WEB.md)

To play a friend, choose **Multiplayer**, enter a name and create a room. Share the six-character code so your friend can join on the same page. Keep the host tab open. [Multiplayer guide](docs/MULTIPLAYER.md)

Choose **Normal** for roulette, **H** for the four illustrated rules and click to start. Settings includes cutscene skip and 3D resolution. Selection is private until reveal. The timer preserves your choices and randomizes empty hands.

The offline Godot 4.7 prototype runs the C++ game through a GDExtension. Press **R** for Russian roulette. A lost round advances only the loser's cylinder. A normal blank allows play to continue. Click the pulsing ring or press **F** during your 2.5-second turn to risk an alternate ending. A redirected blank ends the run. Both hands are animated and the record and settings are saved locally. This mode includes simulated self-directed gunfire and a blood overlay. Classic first-to-five, first-to-three and endless modes remain available without gunplay. Press **S** then **D** at the main menu to choose Easy, Medium, Hard or Expert. The opponent remembers completed runs locally. Press **A** after a match to inspect its predictions.

The skippable opening introduces the room before the first decision. Play with spatial effects and music, or turn them down independently. Press **C** in Settings to toggle the opponent’s text reactions.

- [Play the Linux prototype and learn the controls](docs/PROTOTYPE.md)
- [Build and test the native integration](docs/GODOT.md)
- [Compare the four opponents across six scripted play styles](docs/BENCHMARKS.md)
- [Play the C++ development prototype](docs/PLAYTEST.md)
- [Open the separate browser branch](https://github.com/Voltrezzz/rps-minus-one/tree/engine-foundation)
- [Review the implementation plan](IMPLEMENTATION_PLAN.md)

## Original CLI archive

The following instructions describe the original `main.cpp` win-streak game. Its score resets on a loss.

A twisted Rock-Paper-Scissors inspired by **Squid Game Season 2** — where **draws don’t save you**, and every round feels like a risk. Made from scratch with instinct, not tutorials.

---

## 🕹️ Gameplay

- You and the computer both get **two hands** (R, P, S).
- Computer reveals its hands first.
- You pick either Hand 1 or Hand 2.
- Computer randomly picks one of its own.
- If you win ➜ score +1.  
  If you lose ➜ score resets to **0**.  
  If draw ➜ survive, but with tension.

> Final score shown when you quit.

---

## 🎯 Features

- Dual-hand selection mechanic  
- Inspired by **Squid Game’s “Minus One”** round  
- Win streak = tension  
- Draws allowed (but unpredictable)  
- Clean CLI interface with minimal STL  
- Fully written in C++ (no copy-paste nonsense)
  
---

## ⚙️ Sample Output

ROCK PAPER SCISSORS MINUS ONE
*****************************

Your Choices Are: r, p
Computer Choices Are: p, s

Choose which hand to play (1 or 2): 1
You chose: r
Computer chose: s
You Win!

Score: 1 

---

## 🤔 Why I Made This

While most people build RPS by copying books or tutorials, I built this from scratch based on instinct — to explore tension-based game logic and make a Command Line Interface game that's actually fun.
Inspired by Squid Game’s psychological twists.

---

## 💡 Credit

Made by a 17 y/o SDE aspirant who doesn’t copy paste book exercises. Built on pure idea.

---

## 🛠️ Build & Run

```bash
g++ main.cpp -o rps-minus-one
./rps-minus-one
```
