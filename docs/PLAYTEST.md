# Play the single-player prototype

This is a deliberately plain development harness, not the final 3D website. It exercises the same C++ match engine that the browser will eventually use.

## Windows (MinGW g++ on PATH)

Run Play-Prototype.cmd from the repository root. It builds the executable locally without installing dependencies.

Or build manually:

    g++ -std=c++14 -I src src/match.cpp src/opponent.cpp src/single_player.cpp src/cli.cpp -o minusone_cli.exe
    .\minusone_cli.exe

For a reproducible opponent sequence on the same toolchain:

    .\minusone_cli.exe --seed 42

## Controls

- Enter two gestures (e.g. r p or s s).
- Once both pairs reveal, enter l or r to withdraw that hand.
- First to five wins; draws earn no points.
- Enter q to quit.

The timer fallback is implemented in the C++ core but the CLI does not run live countdowns. Actual timer scheduling, browser integration, graphics and persistent AI memory follow in later phases.

## Playtest as a game designer

Try at least three matches. Write down whether the rules make sense, whether the opponent feels too arbitrary, what information is missing, and what would feel tense or satisfying in the final room. Record specific observations rather than only a rating.
