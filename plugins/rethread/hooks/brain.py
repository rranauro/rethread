"""Where a path on the Mac is in the rethread folder, and what may be done there.

In a Cowork session whose host is the cloud, a hook runs there and can't see the Mac (#1), so this
knows the rethread folder by its paths alone, in Claude Code too: a folder named as brain-names lists, or that
name followed by -<suffix>, anywhere (#93, #126).
"""
import fnmatch
import pathlib
import posixpath
import re

NAMES = tuple(line.strip().lower() for line in (pathlib.Path(__file__).resolve().parent / "brain-names")
              .read_text(encoding="utf-8").splitlines() if line.strip() and not line.startswith("#"))

# Everything git tracks at the rethread folder's root (tests/house-rules.sh compares it
# with git), and .git itself: how rethread runs.
RUN = {"add-ons", "agents.md", "bin", "claude.md", "developing.md", "docs", "glossary.md", "intake.md", "license", "plugins", "prompts",
       "readme.md", "skills", "sources.md", "templates", "tests", "wiki.md",
       ".claude", ".claude-plugin", ".github", ".gitignore", ".worktreeinclude",
       ".git"}
# scripts/ is the folder's copy of the plugin's, gitignored, which a session only makes (#121, #125).
ZONES = RUN | {"raw", "wiki", "archive", "projects", "scripts"}


def named(folder):
    """Whether a folder's name is a rethread folder's: a name brain-names lists, or one followed by -<suffix> (#126)."""
    folder = folder.lower()
    return any(folder == n or (folder.startswith(n + "-") and folder != n + "-") for n in NAMES)


HOME = "~"
# Cowork mounts a project's own folder at ~/mnt/<name>; on a Mac that Claude Code
# works on, a folder there is nobody's project (#171).
MOUNTS = True
ROOT = "~/mnt/" + NAMES[0]
# Where a command may start: Cowork's docs don't say, so each place it has been
# seen, or could be, is tried. A folder it changes to that can't be known is no
# folder at all, so a path relative to it is unknown too.
UNKNOWN = "\0"  # a part of a path that only the shell will know
STARTS = (HOME, *("~/mnt/" + n for n in NAMES), "~/mnt/" + UNKNOWN)
INTAKE = "intake"

# What the plugin ships in scripts/, and so what a session may run from the copy
# as the rethread folder's own (AGENTS.md, Scripts; tests/scripts.sh keeps this list the plugin's).
SCRIPTS = ("filing", "archive-file", "lessons", "next-steps", "slugify", "backup", "check-wiki", "check-sources", "check-captures", "copy-scripts")
# What the copy is made from: this plugin's own scripts/, readable where the hook runs (#112, #122).
SHIPPED = pathlib.Path(__file__).resolve().parent.parent / "scripts"

CREATE_HOW = ("Create it as a new file with one shell command: set -o noclobber; "
              "cat > <path> <<'EOF' ... EOF, or cp -n / mv -n from a file already on the Mac.")
CHANGE_HOW = ("Where the owner asked for a change to a project's instructions, write it to that one file by its full "
              "path, as AGENTS.md says (A project's instructions).")
COPY_HOW = ("Copy each file of the plugin's scripts/ in one command: cat > scripts/.<name>.$$ <<'EOF' && mv -f "
            "scripts/.<name>.$$ scripts/<name>, then its exact text and EOF, with the delimiter quoted.")
RUN_HOW = ("can't be changed from this session: tell the owner, and save no conclusion for it "
           "(AGENTS.md, For the curator).")
LOCK_HOW = ('Take the filing lock first, as AGENTS.md Filing says: python3 scripts/filing lock "<who you are>", '
            "in a call where it isn't followed by anything but &&. If you hold it already, unlock it and lock it "
            "again, each in a call of its own. Then try again.")
WHY = {
    "raw": "a file already in raw/ is never edited, moved by hand or deleted; only new ones are added "
           "(AGENTS.md, Hard Rules). " + CREATE_HOW,
    "instructions": "it may do more to a project's INSTRUCTIONS.md than write to it, and a curator never removes or "
                    "moves one. " + CHANGE_HOW,
    "intake": "Intake's INSTRUCTIONS.md is how rethread runs, which " + RUN_HOW,
    "unnamed": "it may change an INSTRUCTIONS.md without naming whose, Intake's included. " + CHANGE_HOW,
    "archive": "archive/ is a permanent record: a file enters it only by scripts/archive-file, and is never "
               "edited or deleted (AGENTS.md, Hard Rules).",
    "wiki": "wiki/ changes only by filing (AGENTS.md, Filing), and this session isn't holding the filing lock. "
            + LOCK_HOW,
    "run": "it would change how rethread runs, its git repository included, which " + RUN_HOW,
    "scripts": "the rethread folder's scripts/ is a copy of the rethread plugin's, and a session may only copy the "
               "plugin's scripts there, byte for byte (AGENTS.md, Scripts). This would leave a file there that isn't "
               "the plugin's file of the same name, or change one some other way. " + COPY_HOW,
    "root": "it would change the whole rethread folder, how rethread runs and its permanent records included.",
    "project": "it would move, remove or may overwrite a project's INSTRUCTIONS.md with its folder. " + CHANGE_HOW,
    "archiving": "archive/ changes only while filing or distilling (AGENTS.md, Filing), and this session isn't "
                 "holding the filing lock. " + LOCK_HOW,
}


def normal(path, cwds=STARTS):
    """The forms a path may take, home written ~, against each folder it may start from."""
    if path.startswith(UNKNOWN):
        return []
    for pattern in (r"/sessions/[^/]+", r"/users/[^/]+", r"\$\{?home\}?"):
        path = re.sub("^" + pattern + "(?=/|$)", HOME, path, flags=re.I)
    if path.startswith("/") or path == HOME or path.startswith("~/"):
        return [posixpath.normpath(path)]
    return [posixpath.normpath(posixpath.join(cwd, path)) for cwd in cwds]


def below(path):
    """The parts of a normal path below the outermost folder with a rethread folder's name, or None."""
    parts = path.lower().split("/")
    if parts[:1] not in ([HOME], [""]):
        return None
    if MOUNTS and parts[:2] == [HOME, "mnt"] and parts[2:3] and not named(parts[2]):
        return None  # a project's own folder, mounted by its name: what is in it is the project's
    for n, part in enumerate(parts[1:], 1):
        if named(part):
            return parts[n + 1:]
    return None


def inside(path):
    """The parts of a normal path below the rethread folder's root, or None outside it."""
    parts = below(path)
    if parts is not None:
        return parts
    parts = path.lower().split("/")
    if MOUNTS and parts[:2] == [HOME, "mnt"] and len(parts) > 2:
        return ["projects"] + parts[2:]  # a project's own folder, mounted by its name
    return None


def zones(path, cwds=STARTS):
    """Every guarded place a path may name: globs and unknown parts match all they could."""
    found = set()
    for form in normal(path, cwds):
        parts = inside(form)
        if parts is not None:
            found |= _zones(parts)
    return found


def matches(name, pattern):
    try:
        return fnmatch.fnmatch(name, pattern)
    except re.error:  # a range no shell could match either way: take it as anything
        return True


def wild(text):
    return re.search(r"[*?[]", text) is not None


def folder(path, cwds=STARTS):
    """Whether a path is the rethread folder, one kept in it, or a project's, so what is put there lands inside."""
    return any(parts in ([], ["raw"], ["wiki"], ["archive"], ["projects"]) or parts[:-1] == ["projects"]
               for parts in (inside(form) for form in normal(path, cwds)) if parts is not None)


def _zones(parts):
    if not parts:
        return {"root"}
    found = set()
    # A name only the shell will know may be any folder of the rethread folder's, but isn't
    # taken for an INSTRUCTIONS.md, as a wildcard is.
    named = parts[2:3] if UNKNOWN not in "".join(parts[2:3]) else []
    parts = [p.replace(UNKNOWN, "*") for p in parts]
    for name in ZONES if wild(parts[0]) else {parts[0]} & ZONES:
        if not matches(name, parts[0]):
            continue
        if name in RUN:
            found.add("run")
        elif name != "projects":
            found.add(name)
        elif len(parts) <= 2:
            found.add("run" if parts[-1].endswith(".md") else "project")
        elif len(parts) == 3 and named and matches("instructions.md", named[0]):
            found.add("unnamed" if wild("".join(parts)) else "intake" if parts[1] == INTAKE else "instructions")
    return found


def copy_name(path, cwds=STARTS):
    """The name a path gives a file directly in the folder's scripts/, or None where it may be anywhere else."""
    forms = [inside(form) for form in normal(path, cwds)]
    if any(p and p[0] == "scripts" and len(p) != 2 for p in forms) or not any(p and p[0] == "scripts" for p in forms):
        return None
    name = posixpath.basename(path)
    return name if UNKNOWN not in name and not wild(name) else None


def shipped(name, data=None):
    """Whether the plugin has a script of that name, and data, if given, is it byte for byte."""
    f = SHIPPED / name
    try:
        return name not in ("", ".", "..") and "/" not in name and f.is_file() and (data is None or f.read_bytes() == data)
    except OSError:
        return False


def checkout(path, cwds=STARTS):
    """Whether a path may be the rethread folder's own folder, or in it, where git would act on the rethread folder."""
    return any(below(form) is not None for form in normal(path, cwds))


def helper(path, cwds=STARTS):
    """The name of rethread's own program a path runs, such as scripts/filing, or None.

    A session runs the rethread folder's scripts from the folder's copy, scripts/ (#121). A
    brain not yet updated still has them in bin/, so either is the same program,
    named as the copy's. bin/ and tests/ are the rethread folder's own, which a curator can't
    write; scripts/ is written by the session that makes the copy, so only the
    names the plugin ships count there, and anything else in it is read like any
    program whose text isn't known.
    """
    for form in normal(path, cwds):
        name = "/".join(inside(form) or [])
        if re.fullmatch(r"bin/[^/]+|tests/[^/]+\.sh|scripts/(" + "|".join(SCRIPTS) + ")", name):
            return re.sub(r"^bin/(filing|archive-file)$", r"scripts/\1", name)
    return None


NEW = {"create", "mkdir"}
# In the root or a project's folder, anything new lands in a folder of its own, judged there.
ALLOWS = {"raw": NEW, "intake": NEW, "unnamed": NEW, "root": NEW, "instructions": NEW | {"write"},
          "project": NEW | {"write", "unsure"}, "scripts": {"mkdir"}}


def why_not(op, zone, filing):
    """Why this can't be done there, or None.

    op is create (only if it isn't there), mkdir, write (which may change what
    is there), unsure (a write that may remove or replace it too), fill (a folder,
    with files it doesn't name), delete (moving away included), or archive
    (scripts/archive-file).
    """
    if op == "archive":
        return None if filing else WHY["archiving"]
    if zone == "wiki":
        return None if filing else WHY[zone]
    return None if op in ALLOWS.get(zone, ()) else WHY[zone]
