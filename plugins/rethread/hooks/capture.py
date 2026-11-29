#!/usr/bin/env python3
"""The capture rules, as the save skill writes them: what a capture file in raw/ must hold.

The plugin checks one file as a Cowork session saves it, and tests/capture.sh
every file in a folder, so there is one copy of the rules, kept here because a
hook can read nothing outside its plugin.

  capture.py <dir>    prints one line per problem in that folder's capture files
  capture.py --kinds  prints every kind of source, as tests/capture.sh reads them
"""
import pathlib
import re
import sys

# The plugin's scripts/slugify is the naming rule (#121); tests/house-rules.sh
# keeps this copy the same.
SLUGIFY = pathlib.Path(__file__).resolve().parent / "slugify"
# Every kind of source the save skill has a template for, by its source: key,
# with the name prefix it writes and the keys it requires beyond title,
# captured and why.
SOURCE_KINDS = {
    "youtube-paste": ("yt-", ["url", "channel"]),
    "email": ("email-", ["from"]),
    "web-page": ("link-", ["url"]),
    "meeting-summary": ("meeting-", []),
    "file": ("file-", ["file"]),
}
NEED = {
    "cowork-conversation": (["title", "date", "project"], "note-", "date"),
    "claude-code-conversation": (["title", "date", "project"], "note-", "date"),
    "learning": (["title", "date", "from"], "learning-", "date"),
}
NEED.update((kind, (["title", "captured", "why"] + keys, prefix, "captured"))
            for kind, (prefix, keys) in SOURCE_KINDS.items())
# Each reserved prefix, and the kinds that may carry it.
RESERVED = {p: [k for k, v in NEED.items() if v[1] == p] for p in ("note-", "learning-")}
# When a source said it, where capture knew it; a transcript's is published:.
SAID = ("said", "published")
# How a source's content was got (#60). A source saved before that has no such
# line, so its absence is never a problem.
CONTENTS = ("fetched", "pasted", "none")
ISO = re.compile(r"\d{4}-\d{2}-\d{2}")


def problems(name, text, folder=None):
    """What is wrong with one file, if it is a capture file; other raw files are ignored.

    Capture is one way into raw/, not the only shape a raw file may have. The
    note- prefix is reserved for conclusions and learning- for learnings, so a
    file with either and no valid header is a problem; yt- is not, since
    headerless video notes predate capture. What a file says of others is
    checked only where its folder can be seen.
    """
    out = []
    m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
    claimed = next((p for p in RESERVED if name.startswith(p)), None)
    if not m:
        return [f"{claimed} file with no valid header"] if claimed else []
    head = {}
    for line in m.group(1).splitlines():
        k, sep, v = line.partition(":")
        if sep:
            head[k.strip()] = v.strip().strip('"')
    kind = head.get("source")
    if kind not in NEED:
        return [f"{claimed} file with source {kind!r}, not one of {RESERVED[claimed]}"] if claimed else []
    fields, prefix, date_key = NEED[kind]
    for k in fields:
        # url and why may be left empty after asking once; the key must still be there.
        if k not in head or (k not in ("url", "why") and not head[k]):
            out.append(f"missing {k}")
    import subprocess  # here, since most runs of the hook check no capture
    # A name scripts/slugify would change gets renamed on archiving.
    slug = subprocess.run(["bash", str(SLUGIFY), name], stdout=subprocess.PIPE).stdout.decode().strip()
    if slug != name:
        out.append(f"scripts/slugify would rename it to {slug}")
    elif not name.startswith(prefix):
        out.append(f"name doesn't start with {prefix}")
    elif head.get(date_key) and not ISO.fullmatch(head[date_key]):
        out.append(f"{date_key} is not YYYY-MM-DD: {head[date_key]}")
    elif head.get(date_key) and not name.endswith(f"-{head[date_key]}.md"):
        out.append(f"name doesn't end with its {date_key} date {head[date_key]}")
    if kind == "learning":
        # Its claim is dated by the source; the day the owner kept it only orders filing.
        if bool(head.get("said")) == bool(head.get("captured")):
            out.append("needs said, or captured when said isn't known, and not both")
    for k in SAID + (("captured",) if kind == "learning" else ()):
        if head.get(k) and not ISO.fullmatch(head[k]):
            out.append(f"{k} is not YYYY-MM-DD: {head[k]}")
    if kind == "file":
        # A dropped file's companion holds its why; the file itself waits beside it.
        if folder and head.get("file") and not (folder / head["file"]).exists():
            out.append(f"the file it names, {head['file']}, is not beside it")
    elif not text[m.end():].strip():
        out.append("no body")
    content = head.get("content")
    if content is not None and content not in CONTENTS:
        out.append(f"content is {content!r}, not one of {', '.join(CONTENTS)}")
    if (content == "fetched") != ("fetched" in head):
        out.append("content: fetched and a fetched: day go together")
    elif "fetched" in head and not ISO.fullmatch(head["fetched"]):
        out.append(f"fetched is not YYYY-MM-DD: {head['fetched']}")
    if content == "none" and not text[m.end():].lstrip().startswith("Content not kept: "):
        out.append("content is none, and the body doesn't open 'Content not kept: '")
    if folder and head.get("completes") and not was_saved(folder, head["completes"]):
        out.append(f"the file it completes, {head['completes']}, was never saved")
    return out


def was_saved(folder, name):
    """Whether a raw file of this name is waiting, or was archived under any name."""
    archive = folder.parent / "archive"
    index = archive / "INDEX.tsv"
    rows = index.read_text(encoding="utf-8").splitlines() if index.exists() else []
    return (folder / name).exists() or (archive / name).exists() or any(
        r.split("\t")[-1] == name for r in rows)


def main(argv):
    if argv[1:] == ["--kinds"]:
        for kind, (prefix, keys) in SOURCE_KINDS.items():
            print(f"{kind}:{prefix}:{','.join(keys)}")
        return
    folder = pathlib.Path(argv[1])
    for f in sorted(folder.glob("*.md")):
        for problem in problems(f.name, f.read_text(encoding="utf-8"), folder):
            print(f"{f.name}: {problem}")


if __name__ == "__main__":
    main(sys.argv)
