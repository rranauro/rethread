#!/usr/bin/env python3
"""The house rules, the rethread plugin's hook: refuses what a curator may not do to the rethread folder.

hooks.json runs it before and after each of Cowork's tools for the Mac, the shell
of a Cowork session whose host is the Mac, and Claude Code's Bash, Write, Edit
and NotebookEdit, with the call's JSON on stdin. In Claude Code it judges only a
session the curate skill marked as a project's curator (#171), or a Cowork
session whose host is the Mac, as Claude Code says it is (#24): every other one,
the maintainer's included, is let through before anything is judged, and pays
for no more than reading its state. Exit 2
with a reason on stderr refuses a call before it runs, and tells the session
something after it; every other outcome, a crash included, lets the call go
ahead, so a broken guard never stops a session.

  HOUSE_RULES_STATE   keep what is remembered of a session here (the tests use it)
  HOUSE_RULES_NOW     the time, in seconds (the tests use it)
"""
import json
import os
import posixpath
import re
import sys
import time

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.realpath(__file__))
sys.path.insert(0, HERE)
brain = capture = Reading = None


def judging():
    """The modules that judge a call, imported only once one is to be judged."""
    global brain, capture, Reading
    import brain  # noqa: E402
    sys.path.append(str(brain.SHIPPED))  # the capture rules are the plugin's scripts' (#14), shadowing nothing
    import capture  # noqa: E402
    from reading import Reading  # noqa: E402


PREFIX = "mcp__remote-devices__"
# The shell of a Cowork session whose host is the Mac: Claude Code on the Mac, with only its shell in a VM (#24).
WORKSPACE = "mcp__workspace__bash"
LAPSES = 30 * 60  # as scripts/filing's own lock does
REMOVES = {"delete", "remove", "move", "rename"}
CHANGES = REMOVES | {"write", "edit", "commit", "create", "put", "save"}
SHELLS = {"device_bash", "Bash"}
# Claude Code's tools that change a file, and where each is given it.
FILES = {"Write": "file_path", "Edit": "file_path", "MultiEdit": "file_path", "NotebookEdit": "notebook_path"}
# The call curate makes once a session is a project's curator (#171): a shell
# command that does nothing, alone in its call.
MARK = re.compile(r"[ \t]*:[ \t]+rethread[ \t]+curator(?:[ \t]+[^\n;&|<>`$()]*)?[ \t]*\n?")
UNKEPT = ("The house rules (the rethread plugin) couldn't remember that this session is a project's "
          "curator, so they won't guard it: back up before a change they would have checked, as AGENTS.md says "
          "(For the curator).")


def hosted():
    """Whether this is a Cowork session whose host is the Mac, as Claude Code says in the environment its hooks inherit.

    Claude Code's own test for it is this pair (#24), so every other Claude Code session is left as it was.
    """
    return (os.environ.get("CLAUDE_CODE_ENTRYPOINT") == "local-agent"
            and os.environ.get("CLAUDE_CODE_IS_COWORK", "").strip().lower() in ("1", "true", "yes", "on"))


class Session:
    """What is remembered of a session: whether curate marked it, when it took the filing lock, and what it was told."""

    def __init__(self, sid):
        name = re.sub(r"[^A-Za-z0-9_-]", "_", sid or "session")[:80]
        self.now = float(os.environ.get("HOUSE_RULES_NOW") or time.time())
        own = os.environ.get("HOUSE_RULES_STATE")
        folders = [own] if own else [os.environ.get("CLAUDE_PLUGIN_DATA"), os.path.expanduser("~/.rethread-house-rules"),
                                     os.path.join(os.environ.get("TMPDIR", "/tmp"), "rethread-house-rules")]
        self.files = [os.path.join(f, name + ".json") for f in folders if f]
        self.data = {}
        for f in self.files:
            try:
                with open(f, encoding="utf-8") as fh:
                    self.data = json.load(fh)
                break
            except (OSError, ValueError):
                continue

    @property
    def filing(self):
        return self.now - self.data.get("locked", float("-inf")) < LAPSES

    def save(self):
        """Whether it could be kept anywhere."""
        for f in self.files:
            try:
                os.makedirs(os.path.dirname(f), exist_ok=True)
                # Written aside and renamed into place, so a hook reading it at the same moment never sees half
                # of it, and takes a marked session for an unmarked one.
                part = f"{f}.{os.getpid()}"
                with open(part, "w", encoding="utf-8") as fh:
                    json.dump(self.data, fh)
                os.replace(part, f)
                return True
            except OSError:
                continue
        return False


def refusal(reasons):
    with open(os.path.join(HERE, os.pardir, ".claude-plugin", "plugin.json"), encoding="utf-8") as f:
        version = json.load(f)["version"]
    return f"Refused by the house rules (the rethread plugin {version}): " + " Also: ".join(reasons)


def strings(value):
    if isinstance(value, str):
        return [value]
    items = value.values() if isinstance(value, dict) else value if isinstance(value, list) else []
    return [s for v in items for s in strings(v)]


def captures(read, session):
    """What is wrong with the captures a command would write, the first time it is sent."""
    found = []
    for path, text in read.creations:
        name = posixpath.basename(path)
        if text is None or brain.UNKNOWN in path or not name.endswith(".md"):
            continue
        told = session.data.setdefault("told", [])
        wrong = capture.problems(name, text)
        if wrong and name not in told:
            told.append(name)
            found.append(f"raw/{name} breaks the capture rules (the save skill): {'; '.join(wrong)}. Nothing was written. "
                         "Fix it and save it again; sent again as it is, it will be let through.")
    # With nowhere to remember it was told, it would be stopped for good.
    return found if found and session.save() else []


def copied(given):
    """The paths in scripts/ that Cowork's copy to the Mac fills with the plugin's own bytes (#125).

    What it copies is staged in the session's cloud, where the hook runs, so it
    can be read and compared before it lands.
    """
    out, wrong = set(), set()
    for f in given.get("files") or []:
        if not isinstance(f, dict) or not all(isinstance(f.get(k), str) for k in ("stagedPath", "devicePath")):
            continue
        name = brain.copy_name(f["devicePath"], (brain.HOME,))
        if not name:
            continue
        try:
            with open(f["stagedPath"], "rb") as fh:
                data = fh.read()
        except OSError:
            data = None
        (out if data is not None and brain.shipped(name, data) else wrong).add(f["devicePath"])
    return out - wrong  # one file that isn't the plugin's makes the path's copy unknown


def judged(op, paths, cwds, filing):
    """Why each path can't have op done to it, once each, in order."""
    reasons = []
    for path in paths:
        for zone in sorted(brain.zones(path, cwds)):
            why = brain.why_not(op, zone, filing)
            if why and why not in reasons:
                reasons.append(why)
    return reasons


def written(tool, given, cwds):
    """The file a Claude Code tool changes, unless it is a Write of the plugin's own script into scripts/."""
    path, content = given.get(FILES[tool]), given.get("content")
    if not isinstance(path, str):
        return []
    name = brain.copy_name(path, cwds)
    if tool == "Write" and name and isinstance(content, str) and brain.shipped(name, content.encode("utf-8")):
        return []
    return [path]


def before(tool, given, session, cwds, local=False):
    if tool in SHELLS:
        read = Reading(str(given.get("command") or ""), session.filing, cwds, local)
        return read.refusals or captures(read, session)
    # Whatever it is told, it may overwrite what is there (#1), Claude Code's Write and Edit as Cowork's copy to the Mac.
    if tool in FILES:
        return judged("write", written(tool, given, cwds), cwds, session.filing)
    does = CHANGES & set(tool.split("_"))
    if tool == "device_request_delete_permission" or not does:
        return []
    op = "delete" if does & REMOVES else "write"
    copies = set() if op == "delete" else copied(given)
    return judged(op, [p for p in strings(given) if p not in copies], (brain.HOME,), session.filing)


def after(tool, given, session, cwds):
    """A call that succeeded: one that failed has no PostToolUse, in Cowork (#1) or Claude Code (#171)."""
    if tool not in SHELLS:
        return []
    read = Reading(str(given.get("command") or ""), session.filing, cwds)
    for done in read.lock:
        if done == "unlock":
            session.data.pop("locked", None)
        elif done == "lock" or session.filing:
            session.data["locked"] = session.now
    if read.lock:
        session.save()
    if any(text is None and path.endswith(".md") for path, text in read.creations):
        return ["The house rules (the rethread plugin) couldn't read what was just saved to raw/. Run "
                "python3 scripts/check-captures raw in the rethread folder, once its scripts/ is the plugin's copy "
                "(AGENTS.md, Scripts), and tell the owner anything it reports about this file."]
    return []


def main(event, call):
    call = json.loads(call)
    tool, given = call.get("tool_name"), call.get("tool_input")
    if not isinstance(tool, str) or not isinstance(given, dict):
        return 0
    code = tool == "Bash" or tool in FILES
    if tool.startswith(PREFIX):
        tool = tool[len(PREFIX):]
    elif (code or tool == WORKSPACE) and hosted():
        # Judged from its first call as Cowork is, with no mark: its shell as Cowork's on the Mac, whose paths are the
        # VM's and whose working folder, as reported, is a placeholder; its own file tools as Cowork's copy to the Mac.
        code, tool = False, "device_bash" if tool == WORKSPACE else tool
    elif not code:
        return 0
    session = Session(call.get("session_id"))
    said = None
    if code and event == "PostToolUse" and tool == "Bash" and MARK.fullmatch(str(given.get("command") or "")):
        session.data["curator"] = True
        said = "" if session.save() else UNKEPT
    elif code and not session.data.get("curator"):
        return 0  # a Claude Code session curate didn't mark, the maintainer's included: nothing is judged
    if said is None:
        judging()
        brain.MOUNTS = not code  # ~/mnt/<name> is a project's folder only in Cowork's shell on the Mac
        here = call.get("cwd")
        # Claude Code says where a call runs, so a relative path is judged there alone; Cowork's is guessed.
        cwds = tuple(brain.normal(here)) if code and isinstance(here, str) and here.startswith("/") else brain.STARTS
        if event == "PreToolUse":
            reasons = before(tool, given, session, cwds, local=code)
            said = refusal(reasons) if reasons else ""
        else:
            said = " ".join(after(tool, given, session, cwds))
    if said:
        print(said, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    try:
        status = main(sys.argv[1], sys.stdin.buffer.read().decode("utf-8"))
    except Exception as e:
        print(f"The house rules broke, and let the call go ahead: {type(e).__name__}: {e}", file=sys.stderr)
        status = 0  # a guard that breaks must never stop a session
    sys.exit(status)
