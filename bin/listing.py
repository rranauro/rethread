"""The plugins the marketplace lists: Rethread's and each add-on (#5).

    import listing
    listing.plugins(top)   # [(name, folder relative to top)], Rethread's first

Everything that acts on "the plugin" acts on each one this gives: the release
(bin/release), the check on what ships (bin/leaks.py), the version checks a PR
runs, and the drift report (bin/skills.py). Adding an add-on is its folder under
add-ons/ and its line in .claude-plugin/marketplace.json, and nothing else.

A repository with no listing, such as a test's throwaway, has Rethread's alone.
"""
import json
import pathlib

RETHREAD = "rethread"
RETHREAD_FOLDER = "plugins/rethread"
LISTING = ".claude-plugin/marketplace.json"
DEFAULT = [(RETHREAD, RETHREAD_FOLDER)]


def plugins(top):
    """[(name, folder)] for each plugin the listing names, Rethread's first."""
    file = pathlib.Path(top, LISTING)
    if not file.is_file():
        return list(DEFAULT)
    listed = json.loads(file.read_text(encoding="utf-8")).get("plugins") or []
    found = []
    for p in listed:
        if not isinstance(p.get("source"), str):
            continue  # not a folder in this repository
        if not isinstance(p.get("name"), str) or not p["name"]:
            raise ValueError(f"{LISTING} lists {p['source']} with no name, so nothing can tell its copies apart")
        found.append((p["name"], str(pathlib.PurePosixPath(p["source"].removeprefix("./")))))
    return sorted(found, key=lambda p: p[0] != RETHREAD)


def add_ons(top):
    """The listed plugins other than Rethread's."""
    return [p for p in plugins(top) if p[0] != RETHREAD]
