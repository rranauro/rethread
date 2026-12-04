#!/usr/bin/env python3
"""Checks that what the plugins ship holds nothing of their developer's (#161, #5).

What ships is the folder of each plugin the marketplace lists (bin/listing.py),
Rethread's and each add-on's, and the listing itself: every owner who installs
one gets them. Neither may name the owner of this rethread folder, one of
its projects, or a path in a real user's home folder. Intake's folder, by the
name the plugin's own hooks give it (hooks/brain.py), is the plugin's own;
who made the plugin or the listing (a manifest's author and owner) is
authorship for a name, never for a home folder. A finding names its file and
line, never the name it found, so a log can't leak it.

    python3 bin/leaks.py          check. The names are $BRAIN_NAMES, one per line
                                  (the Actions secret), but in a worktree, where
                                  rethread is developed, the rethread folder's.
                                  With neither, it still checks home folders,
                                  says it couldn't check names, and passes
    python3 bin/leaks.py --names  print the names the rethread folder gives, one per
                                  line: bin/brain names stores them as the secret
    python3 bin/leaks.py <path>…  check those paths instead of what ships, by the
                                  same names: a page that doesn't ship but is
                                  read in a clone, such as docs/ (#37)

bin/release refuses a release on a finding or with no names (refusal), and
tests/owner-name.sh takes the owner's name from here. A name that is an ordinary
word is left out, on this machine only, with git config --add brain.notNames
<word>: of the owner's, see tests/owner-name.sh; a project's, its whole folder name.
"""
import importlib.util
import io
import os
import pathlib
import re
import subprocess
import sys
import tarfile
import unicodedata

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import listing  # noqa: E402

PLUGIN = listing.RETHREAD_FOLDER
SECRET = "BRAIN_NAMES"
# A path in someone's home folder. A placeholder (<you>, $USER) doesn't start
# with a letter or digit, and macOS's Shared folder is no one's.
HOME = re.compile(r"(?<![\w.~-])/(?:Users|home)/(?!Shared\b)\w[\w.-]*")


def git(top, *args):
    return subprocess.run(["git", "-C", str(top), *args], capture_output=True, text=True).stdout


def plain(text):
    """Without accents, which a slug drops."""
    return "".join(c for c in unicodedata.normalize("NFKD", text) if not unicodedata.combining(c))


def spelled(word):
    """A word as it is, or as a slug has it: O'Brien, o-brien, obrien."""
    return r"[\W_]?".join(map(re.escape, re.split(r"['’-]", word)))


def in_words(text):
    return re.findall(r"[^\W\d_]+(?:['’-][^\W\d_]+)*", text)


def left_out(top):
    """The words git config brain.notNames leaves out, on this machine."""
    return {w.casefold() for w in plain(git(top, "config", "--get-all", "brain.notNames")).split()}


def owner_names(owner_md, out):
    """The owner's name in OWNER.md's text, as names (a name's words split by spaces), and why there is none.

    The name is the capitalised words: "Examplia van Ownerby (they/them), or
    Exi". A word left out doesn't count, but a name whose every word is left out
    counts in full.
    """
    line = re.search(r"^- \*\*Name:\*\*(.*)$", plain(owner_md), re.M)
    value = line.group(1).strip() if line else ""
    value = "" if value == "_nothing yet_" else re.sub(r"\w+(?:/\w+)+", "", value)
    words = [w for w in in_words(value) if len(w) > 1]
    words = [w for w in words if not w.islower()] or words
    if not words:
        return [], "the rethread folder's OWNER.md gives no name"
    names = [w for w in words if w.casefold() not in out]
    # In full it is every word, up to whatever is said about it.
    full = in_words(re.split(r"[(,;]", value)[0])
    if not names and len(full) > 1:
        names = [" ".join(full)]
    if not names:
        return [], LEFT_OUT
    return names, None


def pattern(names):
    """Any of the names, as whole words, in a slug too, in any case."""
    alts = (r"[\W_]+".join(map(spelled, n.split())) for n in names)
    return re.compile(r"(?<![^\W_])(?:%s)(?![^\W_])" % "|".join(alts), re.I)


def in_worktree(top):
    """Whether top is a linked worktree, where rethread is developed (CLAUDE.md)."""
    main = git(top, "worktree", "list", "--porcelain").partition("\n")[0].removeprefix("worktree ")
    try:
        return bool(main) and not pathlib.Path(top).samefile(main)
    except OSError:  # a main checkout since removed
        return False


def brain_folder(top):
    found = subprocess.run([str(pathlib.Path(top, "bin", "brain")), "where"], capture_output=True, text=True)
    return found.stdout.strip() if found.returncode == 0 else ""


NO_BRAIN = "bin/brain where names no rethread folder for this clone"
LEFT_OUT = "git config brain.notNames leaves the owner's whole name out"


def intake(top):
    """Intake's folder, by the name the plugin's own hooks give it (hooks/brain.py)."""
    spec = importlib.util.spec_from_file_location("brain", pathlib.Path(top, PLUGIN, "hooks", "brain.py"))
    brain = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(brain)
    return brain.INTAKE


def owner(top, brain):
    """The owner's names, from OWNER.md in the rethread folder brain, and why there are none."""
    if not brain:
        return [], NO_BRAIN
    file = pathlib.Path(brain, "OWNER.md")
    if not file.is_file():
        return [], "the rethread folder has no OWNER.md"
    return owner_names(file.read_text(encoding="utf-8", errors="replace"), left_out(top))


def brain_names(top):
    """The names the rethread folder bin/brain where names gives, and why there are none.

    The owner's, and each project's folder but Intake's. With no owner's name to
    learn, there are none: names without the owner's would pass a plugin that
    names them. A name the owner left out whole is their choice, not a gap.
    """
    brain = brain_folder(top)
    if not brain:
        return None, NO_BRAIN
    names, why = owner(top, brain)
    if why and why != LEFT_OUT:
        return None, why
    out, exempt = left_out(top), intake(top)
    projects = pathlib.Path(brain, "projects")
    for d in sorted(projects.iterdir()) if projects.is_dir() else []:
        name = plain(d.name)
        if d.is_dir() and not name.startswith(".") and d.name != exempt and name.casefold() not in out:
            names.append(name)
    return (names, None) if names else (None, "the rethread folder gives no names")


def names(top):
    """The names to check for, and why there are none.

    In a worktree, the rethread folder's, which are never staler than the secret's;
    else the secret's, as in CI.
    """
    found = brain_names(top) if in_worktree(top) else (
        None, f"{SECRET} isn't set, and this isn't a worktree, where rethread is developed")
    if found[0]:
        return found
    given = [n.strip() for n in os.environ.get(SECRET, "").splitlines() if n.strip()]
    return (given, None) if given else found


def on_disk(top, paths):
    """(path, bytes) for each file at one of paths (tracked, or new and would be; all, with none)."""
    files = git(top, "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--", *paths)
    for path in sorted(filter(None, files.split("\0"))):
        file = pathlib.Path(top, path)
        if file.is_symlink():  # what git keeps of one is where it points
            yield path, os.fsencode(os.readlink(file))
        elif file.is_file():
            yield path, file.read_bytes()


def at_commits(top, at):
    """(path, bytes) for each file in each folder at its commit, at [(folder, commit)],
    read from git archive, as bin/release --zips archives it, so the check reads what ships."""
    for folder, commit in at:
        tar = subprocess.run(["git", "-C", str(top), "archive", "--format=tar", commit, "--", folder],
                             capture_output=True, check=True).stdout
        with tarfile.open(fileobj=io.BytesIO(tar)) as members:
            for m in sorted(members.getmembers(), key=lambda m: m.name):
                if m.issym():  # what git keeps of one is where it points
                    yield m.name, os.fsencode(m.linkname)
                elif m.isfile():
                    yield m.name, members.extractfile(m).read()


def scan(top, paths, kinds, repos_ok=False, files=None):
    """Each place a file at one of paths (tracked, or new and would be; all, with
    none), or each of files, (path, bytes), matches one of kinds, which maps a label
    to its pattern: "<label> <where>". A file's name is checked for kinds' "named"
    too, and given with what it matched as "…", so the finding never repeats it.

    Who made a plugin or the marketplace is authorship. With repos_ok, a
    repository given to gh is not a person.
    """
    for path, data in on_disk(top, paths) if files is None else files:
        if "named" in kinds and kinds["named"].search(plain(path)):
            yield f"named {kinds['named'].sub('…', plain(path))} (the file's name)"
        if b"\0" in data:
            continue
        text = plain(data.decode("utf-8", errors="replace"))
        # Who made it is authorship for a name, never for a home folder.
        whole = text
        if re.search(r"(^|/)\.claude-plugin/[^/]+\.json$", path):
            text = re.sub(r'"(?:author|owner)"\s*:\s*\{[^{}]*\}', lambda m: "\n" * m.group().count("\n"), text)
        if repos_ok:
            text = re.sub(r"(\bgh [^\n`]*?(?:-R|--repo)[ =])[\w.-]+/[\w.-]+", r"\1", text)
        for label, kind in kinds.items():
            within = whole if label == "home" else text
            lines = {within.count("\n", 0, m.start()) + 1 for m in kind.finditer(within)}
            yield from (f"{label} {path}:{n}" for n in sorted(lines))


def ships(top):
    """What every owner gets: each listed plugin's folder, and the listing."""
    return [folder for _, folder in listing.plugins(top)] + [listing.LISTING]


def check(top, at=None, paths=None):
    """Why names weren't checked, if they weren't, and what ships that is the developer's.

    What ships is as it is at top, or, given at, [(folder, commit)], each folder as
    git tracks it at that commit, as bin/release --zips archives it. Given paths,
    those are checked in place of what ships.
    """
    found, why = names(top)
    kinds = {"named": pattern(found)} if found else {}
    kinds["home"] = HOME
    return why, list(scan(top, paths or ships(top), kinds, files=at_commits(top, at) if at else None))


def refusal(top, at=None):
    """Why a release of what ships at top (or at, as check takes it) must not be made, or None."""
    why, bad = check(top, at)
    if why:
        return (f"it can't learn the developer's names to check what ships for ({why}). "
                f"Run bin/brain names, which stores them as the Actions secret {SECRET}")
    if bad:
        return ("what ships names the owner, a developer project or a home folder, at:\n  "
                + "\n  ".join(bad) + "\nSay the owner, or a placeholder, instead")
    return None


def main(argv):
    top = pathlib.Path(__file__).resolve().parent.parent
    if argv == ["--names"]:
        found, why = brain_names(top)
        if found is None:
            sys.exit(f"leaks: {why}")
        print("\n".join(found))
        return 0
    if any(a.startswith("-") for a in argv):
        sys.exit(__doc__)
    why, bad = check(top, paths=argv)
    if why:
        print("skip", why)
    if bad:
        print("\n".join(bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
