"""Summarize the benchmark CSV on stdin without third-party packages."""
import csv
import statistics
import sys
from collections import defaultdict

groups = defaultdict(list)
for row in csv.DictReader(sys.stdin):
    groups[(row["player"], row["profile"], row["difficulty"])].append(row)
if len(groups) != 48:
    raise ValueError("Expected six scripts, two starting profiles and four difficulties")
for profile in ("cold", "warm"):
    print("##", profile.title(), "start\n")
    print("| Script | AI | W % | D % | L % | W SD | Pair % | Side % | Match W % |")
    print("|---|---|---:|---:|---:|---:|---:|---:|---:|")
    for (script, start, level), rows in groups.items():
        if start != profile:
            continue
        if sorted(int(r["seed"]) for r in rows) != list(range(1, 17)):
            raise ValueError("Missing or duplicate seed")

        def rate(key, count="rounds"):
            n = sum(int(r[count]) for r in rows)
            return f"{100*sum(int(r[key]) for r in rows)/n:.1f}" if n else "—"

        for r in rows:
            assert int(r["rounds"]) == 96 == sum(int(r[k]) for k in ["ai_wins", "draws", "losses"])
            assert int(r["pair_trials"]) == int(r["side_trials"]) == (0 if level == "Easy" else 96)
            assert int(r["matches"]) == 8
        sd = statistics.stdev(100 * int(r["ai_wins"])/96 for r in rows)
        print("|", " | ".join([script, level, rate("ai_wins"), rate("draws"), rate("losses"),
                               f"{sd:.1f}", rate("pair_hits","pair_trials"),
                               rate("side_hits","side_trials"), rate("match_wins","matches")]), "|")
    print()
