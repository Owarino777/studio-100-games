"""Sum up MAREE NOIRE play sessions (Telemetry, user://telemetry/*.jsonl).

Usage (from the game folder):
  python tools/telemetry_report.py                      # this computer's dev runs
  python tools/telemetry_report.py path/to/folder ...   # sessions sent by testers

Where sessions are kept: the dev runs (tools/MareeNoire.ps1 -Action Run) in
tools/.local/godot/4.7.2/editor_data/runtime-user/Godot/app_userdata/MARÉE NOIRE/telemetry/, an exported
build in %APPDATA%/Godot/app_userdata/MAREE NOIRE/telemetry/ (Windows).
Prints Markdown: sessions and builds, how far nights go, where and when
players die, what they buy and when, frame times per quality preset, and
sessions that did not close cleanly (crash or killed).
"""
import collections
import glob
import json
import os
import statistics
import sys

DEFAULT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                       "..", "..", "tools", ".local", "godot", "4.7.2", "editor_data", "runtime-user",
                       "Godot", "app_userdata", "MARÉE NOIRE", "telemetry")


def sessions(folders):
    for folder in folders:
        for path in sorted(glob.glob(os.path.join(folder, "session_*.jsonl"))):
            events = []
            with open(path, encoding="utf-8") as f:
                for line in f:
                    line = line.strip()
                    if not line:
                        continue
                    try:
                        events.append(json.loads(line))
                    except json.JSONDecodeError:
                        continue
            if events:
                yield os.path.basename(path), events


def main(argv):
    sys.stdout.reconfigure(encoding="utf-8")
    folders = argv[1:] or [os.path.normpath(DEFAULT)]
    builds = collections.Counter()
    rounds = []
    deaths = collections.Counter()
    death_rounds = []
    buys = collections.defaultdict(list)
    perf = collections.defaultdict(list)
    unclean = 0
    stuck = collections.Counter()
    count = 0
    for _name, events in sessions(folders):
        count += 1
        quality = "?"
        best = 0
        for e in events:
            kind = e.get("event")
            if kind == "session":
                build = e.get("build", {})
                builds["%s (%s)" % (build.get("version", "?"), build.get("commit", "?"))] += 1
                quality = e.get("quality", "?")
            elif kind == "round":
                best = max(best, int(e.get("round", 0)))
            elif kind == "death":
                deaths[e.get("zone", "?")] += 1
                death_rounds.append(int(e.get("round", 0)))
            elif kind == "spend":
                buys[e.get("for", "?")].append(int(e.get("round", 0)))
            elif kind == "perf":
                perf[quality].append((float(e.get("avg_ms", 0)), float(e.get("p99_ms", 0))))
            elif kind == "stuck":
                # Rounded to 2 m: the same corner counts once per place.
                stuck["%s (%d, %d)" % (e.get("zone", "?"), round(float(e.get("x", 0)) / 2) * 2, round(float(e.get("z", 0)) / 2) * 2)] += 1
            elif kind == "previous_session_unclean":
                unclean += 1
        rounds.append(best)
    print("# MARÉE NOIRE : synthèse des sessions\n")
    if not count:
        print("Aucune session trouvée dans : " + ", ".join(folders))
        return 0
    print("- Sessions : %d ; fermées anormalement (plantage ou arrêt forcé) : %d" % (count, unclean))
    print("- Versions : " + ", ".join("%s × %d" % b for b in builds.most_common()))
    played = [r for r in rounds if r > 0]
    if played:
        print("- Manche atteinte : médiane %s, meilleure %d" % (statistics.median(played), max(played)))
    print("\n## Morts par zone\n")
    for zone, n in deaths.most_common():
        print("- %s : %d" % (zone, n))
    if death_rounds:
        print("\nManche de la mort : médiane %s" % statistics.median(death_rounds))
    print("\n## Noyés bloqués (zone, position arrondie à 2 m)\n")
    for place, n in stuck.most_common(15):
        print("- %s : %d" % (place, n))
    print("\n## Achats (nombre, manche médiane)\n")
    for what, at in sorted(buys.items(), key=lambda kv: -len(kv[1])):
        print("- %s : %d, manche %s" % (what, len(at), statistics.median(at)))
    print("\n## Images par seconde (par préréglage)\n")
    for quality, rows in perf.items():
        avg = statistics.mean(r[0] for r in rows)
        p99 = max(r[1] for r in rows)
        print("- %s : %.2f ms en moyenne (%.0f i/s), 1 %% le plus lent ≤ %.1f ms, sur %d manches" % (quality, avg, 1000.0 / max(avg, 0.01), p99, len(rows)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
