#!/usr/bin/env python3
"""The rethread plugin's second hook: tells a project still on an earlier Instructions line to paste the current one (#39).

A project's Instructions line lives in the Cowork app, where only the owner can
change it, so a release never updates it. The line before #27 read the shared
rules at /mnt/skills/plugin-files/rethread/rules/, a path only a cloud host has.
In a Cowork session whose host is the Mac, the read fails, and the session would
say the plugin isn't installed. hooks.json runs this before Read, Glob, Grep and
that session's shell, with the call's JSON on stdin. Where a call names that
path, it refuses it with exit 2 and a reason on stderr that says the plugin is
installed and gives the owner the current line to paste. Everywhere else, and on
any crash, it lets the call go ahead, saying nothing.
"""
import json
import os
import re
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.realpath(__file__))
sys.path.insert(0, HERE)

ROOT = os.path.join(HERE, os.pardir)
RECIPE = os.path.join(ROOT, "rules", "prompts", "adding-a-project.md")
# The plugin's names, now and before the rename (#6), as the earlier lines named its folder on a cloud host.
# These are the plugin's names, not a rethread folder's, so hooks/brain-names isn't where they come from.
EARLIER = re.compile(r"/mnt/skills/plugin-files/(?:rethread|second-brain)/rules(?![\w.-])")


def current():
    """The current Instructions line: the first blockquote after **Instructions:** in step 4 of the recipe, its one copy."""
    try:
        with open(RECIPE, encoding="utf-8") as f:
            lines = f.read().splitlines()
    except OSError:
        return None
    seen = False
    for line in lines:
        seen = seen or "**Instructions:**" in line
        if seen and line.strip().startswith("> "):
            return line.strip()[2:].strip() or None
    return None


def reason(path):
    """What the session is to tell the owner: it alone sees which named the path, its project's Instructions or INSTRUCTIONS.md."""
    with open(os.path.join(ROOT, ".claude-plugin", "plugin.json"), encoding="utf-8") as f:
        version = json.load(f)["version"]
    line = current()
    given = (f"this line (Markdown formatting, quote style and spacing aside):\n\n> {line}\n\n" if line else
             "the line in step 4 of the plugin's rules/prompts/adding-a-project.md (formatting aside). ")
    paste = ("paste this line in their place, then start a new session" if line else
             "paste that line in their place, then start a new session")
    return (f"Refused by the rethread plugin {version}, so the plugin is installed. {path} is where only a cloud host "
            "kept the plugin's rules, and this session's host is the Mac. In this reply, before answering what the "
            f"owner asked, tell the owner one of these. If this project's Instructions aren't {given}"
            "tell the owner that this project's Instructions are out of date, and that the fix is to open the project "
            f"in the Cowork app, select all of its Instructions, and {paste}; give them the line, ready to paste. If "
            "they are that line, the path came from this project's own INSTRUCTIONS.md: tell the owner that it names "
            "a place for the shared rules the plugin no longer uses, and that the fix is step 9's check in the "
            "plugin's rules/prompts/adding-a-project.md. Either way, don't say the rethread plugin isn't installed. "
            "Then use the rethread plugin's `read-first` skill now, follow it, and answer the owner's request.")


def main(call):
    # Imported here, so a broken house_rules.py lets the call go ahead too; its judging modules load only when it judges.
    from house_rules import hosted, strings
    if not hosted():
        return 0
    call = json.loads(call)
    given = call.get("tool_input") if isinstance(call, dict) else None
    if not isinstance(given, dict):
        return 0
    for s in strings(given):
        found = EARLIER.search(s)
        if found:
            print(reason(found.group(0)), file=sys.stderr)
            return 2
    return 0


if __name__ == "__main__":
    try:
        status = main(sys.stdin.buffer.read().decode("utf-8"))
    except Exception as e:
        print(f"The rethread plugin's Instructions check broke, and let the call go ahead: {type(e).__name__}: {e}",
              file=sys.stderr)
        status = 0  # a check that breaks must never stop a session
    sys.exit(status)
