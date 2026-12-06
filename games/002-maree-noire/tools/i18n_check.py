"""Translation check (docs/TECHNIQUES.md, "Langues").

Lists the player-facing literals of scripts/ that data/i18n/en.json does not
translate, and the table's keys no script or data file uses any more.
Usage (from the game folder): python tools/i18n_check.py
Exit code 1 when a key is stale (it would silently never match).
Technical strings (ids, warnings, node and material names) are skipped by
the heuristics below or listed in IGNORE.
"""
import glob
import io
import json
import re
import sys

LIT = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
IGNORE = {
    "MeshInstance3D", "TideMark", "Trawler", "Topsides", "Antifouling", "White paint", "Deck planks",
    "Galvanised steel", "Trawl net", "KERLANN\\n1868", "III", "MARÉE NOIRE", "Select", "Start",
    "door ", "rack ", "remedy ", "Ultra", "Options", "Extras", "Pause", "OPTIONS", "EXTRAS", "PAUSE",
    "Français", "English", "hors ligne",
    # Painted signs in the village (part of the place, kept in French).
    "CAFÉ DU PORT", "CONSERVERIE KERDREUX & FILS", "CANOT DE SAUVETAGE", "VILLE DE KERLANN", "Place et café", "Digue et Phare",
    # The absent sailors' names (WaxCrosses).
    "Yann Calvez", "Jeanne Le Ru", "Corentin Abgrall", "Hervé Kerdreux", "Soizic Morvan",
}
# Files whose literals are developer messages (data validation) or the
# zones' in-world signs, notices and epitaphs (*_dressing.gd, kept in French), not UI.
SKIP_FILES = ("arms_rig", "drowned.gd", "weapon_data.gd", "platform.gd", "map_area.gd", "_dressing.gd", "bug_report.gd")


def literals():
    out = {}
    for path in sorted(glob.glob("scripts/**/*.gd", recursive=True)):
        if any(name in path for name in SKIP_FILES):
            continue
        for line in io.open(path, encoding="utf-8"):
            if line.lstrip().startswith("#") or "push_warning" in line or "print(" in line:
                continue
            for text in LIT.findall(line.split(" # ")[0]):
                if text.startswith(("res://", "user://", "MAREE_")) or "/" in text and " " not in text or re.fullmatch(r"[A-Za-z0-9_:%.]+", text):
                    continue
                if text in IGNORE or not re.search(r"[A-Za-zÀ-ÿ]{3,}", text):
                    continue
                out.setdefault(text.replace("\\n", "\n").replace('\\"', '"'), path)
    return out


def main():
    table = json.load(io.open("data/i18n/en.json", encoding="utf-8"))["messages"]
    found = literals()
    corpus = "".join(io.open(p, encoding="utf-8").read() for p in glob.glob("scripts/**/*.gd", recursive=True))
    corpus = corpus + corpus.replace("\\n", "\n")
    for p in glob.glob("data/*.json"):
        corpus += json.dumps(json.load(io.open(p, encoding="utf-8")), ensure_ascii=False)
    missing = sorted((path, text) for text, path in found.items() if text not in table)
    stale = sorted(k for k in table if k not in corpus)
    for path, text in missing:
        print("untranslated  %s  %r" % (path, text[:70]))
    for key in stale:
        print("stale key     %r" % key[:70])
    print("i18n: %d keys, %d untranslated literals, %d stale keys" % (len(table), len(missing), len(stale)))
    return 1 if stale else 0


if __name__ == "__main__":
    sys.exit(main())
