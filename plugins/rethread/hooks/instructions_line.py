#!/usr/bin/env python3
"""The rethread plugin's second hook: tells a project still on an earlier Instructions line to paste the current one (#39).

A project's Instructions line lives in the Cowork app, where only the owner can
change it, so a release never updates it. The line before #27 read the shared
rules at /mnt/skills/plugin-files/rethread/rules/, a path only a cloud host has.
In a Cowork session whose host is the Mac, the read fails, and the session would
say the plugin isn't installed. hooks.json runs this before Read, Glob, Grep and
that session's shell, with the call's JSON on stdin. Where a call would open
that path, it refuses it with exit 2 and a reason on stderr that says the plugin
is installed and gives the owner the current line to paste. A call that only
names it, as a pattern to search for or text to print or commit, opens nothing
there and goes ahead. Everywhere else, on a command the shell couldn't read
either, and on any crash, it lets the call go ahead, saying nothing.
"""
import json
import os
import posixpath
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


# What each tool would open: a Glob's pattern may be an absolute path, a Grep's pattern is only text to find.
OPENS = {"Read": ("file_path",), "Glob": ("path", "pattern"), "Grep": ("path",)}
SHELL = "mcp__workspace__bash"
DATA = {"echo", "printf", ":"}  # what they are given is text, not a file
HEREDOCS = ("<<", "<<-", "<<<")
GREPS = {"grep", "egrep", "fgrep", "zgrep", "rg"}
# For each search program, its options that take a value: short letters, and long names.
_GREP_LONG = {"--regexp", "--file", "--max-count", "--after-context", "--before-context", "--context"}
VALUED = {
    "grep": ("efmABCdD", _GREP_LONG | {"--directories", "--devices", "--include", "--exclude", "--exclude-dir",
                                       "--exclude-from", "--label", "--binary-files", "--group-separator"}),
    "rg": ("efmABCgtTEjMdr", _GREP_LONG | {"--glob", "--iglob", "--type", "--type-not", "--type-add", "--type-clear",
                                           "--encoding", "--threads", "--max-columns", "--max-depth", "--max-filesize",
                                           "--replace", "--pre", "--pre-glob", "--sort", "--sortr", "--colors",
                                           "--path-separator", "--context-separator", "--field-match-separator",
                                           "--engine", "--ignore-file", "--dfa-size-limit", "--regex-size-limit"}),
    "git grep": ("efmABC", _GREP_LONG | {"--max-depth", "--threads"}),
}
GIT_VALUED = ("-C", "-c", "--git-dir", "--work-tree")
# git's verbs that take a message, and their short options that take a value.
MESSAGES = {"commit": "mCcFt", "tag": "mFu", "merge": "mFsX", "notes": "mFCc", "stash": "m"}


def patterns(args, short, long):
    """Where a search program's patterns are in its args: each -e value, or, with no -e or -f, its first operand."""
    given, files, first, n = [], False, None, 0
    while n < len(args):
        a = args[n]
        if a == "--":
            first = n + 1 if first is None and n + 1 < len(args) else first
            break
        if a.startswith("--"):
            name, eq, _ = a.partition("=")
            apart = name in long and not eq
            if name == "--regexp":
                given.append(n + 1 if apart else n)
            files = files or name == "--file"
            n += 2 if apart else 1
        elif a.startswith("-") and a != "-":
            n += 1
            for i, c in enumerate(a[1:], 1):
                if c in short:
                    if c == "e":
                        given.append(n - 1 if i < len(a) - 1 else n)
                    files = files or c == "f"
                    n += 0 if i < len(a) - 1 else 1  # its value is the rest of this arg, or the next one
                    break
        else:
            first = n if first is None else first
            n += 1
    return set(given) if given else set() if files or first is None else {first}


def messages(args, short):
    """Where a git verb's -m/--message values are in its args."""
    out, n = set(), 0
    while n < len(args):
        a = args[n]
        if a == "--":
            break
        n += 1
        if a == "--message":
            out.add(n)
            n += 1
        elif a.startswith("--message="):
            out.add(n - 1)
        elif a.startswith("-") and not a.startswith("--"):
            for i, c in enumerate(a[1:], 1):
                if c in short:
                    if c == "m":
                        out.add(n - 1 if i < len(a) - 1 else n)
                    n += 0 if i < len(a) - 1 else 1
                    break
    return out


def opened(cmds, shell, reading, out):
    """Add to out the text of each word a shell command may open: the arguments and redirects that aren't data."""
    for cmd in cmds:
        for w in cmd.words + [w for _, w in cmd.redirects if w is not None]:
            for kind, value in w.parts:
                if kind == "sub":
                    opened(value, shell, reading, out)
        if cmd.mark:
            continue
        out += [w.text for op, w in cmd.redirects if w is not None and op not in HEREDOCS]
        words = [w.text for w in cmd.words]
        while words and re.match(r"[A-Za-z_]\w*\+?=", words[0]):
            out.append(words.pop(0).partition("=")[2])  # a value set here may be opened later, as $NAME
        while words and posixpath.basename(words[0]) in reading.WRAPPERS:
            words = reading.unwrap(words)
        if not words:
            continue
        name, args = posixpath.basename(words[0]), words[1:]
        data = set()
        if name in DATA:
            data = set(range(len(args)))
        elif name in GREPS and not (name == "rg" and "--files" in args):  # rg --files searches for no pattern
            data = patterns(args, *VALUED["rg" if name == "rg" else "grep"])
        elif name == "git":
            rest = reading.skip(args, GIT_VALUED)
            at = len(args) - len(rest)
            if rest[:1] == ["grep"]:
                data = {at + 1 + i for i in patterns(rest[1:], *VALUED["git grep"])}
            elif rest and rest[0] in MESSAGES:
                data = {at + 1 + i for i in messages(rest[1:], MESSAGES[rest[0]])}
        elif name in reading.SHELLS:
            for op, w in cmd.redirects:  # a script given on its input
                if op in HEREDOCS and w is not None:
                    opened(shell.commands(w.text), shell, reading, out)
            for i, a in enumerate(args):
                if re.fullmatch(r"-[a-zA-Z]*c", a):
                    if i + 1 < len(args):
                        opened(shell.commands(args[i + 1]), shell, reading, out)
                        data = {i + 1}
                    break
        out += [words[0]] + [a for i, a in enumerate(args) if i not in data]
    return out


def main(call):
    # Imported here, so a broken module lets the call go ahead too; its judging modules load only when it judges.
    from house_rules import hosted
    if not hosted():
        return 0
    call = json.loads(call)
    given = call.get("tool_input") if isinstance(call, dict) else None
    if not isinstance(given, dict):
        return 0
    tool = call.get("tool_name")
    if tool == SHELL:
        import reading
        import shell
        command = given.get("command")
        if not isinstance(command, str):
            return 0
        try:
            texts = opened(shell.commands(command), shell, reading, [])
        except shell.Unreadable:
            return 0  # a command the shell couldn't run either opens nothing
    else:
        texts = [given.get(k) for k in OPENS.get(tool, ())]
    for s in texts:
        found = EARLIER.search(s) if isinstance(s, str) else None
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
