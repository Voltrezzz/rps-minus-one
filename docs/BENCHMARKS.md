# MINUS ONE · Opponent benchmark

Hard recognized a repeating three-pair cycle on **95.6%** of turns from a cold start and **99.0%** with prior experience. Medium recognized **11.5%** from cold. The three pairs appeared equally often, so frequency alone missed the sequence. On uniformly random play, Hard's cold forecasts were **11.9%** for the ordered pair and **50.0%** for withdrawal, close to the chance rates of 1/9 and 1/2.

Prediction and winning measure different skills. Even when the opening pair is unpredictable, both hands become public before withdrawal. Against two rocks a player holding paper can secure a win. Hard won 51.2% of rounds against the uniform script from cold. Expert won 47.0%. Expert hedges against unfavorable replies and can miss opportunities against simple scripts. These trials establish differences between policies on fixed scripts. They cannot rank difficulty for people.

## Reproduce

From the repository root with CMake, GCC and Python 3 installed, run

```sh
cmake -S . -B build/bench5 -DCMAKE_BUILD_TYPE=Release
cmake --build build/bench5 --target minusone_benchmark --parallel 4
./build/bench5/minusone_benchmark >build/benchmark.csv
python3 tools/report.py <build/benchmark.csv
cmp build/benchmark.csv docs/benchmark.csv
```

Two runs on Linux x86-64 with GCC 14.2 and libstdc++ produced identical [raw counts](benchmark.csv). Other standard libraries may implement random distributions differently. The CSV has 768 rows. Each row combines one measured block and eight independent matches for the same policy, starting memory and scripted player seed.

## Method

- Every table row pools 16 seeds × 96 rounds of endless play and separately 16 × 8 first-to-five matches. In total this is 73,728 scored rounds plus 6,144 matches. There are no timers, roulette, or automatic decisions in this experiment.
- Cold starts use empty memory. Warm starts load a copy of 96 previous rounds against Easy, using a separate random stream and the same script and habit. Each block and each match starts from its own copy. Learning continues after every observed round. Training never contributes to reported counts.
- For seed s from 1 through 16, training uses player seed s and policy seed s+6000. Scored blocks use s+2000 and s+4000. Match t from 0 through 7 uses s+100t+12000 and 100s+t+8000. The deterministic starting gesture uses (player seed modulo 100) modulo 3. Conditional histories can diverge as play develops.
- W, D and L give the AI's round win, draw and loss percentages. W SD gives the sample standard deviation of block win rates in percentage points. Match W counts whole matches won. Percentages are rounded independently.
- Pair requires both gestures in order before reveal. Side requires the correct withdrawn side after reveal and before the human commits, including on duplicates. Coverage is 1,536 of 1,536 for each adaptive policy per row. Easy makes no forecasts, shown as a dash. Each forecast is scored against a later observation. Ties use a separate random stream.

| Script | Human decisions |
|---|---|
| uniform | Choose an ordered pair and withdrawal independently and uniformly. |
| repeat | Always select the same double, withdraw randomly. |
| cycle | Cycle through all three doubles, withdraw randomly. |
| side | Choose a uniform left gesture and its counter on the right. Always withdraw right. |
| conditional | Start randomly. Then counter the AI's previous left gesture, put the next counter on the right and withdraw left after a human win or right otherwise. |
| switch | Repeat a double for 48 rounds, then switch to the next double. Withdraw randomly. Short matches usually end before the switch. Use the block results to assess adaptation. |

## Cold start

| Script | AI | W % | D % | L % | W SD | Pair % | Side % | Match W % |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| uniform | Easy | 32.3 | 35.4 | 32.3 | 4.5 | — | — | 44.5 |
| uniform | Medium | 46.5 | 32.7 | 20.8 | 5.0 | 10.5 | 50.4 | 96.1 |
| uniform | Hard | 51.2 | 33.9 | 14.8 | 4.2 | 11.9 | 50.0 | 98.4 |
| uniform | Expert | 47.0 | 37.3 | 15.7 | 4.1 | 11.7 | 49.4 | 96.1 |
| repeat | Easy | 34.0 | 32.0 | 34.0 | 3.7 | — | — | 51.6 |
| repeat | Medium | 94.0 | 3.7 | 2.3 | 1.7 | 99.2 | 50.4 | 100.0 |
| repeat | Hard | 93.4 | 4.8 | 1.8 | 2.6 | 99.2 | 48.6 | 100.0 |
| repeat | Expert | 93.4 | 4.8 | 1.8 | 2.6 | 99.2 | 48.6 | 100.0 |
| cycle | Easy | 34.6 | 32.1 | 33.3 | 5.6 | — | — | 54.7 |
| cycle | Medium | 40.3 | 49.1 | 10.6 | 5.5 | 11.5 | 50.4 | 99.2 |
| cycle | Hard | 91.3 | 7.0 | 1.6 | 1.9 | 95.6 | 47.9 | 100.0 |
| cycle | Expert | 91.3 | 7.0 | 1.6 | 1.9 | 95.6 | 47.9 | 100.0 |
| side | Easy | 33.0 | 32.7 | 34.3 | 5.3 | — | — | 52.3 |
| side | Medium | 54.8 | 32.6 | 12.6 | 5.8 | 32.8 | 99.5 | 97.7 |
| side | Hard | 63.2 | 32.7 | 4.1 | 6.1 | 31.6 | 99.5 | 100.0 |
| side | Expert | 61.8 | 30.6 | 7.6 | 5.7 | 31.4 | 99.5 | 99.2 |
| conditional | Easy | 32.9 | 34.3 | 32.8 | 6.6 | — | — | 51.6 |
| conditional | Medium | 43.6 | 30.6 | 25.8 | 7.2 | 32.7 | 73.2 | 72.7 |
| conditional | Hard | 67.9 | 25.4 | 6.7 | 3.9 | 53.3 | 91.5 | 89.8 |
| conditional | Expert | 61.9 | 26.8 | 11.3 | 7.8 | 50.9 | 87.8 | 89.8 |
| switch | Easy | 33.8 | 32.6 | 33.6 | 6.4 | — | — | 51.6 |
| switch | Medium | 64.8 | 32.8 | 2.3 | 3.3 | 49.2 | 50.4 | 100.0 |
| switch | Hard | 91.2 | 6.8 | 2.0 | 2.7 | 93.2 | 49.4 | 100.0 |
| switch | Expert | 91.2 | 6.8 | 2.0 | 2.7 | 93.2 | 49.4 | 100.0 |

## Warm start

| Script | AI | W % | D % | L % | W SD | Pair % | Side % | Match W % |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| uniform | Easy | 32.3 | 35.4 | 32.3 | 4.5 | — | — | 44.5 |
| uniform | Medium | 48.6 | 32.6 | 18.8 | 5.5 | 10.9 | 49.8 | 89.1 |
| uniform | Hard | 51.1 | 34.2 | 14.6 | 4.7 | 11.8 | 47.7 | 98.4 |
| uniform | Expert | 43.4 | 38.6 | 18.0 | 4.4 | 11.5 | 48.5 | 93.8 |
| repeat | Easy | 34.0 | 32.0 | 34.0 | 3.7 | — | — | 51.6 |
| repeat | Medium | 94.5 | 3.3 | 2.2 | 1.6 | 100.0 | 49.8 | 100.0 |
| repeat | Hard | 93.9 | 4.4 | 1.7 | 2.6 | 100.0 | 48.9 | 100.0 |
| repeat | Expert | 93.9 | 4.4 | 1.7 | 2.6 | 100.0 | 48.9 | 100.0 |
| cycle | Easy | 34.6 | 32.1 | 33.3 | 5.6 | — | — | 54.7 |
| cycle | Medium | 40.3 | 49.1 | 10.6 | 5.5 | 11.9 | 49.8 | 99.2 |
| cycle | Hard | 93.4 | 4.8 | 1.8 | 2.4 | 99.0 | 49.2 | 100.0 |
| cycle | Expert | 93.4 | 4.8 | 1.8 | 2.4 | 99.0 | 49.2 | 100.0 |
| side | Easy | 33.0 | 32.7 | 34.3 | 5.3 | — | — | 52.3 |
| side | Medium | 53.8 | 33.7 | 12.5 | 3.4 | 32.9 | 100.0 | 98.4 |
| side | Hard | 62.3 | 33.9 | 3.8 | 7.1 | 32.4 | 100.0 | 100.0 |
| side | Expert | 60.5 | 33.1 | 6.4 | 6.8 | 32.1 | 100.0 | 100.0 |
| conditional | Easy | 32.9 | 34.3 | 32.8 | 6.6 | — | — | 51.6 |
| conditional | Medium | 45.1 | 29.4 | 25.6 | 4.9 | 35.4 | 74.2 | 75.0 |
| conditional | Hard | 71.9 | 23.5 | 4.6 | 5.4 | 60.7 | 94.9 | 98.4 |
| conditional | Expert | 60.4 | 25.6 | 14.1 | 8.3 | 60.0 | 85.6 | 94.5 |
| switch | Easy | 33.8 | 32.6 | 33.6 | 6.4 | — | — | 51.6 |
| switch | Medium | 65.0 | 32.6 | 2.3 | 3.5 | 49.7 | 49.8 | 100.0 |
| switch | Hard | 92.4 | 5.0 | 2.5 | 3.1 | 97.3 | 50.4 | 100.0 |
| switch | Expert | 92.4 | 5.0 | 2.5 | 3.1 | 97.3 | 50.4 | 100.0 |

